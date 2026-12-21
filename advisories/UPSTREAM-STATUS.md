# Where the security findings stand upstream

This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them. It was last checked on 18 December 2026 at 05:57 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects. Twelve more GitHub checks followed, the last on 21 December at 16:28 UTC. The fixed findings follow at the end.

| State | Findings | What it means |
|---|---:|---|
| Fixed upstream | 13 | The fix is in something users can install: a tagged release, a stable package, or a testing repository named by a Qubes security bulletin. |
| Fix merged, not released | 4 | The fix is merged but no release has it yet. |
| Fix under review | 20 | A maintainer is reviewing or testing a fix, or wrote one. |
| Maintainer reaction, no fix | 15 | A maintainer answered, but no fix is in progress: they declined, asked for something else first, or acknowledged a private report. |
| No reaction yet | 49 | Reported, and no maintainer has answered yet. Labels and other triage don't count as an answer. |
| Not reported yet | 3 | Written up here but not sent to the project; the row says why. |
| Total | 104 | |

Priority is the `[kind:priority]` tag of the report, or its planned tag when the report isn't sent yet. A later Qubes issue adds its tag to the row without moving it. Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated. The Qubes Forum guides are not rated either, because they get courtesy notes instead of tagged reports. The report on Xen FRED and `spec-ctrl=ibpb-entry` isn't counted. The Xen security team answered on 17 December that it is intended behaviour, not a security issue ([retracted reports][retracted]).

## High (4)

### High: fix under review (2)

- The published Arch Linux template contains its pacman master secret key.<br>Labelled security and P: major. marmarek: no QSB, since community templates aren't security-supported, "But (if correct) this definitely want fixing." DemiMarie asked on 16 December about revoking the published keys too, and we answered the same day. On 19 December marmarek merged the builder fix, so new template builds leave the key out. No template built with it is published yet. The same day he requested changes on the fix for installed templates: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?" On 20 December we pushed a revision dropping `--gpgdir` so the fix updates whichever keyring pacman uses. [QubesOS/qubes-issues#11350], [QubesOS/qubes-builder-archlinux#83], [QubesOS/qubes-core-agent-linux#712], [advisory][a2-53-high]
- Heads: untrusted boot media reach eval/sed and a BusyBox cpio traversal in the initrd, and Restricted Boot allows unsigned ISOs.<br>Thierry Laurion, the Heads maintainer, opened his own fix series as a draft pull request on 15 December, set to close our issue. It has no review yet and is not merged. [linuxboot/heads#2280], [linuxboot/heads#2295], [advisory][a2-59-high]

### High: maintainer reaction, no fix (1)

- Xen ioreq: a compromised stubdomain can make Xen free a host page that its HVM qube keeps mapped.<br>Qubes declined to carry our patch on 10 December (marmarek: "For stuff like this, we will apply the official patch when available."). We reported it to the Xen security team on 2 December, followed up on 10 December and asked on 21 December if an advisory was planned. No reply from the team or on xen-devel by 21 December, and no Xen advisory yet. [QubesOS/qubes-issues#11325], [QubesOS/qubes-vmm-xen#227], [xen-devel RFC][r1], [advisory][a1-00a-high]

### High: no reaction yet (1)

- qubes-os-helper: copying a folder or Salt formula from a qube lets the qube write other files into dom0.<br>[Gizooyx/qubes-os-helper#1], [Gizooyx/qubes-os-helper#2], [advisory][a2-64-high]

## Medium (31)

### Medium: fix merged, not released (2)

- Fresh installs trust the devel and community-templates RPM keys, and dom0 updates accepted packages signed by them.<br>Solved differently by marmarek: dom0 updates now use only the keys of enabled repositories. Merged for R4.4 on 15 December, and he plans an R4.3 backport after more testing. [QubesOS/qubes-core-admin-linux#254], [QubesOS/qubes-issues#11404]
- Initial setup ignores unticking "Automatically accept USB keyboard".<br>Merged on 16 December, which closed the issue. The package is in the R4.4 development testing repository. There is no R4.3 package yet. [QubesOS/qubes-issues#11408], [QubesOS/qubes-anaconda-addon#30], [advisory][a2-03-medium]

### Medium: fix under review (13)

- Named disposables lose their disposable template's firewall rules after qubesd restarts.<br>ben-grande reviewed the fix on 16 December. The revision he asked for and our answers went out the same evening. [QubesOS/qubes-issues#11318], [QubesOS/qubes-core-admin#1000], [advisory][a1-04-high]
- Expired firewall rules still apply after a qubesd restart.<br>marmarek asked for changes on 11 December. Our revision of 15 December waits for his next look. [QubesOS/qubes-issues#11319], [QubesOS/qubes-core-admin#999], [advisory][a1-05-medium]
- A qube can keep recording from a detached microphone by reading slowly.<br>DemiMarie commented on 14 December: "That actually might fix some other audio-related issues. pacat-simple-vchan certainly should not block." No formal review yet. [QubesOS/qubes-issues#11368], [QubesOS/qubes-gui-daemon#198], [advisory][a1-05-high]
- An untrusted backup qube named `disp-mgmt-<target>` gets root in `<target>` through qubesctl.<br>marmarek queued the fix for an openQA test run on 16 December (label openqa-pending). No review comments yet. [QubesOS/qubes-issues#11412], [QubesOS/qubes-mgmt-salt#50], [advisory][a2-02-medium]
- `qubes.OpenURL` starts local programs in Windows qubes with Qubes Windows Tools.<br>omeg approved the fix on 10 December. It is not merged yet. [QubesOS/qubes-issues#11363], [QubesOS/qubes-core-agent-windows#20], [advisory][a2-40-medium]
- `qubes.OpenInVM` runs batch files in Windows qubes with Qubes Windows Tools.<br>omeg proposed a different approach on 14 December: keep a stored list of approved file handlers. We answered on 16 December with test results for two ways to store it. His choice is pending. [QubesOS/qubes-issues#11364], [QubesOS/qubes-core-agent-windows#21], [advisory][a2-40-medium]
- Preloaded disposables keep stale firewall rules and tags after template changes.<br>ben-grande reviewed the fix on 16 December: "Looks alright. This empty rule works to mark things outdated because the default is not empty." Not merged yet. [QubesOS/qubes-issues#11372], [QubesOS/qubes-core-admin#1015], [advisory][a2-01-medium]
- The installer's default boot entry runs `/ks.cfg` and unsigned driver updates from any OEMDRV-labelled volume.<br>fepitre approved the fix on 16 December. It is not merged yet. marmarek wrote on the issue on 12 December: "we can disable OEMDRV as an extra hardening". [QubesOS/qubes-issues#11406], [QubesOS/qubes-anaconda#43]
- dom0 boots an untrusted root file system from a second disk or an SD card.<br>marmarek wrote on 13 December that the fix "might work as a temporary solution". He added that the no-hostonly mode of the signed UKI build must work too. Our revision of 15 December adds that mode and asks him one question. No answer yet. [QubesOS/qubes-issues#11407], [QubesOS/qubes-core-admin-linux#255], [advisory][a2-66-medium]
- Changing an HVM's net qube leaves its stubdomain connected to the old net qube.<br>marmarek asked on 16 December for a proper fix in libxl and the stubdomain. We sent two pull requests that night. Neither has been reviewed yet. On 17 December ben-grande requested regression tests and asked that the pre-set handler stop detaching the old net qube. We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect. The handler change is in the draft [QubesOS/qubes-core-admin#1044]. That evening ben-grande said the draft still misses his original concern: a failed detach can also break the loop. We revised the draft that night, so an error on one qube no longer stops the loop. We also asked him whether a failed detach should block that qube's traffic through the old net qube. [QubesOS/qubes-issues#6829], [QubesOS/qubes-core-admin#1029], [QubesOS/qubes-core-admin#1044], [QubesOS/qubes-vmm-xen#231], [QubesOS/qubes-vmm-xen-stubdom-linux#78]
- split-ssh on a Fedora vault loads keys without their `.ssh-add-option` limits.<br>DemiMarie asked on 14 December to treat an unreadable option file as an error. Our revision and answer went out on 16 December. On 18 December she wrote: "I would switch to Python for this." That night we moved key loading into one Python program and replied. [QubesOS/qubes-issues#11396], [QubesOS/qubes-app-linux-split-ssh#3], [advisory][a2-33-medium]
- qrexec passes the requested target, not the resolved one, to the RemoteVM transport.<br>marmarek requested changes on 20 December. On the changed line, he asked: "`self.target` as in the non-remote case?" We replied that day: the fix keeps the name because the relay requires one and `self.target` can be a UUID. [QubesOS/qubes-core-qrexec#263], [advisory][a2-20-medium]
- Mirage firewall: a DNS-only rule with `proto=` lets a qube send to any address and port.<br>palainp, the maintainer, wrote his own fix on 13 December, and our end-to-end test of it passed. It is not merged yet. [mirage/qubes-mirage-firewall#238], [mirage/qubes-mirage-firewall#243], [advisory][a2-57-medium]

### Medium: maintainer reaction, no fix (2)

- Qube Manager and the Template Manager show text from qubes as Qt rich text, so dom0 decodes images that a qube supplies.<br>marmarta closed the pull request unmerged on 15 December. She asked us to "rewrite this in normal, readable, concise manner". We rewrote it and asked her on 16 December to reopen it. No answer yet. [QubesOS/qubes-manager#488], [advisory][a2-83-medium]
- A qube's popup can cover the qrexec confirmation prompt while the prompt keeps the keyboard focus. The next Enter then approves the preselected target, on Xfce and on KDE when KWin focuses the prompt.<br>We described it on the open feature request on 17 December. That day marmarek said it would probably be better to restart the prompt's one-second wait whenever a qube window covers the prompt. [QubesOS/qubes-issues#6768], [advisory][a2-91-medium]

### Medium: no reaction yet (14)

- Existing connections survive a new firewall rule that blocks a port range or ICMP.<br>[QubesOS/qubes-issues#11321], [QubesOS/qubes-core-agent-linux#704], [advisory][a1-07-medium]
- split-gpg2 lets a client qube sign with an RSA subkey by requesting decryption.<br>No review yet, and no reply from the Qubes security team to the private report of 10 December. [QubesOS/qubes-issues#11366], [QubesOS/qubes-app-linux-split-gpg2#43], [advisory][a2-58-high]
- qvm-create-windows-qube's `install.sh` installs code from an unsigned commit into dom0 after "Good signature".<br>[QubesOS/qubes-issues#11392], [QubesOS/qvm-create-windows-qube#102], [advisory][a2-63-medium]
- `qubes-open` runs a `.desktop` file sent through `qubes.OpenInVM`, even with `--view-only`.<br>[QubesOS/qubes-core-agent-linux#715]
- The 4.2 to 4.3 upgrade adds the disk of a qube to the LVM devices file of dom0.<br>[QubesOS/qubes-dist-upgrade#26]
- A Windows qube can leak memory to its block-device provider when the sector size changes on a live disk.<br>No reply on win-pv-devel or on the Qubes issue yet, and no xenvbd commit since November. [win-pv-devel report][r2], [QubesOS/qubes-issues#11420], [advisory][a2-67-medium]
- In dom0, `zpool import -a` imports and mounts a ZFS pool that a qube wrote to its own volume. The qube's code can then run in dom0.<br>We sent the fix as a pull request on 17 December. Its first CI run failed on a DNS error while pulling a container image. Outside CI, the packages from that run install without errors ([proof][zfs-proof]). [QubesOS/qubes-issues#11424], [QubesOS/qubes-zfs#5], [advisory][a2-76-medium]
- Under opt-in onion-grater profiles, a workstation sees other workstations' onion services and lookups.<br>[Whonix/onion-grater#15], [Whonix/onion-grater#16], [advisory][a2-34-medium]
- shaker serves every repository over `qubes.Git`, not only the one named in the call.<br>[unman/shaker#36], [advisory][a2-56-medium]
- The OpenBSD template ships an unpatched DNS resolver, and its update check is off.<br>[Nio692001/qubes-bsd-guests#1], [advisory][a4-01-medium]
- SecureDrop Workstation attaches a USB device with storage and keyboard interfaces whole to sd-devices, and the device's keyboard got root there.<br>No reply yet. Private report to the SecureDrop security team, 17 December, [advisory][a4-10-medium]
- An HVM guest can crash Xen by racing reads of its MSI-X table against MSI-X disable. For Qubes OS this is a denial of service.<br>No reply yet. Private report to the Xen security team, 17 December, [advisory][a2-85-medium]
- An x86 PV guest can crash Xen with a grant-table cache flush that runs past the end of its page. For Qubes OS this is a denial of service.<br>No reply yet. Xen 4.21 and later no longer implement the operation on x86, but the Xen 4.19 of R4.3 still does. On 21 December we opened and closed a Qubes issue (`bug:low`) as not planned, since Qubes OS counts a host crash as denial of service. Private report to the Xen security team, 18 December, [QubesOS/qubes-issues#11432], [proof][gnttab-proof]
- virglrenderer amdgpu: a blob size is not checked against its buffer, so a guest can unmap or overwrite host memory next to it. Qubes OS is not affected.<br>No reply to the RFC patch mailed on 16 December, and no related virglrenderer commit or merge request since. RFC patch mailed to the amdgpu native-context authors, Cc virglrenderer-devel, 16 December

## Low (36)

### Low: fix merged, not released (1)

- `qvm-template` accepts non-regular files from template packages.<br>marmarek merged the fix into `main` on 19 December. No R4.3 package has it yet. [QubesOS/qubes-core-admin-client#546]

### Low: fix under review (4)

- The Gentoo template build accepts unsigned hashes appended to a signed `.DIGESTS` file.<br>DemiMarie asked on 14 December whether Sequoia should be used, and wrote on 17 December that "`sequoia-sqv` in the images is a good idea", which needs a change to the builder images first. [QubesOS/qubes-issues#11386], [QubesOS/qubes-builder-gentoo#15], [advisory][a2-62-high]
- An untrusted backup restored in paranoid mode can leave `backup-restore-mgmt` on a restored qube, which then gets admin calls.<br>marmarek queued the client fix for an openQA test run on 18 December (label openqa-pending). No review comments yet. [QubesOS/qubes-issues#11358], [QubesOS/qubes-core-admin-client#543], [QubesOS/qubes-core-admin#1032], [advisory][a2-02-medium]
- Mirage firewall skips `drop dsthost=` rules when the DNS lookup fails.<br>palainp's fix of 13 December covers the two points. It is not merged yet. [mirage/qubes-mirage-firewall#239], [mirage/qubes-mirage-firewall#244], [advisory][a2-57-medium]
- fwupd's Qubes `update-heads` path accepts firmware metadata whose `.jcat` has only a checksum and no signature, so a compromised UpdateVM can stage firmware in dom0. Shipped R4.3.2 is protected by its own fwupd patch.<br>On 19 December, hughsie, a fwupd maintainer, wrote on our fix: "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`". On 20 December he requested changes and wrote about the OpenSSL check: "yet another external tool seems kinda crazy". We agreed that dom0 shouldn't need OpenSSL or `jcat-tool verify`. We asked whether to remove the experimental `update-heads` command or have it read its release from metadata fwupd already verified. Later that day marmarek showed that `jcat-tool verify` accepts a jcat file with only hashes. He wants "some standalone verification in front of" the fwupd daemon, and he asked whether fwupd plans to support Heads updates itself. The fix is not merged yet. [fwupd/fwupd#11617], [advisory][a4-08-low]

### Low: maintainer reaction, no fix (4)

- A Split GPG client can make the backend trust any key in its keyring, for all clients.<br>DemiMarie commented on the issue on 14 December: "That is so wierd. gpg making this persistant is… odd." We sent the fix as a pull request on 17 December. No maintainer has reviewed it yet. [QubesOS/qubes-issues#11398], [QubesOS/qubes-app-linux-split-gpg#125], [advisory][a2-07-low]
- A paranoid-mode restore can set the `sriov-pool` feature that an open pull request adds, so disposables of a restored template get a VF.<br>ben-grande answered our comment on 15 December. He suggested developer documentation for paranoid mode first and wrote: "Wait for Marek's input on this." On 20 December Zrubi, who wrote the pull request, reworked it and wrote that this point is "Not addressed in this update". [QubesOS/qubes-core-admin#1013], [advisory][a2-67-low]
- A qube's MMIO requests can end up in a dom0 RAM page when a PV dom0 on the unreleased qubes-dev kernel serves a VirtIO device for it. No released Qubes OS kernel has this code.<br>valpackett, who wrote that code, answered on 19 December: "That patch is probably not going anywhere (as gntdev-dmabuf also requires PVH dom0). I'll make sure to drop it from the branch to avoid further attention." The patch is still on the branch. [QubesOS/qubes-issues#11422]
- Heads: an unsigned trigger file in `/boot` softens the tamper warning.<br>Someone else reported it in 2024, and a Heads developer replied then that "maybe it would be best to remove this". The report is still open, and the new Heads fix series doesn't touch it. [linuxboot/heads#1600], [advisory][a4-09-low]

### Low: no reaction yet (27)

- An untrusted backup qube named `disp-mgmt-<target>` gets root in `<target>` through qubes-ansible.<br>[QubesOS/qubes-ansible#60], [advisory][a2-87-medium]
- The Split GPG playbook lets any client import keys into a shared vault without a prompt.<br>[QubesOS/qubes-ansible-collections#5], [advisory][a2-88-low]
- Disposables get the default GUI and audio qube's tags, which policy rules match.<br>[QubesOS/qubes-issues#11371], [QubesOS/qubes-core-admin#1014]
- `admin.vm.feature.CheckWithTemplate` silently ignores unknown `+options`.<br>marmarek set the issue to P: minor on 13 December. [QubesOS/qubes-issues#11374], [QubesOS/qubes-core-admin#1017]
- The Gentoo overlay checks any tag on the commit instead of the requested tag.<br>marmarek set the issue to P: minor on 13 December. [QubesOS/qubes-issues#11387], [QubesOS/qubes-gentoo#41], [advisory][a2-62-high]
- An IPv6 Destination Options header lets UDP and TCP past `drop` rules.<br>[QubesOS/qubes-core-agent-linux#714], [advisory][a2-24-medium]
- Btrfs installs have no LVM devices file, so a qube can block an LVM pool added later.<br>No maintainer reaction yet. Another contributor opened a fix on 16 December. It has no review yet. [QubesOS/qubes-issues#11413], [QubesOS/qubes-anaconda-addon#31]
- Expired firewall rules stay active after suspend and resume.<br>[QubesOS/qubes-core-admin#1036]
- The emergency restore steps for v4 backups extract parts before verifying them.<br>[QubesOS/qubes-doc#1788]
- openQA unpacks a pull request's repo artifact with symlinks that reach files outside it.<br>[QubesOS/openqa-tests-qubesos#70], [advisory][a2-75-low]
- sys-gui keeps global write access after its permissions are lowered to `ro`.<br>[QubesOS/qubes-issues#11416], [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102], [advisory][a2-84-low]
- A qube's firewall chain stays in the net qube it leaves, so the next qube with that address briefly gets its rules.<br>No review of the fix yet. After our comment, andrewdavidwong reopened the older report on 16 December. On 18 December we revised the fix in [QubesOS/qubes-core-admin#1042] so that an error on one qube no longer stops a change of the default net qube for the other qubes. ben-grande raised that problem on our draft [QubesOS/qubes-core-admin#1044]. [QubesOS/qubes-core-admin#1042], [QubesOS/qubes-issues#6733], [advisory][a2-78-low]
- An opt-in limited sys-gui can assign dom0's PCI devices to the qubes it displays.<br>[QubesOS/qubes-issues#11423], [advisory][a2-92-low]
- quBSD: jailed apps can read the clipboard through xephyr-xclip without a paste.<br>[BawdyAnarchist/quBSD#13], [BawdyAnarchist/quBSD#14], [advisory][a2-62-high]
- The qubes-win-idd-driver testbed policy lets its management qube open a shell in another qube and capture dom0 windows.<br>[arkenoi/qubes-win-idd-driver#10], [arkenoi/qubes-win-idd-driver#11], [advisory][a2-64-high]
- `qubes-dispvm-fetch --sha256` accepts extra files from the disposable into dom0.<br>[arkenoi/qubes-dispvm-fetch#1], [arkenoi/qubes-dispvm-fetch#2], [advisory][a2-64-high]
- qubes-mcp: the hub can write the firewall of a clone of a lead on the lead's gateway.<br>[alex-schose/qubes-mcp#2], [advisory][a4-02-low]
- qubes-mcp: a `menu-items` value with a path makes dom0 recolour the dom0 user's PNG files.<br>[alex-schose/qubes-mcp#3], [advisory][a4-03-low]
- qubes-mcp: the hub and the AI qubes can test whether a guessed qube name exists.<br>[alex-schose/qubes-mcp#4], [advisory][a4-04-low]
- qubes-salt-config: an allowed caller can skip the RemoteVM prompts by calling the relay's gRPC service directly.<br>[slchris/qubes-salt-config#98], [advisory][a4-06-medium]
- qubes-air: a remote-work qube can skip local RemoteVM policy through the relay's SSH service.<br>[slchris/qubes-air#123], [advisory][a4-07-low]
- SeaBIOS runs CBFS payloads without measuring them into the TPM.<br>No reply on the SeaBIOS list to the report of 17 December. [SeaBIOS list report][r24], [advisory][a4-05-low]
- igb: an untrusted VF can take the receive-address filter of the PF and of a sibling VF, and its filters survive a VF reset. Default Qubes OS is not affected.<br>No reply to the RFC patch series mailed on 17 December. [igb RFC patch series][r25], [advisory][a2-69-low]
- A guest that enables MSI while an MSI-X vector is mapped leaves the device without MSI-X for the next guest.<br>No reply yet. Private report to the Xen security team, 17 December, [advisory][a2-87-low]
- After a forced PCI detach, the old guest can still read and set the MSI-X mask bits of the device for its new owner.<br>No reply yet. Private report to the Xen security team, 17 December, [advisory][a2-86-low]
- Xen FRED: a page fault on the return to a PV guest can hand that guest another domain's page-fault address.<br>No reply yet. On 21 December we opened a Qubes issue for R4.4. Private report to the Xen security team, 17 December, [QubesOS/qubes-issues#11431], [advisory][a2-79-low]
- xen-netback: when a guest disconnects, a pending zerocopy completion can write to the guest's freed queue, which panics the net qube. The crash was reproduced only with a test delay that holds the race window open. On Linux 6.12 the race showed up only with bridged vifs, not with the routing a Qubes net qube does.<br>No reply yet. Private report to the Xen security team, 17 December, with a follow-up on Linux 6.12 the same day, [proof][netback-proof], [6.12 proof][netback-612-proof]

## Not rated (20)

### Not rated: fix merged, not released (1)

- Wyng accepts an unencrypted archive swapped in for an encrypted one.<br>Chris Laprise opened and closed the Codeberg issue: the fix is in the 08beta and 09alpha branches since 13 December (commits 736a4b1654 and b0e1597237). No release carries it yet. The newest tag is v0.8.1 from May. [tasket/wyng-backup#311], [advisory][a2-55-high]

### Not rated: fix under review (1)

- Windows PV xenvif: a net qube can make the Windows kernel read out of bounds.<br>Tu Dinh (Vates) answered on win-pv-devel on 16 December: "This is being fixed via a separate series." His xenvif series of 11 December includes "receiver: Validate GSO packets before segmenting them". It is not applied to xenvif yet. [Tu Dinh's xenvif series][r3], [advisory][a2-40-medium]

### Not rated: maintainer reaction, no fix (8)

- Xen vPIC: an HVM guest with two vCPUs can crash the host.<br>The Xen security team answered privately on 16 December and acknowledged the new reports. No advisory or fix is public yet. On 21 December we opened and closed a Qubes issue (`bug:mid`) as not planned, since Qubes OS counts a host crash as denial of service. Private report to the Xen security team, 16 December, [QubesOS/qubes-issues#11438]
- Xen: a far single-shot timer can stop scheduling on a host CPU (for Qubes OS a denial of service).<br>The Xen security team answered privately on 16 December and acknowledged the new reports. No advisory or fix is public yet. On 21 December we opened and closed a Qubes issue (`bug:mid`) as not planned, since Qubes OS counts this as denial of service. Private report to the Xen security team, 16 December, [QubesOS/qubes-issues#11433]
- Xen ioreq: a device model can make Xen free a page its guest still maps.<br>The Xen security team answered privately on 16 December and acknowledged the new reports. No advisory or fix is public yet. The High ioreq bug above takes a different path. Its patch doesn't fix this one. On 21 December we opened a Qubes issue (`sec:mid`). Private report to the Xen security team, 16 December, [QubesOS/qubes-issues#11435]
- libxl: a guest CD-ROM eject crashes the xl monitor, a regression of XSA-175/178. Qubes OS doesn't use this libxl path.<br>The Xen security team answered privately on 16 December and acknowledged the new reports. No advisory or fix is public yet. Private report to the Xen security team, 16 December
- Alpine template: `git-remote-qubes` ignores the qrexec argument.<br>The author answered privately on 12 December and won't take reports from us. No fix. [ayakael.net/forge/qports][r4], [advisory][a2-62-high]
- Any guest can stall xenstored watch events.<br>Qubes declined to carry the patch on 11 December: marmarek wrote that "relevant XSA (and other) patches are pulled via point releases". No reply on xen-devel. [QubesOS/qubes-vmm-xen#229], [xen-devel RFC][r5], [advisory][a2-60-medium]
- privcmd VMAs can be moved with `mremap()` (Qubes OS not affected).<br>The Xen security team answered privately on 13 December. No reply on the lists and no fix in Linux mainline. [LKML and xen-devel RFC][r6], [advisory][a2-28-low]
- usbip-host use-after-free and vhci unlink bugs.<br>Greg Kroah-Hartman declined the series on 13 December: "Again, no, please stop." A series already on the list isn't sent again. [linux-usb RFC][r7], [advisory][a2-39-medium]

### Not rated: no reaction yet (7)

- Xen `bind_pt_irq` trusts bounds from a device-model stubdomain.<br>No reply on xen-devel or to the private report, and no fix in Xen staging. On 21 December we opened a Qubes issue (`sec:mid`). [QubesOS/qubes-issues#11437], [xen-devel RFC][r8], [advisory][a2-37-medium]
- C xenstored use-after-free after `XS_RELEASE` with a stubdomain.<br>No reply on xen-devel, and no xenstored commit in Xen staging since. [xen-devel RFC][r9], [advisory][a2-26-high]
- Viridian synthetic timer overflow on release Xen.<br>No reply on xen-devel, and no viridian commit in Xen staging since. [xen-devel RFC][r10]
- `xen-netback` trusts the control ring producer index.<br>No reply on netdev or xen-devel, and no matching fix in Linux mainline. [netdev and xen-devel RFC][r11], [advisory][a2-39-medium]
- `xen-netfront` reads RX responses twice.<br>No reply on netdev or xen-devel, and no netfront commit in Linux mainline since. [netdev and xen-devel RFC][r12], [advisory][a2-48-medium]
- `privcmd_ioctl_mmap_resource()` doesn't validate the VMA (Qubes OS not affected).<br>No reply on the lists, and no privcmd commit in Linux mainline since. [LKML and xen-devel RFC][r13], [advisory][a2-28-low]
- QEMU `hw/usb/xen-usb.c` backend bugs.<br>No reply to the private report of 10 December, and no xen-usb commit in QEMU since. Private report to the Xen security team, 10 December, [advisory][a2-38-medium]

### Not rated: not reported yet (3)

The audit's agents never post on the Qubes Forum. Each guide below has a draft courtesy note. On 17 December the audit's owner decided to post the notes there.

- The Qubes Forum WireGuard guide with a namespace kill switch leaks client traffic outside the tunnel after the VPN qube's net qube is changed and changed back.<br>The guide is unchanged since July 2025. [forum.qubes-os.org/t/35168][r14], [advisory][a3-01-high]
- The Qubes Forum OpenVPN guide says a Qubes firewall setting can prevent DNS leaks, but that setting always allows DNS and ping. With the tunnel down, DNS queries and a ping left sys-net in cleartext from the qubes behind the VPN qube.<br>The guide is unchanged since September 2023. [forum.qubes-os.org/t/3354][r26], [advisory][a3-02-high]
- The Qubes Forum `sys-dns` guide promises encrypted DNS, but on Qubes OS 4.2 and later the qubes behind it still send DNS queries in cleartext. A later reply's nftables rules work until the net qube of `sys-dns` is set to none and back.<br>The guide is unchanged since September 2023. [forum.qubes-os.org/t/13749][r27], [advisory][a3-02-high]

## Fixed upstream (13)

- dom0 `xen-blkback` use-after-free.<br>Fixed by XSA-544 and QSB-129 (11 December). Fixed R4.3 kernels have been in testing since 10 December and in stable since 20 December (6.18.68-1, 7.3.9-1 and 6.12.122-1). [QubesOS/qubes-linux-kernel#1426], [QubesOS/qubes-issues#11315], [QSB-129][r15], [QubesOS/updates-status#7107], [QubesOS/updates-status#7108], [QubesOS/updates-status#7109], [advisory][a1-01-high]
- The coloured border is skipped on override-redirect popups.<br>Fixed by QSB-128 in qubes-gui-daemon 4.3.20, which reached the R4.3 stable repositories on 16 December. [QubesOS/qubes-issues#11316], [QSB-128][r16], [QubesOS/updates-status#7078], [advisory][a1-02-high]
- A qube can cover its own window's title bar and coloured frame.<br>Fixed by QSB-132 (17 December) in qubes-gui-daemon 4.3.21, which is in the R4.3 testing repositories, not yet in stable. marmarek merged the fix on 17 December, and andrewdavidwong raised the issue to P: critical. [QubesOS/qubes-issues#11351], [QubesOS/qubes-gui-daemon#193], [QSB-132][r23], [QubesOS/updates-status#7116], [advisory][a1-08-medium]
- `xen-netback` multicast race panics the net qube.<br>Fixed by XSA-546 and QSB-129 (11 December). Fixed kernels reached R4.3 stable on 20 December. [QubesOS/qubes-issues#11328], [QSB-129][r15], [QubesOS/updates-status#7107], [QubesOS/updates-status#7108], [QubesOS/updates-status#7109], [advisory][a1-06-medium]
- A qube you once copied from can later plant its own text in the Qubes clipboard.<br>Fixed by QSB-127 in qubes-gui-daemon 4.3.20, in the R4.3 stable repositories since 16 December. [QSB-127][r17], [QubesOS/updates-status#7078], [advisory][a2-04-medium]
- A build disposable can write outside its output directory on copy-out.<br>Fixed by fepitre's pull request, merged on 16 December. Our pull request was closed in its favour. The builder runs from its git tree, so no package release is needed. [QubesOS/qubes-builderv2#276], [QubesOS/qubes-builderv2#274]
- qubes-shared-folders follows a symlink out of the share.<br>Merged on 12 December and released the same day in v0.5.2. [Rudd-O/qubes-shared-folders#29], [advisory][a2-56-medium]
- The ISO builder caches template RPMs without a valid Qubes signature.<br>Fixed by fepitre's pull request, merged on 16 December, which closed the issue. Our pull request was closed in its favour. [QubesOS/qubes-issues#11391], [QubesOS/qubes-builderv2#275], [QubesOS/qubes-builderv2#273], [advisory][a2-63-medium]
- The `qubes.ConnectTCP` examples in the documentation allow every port.<br>maiska merged the fix by hand on 19 December into `main` and the R4.3 branch, so GitHub shows the pull request as closed. doc.qubes-os.org shows the fixed rules for R4.3 and the latest version, so no release is needed. [QubesOS/qubes-doc#1787]
- XSA-537, an IOMMU flush bug, was unpatched in the Xen of Qubes OS.<br>Fixed for R4.3 by QSB-130 (15 December) in Xen 4.19.6-8 and later. Xen 4.19.6-9 reached R4.3 stable on 20 December. No R4.4 fix yet. [QSB-130][r18], [QubesOS/updates-status#7112], [advisory][a2-80-high]
- XSA-538, an AMD NPT GFN truncation bug, was unpatched in the Xen of Qubes OS.<br>Fixed for R4.3 by QSB-130 (15 December) in Xen 4.19.6-8 and later. Xen 4.19.6-9 reached R4.3 stable on 20 December. No R4.4 fix yet. [QSB-130][r18], [QubesOS/updates-status#7112], [advisory][a2-81-high]
- XSA-534 and XSA-540 affect non-default setups.<br>Xen published both fixes on 15 December. Default Qubes OS setups are not affected. [XSA-534][r19], [XSA-540][r20], [advisory][a2-82-low]
- A remote update of a vCPU's secondary time area.<br>Xen published it as XSA-552 on 15 December, so our report was withdrawn. Qubes fixed it in QSB-131 with Xen 4.19.6-9, which reached the R4.3 stable repositories on 20 December. [XSA-552][r21], [QSB-131][r22], [QubesOS/updates-status#7112]

[QubesOS/qubes-issues#11351]: https://github.com/QubesOS/qubes-issues/issues/11351
[QubesOS/qubes-gui-daemon#193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[a1-08-medium]: 01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md
[r23]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt
[QubesOS/updates-status#7116]: https://github.com/QubesOS/updates-status/issues/7116
[retracted]: retracted/README.md
[QubesOS/qubes-issues#11350]: https://github.com/QubesOS/qubes-issues/issues/11350
[QubesOS/qubes-builder-archlinux#83]: https://github.com/QubesOS/qubes-builder-archlinux/pull/83
[QubesOS/qubes-core-agent-linux#712]: https://github.com/QubesOS/qubes-core-agent-linux/pull/712
[a2-53-high]: 02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md
[linuxboot/heads#2280]: https://github.com/linuxboot/heads/issues/2280
[linuxboot/heads#2295]: https://github.com/linuxboot/heads/issues/2295
[a2-59-high]: 02-outside-threat-model-worth-fixing/59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md
[QubesOS/qubes-issues#11325]: https://github.com/QubesOS/qubes-issues/issues/11325
[QubesOS/qubes-vmm-xen#227]: https://github.com/QubesOS/qubes-vmm-xen/pull/227
[r1]: https://lore.kernel.org/all/179702194587.2145632.16535361742872397876@proton.me/
[a1-00a-high]: 01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md
[Gizooyx/qubes-os-helper#1]: https://github.com/Gizooyx/qubes-os-helper/issues/1
[Gizooyx/qubes-os-helper#2]: https://github.com/Gizooyx/qubes-os-helper/pull/2
[a2-64-high]: 02-outside-threat-model-worth-fixing/64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md
[QubesOS/qubes-core-admin-linux#254]: https://github.com/QubesOS/qubes-core-admin-linux/pull/254
[QubesOS/qubes-issues#11404]: https://github.com/QubesOS/qubes-issues/issues/11404
[QubesOS/qubes-issues#11408]: https://github.com/QubesOS/qubes-issues/issues/11408
[QubesOS/qubes-anaconda-addon#30]: https://github.com/QubesOS/qubes-anaconda-addon/pull/30
[a2-03-medium]: 02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md
[QubesOS/qubes-issues#11318]: https://github.com/QubesOS/qubes-issues/issues/11318
[QubesOS/qubes-core-admin#1000]: https://github.com/QubesOS/qubes-core-admin/pull/1000
[a1-04-high]: 01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md
[QubesOS/qubes-issues#11319]: https://github.com/QubesOS/qubes-issues/issues/11319
[QubesOS/qubes-core-admin#999]: https://github.com/QubesOS/qubes-core-admin/pull/999
[a1-05-medium]: 01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md
[QubesOS/qubes-issues#11368]: https://github.com/QubesOS/qubes-issues/issues/11368
[QubesOS/qubes-gui-daemon#198]: https://github.com/QubesOS/qubes-gui-daemon/pull/198
[a1-05-high]: 01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md
[QubesOS/qubes-issues#11412]: https://github.com/QubesOS/qubes-issues/issues/11412
[QubesOS/qubes-mgmt-salt#50]: https://github.com/QubesOS/qubes-mgmt-salt/pull/50
[a2-02-medium]: 02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md
[QubesOS/qubes-issues#11363]: https://github.com/QubesOS/qubes-issues/issues/11363
[QubesOS/qubes-core-agent-windows#20]: https://github.com/QubesOS/qubes-core-agent-windows/pull/20
[a2-40-medium]: 02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md
[QubesOS/qubes-issues#11364]: https://github.com/QubesOS/qubes-issues/issues/11364
[QubesOS/qubes-core-agent-windows#21]: https://github.com/QubesOS/qubes-core-agent-windows/pull/21
[QubesOS/qubes-issues#11372]: https://github.com/QubesOS/qubes-issues/issues/11372
[QubesOS/qubes-core-admin#1015]: https://github.com/QubesOS/qubes-core-admin/pull/1015
[a2-01-medium]: 02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md
[QubesOS/qubes-issues#11406]: https://github.com/QubesOS/qubes-issues/issues/11406
[QubesOS/qubes-anaconda#43]: https://github.com/QubesOS/qubes-anaconda/pull/43
[QubesOS/qubes-issues#11407]: https://github.com/QubesOS/qubes-issues/issues/11407
[QubesOS/qubes-core-admin-linux#255]: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
[a2-66-medium]: 02-outside-threat-model-worth-fixing/66-MEDIUM-dom0-initramfs-sd-card-booted-as-dom0-root.md
[QubesOS/qubes-core-admin#1029]: https://github.com/QubesOS/qubes-core-admin/pull/1029
[QubesOS/qubes-issues#6829]: https://github.com/QubesOS/qubes-issues/issues/6829
[QubesOS/qubes-vmm-xen#231]: https://github.com/QubesOS/qubes-vmm-xen/pull/231
[QubesOS/qubes-vmm-xen-stubdom-linux#78]: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78
[QubesOS/qubes-core-admin#1044]: https://github.com/QubesOS/qubes-core-admin/pull/1044
[QubesOS/qubes-issues#11396]: https://github.com/QubesOS/qubes-issues/issues/11396
[QubesOS/qubes-app-linux-split-ssh#3]: https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3
[a2-33-medium]: 02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md
[mirage/qubes-mirage-firewall#238]: https://github.com/mirage/qubes-mirage-firewall/issues/238
[mirage/qubes-mirage-firewall#243]: https://github.com/mirage/qubes-mirage-firewall/pull/243
[a2-57-medium]: 02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md
[QubesOS/qubes-manager#488]: https://github.com/QubesOS/qubes-manager/pull/488
[a2-83-medium]: 02-outside-threat-model-worth-fixing/83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md
[QubesOS/qubes-issues#11321]: https://github.com/QubesOS/qubes-issues/issues/11321
[QubesOS/qubes-core-agent-linux#704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[a1-07-medium]: 01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md
[QubesOS/qubes-issues#11366]: https://github.com/QubesOS/qubes-issues/issues/11366
[QubesOS/qubes-app-linux-split-gpg2#43]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43
[a2-58-high]: 02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md
[QubesOS/qubes-issues#11392]: https://github.com/QubesOS/qubes-issues/issues/11392
[QubesOS/qvm-create-windows-qube#102]: https://github.com/QubesOS/qvm-create-windows-qube/pull/102
[a2-63-medium]: 02-outside-threat-model-worth-fixing/63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md
[QubesOS/qubes-core-agent-linux#715]: https://github.com/QubesOS/qubes-core-agent-linux/pull/715
[QubesOS/qubes-dist-upgrade#26]: https://github.com/QubesOS/qubes-dist-upgrade/pull/26
[QubesOS/qubes-core-qrexec#263]: https://github.com/QubesOS/qubes-core-qrexec/pull/263
[a2-20-medium]: 02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md
[r2]: https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html
[QubesOS/qubes-issues#11420]: https://github.com/QubesOS/qubes-issues/issues/11420
[QubesOS/qubes-issues#11424]: https://github.com/QubesOS/qubes-issues/issues/11424
[QubesOS/qubes-zfs#5]: https://github.com/QubesOS/qubes-zfs/pull/5
[zfs-proof]: ../proofs/QubesOS__qubes-zfs__zpool-import-qube-volumes/README.md
[a2-67-medium]: 02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md
[Whonix/onion-grater#15]: https://github.com/Whonix/onion-grater/issues/15
[Whonix/onion-grater#16]: https://github.com/Whonix/onion-grater/pull/16
[a2-34-medium]: 02-outside-threat-model-worth-fixing/34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md
[unman/shaker#36]: https://github.com/unman/shaker/pull/36
[a2-56-medium]: 02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md
[Nio692001/qubes-bsd-guests#1]: https://github.com/Nio692001/qubes-bsd-guests/issues/1
[a4-01-medium]: 04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md
[a2-76-medium]: 02-outside-threat-model-worth-fixing/76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md
[QubesOS/qubes-issues#6768]: https://github.com/QubesOS/qubes-issues/issues/6768
[a2-91-medium]: 02-outside-threat-model-worth-fixing/91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md
[a2-85-medium]: 02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md
[gnttab-proof]: ../proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md
[QubesOS/qubes-issues#11432]: https://github.com/QubesOS/qubes-issues/issues/11432
[a4-06-medium]: 04-community-projects/06-MEDIUM-qubes-salt-config-grpc-direct-calls.md
[a4-10-medium]: 04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md
[QubesOS/qubes-issues#11386]: https://github.com/QubesOS/qubes-issues/issues/11386
[QubesOS/qubes-builder-gentoo#15]: https://github.com/QubesOS/qubes-builder-gentoo/pull/15
[a2-62-high]: 02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md
[QubesOS/qubes-core-admin-client#546]: https://github.com/QubesOS/qubes-core-admin-client/pull/546
[mirage/qubes-mirage-firewall#239]: https://github.com/mirage/qubes-mirage-firewall/issues/239
[mirage/qubes-mirage-firewall#244]: https://github.com/mirage/qubes-mirage-firewall/pull/244
[QubesOS/qubes-issues#11398]: https://github.com/QubesOS/qubes-issues/issues/11398
[QubesOS/qubes-app-linux-split-gpg#125]: https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125
[a2-07-low]: 02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md
[QubesOS/qubes-core-admin#1013]: https://github.com/QubesOS/qubes-core-admin/pull/1013
[a2-67-low]: 02-outside-threat-model-worth-fixing/67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore.md
[linuxboot/heads#1600]: https://github.com/linuxboot/heads/issues/1600
[a4-09-low]: 04-community-projects/09-LOW-heads-unsigned-trigger-file-softens-tamper-warning.md
[QubesOS/qubes-issues#11358]: https://github.com/QubesOS/qubes-issues/issues/11358
[QubesOS/qubes-core-admin-client#543]: https://github.com/QubesOS/qubes-core-admin-client/pull/543
[QubesOS/qubes-core-admin#1032]: https://github.com/QubesOS/qubes-core-admin/pull/1032
[QubesOS/qubes-ansible#60]: https://github.com/QubesOS/qubes-ansible/pull/60
[a2-87-medium]: 02-outside-threat-model-worth-fixing/87-MEDIUM-OPTIN-qubes-ansible-restored-disp-mgmt-qube-gets-root.md
[QubesOS/qubes-ansible-collections#5]: https://github.com/QubesOS/qubes-ansible-collections/pull/5
[a2-88-low]: 02-outside-threat-model-worth-fixing/88-LOW-OPTIN-qubes-ansible-collections-split-gpg-import-without-prompt.md
[QubesOS/qubes-issues#11371]: https://github.com/QubesOS/qubes-issues/issues/11371
[QubesOS/qubes-core-admin#1014]: https://github.com/QubesOS/qubes-core-admin/pull/1014
[QubesOS/qubes-issues#11374]: https://github.com/QubesOS/qubes-issues/issues/11374
[QubesOS/qubes-core-admin#1017]: https://github.com/QubesOS/qubes-core-admin/pull/1017
[QubesOS/qubes-issues#11387]: https://github.com/QubesOS/qubes-issues/issues/11387
[QubesOS/qubes-gentoo#41]: https://github.com/QubesOS/qubes-gentoo/pull/41
[QubesOS/qubes-core-agent-linux#714]: https://github.com/QubesOS/qubes-core-agent-linux/pull/714
[a2-24-medium]: 02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md
[QubesOS/qubes-issues#11413]: https://github.com/QubesOS/qubes-issues/issues/11413
[QubesOS/qubes-anaconda-addon#31]: https://github.com/QubesOS/qubes-anaconda-addon/pull/31
[QubesOS/qubes-core-admin#1036]: https://github.com/QubesOS/qubes-core-admin/pull/1036
[QubesOS/qubes-doc#1787]: https://github.com/QubesOS/qubes-doc/pull/1787
[QubesOS/qubes-doc#1788]: https://github.com/QubesOS/qubes-doc/pull/1788
[QubesOS/openqa-tests-qubesos#70]: https://github.com/QubesOS/openqa-tests-qubesos/pull/70
[a2-75-low]: 02-outside-threat-model-worth-fixing/75-LOW-openqa-trigger-api-repo-artifact-symlinks.md
[QubesOS/qubes-issues#11416]: https://github.com/QubesOS/qubes-issues/issues/11416
[QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/102
[a2-84-low]: 02-outside-threat-model-worth-fixing/84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md
[QubesOS/qubes-core-admin#1042]: https://github.com/QubesOS/qubes-core-admin/pull/1042
[QubesOS/qubes-issues#6733]: https://github.com/QubesOS/qubes-issues/issues/6733
[a2-78-low]: 02-outside-threat-model-worth-fixing/78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md
[QubesOS/qubes-issues#11422]: https://github.com/QubesOS/qubes-issues/issues/11422
[QubesOS/qubes-issues#11423]: https://github.com/QubesOS/qubes-issues/issues/11423
[a2-92-low]: 02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md
[BawdyAnarchist/quBSD#13]: https://github.com/BawdyAnarchist/quBSD/issues/13
[BawdyAnarchist/quBSD#14]: https://github.com/BawdyAnarchist/quBSD/pull/14
[arkenoi/qubes-win-idd-driver#10]: https://github.com/arkenoi/qubes-win-idd-driver/issues/10
[arkenoi/qubes-win-idd-driver#11]: https://github.com/arkenoi/qubes-win-idd-driver/pull/11
[arkenoi/qubes-dispvm-fetch#1]: https://github.com/arkenoi/qubes-dispvm-fetch/issues/1
[arkenoi/qubes-dispvm-fetch#2]: https://github.com/arkenoi/qubes-dispvm-fetch/pull/2
[alex-schose/qubes-mcp#2]: https://github.com/alex-schose/qubes-mcp/issues/2
[alex-schose/qubes-mcp#3]: https://github.com/alex-schose/qubes-mcp/issues/3
[alex-schose/qubes-mcp#4]: https://github.com/alex-schose/qubes-mcp/issues/4
[slchris/qubes-salt-config#98]: https://github.com/slchris/qubes-salt-config/issues/98
[slchris/qubes-air#123]: https://github.com/slchris/qubes-air/issues/123
[fwupd/fwupd#11617]: https://github.com/fwupd/fwupd/pull/11617
[r24]: https://mail.coreboot.org/archives/list/seabios@seabios.org/thread/A4KWOTDXN5VUJDGE5O27YZUI6IXYJWBJ/
[r25]: https://lore.kernel.org/all/179751846180.2053091.14346563811317698271@proton.me/
[netback-proof]: ../proofs/torvalds__linux__xen-netback-zerocopy-teardown/README.md
[netback-612-proof]: ../proofs/torvalds__linux__xen-netback-zerocopy-teardown-6.12/README.md
[a2-86-low]: 02-outside-threat-model-worth-fixing/86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md
[a4-08-low]: 04-community-projects/08-LOW-fwupd-contrib-qubes-update-heads-unsigned-metadata.md
[a2-87-low]: 02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md
[a2-79-low]: 02-outside-threat-model-worth-fixing/79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md
[QubesOS/qubes-issues#11431]: https://github.com/QubesOS/qubes-issues/issues/11431
[QubesOS/qubes-issues#11433]: https://github.com/QubesOS/qubes-issues/issues/11433
[QubesOS/qubes-issues#11438]: https://github.com/QubesOS/qubes-issues/issues/11438
[QubesOS/qubes-issues#11435]: https://github.com/QubesOS/qubes-issues/issues/11435
[QubesOS/qubes-issues#11437]: https://github.com/QubesOS/qubes-issues/issues/11437
[a2-69-low]: 02-outside-threat-model-worth-fixing/69-LOW-OPTIN-linux-igb-vf-mac-filter-takeover-and-reset-leak.md
[a4-02-low]: 04-community-projects/02-LOW-qubes-mcp-lead-firewall-bypass-by-clone.md
[a4-03-low]: 04-community-projects/03-LOW-qubes-mcp-menu-items-dom0-png-retint.md
[a4-04-low]: 04-community-projects/04-LOW-qubes-mcp-qube-name-probes.md
[a4-07-low]: 04-community-projects/07-LOW-qubes-air-ssh-direct-calls.md
[a4-05-low]: 04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md
[tasket/wyng-backup#311]: https://codeberg.org/tasket/wyng-backup/issues/311
[a2-55-high]: 02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md
[r3]: https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00046.html
[r4]: https://ayakael.net/forge/qports
[QubesOS/qubes-vmm-xen#229]: https://github.com/QubesOS/qubes-vmm-xen/pull/229
[r5]: https://lore.kernel.org/all/179702201014.2145917.10148309666026579964@proton.me/
[a2-60-medium]: 02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md
[r6]: https://lore.kernel.org/all/179710951130.3730541.16511326580612760178@proton.me/
[a2-28-low]: 02-outside-threat-model-worth-fixing/28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md
[r7]: https://lore.kernel.org/all/179707125195.2941208.7396187423049414477@proton.me/
[a2-39-medium]: 02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md
[r8]: https://lore.kernel.org/all/179702198104.2145776.11015581065963018861@proton.me/
[a2-37-medium]: 02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md
[r9]: https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/
[a2-26-high]: 02-outside-threat-model-worth-fixing/26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md
[r10]: https://lore.kernel.org/all/179710976338.3732406.5946460840315570186@proton.me/
[r11]: https://lore.kernel.org/all/179710989817.3733247.18008165618947494723@proton.me/
[r12]: https://lore.kernel.org/all/179710996930.3733725.12311529091625463099@proton.me/
[a2-48-medium]: 02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md
[r13]: https://lore.kernel.org/all/179710958040.3731173.1329525945302665159@proton.me/
[a2-38-medium]: 02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md
[r14]: https://forum.qubes-os.org/t/35168
[r26]: https://forum.qubes-os.org/t/3354
[r27]: https://forum.qubes-os.org/t/13749
[a3-01-high]: 03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md
[a3-02-high]: 03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md
[QubesOS/qubes-linux-kernel#1426]: https://github.com/QubesOS/qubes-linux-kernel/pull/1426
[QubesOS/qubes-issues#11315]: https://github.com/QubesOS/qubes-issues/issues/11315
[r15]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt
[QubesOS/updates-status#7107]: https://github.com/QubesOS/updates-status/issues/7107
[QubesOS/updates-status#7108]: https://github.com/QubesOS/updates-status/issues/7108
[QubesOS/updates-status#7109]: https://github.com/QubesOS/updates-status/issues/7109
[a1-01-high]: 01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md
[QubesOS/qubes-issues#11316]: https://github.com/QubesOS/qubes-issues/issues/11316
[r16]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt
[QubesOS/updates-status#7078]: https://github.com/QubesOS/updates-status/issues/7078
[a1-02-high]: 01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md
[QubesOS/qubes-issues#11328]: https://github.com/QubesOS/qubes-issues/issues/11328
[a1-06-medium]: 01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md
[r17]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt
[a2-04-medium]: 02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md
[QubesOS/qubes-builderv2#276]: https://github.com/QubesOS/qubes-builderv2/pull/276
[QubesOS/qubes-builderv2#274]: https://github.com/QubesOS/qubes-builderv2/pull/274
[Rudd-O/qubes-shared-folders#29]: https://github.com/Rudd-O/qubes-shared-folders/pull/29
[QubesOS/qubes-issues#11391]: https://github.com/QubesOS/qubes-issues/issues/11391
[QubesOS/qubes-builderv2#275]: https://github.com/QubesOS/qubes-builderv2/pull/275
[QubesOS/qubes-builderv2#273]: https://github.com/QubesOS/qubes-builderv2/pull/273
[r18]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt
[QubesOS/updates-status#7112]: https://github.com/QubesOS/updates-status/issues/7112
[a2-80-high]: 02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md
[a2-81-high]: 02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md
[r19]: https://xenbits.xen.org/xsa/advisory-534.html
[r20]: https://xenbits.xen.org/xsa/advisory-540.html
[a2-82-low]: 02-outside-threat-model-worth-fixing/82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md
[r21]: https://xenbits.xen.org/xsa/advisory-552.html
[r22]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt

## How this was checked

Every linked GitHub issue and pull request was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it. The Wyng issue was read through Codeberg's API. The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository. Mailed reports were checked in the list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org, mail.coreboot.org) and in the audit's inbox. The Qubes Forum threads were checked for edits and new replies. Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories. The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git. Replies that came privately, for example from the Xen security team, are summarized only as "answered privately" and by the state that follows.

Written with AI assistance: Claude Opus 5.5 wrote this page and ran its checks, Claude Fable 5.1 added the 20:30 UTC one, and GPT 6.3 Astra reviewed each, with no check by hand.
