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

[collapsed: The allocation bug in parse_cmdline_prop()]

[collapsed: What qubes-guid does as root before it drops privileges]

[collapsed: Lines from the real-source regression run (Trace 24)]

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

[collapsed: What the check found for each bug, the proof files and the command to re-run it]

## Corrections to this page

On 2 December 2026 the scope was corrected, and on 12 December 2026 the file name changed from `27-HIGH-LOCAL` to `27-LOW-LOCAL` to match the evidence. The demonstrated result is a local heap-buffer overflow in the real upstream parser. Source and packaging show that the function is reachable before the privilege drop in a setuid-root binary, but **no privilege escalation or cross-qube impact was demonstrated**. Treat this as a memory-safety fix, not a proven local-root exploit.

On 18 December 2026 we corrected the claim that nobody had rebuilt the full daemon or RPM or run the setuid binary live. The bare-metal runs of 12 and 16 December 2026 did both, with installed RPM builds started by hand as the desktop user. A root exploit has still not been demonstrated.

## Review records

[collapsed: The fourth-pass review, the reproducer and the traces (links)]

[i11330]: https://github.com/QubesOS/qubes-issues/issues/11330
[pr191]: https://github.com/QubesOS/qubes-gui-daemon/pull/191
[proof191]: ../../proofs/QubesOS__qubes-gui-daemon__191/README.md
[proof191rev]: ../../proofs/QubesOS__qubes-gui-daemon__191-revision/README.md

Models used: finding and verification by Gemini 4 Neon, live runs by Claude Opus 5.5, older patches by a model the records don't name, pull request revision by Claude Opus 5.5, its review by GPT 6.3 Astra, text by Claude Opus 5.5.
