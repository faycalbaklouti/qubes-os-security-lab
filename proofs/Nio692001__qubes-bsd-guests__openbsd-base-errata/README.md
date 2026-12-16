# OpenBSD template, drops 1 and 2: OpenBSD's published errata missing, and an update check that doesn't start

The OpenBSD 8.0 base system in the templates of drop 1 and drop 2 has none of OpenBSD's published patches installed. The template's update check doesn't start with the default settings of dom0, so the template doesn't tell dom0 that the patches are waiting. This folder holds the logs that show both, and the template's own updater installing the patches on drop 1.

Target: [Nio692001/qubes-bsd-guests](https://github.com/Nio692001/qubes-bsd-guests).

| Release | Source commit | Package | SHA-256 of the package |
|---|---|---|---|
| `openbsd-drop1` | `2394eb61fc8ed344264e222c86eb3087f40e5c7c` | `qubes-template-openbsd-8-8.0.1-1.noarch.rpm` | `5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2` |
| `openbsd-drop2` | `7824c4da4eaa4ec72137f46003bce1b0fcde88e0`, the head of the default branch on 15 Dec 2026 | `qubes-template-openbsd-8-8.0.2-1.noarch.rpm` | `c72c80da073f683843b7efb3fff7e4b983e866f044cc8b1d1918f95b1289fde8` |

## What each claim rests on

Drop 2:

| Claim | Log | Kind of observation |
|---|---|---|
| The release signature and the package hash check out | [logs/drop2-static-checks.log](logs/drop2-static-checks.log), section "release files" | file check on an analysis host |
| `/var/syspatch` in the image is empty | [logs/drop2-static-checks.log](logs/drop2-static-checks.log), section "image root" | image read on an analysis host |
| `libc.so.104.0`, `libz.so.7.2`, `libXpm.so.10.0` and `qubes-img-rgba` have the SHA-256 hashes of the drop 1 image, and `qubes-set-monitor-layout` differs from the drop 1 file | [logs/drop2-static-checks.log](logs/drop2-static-checks.log), section "base libraries and static helpers", against the drop 1 hashes in [logs/second-run-02-file-comparison.log](logs/second-run-02-file-comparison.log) (libc) and [logs/second-run-05-full-update.log](logs/second-run-05-full-update.log) (the others, "hashes before") | file comparison on an analysis host |
| The shipped libc compares against `0x402` in `unpack_dname`, and so do `qubes-img-rgba` and the drop 2 `qubes-set-monitor-layout`. The libc in OpenBSD's relink archive for erratum 015 compares against `0x100` | [logs/drop2-static-checks.log](logs/drop2-static-checks.log), sections "OpenBSD's signed syspatch list" and "resolver bound" | file comparison; the archive's hash is on OpenBSD's list signed with the 8.0 syspatch key that ships in the template |
| The first installation timed out during startup, so the template was reinstalled with `qvm-template install --skip-start` | [logs/drop2-reinstall.log](logs/drop2-reinstall.log) | live run, nested Qubes OS 4.3.2 |
| In the running template `syspatch -l` lists nothing, and `syspatch -c`, run from a root login shell, offers 17 patches, all nine userland errata among them. The template's qubesdb has no `/qubes-service/qubes-update-check` key, its boot log says the update check is "off for this qube: not started", and dom0 shows no `updates-available` feature for it. `check_updates_vm` is `True` | [logs/drop2-template-checks.log](logs/drop2-template-checks.log), commands in [scripts/drop2-template-checks.sh](scripts/drop2-template-checks.sh) | live run, nested Qubes OS 4.3.2 |

Drop 1:

| Claim | Log | Kind of observation |
|---|---|---|
| The release signatures and the package check out | [logs/second-run-01-release-signatures.log](logs/second-run-01-release-signatures.log) | file check on an analysis host |
| `/var/syspatch` in the image is empty, and all 785 regular files in the base system directories have the same date, 2026-10-07 | [logs/first-run-02-image-inspection.log](logs/first-run-02-image-inspection.log), lines 271-293 | image read on an analysis host |
| The Xen kernel package is built with the 26 kernel errata up to 035 | [logs/first-run-02-image-inspection.log](logs/first-run-02-image-inspection.log), lines 306-310 | image read on an analysis host |
| The shipped libc compares against `0x402` in `unpack_dname`, the libc of OpenBSD's signed 015 archive against `0x100`. `qubes-img-rgba`, `qubes-set-monitor-layout` and `qgui-xwin` are static; the two that are not stripped carry the old bound, `0x402` | [logs/second-run-02-file-comparison.log](logs/second-run-02-file-comparison.log), lines 14-16 and 40-61 | file comparison on an analysis host |
| In the shipped template `syspatch -l` lists nothing and `syspatch -c` offers 35 patches. dom0's `updates-available` feature is unset until a manual run of the template's check sets it. The updater, `qubes.InstallUpdatesGUI`, installs all 35. Afterwards the four library and server files have new hashes, and the three static Qubes binaries keep theirs | [logs/second-run-05-full-update.log](logs/second-run-05-full-update.log), commands in [scripts/second-run-05-full-update.sh](scripts/second-run-05-full-update.sh) | live run, nested Qubes OS 4.3.2 |
| Started right after boot, the updater stops with exit 24 while `reorder_kernel` runs | [logs/second-run-03-update-right-after-boot.log](logs/second-run-03-update-right-after-boot.log), lines 51-57, commands in [scripts/second-run-03-update-right-after-boot.sh](scripts/second-run-03-update-right-after-boot.sh) | live run, nested Qubes OS 4.3.2 |
| The boot log of the template says the `qubes-update-check` service is off, and `qubesdb-read` in dom0 finds no `/qubes-service/qubes-update-check` key | [logs/second-run-04-bare-metal.log](logs/second-run-04-bare-metal.log), lines 107, 115 and 179-181, commands in [scripts/second-run-04-bare-metal.sh](scripts/second-run-04-bare-metal.sh) | live run, bare-metal Qubes OS 4.3.2 |
| An earlier run installed the patches too, and a qube created from the updated template started; these logs show each command above its output; commands in [scripts/first-run-16-update.sh](scripts/first-run-16-update.sh) | [logs/first-run-16-update.log](logs/first-run-16-update.log), [logs/first-run-20-qube-from-updated-template.log](logs/first-run-20-qube-from-updated-template.log) | live run, nested Qubes OS 4.3.2 |
| OpenBSD's errata list for 8.0, and the patch for erratum 015, which says to rebuild libc and statically linked programs | [logs/openbsd-errata80.txt](logs/openbsd-errata80.txt), [logs/openbsd-erratum-015-patch.txt](logs/openbsd-erratum-015-patch.txt) | copies of OpenBSD's published files, 14 Dec 2026 |

Code in dom0 and in the agents:

| Claim | Source | Kind of observation |
|---|---|---|
| dom0 writes the feature `service.qubes-update-check` only to turn the check off, for a new qube when `check_updates_vm` is false | [qubes/vm/qubesvm.py lines 1306-1309](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L1306-L1309) | source, qubes-core-admin at `fb2b66d8` |
| The Linux agent turns the check on by default for app qubes, templates and net qubes, and dom0 can turn it off with the key | [vm-systemd/qubes-sysinit.sh lines 9-12](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L9-L12), [lines 30-39](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L30-L39) and [lines 66-82](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L66-L82) | source, qubes-core-agent-linux at `573c5c05` |
| The update widget says "New updates are available" for a qube only when the qube's `updates-available` feature is set | [qui/tray/updates.py lines 259-270](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/tray/updates.py#L259-L270) and [qui/utils.py lines 94-106](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/utils.py#L94-L106) | source, qubes-desktop-linux-manager at `364dc8a9` |
| The Qubes Update tool preselects the qubes that `qubes-vm-update --dry-run` selects: qubes with `updates-available` set, and Linux qubes whose last update check is older than the stale limit, 7 days by default | [qui/updater/intro_page.py lines 129-163](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/updater/intro_page.py#L129-L163), [vmupdate/vmupdate.py lines 340-393](https://github.com/QubesOS/qubes-core-admin-linux/blob/2532b67d2b53c8fd70f602c180edbab4c949d0a2/vmupdate/vmupdate.py#L340-L393) with the 7-day default on [line 31](https://github.com/QubesOS/qubes-core-admin-linux/blob/2532b67d2b53c8fd70f602c180edbab4c949d0a2/vmupdate/vmupdate.py#L31), and [vmupdate/utils.py lines 89-108](https://github.com/QubesOS/qubes-core-admin-linux/blob/2532b67d2b53c8fd70f602c180edbab4c949d0a2/vmupdate/utils.py#L89-L108) | source, qubes-desktop-linux-manager at `364dc8a9`, qubes-core-admin-linux at `2532b67d` |
| The OpenBSD agent asks dom0 to set the feature `os` to the output of `uname -s` | [10-qubes-agent-features.sh line 16](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/qubes/post-install.d/10-qubes-agent-features.sh#L16) | source, qubes-bsd-guests at `7824c4d` |

## The missing userland errata

Nine of OpenBSD's 35 errata for 8.0 touch the userland: 002_nsd, 005_dbupdate, 006_isakmpd, 007_xlibs, 010_xserver, 011_zlib, 013_libressl, 015_libcasr and 020_xfontlibs. OpenBSD labels seven of them "SECURITY FIX", all but 006 and 013 ([logs/openbsd-errata80.txt](logs/openbsd-errata80.txt)). 005_dbupdate adds the `dbupdate` tool and an updated `/etc/ssl/cert.pem`. In drop 1 the kernel package carries the other 26. The drop 2 kernel wasn't checked for this.

Erratum 015 is "a buffer overflow in the libc stub DNS resolver". Its patch changes one bound in `unpack_dname()` in `lib/libc/asr/asr_utils.c`, the function that copies a name out of a DNS packet ([logs/openbsd-erratum-015-patch.txt](logs/openbsd-erratum-015-patch.txt)).

The README of both drops lists OpenBSD as "8.0, errata up to 035" ([drop 1](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/README.md?plain=1#L23), [drop 2](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md?plain=1#L23)). That holds for the drop 1 kernel package.

The drop 2 tester guide says that X and its libraries "are only updated with a new template package" ([docs/TESTER-GUIDE.md line 85](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L85), also [lines 67-68](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L67-L68)). The drop 1 guide says the same ([line 74](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/docs/TESTER-GUIDE.md?plain=1#L74)). In the drop 1 update run `syspatch` installed 007_xlibs, 010_xserver and 020_xfontlibs, and the drop 2 template offers all three.

Drop 2 offers 17 patches where drop 1 offered 35. `syspatch` skips a patch when none of the patch's files exist on the system. The drop 2 image has no stock kernel such as `/bsd`, so most patches that touch only the stock kernel drop out. This reason was read from `/usr/sbin/syspatch` in the image, in its function `ls_missing`. No log here shows it.

## The update check

The template starts its update check only when the qubesdb key `/qubes-service/qubes-update-check` is 1. Both drops have the same test ([drop 1, lines 12-14](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14), [drop 2, lines 12-14](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14)). Its starter checks the key too ([qubes-late-start line 23](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start#L23)). The comment of the rc script says "dom0 turns it on by default" ([line 4](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L4)). But dom0 writes the feature behind this key only to turn the check off, and with dom0's defaults there is no key. In the runs on both drops dom0 had no such key.

With the default settings, the template doesn't report updates automatically. On drop 1, running the check by hand set `updates-available` to 1. Without that feature, the update widget shows no notice for the template. The Qubes Update tool doesn't preselect it either: its rule for qubes that haven't been checked recently counts only Linux qubes, and the OpenBSD agent reports its own system name. This part was read from the code in the table above. The runs didn't record the screen.

## Static Qubes programs

`qubes-img-rgba`, `qubes-set-monitor-layout` and `qgui-xwin` are statically linked. In both drops the first two, which are not stripped, carry the old bound, `0x402`, in their copy of `unpack_dname`. In drop 1, `qgui-xwin` is stripped, so its copy can't be found by name. The drop 2 copy of `qubes-set-monitor-layout` differs from drop 1 but still has the old bound. In the drop 1 update run the updater left all three files unchanged. No attack through these programs is claimed.

## Where the runs ran

- Analysis host: an Ubuntu machine that read the packages and the images and compared files. It ran no Qubes OS.
- Nested Qubes OS 4.3.2, drop 1: Qubes OS 4.3.2 in a KVM machine, `qubes-core-dom0` 4.3.53-1, Xen 4.19.6.
- Nested Qubes OS 4.3.2, drop 2: Qubes OS 4.3.2 in another KVM machine, `qubes-core-dom0` 4.3.53-1, `qubes-core-admin-client` 4.3.36-1, Xen 4.19.6, dom0 kernel 6.18.66-2 ([logs/drop2-environment.log](logs/drop2-environment.log)). The start inside `qvm-template install` timed out after 120 s, and that template didn't start again afterwards. So the run reinstalled it with `qvm-template install --skip-start` and started it once ([logs/drop2-reinstall.log](logs/drop2-reinstall.log)).
- Bare-metal Qubes OS 4.3.2, drop 1: `qubes-core-dom0` 4.3.53-1, Xen 4.19.6, KSM off (`ksm_run=0`).

KSM was on at the outer host of both nested machines, and no claim on this page depends on memory or timing.

## Names and edits

The machines are shared, so the runs used unique names. The logs replace them with role names, for example `analysis-host` for the analysis host and `dom0` for dom0. Boot IDs are removed. Section titles that named internal finding numbers were shortened. Two section titles of the first update log pointed to a note outside this report and named the updater of dom0, which the run didn't use. They were shortened, in the log and in its script. The title of the log of the qube created after the update was rewritten: the run created that qube as a net qube to try that role, which this report doesn't use. Three logs were cut. The file comparison stops before a section about the kernel. The bare-metal run stops before a test of a net qube. The log of the qube created after the update stops before a network test. Those sections belong to findings that are not security issues, so this report leaves them out. Some logs still hold other sections, for example account and firewall checks in the image inspection. This report doesn't use them. The scripts of the second run come from the run record, with the same name replacements. The bare-metal script stops where its log stops. In the bare-metal log, dom0 encodes the template name in one desktop file name. There the role name appears in the same encoding: `_openbsd_d8` for `openbsd-8`.

The drop 2 logs and scripts come from the drop 2 check. They shorten local paths to `./work`. The static log leaves out four sections that belong to other findings: the USB driver of the kernel, the source changes between the drops, the source-to-image check and the kernels in the image. `logs/drop2-environment.log` is the first section of the install log of that check. In the drop 2 template log and its script, internal labels are replaced. One section title is shortened to "test settings for X and the startup timeout". The guest script is now `guest-checks.sh`. Its two end markers are now `GUEST-CHECKS-END` and `CHECKS-DONE`. In `logs/drop2-reinstall.log` the paths of the package and key are shortened to `./`, and the line that takes the lock of the shared machine names no path. Nothing else in the logs or scripts was edited.

## Limits

- No exploit was written or run. The vulnerabilities are OpenBSD's published errata, not findings of ours.
- What the resolver overflow allows was not analysed.
- The template's updater was run on drop 1 only. Drop 2 has the same libc, libz and libXpm and offers 17 patches. Installing them there wasn't tried.
- What the update widget and the Qubes Update tool do for the template was read from their code, not seen on a screen.
- No change to the build recipe or to the agent was built or tested.

Models used: drop 1 finding and first run by Claude Fable 5.2, drop 1 second run and file comparison by Gemini 4 Neon, drop 2 finding by Gemini 4 Neon, drop 2 checks by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, page by Claude Opus 5.5.

<!-- models: Nio692001/qubes-bsd-guests#1 -->
## Models used for each step of Nio692001/qubes-bsd-guests#1

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | drop 1 Claude Fable 5.2, drop 2 Gemini 4 Neon (EXP-U54-BSD-GUESTS, from the issue's own model line) |
| verification | drop 1 Gemini 4 Neon, drop 2 Claude Opus 5.5 |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2 |
| text | Claude Opus 5.5 (prose_writer.py, this lane) |
<!-- /models: Nio692001/qubes-bsd-guests#1 -->
