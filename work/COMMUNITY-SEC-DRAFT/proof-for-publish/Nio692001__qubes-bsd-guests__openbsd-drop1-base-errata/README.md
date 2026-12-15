# OpenBSD drop 1 template: base system without the published OpenBSD errata, test record

The OpenBSD 8.0 base system in this template has none of OpenBSD's published patches installed, and this folder holds the logs that show it.

Target: [Nio692001/qubes-bsd-guests](https://github.com/Nio692001/qubes-bsd-guests) release `openbsd-drop1`. Its source commit is `2394eb61fc8ed344264e222c86eb3087f40e5c7c`, which was still the head of the default branch on 14 Dec 2026. Package `qubes-template-openbsd-8-8.0.1-1.noarch.rpm`, sha256 `5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2`.

## What each claim rests on

| Claim | Log | Kind of observation |
|---|---|---|
| The release signatures and the package check out | [logs/second-run-01-release-signatures.log](logs/second-run-01-release-signatures.log) | file check on an analysis host |
| `/var/syspatch` in the image is empty, and all 785 regular files in the base system directories have the same date, 2026-10-07 | [logs/first-run-02-image-inspection.log](logs/first-run-02-image-inspection.log), lines 271-293 | image read on an analysis host |
| The Xen kernel package is built with the 26 kernel errata up to 035 | [logs/first-run-02-image-inspection.log](logs/first-run-02-image-inspection.log), lines 306-310 | image read on an analysis host |
| The shipped libc compares against `0x402` in `unpack_dname`, the libc of OpenBSD's signed 015 archive against `0x100`. `qubes-img-rgba`, `qubes-set-monitor-layout` and `qgui-xwin` are static; the two that are not stripped carry the `0x402` compare | [logs/second-run-02-file-comparison.log](logs/second-run-02-file-comparison.log), lines 14-16 and 40-61 | file comparison on an analysis host |
| In the shipped template `syspatch -l` lists nothing and `syspatch -c` offers 35 patches; the updater, `qubes.InstallUpdatesGUI`, installs all 35; afterwards the four library and server files have new hashes, and the three static Qubes binaries keep theirs | [logs/second-run-05-full-update.log](logs/second-run-05-full-update.log), commands in [scripts/second-run-05-full-update.sh](scripts/second-run-05-full-update.sh) | live run, nested Qubes OS 4.3.2 |
| Started right after boot, the updater stops with exit 24 while `reorder_kernel` runs | [logs/second-run-03-update-right-after-boot.log](logs/second-run-03-update-right-after-boot.log), lines 51-57, commands in [scripts/second-run-03-update-right-after-boot.sh](scripts/second-run-03-update-right-after-boot.sh) | live run, nested Qubes OS 4.3.2 |
| The boot log of the template says the `qubes-update-check` service is off, and `qubesdb-read` in dom0 finds no `/qubes-service/qubes-update-check` key | [logs/second-run-04-bare-metal.log](logs/second-run-04-bare-metal.log), lines 107, 115 and 179-181, commands in [scripts/second-run-04-bare-metal.sh](scripts/second-run-04-bare-metal.sh) | live run, bare-metal Qubes OS 4.3.2 |
| An earlier run installed the patches too, and a qube created from the updated template started; these logs show each command above its output | [logs/first-run-16-update.log](logs/first-run-16-update.log), [logs/first-run-20-qube-from-updated-template.log](logs/first-run-20-qube-from-updated-template.log) | live run, nested Qubes OS 4.3.2 |
| OpenBSD's errata list for 8.0, and the patch for erratum 015, which says to rebuild libc and statically linked programs | [logs/openbsd-errata80.txt](logs/openbsd-errata80.txt), [logs/openbsd-erratum-015-patch.txt](logs/openbsd-erratum-015-patch.txt) | copies of OpenBSD's published files, 14 Dec 2026 |

The libc comparison is between the shipped file and the file in OpenBSD's archive. The template has no disassembler, so the run after the update didn't disassemble its libc. In that run `syspatch -l` lists `015_libcasr` as installed.

## The missing userland errata

Nine of OpenBSD's 35 errata for 8.0 touch the userland: 002_nsd, 005_dbupdate, 006_isakmpd, 007_xlibs, 010_xserver, 011_zlib, 013_libressl, 015_libcasr and 020_xfontlibs. OpenBSD labels seven of them "SECURITY FIX", all but 006 and 013 ([logs/openbsd-errata80.txt](logs/openbsd-errata80.txt)). The kernel package carries the other 26.

Erratum 015 is "a buffer overflow in the libc stub DNS resolver". Its patch changes one bound in `unpack_dname()` in `lib/libc/asr/asr_utils.c`, the function that copies a name out of a DNS packet ([logs/openbsd-erratum-015-patch.txt](logs/openbsd-erratum-015-patch.txt)).

The README lists OpenBSD as "8.0, errata up to 035" ([README.md line 23](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/README.md#L23)), which holds for the kernel package.

The tester guide says that X and its libraries "are only updated with a new template package" ([docs/TESTER-GUIDE.md line 74](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/docs/TESTER-GUIDE.md#L74)). In the update run `syspatch` installed 007_xlibs, 010_xserver and 020_xfontlibs.

## The update check

The template's `qubes_update_check` starts only when the qubesdb key `/qubes-service/qubes-update-check` is 1 ([etc/rc.d/qubes_update_check lines 12-14](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14)). Its comment says "dom0 turns it on by default" (line 4). dom0 of Qubes OS 4.3.2 wrote no such key in the bare-metal run. The Linux agent turns the service on by default for app qubes and templates and lets a dom0 key override that ([vm-systemd/qubes-sysinit.sh lines 11-12](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L11-L12) and [lines 66-80](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L66-L80)).

## Where the runs ran

- Analysis host: an Ubuntu machine that read the package and the image and compared files. It ran no Qubes OS.
- Nested Qubes OS 4.3.2: Qubes OS 4.3.2 in a KVM machine, `qubes-core-dom0` 4.3.53-1, Xen 4.19.6. KSM was on at the outer host, so memory pages may have been merged. The template took 122 to 218 s to start there, against 25 s on bare metal, so the window in which the updater stops with exit 24 is probably shorter on fast hardware.
- Bare-metal Qubes OS 4.3.2: `qubes-core-dom0` 4.3.53-1, Xen 4.19.6, KSM off (`ksm_run=0`).

## Names and edits

The machines are shared, so the runs used unique names. The logs replace them with role names, for example `analysis-host` for the analysis host and `dom0` for dom0. Boot IDs are removed. Section titles that named internal finding numbers were shortened. The title of the log of the qube created after the update was rewritten: the run created that qube as a net qube to try that role, which this report doesn't use. Three logs were cut. The file comparison stops before a section about the kernel. The bare-metal run stops before a test of a net qube. The log of the qube created after the update stops before a network test. Those sections belong to findings that are not security issues and stay in our tracker. Some logs still hold other sections, for example account and firewall checks in the image inspection. This report doesn't use them. The scripts of the second run come from the run record, with the same name replacements. The bare-metal script stops where its log stops. Nothing else in the logs or scripts was edited.

## Limits

- No exploit was written or run. The vulnerabilities are OpenBSD's published errata, not findings of ours.
- What the resolver overflow allows was not analysed.
- No change to the build recipe was built or tested. The tested way out for testers is the template's own updater.

Models used: finding and first run by Claude Fable 5.2, second run and file comparison by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, page by Claude Opus 5.5.
