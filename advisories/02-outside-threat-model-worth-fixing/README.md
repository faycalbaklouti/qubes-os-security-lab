# Outside the Qubes threat model, but worth fixing

Most reports in this folder are not security vulnerabilities under the Qubes OS threat model. They describe crashes and other denial of service, which Qubes OS doesn't count as a security problem, bugs that only dom0 or root inside the same qube can trigger, and hardening gaps. They are still worth fixing: one crash can stop every qube at once, and each hardening gap makes the next bug easier to exploit.

The other reports describe security problems that miss the bar of [folder `01`][f01]. It requires a default or very common setup, a live before-and-after run on Qubes OS 4.3.2, and a finished hostile review by both review models. Some require opt-in features such as sys-gui and its variants, split-ssh, split-gpg2, Qubes Video Companion, RemoteVM, Qubes Windows Tools or the optional onion-grater profiles of Whonix. Others are in community tools and sibling projects, or are Xen advisories that this audit didn't exploit. Placement follows this repository's criteria, not those of Qubes OS.

None of these pages is an official Qubes Security Bulletin (QSB). Two bulletins fix bugs that reports here describe: [QSB-127][q127] fixes the clipboard bug of [04-MEDIUM][a04], and [QSB-130][q130] the Xen bugs of [80-HIGH-UPSTREAM][a80] and [81-HIGH-UPSTREAM][a81]. See the [bulletin details](#closest-official-qubes-bulletins-for-reports-in-this-folder). Start with the [plain-English overview][root] or the [tested workarounds][wa].

> This audit used third-party AI services. Material shared with them and published here can't be treated as confidential. See the [security and disclosure guidance][sec].

## Most important reports for a default install

Ranked by rating, then by impact: crossing a qube boundary comes first, then crashes, then smaller effects. Status checked on 18 December 2026. [All reports, by area](#all-reports-by-area) lists every page.

| Plain-English impact, status and how it was proven | Advisory and fix |
|---|---|
| **1. A qube with a PCI device can keep access to memory it no longer owns, and on AMD hosts a qube can make Xen's memory map and the IOMMU disagree (Xen XSA-537 and XSA-538).** _Fixed by Qubes: [QSB-130][q130]._ The Xen Project found and published both bugs. On a default install, XSA-537 reaches `sys-net` and `sys-usb`, the qubes that hold PCI devices. Xen says each bug can lead to privilege escalation, a crash of the whole host and information leaks. QSB-130 calls the impact of XSA-538 on Qubes OS not fully clear.<br><br> Checked in the source and in the shipped hypervisors. Nothing was exploited, and nothing ran on AMD hardware. The fix came in `xen-hypervisor` 4.19.6-8, and 4.19.6-9 brought it to the stable repository on 20 December 2026. | [80-HIGH-UPSTREAM][a80]<br> [81-HIGH-UPSTREAM][a81] |
| **2. A qube's popup can hide the qrexec prompt, and Enter still approves the call (default Xfce desktop).** _No fix yet; a workaround exists._ A compromised qube starts a qrexec call under an `ask` rule that preselects the target. It then covers the confirmation prompt with a popup while the prompt keeps the keyboard focus. If the user presses Enter a second or more after the prompt took the focus, the call is approved. Some such rules ship with Qubes OS, such as the mouse rule for `sys-usb` and three Whonix rules.<br><br> Shown live on bare metal and in a virtual machine. With popups turned off for the qube (`gui-override-redirect` set to `disabled`), the prompt stayed in view in 10 of 10 trials. | [91-MEDIUM][a91]<br> Open request [qubes-issues#6768][i6768] |
| **3. A qube you once copied from can later plant its own text in the Qubes clipboard.** _Fixed by Qubes: [QSB-127][q127]._ A compromised qube can replace or erase the global clipboard after you copy from it once. QSB-127 credits hippalecryon first, then faycalbaklouti.<br><br> Shown in a source-bound sanitizer harness ([Trace 03][t03]), not live. The fix is `qubes-gui-daemon` 4.3.20 of 5 December 2026, which merged nine clipboard fixes of its own; it was not re-tested here. dom0 gets it as `qubes-gui-dom0`, in the stable repositories since 16 December 2026. | [04-MEDIUM][a04]<br> [Older patch][p-gui-old] (up to 4.3.18) |
| **4. An SD card left in a PCI card reader can be booted as dom0's root.** _Fix proposed, not merged._ If the card holds an unencrypted volume group named `qubes_dom0` and sits in the slot at boot, dom0 starts the card's root after the user types the disk passphrase. Code from the card then runs as the first process of dom0, with the disk unlocked. A compromised qube that the card was attached to can write the whole card, because `qvm-block` attaches it writable unless `--ro` is given.<br><br> Shown on Qubes OS 4.3.2 in QEMU/KVM with a harmless test init on the card. A separate test showed the write access. The card is a second route to [qubes-issues#11407][i11407]. | [66-MEDIUM][a66]<br> PR [qubes-core-admin-linux#255][pr255] (open) |
| **5. dom0 decodes images that other qubes put in their text.** _Fix proposed, closed without merging._ A compromised UpdateVM, `sys-firewall` by default, or a qube that stores backups can put an image tag in text that the Template Manager and the backup tools of dom0 show as Qt rich text. dom0 then decodes the image with Qt plugins that lack published fixes for memory-safety bugs. The user has to select a template, or see a template operation, a backup or a restore fail.<br><br> Shown on Qubes OS 4.3.2 with stand-in qubes. On bare metal, an SVG from Qt's own tests crashed the Template Manager. Nobody tried to run code in dom0. | [83-MEDIUM][a83]<br> PR [qubes-manager#488][pr488] (closed) |
| **6. A preloaded disposable can keep the firewall rules its template had before you tightened them.** _Fix reviewed, not merged._ Preloading is on by default on new R4.3 installs with about 15 GB of RAM or more (`preload-dispvm-max` 1, or 2 from 32 GB), and an in-place upgrade from 4.2 with `qubes-dist-upgrade` turns it on too. Only the 1 or 2 waiting disposables are affected, until they are used.<br><br> Shown live before and after ([Trace 09][t09]). The newer fix ran live on stock 4.3.53, with one `firewall.py` hunk left out ([Trace 41][t41]). | [01-MEDIUM][a01]<br> [49-MEDIUM][a49]<br> [#11372][i11372] (open)<br> PR [qubes-core-admin#1015][pr1015] (open)<br> Patches: [older][p-core-admin-old], [newer][p-p6] |
| **7. dom0 sends a few leftover stack bytes to qubes through QubesDB.** _Fixed upstream: pull request #86 (`ec67cc96a3`), released as `qubes-db` `v4.3.4` (`ec6e82998c`) on 8 December 2026._ A qube that reads raw vchan frames received 26 to 29 unzeroed stack and padding bytes in the header of a one-shot `qubesdb-write` from dom0. No kernel KASLR leak and no secret leak was shown.<br><br> Shown live: [Trace 15][t15] before the fix, and [Trace 26][t26] before and after (`26/45 -> 0/45` leaked bytes). | [18-MEDIUM][a18]<br> [#11322][i11322] (closed)<br> [Patches][p-userspace-c] for `main` and `r43` |
| **8. A compromised `sys-net` or `sys-usb` can crash the whole machine through an MSI-X table race.** _No fix released; reported to the Xen security team on 17 December 2026._ With root in an HVM qube that holds a PCI device with MSI-X, one vCPU reads the MSI-X table of the device while another turns MSI-X off and on. Both qubes have two vCPUs by default. Xen then follows a list node that was already unlinked. Qubes OS counts this as denial of service, outside its threat model, while Xen counts it as a security issue.<br><br> Shown live on Qubes OS 4.3.2 nested under KVM with emulated VT-d: both default qubes crashed the shipped hypervisor. Bare metal wasn't tested. | [85-MEDIUM][a85] |
| **9. A compromised HVM qube can crash the whole machine through the emulated IO-APIC of Xen.** _Fixed upstream by XSA-549 (11 December 2026, credited to others)._ By default this includes `sys-net` and `sys-usb`, plus Windows and other HVM qubes. PVH qubes can't reach it. It is a crash only, with no data read or changed, and PCI and Windows qubes have no run-time workaround. The same code is in every Xen release since 4.9.<br><br> Shown before and after in an isolated nested Xen 4.19.6 ([Trace 40][t40]), not on a real Qubes dom0. The report has more Xen hardening fixes, such as a race in the PIC with 2 vCPUs and an unthrottled console flood. | [45-MEDIUM][a45]<br> [`p1-xen-419/`][p-p1] (18 patches) |
| **10. Any qube can stall xenstore for everyone, and fill the disk of dom0 with console logs.** _Not fixed: the Qubes pull requests were closed, and the RFC patches on xen-devel had no reply by 17 December._ A harness measured stalls of about 30 seconds per commit. At the calculated rate, console output fills 12 GiB of free space in dom0 in about 30 minutes. Availability only.<br><br> Shown in a harness with the real `xenstored` and `xenconsoled` sources: the stall dropped from 30,185 ms to 65 ms, and 10 of 10 log-cap checks passed. | [60-MEDIUM][a60]<br> [Patches 03 to 11][p-eco] |
| **11. A net qube applies old firewall rules for a few seconds when an address it served connects again.** _Fix proposed, not merged._ Software in a qube with strict firewall rules can reach blocked destinations for a few seconds after the qube connects to a net qube that still holds older, looser rules for its address. The Qubes documentation says the firewall can fully protect against such unintentional leaks.<br><br> Shown live on bare-metal Qubes OS 4.3.2: the stock package, the same version rebuilt with the fix, then stock again. | [78-LOW][a78]<br> PR [qubes-core-admin#1042][pr1042] (open)<br> [qubes-issues#6733][i6733] (reopened) |
| **12. Any compromised qube can stall the memory balancing of dom0, or grow a dom0 process without limit.** _Fix in this repository; recovery steps exist._ A 310-digit memory value makes `qmemman` fail on every round until that qube shuts down. Memory is then no longer shared out, and new qubes may fail to start. The same qube can grow `qubesdb-daemon` in dom0 without limit. This is availability only, so it is outside the QSB bar under the Qubes policy on denial of service.<br><br> The installed dom0 parser raises `OverflowError` ([Trace 04][t04]). This wasn't triggered from a running qube, and the QubesDB part is source review only. The `qmemman` fix is commit 1/2 of `pass2-unified/qubes-core-admin`. The QubesDB limits exist only as commits 7/8 and 8/8 of the older `qubes-core-qubesdb.patch`. | [06-LOW-DOS][a06]<br> [`qmemman` fix][p-pass2]<br> [QubesDB limits][p-qubesdb-old]<br> [Recovery steps][w13] |

## Most important reports for optional and community software

These need software or settings that Qubes OS doesn't install by default. Ratings apply to the users of that software, and the ranking rule is the same as above.

| Plain-English impact, status and how it was proven | Advisory and fix |
|---|---|
| **1. The Arch Linux templates ship the private half of their pacman master key.** _Fix for new builds merged, no fixed template published yet; a self-check and keyring steps exist._ Anyone can take the key from the public template RPM and sign packages that pacman in the template trusts. That leaves only the HTTPS transport of the mirrors, and no remote compromise was shown. The key is in official, Qubes-signed community template RPMs: `4.3.0-202608190001` in R4.3 `templates-community-testing` and `4.2.0-202309141139` in R4.2 `templates-community`.<br><br> Shown by inspecting both RPMs and by a real template build (`1 -> 0` secret keys with the fix). The remediation held across reboots and a 335-package `pacman -Syu`. | [53-HIGH-OPTIN][a53]<br> [Self-check and fix][w20]<br> [Patches][p-e4] |
| **2. The community `qubes-os-helper` dom0 GUI lets a qube write files into dom0.** _Fix proposed, not merged._ If you copy a file or a Salt formula from a compromised qube with it, the qube can also write files such as `~/.bashrc` or a root-owned Salt grain. That gives it code execution in dom0 the next time you open a terminal or run Salt. The same report covers a UDP leak in `liteqube`, fixed by the maintainer's PR #20 on 14 December 2026, and an `arkenoi` testbed whose policy lets its developer qube take over other qubes, which isn't in the user RPM.<br><br> Shown with the real project code and a fake `qvm-run`: 18 of 18 bypass tests passed with the revised patch, and 10 of 18 failed with the first one. | [64-HIGH-COMMUNITY][a64]<br> [Patches 05 to 12][p-final] |
| **3. Whoever controls the storage of Wyng backups can swap an encrypted archive for an unencrypted one.** _Fixed on the Wyng development branches, not released._ Wyng 0.8.1 and `09alpha` accept the swap without an error, restore data the attacker chose, and write the next backup in cleartext. With `wyng-util-qubes`, a forged archive can also make a restore in dom0 copy a root-only file into the `notes.txt` of a qube.<br><br> Shown with the real command-line tools on Btrfs in private namespaces: swaps and same-UUID downgrades returned `rc=0` before the fix and `rc=3` after. | [55-HIGH-COMMUNITY][a55]<br> [Self-check][w22]<br> [Patches][p-c1] |
| **4. Boot media can run shell commands as root inside Heads firmware.** _The maintainer has a draft fix._ A crafted boot configuration on a USB stick or an ISO, or a validly signed ISO that someone renamed, runs commands as root inside Heads before it locks the SPI flash and the TPM platform hierarchy. A crafted initramfs can also overwrite the scripts of Heads, and Restricted Boot still offers to boot unsigned ISOs. Until you run a fixed build, boot only media you prepared yourself.<br><br> Shown with the real Heads scripts and Heads BusyBox 1.36.1 in three shells: 9 or 10 of 12 adversarial cases failed before the patches and 12 of 12 passed after, with 49 of 49 upstream ISO tests. Not flashed. | [59-HIGH-SIBLING][a59]<br> [Patches 01 and 02][p-eco] |
| **5. Community Alpine template and quBSD: one domain can act with the authority of another.** _Several fixes merged or closed upstream._ In the Alpine template, a qube that dom0 policy limits to one git repository can read any repository on the git server. Its template builder installs packages over plain HTTP with signature checks turned off. In quBSD, root in a jail can run commands as root on the FreeBSD host. The other 21 findings are smaller, and many first-pass claims were downgraded or refuted.<br><br> Shown in source-bound tests for every item. Many were later run on Qubes OS 4.3.2, FreeBSD or Whonix. | [62-HIGH-SIBLING][a62]<br> [Patches 27 to 54][p-eco] |
| **6. split-gpg2 gives a client qube RSA signatures without the signing prompt.** _Fix proposed, not merged._ The vault must hold an RSA signing subkey and ask before signing. It must also accept decryption without asking, or have a user who approves a decryption prompt, which asks to decrypt and not to sign. A compromised client qube then asks it to decrypt with the signing subkey. For RSA this gives the same bytes as a signature, and `gpg --verify` accepts the result. Ed25519 keys, the GnuPG 2.4 default, are not affected. Until the fix is installed, make the vault ask before it decrypts too, and check which key a decryption request names before you approve it. This is the bug class of [QSB-084][q084] and [QSB-124][q124]. Rated MEDIUM since 12 December, and the file name keeps HIGH.<br><br> Shown live across qubes through `qrexec` (`qubes.Gpg2`, GnuPG 2.4.9), before and after the fix ([Trace 56][t56]). The fix is a PGP-signed pull request. | [58-HIGH-OPTIN][a58]<br> [#11366][i11366] (open)<br> PR [split-gpg2#43][pr43] (open) |
| **7. `zpool import -a` in dom0 mounts a ZFS pool that a qube wrote to its own volume.** _Not reported upstream by 15 December; a workaround exists._ The pool decides where its filesystems are mounted. In the tests it chose `/usr/local/bin`, which the shell of the dom0 user searches before `/usr/bin`, so the next `qvm-ls` of the user ran a script from the qube. This needs ZFS installed in dom0, which is opt-in, and a `zpool import -a` with the default search.<br><br> Shown on Qubes OS 4.3.2 with the packages as shipped, for a halted qube on the default LVM pool and for one on a ZFS pool. | [76-MEDIUM-OPTIN][a76] |
| **8. qubes-ansible gives a qube from an untrusted backup root in another qube.** _Fix proposed, not merged._ A backup restored in paranoid mode can contain a qube named `disp-mgmt-<target>`. The next qubes-ansible play for `<target>` then uses that qube as its management disposable, so it gets root in an existing qube that was never in the backup. The Salt stack has the same flaw ([qubes-issues#11412][i11412]).<br><br> Shown live twice on bare-metal Qubes OS 4.3.2, the second time with a real restore in paranoid mode, before and after the fix. | [87-MEDIUM-OPTIN][a87m]<br> PR [qubes-ansible#60][pr60] (open) |
| **9. A storage qube can read memory of a Windows qube by changing the sector size of an attached disk.** _No fix upstream._ A compromised qube that provides a disk to a Windows qube, such as `sys-usb` with a USB drive, raises the sector size in its own XenStore backend directory. The Windows PV disk driver `xenvbd.sys` then fills the extra space of later requests with unrelated memory.<br><br> Shown live on bare-metal Qubes OS 4.3.2 with Windows 11 and Qubes Windows Tools 4.3.0-1: one 4 KiB write reached the storage qube as 32 KiB. | [67-MEDIUM-OPTIN][a67m]<br> [qubes-issues#11420][i11420] |
| **10. Qubes Windows Tools: any Windows user can get `SYSTEM`, and other qubes can launch any program in the Windows qube.** _Patches in this repository; one PV driver bug is unfixed upstream._ `qubes.OpenURL` and `qubes.OpenInVM` pass the request to `ShellExecuteExW`, without a prompt when it opens in a new Windows disposable and otherwise after an `ask` prompt. The Windows PV drivers that Qubes pins miss upstream fixes. An untrusted net qube can make `xenvif` read out of bounds or crash the Windows kernel, and an untrusted `qvm-block` backend can keep access to Windows memory pages after a failed grant revoke. HIGH for users of Qubes Windows Tools.<br><br> Shown with `llvm-mingw` builds and 15 of 15 sanitizer suites. No live Windows qube was tested. | [40-MEDIUM-OPTIN][a40]<br> [Patches][p-s7] (6 series) |
| **11. KDE Plasma in dom0: a qube's popup can hide the qrexec prompt, and Enter still approves the call.** _No fix yet; a workaround exists._ This is rank 2 of the default-install table on the opt-in KDE desktop. KWin gives the prompt the keyboard focus in some cases, such as the first prompt since the policy agent started.<br><br> Shown live on Qubes OS 4.3.2 in a virtual machine, with KDE installed as the Qubes KDE guide describes, in 33 scripted prompt runs. | [90-MEDIUM-OPTIN][a90]<br> A case of [qubes-issues#6768][i6768] |
| **12. Mirage firewall: a DNS-only rule with `proto=` let a client qube send that protocol anywhere.** _The maintainer's fixes are open, not merged._ A hand-typed rule that combines `specialtarget=dns` with `proto=udp` or `proto=tcp` allowed all UDP or TCP traffic of the client qube to any address and port. The firewall also forwarded packets between client qubes. Replace such a rule with plain `accept specialtarget=dns`.<br><br> Shown live: `qubes_firewall.xen` booted as a PVH ProxyVM on Xen 4.19.6, with 5 of 5 test packets leaked before the fix and 0 of 5 after ([Trace 51][t51]). | [57-MEDIUM][a57]<br> [Patches][p-e3]<br> [OpenBSD-flip audit][d-mirage] |
| **13. The Qubes ISO builder didn't check the signatures of the templates it bundles.** _ISO builder fixed upstream by `qubes-builderv2#275` on 16 December 2026, and this audit's PR [#273][pr273] was closed in its favour. The `qvm-create-windows-qube` fix is proposed, not merged._ `dnf download` ignores `gpgcheck`, so the templates cached for an ISO were not verified, and the installer installs them with `--nogpgcheck`. `qvm-create-windows-qube` verifies the 2019 root commit of its repository, not the tip it copies into dom0. Supply chain only: installed systems are not affected.<br><br> Shown with `make iso-templates-cache` in Fedora 41 and 44 containers, where unsigned, tampered, wrong-key and Fedora-key RPMs were rejected only with the fix, and with a real `git` and `gpg` installer harness. | [63-MEDIUM][a63]<br> [#11391][i11391] (closed)<br> [#11392][i11392] (open)<br> PR [qvm-create-windows-qube#102][pr102] (open)<br> [Patches 01 to 04][p-final] |

## All reports, by area

All 87 reports as of 18 December 2026, grouped by the software the bug is in.

### Xen hypervisor and xenstore

| Report | What breaks |
|---|---|
| [08-LOW][a08] | Eight low-impact items in Xen 4.19.6-6 and its dom0 tools, most of them fixed by one patch series. |
| [22-MEDIUM][a22] | A race in Xen 4.19.6 can leave a stale machine-to-physical entry for a freed page. Relabelled on 12 December 2026 because no security impact was demonstrated; the file name is kept. |
| [26-HIGH-UPSTREAM][a26] | Two use-after-free bugs in the C `xenstored` of upstream Xen 4.19 (`domain.c:931, 1116`), [#11327][i11327]. On Qubes OS 4.3 the `libxl` patches `0612`, `1003` and `0618` block the soft-reset trigger of a guest, so only a userspace ASan harness shows them. They are not an XSA candidate by this repository's own check. The [patch][p-xen-qemu] ran on a booted patched `xenstored` ([Trace 32][t32]), and [old patch 10][p-4p-10] is withdrawn. |
| [37-MEDIUM][a37] | Qubes `Patch 1011` in Xen `4.19.6-7` leaks `domctl_lock` when creating a domain fails, which freezes qube start, pause and shutdown until a hard power-off. Without bounds checks in the `bind_pt_irq` domctl, a compromised `sys-net-dm` or `sys-usb-dm` can set and clear bits in bytes 0 to 159 from `struct hvm_irq`, which hold its `dpci` pointer and the header of the next Xen heap block. That is the bug class of XSA-428 and XSA-506, and since 21 December 2026 [qubes-issues#11437][i11437] tracks it. Smaller fixes cover VMX `vpid=0`, an AMD 3DNow! host crash on older CPUs, `x86_emulate`, VT-d, AMD-Vi, `pvgrub2` and `grub2`: [`s1-xen-boot/`][p-s1] (20 patches). `11327-01` is now upstream as XSA-543 and [QSB-126][q126]. |
| [45-MEDIUM][a45] | A compromised HVM qube can crash the whole machine through the emulated IO-APIC, fixed upstream by XSA-549 (ranked above). Also a PIC race that later crashed upstream Xen under KVM ([qubes-issues#11438][i11438], closed as not planned), a console flood, an MSI-X table use-after-free race that [85-MEDIUM][a85] later showed live, a `d63b2c60f7` cache-pin gap, and decompressor and `xenstored` fixes. |
| [60-MEDIUM][a60] | Any qube can stall xenstore and fill the disk of dom0 with console logs (ranked above). Also a follow-up to XSA-514 for the live-update `pad` field, which affects only Xen 4.22 and later, not Qubes 4.3. An `oxenstored` history claim was refuted. |
| [77-LOW][a77] | With lazy FPU switching in Xen 4.19.6, a qube can tell when the qube before it on the same core used AVX, without reading the registers. R4.3 switches lazily by default on AMD and some Intel CPUs, and `spec-ctrl=eager-fpu=1` removes the signal. |
| [79-LOW-UPSTREAM][a79] | Xen 4.22 with FRED can give a 64-bit PV guest the page-fault addresses of dom0 and other PV domains. This affects R4.4 development builds, and only an emulator showed it, because no test CPU has FRED. Reported to Qubes OS as [qubes-issues#11431][i11431] on 21 December 2026. |
| [80-HIGH-UPSTREAM][a80] | Xen XSA-537: a qube with a PCI device can keep access to memory it no longer owns. Fixed by QSB-130 (ranked above). |
| [81-HIGH-UPSTREAM][a81] | Xen XSA-538: on AMD hosts, a qube can make Xen's memory map and the IOMMU disagree. Fixed by QSB-130 (ranked above). |
| [82-LOW-OPTIN-UPSTREAM][a82] | Xen XSA-534 and XSA-540 are unfixed in Qubes OS, but they reach only Intel hosts that use XPTI and have RAM above the 5 TiB boundary, or hosts booted with `gnttab=max-ver:2`. |
| [85-MEDIUM][a85] | A compromised `sys-net` or `sys-usb` can crash the whole machine through an MSI-X table race (ranked above). |
| [86-LOW][a86] | After a forced `xl pci-detach -f`, the old guest can still mask the interrupts of the device's new owner. The Qubes OS tools don't reach this. |
| [87-LOW][a87l] | A compromised qube can leave its PCI device without working MSI-X for the next qube. This is denial of service. The Xen security team got a bug report on 17 December 2026. |

### QEMU stubdomains

| Report | What breaks |
|---|---|
| [30-MEDIUM-UPSTREAM][a30] | A use-after-free when the `lsi53c895a` SCSI controller of QEMU is unplugged (HIGH upstream), [#11326][i11326]. Also a reconnect leak and stale count in `double_buffer_init()`, and passthrough hardening. The controller is created by default for HVMs with a read-only disk, such as the Qubes kernel-modules disk. Linux HVMs unplug it at boot, but it stays live on Windows and `kernel=''` HVMs with read-only or SCSI disks. Fixes: [`11326c` to `11326e`][p-xen-qemu], built with `-Werror` and checked under ASan. [Old patches 13 and 15][p-withdrawn] are withdrawn. |
| [38-MEDIUM][a38] | Upstream QEMU fixes after 9.0.2, backported to the stubdomain: `CVE-2026-17588`/`111819` xHCI reentrancy in the `-full` stubdomain, an `rtl8139`/`net.c` loopback read out of bounds on networked HVMs, and a `piix3-ide` `nsector=0` `SIGFPE`. Also a surface grant leak of the R4.3 HVM GUI. The damage stays in the qube's own device model unless it is chained with a bug from the stubdomain into Xen or dom0, such as `#11325` on unpatched R4.3. Built with `--enable-werror` (`[1551/1551]`) and tested with `qtest` `t1..t3b` and 43 of 43 upstream device tests: [`s2-qemu-stubdom/`][p-s2] (8 patches). |
| [46-MEDIUM][a46] | A compromised HVM qube can crash or corrupt its own QEMU stubdomain: 20 fixes for QEMU 9.0.2 graphics, disk and USB emulation, among them `std VGA` CVEs. No escape was shown, but the device model holds the privileges that bugs from the stubdomain into Xen need, such as `#11325` in 00a and `bind_pt_irq` in 37. Patches: [`p3-qemu-902/`][p-p3]. |

### Linux kernel and drivers

| Report | What breaks |
|---|---|
| [28-LOW-LOCAL][a28] | Seven memory-safety bugs in the Linux `/dev/xen/*` core drivers `gntalloc`, `gntdev`, `evtchn` and `privcmd`. The device files are `0660 root:qubes`, so a boundary inside one qube is crossed only where passwordless root was removed. They are still worth fixing in upstream Linux. Live on a booted `6.18.65-patched` kernel ([Trace 35][t35]); [patches `11331b` to `11331e`][p-linux-kernel], and [old patch 22][p-4p-22] is withdrawn. They were first filed in [#11331][i11331], which was split on 12 December 2026. |
| [39-MEDIUM][a39] | Linux `6.18.65` and out-of-tree module fixes: a `usbip-host` use-after-free in `sys-usb` that a `qvm-usb` client can reach (credited to `djnn.sh`, not reproduced live), negative config offsets in `xen-pciback`, a `xen-netback` control-ring spin, a `xen-blkback` warning that any qube can trigger, `gntdev-dmabuf`, a `v4l2loopback` `usercopy` BUG, and the removal of the unused `u2mfn.ko`. Built with `-Werror`, tested in 21 of 21 sanitizer suites and on a booted KASAN kernel: [`s3-linux-kernel/`][p-s3] (20 patches). |
| [48-MEDIUM][a48] | A qube that serves a disk or USB device can crash the receiving qube's kernel: 13 Linux 6.18 fixes for USB pass-through, PCI error handling and the Xen PV frontends, including grant-ref `0` and `mmu_pv.c` fixes, across 100% of the Xen and USB/IP files. Two disk-driver crashes were shown live on bare metal. [qubes-issues#11434][i11434] was opened and closed as not planned on 21 December 2026. Patches: [`p2-linux-618/`][p-p2]. |
| [69-LOW-OPTIN][a69] | An untrusted guest with an igb SR-IOV virtual function can take the unicast traffic of the host and leave MAC filters for the next guest. Qubes OS 4.3 doesn't support SR-IOV, and this was shown on an emulated Intel 82576 card. |

### dom0 desktop and GUI

| Report | What breaks |
|---|---|
| [04-MEDIUM][a04] | A qube you once copied from can later plant its own text in the Qubes clipboard. Fixed by QSB-127 (ranked above). |
| [09-LOW][a09] | An app inside a qube can corrupt memory in the root-owned display helper of that qube. |
| [21-LOW][a21] | A menu entry with a slash in `menu-items` can re-tint an existing PNG outside its qube, [#11324][i11324] (closed). It is reachable through a restore in paranoid mode or an opt-in GuiVM or AdminVM, and was shown only by calling the function directly. Live in dom0 before and after ([Trace 31][t31]); [patches][p-core-python], and [old patch 08][p-3p-08] is withdrawn. |
| [23-MEDIUM][a23] | A popup can overlap the dom0 panel, tray icons can carry 4 bytes of dom0 stack, and the audio qube decides the microphone state. |
| [27-LOW-LOCAL][a27] | `qubes-guid` allocates too little heap memory for a long `-p` cardinal list before it drops privileges, [#11330][i11330]. `%qubes` users already have passwordless root in dom0, so this is dom0 attacking itself, and no privilege escalation was shown. Shown with real-source ASan ([Trace 24][t24]) and live ([Trace 29][t29]); [patches][p-userspace-c] built with `-Wextra -Werror` on Fedora 41 and 44. |
| [36-LOW][a36] | Saving an unrelated change in Qube Settings could silently re-grant an expired temporary rule (`accept expire=…`), or widen `/0`, `icmp` and temporary `drop` rules into `accept`. This firewall fail-open is triggered by the user and rated MEDIUM in the report; the file name keeps LOW. dom0 Qt dialogs also showed error text from qubes as rich text. 73 of 73 PyQt6 tests before and after on `main` and `v4.3.25-1`; [patches][p-frontiers] (`qubes-manager-{main,r43}.patch`). |
| [43-LOW][a43] | dom0 window managers (`xfwm4`, `i3`, `awesome`), the screensaver list of the GUI daemon, the Xorg driver `qubes_drv`, the `input-proxy` sudoers rule for `event10` and later, and markup escaping in `qui` and `qubes-manager`. Built and run with real Xorg 21.1.23, `awesome 4.3` and `i3 4.25.1`: [`s4-dom0-wm-gui/`][p-s4] (22 patches). |
| [47-MEDIUM][a47] | All qube windows close when a dom0 program makes the work-area list of the desktop too short, and no qube can cause it. The title-bar bug that used to share this page is now [08-MEDIUM][a1-08] in folder `01`, fixed by [QSB-132][q132]. Shown with lab-assisted `Xvfb` and an isolated live display ([Trace 39][t39]); the fix is commit 2/2 of [`p4-gui-x11/`][p-p4]. |
| [83-MEDIUM][a83] | dom0 decodes images that other qubes put in their text (ranked above). |
| [90-MEDIUM-OPTIN][a90] | KDE Plasma in dom0: a qube's popup can hide the focused qrexec prompt, and Enter still approves it (ranked above). |
| [91-MEDIUM][a91] | Xfce in dom0: a qube's popup can hide the focused qrexec prompt, and Enter still approves it (ranked above). |

### dom0 tools, backups and updates

| Report | What breaks |
|---|---|
| [02-MEDIUM][a02] | A backup restore in paranoid mode can leave a restore-only tag on restored qubes, and `net.fake-ip` values are not validated. |
| [03-MEDIUM][a03] | Initial setup ignores the USB-keyboard choice, plus smaller dom0 packaging and policy fixes for Whonix and Kicksecure. |
| [06-LOW-DOS][a06] | Any compromised qube can stall the memory balancing of dom0, or grow a dom0 process without limit (ranked above). |
| [10-LOW][a10] | A crash on suspend with a half-initialized PCI device, and two parsing bugs in dom0. |
| [11-LOW][a11] | A bad name or a stray control character can stop `qubesd` from starting or saving. |
| [12-LOW][a12] | Backup restore, disk tools and Salt updates report some errors as success. |
| [17-INFO][a17] | Two reported memory-safety bugs in the QubesDB daemon don't happen, and a few clean-ups remain. |
| [18-MEDIUM][a18] | dom0 sends a few leftover stack bytes to qubes through QubesDB, fixed in `qubes-db` 4.3.4 (ranked above). |
| [25-LOW][a25] | `qvm-template`, `qubes-app-u2f` and the remaining defense-in-depth findings of the third pass. |
| [31-MEDIUM][a31] | Memory-safety and denial-of-service bugs in `pacat-simple-vchan`, `libxenvchan`, `vchan-socket-proxy`, `qrexec-daemon`, `xen-pciback`, `xen-scsiback` and `libxl` QMP, outside the default QSB bar. Filed in [#11330][i11330] and [#11331][i11331]. Live `qrexec-daemon` before and after ([Trace 30][t30]); patches in [`userspace-c`][p-userspace-c] and [`linux-kernel`][p-linux-kernel]. |
| [32-MEDIUM][a32] | `qubes-fwupdmgr update-heads --whonix` dropped `whonix=whonix`, and in a test with a staged `HEADS_XML` 10 packets left in the clear before the fix and 0 after ([Trace 36][t36]). LVFS has no `heads.*` entries yet. Debian's `fwupd-qubes-vm` lacks the patches `0002` to `0011`, which crashes `jcat` 0.2.5 on Debian 14 `forky` upgraded by the user. `qubes-pciback.sh` drops all but the last `rd.qubes.hide_pci=` flag, so the earlier PCI devices aren't hidden from the drivers of dom0 at boot ([Trace 37][t37], with synthetic sysfs). Plus two `qubes-input-proxy` bugs: [patches][p-frontiers]. |
| [35-LOW][a35] | A notification agent panic and missing backpressure; `pipewire-qubes` ignoring `audio-domain-xid`, falling back to domain `0` (dom0), and a use-after-free on unload; a `librpm` leak and an RFC 4880 expiry bug in `qubes-rpm-oxide`. Live before and after on Qubes 4.3.2 ([Trace 38][t38]), plus Valgrind and sanitizers; [patches][p-frontiers]. |
| [42-MEDIUM][a42] | The string `"False"` counts as true for the PCI settings `permissive` and `no-strict-reset`, so asking for the safe setting silently gave the PCI qube unfiltered config-space writes, or kept device state across restarts. Also backup restore of `<device>` modes, a `uid 0` fallback in `qfile-dom0-unpacker`, password login left on by opt-in `qubes-remote-support` (Fedora 41), and Salt, Ansible, `rpm-oxide` and AEM fixes: [`s5-admin-salt-ansible-aem/`][p-s5] (27 patches). |
| [50-LOW][a50] | `usb-import`, which runs in the receiving qube on every `qvm-usb attach`, can report success on an empty bus id. The two-argument form of `qubes.USBDetach` can exit 0 without detaching. `unpack.c:272` leaks up to 16 KiB per new directory that an untrusted `qvm-copy` sender creates, and a stale `default_dispvm` crashed `qrexec` `ask` evaluation. The other helper fixes have no security impact demonstrated: [`p5-ipc-userspace/`][p-p5-dir]. |
| [61-MEDIUM][a61] | A compromised clock qube can stall `qubes.GetDate` until dom0 runs out of grant pages, a result calculated from the limit and not run live. Plus fixes for the `gntalloc` limit, backup restore, device-name markup, two regressions on `main` and an AEM label path: [patches 12 to 26][p-eco]. |
| [66-MEDIUM][a66] | An SD card left in a PCI card reader can be booted as dom0's root (ranked above). |
| [67-LOW][a67l] | The open pull request `qubes-core-admin#1013` would let a backup restored in paranoid mode give disposables a host PCI device. Released Qubes OS is not affected. |

### qrexec, Admin API and GUI domains

| Report | What breaks |
|---|---|
| [16-LOW][a16] | An interrupted policy save can block all calls between qubes, plus smaller robustness bugs in `qrexec`. |
| [20-MEDIUM-OPTIN][a20] | A call can reach another RemoteVM than the one approved, plus `@dispvm` rule bugs. Live checks on 13 December 2026 confirmed one finding as a security problem in RemoteVM setups, fixed by PR [qubes-core-qrexec#263][pr263] (open, changes requested). The GuiVM `ask` scope item, [#11367][i11367], was closed as intended behaviour, and PR [qubes-core-qrexec#260][pr260] was closed. The bare-metal `sys-gui*` run of [Trace 59][t59] stays as an observation. The other findings are bugs without a demonstrated security impact, and one part of the patch is withdrawn. |
| [84-LOW-OPTIN][a84] | `sys-gui` keeps global Admin API write access after its permissions are lowered to read-only. |
| [89-LOW-OPTIN][a89] | A GUI domain with read-only global permissions sees the names and activity of qubes outside its scope. |
| [92-LOW-OPTIN][a92] | A GUI domain with limited rights can still assign the PCI devices of dom0 to the qubes it displays. |

### Firewall, networking and disposables

| Report | What breaks |
|---|---|
| [01-MEDIUM][a01] | A preloaded disposable can keep an old firewall (ranked above). `qubes.StartApp` also ignored `service.app-dispvm.<app>` for app IDs longer than 37 characters, so the files and links of that app opened in the qube itself instead of a disposable. No default template ships such an ID. That fix is commit 11/12 of [`pass2-unified/qubes-core-agent-linux`][p-pass2]. |
| [05-LOW][a05] | Stopping or restarting `qubes-firewall` in a net qube deletes its rule tables, so per-qube rules don't apply until it runs again, while the documentation says a stopped service fails closed. It takes root in the firewall qube, and whether the code or the documentation should change is the maintainers' call ([#11352][i11352c]). Corrected on 14 December 2026: it was described as a leak before. Live `tcpdump` before and after ([Trace 01][t01]). The stop and start commit of the [older patch][p-firewall-old] is now commit 10/12 of [`pass2-unified`][p-pass2], and its IPv6-off commit is replaced by commit 1/2 of [`p6-qubesd-net-whonix`][p-p6]. |
| [24-MEDIUM-OPTIN][a24] | Opt-in IPv6 firewall rules that use `ip6 nexthdr` can be bypassed with an IPv6 `PadN` extension header. |
| [49-MEDIUM][a49] | Network settings can take effect later than you expect: preloaded disposables (ranked above), IPv6-off rules that `qubes-iptables` never loads, and a downstream qube with a port-53 socket that keeps reaching the previous DNS server after a DNS change. Whonix: opt-in `onion-grater` profiles pass the `.onion` lookups (`HS_DESC`) of other workstations to a compromised workstation, and the non-default `timesync-fail-closed` mode let local users on `sys-whonix` reach Tor before the clock was set. Also locking in `qubesd` `start`, `vm_remove` and `ImportEnd`, with 3 candidates retracted. Tested with `pytest`, `pylint` (0 warnings), `97/97` dry runs and `14/14` `nft -c` checks: [`p6-qubesd-net-whonix/`][p-p6-dir]. |
| [78-LOW][a78] | A net qube applies old firewall rules for a few seconds when an address it served connects again (ranked above). |

### Optional Qubes packages

| Report | What breaks |
|---|---|
| [07-LOW][a07] | A client qube allowed to use classic Split-GPG (`qubes.Gpg`, no default R4.3 policy) could make the vault permanently treat a key already in its keyring as ultimately trusted. Signatures with that key then looked fully valid to every client qube. The trust is stored in `trustdb.gpg`, survives reboots and doesn't show in `gpg --export-ownertrust`. A header read out of bounds is fixed upstream in `2.0.88`. Shown with real GnuPG 2.4.4 ([Trace 02][t02]); the [older patch][p-splitgpg-old] is rebased as commits 1 and 2 of [`s6 ...split-gpg-main.patch`][p-s6-sgpg]. |
| [13-LOW][a13] | U2F proxy and USB proxy: a "disable" switch that is ignored, and several robustness bugs. |
| [14-LOW][a14] | Small gaps in what the Split-GPG2 vault and the signing helper accept. |
| [29-LOW-OPTIN][a29] | With opt-in `sys-gui*`, a clipboard size wrap and a stack overflow in `handle_window_flags()` of the GUI agent in the qubes it displays, [#11330][i11330]. In the current design the GUI agent trusts the GUI daemon ([marmarek on `qubes-gui-agent-linux#279`][pr279]). Live ([Trace 29][t29]), with [patches][p-userspace-c] built with `-Wextra -Werror` and ASan; [old patch 24][p-4p-24] is withdrawn. |
| [33-MEDIUM-OPTIN][a33] | Opt-in `split-ssh` passes unrestricted `ssh-agent` requests such as `remove-all`, `lock` and `add`. `qvm-convert-pdf --password` skips `_reencrypt()` on a `VIDEO ` header, `qvm-convert-img` mishandles `:` and `-` in paths, and opt-in `qubes-video-companion` misparses QubesDB values. Tested end to end with OpenSSH 9.9 and 10.2 (70 of 70) and the suites of the converters: [patches][p-frontiers]. |
| [40-MEDIUM-OPTIN][a40] | Qubes Windows Tools: any Windows user can get `SYSTEM`, and other qubes can launch any program in the Windows qube (ranked above). |
| [41-MEDIUM-OPTIN][a41] | With opt-in `qubes-app-yubikey`, an empty, comment-only, malformed, odd-length or CRLF-edited `yk-secret-key.hex` lets anyone at the keyboard unlock the dom0 screen locker or log in through LightDM without the YubiKey. Only dom0 root can write that file, and a login password still applies if one is set. A link-local `fe80::…%iface` nameserver makes the IPv6 tightening of `qubes-firewall` fail open: 3 of 3 pings leaked while `qvm-firewall` showed `drop`. Plus `qfile-unpacker`, `qrexec` and `u2f` fixes: [`s6-ipc-unpacker-usb-auth/`][p-s6] (22 patches). |
| [58-HIGH-OPTIN][a58] | split-gpg2 gives a client qube RSA signatures without the signing prompt (ranked above). |
| [67-MEDIUM-OPTIN][a67m] | A storage qube can read memory of a Windows qube by changing the sector size of an attached disk (ranked above). |
| [76-MEDIUM-OPTIN][a76] | `zpool import -a` in dom0 mounts a ZFS pool that a qube wrote to its own volume (ranked above). |
| [87-MEDIUM-OPTIN][a87m] | qubes-ansible gives a qube from an untrusted backup root in another qube (ranked above). |
| [88-LOW-OPTIN][a88] | The split GPG playbook of the `qubesos.setup` Ansible collection lets any client qube add keys to the vault without a prompt. |

### Whonix and Kicksecure

| Report | What breaks |
|---|---|
| [15-LOW][a15] | Safety rails against connecting an anonymous qube to the wrong network. |
| [34-MEDIUM][a34] | The opt-in `onion-grater` profile `40_bisq.yml` lets one workstation turn off Tor networking for the others (`SETCONF DisableNetwork=1`) and leaks `.onion` lookups (`HS_DESC`). The same leak in three other profiles is covered by [49-MEDIUM][a49], whose fix is still an open pull request upstream. Also multi-line and regex bugs in custom profiles, `sdwdate` buffering whole response bodies (797 MiB of memory before the fix, 32 MiB after), and `replace-ips` fixes. Tested with real `tor` and `stem` (58 of 58) and `qubes-whonix` (28 of 28), and one `sdwdate` claim was refuted live: [patches][p-frontiers]. |
| [44-LOW][a44] | The firewall of Whonix Workstation didn't block IPv6 traffic other than TCP (fixed with `meta l4proto != tcp`). Also a `tirdad` SYN-cookie fix (19 of 40 connections stalled before, 0 of 40 after), a `replace-ips` guard against symlinks and FIFOs in `/home/user`, `sdwdate-gui`, and `0600` key permissions. The `anon-verify` `has.bsh` fix is upstream in `anon-gw-anonymizer-config` `3:22.1-1`. [`s8-whonix-kicksecure/`][p-s8] (7 patches). |
| [51-MEDIUM][a51] | Whonix 18 and Kicksecure: seven fixes inside one qube for privileged helpers, link confirmation and `bindp`: [patches][p-e1]. |
| [52-MEDIUM][a52] | Whonix 18 and Kicksecure: an AppArmor escape inside the qube through PAM helper scripts, plus `corridor`, `hardened-kernel`, `scurl-download`, `kloak` and `live-config-dist` fixes: [patches][p-e2]. |
| [65-MEDIUM][a65] | The elevated Whonix installer for Windows runs the first `VBoxManage.exe` it finds on `C:\`. Plus Kicksecure `tor-control-panel` and `systemcheck` fixes, GRUB, TrenchBoot and TrouSerS bounds bugs downgraded to LOW, and code quality fixes in C: [patches 13 to 23][p-final]. |

### Templates, builds and test infrastructure

| Report | What breaks |
|---|---|
| [53-HIGH-OPTIN][a53] | The Arch Linux templates ship their pacman master secret key (ranked above). The same report has 11 fixes for Qubes build, signing and prototype repositories, such as the signing size limit and the host-side `git` isolation of `qubes-builderv2`. |
| [63-MEDIUM][a63] | The Qubes ISO builder didn't check template signatures, and `qvm-create-windows-qube` installs an unverified tip into dom0 (ranked above). |
| [75-LOW][a75] | openQA trigger API: symlinks in the repo archive of a pull request can reach files of the openQA server. Only people who run that API need to act. |

### Community tools and sibling projects

| Report | What breaks |
|---|---|
| [54-MEDIUM][a54] | Community VPN packages can forward traffic in cleartext. Plus fixes for `mirage-qubes` (built as OCaml 5.5.2 with `-Werror`), `Qubes-VM-hardening` and NixOS templates, such as the `127.0.0.1` `sshd` of NixOS and `curl --fail` for `TommyTran732`: [11 third-party patches][p-c2]. |
| [55-HIGH-COMMUNITY][a55] | Wyng backups: whoever controls the backup storage can swap an encrypted archive for an unencrypted one (ranked above). Also fixes for `wyng-util-qubes`, `Qubes-Community/Contents`, SecureDrop and TFC. |
| [56-MEDIUM][a56] | Community Salt, Ansible and split-qrexec tools: a shared folder that follows symlinks out of the share, a Git service that ignores its policy argument, and 10 more fixes, tested with Salt 3007 among others: [patches][p-c3]. |
| [57-MEDIUM][a57] | Mirage firewall: a DNS-only rule with `proto=` let a client qube send that protocol anywhere (ranked above). Plus fixes for `qubes-app-split-git`, `qubes-tunnel` and other `QubesOS-contrib` packages. |
| [59-HIGH-SIBLING][a59] | Heads firmware: boot media can run shell commands as root inside Heads (ranked above). |
| [62-HIGH-SIBLING][a62] | Alpine and Gentoo templates, Whonix and Kicksecure, `rust-vmm`, MirageOS unikernels, quBSD, qusal and ansible-qubes (ranked above). |
| [64-HIGH-COMMUNITY][a64] | `qubes-os-helper` lets a qube write files into dom0, `liteqube` core-tor leaked UDP outside Tor, and an `arkenoi` testbed (ranked above). |

[19-HIGH-OPTIN][ret19] was retracted and closed upstream as intended behavior, with no security impact demonstrated. Its page stays as a visible retraction notice.

## Closest official Qubes bulletins for reports in this folder

[QSB-127][q127] ("Global clipboard injection", 5 December 2026) fixes the bug of [04-MEDIUM][a04] in `qubes-gui-daemon` 4.3.20, and credits hippalecryon first, then faycalbaklouti. [QSB-130][q130] (15 December) fixes XSA-537 and XSA-538 of [80-HIGH-UPSTREAM][a80] and [81-HIGH-UPSTREAM][a81] in `xen-hypervisor` 4.19.6-8.

Two other bulletins concern reports in folder `01`. [QSB-128][q128], "Colored frame bypass on certain windows", was issued for [02-HIGH][a1-02] and `#11316`. It credits faycalbaklouti and is fixed in `qubes-gui-daemon` 4.3.20 too. [QSB-132][q132] (17 December) fixes [08-MEDIUM][a1-08], the title-bar bug that used to be part of 47-MEDIUM, in `qubes-gui-daemon` 4.3.21. These bulletins were checked on 18 December 2026, up to QSB-132. The [advisories index][adv-bull] lists every bulletin that matches a report of this repository.

The table below maps other reports to the closest earlier bulletins, QSB-001 to QSB-128 in `qubes-secpack` as checked on 8 December 2026, with XSA numbers from the Qubes [XSA tracker][xsa]. A matching precedent alone doesn't move a report into folder `01`. Qubes itself has published bulletins on source analysis and for optional tools, so "still in this folder" means "not yet proven to this repository's bar", not "Qubes would not issue a bulletin".

| Report | Closest official bulletins, and why it is still in this folder |
|---|---|
| [04-MEDIUM][a04] clipboard | [QSB-127][q127], the bulletin for this bug.<br><br> Only this repository's own bar and link stability keep it here: it was shown in a test harness, not live, and not re-tested against 4.3.20. Placement to be reviewed again. |
| [01-MEDIUM][a01] preloaded disposables and StartApp | [QSB-047][q047]: disposables with more network access than configured. [QSB-104][q104], for `qubes.StartApp`: a file opened in the qube that holds it when the user meant to copy or move it to another qube.<br><br> Both placement reviews after the live [Trace 41][t41] voted to keep it here (records under the table). Stock `qubes-core-dom0` 4.3.53 already discards waiting preloads when the `netvm` of the template changes: that is the upstream fix for `QubesOS/qubes-issues#10525`, shipped as an ordinary update in 4.3.40 without a bulletin. The `11319` fix alone already makes a temporary rule expire on a waiting, paused preload. What remains is a lag of the 1 or 2 waiting disposables after a tightening in dom0 that heals itself, not a standing default gap that a qube can use at will as in QSB-047. `qubes.StartApp`: only app IDs longer than 37 characters, and none ships by default. |
| [07-LOW][a07] Split-GPG trust change | [QSB-071][q071], [QSB-084][q084].<br><br> Needs a non-default `qubes.Gpg` policy and the attacker's key already in the vault. Not shown live. |
| [33-MEDIUM-OPTIN][a33] split-ssh agent commands | [QSB-084][q084], [QSB-124][q124], [QSB-120][q120].<br><br> Opt-in `split-ssh`, tested with real OpenSSH in a harness, not live. |
| [37-MEDIUM][a37] Xen `bind_pt_irq` | [QSB-115][q115] (XSA-491), [QSB-088][q088] (XSA-428), [QSB-075][q075] (XSA-395).<br><br> The booted Ring -1 `#GP` proof ran in isolated QEMU `q35` with emulated Intel VT-d on `xen.git` `staging` ([Trace 48][t48]), not on a live Qubes dom0. It was reported to the Xen Project security team on 10 December 2026. The lock leak ([#11354][i11354], PR [qubes-vmm-xen#226][pr226], both open) is availability only. |
| [39-MEDIUM][a39] `usbip-host` use-after-free | [QSB-042][q042] (XSA-270), [QSB-092][q092] (XSA-432), [QSB-064][q064] (XSA-365).<br><br> Not reproduced live, and already public from its finder. |
| [40-MEDIUM-OPTIN][a40] Qubes Windows Tools and Windows PV drivers | [QSB-091][q091], [QSB-078][q078] (XSA-396), [QSB-082][q082] (XSA-403/405), [QSB-119][q119].<br><br> Opt-in. The Win64 binaries were verified under Wine 10.0 ([Trace 49][t49]; [#11361][i11361] to [#11364][i11364]), with no live Windows qube. marmarek closed `#11361`, about the pinned PV drivers, on 11 December 2026, because the upstream batch hypercall series is still being upstreamed. |
| [41-MEDIUM-OPTIN][a41] YubiKey PAM | [QSB-111][q111].<br><br> Opt-in package and a broken key file, tested with `pamtester` only. |
| [45-MEDIUM][a45] Xen IO-APIC crash and 17 more fixes | `0013`: [QSB-103][q103] (XSA-458), [QSB-075][q075] (XSA-395), [QSB-115][q115] (XSA-491). `0014`: [QSB-088][q088] (XSA-428). `0012`: none, since Qubes doesn't count mere denial of service ([XSA tracker][xsa]).<br><br> Source-bound or nested Xen only, and `0012` is crash-only. |
| [47-MEDIUM][a47] work-area exit | None, since only dom0 is involved.<br><br> No qube can cause it. The title-bar bug that this row used to describe moved to folder `01` as [08-MEDIUM][a1-08] on 8 December 2026. Its closest bulletins were QSB-073, QSB-072 and QSB-128, and [QSB-132][q132] now fixes it. |
| [48-MEDIUM][a48] USB/IP DMA flags and PV frontends | [QSB-042][q042] and [QSB-092][q092] for `0001` to `0003`; [QSB-078][q078] (XSA-396) for `0009` and `0010`.<br><br> The USB bugs were shown only in source-bound tests, without physical USB hardware, and the IOMMU keeps the DMA bugs inside `sys-usb`. `0009` and `0010` were also shown on bare metal, as crashes of the receiving qube. |
| [49-MEDIUM][a49] preloaded disposables, IPv6-off rules, DNS conntrack, Whonix | [QSB-047][q047] for the preloads; none for the rest.<br><br> The preloads as for 01-MEDIUM. The other items are below the bar. |

<details>
<summary>Placement reviews of 01-MEDIUM after Trace 41</summary>

Both reviews voted to keep 01-MEDIUM in this folder: [`claude-fable-5-2`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p6-2-preload-placement-review.md) and [`gemini-4-carbon`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p6-2-preload-placement-review.md).

</details>

## Newer patches for older reports

The table names newer patches, checked with strict `git am`, that replace older ones in `patches/`. For the other reports, their own patch is still the newest.

| Report | Newer patch |
|---|---|
| [02-MEDIUM][a02] | Commit 2/2 of [`pass2-unified/qubes-core-admin`][p-pass2], commit 12/12 of `pass2-unified/qubes-core-agent-linux`, and [`11317a` and `11317b`][p-core-python] |
| [03-MEDIUM][a03] | [`pass2-unified/qubes-core-admin-addon-whonix`][p-pass2] and commit 1/2 of [`s4 ...desktop-linux-manager`][p-s4-dlm]. The Firstboot fix (`qubes-anaconda-addon`) has no newer version. |
| [10-LOW][a10] | libvirt in [`pass2-unified/qubes-core-libvirt`][p-pass2], and the stubdomain start script as commits 1 and 2 of [`s2 ...02-qubes-vmm-xen-stubdom-linux-s2.patch`][p-s2-02] |
| [11-LOW][a11] | Commit 1/2 of [`pass2-unified/qubes-core-admin`][p-pass2] and `pass2-unified/qubes-core-admin-linux` |
| [12-LOW][a12] | Commits 1 to 9 of [`pass2-unified/qubes-core-agent-linux`][p-pass2], `pass2-unified/qubes-mgmt-salt-dom0-update`, and for the GPT tool commit 2/3 of [`p5-ipc-userspace/qubes-linux-utils`][p-p5] |
| [13-LOW][a13] | The USB proxy in [`p5-ipc-userspace`][p-p5]. U2F only in part: the fix for the ignored `ctap2-disable` switch exists only in the older patch. |
| [14-LOW][a14] | [`pass2-unified/qubes-app-linux-gpg-sign`][p-pass2], and Split-GPG2 in [`s6`][p-s6-sgpg2] and [`p5`][p-p5] |
| [15-LOW][a15] | [`pass2-unified/qubes-core-admin-addon-whonix`][p-pass2] |
| [17-INFO][a17] | Commits 1/8 to 4/8 of [`pass2-unified/qubes-core-qubesdb-pass2`][p-pass2] |

## Program counter control proofs

[Trace 46][t46] and [Trace 47][t47] checked whether any finding gives an attacker control of the program counter (`PC` or `RIP`). They cover the 56 reports this folder had then. With the fixes, every model and binary reports `PC_CONTROLLED = 0` (`56/56`), as the [proof ledger][v-pc] and the [runnable suite][r-pc] show. Reports 57 and later were added after these runs and have no such check.

Before the fixes, no `PC` control across a boundary was seen for 54 of the 56 reports on the tested harnesses and binaries. The two `Class D` cases are:

| Report | Path before the fix |
|---|---|
| [40-MEDIUM-OPTIN][a40], opt-in | `21/21 -> 0/21` non-executing mock vectors from `ShellExecuteExW` to the `F1` pipe and `SYSTEM`, and a 2-step grant-revoke page reuse of `PV-F2` (`Attempt == 101`), both in Linux harnesses. No live Windows qube was run. QWT `F3`, `fwprintf` `%n` in `log.c`, was modeled on Linux with `%n` turned off, as the Windows UCRT does by default, and not run on Windows. |
| [53-HIGH-OPTIN][a53], build hosts only | Host-side `git` in `qubes-builderv2` and `qubes-builderv2-github` ran helpers from `.git/config`, outside the TCB of an end-user Qubes R4.3 system, `1 -> 0` with the fix. |

[a01]: 01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md
[a02]: 02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md
[a03]: 03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md
[a04]: 04-MEDIUM-gui-daemon-stale-clipboard-injection.md
[a05]: 05-LOW-qubes-firewall-stop-and-restart-ip-leak.md
[a06]: 06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md
[a07]: 07-LOW-split-gpg-vault-crash-and-trust-poisoning.md
[a08]: 08-LOW-xen-hypervisor-and-toolstack-fixes.md
[a09]: 09-LOW-gui-agent-in-qube-memory-safety.md
[a1-02]: ../01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md
[a1-08]: ../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md
[a10]: 10-LOW-dom0-libvirt-kernel-stubdom-stability.md
[a11]: 11-LOW-dom0-qubesd-startup-and-save-failures.md
[a12]: 12-LOW-backup-restore-gpt-and-salt-update-error-handling.md
[a13]: 13-LOW-u2f-proxy-and-usb-proxy.md
[a14]: 14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md
[a15]: 15-LOW-whonix-wrong-netvm-safety-rails.md
[a16]: 16-LOW-qrexec-policy-and-daemon-robustness.md
[a17]: 17-INFO-qubesdb-daemon-cleanup.md
[a18]: 18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md
[a20]: 20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md
[a21]: 21-LOW-dom0-appicons-path-traversal.md
[a22]: 22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md
[a23]: 23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md
[a24]: 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md
[a25]: 25-LOW-qvm-template-u2f-and-defense-in-depth.md
[a26]: 26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md
[a27]: 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md
[a28]: 28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md
[a29]: 29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md
[a30]: 30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md
[a31]: 31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md
[a32]: 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md
[a33]: 33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md
[a34]: 34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md
[a35]: 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md
[a36]: 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md
[a37]: 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md
[a38]: 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md
[a39]: 39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md
[a40]: 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md
[a41]: 41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md
[a42]: 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md
[a43]: 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md
[a44]: 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md
[a45]: 45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md
[a46]: 46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md
[a47]: 47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md
[a48]: 48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md
[a49]: 49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md
[a50]: 50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md
[a51]: 51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md
[a52]: 52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md
[a53]: 53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md
[a54]: 54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md
[a55]: 55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md
[a56]: 56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md
[a57]: 57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md
[a58]: 58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md
[a59]: 59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md
[a60]: 60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md
[a61]: 61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md
[a62]: 62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md
[a63]: 63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md
[a64]: 64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md
[a65]: 65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md
[a66]: 66-MEDIUM-dom0-initramfs-sd-card-booted-as-dom0-root.md
[a67l]: 67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore.md
[a67m]: 67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md
[a69]: 69-LOW-OPTIN-linux-igb-vf-mac-filter-takeover-and-reset-leak.md
[a75]: 75-LOW-openqa-trigger-api-repo-artifact-symlinks.md
[a76]: 76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md
[a77]: 77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md
[a78]: 78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md
[a79]: 79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md
[a80]: 80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md
[a81]: 81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md
[a82]: 82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md
[a83]: 83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md
[a84]: 84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md
[a85]: 85-MEDIUM-xen-msix-descriptor-race-crashes-host.md
[a86]: 86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md
[a87l]: 87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md
[a87m]: 87-MEDIUM-OPTIN-qubes-ansible-restored-disp-mgmt-qube-gets-root.md
[a88]: 88-LOW-OPTIN-qubes-ansible-collections-split-gpg-import-without-prompt.md
[a89]: 89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md
[a90]: 90-MEDIUM-OPTIN-kde-plasma-dom0-qube-popup-hides-focused-qrexec-prompt.md
[a91]: 91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md
[a92]: 92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md
[adv-bull]: ../README.md#official-qubes-bulletins-that-match-these-reports
[d-mirage]: ../../docs/mirage-firewall-openbsd-flip-audit.md
[f01]: ../01-in-qubes-threat-model-qsb/README.md
[i11322]: https://github.com/QubesOS/qubes-issues/issues/11322
[i11324]: https://github.com/QubesOS/qubes-issues/issues/11324
[i11326]: https://github.com/QubesOS/qubes-issues/issues/11326
[i11327]: https://github.com/QubesOS/qubes-issues/issues/11327
[i11330]: https://github.com/QubesOS/qubes-issues/issues/11330
[i11331]: https://github.com/QubesOS/qubes-issues/issues/11331
[i11352c]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732
[i11354]: https://github.com/QubesOS/qubes-issues/issues/11354
[i11361]: https://github.com/QubesOS/qubes-issues/issues/11361
[i11364]: https://github.com/QubesOS/qubes-issues/issues/11364
[i11366]: https://github.com/QubesOS/qubes-issues/issues/11366
[i11367]: https://github.com/QubesOS/qubes-issues/issues/11367
[i11372]: https://github.com/QubesOS/qubes-issues/issues/11372
[i11391]: https://github.com/QubesOS/qubes-issues/issues/11391
[i11392]: https://github.com/QubesOS/qubes-issues/issues/11392
[i11407]: https://github.com/QubesOS/qubes-issues/issues/11407
[i11412]: https://github.com/QubesOS/qubes-issues/issues/11412
[i11420]: https://github.com/QubesOS/qubes-issues/issues/11420
[i11431]: https://github.com/QubesOS/qubes-issues/issues/11431
[i11434]: https://github.com/QubesOS/qubes-issues/issues/11434
[i11438]: https://github.com/QubesOS/qubes-issues/issues/11438
[i11437]: https://github.com/QubesOS/qubes-issues/issues/11437
[i6733]: https://github.com/QubesOS/qubes-issues/issues/6733
[i6768]: https://github.com/QubesOS/qubes-issues/issues/6768
[p-3p-08]: ../../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch
[p-4p-10]: ../../patches/fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch
[p-4p-22]: ../../patches/fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch
[p-4p-24]: ../../patches/fourth-pass/24-qubes-gui-agent-linux-clipboard-and-window-flags.patch
[p-c1]: ../../patches/verified/expansion/c1-top-community/README.md
[p-c2]: ../../patches/verified/expansion/c2-community-vpn-mirage-hardening/README.md
[p-c3]: ../../patches/verified/expansion/c3-community-salt-split-tools/README.md
[p-core-admin-old]: ../../patches/qubes-core-admin.patch
[p-core-python]: ../../patches/verified/core-python/README.md
[p-e1]: ../../patches/verified/expansion/e1-whonix-priv-browser/README.md
[p-e2]: ../../patches/verified/expansion/e2-whonix-net-system/README.md
[p-e3]: ../../patches/verified/expansion/e3-contrib-mirage/README.md
[p-e4]: ../../patches/verified/expansion/e4-qubes-extra/README.md
[p-eco]: ../../patches/verified/ecosystem-xenstored-20261211/README.md
[p-final]: ../../patches/verified/final-completion-20261212/README.md
[p-firewall-old]: ../../patches/qubes-core-agent-linux-firewall-leaks.patch
[p-frontiers]: ../../patches/verified/frontiers/README.md
[p-gui-old]: ../../patches/qubes-gui-daemon.patch
[p-linux-kernel]: ../../patches/verified/linux-kernel/README.md
[p-p1]: ../../patches/verified/post-saturation/p1-xen-419/
[p-p2]: ../../patches/verified/post-saturation/p2-linux-618/
[p-p3]: ../../patches/verified/post-saturation/p3-qemu-902/
[p-p4]: ../../patches/verified/post-saturation/p4-gui-x11/
[p-p5]: ../../patches/verified/post-saturation/p5-ipc-userspace/README.md
[p-p5-dir]: ../../patches/verified/post-saturation/p5-ipc-userspace/
[p-p6]: ../../patches/verified/post-saturation/p6-qubesd-net-whonix/README.md
[p-p6-dir]: ../../patches/verified/post-saturation/p6-qubesd-net-whonix/
[p-pass2]: ../../patches/verified/post-saturation/pass2-unified/README.md
[p-qubesdb-old]: ../../patches/qubes-core-qubesdb.patch
[p-s1]: ../../patches/verified/saturation/s1-xen-boot/
[p-s2]: ../../patches/verified/saturation/s2-qemu-stubdom/
[p-s2-02]: ../../patches/verified/saturation/s2-qemu-stubdom/02-qubes-vmm-xen-stubdom-linux-s2.patch
[p-s3]: ../../patches/verified/saturation/s3-linux-kernel/
[p-s4]: ../../patches/verified/saturation/s4-dom0-wm-gui/
[p-s4-dlm]: ../../patches/verified/saturation/s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch
[p-s5]: ../../patches/verified/saturation/s5-admin-salt-ansible-aem/
[p-s6]: ../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/
[p-s6-sgpg]: ../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch
[p-s6-sgpg2]: ../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch
[p-s7]: ../../patches/verified/saturation/s7-windows-tools-pvdrivers/
[p-s8]: ../../patches/verified/saturation/s8-whonix-kicksecure/
[p-splitgpg-old]: ../../patches/qubes-app-linux-split-gpg.patch
[p-userspace-c]: ../../patches/verified/userspace-c/README.md
[p-withdrawn]: ../../patches/WITHDRAWN.md
[p-xen-qemu]: ../../patches/verified/xen-qemu/README.md
[pr1015]: https://github.com/QubesOS/qubes-core-admin/pull/1015
[pr102]: https://github.com/QubesOS/qvm-create-windows-qube/pull/102
[pr1042]: https://github.com/QubesOS/qubes-core-admin/pull/1042
[pr226]: https://github.com/QubesOS/qubes-vmm-xen/pull/226
[pr255]: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
[pr260]: https://github.com/QubesOS/qubes-core-qrexec/pull/260
[pr263]: https://github.com/QubesOS/qubes-core-qrexec/pull/263
[pr273]: https://github.com/QubesOS/qubes-builderv2/pull/273
[pr279]: https://github.com/QubesOS/qubes-gui-agent-linux/pull/279#discussion_r4803713349
[pr43]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43
[pr488]: https://github.com/QubesOS/qubes-manager/pull/488
[pr60]: https://github.com/QubesOS/qubes-ansible/pull/60
[q042]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-042-2018.txt
[q047]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-047-2019.txt
[q064]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-064-2021.txt
[q071]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-071-2021.txt
[q075]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-075-2022.txt
[q078]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt
[q082]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-082-2022.txt
[q084]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt
[q088]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt
[q091]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-091-2023.txt
[q092]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-092-2023.txt
[q103]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-103-2024.txt
[q104]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-104-2024.txt
[q111]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-111-2026.txt
[q115]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-115-2026.txt
[q119]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-119-2026.txt
[q120]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-120-2026.txt
[q124]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-124-2026.txt
[q126]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt
[q127]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt
[q128]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt
[q130]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt
[q132]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt
[r-pc]: ../../reproducers/pc-control-proofs/README.md
[ret19]: ../retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md
[root]: ../../README.md
[sec]: ../../SECURITY.md
[t01]: ../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt
[t02]: ../../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt
[t03]: ../../traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt
[t04]: ../../traces/04-qmemman-310-digit-dom0-freeze.txt
[t09]: ../../traces/09-live-preloaded-disposables-keep-old-firewall.txt
[t15]: ../../traces/15-live-qubesdb-dom0-stack-aslr-leak.txt
[t24]: ../../traces/24-real-source-setuid-gui-cardinal-overflow.txt
[t26]: ../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt
[t29]: ../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt
[t30]: ../../traces/30-live-qrexec-11331a-h02-pre-and-post-fix.txt
[t31]: ../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt
[t32]: ../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt
[t35]: ../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt
[t36]: ../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt
[t37]: ../../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt
[t38]: ../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt
[t39]: ../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt
[t40]: ../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt
[t41]: ../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt
[t46]: ../../traces/46-pc-register-control-absence-and-boundary-proofs.txt
[t47]: ../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt
[t48]: ../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt
[t49]: ../../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt
[t51]: ../../traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt
[t56]: ../../traces/56-live-qrexec-11366-split-gpg2-rsa-signing-subkey-pkdecrypt.txt
[t59]: ../../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt
[v-pc]: ../../verification/pc-control-proofs/README.md
[w13]: ../WORKAROUNDS.md#13-dom0-memory-manager-check-and-recover
[w20]: ../WORKAROUNDS.md#20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation
[w22]: ../WORKAROUNDS.md#22-third-party-wyng-encrypted-backups-wyng-backup--wyng-util-qubes-plaintext-archive-swap-self-check
[wa]: ../WORKAROUNDS.md
[xsa]: https://www.qubes-os.org/security/xsa/

Models used: text of this index by Claude Opus 5.5, and the models of each finding, patch and review are on its report. GPT 6.3 Astra reviewed the fix states of 20 and 21 December.
