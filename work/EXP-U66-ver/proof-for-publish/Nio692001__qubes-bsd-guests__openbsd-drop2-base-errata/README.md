# OpenBSD drop 2 template: the same base system, still without the published OpenBSD errata

Drop 2 ships the drop 1 base system unchanged. It has none of OpenBSD's published patches either, and this folder holds the checks that show it. Drop 1 has its own record on [the drop 1 page](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md), including the run in which the template's own updater installs all 35 patches.

Target: [Nio692001/qubes-bsd-guests](https://github.com/Nio692001/qubes-bsd-guests) release `openbsd-drop2`. Its source commit is `7824c4da4eaa4ec72137f46003bce1b0fcde88e0`, the head of the default branch on 15 Dec 2026. Package `qubes-template-openbsd-8-8.0.2-1.noarch.rpm`, sha256 `c72c80da073f683843b7efb3fff7e4b983e866f044cc8b1d1918f95b1289fde8`.

## What each claim rests on

| Claim | Log | Kind of observation |
|---|---|---|
| The release signatures and the package hash check out | [logs/static-drop2.log](logs/static-drop2.log), section "release files" | file check on an analysis host |
| `/var/syspatch` in the image is empty | [logs/static-drop2.log](logs/static-drop2.log), section "image root" | image read on an analysis host |
| The base libc, libz and libXpm and the static Qubes binaries `qubes-img-rgba` and `qgui-xwin` have the same sha256 as in drop 1 | [logs/static-drop2.log](logs/static-drop2.log), section "sha256", against the drop 1 page | file check on an analysis host |
| The shipped libc compares against `0x402` in `unpack_dname`, and so do the two static binaries that aren't stripped, `qubes-img-rgba` and `qubes-set-monitor-layout` (rebuilt for drop 2). The libc in OpenBSD's signed archive for erratum 015 compares against `0x100` | [logs/static-drop2.log](logs/static-drop2.log), section "resolver bound" | file comparison; the archive's list is signed with the OpenBSD 8.0 syspatch key that ships in the template |
| In the running template `syspatch -l` lists nothing, and `syspatch -c` offers 17 patches, among them all nine userland errata (002, 005, 006, 007, 010, 011, 013, 015, 020). The boot log says the update check is "off for this qube: not started", and dom0 shows no pending update | [logs/template-drop2.log](logs/template-drop2.log) | live run, nested Qubes OS 4.3.2 |
| The README at this commit still lists OpenBSD as "8.0, errata up to 035" | [README.md line 23](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md#L23) | source |
| OpenBSD's errata list for 8.0 still ends at 035, and erratum 015 is "a buffer overflow in the libc stub DNS resolver" | [logs/static-drop2.log](logs/static-drop2.log), section "OpenBSD's signed syspatch list" | OpenBSD's page and signed patch list, fetched 15 Dec 2026 |

## What drop 2 changed here

Login shells in the template now get the Qubes updates proxy, so `syspatch` run from a root login shell reaches OpenBSD's mirrors by hand. The template's updater and its update check changed only in comments since drop 1. The update check still starts only when the qubesdb key `/qubes-service/qubes-update-check` is 1 ([etc/rc.d/qubes_update_check lines 12-14](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14)), and dom0 sets no such key by default. `qubes-set-monitor-layout` was rebuilt, and it still carries its own copy of the unpatched resolver.

`syspatch -c` offers 17 patches here, where the drop 1 runs saw 35. It skips a patch when none of the patch's files exist on the system. This image has no stock kernel such as `/bsd`, so most patches that touch only the stock kernel drop out. The template boots the Xen kernel, which the project builds with the kernel errata.

## Where the runs ran

- Analysis host: an Ubuntu machine that read the package and the image and compared files. It ran no Qubes OS.
- Nested Qubes OS 4.3.2: Qubes OS 4.3.2 in a KVM machine, `qubes-core-dom0` 4.3.53-1, `qubes-core-admin-client` 4.3.36-1, Xen 4.19.6, dom0 kernel 6.18.66-2. KSM was on at the outer host, so memory pages may have been merged. No claim here depends on memory or timing. The template started slowly there. The start inside `qvm-template install` timed out after 120 s, and that template didn't start again afterwards. So the run reinstalled it with `qvm-template install --skip-start`, and its first boot reached qrexec in 136 s.

## Names and edits

The machines are shared, so the logs replace the analysis host's name with `analysis-host`, shorten local paths to `./work`, and remove boot IDs. The template keeps its real name, `openbsd-8`. The static log was cut to the sections this page uses. The cut sections belong to findings that are not security issues and stay in our tracker.

## Limits

- No exploit was written or run. The vulnerabilities are OpenBSD's published errata, not findings of ours.
- What the resolver overflow allows was not analysed.
- The update run was not repeated on drop 2. The base files and the updater's code are the same as in drop 1, where the updater installed every patch that `syspatch` offered.

Models used: first finding by Claude Fable 5.2, drop 2 check by Gemini 4 Neon, verification and page by Claude Opus 5.5.
