# Setuid-root `/usr/bin/qubes-guid`: deterministic 2x heap buffer overflow in `parse_cmdline_prop()` executing as `EUID == 0` before privilege drop

| | |
|---|---|
| **Finding ID** | `M2-01` (also independently noted as part of `W2-5-05`) |
| **Severity** | **HIGH (local `qubes`-group -> `root` privilege escalation in `sys-gui*` / hardened `dom0` without passwordless sudo)**; **Non-QSB on default `dom0`** |
| **Why this is outside the QSB folder** | `/usr/bin/qubes-guid` is installed setuid-root (`%attr(4750,root,qubes)`), so any local user in group `qubes` can invoke it with `-p PROP=c:...` and trigger a deterministic, caller-controlled heap buffer overflow while `EUID == 0`. However, `-p` is a local command-line argument, **not** directly reachable from an untrusted AppVM guest over vchan. On default Qubes OS 4.3.2 `dom0`, local users already have `dom0` administrative trust; the security impact is a real **local `qubes`-group -> `root` LPE** in disaggregated GUI domains (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`) or hardened `dom0` environments without passwordless `sudo`. |
| **How it was proven** | ASan + UBSan harness compiled directly against upstream `origin/main` `gui-daemon/xside.c:4545-4622` (`parse_cmdline_prop()`), failing deterministically pre-fix on both `nelements=1` and `nelements=4` (`WRITE of size 8` past `4`/`16`-byte region) and passing post-fix with `RC=0` and zero sanitizer errors ([Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)). Upstream `origin/main` and live Qubes OS 4.3.2 (`qubes-gui-daemon-4.3.18-1.fc41`, `xside.c:4351`) were both confirmed unpatched. **Honest proof bound:** ASan/UBSan deterministic overflow proven; full end-to-end root shell exploit weaponization was not constructed. |
| **Affected packages** | `qubes-gui-daemon` (`qubes-gui-daemon-4.3.18-1.fc41.x86_64` in live Qubes OS 4.3.2; upstream `origin/main` `4.4.0` still unpatched) |
| **Adversarial review** | Hunters [`w1-m2-guid-pacat-vchan`](../../verification/adversarial-review/fourth-pass/w1-m2-guid-pacat-vchan-result.json) & [`w2-5-dom0-c-binaries`](../../verification/adversarial-review/fourth-pass/w2-5-dom0-c-binaries-result.json) -> Hostile verifier [`v-w1-m1m2`](../../verification/adversarial-review/fourth-pass/v-w1-m1m2-verdict.json) (`CONFIRMED_WITH_ASAN_UBSAN`) |
| **Reproducer & trace** | [`reproducers/fourth-pass/userspace-xenstored-guid-pacat/`](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/), [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt) |
| **Verified fix** | [`patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch`](../../patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch) |

## Plain-English summary

`/usr/bin/qubes-guid` is a setuid-`root` binary (`-rwsr-x--- root:qubes`) that stays running as `root` (`EUID == 0`) throughout almost all of its startup sequence — including parsing user-supplied `-p` command-line flags, `-C` config files, X11 connections, PNG icons, log rotation, and even connecting to guest XenStore/vchan — before finally dropping privileges at line `5263`. When parsing `-p PROP=c:v1,v2,...` on 64-bit Linux, `parse_cmdline_prop()` allocates `4 * nelements` bytes instead of `sizeof(long) * nelements` (`8 * nelements` bytes) and writes attacker-controlled 64-bit integers straight past the end of the heap buffer while running as `root`.

## Technical details

### 1. Deterministic 2x heap buffer overflow (`gui-daemon/xside.c:4584-4615`)

In `parse_cmdline_prop()` (`origin/main` `gui-daemon/xside.c:4584-4615`, live `v4.3.18` `xside.c:4351`):

```c
long *value_c;
...
value_c = malloc(nelements * 4);   /* BUG: allocates 4 bytes per element on LP64 */
...
while ((value_tok = strtok(value, ","))) {
    value_c[i] = strtoul(value_tok, NULL, 0);  /* writes 8-byte long per element! */
    i++;
}
```

- On x86-64 Linux (`LP64`), `sizeof(long)` is **8 bytes** (required by Xlib's `XChangeProperty(..., format=32, ...)` ABI), while `malloc(nelements * 4)` allocates only **4 bytes per element**.
- Supplying `-p PROP=c:v1,v2,...,vN` deterministically overflows the heap allocation by **`4 * nelements` bytes** of caller-controlled 64-bit values (exceeding the requested size from `nelements >= 1` and corrupting adjacent heap chunk metadata/objects from `nelements >= 4`).
- `nelements * 4` also uses unchecked signed `int` arithmetic, and empty comma-separated tokens hit an assertion rather than rejecting cleanly.

### 2. Broad pre-privilege-drop `EUID == 0` attack surface (`gui-daemon/xside.c:5132-5270`)

`rpm_spec/gui-daemon.spec.in:173` packages `/usr/bin/qubes-guid` as `%attr(4750,root,qubes)`. In `main()`, `setgid(getgid())` and `setuid(getuid())` do **not** run until lines `5263-5270`. Before that privilege drop, while **`EUID == 0`**, `/usr/bin/qubes-guid` executes all of the following on caller-controlled or guest-adjacent inputs:

1. **Line `5134`:** Parses caller-supplied `-C <config>` files via `libconfig` (`parse_config()`).
2. **Line `5222-5228`:** Rotates and opens `/var/log/qubes/guid.<vmname>.log` via `rename()`/`open()` **without `O_NOFOLLOW`**.
3. **Line `5252` -> `mkghandles()` (`xside.c:683, 729, 743`):**
   - Connects to caller-controlled `DISPLAY` / `XAUTHORITY` via `XOpenDisplay(NULL)` (`line 683`).
   - Calls `parse_cmdline_prop()` on caller-supplied `-p` arguments (`line 729`), triggering the 2x heap overflow while `EUID == 0`.
   - Parses caller-supplied `-i <icon>` PNG files via `libpng` in `load_png()` (`line 743`).
4. **Line `5256`:** Calls `libvchan_client_init()` to connect to the untrusted guest's XenStore/vchan **before** dropping root privileges.

*(Note from `v-w1-m1m2`: Earlier lab branch commit `8812a28` fixed `malloc(nelements * 4)` locally, but upstream `origin/main` and live Qubes OS 4.3.2 `v4.3.18` remain unpatched, and the broad pre-drop `EUID == 0` startup window also remains open.)*

### 3. Verbatim ASan / UBSan evidence ([Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt))

```text
[M2-01] sizeof(long)=8, testing option: TEST_PROP=c:1,2,3,4
origin/main:gui-daemon/xside.c:4602:28: runtime error: store to address 0x502000000020 with insufficient space for an object of type 'long int'
=================================================================
ERROR: AddressSanitizer: heap-buffer-overflow on address 0x502000000020
WRITE of size 8 at 0x502000000020 thread T0
    #0 parse_cmdline_prop origin/main:gui-daemon/xside.c:4602
0x502000000020 is located 0 bytes after 16-byte region [0x502000000010,0x502000000020)
allocated by thread T0 here:
    #1 parse_cmdline_prop origin/main:gui-daemon/xside.c:4594

Post-fix:
[M2-01] sizeof(long)=8, testing option: TEST_PROP=c:1,2,3,4
[M2-01] PASS: nelements=4, first=1
```

## Am I affected? (Safe `dom0` / `sys-gui` self-check)

```bash
# Check setuid permissions and installed package version:
stat -c '%A %U:%G %n' /usr/bin/qubes-guid
rpm -q qubes-gui-daemon
```

Every Qubes OS 4.3.2 `dom0` and `sys-gui*` installation ships `/usr/bin/qubes-guid` as `-rwsr-x--- root:qubes` (`qubes-gui-daemon-4.3.18-1.fc41`). It is a security boundary issue specifically when non-root users in group `qubes` are not already equivalent to `root` (e.g., `sys-gui*` or hardened `dom0`).

## Workaround, fix, and verification

- **Immediate workaround:** On hardened `dom0` or `sys-gui*` where non-root `qubes`-group users should not reach `root`, audit group `qubes` membership carefully until the fixed `qubes-gui-daemon` package is installed (removing the setuid bit breaks normal `qvm-start-daemon` startup unless the daemon is launched with the needed lock/log permissions).
- **Permanent fix:** [`patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch`](../../patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch) replaces `malloc(nelements * 4)` with `calloc((size_t)nelements, sizeof(*value_c))`, enforces bounds checks on `nelements` and `i < nelements`, and rejects empty tokens cleanly. As follow-up defense-in-depth upstream, `/usr/bin/qubes-guid` should acquire only its minimal privileged descriptors up front and drop `EUID == 0` (including supplementary groups) *before* `libconfig`, `XOpenDisplay()`, `parse_cmdline_prop()`, `load_png()`, log rotation (using `O_NOFOLLOW`), and `libvchan_client_init()`.
- **Verify after patching:** Run the `test_m2_01` ASan/UBSan harness in [`reproducers/fourth-pass/userspace-xenstored-guid-pacat/`](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/) with `TEST_PROP=c:1` and `TEST_PROP=c:1,2,3,4` (`RC=1` ASan `heap-buffer-overflow` pre-fix -> `RC=0` `PASS` post-fix).
EOF'
