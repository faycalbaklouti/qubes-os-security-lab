# `qubes-guid` local cardinal parsing overflow (privilege escalation not demonstrated)

> **Upstream (checked 12 December 2026):** [`#11330`](https://github.com/QubesOS/qubes-issues/issues/11330) (open); [`QubesOS/qubes-gui-daemon#191`](https://github.com/QubesOS/qubes-gui-daemon/pull/191) (open).

> **Scope correction, 2 December 2026:** On 12 December 2026 the filename changed from `27-HIGH-LOCAL` to `27-LOW-LOCAL` to match the evidence below. The demonstrated result is a local heap-buffer overflow in the real upstream parser. Source and packaging show that this function is reachable before privilege drop in a setuid-root binary, but **no live setuid trigger, privilege escalation, or cross-qube impact was demonstrated**. Treat this as a memory-safety fix, not a proved local-root exploit.

| | |
|---|---|
| **Finding ID** | `M2-01` (also independently noted as part of `W2-5-05`) |
| **Severity** | **LOW, memory-safety hygiene** (no security impact beyond the buffer overflow demonstrated). The only users who can pass `-p` are members of the `qubes` group, and in default `dom0` that group already has passwordless root, so this is `dom0` attacking itself. **Non-QSB.** |
| **Why this is outside the QSB folder** | `/usr/bin/qubes-guid` is installed setuid-root (`%attr(4750,root,qubes)`), and source shows that a member of group `qubes` can supply `-p PROP=c:...` before the privilege-drop call. The actual setuid executable was **not** run in the regression test, and `-p` is a local command-line argument **not** directly reachable from an untrusted AppVM guest over vchan. **Live `dom0` verification (2 December 2026):** `/etc/sudoers.d/qubes` in default Qubes OS 4.3.2 `dom0` (and default Fedora AppVMs) already grants `%qubes ALL=(ALL) NOPASSWD: ALL`; **no root escalation has been demonstrated** in disaggregated GUI domains (`sys-gui*`) or hardened `dom0` setups without passwordless `sudo`. |
| **How it was proven** | ASan + UBSan harness compiled directly against upstream `origin/main` `gui-daemon/xside.c:4545-4622` (`parse_cmdline_prop()`), failing deterministically pre-fix on both `nelements=1` and `nelements=4` (`WRITE of size 8` past `4`/`16`-byte region) and passing post-fix with `RC=0` and zero sanitizer errors ([Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)). Upstream `origin/main` and live Qubes OS 4.3.2 (`qubes-gui-daemon-4.3.18-1.fc41`, `xside.c:4351`) were both confirmed unpatched. **Honest proof bound:** ASan/UBSan deterministic overflow proven using the real upstream parser, both before and after applying patch 26 ([Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt)); no full daemon/RPM rebuild, live setuid execution, or end-to-end root exploit has been demonstrated. |
| **Affected packages** | `qubes-gui-daemon` (`qubes-gui-daemon-4.3.18-1.fc41.x86_64` in live Qubes OS 4.3.2; upstream `origin/main` `4.4.0` still unpatched — re-checked 5 December 2026: `malloc(nelements * 4)` is still present in `main` `4d8c2519ec` (`xside.c:4666`) and `v4.3.20` `0542143e1b` (`xside.c:4405`)) |
| **Adversarial review** | Hunters [`w1-m2-guid-pacat-vchan`](../../verification/adversarial-review/fourth-pass/w1-m2-guid-pacat-vchan-result.json) & [`w2-5-dom0-c-binaries`](../../verification/adversarial-review/fourth-pass/w2-5-dom0-c-binaries-result.json) -> Hostile verifier [`v-w1-m1m2`](../../verification/adversarial-review/fourth-pass/v-w1-m1m2-verdict.json) (`CONFIRMED_WITH_ASAN_UBSAN`) |
| **Reproducer & trace** | [Real-source regression](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py), [Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt) (prior [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)) |
| **Verified component-build & sanitizer fix** | [`11330a-qubes-gui-daemon-cmdline-prop-main.patch`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-main.patch) / [`r43`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-r43.patch) (full FC41 & FC44 `qubes-guid` `-Wall -Wextra -Werror -fsanitize=address,undefined` build + LP64 & empty-token `strtok` fix: [log](../../verification/verified-patches/userspace-c/11330a-gui-daemon-cmdline-prop-build-and-test.log); minimal 1-line diff [`patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch`](../../patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch); no live setuid trigger claimed). |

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
- Empty comma-separated tokens hit an assertion rather than rejecting cleanly (a separate validation issue, not covered by this patch). Linux's single-argument size limit prevents the counter from approaching signed `int` overflow in normal command-line use.

### 2. Broad pre-privilege-drop `EUID == 0` attack surface (`gui-daemon/xside.c:5132-5270`)

`rpm_spec/gui-daemon.spec.in:173` packages `/usr/bin/qubes-guid` as `%attr(4750,root,qubes)`. In `main()`, `setgid(getgid())` and `setuid(getuid())` do **not** run until lines `5263-5270`. Before that privilege drop, while **`EUID == 0`**, `/usr/bin/qubes-guid` executes all of the following on caller-controlled or guest-adjacent inputs:

1. **Line `5134`:** Parses caller-supplied `-C <config>` files via `libconfig` (`parse_config()`).
2. **Line `5222-5228`:** Rotates and opens `/var/log/qubes/guid.<vmname>.log` via `rename()`/`open()` **without `O_NOFOLLOW`**.
3. **Line `5252` -> `mkghandles()` (`xside.c:683, 729, 743`):**
   - Connects to caller-controlled `DISPLAY` / `XAUTHORITY` via `XOpenDisplay(NULL)` (`line 683`).
   - Calls `parse_cmdline_prop()` on caller-supplied `-p` arguments (`line 729`); the source path reaches the under-allocation while `EUID == 0` (not executed as setuid in this test).
   - Parses caller-supplied `-i <icon>` PNG files via `libpng` in `load_png()` (`line 743`).
4. **Line `5256`:** Calls `libvchan_client_init()` to connect to the untrusted guest's XenStore/vchan **before** dropping root privileges.

*(Note from `v-w1-m1m2`: Earlier lab branch commit `8812a28` fixed `malloc(nelements * 4)` locally, but upstream `origin/main` and live Qubes OS 4.3.2 `v4.3.18` remain unpatched, and the broad pre-drop `EUID == 0` startup window also remains open.)*

### 3. Selected, verbatim lines from the real-source regression ([Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt))

The PRE and POST lines below come from *separate runs*. See Trace 24 for full sanitizer output, source hashes, patch hash, and exit codes.

```text
[M2-01] sizeof(long)=8 option=TEST_PROP=c:1,2,3,0x10
==3868654==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x502000000020 at pc 0x5c9f4b0ed231 bp 0x7fff99afe5d0 sp 0x7fff99afe5c8
WRITE of size 8 at 0x502000000020 thread T0
[PRE exit=1]
[M2-01] sizeof(long)=8 option=TEST_PROP=c:1,2,3,0x10
[M2-01] PASS: nelements=4 first=1
[POST exit=0]
```

## Am I affected? (Safe `dom0` / `sys-gui` self-check)

```bash
# Run in the environment being evaluated, not just in a source checkout:
stat -c '%A %U:%G %n' /usr/bin/qubes-guid
rpm -q qubes-gui-daemon
getent group qubes
```

Qubes packaging declares this file setuid (`%attr(4750,root,qubes)`); check the installed permissions and the members of `qubes` on **your** system. The live lab previously reported dom0 `qubes-gui-daemon-4.3.18-1.fc41`; an opt-in `sys-gui*` installation and a less-trusted non-root `qubes` member were **not tested**. If all group members are already fully trusted administrators, this test does not show a privilege boundary crossing.

## Fedora 41 & 44 `-Wall -Wextra -Werror` build status (resolved 3 December 2026)

Earlier [2 December Ubuntu GCC 13 build attempts](../../verification/maintainer-triage/gui-component-build-attempt-2026-12-02.txt) stopped on an unrelated `xside.c` `strncpy` warning. On 3 December 2026, [`11330a-qubes-gui-daemon-cmdline-prop-main.patch`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-main.patch) and [`r43`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-r43.patch) compiled the full `qubes-guid` binary cleanly on supported Fedora 41 (`gcc 14.3.1`) and Fedora 44 (`gcc 16.2.1`) toolchains under `-Wall -Wextra -Werror -fsanitize=address,undefined` ([build & test log](../../verification/verified-patches/userspace-c/11330a-gui-daemon-cmdline-prop-build-and-test.log)) and validated `-p` cardinal parsing in [Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt) (with no live setuid privilege-escalation exploit claimed).

## Workaround, fix, and verification

- **Immediate workaround:** On hardened `dom0` or `sys-gui*` where non-root `qubes`-group users should not reach `root`, audit group `qubes` membership carefully until the fixed `qubes-gui-daemon` package is installed (removing the setuid bit breaks normal `qvm-start-daemon` startup unless the daemon is launched with the needed lock/log permissions).
- **Verified fix:** [`11330a-qubes-gui-daemon-cmdline-prop-main.patch`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-main.patch) / [`r43`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-r43.patch) (full FC41/FC44 `-Wall -Wextra -Werror` build + LP64 & empty-token `strtok` fix, superseding the minimal 1-line [`patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch`](../../patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch), which replaces `malloc(nelements * 4)` with `malloc(nelements * sizeof(*value_c))` and **only** fixes the demonstrated LP64 buffer overflow). It does not change token validation or the privilege-drop sequence. As follow-up defense-in-depth upstream, `/usr/bin/qubes-guid` should acquire only its minimal privileged descriptors up front and drop `EUID == 0` (including supplementary groups) *before* `libconfig`, `XOpenDisplay()`, `parse_cmdline_prop()`, `load_png()`, log rotation (using `O_NOFOLLOW`), and `libvchan_client_init()`.
- **Verify the exact proposed patch:** Run the [source-bound sanitizer test](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py) on a remote test machine (requires `clang` and upstream `qubes-gui-daemon` checkout):

  ```bash
  python3 reproducers/fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py \
    --repo /path/to/qubes-gui-daemon --ref 9d1dc9648e7f71dc13eb33726cf3a28baa1e4fc5 \
    --patch patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch \
    --scratch /path/to/remote/scratch
  ```

  Expected for both `TEST_PROP=c:1` and `TEST_PROP=c:1,2,3,0x10`: PRE exits nonzero with ASan `heap-buffer-overflow WRITE of size 8`, and POST exits `0` with no sanitizer finding. The script extracts the function from upstream source and the **actual patch**; it will refuse to pass if the patch does not fix the parser. This is not a live setuid-root exploit or a full daemon rebuild.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / B / C (`0` cross-boundary `PC` control pre-fix under Fedora `-fstack-protector-strong -fcf-protection=full`; `PC_CONTROLLED = 0` across all cases post-fix)
- **What the proof shows:** In plain English: none of these GUI-agent, audio, or notification bugs gives cross-qube `PC` control on Qubes OS 4.3.2, and all memory defects are closed post-fix. Specifically: `#11330a` (`qubes-guid -p`) is a local CLI flag only (`Class B`, `0` guest reachability); `#11330b` cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`), and `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding 8 bytes *below* `%fs:0x28` (`PC_CONTROLLED = 0`), while intra-qube `09-LOW` (`act_fmt == 8`) is intercepted before `leave`/`ret` (including two-frame `RBP`-pivot attempts, [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`) by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`); `#11330c` (`pacat-simple-vchan`) hits deterministic `pa_assert` `SIGABRT`; `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind; and `pipewire-qubes` `qdb_watch_source` unload UAF is local intra-qube teardown only (`Class B`). Post-fix (`-DFIX_APPLIED`), all subtests exit `0` (even under `-fno-stack-protector`) with `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md) (JSON verdict: [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
  ```

