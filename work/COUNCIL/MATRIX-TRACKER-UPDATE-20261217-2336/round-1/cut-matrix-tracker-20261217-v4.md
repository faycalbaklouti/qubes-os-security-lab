**Our audit's unresolved security findings (updated 17 Dec, 23:36 UTC)**

We rechecked every item against GitHub, public list archives and our mail. Of 102 confirmed findings, 12 are fixed upstream and 3 have merged fixes awaiting stable release. Of the other 87, 19 have fixes under review, 14 got a maintainer reply or triage but no fix, 52 await a response and 2 remain unreported. All findings and evidence: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/UPSTREAM-STATUS.md

### High (4)

| Finding | Where | State |
|---|---|---|
| The published Arch Linux template contains its pacman master secret key | QubesOS/qubes-issues#11350, QubesOS/qubes-builder-archlinux#83, QubesOS/qubes-core-agent-linux#712 | Fix under review: DemiMarie asked and we answered on 16 Dec |
| Heads: untrusted boot media reach eval and a cpio path traversal in the initrd, and Restricted Boot allows unsigned ISOs | linuxboot/heads#2280, linuxboot/heads#2295 | Under review: the maintainer opened a draft fix on 15 Dec |
| Xen ioreq: a freed host page stays mapped in a stubdomain | QubesOS/qubes-issues#11325, QubesOS/qubes-vmm-xen#227 | Qubes will apply the official Xen patch when available. No Xen reply or advisory yet |
| qubes-os-helper: copying a folder or Salt formula from a qube lets the qube write other files into dom0 | Gizooyx/qubes-os-helper#1, Gizooyx/qubes-os-helper#2 | No reaction yet |

### Medium (30 reported)

| Finding | Where | State |
|---|---|---|
| Fresh installs trust the devel and community-templates RPM keys for dom0 updates | QubesOS/qubes-issues#11404, QubesOS/qubes-core-admin-linux#254 | Fix merged for R4.4 on 15 Dec. marmarek plans the R4.3 backport after more testing |
| Initial setup ignores unticking "Automatically accept USB keyboard" | QubesOS/qubes-issues#11408, QubesOS/qubes-anaconda-addon#30 | Fix merged 16 Dec. No R4.3 package yet |
| Named disposables lose their disposable template's firewall rules after qubesd restarts | QubesOS/qubes-issues#11318, QubesOS/qubes-core-admin#1000 | Under review: we revised the fix on 16 Dec after ben-grande's review |
| Expired firewall rules still apply after a qubesd restart | QubesOS/qubes-issues#11319, QubesOS/qubes-core-admin#999 | marmarek requested changes on 11 Dec. Our 15 Dec revision awaits his review |
| A qube can keep recording from a detached microphone by reading slowly | QubesOS/qubes-issues#11368, QubesOS/qubes-gui-daemon#198 | Fix under review: DemiMarie commented on 14 Dec, no formal review yet |
| An untrusted backup qube named `disp-mgmt-<target>` gets root in `<target>` through qubesctl | QubesOS/qubes-issues#11412, QubesOS/qubes-mgmt-salt#50 | Fix under review: marmarek queued openQA on 16 Dec; results arrived 17 Dec |
| `qubes.OpenURL` starts local programs in Windows qubes with Qubes Windows Tools | QubesOS/qubes-issues#11363, QubesOS/qubes-core-agent-windows#20 | omeg approved the fix on 10 Dec; not merged |
| `qubes.OpenInVM` runs batch files in Windows qubes with Qubes Windows Tools | QubesOS/qubes-issues#11364, QubesOS/qubes-core-agent-windows#21 | Under review: omeg proposed an alternative on 14 Dec. We sent its test results on 16 Dec |
| Preloaded disposables keep stale firewall rules and tags after template changes | QubesOS/qubes-issues#11372, QubesOS/qubes-core-admin#1015 | Fix under review: ben-grande wrote "Looks alright" on 16 Dec |
| The installer's default boot entry runs `/ks.cfg` and unsigned driver updates from any OEMDRV volume | QubesOS/qubes-issues#11406, QubesOS/qubes-anaconda#43 | fepitre approved the fix on 16 Dec; not merged |
| dom0 boots an untrusted root file system from a second disk or an SD card | QubesOS/qubes-issues#11407, QubesOS/qubes-core-admin-linux#255 | Fix under review: our 15 Dec revision adds the no-hostonly mode marmarek requested |
| Changing an HVM's net qube leaves its stubdomain on the old net qube | QubesOS/qubes-issues#6829, QubesOS/qubes-core-admin#1029 | Under review: marmarek's requested libxl and stubdomain fix is in QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78. On 17 Dec we sent ben-grande the regression tests and opened draft QubesOS/qubes-core-admin#1044 as he requested. We asked what a Windows test should expect. That evening he objected to the approach, and we revised the draft |
| split-ssh on a Fedora vault loads keys without their `.ssh-add-option` limits | QubesOS/qubes-issues#11396, QubesOS/qubes-app-linux-split-ssh#3 | Fix under review: the 16 Dec revision addresses DemiMarie's 14 Dec request |
| Mirage firewall: a DNS-only rule with `proto=` lets a qube send to any address and port | mirage/qubes-mirage-firewall#238, mirage/qubes-mirage-firewall#243 | Under review: the maintainer's fix passed our test, still unmerged |
| Qube Manager and Template Manager decode images supplied by a qube | QubesOS/qubes-manager#488 | marmarta closed it unmerged on 15 Dec and asked for a shorter version. On 16 Dec we rewrote it and requested reopening |
| A qube's popup can cover the qrexec confirmation prompt while it retains keyboard focus | QubesOS/qubes-issues#6768 | On 17 Dec marmarek said restarting the prompt's one-second wait while a qube window covers it is probably better. No fix yet |
| A Windows qube can leak memory to its block-device provider when the sector size changes | QubesOS/qubes-issues#11420, https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html | andrewdavidwong labelled it on 17 Dec. No fix yet |
| Existing connections survive a new firewall rule that blocks a port range or ICMP | QubesOS/qubes-issues#11321, QubesOS/qubes-core-agent-linux#704 | No reaction yet |
| split-gpg2 lets a client qube sign with an RSA subkey by requesting decryption | QubesOS/qubes-issues#11366, QubesOS/qubes-app-linux-split-gpg2#43 | No reaction yet |
| qvm-create-windows-qube's `install.sh` installs code from an unsigned commit into dom0 | QubesOS/qubes-issues#11392, QubesOS/qvm-create-windows-qube#102 | No reaction yet |
| `zpool import -a` in dom0 imports a ZFS pool from a qube's volume | QubesOS/qubes-issues#11424, QubesOS/qubes-zfs#5 | No reaction yet |
| `qubes-open` runs a `.desktop` file sent through `qubes.OpenInVM`, even with `--view-only` | QubesOS/qubes-core-agent-linux#715 | No reaction yet |
| The 4.2 to 4.3 upgrade adds a qube's disk to dom0's LVM devices file | QubesOS/qubes-dist-upgrade#26 | No reaction yet |
| qrexec passes the requested target, not the resolved one, to the RemoteVM transport | QubesOS/qubes-core-qrexec#263 | No reaction yet |
| Under opt-in onion-grater profiles, a workstation sees other workstations' onion services | Whonix/onion-grater#15, Whonix/onion-grater#16 | No reaction yet |
| shaker serves every repository over `qubes.Git`, not only the one named in the call | unman/shaker#36 | No reaction yet |
| The OpenBSD template ships an unpatched DNS resolver, and its update check is off | Nio692001/qubes-bsd-guests#1 | No reaction yet |
| SecureDrop Workstation: the keyboard function of a USB storage device reaches sd-devices without a prompt | Report mailed to the SecureDrop security team on 17 Dec | No reply yet |
| An HVM guest can crash Xen by racing reads of its MSI-X table against MSI-X disable | Report mailed to the Xen security team on 17 Dec | No reply yet |
| virglrenderer amdgpu: a blob size is not checked against its buffer (Qubes OS is not affected) | RFC patch by mail, 16 Dec | No reply yet |

### Low (37 reported)

| State | Where |
|---|---|
| Fix under review (4) | QubesOS/qubes-builder-gentoo#15, QubesOS/qubes-core-admin-client#546, mirage/qubes-mirage-firewall#244, QubesOS/qubes-issues#11398 (its fix QubesOS/qubes-app-linux-split-gpg#125 opened on 17 Dec) |
| Maintainer answer, no fix (2) | QubesOS/qubes-core-admin#1013 (ben-grande asks for paranoid-mode documentation first), linuxboot/heads#1600 (an older report by someone else) |
| No reaction yet (31) | QubesOS/qubes-issues#11358, QubesOS/qubes-ansible#60, QubesOS/qubes-ansible-collections#5, QubesOS/qubes-issues#11371, QubesOS/qubes-issues#11374, QubesOS/qubes-issues#11387, QubesOS/qubes-core-agent-linux#714, QubesOS/qubes-issues#11413, QubesOS/qubes-core-admin#1036, QubesOS/qubes-doc#1787, QubesOS/qubes-doc#1788, QubesOS/openqa-tests-qubesos#70, QubesOS/qubes-issues#11416, QubesOS/qubes-core-admin#1042, QubesOS/qubes-issues#11422, QubesOS/qubes-issues#11423, BawdyAnarchist/quBSD#13, arkenoi/qubes-win-idd-driver#10, arkenoi/qubes-dispvm-fetch#1, alex-schose/qubes-mcp#2, alex-schose/qubes-mcp#3, alex-schose/qubes-mcp#4, slchris/qubes-salt-config#98, slchris/qubes-air#123, fwupd/fwupd#11617, all on 17 Dec: the SeaBIOS report and igb RFC series by mail, three reports mailed to the Xen security team and a xen-netback crash at guest disconnect reported to that team, which also affects Linux 6.12 when the backend bridges guest traffic, but not the routed net qubes of Qubes R4.3 on that kernel: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/main/proofs/torvalds__linux__xen-netback-zerocopy-teardown |

### Not rated (17 reported)

We sent these reports on 10–12 and 16 Dec before assigning priorities.

| State | Findings |
|---|---|
| Fix merged, not released (1) | Wyng archive swap: fixed in 08beta and 09alpha, https://codeberg.org/tasket/wyng-backup/issues/311 |
| Fix under review (1) | Windows PV xenvif: Tu Dinh's own series fixes it, not applied yet, https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00046.html |
| Maintainer answer, no fix (8) | The Xen security team privately acknowledged all four 16 Dec reports; xenstored watch stall (Qubes takes it from Xen point releases, QubesOS/qubes-vmm-xen#229); privcmd `mremap()` (the Xen security team answered privately); usbip (declined by Greg Kroah-Hartman); Alpine `git-remote-qubes` (the author declined privately) |
| No reaction yet (7) | Xen `bind_pt_irq`, C xenstored after `XS_RELEASE`, Viridian timer overflow, xen-netback control ring, xen-netfront double read, privcmd `mmap_resource`, QEMU xen-usb |

We're finishing checks on 2 unreported findings (1 medium, 1 not rated): a Xen grant-table report and a note to the author of a Qubes Forum guide. The latest upstream fix came on 17 Dec with QSB-132. With gui-daemon 4.3.21, now in the R4.3 security-testing repository, a qube can no longer cover its own window's title bar and coloured frame. Two others reached stable in gui-daemon 4.3.20 on 16 Dec, and fepitre's two builder fixes merged that day.

The Xen security team said the behaviour we reported on 17 Dec is intentional, not a security issue: `spec-ctrl=ibpb-entry` leaves PV guests without IBPB under FRED. We closed the finding and excluded it from the counts.
