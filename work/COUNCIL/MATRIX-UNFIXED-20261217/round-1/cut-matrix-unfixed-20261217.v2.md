**Our audit's unresolved security findings, highest priority first (corrected 17 Dec)**

@marmarek:invisiblethingslab.com @ben:invisiblethingslab.com, several entries in the first list were wrong or outdated. Around 02:30 UTC on 17 Dec, we rechecked every item against GitHub, mailing lists, our mail and each project's code. Of 98 confirmed findings, 11 are fixed upstream and 3 have a fix merged but not released. Of the other 84, 19 have a fix under review, 13 got a maintainer answer without a fix, 36 have no reaction yet and 16 are not reported yet. All findings and evidence: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/UPSTREAM-STATUS.md

### High (5)

| Finding | Where | State |
|---|---|---|
| A qube can cover its own window's title bar and coloured frame | QubesOS/qubes-issues#11351, QubesOS/qubes-gui-daemon#193 | Fix under review: marmarek reviewed it on 15 and 16 Dec. We sent the revision on 16 Dec |
| The published Arch Linux template contains its pacman master secret key | QubesOS/qubes-issues#11350, QubesOS/qubes-builder-archlinux#83, QubesOS/qubes-core-agent-linux#712 | Fix under review: DemiMarie asked and we answered on 16 Dec |
| Heads: untrusted boot media reach eval and a cpio path traversal in the initrd, and Restricted Boot allows unsigned ISOs | linuxboot/heads#2280, linuxboot/heads#2295 | Fix under review: the Heads maintainer opened his own draft fix on 15 Dec |
| Xen ioreq: a freed host page stays mapped in a stubdomain | QubesOS/qubes-issues#11325, QubesOS/qubes-vmm-xen#227 | Qubes will apply the official Xen patch when available. No reply from Xen and no advisory yet |
| qubes-os-helper: copying a folder or Salt formula from a qube lets the qube write other files into dom0 | Gizooyx/qubes-os-helper#1, Gizooyx/qubes-os-helper#2 | No reaction yet |

### Medium (26 reported)

| Finding | Where | State |
|---|---|---|
| Fresh installs trust the devel and community-templates RPM keys for dom0 updates | QubesOS/qubes-issues#11404, QubesOS/qubes-core-admin-linux#254 | Fix merged for R4.4 on 15 Dec. marmarek plans the R4.3 backport after more testing |
| Initial setup ignores unticking "Automatically accept USB keyboard" | QubesOS/qubes-issues#11408, QubesOS/qubes-anaconda-addon#30 | Fix merged 16 Dec. No R4.3 package yet |
| Named disposables lose their disposable template's firewall rules after qubesd restarts | QubesOS/qubes-issues#11318, QubesOS/qubes-core-admin#1000 | Fix under review: ben-grande reviewed it and we sent the revision on 16 Dec |
| Expired firewall rules still apply after a qubesd restart | QubesOS/qubes-issues#11319, QubesOS/qubes-core-admin#999 | Fix under review: marmarek requested changes on 11 Dec. Our 15 Dec revision awaits his review |
| A qube can keep recording from a detached microphone by reading slowly | QubesOS/qubes-issues#11368, QubesOS/qubes-gui-daemon#198 | Fix under review: DemiMarie commented on 14 Dec, no formal review yet |
| An untrusted backup qube named `disp-mgmt-<target>` gets root in `<target>` through qubesctl | QubesOS/qubes-issues#11412, QubesOS/qubes-mgmt-salt#50 | Fix under review: marmarek queued an openQA run on 16 Dec |
| `qubes.OpenURL` starts local programs in Windows qubes with Qubes Windows Tools | QubesOS/qubes-issues#11363, QubesOS/qubes-core-agent-windows#20 | Fix approved by omeg on 10 Dec, not merged yet |
| `qubes.OpenInVM` runs batch files in Windows qubes with Qubes Windows Tools | QubesOS/qubes-issues#11364, QubesOS/qubes-core-agent-windows#21 | Fix under review: omeg proposed another approach on 14 Dec, and we sent test results for it on 16 Dec |
| Preloaded disposables keep stale firewall rules and tags after template changes | QubesOS/qubes-issues#11372, QubesOS/qubes-core-admin#1015 | Fix under review: ben-grande wrote "Looks alright" on 16 Dec |
| The installer's default boot entry runs `/ks.cfg` and unsigned driver updates from any OEMDRV volume | QubesOS/qubes-issues#11406, QubesOS/qubes-anaconda#43 | Fix approved by fepitre on 16 Dec, not merged yet |
| dom0 boots an untrusted root file system from a second disk or an SD card | QubesOS/qubes-issues#11407, QubesOS/qubes-core-admin-linux#255 | Fix under review: our revision of 15 Dec adds the no-hostonly mode marmarek asked for |
| Changing an HVM's net qube leaves its stubdomain on the old net qube | QubesOS/qubes-issues#6829, QubesOS/qubes-core-admin#1029 | Fix under review: the libxl and stubdomain fix marmarek asked for is in QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78. ben-grande's review points are still open |
| split-ssh on a Fedora vault loads keys without their `.ssh-add-option` limits | QubesOS/qubes-issues#11396, QubesOS/qubes-app-linux-split-ssh#3 | Fix under review: the 16 Dec revision addresses DemiMarie's 14 Dec request |
| Mirage firewall: a DNS-only rule with `proto=` lets a qube send to any address and port | mirage/qubes-mirage-firewall#238, mirage/qubes-mirage-firewall#243 | Fix under review: the maintainer's own fix passed our test, not merged yet |
| Qube Manager and the Template Manager decode images that a qube supplies | QubesOS/qubes-manager#488 | marmarta closed it unmerged on 15 Dec and asked for a shorter version. We rewrote it and asked her to reopen it on 16 Dec |
| Existing connections survive a new firewall rule that blocks a port range or ICMP | QubesOS/qubes-issues#11321, QubesOS/qubes-core-agent-linux#704 | No reaction yet |
| split-gpg2 lets a client qube sign with an RSA subkey by requesting decryption | QubesOS/qubes-issues#11366, QubesOS/qubes-app-linux-split-gpg2#43 | No reaction yet |
| qvm-create-windows-qube's `install.sh` installs code from an unsigned commit into dom0 | QubesOS/qubes-issues#11392, QubesOS/qvm-create-windows-qube#102 | No reaction yet |
| `qubes-open` runs a `.desktop` file sent through `qubes.OpenInVM`, even with `--view-only` | QubesOS/qubes-core-agent-linux#715 | No reaction yet |
| The 4.2 to 4.3 upgrade adds a qube's disk to dom0's LVM devices file | QubesOS/qubes-dist-upgrade#26 | No reaction yet |
| qrexec passes the requested target, not the resolved one, to the RemoteVM transport | QubesOS/qubes-core-qrexec#263 | No reaction yet |
| A Windows qube can leak memory to its block-device provider when the sector size changes | QubesOS/qubes-issues#11420, https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html | No reaction yet |
| Under opt-in onion-grater profiles, a workstation sees other workstations' onion services | Whonix/onion-grater#15, Whonix/onion-grater#16 | No reaction yet |
| shaker serves every repository over `qubes.Git`, not only the one named in the call | unman/shaker#36 | No reaction yet |
| The OpenBSD template ships an unpatched DNS resolver, and its update check is off | Nio692001/qubes-bsd-guests#1 | No reaction yet |
| virglrenderer amdgpu: a blob size is not checked against its buffer (Qubes OS is not affected) | RFC patch by mail, 16 Dec | No reply yet |

### Low (23 reported)

| State | Where |
|---|---|
| Fix under review (3) | QubesOS/qubes-builder-gentoo#15, QubesOS/qubes-core-admin-client#546, mirage/qubes-mirage-firewall#244 |
| Maintainer answer, no fix (3) | QubesOS/qubes-issues#11398, QubesOS/qubes-core-admin#1013 (ben-grande asks for paranoid-mode documentation first), linuxboot/heads#1600 (an older report by someone else) |
| No reaction yet (17) | QubesOS/qubes-issues#11358, QubesOS/qubes-ansible#60, QubesOS/qubes-ansible-collections#5, QubesOS/qubes-issues#11371, QubesOS/qubes-issues#11374, QubesOS/qubes-issues#11387, QubesOS/qubes-core-agent-linux#714, QubesOS/qubes-issues#11413, QubesOS/qubes-core-admin#1036, QubesOS/qubes-doc#1787, QubesOS/qubes-doc#1788, QubesOS/openqa-tests-qubesos#70, QubesOS/qubes-issues#11416, QubesOS/qubes-core-admin#1042, BawdyAnarchist/quBSD#13, arkenoi/qubes-win-idd-driver#10, arkenoi/qubes-dispvm-fetch#1 |

### Not rated (17 reported)

We sent these security reports on 10–12 and 16 Dec, before assigning priorities.

| State | Findings |
|---|---|
| Fix merged, not released (1) | Wyng archive swap: fixed in the 08beta and 09alpha branches, https://codeberg.org/tasket/wyng-backup/issues/311 |
| Fix under review (1) | Windows PV xenvif: Tu Dinh's own series fixes it, not applied yet, https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00046.html |
| Maintainer answer, no fix (8) | The four Xen reports of 16 Dec (acknowledged privately by the Xen security team); xenstored watch stall (Qubes takes it from Xen point releases, QubesOS/qubes-vmm-xen#229); privcmd `mremap()` (the Xen security team answered privately); usbip (declined by Greg Kroah-Hartman); Alpine `git-remote-qubes` (the author answered privately and declined) |
| No reaction yet (7) | Xen `bind_pt_irq`, C xenstored after `XS_RELEASE`, Viridian timer overflow, xen-netback control ring, xen-netfront double read, privcmd `mmap_resource`, QEMU xen-usb |

The 16 unreported findings (5 medium, 10 low, 1 not rated) await review, the end of our 15 Dec pause on new reports, or burazicu's decision. Of the 11 upstream fixes, gui-daemon 4.3.20 reached stable on 16 Dec and fepitre's two builder fixes merged that day. 
