# <a name="qubes-guid-local-cardinal-parsing-overflow-privilege-escalation-not-demonstrated"></a>A long `-p` list makes qubes-guid write past a heap buffer and abort (no privilege escalation shown)

When a dom0 user passes 1000 numeric window properties to qubes-guid, it aborts before any window of the qube appears. Only dom0 users and scripts pass this option. Qubes uses it only for KDE string values, so default systems need no change.

This is not a security vulnerability under the Qubes threat model, because only a dom0 user can supply the option. In default dom0, members of `qubes` can run the setuid binary and already have passwordless root. A live check of a default Qubes OS 4.3.2 dom0 on 2 December 2026 found that `/etc/sudoers.d/qubes` grants `%qubes ALL=(ALL) NOPASSWD: ALL`, as default Fedora app qubes do. No qube can reach the option. No privilege escalation was demonstrated, including in `sys-gui*` or hardened dom0 without passwordless `sudo`. The overflow occurs before the setuid-root binary drops privileges.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW, memory-safety hygiene |
| Audit tag | `[bug:low]`. Maintainers labelled the issue `P: minor`. |
| Threat model | Outside: only dom0 users reach it. Non-QSB. |
| Shown by | ASan with the real upstream parser, and installed RPM builds run in a bare-metal Qubes OS 4.3.2 dom0 on 12 and 16 December 2026 |
| Upstream | [qubes-issues#11330][i11330] and [qubes-gui-daemon#191][pr191], both open. The pull request was revised on 16 December 2026. |
| Fix | One line: allocate `sizeof(long)` per value |
| Workaround | None needed. On a hardened setup, audit group `qubes`. |

## <a name="plain-english-summary"></a>What goes wrong

`/usr/bin/qubes-guid` is a setuid-`root` binary (`-rwsr-x--- root:qubes`). It runs as root (`EUID == 0`) until line `5263`.

When it parses `-p PROP=c:v1,v2,...` on 64-bit Linux, `parse_cmdline_prop()` allocates `4 * nelements` bytes instead of `sizeof(long) * nelements` (`8 * nelements` bytes). It writes caller-controlled 64-bit integers past the buffer as `root`.

On a bare-metal Qubes OS 4.3.2 dom0, installed RPM builds of the daemon behaved like this ([proof of 12 December][proof191], [proof of 16 December][proof191rev]):

| `-p` list | Without the fix | With the pull request |
|---|---|---|
| 1000 values | glibc `malloc` assertion, core dump, exit 134, no window | window shown, all 1000 values set |
| 3 values | window shown, values `7, 8, 9` | the same |
| An empty item, `c:1,,2` | assertion, exit 134 | exit 134 too with the revision of 16 December |

Three values also overflow the buffer, but small overruns don't always make glibc abort. The 12 December version rejected the empty item with a clear message. The 16 December revision fixes only the allocation.

<details>
<summary>The allocation bug in <code>parse_cmdline_prop()</code></summary>

<a name="technical-details"></a><a name="1-deterministic-2x-heap-buffer-overflow-gui-daemonxsidec4584-4615"></a>In `parse_cmdline_prop()` (`origin/main` `gui-daemon/xside.c:4584-4615`, live `v4.3.18` `xside.c:4351`):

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

On x86-64 Linux (`LP64`), `sizeof(long)` is **8 bytes**, as Xlib's `XChangeProperty(..., format=32, ...)` ABI requires, while `malloc(nelements * 4)` allocates only **4 bytes per element**.

So `-p PROP=c:v1,v2,...,vN` overflows the heap allocation by **`4 * nelements` bytes** of caller-controlled 64-bit values. It exceeds the requested size from `nelements >= 1`, and it corrupts adjacent heap chunk metadata or objects from `nelements >= 4`.

Empty comma-separated tokens hit an assertion instead of being rejected cleanly, a separate validation issue. Linux's limit on the size of a single argument keeps the counter far from a signed `int` overflow in normal command-line use.

</details>

<details>
<summary>What qubes-guid does as root before it drops privileges</summary>

<a name="2-broad-pre-privilege-drop-euid--0-attack-surface-gui-daemonxsidec5132-5270"></a>`rpm_spec/gui-daemon.spec.in:173` packages `/usr/bin/qubes-guid` as `%attr(4750,root,qubes)`. In `main()`, `setgid(getgid())` and `setuid(getuid())` don't run until lines `5263-5270` (`gui-daemon/xside.c:5132-5270`). While **`EUID == 0`**, it handles these caller-controlled or guest-adjacent inputs:

1. Line `5134`: it parses caller-supplied `-C <config>` files with `libconfig` (`parse_config()`).
2. Lines `5222-5228`: it rotates and opens `/var/log/qubes/guid.<vmname>.log` with `rename()`/`open()` **without `O_NOFOLLOW`**.
3. Line `5252`, in `mkghandles()` (`xside.c:683, 729, 743`): it connects to the caller's `DISPLAY` and `XAUTHORITY` with `XOpenDisplay(NULL)` (line `683`). It calls `parse_cmdline_prop()` on the caller's `-p` arguments (line `729`); in the source, this reaches the under-allocation while `EUID == 0`. It parses caller-supplied `-i <icon>` PNG files with `libpng` in `load_png()` (line `743`).
4. Line `5256`: it calls `libvchan_client_init()` to connect to the untrusted guest over XenStore and vchan **before** dropping root.

Local commit `8812a28` fixed the allocation. Upstream `origin/main` and live Qubes OS 4.3.2 `v4.3.18` remained unpatched, and the daemon still ran as root through most of startup.

</details>

<details>
<summary>Lines from the real-source regression run (Trace 24)</summary>

<a name="3-selected-verbatim-lines-from-the-real-source-regression-trace-24"></a>The PRE and POST lines come from *separate runs*. [Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt) has the full sanitizer output, source hashes, patch hash and exit codes.

```text
[M2-01] sizeof(long)=8 option=TEST_PROP=c:1,2,3,0x10
==3868654==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x502000000020 at pc 0x5c9f4b0ed231 bp 0x7fff99afe5d0 sp 0x7fff99afe5c8
WRITE of size 8 at 0x502000000020 thread T0
[PRE exit=1]
[M2-01] sizeof(long)=8 option=TEST_PROP=c:1,2,3,0x10
[M2-01] PASS: nelements=4 first=1
[POST exit=0]
```

</details>

## <a name="am-i-affected-safe-dom0--sys-gui-self-check"></a>Am I affected?

```bash
# Run in the environment being evaluated, not just in a source checkout:
stat -c '%A %U:%G %n' /usr/bin/qubes-guid
rpm -q qubes-gui-daemon
getent group qubes
```

 Check the installed permissions and the members of group `qubes` on **your** system.  An opt-in `sys-gui*` installation and a less trusted, non-root member of `qubes` were **not tested**. If all members are trusted administrators, this test shows no privilege boundary crossing.

## <a name="workaround-fix-and-verification"></a>Workaround

On hardened dom0 or `sys-gui*` where `qubes` members should not have root, audit group membership until you install a fixed `qubes-gui-daemon` package. Removing the setuid bit breaks normal `qvm-start-daemon` startup, unless the daemon is launched with the lock and log permissions it needs.

## Fix and how it was tested

The upstream fix is pull request [qubes-gui-daemon#191][pr191], for issue [#11330][i11330]. Its revision of 16 December 2026 is one commit on `main` `4d8c2519` that changes one line in `gui-daemon/xside.c` (tree `4e9650aa4770fa462ebe3ca1119480165ae83de9`). Both bare-metal runs installed builds from the repository's spec file over stock 4.3.20 packages, then restored the stock packages with `rpm -V` clean.

 [`11330a-qubes-gui-daemon-cmdline-prop-main.patch`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-main.patch), with [`r43`](../../patches/verified/userspace-c/11330a-qubes-gui-daemon-cmdline-prop-r43.patch), fixes the LP64 allocation and the empty `strtok` token. It supersedes the minimal one-line [`patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch`](../../patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch), which replaces `malloc(nelements * 4)` with `malloc(nelements * sizeof(*value_c))` and **only** fixes the demonstrated LP64 buffer overflow. Patch 26 changes neither token validation nor the privilege-drop sequence.

As a follow-up for defence in depth, upstream `/usr/bin/qubes-guid` should take only its minimal privileged descriptors up front. It should drop `EUID == 0`, supplementary groups included, *before* `libconfig`, `XOpenDisplay()`, `parse_cmdline_prop()`, `load_png()`, log rotation (with `O_NOFOLLOW`) and `libvchan_client_init()`.

<a name="fedora-41--44--wall--wextra--werror-build-status-resolved-3-december-2026"></a> Earlier [build attempts with Ubuntu GCC 13 on 2 December](../../verification/maintainer-triage/gui-component-build-attempt-2026-12-02.txt) stopped on an unrelated `xside.c` `strncpy` warning. On 3 December 2026 both patches compiled the full `qubes-guid` binary cleanly on Fedora 41 (`gcc 14.3.1`) and Fedora 44 (`gcc 16.2.1`) under `-Wall -Wextra -Werror -fsanitize=address,undefined` ([build and test log](../../verification/verified-patches/userspace-c/11330a-gui-daemon-cmdline-prop-build-and-test.log)). They also passed the `-p` cardinal parsing check in [Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt), with no live setuid privilege escalation claimed.

The ASan and UBSan harness used upstream `parse_cmdline_prop()` (`origin/main`, `gui-daemon/xside.c:4545-4622`). It failed before the fix on both `nelements=1` and `nelements=4`, with a `WRITE of size 8` past a `4`- or `16`-byte region. After the fix it passed with `RC=0` and zero sanitizer errors ([Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)). Upstream `origin/main` and the live Qubes OS 4.3.2 package (`qubes-gui-daemon-4.3.18-1.fc41`, `xside.c:4351`) were both confirmed unpatched.

A second test reproduced the overflow in the upstream parser before patch 26 but not after it ([Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt)). On 5 December 2026 `malloc(nelements * 4)` was still present in upstream `main` (`4.4.0`) at `4d8c2519ec` (`xside.c:4666`) and in `v4.3.20` `0542143e1b` (`xside.c:4405`), and the pull request is not merged yet.

To check the original one-line fix in patch 26, run the [source-bound sanitizer test](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py) on a remote test machine. It needs `clang` and a checkout of upstream `qubes-gui-daemon`:

```bash
python3 reproducers/fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py \
  --repo /path/to/qubes-gui-daemon --ref 9d1dc9648e7f71dc13eb33726cf3a28baa1e4fc5 \
  --patch patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch \
  --scratch /path/to/remote/scratch
```

For both `TEST_PROP=c:1` and `TEST_PROP=c:1,2,3,0x10`, PRE exits nonzero with ASan `heap-buffer-overflow WRITE of size 8`, and POST exits `0` with no sanitizer finding. The script extracts the upstream function, applies the patch and fails if the overflow persists. This is not a live setuid-root exploit or a full daemon rebuild.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check tested for cross-qube instruction pointer (`PC`) control in these GUI-agent, audio and notification bugs on Qubes OS 4.3.2. `qubes-guid -p` is a local option unreachable from another qube (Class B). No tested case gave cross-qube `PC` control before the fixes, under Fedora's `-fstack-protector-strong -fcf-protection=full`, and all subtests pass after them (`PC_CONTROLLED = 0`).

<details>
<summary>What the check found for each bug, the proof files and the command to re-run it</summary>

The proof index classifies the results as A1 / B / C.

`#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability).

In `#11330b`, the cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`). `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding, 8 bytes *below* `%fs:0x28` (`PC_CONTROLLED = 0`).

The intra-qube `09-LOW` case (`act_fmt == 8`) is caught before `leave`/`ret` by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`), including two-frame `RBP`-pivot attempts ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`).

`#11330c` (`pacat-simple-vchan`) hits a deterministic `pa_assert` `SIGABRT`. `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind. The `pipewire-qubes` `qdb_watch_source` unload use-after-free is local teardown inside one qube only (`Class B`).

After the fixes (`-DFIX_APPLIED`), all subtests exit `0`, even under `-fno-stack-protector`, with `PC_CONTROLLED = 0`.

The proof is [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md), with its JSON verdict [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
```

</details>

## Corrections to this page

On 2 December 2026 the scope was corrected, and on 12 December 2026 the file name changed from `27-HIGH-LOCAL` to `27-LOW-LOCAL` to match the evidence. The demonstrated result is a local heap-buffer overflow in the real upstream parser. Source and packaging show that the function is reachable before the privilege drop in a setuid-root binary, but **no privilege escalation or cross-qube impact was demonstrated**. Treat this as a memory-safety fix, not a proven local-root exploit.

On 18 December 2026 we corrected the claim that nobody had rebuilt the full daemon or RPM or run the setuid binary live. The bare-metal runs of 12 and 16 December 2026 did both, with installed RPM builds started by hand as the desktop user. A root exploit has still not been demonstrated.

## Review records

<details>
<summary>The fourth-pass review, the reproducer and the traces (links)</summary>

The reports are [`w1-m2-guid-pacat-vchan`](../../verification/adversarial-review/fourth-pass/w1-m2-guid-pacat-vchan-result.json) and [`w2-5-dom0-c-binaries`](../../verification/adversarial-review/fourth-pass/w2-5-dom0-c-binaries-result.json), which found the bug independently. The hostile verifier [`v-w1-m1m2`](../../verification/adversarial-review/fourth-pass/v-w1-m1m2-verdict.json) confirmed it as `CONFIRMED_WITH_ASAN_UBSAN`.

The reproducer is the [real-source regression](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py), recorded in [Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt), with the earlier [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt).

</details>

[i11330]: https://github.com/QubesOS/qubes-issues/issues/11330
[pr191]: https://github.com/QubesOS/qubes-gui-daemon/pull/191
[proof191]: ../../proofs/QubesOS__qubes-gui-daemon__191/README.md
[proof191rev]: ../../proofs/QubesOS__qubes-gui-daemon__191-revision/README.md

Models used: finding and verification by Gemini 4 Neon, live runs by Claude Opus 5.5, older patches by a model the records don't name, pull request revision by Claude Opus 5.5, its review by GPT 6.3 Astra, text by Claude Opus 5.5.
