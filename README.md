# Qubes OS 4.3.2 security lab

This independent, AI-assisted security audit reproduced the eleven security effects ranked below on running Qubes OS 4.3.2 systems. Qubes has fixed four of them in security bulletins (ranks 3, 4, 9 and 10). A fifth fix (rank 11) is in a `qubes-db` update still in R4.3 `current-testing`.

Install the [official updates](#1a-official-qubes-updates-for-issues-listed-here) first. For other issues, see the [self-checks and tested workarounds][workarounds] where available. The [advisory index][advisories] lists every report, and the [submissions page][submissions] every issue and pull request this audit opened.

None of these reports is an official Qubes Security Bulletin or Xen Security Advisory (QSB, XSA). "Verified" means that a patch was built, checked in test harnesses, containers or the lab, and reviewed. [`proofs/`][proofs] lists the patches that were also tested end to end on a real system.

> **Confidentiality:** This audit used third-party AI services. Material shared with them and published here cannot be treated as confidential. See the [security and disclosure guidance][security].

## 1. Demonstrated live security effects in Qubes OS 4.3.2 (most important first)

Each trace lists its packages. Most runs from 4 to 10 December lacked the newer `security-testing` packages available then (see the [package record](#package-versions-behind-the-live-tests)). "Lab-assisted" marks a test where the lab set up part of the attack by hand, and the row says which part. Issue and PR status checked 19 December 2026.

| Plain-English impact, status, and how it was proven | Advisory and verified fix |
|---|---|
| **1. Xen keeps a freed memory page reachable.** _No official fix yet._ A compromised device-model stubdomain of `sys-net` or `sys-usb` left its paired HVM qube with read and write access to a host memory page after Xen freed the page and gave it to another qube. Qubes runs QEMU in these stubdomains so that a guest that takes over its QEMU still can't reach other domains. dom0 code execution was shown only with deliberate page-placement help from the lab. An unassisted guest-to-dom0 chain was not shown.<br><br> Shown live in a nested run, lab-assisted, with root in `sys-usb-dm` given by the lab: in [Trace 23][t23], `sys-usb` read and wrote a marker in the memory of `sys-net` through the freed page. The fix was checked on a booted patched Xen ([Trace 33][t33], `PROBE_MAPPED=0`). It is not part of the Xen `4.19.6-7` update of QSB-126. marmarek declined our PR [qubes-vmm-xen#227][pr-qubes-vmm-xen-227]: "we will apply the official patch when available". The bug was reported to the Xen security team on 2 Dec 2026, with follow-ups on 10 and 21 Dec. The fix was posted to xen-devel on 11 Dec as an [RFC patch][xen-devel-rfc]. | [00a-HIGH][a1-00a]<br> [#11325][i11325] (open)<br> [Patch][p-11325], booted and checked live |
| **2. Named disposables lose their firewall rules (default install).** _Fix proposed, not merged._ A named disposable created from a firewalled template lost its blocking rule after `qubesd` restarted or the host rebooted, and sent outbound HTTP traffic that should have been blocked. The firewall is enforced in `sys-firewall`, outside the qube, so software in such a disposable gets full network access, and nothing warns the user.<br><br> Shown live: [Trace 10][t10] has the leak, and [Trace 28][t28] the fix (`0 drop` kept across a `qubesd` restart). | [04-HIGH][a1-04]<br> [#11318][i11318] (open)<br> PR [qubes-core-admin#1000][pr-qubes-core-admin-1000] (open)<br> Patches for [`main`][p-11318-main] and [`r43`][p-11318]<br> [Workaround §4][w-4] |
| **3. dom0 block backend use-after-free (default install).** _Fixed by Qubes: [QSB-129][qsb-129]._ When an untrusted qube detached a block device while disk I/O was in flight, the `xen-blkback` driver in dom0 dereferenced a freed `xenbus_device` pointer twice. The test showed neither slab reclaim nor a dom0 takeover.<br><br> Shown live with a delayed test disk: [Trace 17][t17]. The fix was checked on a booted patched kernel ([Trace 34][t34]). Qubes fixed the bug in the dom0 kernels `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. Our XSA-544 backport, PR [qubes-linux-kernel#1426][pr-qubes-linux-kernel-1426], was merged for `6.18.66-2` and `7.3.7-2`. | [01-HIGH][a1-01]<br> [#11315][i11315] (closed as completed)<br> [Our patch][p-11315], booted and checked live |
| **4. Popup windows without the colored border (default install).** _Fixed by Qubes: [QSB-128][qsb-128]._ An untrusted qube could show an `override_redirect` popup window on the dom0 display with none of its colored border: 0/1264 red border pixels. Impersonating a dom0 dialog to trick the user was not staged.<br><br> Shown live on the dom0 display: [Trace 29][t29], before and after (`0/1264 -> 1264/1264`). [Trace 16][t16] has the earlier checks on `Xvfb`. Qubes fixed the bug on 5 Dec 2026 in `qubes-gui-daemon` `4.3.20`, and QSB-128 credits this report. That fix was checked in [Trace 43][t43] ([screenshots][shots-43]). It was lab-assisted: a test program replaced the qube's GUI agent, and the signed 4.3.20 binary ran from a temporary directory beside the installed 4.3.18 (4.3.20 was not installed). Only the popup with a `1x1` image ran live there. The popup with no image was checked only in `Xvfb`. | [02-HIGH][a1-02]<br> [#11316][i11316] (closed as completed)<br> For `4.3.18` and older: [our patch][p-11316], [workaround §2][w-2] |
| **5. A qube keeps receiving microphone audio after the microphone is detached (default install).** _Fix proposed, not merged._ When you detach `dom0:mic` from a qube, dom0 shows it as detached at once, in `qvm-device mic list` and in the tray. But a compromised qube that reads its audio stream slowly, or stops reading before the detach, keeps receiving the microphone stream. With a real microphone, that stream would carry live room audio. dom0 relies on `pacat-simple-vchan` to close the stream, and that program blocks while it writes to the qube.<br><br> Shown live on bare-metal Qubes OS 4.3.2 with `qubes-audio-daemon` `4.3.20`: [Trace 57][t57]. The test injected audio into PipeWire in dom0 instead of using a physical microphone. Before the fix the qube received all 5.00 s of audio played after the detach, in both test modes. With the fix it received 0 B. Also a 10/10 sanitizer suite with `pipewire` `1.2.8` on Fedora 41. | [05-HIGH][a1-05h]<br> [#11368][i11368] (open)<br> PR [qubes-gui-daemon#198][pr-qubes-gui-daemon-198] (open)<br> Patches: [minimal fix][p-mic-01], [full set][p-mic-02]<br> [Self-check and workaround §24][w-24] |
| **6. Popular forum guides for VPN and `sys-dns` qubes leak traffic (user-made setups only).** _Use the workarounds._ Of 23 audited guides with 285k views, four setups leaked when they were reproduced on Qubes OS 4.3.2. Forum topic 35168 (rated HIGH): client traffic leaks after a `netvm` change. Topics 19141 and 3354, GUI firewall methods (MEDIUM): DNS and ping leak while the tunnel is down. Topic 13749, a `sys-dns` qube (MEDIUM): Qubes DNS queries bypass the local resolver in cleartext on R4.2 and R4.3. The `nftables` variant in post #119 of that topic protects DNS at first, but after the uplink of `sys-dns` is attached again all 3/3 default-DNS probes leave in cleartext. Default Qubes networking and `sys-whonix` are not affected. The first-pass claims about topics 19902 and 19061 are retracted.<br><br> Shown live with `tcpdump`: Traces 05 to 08 in the 4-guide audit, and [Trace 45][t45]. With the kill switch or the reference drop-ins, 0 packets leaked in `sys-net`. | [4-guide audit][a3-01]<br> [23-guide ranked audit][a3-02]<br> [Fail-closed kill switch §8][w-8]<br> [Reference drop-ins §21][w-21] |
| **7. An expired firewall rule stays active (default install).** _Fix proposed, not merged._ When `qubesd` restarted before a temporary `expire=` allow rule ran out, `sys-firewall` kept allowing pings after the deadline while `qvm-firewall` and Qube Settings showed `0 drop`. Software in the qube keeps the temporary access indefinitely, while Qubes shows it as blocked.<br><br> Shown live: [Trace 11][t11]. With the fix the rule expired after a `qubesd` restart ([Trace 28][t28]). | [05-MEDIUM][a1-05m]<br> [#11319][i11319] (open)<br> PR [qubes-core-admin#999][pr-qubes-core-admin-999] (open)<br> Patches for [`main`][p-11319-main] and [`r43`][p-11319]<br> [Workaround §5][w-5] |
| **8. Tightening the firewall of a running qube leaves connections open (default install).** _Fix proposed, not merged._ An ongoing `ping` kept getting replies. TCP `conntrack` entries inside a port range also stayed open, because the ports were compared as text (`'2000' <= '18080'`). These rules are enforced in `sys-firewall`, outside the qube, so a compromised qube keeps a connection the user has just blocked.<br><br> Shown live: [Trace 12][t12]. With the fix the entries were evicted and the ping got `delta=0` replies ([Trace 28][t28]). | [07-MEDIUM][a1-07]<br> [#11321][i11321] (open)<br> PR [qubes-core-agent-linux#704][pr-qubes-core-agent-linux-704] (open)<br> Patches for [`main`][p-11321-main] and [`r43`][p-11321]<br> [Workaround §7][w-7] |
| **9. A qube can hide its name and three sides of its window frame (default install, default Xfce desktop).** _Fixed by Qubes: [QSB-132][qsb-132]._ dom0's title bar and colored frame identify the qube. A compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the colored frame on its left, right and bottom sides. Only a thin band in the qube's color stays visible at the top of the window. The panel button keeps the qube's colored icon. The test did not impersonate another qube or dom0.<br><br> Shown live on the dom0 display with `qubes-gui-daemon` 4.3.18 and with 4.3.20, the update that fixed QSB-128: [Trace 42][t42] and [20 screenshots][shots-42]. It was lab-assisted: a test program replaced the qube's GUI agent, and `qubes-guid` was started by hand. 4.3.20 was not installed there: its signed binary ran from a temporary directory beside the installed 4.3.18. 5 of 5 runs were faulty on each version, and 0 of 5 with the fix and with the workaround. The Qubes maintainers set `P: critical`. QSB-132 fixes it in `qubes-gui-daemon` 4.3.21, which was still in the testing repositories on 17 December 2026. | [08-MEDIUM][a1-08]<br> [#11351][i11351] (closed)<br> PR [qubes-gui-daemon#193][pr-qubes-gui-daemon-193] (merged)<br> [Patch set][p-p4], commit 1/2<br> [Workaround §18.2][w-182], tested with the 4.3.20 binary ([Trace 43][t43]) and on an installed 4.3.20 started normally ([Trace 52][t52]) |
| **10. A qube can crash the kernel of its net qube (default install).** _Fixed by Qubes: [QSB-129][qsb-129]._ An isolated test qube triggered a kernel `BUG` and panic in its throwaway net qube through a race on the multicast list of `xen-netback`. This lab showed only the crash: no code execution and no dom0 escape. QSB-129 says of this bug and XSA-544: "this could allow the backend to be compromised, but the most probable outcome is a crash."<br><br> Shown live: [Trace 25][t25] has the panic, and [Trace 27][t27] the fix over `2 x 10,000` rounds. Qubes fixed the bug in the dom0 kernels `7.3.7-2`, `6.18.66-2` and `6.12.120-2` (XSA-546). Qubes applied XSA-546 directly in its kernel packages `6.18.66-2` and `7.3.7-2` after our PR #1427, which was closed unmerged. The DoS-only XSA-547 follows Linux `stable`. | [06-MEDIUM][a1-06]<br> [#11328][i11328] (closed as completed)<br> Our PR [qubes-linux-kernel#1427][pr-qubes-linux-kernel-1427] (closed unmerged)<br> [Our split patches][p-linux], checked live<br> [Old patch 16][p-old-16], withdrawn |
| **11. dom0 leaks a few uninitialized bytes through QubesDB (below the bulletin bar).** _Fixed upstream in `qubes-db` 4.3.4._ A qube that reads raw vchan frames received unzeroed stack and padding bytes in the header of a one-shot `qubesdb-write` from dom0. No kernel KASLR leak, no secret leak and no exploit chain was shown.<br><br> Shown live: [Trace 15][t15] and [Trace 26][t26] (26/45 leaked bytes before the fix, 0/45 after, with a [restore note of 9 December][t26-restore]). [Trace 44][t44] confirms the upstream release, `qubes-db` `v4.3.4` of 8 December 2026. Its signed binaries, run from a temporary directory in dom0 and not installed, sent 0/45 such bytes, also when the client was still 4.3.3. It was lab-assisted: the qube's dom0 QubesDB daemon was restarted by hand for each run. Checked 15 December 2026: `qubes-db-4.3.4-1.fc41` is in R4.3 `current-testing`, not yet in `current`. Systems running 4.3.3 or older need that update. The linked `r43` patch is for `v4.3.3` source trees only. | [18-MEDIUM][a2-18]<br> [#11322][i11322] (closed as completed)<br> PR [qubes-core-qubesdb#86][pr-qubes-core-qubesdb-86] (merged)<br> [`r43` patch][p-11322] |

The [self-checks and tested workarounds][workarounds] need no rebuilt packages. Not every finding has a workaround. Follow the verification steps of each section: a package version alone never proves that a leak or an exploit is active.

### 1a. Official Qubes updates for issues listed here

All seven bulletins say every supported Qubes OS release is affected.

| Bulletin | What it fixes, and the fixed version |
|---|---|
| [QSB-126][qsb-126]<br> 4 December 2026 | Xen XSA-543. This is the same check as the `11327-01` patch of this repository, and none of the other Xen issues listed here. Fixed in `xen-hypervisor` `4.19.6-7`. |
| [QSB-127][qsb-127]<br> 5 December 2026 | "Global clipboard injection", the bug described in [04-MEDIUM][a2-04]. Fixed in `qubes-gui-daemon` 4.3.20. |
| [QSB-128][qsb-128]<br> 5 December 2026 | "Colored frame bypass on certain windows": rank 4 ([02-HIGH][a1-02], `#11316`). Fixed in `qubes-gui-daemon` 4.3.20. |
| [QSB-129][qsb-129]<br> 11 December 2026 | "Use after free in Linux PV backends (XSA-544, XSA-546)". It fixes rank 3, [01-HIGH][a1-01] (`#11315`). It also fixes rank 10, [06-MEDIUM][a1-06] (`#11328`). Fixed in the dom0 kernel packages `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. |
| [QSB-130][qsb-130]<br> 15 December 2026 | Xen XSA-537 and XSA-538, found by the Xen Project and described in [80-HIGH-UPSTREAM][a2-80] and [81-HIGH-UPSTREAM][a2-81]. XSA-538 affects only AMD hosts. Fixed in `xen-hypervisor` `4.19.6-8`. |
| [QSB-131][qsb-131]<br> 15 December 2026 | Xen XSA-552, the race on the vCPU time area that patch `11327-02` of this repository fixes. XSA-552 credits an automated scan run by AMD. This audit's own claim about the race stays retracted ([00c][ar-00c]). Fixed in `xen-hypervisor` `4.19.6-9`. |
| [QSB-132][qsb-132]<br> 17 December 2026 | "Override-redirect window state confusion for minimized windows": rank 9 ([08-MEDIUM][a1-08], `#11351`). Fixed in `qubes-gui-daemon` 4.3.21. |

1. Check whether you are affected. In dom0, run:

   ```console
   [user@dom0 ~]$ rpm -q xen-hypervisor
   [user@dom0 ~]$ rpm -q qubes-gui-dom0 qubes-gui-daemon
   [user@dom0 ~]$ rpm -q kernel kernel-latest
   ```

   A Xen older than `4.19.6-7` is affected by QSB-126, and one older than `4.19.6-8` by QSB-130. QSB-131 needs `4.19.6-9` or later. A GUI daemon older than `4.3.20` is affected by QSB-127 and QSB-128, and one older than `4.3.21` by QSB-132. Compare the kernel with the fixed version of its series in the table above (QSB-129). [Workarounds §0E][w-0e] has the full Xen self-check.
2. Install the updates with the normal Qubes Update tool when they reach your repositories. Xen and the kernel go to dom0, and `qubes-gui-daemon` 4.3.20 or later goes to dom0 and to any template used for an interface qube. QSB-132 names `qubes-gui-daemon` 4.3.21 for dom0. Updates reach `security-testing` first, as the bulletins explain. Since 20 December 2026, the R4.3 dom0 repository `current` has had all the fixes above except QSB-132. It has Xen 4.19.6-9, the GUI daemon 4.3.20 and the kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1, which are newer than those QSB-129 names. On 21 December 2026, GUI daemon 4.3.21 (QSB-132) was still only in `current-testing` and `security-testing`.
3. Restart dom0 for Xen and the kernel. For the GUI daemon, restart the running qubes after 4.3.20, and log out of dom0 and back in after 4.3.21, as QSB-132 says. If you use Anti Evil Maid, reseal your secret after the Xen update, as QSB-126, QSB-130 and QSB-131 say.
4. Verify the fix. After the restart, `uname -r` shows one of the fixed kernel versions or newer. The `rpm -q` commands show Xen 4.19.6-9 or later and the GUI daemon 4.3.21 or later. Until 4.3.21 reaches `current`, only the testing repositories have it.

QSB-128 credits this audit: "The issue was reported by faycalbaklouti." QSB-127 says: "The issue was first reported by hippalecryon, followed soon after by faycalbaklouti." QSB-127 was revised and signed again on 7 December. Both bulletins were checked on 8 December 2026 at commit `61a418d387ff` on the main branch of `QubesOS/qubes-secpack`, and two Qubes Security Team keys sign each of them. `04-MEDIUM` keeps its path in folder `02` to preserve links. Its placement reflects this audit's harness-only evidence, not a Qubes assessment.

QSB-129 covers Xen advisories, not reports from this audit. XSA-546 credits Jiwoo Kim and XSA-544 lists no credit. [XSA-544][xsa-544] says its issue "was disclosed in public" and [XSA-546][xsa-546] that its issue "was (also) reported in public". This audit claims no credit for either. Both Qubes issues are closed as completed: `#11315` on 10 December and `#11328` on 12 December.

### 1b. New from the 12 December uncovered-territory audits

The 12 December submissions concern hardening the installer, early boot and build system. Each needs a compromised UpdateVM, `sys-usb` or build disposable, or a prepared disk. Two are still open upstream, [#11406][i11406] and [#11407][i11407] (checked 19 December 2026). The Qubes maintainers labeled [#11404][i11404] and [#11406][i11406] as `security`. The full list, with 15 more submissions and everything held back or retracted, is on the [coverage page][uncovered].

| Plain-English impact, and how it was proven | Upstream and proof |
|---|---|
| Fresh R4.3 installs trust the Devel and Community Templates RPM keys in dom0, so a compromised UpdateVM can get devel builds installed as dom0 updates. Our related PR [qubes-core-admin-linux#254][pr-qubes-core-admin-linux-254] merged into `main` on 15 December. It makes dom0 verify update packages with the keys of the enabled repositories only. marmarek closed the issue on 16 December and is considering an R4.3 backport after more testing in `main`.<br><br> Proof: Qubes OS 4.3.2 nested under KVM, where the real update service of dom0 accepted a devel-signed package. A bare-metal install shows the keys imported by the installer. | [qubes-issues#11404][i11404] (closed as completed)<br> [qubes-anaconda#42][pr-qubes-anaconda-42] and [qubes-qubes-release#38][pr-qubes-qubes-release-38] (closed unmerged)<br> [Proof][proof-extra-rpm-keys] |
| The default installer boot entry silently runs `/ks.cfg` and unsigned driver updates, as root, from any attached volume labeled `OEMDRV`. A maintainer agreed to disable it as hardening.<br><br> Proof: the official R4.3.2 ISO booted in KVM. A marker was printed as uid 0 with the label, and not with the patched hooks. | [qubes-issues#11406][i11406]<br> [qubes-anaconda#43][pr-qubes-anaconda-43]<br> [Proof][proof-oemdrv] |
| The dom0 initramfs ignores the LVM devices file, so an unencrypted `qubes_dom0` volume group on a second internal disk is booted as root after the user unlocks the real disk.<br><br> Proof: R4.3.2 Xen, the dom0 kernel and the stock encrypted initramfs booted in KVM: control, before, after. | [qubes-issues#11407][i11407]<br> [qubes-core-admin-linux#255][pr-qubes-core-admin-linux-255]<br> [Proof][proof-dracut-lvm] |
| Unticking "Automatically accept USB keyboard" in initial setup has no effect when a USB keyboard was detected, so `sys-usb` may still send keystrokes to dom0. Keystrokes from `sys-usb` reach dom0 as if the user typed them, so a compromised `sys-usb` (for example one taken over through a malicious USB device) could run commands in dom0.<br><br> Proof: a real install from the signed R4.3.2 ISO with an emulated USB keyboard. Stock allows the keyboard, patched denies it, ticked still allows it. | [qubes-issues#11408][i11408] (closed as completed)<br> [qubes-anaconda-addon#30][pr-qubes-anaconda-addon-30] (merged on 16 Dec 2026, no R4.3 package yet)<br> [Proof][proof-usb-keyboard] |
| `qubes-builderv2`: a compromised build disposable or container can write outside its output directory on the builder host through symlinks in its copy-out. This affects build hosts only, not a Qubes install.<br><br> Proof: Qubes OS 4.3.2 nested under KVM and rootless podman, before and after, plus a normal-use run and the CI suite. | [qubes-builderv2#274][pr-qubes-builderv2-274], closed in favor of fepitre's [#276][pr-qubes-builderv2-276] (merged on 16 Dec 2026)<br> [Proof][proof-copy-out] |

### 1c. New security findings sent on 14 December

All five went out early on 14 December and were tested on Qubes OS 4.3.2 nested under KVM. Three were run before the fix, with it, and with it removed again. KSM was on at the host, and none of these results depends on timing or memory accounting. None is an official Qubes bulletin, and each needs the setup or the user action named in its row. The two LVM rows concern the guard that keeps dom0's LVM away from disks that qubes write: since R4.3 that is the LVM devices file, `/etc/lvm/devices/system.devices`, which replaced the R4.2 `global_filter` of QSB-078. Self-checks and workarounds are in [WORKAROUNDS.md §25][w-25].

| Plain-English impact, and how it was proven | Upstream and proof |
|---|---|
| A backup restored with `qvm-backup-restore --paranoid-mode`, the mode for backups you don't trust, can carry a qube named `disp-mgmt-<target>`. The next `qubesctl` run for `<target>` uses that qube as its management disposable and gives it root in `<target>`, an existing qube that was never in the backup. <br><br> Proof: a real paranoid-mode restore, then `qubesctl` with the 4.3.2 package, `main`, the fix, and the fix reverted. Without the fix the restored qube wrote a file as root in the target. With it, `qubesctl` created a new disposable on every run, and the normal-use checks that ran passed. | [qubes-issues#11412][i11412]<br> [qubes-mgmt-salt#50][pr-qubes-mgmt-salt-50]<br> [Proof][proof-disp-mgmt] |
| Changing the net qube of a running HVM whose OS has no Xen PV network driver doesn't move its traffic. Windows without the Qubes Windows Tools network driver is the common case. The traffic keeps going out through the old net qube, even after `netvm` is set to none, while Qubes shows the new value. That matters when the change is meant to cut the qube off or to send it through `sys-whonix` or a VPN qube. A user reported it as `qubes-issues#6829`.<br><br> Proof: a Fedora HVM with its PV network driver blocked stood in for such a guest (no Windows guest was run): stock, fix and fix reverted, with `tcpdump` in each net qube. Without the fix the old net qube kept receiving the guest's packets after both kinds of change. With it the change is refused until the qube is shut down, and PV, PVH and PV-driver HVM qubes still switch while running. On 16 December marmarek asked for a fix in libxl and the stubdomain instead of this one. | [qubes-core-admin#1029][pr-qubes-core-admin-1029], now regression tests<br> Fix: [qubes-vmm-xen#231][pr-qubes-vmm-xen-231] and [qubes-vmm-xen-stubdom-linux#78][pr-stubdom-linux-78], no review yet<br> [Proof of the first fix][proof-hvm-netvm]<br> [Test of the new fix][proof-netvm-tests] |
| The routing bug affects only RemoteVMs set up by hand that share one relay qube. A qube that may reach one RemoteVM through an `ask` prompt or an `allow target=` redirect can name another one, and the call goes there instead of where the user or the policy sent it. The policy of the other system still applies. The same bug makes such calls fail when the caller names no target (`qubes-issues#10914`).<br><br> Proof: one system with the RemoteVM layout of the test suite, and two systems over the documented SSH transport: official package, fix, official again, with the target picked in the real dom0 prompt. 13 normal-use checks gave the same result in both arms. | [qubes-core-qrexec#263][pr-qubes-core-qrexec-263]<br> [Proof][proof-remotevm]<br> [Live verdicts for advisory 20][proof-adv20] |
| A compromised `sys-net` can get its volume listed for good in the LVM devices file of dom0. This happens on systems upgraded in place from R4.2 that use ephemeral volatile volumes (not the default), when `sys-net` has an LVM header on that volume while stage 5 of the upgrade runs. It can then make starting and creating qubes fail. Only this denial of service was shown. A default install is not affected.<br><br> Proof: R4.2.4 from the official ISO, upgraded in place once with the official tool and once with a patched one, then each again on the same disk. A script in `sys-net` writes an LVM header onto its own volume. | [qubes-dist-upgrade#26][pr-qubes-dist-upgrade-26]<br> [Proof][proof-upgrade-lvm] |
| Fresh installs on Btrfs have no LVM devices file. If the user later adds an LVM pool on a second disk while LVM sees a volume group, the file is never created. A compromised qube can then stop the qubes of the new pool from starting, being created or being resized while it runs. Only this denial of service was shown.<br><br> Proof: a fresh R4.3.2 Btrfs install from the official ISO. The steps of the secondary-storage guide ran on it with and without a volume group of a qube. The same system was then tested with an empty devices file and with that file removed again, and the repair with `lvmdevices --adddev` was checked. | [qubes-issues#11413][i11413]<br> [Proof][proof-btrfs-lvm] |

Later on 14 December more pull requests tagged `[sec:low]` went out, among them [qubes-core-admin#1032][pr-qubes-core-admin-1032], [qubes-core-admin#1036][pr-qubes-core-admin-1036], [qubes-doc#1787][pr-qubes-doc-1787], [qubes-doc#1788][pr-qubes-doc-1788] and [openqa-tests-qubesos#70][pr-openqa-tests-qubesos-70]. The [submissions page][submissions] lists every one with its state.

## Recent changes

### 29 and 30 December 2026

Audit waves [18](docs/audits/qubes-wave18-tcb-2026-12-29.md), [19](docs/audits/qubes-wave19-compositional-2026-12-29.md) and [20](docs/audits/qubes-wave20-full-tcb-sweep-2026-12-29.md) verified 69 more bugs in the Qubes OS trusted code. None of them is a security advisory, and we opened no upstream tickets for them.

Defensive patches with tests now cover 15 of the 18 bugs of wave 18, 15 of the 26 of wave 19 and 15 of the 25 of wave 20. They sit in nine proof bundles with 86 patch files, fixes and tests together. Each report links the bundle for each bug it covers.

| Proof bundle | Patch files | What it covers | Report |
|---|---:|---|---|
| [Windows Tools bundle][pb-b1] | 4 | `windows-utils` logging format string and three `xenvbd` fixes | [Wave 19](docs/audits/qubes-wave19-compositional-2026-12-29.md) |
| [Linux Xen drivers bundle][pb-b2] | 4 | Linux `drivers/xen/` event channel, `gntalloc` and two `gntdev` fixes | [Wave 20](docs/audits/qubes-wave20-full-tcb-sweep-2026-12-29.md) |
| [MMIO, builder, Thunderbird and purge bundle][pb-b3] | 7 | `qubes-vmm-xen` patch 0301, `qubes-builderv2` Arch `SigLevel`, `qubes-app-thunderbird` `--view-only`, `qvm-template purge` | [Wave 19](docs/audits/qubes-wave19-compositional-2026-12-29.md), [Wave 20](docs/audits/qubes-wave20-full-tcb-sweep-2026-12-29.md) |
| [policy, qrexec and i3 bundle][pb-b4] | 8 | `qubes-desktop-linux-manager` policy order, `qubes-core-qrexec` console target and vchan wait, `qubes-desktop-linux-i3` | [Wave 19](docs/audits/qubes-wave19-compositional-2026-12-29.md) |
| [Mirage firewall and GUI bundle][pb-b5] | 9 | `mirage-nat`, `qubes-mirage-firewall`, `qubes-core-admin` connected IPs, `qubes-core-agent-linux` DNS, `qubes-gui-agent-linux` icons | [Wave 19](docs/audits/qubes-wave19-compositional-2026-12-29.md) |
| [Xen spec, admin client and Salt bundle][pb-b6] | 15 | `qubes-vmm-xen` spec and config, `qubes-core-admin-client`, `qubes-mgmt-salt-base-topd`, `qubes-app-thunderbird` package paths | [Wave 20](docs/audits/qubes-wave20-full-tcb-sweep-2026-12-29.md) |
| [GuiVM, reconnect, installer and builder bundle][pb-b7] | 10 | GuiVM paste policy, GUI agent reconnect, `qubes-anaconda`, `qubes-anaconda-addon`, `update-templates-cache` | [Wave 19](docs/audits/qubes-wave19-compositional-2026-12-29.md), [Wave 20](docs/audits/qubes-wave20-full-tcb-sweep-2026-12-29.md) |
| [stubdomain, Wayland and admin bundle][pb-b8] | 11 | Stubdomain GUI agent, QEMU map cache, Wayland proxy, vhost frontend, `qubes-core-admin` feature checks | [Wave 18](docs/audits/qubes-wave18-tcb-2026-12-29.md) |
| [split credentials, storage and fwupd bundle][pb-b9] | 18 | Split credential tools, U2F proxy, `qubes-core-admin` storage code, `qubes-fwupd`, `qubes-core-admin-linux` | [Wave 18](docs/audits/qubes-wave18-tcb-2026-12-29.md) |

Each test fails on the unpatched source and passes with the fix. The tests are unit, sanitizer and model harnesses that ran on a build host, and none ran on a Qubes OS system, on Xen or in a Windows qube. These are not Qubes Security Bulletins and no upstream pull request exists, because new upstream submissions are paused. The patches carry no `Signed-off-by`, so a person has to review them first. Each bundle page names its review by a model from another family and lists what its tests did not cover.

[pb-b1]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/30836b4cb/proofs/windows-tools-log-xenvbd-20261229
[pb-b2]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a8890a557aea/proofs/linux-xen-drivers-defensive-20261229
[pb-b3]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0ac9146adc43/proofs/qubes-defensive-mmio-builder-thunderbird-purge-20261229
[pb-b4]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/1d812736e031/proofs/qubes-defensive-policy-qrexec-i3-20261230
[pb-b5]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/90e2ff5393ed/proofs/qubes-defensive-mirage-firewall-gui-20261230
[pb-b6]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/eccc4c0d649c/proofs/qubes-defensive-xen-spec-admin-client-salt-20261230
[pb-b7]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0dc1032a99e7/proofs/qubes-defensive-guivm-reconnect-anaconda-builder-20261230
[pb-b8]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/d1cabca958bc/proofs/qubes-defensive-stubdom-wayland-admin-20261230
[pb-b9]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b72a95af5005/proofs/qubes-defensive-split-crypto-storage-fwupd-20261230

Audit [wave 21](docs/audits/qubes-wave21-tcb-2026-12-30.md) of 30 December 2026 read the newest `qubes-virtgpu-host` 0.1.0, `qubes-vhost-frontend` 0.1.0, `qubes-wl-cross-domain-proxy` and `QubesOS/linux-next` `qubes-dev` commits, plus the async, shared-memory and RPC state rules of 37 repositories, counting each of the seven `qubes-mgmt-salt-*` repositories on its own. It verified 38 more defensive bugs and found no break of a Qubes isolation boundary on shipped Qubes OS 4.3.2, so none of them is a security advisory.

Five more proof bundles hold 73 defensive patch files that cover 31 of the 38 bugs. Each test fails on the unpatched source and passes with the fix, except where a bundle page says a patch has no test. The tests are unit, sanitizer and helper harnesses that ran on a build host, and none ran on a Qubes OS system, on Xen or in a booted kernel. We opened no upstream pull request. The patches carry no `Signed-off-by`, so a person has to review them first.

| Proof bundle | Patch files | What it covers | Report |
|---|---:|---|---|
| [virtgpu, vhost and Wayland proxy bundle][pb-w1] | 20 | `qubes-vhost-frontend`, `qubes-virtgpu-host`, `qubes-wl-cross-domain-proxy` | [Wave 21](docs/audits/qubes-wave21-tcb-2026-12-30.md) |
| [xfwm4, stubdomain and GUI agent bundle][pb-w2] | 10 | `qubes-desktop-linux-xfce4-xfwm4`, `qubes-gui-agent-xen-hvm-stubdom`, `qubes-gui-agent-linux`, plus six standalone harnesses | [Wave 21](docs/audits/qubes-wave21-tcb-2026-12-30.md) |
| [qrexec, QubesDB, admin and meminfo bundle][pb-w3] | 13 | `qubes-linux-utils`, `qubes-core-qrexec`, `qubes-core-qubesdb`, `qubes-core-admin`, plus three C harnesses | [Wave 21](docs/audits/qubes-wave21-tcb-2026-12-30.md) |
| [split-gpg2, agent, RPM, U2F and Salt bundle][pb-w4] | 24 | `qubes-app-linux-split-gpg2`, `qubes-core-agent-linux`, `qubes-rpm-oxide`, `qubes-app-linux-pdf-converter`, `qubes-app-u2f`, `qubes-mgmt-salt-dom0-qvm` | [Wave 21](docs/audits/qubes-wave21-tcb-2026-12-30.md) |
| [linux-next virtgpu and gntdev bundle][pb-w5] | 6 | `QubesOS/linux-next` `qubes-dev`: `gntdev`, `evtchn` and virtio GPU, plus six sanitizer harnesses | [Wave 21](docs/audits/qubes-wave21-tcb-2026-12-30.md) |
| [split-gpg, USB, input, agent and builder bundle](proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230) | 28 | `qubes-app-linux-split-gpg`, `qubes-app-linux-usb-proxy`, `qubes-app-linux-input-proxy`, `qubes-core-agent-linux`, `qubes-builderv2`, `qubes-mgmt-salt`: 17 minimal fixes and 11 test commits | [Wave 21 follow-up](docs/audits/qubes-wave21-tcb-2026-12-30.md#follow-up-28-patches-for-six-more-repositories) |

The last row is a sixth, later bundle, [`proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230`](proofs/qubes-defensive-split-gpg-usb-input-agent-builder-20261230), published on 30 December in commit `57d89e9fd468`. Its 28 patch files do not count in the 73 above. They fix small bugs in six repositories, among them the split-gpg header read, the USB and input proxy error paths, `qvm-template-repo-query` and the `qubes-builderv2` `verify-file` check. Its tests also ran on a build host with stubs, none ran on a Qubes OS system or with a real USB device, and we opened no upstream pull request.

[pb-w1]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/559b1cd11637/proofs/qubes-defensive-vhost-virtgpu-wl-proxy-20261230
[pb-w2]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ad32f303aab2/proofs/qubes-defensive-xfwm4-stubdom-gui-agent-20261230
[pb-w3]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0eff4c534b00/proofs/qubes-defensive-qmemman-qrexec-qubesdb-admin-20261230
[pb-w4]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/e2bb86ee2bfb/proofs/qubes-defensive-split-gpg2-agent-rpm-u2f-salt-20261230
[pb-w5]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/f2d57d9a94c7/proofs/linux-next-qubes-virtgpu-gntdev-defensive-20261230

Audit [wave 22](docs/audits/qubes-wave22-tcb-2026-12-30.md) of 30 December 2026 read 43 more repositories at their newest upstream commits. Four tracks covered the GUI daemon and desktop tools, the Windows agents and PV drivers, the installer, Salt and builder code, and the Mirage and Whonix firewalls, vchan libraries and small apps. It found no new QSB break in default Linux Qubes OS 4.3.2. It did find 53 defensive bugs. It also found one 4-byte stack leak in `file-receiver.exe` of the optional Qubes Windows Tools. We rate that leak `sec:low` and keep it in our tracker while new upstream submissions are paused.

Four more proof bundles hold 148 patch files for 32 repositories and cover 52 of the 54 findings, in whole or in part. Each test fails on the unpatched source and passes with the fix. The tests are unit, sanitizer and helper harnesses that ran on a build host, and none ran on a Qubes OS system, in a Windows qube or on Xen. We opened no upstream pull request. The patches carry no `Signed-off-by`, so a person has to review them first.

| Proof bundle | Patch files | What it covers | Report |
|---|---:|---|---|
| [GUI daemon, desktop manager and menu bundle][pb-x1] | 46 | `qubes-gui-daemon`, `qubes-desktop-linux-manager`, `qubes-desktop-linux-menu`, `qubes-manager` | [Wave 22](docs/audits/qubes-wave22-tcb-2026-12-30.md) |
| [Windows Tools and PV drivers bundle][pb-x2] | 20 | `qubes-core-agent-windows`, `qubes-gui-agent-windows`, `qubes-windows-utils`, `qvm-create-windows-qube`, `xeniface`, `xennet` | [Wave 22](docs/audits/qubes-wave22-tcb-2026-12-30.md) |
| [GPG signing, builders, Salt and installer bundle][pb-x3] | 43 | `qubes-app-linux-gpg-sign`, two builders, `qubes-builderv2-github`, the Whonix add-on, the installer, four Salt and Ansible repositories | [Wave 22](docs/audits/qubes-wave22-tcb-2026-12-30.md) |
| [Mirage, Whonix, video, vchan and stubdomain bundle][pb-x4] | 39 | `qubes-mirage-firewall`, `whonix-firewall`, `qubes-video-companion`, vchan, stubdomain, libvirt, the admin client and three small apps | [Wave 22](docs/audits/qubes-wave22-tcb-2026-12-30.md) |

[pb-x1]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/5a97f47ce7c1/proofs/qubes-defensive-gui-daemon-desktop-manager-menu-20261230
[pb-x2]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ba20c57e0406/proofs/qubes-defensive-windows-qwt-pvdrivers-20261230
[pb-x3]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c427753af056/proofs/qubes-defensive-gpg-sign-builder-salt-installer-20261230
[pb-x4]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/2c4eb591c43b/proofs/qubes-defensive-mirage-whonix-qvc-vchan-stubdom-20261230

Audit [wave 23](docs/audits/qubes-wave23-tcb-2026-12-30.md) of 30 December 2026 read 44 more repositories at their newest upstream commits. Four tracks covered the Rust GUI library and small desktop repositories, the infrastructure and dnf repositories, the firmware, kernel and TPM code, and split-SSH, OpenSSH, HID and the Windows cross build tools. It found no new QSB break in shipped Qubes OS 4.3.2 and verified 62 defensive bugs. We left out the split-SSH opcode filter and the Windows driver grant revocation items, because earlier rounds already cover them.

Four more proof bundles hold 121 patch files for 26 repositories and cover 48 of the 62 findings, in whole or in part. Each test fails on the unpatched source and passes with the fix. The tests are unit, sanitizer and helper harnesses that ran on a build host, and none ran on a Qubes OS system, in a Windows qube, on Xen or with real hardware. We opened no upstream pull request. The patches carry no `Signed-off-by`, so a person has to review them first.

| Proof bundle | Patch files | What it covers | Report |
|---|---:|---|---|
| [Rust GUI, panic report, GitLab report and gbulb bundle][pb-y1] | 25 | `qubes-gui-rust`, `panic_report`, `qubes-g2g-report`, `qubes-linux-gbulb` | [Wave 23](docs/audits/qubes-wave23-tcb-2026-12-30.md) |
| [Infrastructure, mirrors, hardware setup, meta packages and secpack bundle][pb-y2] | 46 | `qubes-infrastructure`, `qubes-infrastructure-mirrors`, `tests-hw-setup`, `qubes-meta-packages`, `qubes-mgmt-salt-base-overrides`, `qubes-libdnf`, `qubes-secpack` | [Wave 23](docs/audits/qubes-wave23-tcb-2026-12-30.md) |
| [Firmware, kernel modules, Xen guest and TPM bundle][pb-y3] | 23 | `qubes-fwupd`, `qubes-linux-kernel`, `qubes-dummy-psu`, `qubes-dummy-backlight`, `v4l2loopback`, `qubes-vmm-xen-guest`, `qubes-trousers-changer` | [Wave 23](docs/audits/qubes-wave23-tcb-2026-12-30.md) |
| [Split-SSH, OpenSSH, HID and Windows cross builds bundle][pb-y4] | 27 | `qubes-app-linux-split-ssh`, `qubes-linux-scrypt`, `qubes-openssh`, three Python packages, `qubes-windows-tools-cross`, `qubes-builder-windows` | [Wave 23](docs/audits/qubes-wave23-tcb-2026-12-30.md) |

[pb-y1]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/413997db3986/proofs/qubes-defensive-gui-rust-panic-g2g-gbulb-20261230
[pb-y2]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/4b173d2f94ab/proofs/qubes-defensive-infra-mirrors-hwsetup-meta-secpack-20261230
[pb-y3]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/1f16d9c5e3fe/proofs/qubes-defensive-fwupd-kernel-psu-tpm-xenguest-20261230
[pb-y4]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a951c1d72929/proofs/qubes-defensive-splitssh-openssh-hid-qwtcross-20261230

### 23 December 2026

The [Qubes OS per-file audit](docs/audits/qubes-per-file-2026-12.md) reviewed 5,583 source entries in 308 chunks. Eleven harness batches covered 128 entries, and three sweeps found 24 candidate variants. Independent review assessed 103 entries. Live testing is pending.

[openqa-tests-qubesos#70][pr-openqa-tests-qubesos-70] merged. The openQA API now rejects unexpected symlinks in repository artifacts.

### 22 December 2026

[qubes-core-agent-linux#712][pr-qubes-core-agent-linux-712] merged into `main`. The fix removes the published pacman master key from the configured keyring in installed Arch Linux templates. A source merge does not mean the fix has shipped in a template update.

[qubes-video-companion#48][pr-qubes-video-companion-48] merged. The webcam service now exits with an error for unsupported port IDs.

### 21 December 2026

The audit filed nine Qubes issues for bugs in Xen and the Linux disk frontend. Six went to the Xen security team between 10 and 18 December ([upstream status][upstream-status]), and the fixes for one went to linux-block and xen-devel on 12 December.

Later that day the audit closed six of the nine as not planned. Each lets a qube crash the host or another qube, or stall a host CPU. Qubes OS treats denial of service as outside its security threat model. The audit's owner decided to keep these upstream bugs off the Qubes issue tracker. The findings and their proofs stay in this tracker.

| Open issue | What breaks, and its limits |
|---|---|
| [#11435][i11435], `sec:mid` | A compromised QEMU in the stub domain of an HVM qube can make Xen free a page that stays mapped read-write in that qube. The path differs from rank 1. Shown on upstream Xen nested in KVM, not on Qubes OS. |
| [#11437][i11437], `sec:mid` | A compromised QEMU in the stub domain of an HVM qube with a PCI device can make Xen clear bits in its own heap memory ([37-MEDIUM][a2-37]). The host crashed on upstream Xen. Qubes OS wasn't tested. |
| [#11431][i11431], `sec:low` | With FRED, Xen on the R4.4 development build can give a PV domain the page-fault addresses of dom0 and other PV domains ([79-LOW-UPSTREAM][a2-79]). R4.3 isn't affected, and only an emulator showed it. |

| Closed issue | What breaks, and its limits |
|---|---|
| [#11433][i11433], `bug:mid` | A compromised qube kernel can keep a host CPU from running other vCPUs with a timer set far in the future. Denial of service only, shown on an upstream Xen release build under KVM. |
| [#11432][i11432], `bug:low` | The kernel of a PV domain can crash Xen 4.19 with a grant-table cache flush. In Qubes OS this requires a PV qube (not the default) or a stub domain with compromised QEMU. The shipped R4.3 hypervisor crashed in KVM. Xen 4.21 and later no longer implement that operation on x86, so R4.4 isn't affected. |
| [#11434][i11434], `bug:low` | A compromised qube that provides a block device, such as `sys-usb`, can crash the kernel of the Linux qube that uses it ([48-MEDIUM][a2-48]). Shown on bare-metal Qubes OS 4.3.2. |
| [#11436][i11436], `bug:low` | A compromised QEMU in the stub domain of an HVM qube can crash Xen when the qube has an MSI-only PCI device and an MSI-X device. Shown on Qubes OS 4.3.2 under KVM with emulated devices. |
| [#11438][i11438], `bug:mid` | The kernel of an HVM qube with two vCPUs, such as `sys-net`, `sys-usb` or a Windows qube, can crash the host through a race on the emulated PIC ([45-MEDIUM][a2-45], patch `0001`). Shown on upstream Xen release builds under KVM. Qubes OS was checked only in the source. |
| [#11439][i11439], `bug:low` | A compromised QEMU in the stub domain of an HVM qube with an MSI-capable PCI device can crash Xen with one malformed multi-MSI request. The shipped R4.3 hypervisor crashed on Qubes OS 4.3.2 under KVM with emulated devices. |

The audit also asked the Xen security team whether anyone handles rank 1 ([#11325][i11325]) and whether an advisory is planned. The team hadn't answered the 2 December report or the 10 December follow-up. The #11325 description now covers Xen and Qubes OS as of 21 December. Its title identifies the attacker as a compromised stub domain.

SecureDrop merged [securedrop-workstation#2071][pr-sd-2071] and closed [#2070][is-sd-2070]. Submission Key export now works when the USB drive path contains a space, as with `USB DISK`.

[Advisory 67-MEDIUM-OPTIN][a2-67-medium] and [#11420][i11420] now name the Qubes Windows Tools packages with the affected storage driver. The driver in 4.3.0-1 (`current-testing`) leaked memory in the test. The one in 4.2.2-1 (`current`) has the same flaw in its source but wasn't tested.

The feature request [#11369][i11369] now gives the AMD results of [advisory 77][a2-77] in its description and asks for eager FPU switching by default in the R4.3 Xen build.

### 20 December 2026

A normal dom0 update now installs the fixes for ranks 3 and 10. That evening, the stable R4.3 dom0 repository, `current`, got kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1 and Xen 4.19.6-9 with the fixes for QSB-129, QSB-130 and QSB-131 ([section 1a](#1a-official-qubes-updates-for-issues-listed-here)).

We revised our fix for installed Arch Linux templates, [qubes-core-agent-linux#712][pr-qubes-core-agent-linux-712] (`sec:high`), as marmarek asked. It now removes the published pacman master key from whichever keyring pacman is configured to use ([test record][proof-712-keyring]).

marmarek requested changes to our RemoteVM routing fix, [qubes-core-qrexec#263][pr-qubes-core-qrexec-263] (`sec:mid`). We replied that the fix still passes the name because the relay finds a RemoteVM only by name.

hughsie requested changes to the OpenSSL check in our fwupd fix [fwupd/fwupd#11617][pr-fwupd-11617] (`sec:low`). We agreed that dom0 shouldn't need OpenSSL or `jcat-tool verify`. We asked whether to remove the experimental `update-heads` command or have it read its release from metadata fwupd already verified. Later that day marmarek showed that `jcat-tool verify` accepts a jcat file with only hashes. He wants "some standalone verification in front of" the fwupd daemon. He also asked whether fwupd plans to support Heads updates itself.

Kicksecure fixed the sdwdate finding of [advisory 34][a2-34] on its own in `master`. No sdwdate release has the fix yet.

Zrubi reworked [qubes-core-admin#1013][pr-qubes-core-admin-1013], the open pull request behind [advisory 67-LOW][a2-67-low], and wrote that our point about paranoid restore is "Not addressed in this update".

marmarek merged [qubes-gui-agent-linux#282][pr-qubes-gui-agent-linux-282], the fix for updating Arch Linux templates ([#11425][i11425]), into `main`, and that evening into `release4.3`. The fixed `qubes-vm-gui` 4.3.22-1 reached R4.3 `current-testing` at 23:28 UTC. Its dependencies match Arch's xorg-server 26.1.0-4, but no update was tested with it yet. Templates using the stable `current` repository still can't update because it has 4.3.21-1 ([test record][proof-arch-r43]). Use [WORKAROUNDS.md §26][w-26] until the fixed package reaches `current`.

### 19 December 2026

New Arch Linux template builds no longer contain the pacman master secret key, because marmarek merged our fix [qubes-builder-archlinux#83][pr-qubes-builder-archlinux-83] (`sec:high`). No template built with it is published yet, so even new installs need the re-key steps in [WORKAROUNDS.md §20][w-20]. On the fix for installed templates, [qubes-core-agent-linux#712][pr-qubes-core-agent-linux-712], he requested changes: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?"

He also merged five of our pull requests to `qubes-core-admin-client` into `main`, the development branch for R4.4. No R4.3 package has them yet. The latest R4.3 client, 4.3.36, predates the fixes.

| Pull request | What it fixes |
|---|---|
| [#546][pr-qubes-core-admin-client-546], `sec:low` | A template package with symlinks could make `qvm-template` truncate a dom0 file or copy one into the new template. This needs the community repository, `--nogpgcheck` or a package signed with a template key. `qvm-template` now allows only regular files and directories in a package ([proof][proof-qvm-template]). |
| [#545][pr-qubes-core-admin-client-545] | A backup restore that can't extract an archive now exits with an error instead of reporting success. It closed our [#11402][i11402]. |
| [#547][pr-qubes-core-admin-client-547] | When removing two qubes, `qvm-remove` reports where the second is in use instead of crashing. It closed the user report `qubes-issues#10926`. |
| [#548][pr-qubes-core-admin-client-548] | `qvm-pci ls -s` and the other device listings show only the selected qube's assignments. It closed the user report `qubes-issues#9890`. |
| [#544][pr-qubes-core-admin-client-544] | When an HVM qube starts, its audio qube, such as `sys-audio`, no longer asks dom0 for a GUI setting. dom0 denied that call and showed a notification. |

maiska merged our documentation fix [qubes-doc#1787][pr-qubes-doc-1787] (`sec:low`) by hand, so GitHub shows the pull request as closed. The single-port firewall recipe on doc.qubes-os.org now restricts its policy rules to port 444 in R4.3 and the latest version. Policy rules copied from the old recipe still allow every port, so replace their `*` with the port you meant to open, written like `+444`.

[#11422][i11422] reports a bug in a patch on the unreleased qubes-dev kernel branch. valpackett, who wrote the patch, answered that it "is probably not going anywhere (as gntdev-dmabuf also requires PVH dom0)" and that they'll drop it from the branch.

Our fix [fwupd/fwupd#11617][pr-fwupd-11617] makes the Qubes tools in upstream fwupd require signed firmware metadata. hughsie, a fwupd maintainer, replied: "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`".

### 18 December 2026

Two reports joined the [advisory index][advisories], and advisory 77 gained results from an AMD host.

| Report | What breaks, and its limits |
|---|---|
| [92-LOW-OPTIN][a2-92] | An attacker who controls a limited GUI domain can assign dom0's PCI devices to itself and to the qubes it displays, and change the settings of those qubes. This needs the opt-in limited setup of `sys-gui` or its GPU or VNC variants, without the global admin rights. Shown live on two bare-metal Qubes OS 4.3.2 systems with stock packages. Reported as [#11423][i11423]. |
| [Folder 04: 11-MEDIUM][a4-11] | A guest with the amdgpu native context of virglrenderer can make virglrenderer unmap or overwrite memory of its VMM. Qubes OS isn't affected. A harness showed it with the drivers mocked, and nothing ran on an AMD GPU. The fix went to the developers as an RFC patch on 16 December. |
| [77-LOW][a2-77] | On a bare-metal AMD Ryzen 7 9700X (Zen 5), where Xen in R4.3 switches FPU state lazily by default, a qube saw the AVX activity of the qube before it on the same core. With `spec-ctrl=eager-fpu=1` no read showed it, and no measured load got slower beyond the spread between boots. |

The Xen security team got a private report: an x86 PV guest can crash Xen with a grant-table cache flush that runs past the end of its page. For Qubes OS this is a denial of service ([proof][proof-gnttab-flush]).

The [audit of input diversion in dom0][input-div] asked whether a qube can divert keyboard or pointer input from the window you meant. A second model family checked the window managers and dom0 tools. The audit confirmed two `bug:low` findings and no security issue there. New qube windows bypass Xfce's opt-in focus stealing prevention in three cases. The device attachment prompt reads device names as markup. No second model family checked the GUI daemon or Xorg findings, so the page lists them without details and claims no impact.

Since 18 December, pacman and the Qubes updater stop before installing anything in the community Arch Linux template, because Arch's xorg-server 26.1.0-4 provides newer X ABI versions than `qubes-vm-gui` accepts. The audit reported it as [#11425][i11425], and [WORKAROUNDS.md §26][w-26] has the tested workaround. In the test, a build of `release4.3` with the open pull request [qubes-gui-agent-linux#282][pr-qubes-gui-agent-linux-282] fixed the update, and the GUI kept working ([test record][proof-arch-xorg]).

[qubes-core-admin#1048][pr-qubes-core-admin-1048] adds the regression test marmarek requested on [qubes-linux-kernel#1438][pr-qubes-linux-kernel-1438], the fix for Whonix qubes that shut down without warning. On one bare-metal Qubes OS 4.3.2 machine, the test failed in all five runs on each of the kernels 7.3.9-1 and 6.18.66-2, and passed in all five with the fix ([test record][proof-gnttab-integ]).

A Qubes-Whonix user reported in the Whonix forum and, on 18 December, in this audit's Qubes forum thread that Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix-Workstation disposable. No browser froze in 116 starts on one bare-metal Qubes OS 4.3.2 machine with the reporter's versions, or in 20 more on a second machine. The cause and responsible project remain unknown. Nothing went upstream. The [audit notes][tb-freeze] have the test record, a kit to capture the stack of a frozen browser without ptrace, which Whonix blocks, and three side issues kept as tracker notes. None of it is a security issue: the freeze stays inside one disposable, and the side issues are reliability bugs.

### 17 December 2026

Qubes fixed rank 9, a qube covering its own title bar and colored frame, with [QSB-132][qsb-132]. marmarek merged our pull request [qubes-gui-daemon#193][pr-qubes-gui-daemon-193], and `qubes-gui-daemon` 4.3.21 has the fix. On 18 December it was still only in the R4.3 testing repositories.

One report joined the [advisory index][advisories]:

| Report | What breaks, and its limits |
|---|---|
| [91-MEDIUM][a2-91] | A compromised qube's popup can cover the qrexec prompt for its own call while the prompt keeps the keyboard focus, so your next Enter approves the preselected target. This needs an `ask` rule with `default_target=`, as some shipped rules have. Shown on Xfce in dom0, and reported as a comment on the feature request `qubes-issues#6768`. |

That day the audit reported 12 more findings to community projects, the Xen and SecureDrop security teams, the SeaBIOS list and the igb maintainers.

That evening it filed [#11422][i11422], [#11423][i11423] and [#11424][i11424], and sent the fixes [qubes-app-linux-split-gpg#125][pr-qubes-app-linux-split-gpg-125], [fwupd/fwupd#11617][pr-fwupd-11617] and [qubes-zfs#5][pr-qubes-zfs-5]. #11422 concerns only the unreleased qubes-dev kernel. The Xen security team also got a report on a `xen-netback` race. It panicked a net qube only with a test delay that held the race open, and on Linux 6.12 only with bridged vifs, not with the routing a Qubes net qube does. [Upstream status][upstream-status] tracks all of them.

Whonix qubes can shut down without warning in normal use. A race in the Linux Xen grant-table code logs a false kernel warning, and Whonix turns every kernel warning into a panic. No security impact was demonstrated. The fix is [qubes-linux-kernel#1438][pr-qubes-linux-kernel-1438], with a [report on xen-devel][xen-devel-gnttab] and the [test runs][proof-gnttab]. marmarek asked for a regression test, and on 18 December he preferred one in the repository to the standalone reproducer.

### 16 December 2026

Folder `02` gained seven reports, listed in the [advisory index][advisories] but not ranked above.

| Report | What breaks, and its limits |
|---|---|
| [80-HIGH-UPSTREAM][a2-80] | Xen XSA-537: a compromised HVM qube with a PCI device can keep DMA access to memory that is no longer assigned to it. On a default install, `sys-net` and `sys-usb` are such qubes. Xen says this can lead to privilege escalation, a crash of the whole host and information leaks. The Xen Project found and published the bug, and QSB-130 covers it. This audit showed in the source and in the shipped binaries that Xen before `4.19.6-8` lacks the fix, and exploited nothing. The fixed Xen was in `security-testing` and `current-testing` on 16 December, and R4.4 had no fix yet. |
| [81-HIGH-UPSTREAM][a2-81] | Xen XSA-538: on AMD and Hygon hosts, a compromised HVM or PVH qube can make the memory map of Xen and the IOMMU disagree, so a page that Xen freed can stay mapped for a PCI device. Xen says privilege escalation is possible, but QSB-130 calls the impact on Qubes OS not fully clear. Intel hosts are not affected. This audit checked the source and the shipped binaries, had no AMD host and exploited nothing. The same Xen `4.19.6-8` fixes it. |
| [66-MEDIUM][a2-66] | dom0 can boot the root file system of an SD card in a PCI card reader instead of its own, after the user has typed the disk passphrase. Code from the card then runs as the first process of dom0 with the disk unlocked. The route through a qube needs a PCI reader, a card that the user attached to a compromised qube and left in the slot, and a reboot. It also needs an initramfs with the SD card driver, which a rebuild adds once a card has been used. Two runs on Qubes OS 4.3.2 under QEMU/KVM booted a card with a harmless test init. No run booted a card that a qube had written, and real hardware was not tested. It is the SD card route of [qubes-issues#11407][i11407] (section 1c), whose fix [qubes-core-admin-linux#255][pr-qubes-core-admin-linux-255] is still open. Taking the card out before a shutdown or reboot avoids it. |
| [77-LOW][a2-77] | A program in a qube can tell whether the qube that ran just before it on the same core used AVX, when Xen in R4.3 uses lazy FPU switching. It can't read what the registers held. Going by the Xen source, R4.3 switches lazily by default on AMD CPUs and on some Intel CPUs, and R4.4 always switches eagerly. Shown on a bare-metal Intel Xeon with lazy switching forced on and both qubes pinned to one core. Nothing was measured on AMD. There is no patch, and the workaround `spec-ctrl=eager-fpu=1` removed the signal in a nested test boot. The results are in a comment on the feature request [qubes-issues#11369][i11369]. |
| [78-LOW][a2-78] | Software in a qube can send packets that the qube's current firewall rules block. This lasts a few seconds after the qube connects to a net qube that still holds older, less strict rules for its address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube, and when a new qube gets the address of a removed one. Shown live in four such cases on one bare-metal Qubes OS 4.3.2 system: 235 to 435 blocked packets got through over 2.2 to 4.0 seconds. PR [qubes-core-admin#1042][pr-qubes-core-admin-1042] is open. It doesn't close every case, and the report gives a workaround. |
| [79-LOW-UPSTREAM][a2-79] | Xen 4.22 can give a 64-bit PV guest the page-fault addresses of other PV domains on the same CPU, dom0 included, when the CPU has FRED. It leaks addresses, not memory contents. The R4.4 development build runs dom0 and stub domains in PV mode. No released Qubes OS version is affected, because R4.3 ships Xen 4.19.6, which has no FRED code. Only an emulator showed it, because no test CPU has FRED. No upstream fix existed on 15 December, and the bug report for Xen was still unsent when the report was written. |
| [82-LOW-OPTIN-UPSTREAM][a2-82] | Xen XSA-534 and XSA-540 are not fixed in any Qubes package yet, but a default host is not exposed. XSA-534 lets a compromised 64-bit PV guest, such as the stub domain of an HVM qube, infer host memory. It needs an Intel host that uses XPTI and has RAM above 5 TiB. XSA-540 needs grant tables version 2, which Qubes OS turns off by default. Qubes OS lists both as not affecting it. This audit checked the source, the build configuration and the binaries, and exploited nothing. |

Nine more reports reached folder `02` that day too, 83 to 90 with two numbered 87, and folder `04` gained six, 05 to 10. The [folder 02 index][adv-02] and the [folder 04 index][adv-04] describe them.

### 15 December 2026

The [advisory index][advisories] gained nine reports not ranked above: five in folder `02` and four in the new community projects folder `04`.

| Report | What breaks, and its limits |
|---|---|
| [67-MEDIUM-OPTIN][a2-67-medium] | A compromised storage qube can read unrelated memory of a Windows qube that uses one of its disks. This needs a Windows qube with the Xen PV storage driver, which Qubes Windows Tools installs from the upstream Xen PV drivers, and a disk attached from a qube other than dom0. That setup is opt-in and uncommon. Shown live on one bare-metal Qubes OS 4.3.2 host with Windows 11 and the `xenvbd.sys` driver from Qubes Windows Tools 4.3.0-1. Reported upstream on 16 December 2026, on win-pv-devel and in [#11420][i11420]. |
| [76-MEDIUM-OPTIN][a2-76] | A malicious qube can write a ZFS pool to its own volume, and dom0 mounts it when the user runs `zpool import -a` with the default search. In the test a script from the qube then ran as the dom0 user. This needs ZFS in dom0, which is opt-in. For the test, dom0 built the pool image and root in the qube wrote it to the qube's volume. The tests used halted qubes on Qubes OS 4.3.2 as shipped, and the independent second run used a KVM virtual machine. Reported upstream on 17 December 2026 ([upstream status][upstream-status]). |
| [67-LOW][a2-67-low] | A backup restored in paranoid mode could make dom0 give a host PCI device to disposables, but only on a system that runs the code of an open pull request, `qubes-core-admin#1013`. Released Qubes OS is not affected. It also needs a free virtual function of the device type that the backup names, a fix or workaround for `qubes-issues#9963`, and a disposable that the user creates from the restored disposable template. Shown on a nested Qubes OS 4.3.2 system with an emulated card. |
| [69-LOW-OPTIN][a2-69] | A guest that holds an igb SR-IOV virtual function can take the host's unicast traffic, in tests on an emulated card. Qubes OS 4.3 doesn't support SR-IOV, so a default system can't reach it. An RFC patch series went to the igb maintainers on 17 December 2026. |
| [75-LOW][a2-75] | The author of a pull request who controls its repo archive can make the openQA trigger API of the Qubes test infrastructure move files of the openQA server into a public directory. This needs an `openQArun` comment on the pull request without the `PR_LABEL` parameter. By default the API accepts that comment from any GitHub user, and a deployment can limit who may post it. Shown on a private openQA instance. Taking control of the archive was not tested. Users of Qubes OS don't need to act. PR [openqa-tests-qubesos#70][pr-openqa-tests-qubesos-70] is open. |
| [Folder 04: 01-MEDIUM][a4-01] | The community OpenBSD 8.0 template ships without OpenBSD's fix for a buffer overflow in the DNS resolver, in both of its first two tester drops. Neither drop records any of the 35 patches that OpenBSD had published for 8.0. The resolver parses the DNS replies that the net qube sends, and Qubes treats the net qube as untrusted. This affects qubes whose template was never updated, which is how the tester guide leaves it. No exploit was run, and no effect on dom0 or on other qubes is claimed. In drop 1, tested on virtualized Qubes OS 4.3.2, the template's update service installed all 35 patches. Drop 2 was checked from its image and source only. The project has no fix (checked 15 December 2026). This audit reported the missing fix as [Nio692001/qubes-bsd-guests#1][is-qubes-bsd-guests-1] on 15 December. |
| [Folder 04][adv-04] | Three LOW reports about the community project qubes-mcp 1.2.0, rated under its own trust model. Each was shown live on bare-metal Qubes OS 4.3.2, and none is fixed upstream (checked 15 December 2026). |

### 14 December 2026

- Five findings went out as four PRs and two issues, each tested before and after a fix or workaround. They are in [section 1c](#1c-new-security-findings-sent-on-14-december), with self-checks in [WORKAROUNDS.md §25][w-25].
- Live checks of [advisory 20][a2-20] confirmed one RemoteVM finding as a security problem and downgraded the rest to bugs without a security impact. The open PR [qubes-core-qrexec#263][pr-qubes-core-qrexec-263] fixes the security problem. The `@dispvm` source-rule patch of that advisory is withdrawn because the maintainers chose a warning instead.
- [Advisory 05][a2-05] no longer calls the stop and restart behavior of `qubes-firewall` a leak. No attacker is involved. It is a mismatch between the documentation and the service, as agreed on `qubes-issues#11352`.
- palainp, who maintains the Mirage firewall, fixed three of our reports in [#243][pr-qubes-mirage-firewall-243], [#244][pr-qubes-mirage-firewall-244] and [qubes-mirage-dnshole#14][pr-qubes-mirage-dnshole-14]. We tested all three end to end on bare metal and closed our two PRs for the same bugs. Our NAT port fix [#241][pr-qubes-mirage-firewall-241] was merged on 13 December.
- By the morning of 14 December, the new [submissions page][submissions] included eleven new PRs for user-reported bugs.
- Patches mailed to the Xen, Linux and Windows PV driver lists since the evening of 12 December are in the [submission manifest][manifest-late].

### 12 December 2026

The [results of 13 audits of previously uncovered parts of Qubes OS 4.3.2][uncovered] came out, together with the installer USB keyboard check. That page lists 20 upstream submissions, every surface that held up, and every finding held back, retracted or withdrawn. The most important new items are in [section 1b](#1b-new-from-the-12-december-uncovered-territory-audits).

Earlier changes are listed by date in the [advisory index][adv-history].

## 2. Other findings: hardening, opt-in components and community projects (ranked)

Some table rows show earlier pull request states. See [Recent changes](#recent-changes) for later merges.

Most reports in this section are in folder `02` of the [advisory index][advisories]. Folder `01` needs a default or very common setup, a live before-and-after run on Qubes OS 4.3.2 and a finished hostile review by two models from different vendors. The placement reviews also kept some reports in folder `02` that meet all three, for the reasons in the [precedent mapping](#upstream-qubes-secpack-qsb-precedent-mapping). Many reports below are hardening, need an attacker who already controls something, or concern opt-in components and third-party projects.

For advisories with several fixes, each row gives the main fix and the limits of the proof. "Dual review" means the hostile review by two models, which the [review record](#review-record) names.

| Plain-English impact, and how it was proven | Advisory and verified fix |
|---|---|
| **Xen IO-APIC crash from HVM qubes.** If the kernel of an HVM qube is compromised, it can make Xen 4.19 follow a NULL pointer and stop the whole computer with every qube on it. By default the HVM qubes are `sys-net` and `sys-usb`, plus any Windows or other HVM qube. PVH qubes cannot reach the bug, but there is no run-time workaround for PCI or Windows qubes, and the same code is in every Xen release since 4.9. Crash only: no data was read or changed. It is rated HIGH as an upstream Xen denial of service, and it is outside the bulletin bar under the Qubes policy on denial of service. Upstream fixed it in XSA-549 (11 Dec 2026, credited to others). Prefer that fix over `0012`. The advisory holds 18 more Xen 4.19 fixes. One of them, an MSI-X use-after-free race (`0013`), is of the same bug class as XSA-491 / QSB-115. On 15 December it crashed the shipped Xen of Qubes OS 4.3.2 in 3 of 3 runs, from the default `sys-net` and `sys-usb`, on a system nested under KVM with an emulated IOMMU ([proof][proof-msix-race]). Only a crash was seen, and bare metal was not tested.<br><br>Proof: [Trace 40][t40] in an isolated nested Xen 4.19.6 machine, not on a real Qubes dom0, where the host panicked before the fix and only the guest stopped after. Also sanitizer tests, `>9.8M` libFuzzer runs and `objdump` of the release binary. Dual review passed `0001` to `0018`. The later `0019` came from one of the two review models and passed a separate review by the other, after a fix to its commit message. | [45-MEDIUM][a2-45] (file name kept)<br> [Patches][p-p1] (19), not in any Qubes package yet<br> [Workaround §18.1][w-181], not for PCI or Windows qubes |
| **Xen interrupt binding without bounds checks, and a lock leak in R4.3 domain creation.** In release builds, the `bind_pt_irq` domctl does not bound-check two fields that a device-model stubdomain supplies. A compromised stubdomain can therefore flip bits near `struct hvm_irq` and crash Xen in ring -1. This is the same bug class as XSA-428 / QSB-088 and XSA-506 / QSB-116. The booted proof ran on `xen.git` `staging` in QEMU with Intel VT-d, not on a live Qubes dom0. The Qubes R4.3 patch for non-reusable domain IDs also leaks `domctl_lock` when domain creation fails, which hangs all later locked domctls. Of 16 smaller fixes, the `FEMMS` fix `0006` is now merged on `staging` as `867580e850`.<br><br>Proof: [Trace 48][t48] on a booted `xen.git` `staging`, and a live nested-Xen R4.3 test of the lock hang. Also a CPU-differential test of `x86_emulate` with `4 -> 0` diffs, and 18/18 ASan suites. Reported to the Xen security team. | [37-MEDIUM][a2-37]<br> [#11354][i11354] and [#11437][i11437] (open)<br> PR [qubes-vmm-xen#226][pr-qubes-vmm-xen-226] (open)<br> [Patches][p-s1] (20), [`staging` diff][p-staging-03]<br> [Workaround §17][w-17] |
| **All qube windows close when a dom0 program sets a desktop number past the end of the `_NET_WORKAREA` list (dom0 only).** Every `qubes-guid` then exits. No qube can cause this, and no security impact was demonstrated. The title-bar issue that shared this advisory moved to rank 9 on 8 December 2026.<br><br>Proof, lab-assisted: the real `qubes-guid` on `Xvfb`, and on a separate `Xvnc :99` server in the lab dom0 in [Trace 43][t43], part C. The installed 4.3.18 and the signed 4.3.20 both exit. The same versions built with the fix stay alive. A test script in dom0 set the two root-window properties. [Trace 39][t39] showed the same earlier, with a "before" binary that already carried earlier patches of this project. Dual review passed this commit. | [47-MEDIUM][a2-47]<br> [#11356][i11356] (open)<br> PR [qubes-gui-daemon#196][pr-qubes-gui-daemon-196] (open)<br> [Patch set][p-p4-dir], commit 2/2 |
| **A qube with a USB device attached can pass DMA flags to the kernel of `sys-usb` (source-confirmed, Linux `6.18.65`).** A qube that has a USB device attached with `qvm-usb` can mark its USB/IP request as already prepared for DMA, and the USB/IP stub of `sys-usb` accepts it. In a sanitizer model the USB controller is then given bus address 0 instead of the buffer. No security impact demonstrated on hardware: this was never run on a physical controller, and any DMA effect would stay inside `sys-usb` behind the IOMMU. The advisory also covers a use-after-free read with no memory corruption shown, crashes of the Xen PV disk frontend that a misbehaving backend can trigger, and PCI error handling.<br><br>Proof: 17/17 source-bound sanitizer specs, 18.2M fuzz runs and a strict `-Werror` kernel build. The disk frontend crashes were later shown on bare-metal Qubes OS 4.3.2 with two throwaway PVH guests ([proof][proof-xen-blk]). Dual review: 13/13 PASS from each reviewer. | [48-MEDIUM][a2-48]<br> [#11434][i11434] (closed, not planned)<br> [Patches][p-p2] (13) |
| **QEMU `9.0.2` device bugs, contained to the stubdomain of the qube itself (20 fixes).** A compromised HVM qube can crash or hang its own QEMU device-model stubdomain (`<qube>-dm`), or read and write outside buffers inside it, through devices every HVM has: standard VGA (`CVE-2026-17516` / `CVE-2026-77913`), `piix3-ide` and USB EHCI. The default `lsi53c895a` SCSI controller stays reachable on Windows and other HVMs that don't unplug it at boot, as Linux HVMs do. No test showed an effect outside the stubdomain. But a compromised `sys-net-dm` or `sys-usb-dm` is the starting point for the stubdomain-to-Xen bugs on this page (rank 1 and `bind_pt_irq`).<br><br>Proof: `qtest` on an ASan build of QEMU 9.0.2. The round-2 series passed 12/12 EHCI, 24/26 IDE, 5/5 HDA and 174/174 upstream test cases. Also 1.74M fuzz iterations, and a live check of the `dm-argv` of `sys-net`. Not run in a live Xen stubdomain. Code review: 18/18 PASS in round 2, after round 1 found 4 patches needing changes. | [46-MEDIUM][a2-46]<br> [Patches][p-p3] (20)<br> [Workaround §18.3][w-183] |
| **Linux `6.18.65` drivers in `sys-usb`, net qubes and dom0: usbip-host, pciback, netback, blkback and v4l2loopback.** Cancelling a `qvm-usb` transfer while it completes lets the qube that uses the device trigger a use-after-free in the kernel of `sys-usb`, a bug credited to `djnn.sh`. Negative `xen-pciback` config offsets bypass the BAR0 write filters when `permissive=True`. On PCIe hosts with several segments they also read the config space of a neighboring PCI function, even without `permissive`. Both need a compromised stubdomain or PV driver domain. The control rings of `xen-netback` can spin the CPUs of a net qube. Any qube can make `xen-blkback` in dom0 log `WARN_ON` splats, which is noise unless `panic_on_warn` is set. `v4l2loopback` v0.15.3 hits a `usercopy` kernel BUG.<br><br>Proof: a 24-patch `-Werror` kernel build, 21/21 source-bound sanitizer suites, and a booted KASAN guest for `v4l2loopback`. All 33 Xen driver files were read line by line. Later, the use-after-free was reproduced with KASAN on mainline kernels in two KVM guests with emulated USB, not in a Qubes `sys-usb` ([proof][proof-usbip]). The netback and blkback bugs were later shown, and their fixes tested, on bare-metal Qubes OS 4.3.2 with pairs of throwaway PVH guests ([netback][proof-xen-net], [blkback][proof-xen-blk]). | [39-MEDIUM][a2-39]<br> [Patches][p-s3] (20) |
| **QEMU `9.0.2` backports for the stubdomain, and a grant leak in the R4.3 HVM GUI.** The patches backport credited upstream QEMU fixes from after `9.0.2` for devices of Qubes HVMs. They cover xHCI reentrancy in the `-full` stubdomain (`CVE-2026-17588`/`111819`) and a loopback out-of-bounds read in `rtl8139` and the net core on networked HVMs. They also cover a `SIGFPE` on `nsector=0` in `piix3-ide`, and `host-libusb`. Another patch cleans up the surface grants of the R4.3 HVM GUI on display resize. Contained to the stubdomain of the qube itself, unless chained with a stubdomain-to-Xen or dom0 bug such as rank 1.<br><br>Proof: a `-Werror` build of `qemu-system-i386`, `qtest` `t1..t3b`, 43/43 upstream device tests, ASan suites, and [Trace 50][t50] on compiled objects of QEMU `master`. The `hw/usb/xen-usb.c` part was reported to the Xen security team on 10 Dec 2026. | [38-MEDIUM][a2-38]<br> [Patches][p-s2] (8)<br> [3 diffs for QEMU `master`][p-qemu-master] |
| **Opt-in Qubes Windows Tools (QWT) and Windows PV drivers (HIGH for QWT users).** Inside a Windows qube with QWT installed, any standard user can run commands as `NT AUTHORITY\SYSTEM` through the local Qubes pipe. `qubes.OpenURL` and `qubes.OpenInVM` let another qube launch any program in the Windows qube: without a prompt if it opens in a new Windows disposable, otherwise after you approve the request. That chains with the pipe bug to `SYSTEM`. The pinned Windows PV drivers let an untrusted net qube make the Windows kernel read out of bounds or crash (`xenvif`, still unfixed upstream). They also let an untrusted `qvm-block` backend keep read and write access to Windows memory pages after they are handed back. Closing that also needs the upstream `xenvbd` commits `4c4192bc` and `21196dd5`. Qubes has also not pulled the upstream `xeniface` memory-safety fixes of 12 October 2026.<br><br>Proof: [Trace 49][t49], which runs the real Win64 binaries under Wine 10.0. Also `-Werror` builds with the Windows SDK and 15/15 sanitizer suites. Later, the pull requests for the pipe, `qubes.OpenURL`, `qubes.OpenInVM` and a GUI resize bug were each run end to end. They ran in a live Windows 11 qube with stock Qubes Windows Tools 4.3.0-1 on bare-metal Qubes OS 4.3.2. Each stock bug showed there on its own, not as one chain, and the fixes stopped all four. The pipe fix needs both `qubes-windows-utils#11` and `qubes-core-agent-windows#19`. Proofs: [#19][proof-qwt-19], [#20][proof-qwt-20], [#21][proof-qwt-21], [GUI #15][proof-qwt-gui-15]. The Windows PV driver items ran only in harnesses. Reported to the Qubes and Xen security teams on 10 Dec 2026. marmarek closed `#11361`: "Batch hypercall series is in process of upstreaming, we'll update once it's fully there". | [40-MEDIUM-OPTIN][a2-40]<br> [#11361][i11361] (closed)<br> [#11362][i11362], [#11363][i11363] and [#11364][i11364] (open)<br> Open PRs: [qubes-windows-utils#11][pr-qubes-windows-utils-11], [qubes-core-agent-windows#19][pr-qubes-core-agent-windows-19], [#20][pr-qubes-core-agent-windows-20] and [#21][pr-qubes-core-agent-windows-21], [qubes-gui-agent-windows#15][pr-qubes-gui-agent-windows-15] and [#16][pr-qubes-gui-agent-windows-16]<br> Patches: [QWT][p-qwt], [drivers][p-s7], [GUI][p-v3] |
| **The opt-in Qubes Arch Linux template ships a `pacman` master secret key on disk (HIGH for Arch template users).** The official Qubes-signed Arch Linux template RPMs `4.3.0-202608190001` (R4.3 `templates-community-testing`) and `4.2.0-202309141139` (R4.2 `templates-community`) contain an unprotected `Pacman Keyring Master Key` secret key. Anyone can extract that key from the public RPM and sign packages that `pacman` in the template trusts. That leaves only the HTTPS transport of the mirrors. No remote compromise was demonstrated. The advisory also covers `qubes-builderv2` (the `100MB -> 100M` signing boundary, host-side `git` isolation, a signature quorum check) and 9 more `QubesOS` repositories.<br><br>Proof: inspection of those two PGP-verified RPMs, and a real template build in KVM with `1 -> 0` secret keys on disk. The remediation was booted in plain KVM across reboots, with a full `pacman -Syu`. Dual review: 12/12 PASS. Later, the published R4.3 template was tested on bare-metal Qubes OS 4.3.2. From a local test repository, its `pacman` installed a package signed with the copied key, and it refused that package after the re-key commands of `#11350` ([proof][proof-11350]). The pull request that removes the key on upgrade was tested there too ([proof][proof-712]). | [53-HIGH-OPTIN][a2-53]<br> [#11350][i11350] (open)<br> [qubes-builder-archlinux#83][pr-qubes-builder-archlinux-83] (merged on 19 Dec 2026, not yet in a published template)<br> [qubes-core-agent-linux#712][pr-qubes-core-agent-linux-712] (open, changes requested)<br> [Patches][p-e4] (12)<br> [Self-check and key rotation §20][w-20] |
| **Third-party Wyng encrypted backups accept a swapped plaintext archive (HIGH for Wyng users).** If an encrypted Wyng archive on remote storage is replaced with an unencrypted one, stock Wyng `v0.8.1` and the Codeberg `09alpha` branch (`f2cf5bd566`) accept it. They restore attacker-chosen bytes and write the next backup in cleartext without a passphrase. This chains with a symlink extraction by `wyng-util-qubes` (`09beta` and `10alpha`) in dom0. The advisory also covers the `Contents` repository of Qubes-Community, `securedrop-client` (`Proxy`, `Export`, `Log`), `securedrop-workstation` and `maqp/tfc`.<br><br>Proof: real-CLI suites on Btrfs in a private namespace (`rc=0 -> rc=3` on the downgrades). Also `nftables` captures in 4 network namespaces, and 100% of the upstream `securedrop-workstation` (`257`) and `securedrop-client` (`21+110+6+30`) suites. Wyng and the other projects were not run on a live Qubes dom0. Only the USB-export fix of `securedrop-workstation` later ran in a bare-metal Qubes OS 4.3.2 dom0 with a vault qube ([proof][proof-sd-2071]). Dual review, round 3: 8/8 PASS. Upstream: the Wyng maintainer answered on 11 Dec 2026 and opened [tasket/wyng-backup#311][is-wyng-backup-311]. He closed it on 13 Dec after patching the `08beta` and `09alpha` branches. Both now require `--encrypt=off` for unencrypted archives. No release has the fix yet: the newest tag is `v0.8.1`, from May. | [55-HIGH-COMMUNITY][a2-55]<br> SecureDrop PR [#2071][pr-sd-2071] (merged)<br> [Patches][p-c1] (8)<br> [Wyng self-check §22][w-22] |
| **Opt-in YubiKey login bypass in dom0, and IPv6 firewall tightening that fails open.** With the `qubes-app-yubikey` PAM module in use, an empty, comment-only, malformed, odd-length or CRLF-edited `yk-secret-key.hex` lets anyone at the keyboard unlock the dom0 screen locker, or log in through LightDM, without the YubiKey. If a YubiKey login password is set it is still needed. Only dom0 root can write the key file, so this needs a key file left as shipped or mistyped. HIGH for affected setups. A link-local IPv6 nameserver such as `fe80::...%iface` in `sys-net` also makes the IPv6 tightening of `qubes-firewall` fail open. The old `accept` rules stay, and 3/3 pings leaked, while `qvm-firewall` shows `drop`. The patches also harden the cross-device unmount and the `chroot` step of `qfile-unpacker`. They also cover the qrexec `RemoteVM` fallback and the U2F `CTAPHID.CBOR` reply framing.<br><br>Proof: `pamtester` on Fedora 41 and 44 with 19/19 passing, an IPv6 capture in `ip netns`, and a privileged end-to-end run of `qfile-unpacker` with 0 leaked mounts. Also 47/47 ASan socket tests of `qrexec`, and `python-fido2` 2.2.1. Later, in a bare-metal Qubes OS 4.3.2 dom0, a test PAM service with the shipped YubiKey package accepted four YubiKey cases without a token, and the patched package refused them ([proof][proof-yubikey]). Neither LightDM nor the screen locker was tested. | [41-MEDIUM-OPTIN][a2-41]<br> PR [qubes-app-yubikey#25][pr-qubes-app-yubikey-25] (open)<br> [Patches][p-s6] (23)<br> [Self-check §17][w-17] |
| **Preloaded disposables keep old rules, DNS flows survive a VPN or DNS change, and fixes for IPv6-off rules and Whonix.** Preloading is on by default on new installs with about 15 GB of RAM or more. An in-place upgrade from 4.2 with `qubes-dist-upgrade` also turns it on for machines with at least 15000 MiB (read from the script). A disposable preloaded before you tighten the firewall or the tags of its template keeps the old, more permissive rules until it is used (shown live). An upstream bug also gives every disposable from a template whose `audiovm` or `guivm` is none or a non-default qube the wrong `audiovm-*` or `guivm-*` tags, so policy rules on those tags can match it wrongly. That alone gives no microphone access. A downstream qube that keeps one UDP socket or TCP connection to port 53 keeps reaching the previous DNS server after the resolvers of the net qube change. That holds even after Qubes switches DNS to `drop`, and also through `[OFFLOAD]` flows. With the opt-in Whonix `onion-grater` profiles `40_cwtch`, `40_haveno` or `40_onionshare`, a compromised workstation receives the `.onion` addresses of other workstations. In the non-default `timesync-fail-closed` mode, any local user on `sys-whonix` could reach Tor before clock sync through local addresses such as `127.0.0.1:9108`. The fixes also cover IPv6-off rules that never load, `qubesd` start and remove locking, and more `onion-grater` input checks. 3 candidates were retracted.<br><br>Proof: the base bug ran live in [Trace 09][t09]. Commit 1 of the fix ran live on stock 4.3.53 in [Trace 41][t41], adapted with one `firewall.py` hunk left out. Also Admin API and disposable unit tests, a `QubesVM.start()` simulation, real `nft` and `conntrack` in network namespaces with 14/14 `nft -c` checks, and real `tor 0.4.9.15`. Dual review completed. | [49-MEDIUM][a2-49]<br> [Patches][p-p6] (6 files)<br> [Workarounds §18.4 to §18.6 and §18.8][w-184] |
| **`permissive=False` turned the unsafe PCI setting on, plus fixes for backup restore of devices and the `remote-support` `sshd`.** Passing `-o permissive=False`, or Salt `pci_strictreset: true`, evaluated as true and enabled the unsafe PCI setting: unfiltered config-space writes for the PCI qube, or device state kept across qube restarts. Restoring a 4.3 backup corrupted the modes and identities of `<device>` entries, and `qfile-dom0-unpacker` fell back to `uid 0`. `qubes-remote-support` left password login enabled on its `sshd` in dom0 on Fedora 41. That package is not shipped for R4.2 or R4.3 (`qubes-issues#8140`), and the bug only lets a compromised `sys-whonix` guess the dom0 password during a session. The patches also fix `rpm-oxide`, Salt, Ansible, AEM and builder code across 42 repositories.<br><br>Proof: live in dom0 with `qvm-pci attach -o permissive=False -o no-strict-reset=False` and a `virsh -c xen:/// dumpxml` check. Also `core-admin` tests, and tests with Salt, Ansible, `sshd -T`, `cargo test`, `pbuilder`, and `rpm` 4.18 to 6.0. | [42-MEDIUM][a2-42]<br> [#11357][i11357] (closed as completed)<br> PR [qubes-core-admin#1009][pr-qubes-core-admin-1009] (merged on 11 Dec 2026)<br> [Patches][p-s5] (27) |
| **`fwupd-qubes`, `qubes-pciback.sh` and `qubes-input-proxy`.** Repeated `rd.qubes.hide_pci=` kernel options drop the earlier device lists, so those PCI devices are not hidden from the drivers of dom0 at boot. `qubes-fwupdmgr update-heads --whonix` drops `--whonix` (LVFS currently has zero `heads.*` entries). The Debian `fwupd-qubes-vm` package omits patches `0002` to `0011`, which crashes a user-upgraded Debian 14. `input-proxy` has two argument-parsing bugs.<br><br>Proof: the lab-staged [Trace 36][t36] (`10 -> 0` packets), [Trace 37][t37] in dom0 with a synthetic sysfs, and 53/53 `dracut`, 45/45 `fwupd` and 35/35 `input-proxy` tests. | [32-MEDIUM][a2-32]<br> [#11359][i11359] (open), [#11360][i11360] (closed as completed)<br> PRs: [qubes-core-admin-linux#251][pr-qubes-core-admin-linux-251] (open), [qubes-fwupd#12][pr-qubes-fwupd-12] (merged), upstream fwupd [#11575][pr-fwupd-11575] (merged)<br> [Patches][p-frontiers] |
| **Opt-in `split-ssh`, `qvm-convert-pdf`, `qubesimgconverter` and `video-companion`.** Without a filter on SSH-agent opcodes, one compromised client qube of `split-ssh` can wipe or lock the keys of the shared vault agent for every other client, or add its own key. The fix adds a filter that allows only key listing, signing and session binding (`11`, `13`, `session-bind`). The advisory also covers a guard in `qvm-convert-pdf`, file-name handling in `qvm-convert-img`, and hardening of the QubesDB webcam entries in dom0. <br><br>Proof: test suites passed 70/70 with OpenSSH 9.9 and 10.2, 111/111 with `pdf-converter`, 22/22 with GraphicsMagick and 22/22 with `video-companion`. Later, the `split-ssh` filter ran live on bare-metal Qubes OS 4.3.2 with a vault and two client qubes ([proof][proof-split-ssh]). With the stock package one client could remove or lock all keys, add its own key and load a PKCS#11 module in the vault agent, and the filter refused all four. That is hardening: no key was disclosed. The webcam fix `qubes-video-companion#49` also ran in a bare-metal dom0 ([proof][proof-qvc-49]). | [33-MEDIUM-OPTIN][a2-33]<br> [#11393][i11393], [#11394][i11394], [#11396][i11396], [#11397][i11397]<br> Comment on [#1962][i1962]<br> [Patches][p-frontiers] |
| **Whonix 18 and Kicksecure: `onion-grater`, `whonix-firewall`, `tirdad`, `sdwdate`, `qubes-whonix`.** The opt-in `40_bisq` profile gets a `DisableNetwork=1` block and onion isolation, and the Workstation an IPv6 block for non-TCP traffic. A SYN-cookie fix in `tirdad` takes stalled connections from 19/40 to 0/40. Header-only streaming in `sdwdate` brings 797 MiB down to 32 MiB. `replace-ips` gets a symlink and FIFO guard, and `.onion` keys get `0600` permissions. The upstream `anon-gw-anonymizer-config` `3:22.1-1` already has its own `has.bsh` fix for `anon-verify`.<br><br>Proof: real `tor 0.4.9.15` (58/58), an IPv6 suite in `ip netns`, a SYN-cookie test on a booted `6.18.65`, and the event suites of `qubes-core-admin`. | [34-MEDIUM][a2-34], [44-LOW][a2-44]<br> Patches: [frontiers][p-frontiers], [Whonix and Kicksecure][p-s8], [follow-ups of 5 Dec][p-p6-readme] |
| **Whonix 18 and Kicksecure helpers that hold privileges inside one qube, link confirmation, and `bindp`.** All of it stays inside one qube. Fixes in `setup-wizard-dist` (directory mode `0777 -> 1777`), `tb-starter`, `tb-updater`, `tor-control-panel` and `open-link-confirmation`. `bindp` and `msgcollector` have no security impact demonstrated. 14 newly audited repositories, 7 of them clean.<br><br>Proof: offline Debian 13 container suites, a 20-trial `renameat2` race (`14/20 -> 0/20`), the upstream `tb-updater` tests (10/10) and sanitizer builds. Later, the `tor-control-panel` fix ran in a Whonix-Gateway 18 template clone on Qubes OS 4.3.2 nested under KVM ([proof][proof-tcp-7]). The rest was not tested in a running qube. Dual review, round 3: 7/7 PASS. | [51-MEDIUM][a2-51]<br> [Patches][p-e1] (7)<br> [Workaround §19][w-19] |
| **Whonix 18 and Kicksecure: AppArmor confinement of PAM helpers, the `corridor` IPv6 lock, `hardened-kernel`, `scurl-download`, `kloak`, `live-config-dist`.** `apparmor-profile-dist` changes `rUx -> rPx` on 5 PAM helpers of `security-misc`. Also an `ip6tables` lock for the optional `corridor`, `gpgv` verification in `hardened-kernel`, `--proto =https` in `scurl-download`, and 7 build and reliability fixes with no security impact demonstrated. 15 patches across 38 repositories. 23 repositories are clean, counting `apparmor-profile-torbrowser`, whose patch was withdrawn.<br><br>Proof: kernel AppArmor tests, 3 network namespaces, package builds, a 24/24 matrix on a genuine Linux `4.19.122`, and Debian 13 suites. Not tested in a running qube. The `kloak` fix was later tested in a Debian 13.8 KVM guest ([proof][proof-kloak-60]). Dual review, round 3: 15/15 PASS. | [52-MEDIUM][a2-52]<br> [Patches][p-e2] (15) |
| **Third-party VPN qube projects, `mirage-qubes`, `Qubes-VM-hardening` and NixOS (11 community repositories).** Container and network-namespace models showed three leaks. `Rudd-O/qubes-vpn` leaks with IPv6 enabled, plus a `0/3.98M` blackhole race. `tasket/Qubes-vpn-support` leaks in a boot window on an nft-only Debian 13 without `iptables`. `liteqube` has no kill switch in `core-vpn`, plus `blkid` `eval` and `TorSetAP+..`. The advisory also covers frame bounds and wire encoders in `mirage/mirage-qubes`, a symlink escape in `tasket/Qubes-VM-hardening`, and NixOS (`qubes.GetDate` `+nanoseconds`, `127.0.0.1` `sshd`). 10 refuted sub-claims were withdrawn.<br><br>Proof: container and network-namespace models on Fedora and Debian with OpenVPN and kernel WireGuard, an OCaml `-Werror` build, and boot suites on a loopback image. Later, the `mirage-qubes` fix ran on bare-metal Qubes OS 4.3.2 against a peer qube that sent QubesDB, GUI and qrexec frames over Xen vchan, and a `qubes-mirage-firewall` built with it passed a regression run ([proof][proof-mirage-qubes-84]). The other items were not tested in a running qube. Dual review, round 3: 11/11 PASS. | [54-MEDIUM][a2-54]<br> [Patches][p-c2] (11) |
| **Third-party Salt and Ansible formulas and split-`qrexec` tools (14 repositories, 2 of them clean).** The fixes close a symlink escape through a subfolder in `qubes-shared-folders` (`41/400 -> 0/400` in a race against the real `qfsd`). They close a per-repository `qubes.Git` bypass in `unman/shaker` and a 1-key, 4-signer `gpg` quorum bypass in `ben-grande/qusal`. In `Rudd-O/ansible-qubes`, a managed qube can make the controller read a `stderr` stream without a size limit (`336 -> 36 MiB` in the test). `3hhh/qcrypt` sets `chmod 666` on the dom0 backup of a LUKS key. `qubes_ansible` by kushaldas runs root commands from `stdin` after a failed redirect, and `Rudd-O/qubes-pass` masks failure exit codes. Two more fixes stop `qubes-screenshooter` from sending a screenshot unstripped when a helper tool is missing, and make `qubes-keepass` work on Xfce. 9 refuted sub-claims were withdrawn.<br><br>Proof: a kernel `9p` mount in a throwaway virtual machine with a 400-reconnect race, and the real tools (`ansible-core`, Salt, `pass`, `git`, `rpmkeys`, `rsync`). Six fixes later ran end to end on bare-metal Qubes OS 4.3.2: [shared folders][proof-shared-folders], [shaker][proof-shaker], [ansible-qubes][proof-ansible-qubes-23], [qubes-pass][proof-qubes-pass], [screenshooter][proof-screenshooter], [keepass][proof-keepass]. The pull requests for qubes-shared-folders, ansible-qubes and qubes-pass were merged upstream. The other items were not tested in a running qube. Dual review, round 3: 12/12 PASS. | [56-MEDIUM][a2-56]<br> [Patches][p-c3] (12) |
| **Opt-in Mirage firewall and `QubesOS-contrib` packages (14 repositories, 3 of them clean).** In `mirage/qubes-mirage-firewall`: a port-53 bypass with a hand-typed `specialtarget=dns` together with `proto=`, and forwarding between clients. `qubes-app-split-git` listed tags unverified and accepted revoked and expired keys. `qubes-tunnel` gets an `nftables` port for R4.2 and R4.3, and the stock package failed closed on 4.3 with 0 packets leaked. One cosmetic patch was withdrawn.<br><br>Proof: [Trace 51][t51], where 5/5 leaked before the fix and 0/5 after, in a live `tcpdump` run on the booted PVH `qubes_firewall.xen` unikernel. Also the [audit of the Mirage OpenBSD flip][doc-mirage] with 23/23 checks, real `git` and `gpgv`, and `nftables` with OpenVPN and WireGuard in 4 namespaces. Dual review: 10/10 PASS. Upstream: palainp fixed point 1 of [#238][is-qubes-mirage-firewall-238] in [#243][pr-qubes-mirage-firewall-243] and points 1 and 2 of [#239][is-qubes-mirage-firewall-239] in [#244][pr-qubes-mirage-firewall-244]. Both passed our end-to-end tests on bare-metal Qubes OS 4.3.2 ([proof][proof-mirage-243-244]), and we closed our [#242][pr-qubes-mirage-firewall-242] in their favor. | [57-MEDIUM][a2-57]<br> Patches: [contrib and Mirage][p-e3], [`07` and `08` of `full-tcb-20261210/`][p-full-tcb] |
| **Opt-in `split-gpg2` signs with an RSA signing subkey through `PKDECRYPT` (rated MEDIUM since 12 December, while the file name keeps the earlier HIGH).** `split-gpg2` parses the OpenPGP key-usage flags but never enforces them. A client qube can therefore get RSA signatures that pass `gpg --verify` from a signing-only `[S]` subkey through `PKDECRYPT`, without a `PKSIGN` prompt, when automatic acceptance of `PKDECRYPT` requests is enabled. Ed25519 is not affected. This is the same bug class as [QSB-084][qsb-084] and [QSB-124][qsb-124]. The same patch set also holds a clone-safe firewall guard against duplicate IPs on a net qube ([#11365][i11365]), the Whonix `anon-timezone` fix ([#11308][i11308]), clipboard metadata in `qubes-config` and `qui-updater`, and research on `/dev/xen/*` permissions for [#9717][i9717] ([report][doc-9717]).<br><br>Shown live across qubes with `qrexec` and GnuPG 2.4.9, before and after: [Trace 56][t56]. Also [Trace 55][t55] for the duplicate-IP guard, [Trace 54][t54] for the Whonix timezone fix and the clipboard metadata, [Trace 53][t53] (nested Xen) for the `/dev/xen/*` research, and the [compositional census of 238 repositories and 4 properties][census]. Upstream: `P: default`. | [58-HIGH-OPTIN][a2-58] (file name kept)<br> [#11366][i11366] (open)<br> Open PRs: [split-gpg2#43][pr-qubes-app-linux-split-gpg2-43], [core-admin#1011][pr-qubes-core-admin-1011], [addon-whonix#32][pr-qubes-core-admin-addon-whonix-32], [desktop-linux-manager#365][pr-qubes-desktop-linux-manager-365]<br> [Patches][p-full-tcb] |
| **Heads firmware boot media (HIGH for Heads users who boot USB or ISO media).** A crafted boot config on a USB stick or ISO, or a signed ISO that someone renamed to `x$(cmd).iso`, runs shell commands as root inside Heads before it locks the SPI flash and the TPM platform hierarchy. The initramfs of an ISO can overwrite the scripts of Heads through BusyBox `cpio` `../` paths, and Restricted Boot still boots unsigned ISOs. Not Qubes code.<br><br>Proof: the real Heads scripts and the Heads BusyBox 1.36.1 in `bash` and `ash`. 9 or 10 of 12 adversarial cases fail before, and 12 of 12 pass after. 13 real boot entries are unchanged, and 49 of 49 upstream ISO tests pass. Not flashed to a board. The patched firmware was later booted in QEMU with coreboot and a software TPM ([proof][proof-heads-2280]). | [59-HIGH-SIBLING][a2-59]<br> Patches [`01`, `02`][p-eco] |
| **Community Alpine and Gentoo templates, quBSD, qusal, Whonix and Kicksecure, `rust-vmm`, MirageOS.** In the Alpine template, a qube that dom0 policy limits to one git repository can read any repository, rated HIGH for its users. The Alpine builder installs packages over HTTP with signature checks off, rated HIGH at build time. A quBSD jail root could run commands as FreeBSD host root (HIGH). Upstream fixed most of it on 12 December, and our PR [quBSD#14][pr-qubsd-14] now holds only the remaining paste-gate fix ([proof][proof-qubsd-14]). The qusal WireGuard `Endpoint` item is LOW hardening with no security impact shown. It was first rated HIGH, but the VPN qube can already send everything to one endpoint it picks. Refuted: the `gentoo-minimal` fail-open (it fails closed), the `open-link-confirmation` Qubes claim, and key control in `qubes-mirage-ssh-agent`.<br><br>Proof: source-bound tests in containers, network namespaces, Miri and sanitizer harnesses. The Alpine `git-remote-qubes`, builder and input-proxy fixes were since run end to end on bare-metal Qubes OS 4.3.2 ([proof][proof-qports]). The Alpine firewall-role patch was withdrawn. The qusal `Endpoint` fix also ran on a bare-metal Qubes OS 4.3.2 dom0 ([proof][proof-qusal-147]). The `open-link-confirmation` fix itself, for arguments that start with `-`, ran in a Whonix-Workstation 18 template clone on Qubes OS 4.3.2 nested under KVM ([proof][proof-olc-6]). On bare-metal Qubes OS 4.3.2, the `rust-vmm` grant fix later ran between a Xen guest and dom0 ([proof][proof-rust-vmm-1]). A stock `gentoo-minimal` NetVM there forwarded nothing. With the Gentoo fix it forwarded only what the client's firewall allowed, and the tag rollbacks were refused ([proof][proof-gentoo-41]). Upstream: our NAT port fix for the Mirage firewall, [#241][pr-qubes-mirage-firewall-241], was merged on 13 Dec. For `qubes-mirage-dnshole`, the fix by palainp, [#14][pr-qubes-mirage-dnshole-14], passed our bare-metal test ([proof][proof-dnshole-14]), and our [#13][pr-qubes-mirage-dnshole-13] was closed in its favor. We closed our Kicksecure PR [privleap#12][pr-privleap-12] unmerged because a Kicksecure developer already has the same change on their own branch. | [62-HIGH-SIBLING][a2-62]<br> Patches [`27` to `54`][p-eco] |
| **Community dom0 and Windows tools: `qubes-os-helper`, `liteqube`, `arkenoi` QWT-NG (HIGH for `qubes-os-helper` users).** Copying a file or Salt formula from a compromised qube with the community `Gizooyx/qubes-os-helper` dom0 GUI lets that qube write `~/.bashrc` or a root-owned Salt grain in dom0. The core-tor of `arkenoi/liteqube` sends non-DNS UDP outside Tor, and the maintainer's open PR #20 fixes it. The `arkenoi` QWT-NG developer testbed lets its dev qube take over any qube, but it isn't in the user RPM. Refuted: the Mullvad IPv6 failure of `qubes-formulas` on Qubes OS 4.3.2.<br><br>Proof: the real code of the projects with a fake `qvm-run` and GNU tar 1.35, where 18 of 18 bypass tests pass with v2. Also a network-namespace `tcpdump` model, where 5 of 5 UDP packets leaked before and 0 with PR #20, the real `qrexec` policy parser, and `Xvfb`. Later, the fixes for qubes-os-helper, the QWT-NG testbed and qubes-dispvm-fetch ran on bare-metal Qubes OS 4.3.2. Their proofs: [qubes-os-helper][proof-os-helper-2], [testbed][proof-idd-11], [dispvm-fetch][proof-dispvm-fetch-2]. The liteqube and Windows handler items had no live run. | [64-HIGH-COMMUNITY][a2-64]<br> Issue [qubes-os-helper#1][is-qubes-os-helper-1] and PR [#2][pr-qubes-os-helper-2] (open)<br> Patches [`05` to `12`][p-final] |
| **Xen tools availability (MEDIUM, outside the bulletin bar under the Qubes policy on denial of service).** Any qube can stall the C `xenstored` for every qube for about 30 s per transaction, and can fill the root file system of dom0 with console log output in about 30 minutes. A missing `pad` field breaks `xenstored` live update on upstream Xen 4.22 and later (not Qubes 4.3). The `oxenstored` open-transaction claim is refuted under the default configuration.<br><br>Proof: a harness that links the real `xenstored` sources (30,185 ms to 65 ms per commit), and a real `xenconsoled` `-Werror` ASan/UBSan build (10 of 10 checks). No live dom0 run. | [60-MEDIUM][a2-60]<br> Patches [`03` to `11`][p-eco] |
| **Qubes core and dom0 tools (MEDIUM at most).** A compromised clock qube (`sys-net` by default) can stall `qubes.GetDate`. Enough stalled calls could use up the 1,024-page grant pool of dom0, after which qubes can't start. The live tests showed the stalled calls, not the exhaustion. Also a backup restore that reports a truncated restore as clean, USB device names shown as markup, two `main`-only regressions, and an Anti Evil Maid label path traversal. Refuted: the SecureDrop key and USB-path claim, and the CI breakage blamed on `qubes-core-admin-addon-whonix#32`.<br><br>Proof: unit and container tests on current upstream, and read-only checks on the lab dom0. Later, four of its fixes ran live on bare-metal Qubes OS 4.3.2 in [Trace 66][t66]: two for the `qubes.GetDate` stall and the grant pool, one for the backup check and one for the device names. The two `main`-only regressions also ran on bare metal, and the Anti Evil Maid fix in a Fedora 41 virtual machine with a software TPM 2.0. Their proofs: [usb-proxy][proof-usbproxy-65], [core-admin][proof-1017], [Anti Evil Maid][proof-aem-49]. | [61-MEDIUM][a2-61]<br> Patches [`12` to `26`][p-eco]<br> [PR queue][p-eco-queue] |
| **Supply chain of the Qubes ISO builder and of `qvm-create-windows-qube` (MEDIUM).** `qubes-builderv2` caches the templates it puts on a Qubes ISO with `dnf download`, which never checks RPM signatures, and the installer then installs them with `--nogpgcheck`. `qvm-create-windows-qube` checks the signature of its 2019 root commit, then copies the unverified tip into dom0 `/usr/bin`. The ISO issue affects those who build Qubes ISOs. The `qvm-create-windows-qube` issue affects users who run its installer in dom0.<br><br>Proof: `make iso-templates-cache` in Fedora 41 and 44 containers, where unsigned, tampered, wrong-key and Fedora-signed RPMs are rejected only with v2, and real signed templates are accepted. Also a harness that runs the real `install.sh` with real `git` and `gpg`. Later, in a bare-metal Qubes OS 4.3.2 dom0, the stock `install.sh` put a tampered tip into dom0 and the fixed one refused it ([proof][proof-qvm-create-102]). | [63-MEDIUM][a2-63]<br> [#11391][i11391] (closed as completed), [#11392][i11392] (open)<br> fepitre's [qubes-builderv2#275][pr-qubes-builderv2-275] (merged on 16 Dec 2026) replaced our [#273][pr-qubes-builderv2-273]<br> Open PR: [qvm-create-windows-qube#102][pr-qvm-create-windows-qube-102]<br> Patches [`01`, `02`][p-final] |
| **Whonix installer on Windows, and Kicksecure, GRUB, TrenchBoot, TrouSerS and C QA checks (MEDIUM at most).** The elevated Whonix installer for Windows runs a `VBoxManage.exe` or `cmd.exe` planted in its working directory or in its own directory, usually the user's Downloads folder. A later live test on Windows 11 showed that its recursive `where /r C:\` search never runs a planted file. A standard user can't write into another user's Downloads folder, so this is not a cross-user privilege escalation on a default system. The upstream issue is now tagged `[bug:low]`. Kicksecure `tor-control-panel` writes a torrc that failed validation, and `systemcheck` keeps stale sudo rules (both LOW, inside one qube). The GRUB Multiboot ELF, TrouSerS `system.data` and TrenchBoot bugs are downgraded to LOW. Refuted: the `derivative-maker` security claim.<br><br>Proof: `lazbuild` Win64 and Linux builds, the real validator and `unicode-show`, sudoers checks in a container, and ASan harnesses with the real Qubes R4.3.2 `xen.gz`. The installer fix was then run end to end on Windows 11 with VirtualBox ([proof][proof-whonix-5]). Later, the `tor-control-panel` and `systemcheck` fixes ran in Whonix 18 template clones on Qubes OS 4.3.2 nested under KVM ([tor-control-panel][proof-tcp-7], [systemcheck][proof-systemcheck-8]). The Multiboot ELF fix booted in QEMU/KVM, for GNU GRUB under BIOS and OVMF and for both TrenchBoot branches under BIOS ([TrenchBoot proof][proof-tb-grub-49]). The same mailed series has a second GNU GRUB fix, for the allocation checks of the Xen command line. It booted in PVH and PV qubes on bare-metal Qubes OS 4.3.2 with an injected allocation failure. Both GNU GRUB runs are in one [proof][proof-grub]. No DRTM launch and no TPM 1.2 Anti Evil Maid boot was run. | [65-MEDIUM][a2-65], whose Windows item the [live test][proof-whonix-5] superseded<br> Issue [Whonix-Installer#4][is-whonix-installer-4] and PR [#5][pr-whonix-installer-5] (open)<br> Patches [`13` to `23`][p-final] |
| **Desktop GUI, window managers, notifications, PipeWire and `rpm-oxide`.** In `qubes-manager`, saving any unrelated change in Qube Settings, Firewall tab, could silently grant an expired temporary full-network-access rule again, or widen `/0` and temporary `drop` rules into `accept`. This firewall fail-open is triggered by the administrator and rated MEDIUM. dom0 dialogs also rendered text supplied by a qube as rich text. Plus fixes for `xfwm4`, `i3` and `awesome`, a panic of the notification agent, PipeWire, and a memory leak in `rpm-oxide`.<br><br>Proof: live [Trace 38][t38], 77/77 PyQt6 tests, real `Xorg 21.1.23`, `xfwm4` and `qubes-guid`, `i3 4.25.1` under ASan, and Valgrind. | [35-LOW][a2-35]<br> [36-LOW][a2-36], [#11395][i11395] (open)<br> [43-LOW][a2-43]<br> Patches: [frontiers][p-frontiers], [dom0 window managers and GUI][p-s4] |
| **Qubes helper tools: `usb-proxy`, the file unpacker, `qrexec` policy, U2F, Split-GPG2, `rpm-oxide`, the input proxy.** Three bugs have a real but low effect. First, `usb-import`, which runs in the receiving qube on every `qvm-usb attach`, can report success when the device never attached. Also the two-argument form of `qubes.USBDetach` can exit 0 without detaching, while the standard `qvm-usb detach` is not affected. Second, the file unpacker used by `qvm-copy` and by dom0 updates leaks up to 16 KiB of memory for every new directory an untrusted sender creates, until the transfer ends. Third, a `default_dispvm` that points at a missing or non-disposable template made `qrexec` policy evaluation crash `ask` prompts or resolve `@dispvm` to that qube, which `qubesd` then refused. The other fixes have no security impact demonstrated.<br><br>Proof: sanitizer builds and libFuzzer (about 19.3M logged executions), `pytest` and `cargo test`. Dual review completed. | [50-LOW][a2-50]<br> [Patches][p-p5] (15 files)<br> [Workaround §18.7][w-187] |
| **Source fixes for the earlier linked issues.** A drop rule for `iifgroup 1` in custom VPN qubes (`#11320`). Tag and feature filtering in paranoid restore, and duplicate-IP guards (`#11317`, closed). The `../` traversal in app icons (`#11324`, closed). QEMU memory-safety fixes (`#11326`, closed). Xen ring -1 and the C `xenstored` (`#11327`, closed): its `11327-01` grant-unmap fix is upstream as XSA-543 / [QSB-126][qsb-126] in Xen `4.19.6-7`, which carries no other `11327-*` fix. Other Xen advisories describe the same defects as more of these patches: XSA-542 as `11327-06`, XSA-548 as `11327-04`, XSA-550 as `11327-03` and, in part, XSA-551 as `11327-05` ([mapping][xen-mapping]). XSA-552 of 15 December fixes the race that `11327-02` fixes ([retracted 00c][ar-00c]). Linux `netfront`, `blkfront` and `usbip` (`#11329`, closed). Memory safety in the GUI, audio, `qrexec` and local `/dev/xen/*` code (`#11330`, `#11331`). The closed [#11323][ar-19] remains visibly retracted.<br><br>Proof: the live post-fix [Traces 28 to 35][traces] on Qubes 4.3.2, `-Werror` builds, and ASan, UBSan and MSan suites. | [Source bugs that remain][adv-remain]<br> [Advisory index][advisories]<br> [Issue and PR tracker][triage]<br> Patches (82): [core Python][p-core-python], [userspace C][p-userspace-c], [Linux kernel][p-linux], [Xen and QEMU][p-xen-qemu] |
| **Opt-in RemoteVM and `@dispvm` policy bugs.** One item is a security problem. Where one relay qube serves several RemoteVMs, a qube can send a call to another RemoteVM than the one the user picked or the one `target=` names. The policy of the other system still applies. Live checks on 13 Dec settled the rest. Three items are real bugs with no security impact shown: dom0 services see the relay qube as the caller, `@dispvm:` source rules never match, and two `@dispvm` deny rules mismatch. The mid-restore claim was refuted live. The last item is intended behavior: when a qube uses an interface qube other than dom0, that interface qube is asked about every target the `ask` rule allows, including a `vault` managed by dom0. The maintainer closed [#11367][i11367] as intended. The prompt should list every target the policy allows, so write a narrower rule such as `<service> * @tag:guivm-sys-gui @tag:guivm-sys-gui ask`.<br><br>Proof: the [live verdicts of 13 Dec][proof-adv20], and a live run of the fix for the misrouted call with the official package, the fix, and the official package again ([proof][proof-remotevm]). Also [Trace 59][t59] on bare-metal Qubes OS 4.3.2 for the prompt scope, `422` `pytest` tests and a 936-case fuzzer of policy invariants. The older combined `h02` policy patch for `main` and `r43` ([patch notes][p-core-python]) is superseded. Its part for `@dispvm:` source rules is withdrawn, because the maintainers decided in `qubes-issues#11017` to warn about such rules instead, and its interface-qube filtering part changes intended behavior. | [20-MEDIUM-OPTIN][a2-20]<br> [#11367][i11367] (closed as not planned)<br> PR [qubes-core-qrexec#263][pr-qubes-core-qrexec-263] (open, changes requested), for the misrouted call<br> PR [qubes-core-qrexec#260][pr-qubes-core-qrexec-260] for the prompt scope (closed after the maintainer's answer) |

The results cover the repositories, versions and tests of these passes: the 204-repository mirror, the 34 community repositories and the TCB source trees. They do not rule out other bugs in the `~20M+` lines of upstream Linux, Xen and QEMU C code.

### Bare-metal runs and community audits (11 December 2026)

The bare-metal runs used Qubes OS 4.3.2 ([Traces 57 to 65][traces]). The host had Xen 4.19.6-7 with the Intel VT-d IOMMU active, and the GUI and audio daemons 4.3.20. The patches are in [`baremetal-and-community-20261211/`][p-baremetal] and [`ecosystem-xenstored-20261211/`][p-eco]. The [submission manifest][manifest] has the final verdicts and every ready patch by repository.

| Report | Scope, key findings and evidence |
|---|---|
| [Bare-metal verification, Xen 4.19.6][doc-baremetal] | A ledger of 15 items, from bare-metal runs on Xen `4.19.6-7` with Intel VT-d to source-level re-checks. It covers the microphone detach of `#11368` ([Trace 57][t57]) and a hardened stubdomain rootfs booted with a physical xHCI controller passed through ([Trace 58][t58]). It also covers the GUI daemon on the real Xorg display and the prompt scope of `#11367`, closed as intended behavior ([Trace 59][t59]), QWT `xencrsh` v2 and Linux `6.18.66` USB/IP. A line-by-line source review of the 54 weak-evidence repositories found no security defect ([inventory][weak-54]). Patches: [`baremetal-and-community-20261211/`][p-baremetal]. |
| [`qubes-core-wg` WireGuard gateway][doc-core-wg] | The community project `qubes-core-wg` by James333666999 (`0.1.0-alpha` at `bbcbd6f`). A `DNS =` line in a `.conf` file injects nftables rules: 24/36 cleartext packets in the network-namespace lab, and a refusal instead of a rule load on bare metal after the fix. Also a DNS `conntrack` flush, validation of the config tar, and state fixes. On bare metal neither the unpatched nor the patched gateway was seen sending an IPv6 frame or a non-WireGuard IPv4 frame on its uplink. In [Trace 63][t63], a run of the patched image that logged the source MAC of every frame, the gateway sent 1 ARP request and 11 WireGuard frames, and all 8 IPv6 frames came from the upstream qube. Evidence: [Trace 60][t60] and [Trace 63][t63] on bare metal, 48/48 tests, and the [patch][p-core-wg]. Upstream: our PR [qubes-core-wg#2][pr-qubes-core-wg-2] is merged, and the issue [qubes-core-wg#1][is-qubes-core-wg-1] is closed as completed (checked 15 December). |
| [Devuan 6 OpenRC template][doc-devuan] | The community Devuan 6 (`excalibur`) OpenRC template, `waterfish/allinone` `0.0.1` to `R4.3-0.0.7` and `devuan-qports`. The provenance check found no backdoor in the 28 tarballs, 151 `.deb`s and 12,587 files of the template RPM that it examined. Found: unlocked `root` and `user` passwords, `/rw` mounted without `nodev`, frozen packages, and defects in the OpenRC hooks. An upstream `qubes-iptables` IPv6 check was withdrawn from the Devuan-only bugs. When `qubes-network` starts or restarts while `qubes-firewall` isn't running, the stock packages turn on forwarding and 5 of 5 blocked packets leaked. The patched ones refuse, and 0 of 5 leaked. A clean stop of `qubes-firewall` leaks 5 of 5 with and without the patch, as on upstream Linux templates. The test stopped the daemon by hand each time, so this shows a fail-open state, not a way for a qube to cause it. The boot race was not reproduced on real Xen. Evidence: [Trace 62][t62] and [Trace 64][t64] on bare metal, a [same-build retest][proof-devuan-mail], patches `05` and `06`, and the hardening script `07` ([folder][p-baremetal]). |
| [Forum "Audio qube" guide][doc-audio] | The Qubes Forum "Audio qube" guide (topic 20685), the official Salt `qvm.sys-audio` and `qusal`. The audit confirms that the per-qube rules of the first post are sound, closes an event metadata leak to `@adminvm` (`* -> +`), and supplies the policy file `30-sys-audio.policy`. It also avoids a probe bug in `qvm_start_daemon.py`, and documents how the guide interacts with the microphone-detach bug (`#11368`) and the tag bug of [Advisory 49][a2-49]. Evidence: a `pytest` suite with the real R4.3 policy code, and the QubesDB check in [Trace 59][t59]. |
| [Mirage firewall, OpenBSD flip][doc-mirage] | The OpenBSD flip of the Mirage firewall (`#239`) and `shared-memory-ring` (`#45`), checked with `v2_full` on bare-metal Xen `4.19.6-7`, with 0.000 s idle CPU. The `pf` rules were checked on real OpenBSD 7.6 in QEMU/KVM. Evidence: [Trace 61][t61], where a Linux HVM was the gateway and `v2_full` also stopped the allowed traffic of the unresolvable-name case. Also a real OpenBSD 7.6 HVM behind `v2_full` in [Trace 65][t65]. There none of the 5 packets to the blocked name reached OpenBSD, and all 3 to the allowed name passed. Trace 65 used a name that resolves and ran only the patched firewall. Patches: [`07` and `08` of `full-tcb-20261210/`][p-full-tcb]. |

### Final completion wave and live check of open PRs (12 December 2026)

On bare-metal Qubes OS 4.3.2, all six open upstream Qubes PRs fixed the problems seen in the stock builds on the tested paths ([Trace 66][t66]). The PRs are [qubes-desktop-linux-manager#366][pr-qubes-desktop-linux-manager-366] (device-name markup, with [before and after screenshots][shots-366]), [qubes-core-agent-linux#710][pr-qubes-core-agent-linux-710] and [#711][pr-qubes-core-agent-linux-711], [qubes-core-admin#1016][pr-qubes-core-admin-1016], [qubes-core-admin-linux#253][pr-qubes-core-admin-linux-253] and [qubes-core-admin-client#545][pr-qubes-core-admin-client-545]. The change of `#545` was hand-ported to 4.3.36 for the test. Package freshness was not checked in that run.

The last hostile review round produced Advisories [63][a2-63] to [65][a2-65] and 24 patches in [`patches/verified/final-completion-20261212/`][p-final]. Refuted: the `Whonix/derivative-maker` security claim, and the Mullvad IPv6 failure of `Gizooyx/qubes-formulas` on Qubes OS 4.3.2. A duplicate `arkenoi/liteqube` report was already fixed in the open PR #20. GRUB, TrenchBoot and TrouSerS are all LOW. Two bugs have no security impact: the comment-parsing bug in `openqa-tests-qubesos` and the redirect crash in `qubes-infrastructure-mirrors`. The openQA trigger-API report, [75-LOW][a2-75], is a separate finding. The `arkenoi` QWT-NG testbed bugs are not in the user RPM.

### Upstream `qubes-secpack` QSB-precedent mapping

The Qubes Security Team has published 132 bulletins ([QSB-001 to QSB-132][qsb-all], checked 18 December 2026). QSB-128, QSB-127 and QSB-132 cover issues that this audit reported. QSB-129 fixes two bugs described here. QSB-126 adds the same check as the `11327-01` patch, and QSB-131 fixes the race of the `11327-02` patch. QSB-130 fixes the two Xen bugs that [80-HIGH-UPSTREAM][a2-80] and [81-HIGH-UPSTREAM][a2-81] describe.

Several folder `02` reports have Qubes bulletin precedents. Precedent alone does not meet the folder `01` requirements listed in section 2. Qubes itself also publishes bulletins from source analysis: QSB-115 and QSB-088 say "privilege escalation and information leaks cannot be ruled out". It publishes them for optional tools too: Split GPG, split-gpg2 and the CTAP proxy in QSB-071, QSB-084, QSB-124 and QSB-120. So "folder `02`" here means "not placed in folder `01` by this repository", not "Qubes would not issue a bulletin".

Mere denial of service is not counted either. The [XSA tracker][xsa-tracker] of Qubes says "we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS", and it marks XSA-463 "No". That is why the Xen IO-APIC crash in [Advisory 45][a2-45] stays in folder `02` although upstream Xen would rate it high.

One item moved to folder `01` on 8 December 2026: the title-bar issue, now [08-MEDIUM][a1-08]. It moved after live Trace 42 (the installed 4.3.18, and the signed 4.3.20 binary run from a temporary directory) and after two placement reviews that both said "promote, MEDIUM". Its closest bulletins are [QSB-073][qsb-073] and [QSB-072][qsb-072] / [QSB-128][qsb-128]. QSB-073 says "hiding some sides is possible" on Xfce, which is the same kind of effect. In QSB-072 and QSB-128 a window has no frame in its own color at all, which is more than this issue. `qubes-gui-daemon` 4.3.20, the QSB-128 update, does not fix it.

<details>
<summary>Six items kept in folder 02: their closest official Qubes bulletins, and what is still missing for folder 01</summary>

| Item kept in folder `02` | Closest official Qubes bulletins, and what is still missing for folder `01` |
|---|---|
| Xen interrupt binding without bounds checks, reachable from a compromised device-model stubdomain ([Advisory 37][a2-37]), and an MSI-X table use-after-free race (`0013`, [Advisory 45][a2-45]) | Closest: [QSB-115][qsb-115] (XSA-491) and [QSB-088][qsb-088] (XSA-428), hypervisor bugs reachable from a malicious stubdomain; [QSB-075][qsb-075] (XSA-395) and [QSB-103][qsb-103] (XSA-458), interrupts of devices passed through to `sys-net`/`sys-usb`.<br><br> Missing: for Advisory 37, a run on a live Qubes dom0. Its booted proof ran on `xen.git` `staging` in QEMU with Intel VT-d ([Trace 48][t48]), and it needs a compromised stubdomain. For `0013`, a run on bare metal and any effect beyond a crash. On 15 December it crashed the shipped Xen of Qubes OS 4.3.2 nested under KVM with an emulated IOMMU, from the default `sys-net` and `sys-usb` ([proof][proof-msix-race]). The Xen security process comes first. |
| Bugs in the kernel of `sys-usb` that a `qvm-usb` client can reach: the `usbip-host` use-after-free ([Advisory 39][a2-39]) and the USB/IP DMA flags (`0001` to `0003`, [Advisory 48][a2-48]) | Closest: [QSB-042][qsb-042] (XSA-270) and [QSB-092][qsb-092] (XSA-432), a qube attacking the kernel of the qube that gives it network; [QSB-064][qsb-064] (XSA-365), the same for `blkback`.<br><br> Missing: a run in a live Qubes `sys-usb`. The use-after-free was reproduced with KASAN only in two KVM guests with emulated USB, and the DMA flags only in source-bound sanitizer tests. No physical USB hardware was used, and the IOMMU keeps the DMA bugs inside `sys-usb`. |
| Opt-in `qubes-app-yubikey` login bypass with an empty or malformed key file ([Advisory 41][a2-41]) | Closest: [QSB-111][qsb-111], the `xfce4-screensaver` login bypass, which Qubes put in scope although it needs keyboard access.<br><br> Missing: an opt-in package plus a broken key file; tested with `pamtester`, not on a live dom0 lock screen. |
| Opt-in Qubes Windows Tools and Windows PV drivers ([Advisory 40][a2-40]) | Closest: [QSB-091][qsb-091] (possibly compromised Windows PV driver builds shipped with QWT); [QSB-078][qsb-078] (XSA-396) and [QSB-082][qsb-082] (XSA-403/405), a backend keeping or reading the memory of a frontend; [QSB-119][qsb-119], code execution through `qvm-open-in-vm`.<br><br> Missing: opt-in. The Win64 binaries ran under Wine 10.0 ([Trace 49][t49]), and the pull requests for the Qubes Windows Tools bugs later ran in a live Windows 11 qube. The Windows PV driver items had sanitizer tests only. |
| Split-GPG trust change ([Advisory 07][a2-07]) and opt-in `split-ssh` agent commands ([Advisory 33][a2-33]) | Closest: [QSB-071][qsb-071] and [QSB-084][qsb-084] (Split GPG: option filter bypass, `trustdb` corruption and `gpg-agent` commands from a client), [QSB-124][qsb-124] (split-gpg2 filter bypass), [QSB-120][qsb-120] (CTAP proxy request types).<br><br> Missing: 07 needs a non-default `qubes.Gpg` policy and the key of the attacker already in the vault. Its trust change was later shown live on bare-metal Qubes OS 4.3.2, in throwaway qubes with such a policy ([proof][proof-split-gpg]), and was filed as [#11398][i11398]. `split-ssh` is opt-in. Its agent-command bug was later shown live too ([proof][proof-split-ssh]). |
| Preloaded disposables keeping an old firewall ([Advisory 01][a2-01], [Advisory 49][a2-49]) | Closest: [QSB-047][qsb-047], disposables with more network access than the user configured.<br><br> Missing: both placement reviews after live [Trace 41][t41] voted to keep it in folder `02` ([review 1](verification/verified-patches/post-saturation/reviews/fable-5-2-p6-2-preload-placement-review.md), [review 2](verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p6-2-preload-placement-review.md)). Stock `qubes-core-dom0` 4.3.53 already discards waiting preloads when the `netvm` of the template changes: that is the upstream fix for `QubesOS/qubes-issues#10525`, shipped as an ordinary update in 4.3.40 without a bulletin. The `11319` fix of this project on its own already makes a temporary rule expire on a waiting (paused) preload. After you tighten the rules in dom0, the 1 (or 2) waiting disposables keep the old rules until they are used, so the gap closes by itself. It is not a standing default gap that a qube can use at will, as in QSB-047. |

</details>

The [folder 02 bulletin table][a2-index-bulletins] covers more reports. Its Split-GPG row was written before the live run of 12 December.

### Did the tests show control of the instruction pointer after patching?

No. In the recorded runs with the verified patches applied, no single bug and no tested multi-step chain took control of the next-instruction pointer of the CPU (`PC` / `RIP`) across a qube boundary. All 31/31 suites pass with `PC_CONTROLLED = 0`.

[Trace 46][t46] and [Trace 47][t47] of 9 and 10 December covered only the 73 advisories available then. The suite uses standalone C and Python harnesses, multi-hop chain simulations of `1` to `8` hops, and static ELF/DWARF disassembly on the build host. No new live Qubes exploit was run for it, and the [full proof ledger][pc-ledger] has the details.

Before patching, 69 of those 73 advisories showed no cross-boundary `PC` control on the tested paths and chains. Five pre-fix paths, in four advisories, showed or modeled cross-boundary writes or program launches:

| Advisory | Pre-fix path, and how far it was tested |
|---|---|
| [00a-HIGH][a1-00a] | The freed Xen `ioreq` page of rank 1: shown live with root in `sys-usb-dm` given by the lab, and with lab-assisted dom0 execution. No unassisted guest-to-dom0 chain was shown, and the step to a Xen `vcpu` timer callback is modeled only. |
| [00c-CRITICAL][ar-00c], retracted | The Xen grant unmap that XSA-543 fixed: a modeled stale writable mapping across domains, not tested live here. |
| [40-MEDIUM-OPTIN][a2-40], opt-in | Two chains in Qubes Windows Tools and the Windows PV drivers, run in Linux harnesses. The steps of the QWT chain were later shown one at a time in a live Windows 11 qube, not as a chain. |
| [53-HIGH-OPTIN][a2-53], build hosts only | Host `git` on `qubes-builderv2` build hosts. It needs an already compromised fetch cage and the manual `qb package diff` command. |

<details>
<summary>The five pre-fix paths in detail, and why the other tested bugs and chains gave no cross-boundary control</summary>

**1. HVM, stubdomain, Xen: the freed `ioreq` page of `#11325`** ([00a-HIGH][a1-00a]). Before the fix, if an HVM stubdomain is compromised, the HVM keeps writable access to a freed host RAM page ([Trace 23][t23], lab-assisted dom0 execution; unassisted chain not shown). [Proof 19][pc-proof-19] models it as also reaching a Xen `vcpu` timer callback before the fix; that was not tested on a live hypervisor. After the fix: `PROBE_MAPPED = 0` live ([Trace 33][t33]). The [`11325` Xen patch][p-11325] closes `#11325` against any compromised stubdomain (`PC_CONTROLLED = 0`), and the QEMU fixes remove the modeled first-stage device bugs.

**2. HVM or PVH, the Xen grant unmap of `#11327-01`, reuse of the grantor's page** ([00c-CRITICAL][ar-00c], retracted; XSA-543 / [QSB-126][qsb-126]). Before the fix, a modeled 3-step chain lets a guest keep a stale writable mapping to a page of another domain ([Proof 21][pc-proof-21]; not live-tested here; QSB-126 notes other qubes including dom0 can be attacked). After the fix, the mismatched unmap is rejected with `GNTST_general_error` (`PC_CONTROLLED = 0`; fixed upstream in `xen-4.19.6-7`).

**3. Client qube, QWT `OpenURL`/`OpenInVM`, pipe DACL, `SYSTEM`** ([40-MEDIUM-OPTIN][a2-40]). Opt-in Windows qubes only, in a Linux UTF-16 mock harness. The two steps were later shown one at a time in a live Windows 11 qube, not as a chain, and the row of Advisory 40 links those runs. Before the fixes, `OpenURL`/`OpenInVM` (`F2`/`F8`) passes executables and scripts to `ShellExecuteExW`, and the permissive named pipe of `F1` escalates that user process to `SYSTEM` ([Proof 24][pc-proof-24]). Both fixes are needed. The `F1` pipe DACL blocks escalation to `SYSTEM` (`ERROR_ACCESS_DENIED`), while user-level launch remains until the `F2`/`F8` scheme and extension filter is also applied (0/9 launches with both).

**4. Storage or net backend, the Windows `PV-F2` grant revoke, page reuse** ([40-MEDIUM-OPTIN][a2-40]). The single step in `gnttab.c` has 0 indirect branches. But in a 2-step chain `Attempt == 101` falsely returns `STATUS_SUCCESS`, so Windows frees a page while an untrusted backend keeps writable grant access ([Proof 21][pc-proof-21]). After the fix, `pvdrivers-xenbus.patch` returns `STATUS_UNSUCCESSFUL` (`0xC0000001`), so unrevoked pages stay quarantined (`PC_CONTROLLED = 0`; `xenvbd` also needs the upstream `4c4192bc`/`21196dd5`).

**5. Untrusted Git repository, fetch cage, `git` on the build host** ([53-HIGH-OPTIN][a2-53]). Developer and CI build hosts that run `qubes-builderv2` only, outside the dom0 and guest runtime of Qubes R4.3. Host `git` on the `.git/` from the fetch cage ran `.git/config` helpers. Only the manual `qb package diff` command runs them, not `get_version()` or `get_source_commit_hash()` ([retest of 12 December][proof-host-git]). It needs an already compromised fetch cage, so it was not sent upstream ([Proof 26][pc-proof-26]). It is closed by two independent guards: `.git/config` key allowlisting, and `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never` (0 hits).

Three callback hits in unit harnesses stay inside one domain or are blocked on Qubes R4.3: QEMU callbacks inside `<qube>-dm` without a Stage-2 Xen bug, the local in-qube PipeWire teardown, and a standalone upstream `xenstored` soft-reset that Qubes R4.3 blocks through `XS_FLAG_PRIV` and `libxl` patches. In Advisory 40, the QWT `F3` `fwprintf` `%n` is modeled on Linux after the default `%n` disablement of the Windows UCRT, while `F4` to `F7`, `F9`, `PV-F5`, `PV-F7` and `PV-F8` were not modeled in C harnesses.

Disassembly shows 0 dynamic indirect calls in the `.text` of `qrexec-daemon` (`4,919` instructions), and 0 dynamic indirect calls or jumps across 9 entire Linux 6.18 kernel modules (`xen-blkback`, `xen-netfront`, `xen-blkfront`, `vhci-hcd`, `usbip-host`, `xen-gntalloc`, `xen-gntdev`, `xen-privcmd`, `xen-scsiback`).

Slab-reclaim checks for the kernel bug of `#11315` ([Proof 20][pc-proof-20]). Across 12 compiled `.ko` modules and `events_base.o`, 0 of 44 `kmalloc-1k` structs place a function pointer or `refcount_t` at `+960`/`+964`. The main kernel image `vmlinux` was not scanned, and an object with a plain integer counter at `+960` would change the result. The Linux 6.18 `refcount_sub_and_test()` saturates underflows to `0xc0000000` without freeing, and upper-word increments wrap out of kernel `.text`.

Chain boundaries in userspace, restore, USB and Whonix ([Proofs 22 to 27][pc-ledger]). Even with exact target addresses supplied, the tested dom0 daemons showed 0 `PC` control (the live trace of `#11322` used `qubesdb-write`; the normal writer `qubesd` was not captured). The `#11317 + #11324` restore-icon chain forces a `.png` destination suffix and writes Pillow PNG data. The Wyng downgrade plus the `qmeta.tgz` symlink exfiltrates files through a fixed `notes.txt` without dom0 `PC` control. The `sys-usb` chains stop at the IOMMU tables and `qrexec-daemon`. Root in `anon-whonix` (`51`/`52-MEDIUM`) did not hijack `sys-whonix` through the Python `onion-grater`/`sdwdate` or `sclockadj.c`.

12 obscure mechanisms (`M1` to `M12`) checked ([ledger §2][pc-ledger-m]). They cover saved-`RBP` stack pivots, `%n` format strings, Full-RELRO `.got` writes, glibc hooks/Safe-Linking/`_IO_vtable_check`, SLUB freeptr/wrap, DWARF callbacks, IOMMU DMA, `PTR_MANGLE`/signals, negative `movslq` indices, `LD_PRELOAD`/`BASH_ENV`/`AT_SECURE`, YAML/Jinja2/XXE/GraphicsMagick delegates, `.bashrc`/`/proc/self/mem` symlinks, and Xen `x86_emulate` W^X stubs.

</details>

Run all 31 suites as a normal user, not root, from any Linux clone:
```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/run_all_pc_proofs.py
```

## 3. Indexes, patch safety, and lab verification status

| Page | What it holds |
|---|---|
| [Xen per-file audit](docs/audits/xen-per-file-2026-12.md) | Coverage, verification and findings status as of 22 December 2026. |
| [Qubes OS per-file audit](docs/audits/qubes-per-file-2026-12.md) | Coverage, harness results and pending checks as of 23 December 2026. |
| Audit reports of waves [18](docs/audits/qubes-wave18-tcb-2026-12-29.md), [19](docs/audits/qubes-wave19-compositional-2026-12-29.md) and [20](docs/audits/qubes-wave20-full-tcb-sweep-2026-12-29.md) | The 69 verified bugs of 29 December 2026, each linked to its defensive patch bundle where one exists. The [29 and 30 December entry](#29-and-30-december-2026) lists the nine bundles. |
| [Audit report of wave 21](docs/audits/qubes-wave21-tcb-2026-12-30.md) | The 38 verified defensive bugs of 30 December 2026, each linked to its defensive patch bundle where one exists. The [29 and 30 December entry](#29-and-30-december-2026) lists the six bundles. |
| [Audit report of wave 22](docs/audits/qubes-wave22-tcb-2026-12-30.md) | The 53 defensive bugs and the 4-byte Windows Tools stack leak of 30 December 2026, each linked to its defensive patch bundle where one exists. The [29 and 30 December entry](#29-and-30-december-2026) lists the four bundles. |
| [Audit report of wave 23](docs/audits/qubes-wave23-tcb-2026-12-30.md) | The 62 defensive bugs of 30 December 2026, each linked to its defensive patch bundle where one exists. The [29 and 30 December entry](#29-and-30-december-2026) lists the four bundles. |
| [Submissions][submissions] | Every issue and pull request this audit opened, by state, refreshed from GitHub by a [script][refresh-script]. The pull requests to `QubesOS/*` are PGP-signed. Patches mailed to mailing lists are in the [submission manifest][manifest]. |
| [Upstream status of the security findings][upstream-status] | Where each confirmed security finding stands upstream, highest priority first: fixed, merged, under review, answered without a fix, waiting for a reaction, or not reported yet. Checked on 19 December 2026. |
| [Verified patch suite][patches] | The 405 patch files of 10 December: 82 replacement, 20 frontier, 133 full-saturation, 94 post-saturation and Pass-2, 76 expansion and community. Later bundles and upstream `.diff` files sit beside them. |
| [Withdrawn patches][withdrawn] | The 18 historical patch bundles withdrawn on 2 December 2026, and why each is unsafe. Do not apply them. |
| [Self-checks and workarounds][workarounds] | How to check your own system, apply a tested workaround where one exists, and verify the result. |
| [Advisory index][advisories] | 9 active reports in folder `01`, 87 in folder `02`, 3 in folder `03` and 11 in folder `04`, and 7 retracted (counted 18 Dec 2026). |
| [Traces][traces] | The recorded console output behind the findings: live and upstream traces 01 to 66 as `.txt` files, 45 of them also as `.cast` recordings. |
| [Reproducers][reproducers] | Minimal test harnesses that are not weaponized. One of them panics a throwaway net qube on purpose, so read its safety notice first. |
| [Instruction-pointer proofs][pc-ledger] | Cross-boundary `PC`/`RIP` proofs (31/31 PASS), with the [runnable proof suite][pc-suite]. |
| [Issue and PR tracker for maintainers][triage] | Its newest count, of 14 Dec through the GitHub API: 134 `QubesOS/*` PRs (8 merged, 11 closed without merge) and 77 `qubes-issues` issues (62 open). Both counts include the items of a separate performance session. |
| [Expansion ledger][led-expansion] | Patch reviews for the 204 repositories and the 34 community repositories. |
| [Saturation ledgers][led-saturation] | Patch reviews for the 124 repositories. |
| [Post-saturation ledger][led-post] | The post-saturation patch sets and their reviews. |
| [Bare-metal and community audits][doc-baremetal] | The runs on bare-metal Xen 4.19.6 and the community audits of 11 Dec. |
| [Census and compositional proof][census] | The census of 238 repositories, the audit of the 54 weak-evidence repositories, and the compositional proof. |
| [Documents folder][docs-folder] | Notes on the test lab and what it can and cannot show, the bare-metal and community audits, the coverage ledgers and the list of submissions. |
| [Historical candidates][candidates] | Review-only candidate fixes of 2 December 2026 for `#11318`, `#11320` and `#11324`. Their old combined patches remain withdrawn. |
| [Archived working papers][audit] | The working papers behind the advisories, archived as written. Start with the advisories unless you want the raw detail. |
| [Fourth-pass status][fourth-pass] | Withdrawal and validation status of the historical fourth-pass patches, which the verified suite replaces. |

### The audit in numbers

- 109 official Qubes OS R4.3 components, which is 100% of `qubes-builderv2/example-configs/qubes-os-r4.3.yml`, plus 15 Whonix 18 and Kicksecure repositories: [124/124 synced at `origin/HEAD`][refs-124] on 4 Dec 2026.
- [204 synced Qubes OS, Whonix 18, Kicksecure, `QubesOS-contrib` and Mirage repositories][refs-204], and [34 top-used third-party Qubes community repositories plus 2 active Codeberg dev branches][refs-34]. All 238 repositories were audited.
- The [coverage ledger of 12 December 2026][coverage] lists 369 records, including reasons for exclusions. It reports coverage of every component shipped in Qubes OS R4.3.
- Package versions: `xen-4.19.6-6`/`-7`, `kernel-6.18.64`/`6.18.65`, `qubes-core-dom0-4.3.53`, `qubes-gui-daemon` `4.3.18` to `4.3.20`, `qubes-db` `4.3.3` to `4.3.4`.
- All 18 withdrawn third-pass and fourth-pass bundles are replaced ([WITHDRAWN.md][withdrawn]).
- The post-saturation pass of 5 December 2026 covered the Xen `4.19.6-7`, Linux `6.18.65`, QEMU `9.0.2`, X11/GUI, IPC, `qubesd` and Whonix surfaces left after the saturation pass. It produced no new item for folder `01` on that day. On 8 December 2026 one of its items, the title-bar issue, moved to folder `01` after live Trace 42 ([08-MEDIUM][a1-08], rank 9).
- The 405 verified patch files of 10 December are in [`patches/verified/`][patches], beside the later bundles. They include:
  - 31 community patches for all 34 community repositories and the 2 Codeberg dev branches: [`c1-top-community/`][p-c1] for [55-HIGH-COMMUNITY][a2-55], [`c2-community-vpn-mirage-hardening/`][p-c2] for [54-MEDIUM][a2-54], and [`c3-community-salt-split-tools/`][p-c3] for [56-MEDIUM][a2-56]
  - the patches of [53-HIGH-OPTIN][a2-53], in [`expansion/e4-qubes-extra/`][p-e4]
  - 22 Whonix 18 and Kicksecure expansion patches across 52 repositories, in [`expansion/e1-whonix-priv-browser/`][p-e1] and [`expansion/e2-whonix-net-system/`][p-e2]
  - 10 Mirage firewall and `QubesOS-contrib` patches across 14 repositories, in [`expansion/e3-contrib-mirage/`][p-e3], for [57-MEDIUM][a2-57]
  - `p1-xen-419/0019`, `p3-qemu-902/0019` and `0020`, and `expansion/v3-windows-gui/qubes-gui-agent-windows-gw1.patch`

### Package versions behind the live tests

Most live traces of 4 to 10 December ran on Qubes OS 4.3.2 nested under KVM, with Xen 4.19.6-6 and GUI daemon 4.3.18, while the `security-testing` repository already had newer packages of both. Those runs were not repeated with the newer packages. The record identifies runs with newer packages installed or signed binaries run from a temporary directory. All "still apply" results in it are apply-only checks.

<details>
<summary>Full record: the lab packages, and how the published patches followed upstream from 4 to 9 December 2026</summary>

**Lab packages.** Live reproductions and CoW post-fix boots of the hypervisor and kernel ([Traces 26 to 39][traces] and [41][t41] to [45][t45]) ran on nested-KVM Qubes OS 4.3.2: `xen-hypervisor-4.19.6-6.fc41`, `kernel-6.18.64-1.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `fedora-44-xfce` `qubes-core-agent-4.3.48-1.fc44`, `debian-13-xfce` `4.3.48-1+deb13u1`, and `whonix-18`. [Trace 40][t40] ran in a separate, isolated nested-Xen 4.19.6 machine, not in Qubes.

**Until 10 December the lab was not at the newest `security-testing` level.** R4.3 `security-testing` published `xen-hypervisor-4.19.6-7.fc41` ([QSB-126][qsb-126], XSA-543; repository index 4 December 04:47) and `qubes-gui-daemon-4.3.20-1.fc41` (5 December 15:00). But a read-only `rpm -q` in the lab dom0 at 22:28 UTC on 5 December still showed `4.19.6-6` and `4.3.18`, and Traces 36 to 39, 41 to 45 and 51 record `4.19.6-6`, so those live results were not tested again on the newer packages. The exceptions are [Trace 42][t42] (8 December) and [Trace 43][t43] (9 December). They ran the `qubes-guid` binary of the signed `qubes-gui-daemon-4.3.20-1.fc41` package from a temporary directory next to the installed 4.3.18, without installing the package. [Trace 44][t44] ran the binaries of the signed `qubes-db-4.3.4-1.fc41` package the same way. [Trace 52][t52] and Traces [54][t54] to [56][t56] of 10 December record `xen-hypervisor-4.19.6-7.fc41` installed in dom0, and Traces 52 and 54 also `qubes-gui-daemon-4.3.20-1.fc41`. The bare-metal host of 11 December (Traces 57 to 65) had `xen-hypervisor-4.19.6-7.fc41`, `qubes-gui-daemon-4.3.20-1.fc41` and `qubes-audio-daemon-4.3.20-1.fc41`.

**4 and 5 December.** Source and build saturation synced all [124 repositories at `origin/HEAD`][refs-124] on 4 December (including `qubes-vmm-xen` `4.19.6-7` and `sdwdate-gui` `3b694602`). A `git ls-remote` check at 22:36 UTC on 5 December found only `qubes-gui-daemon` moved (to `4d8c2519ec`).

**6 December.** Two more repositories moved in a way that broke published `main` files.

- `qubes-core-qubesdb` `main` moved to `ec67cc96a3`, which merged upstream pull request `#86` (the `#11322` header fix). So the `11322-*-main` patches are superseded on `main`. The rebased s6 and Pass-2 QubesDB files apply directly onto it, and `qubes-core-qubesdb-pass2-r43.patch` carries 4 commits for `v4.3.3` (`aeb3c8d848`).
- `qubes-core-admin` `main` moved to `da440b65e2`, which contains pull requests `#992` and `#979`. The `11317c`, `11318`, `11319` and P6 `main` files were rebased. On 7 December they were cleaned up for the upstream `pylint`/`black` jobs together with the `s5b` and Pass-2 `main` files. With the unchanged `11317a` the seven-file stack applies cleanly there, final tree `0ddb0d11bf59`.

**7 December.** `qubes-core-admin-linux` `main` moved to `062c87ba0d`, which merged pull request `#238` (commit `cfea834`: `qfile-dom0-unpacker.c` now checks `UPDATES_MAX_BYTES` and `UPDATES_MAX_FILES` itself). The `s5b` `main` file for that repository no longer applied there and was rebased: its first commit now keeps only the user-name check. `release4.3` does not have `cfea834`, so its `s5b` file keeps both parts (only one paragraph of a commit message was corrected).

**Check of 8 December** (`git ls-remote` of all 124 repositories at 01:41 UTC in the final-docs review, repeated at 02:28 UTC and 06:06 UTC). 16 repositories now differ from the 4 December manifest. Besides the four above:

- `qubes-core-qubesdb` released `v4.3.4` on `main` and `release4.3` (`ec6e82998c`, 8 December 00:47 UTC). So `release4.3` has the `#11322` fix too, and the `r43` QubesDB files are for `v4.3.3` trees only. For `v4.3.4` and later, the two `-r43-v434` files rebased on 8 December 2026 carry the same commits as the `main` files, tree `965390ac32aa`. Dual Fable Dec-08 R1 / P7 R7 + Gemini R8 PASS. A non-blocking Fable note: the message of `s6` commit 2/2 names `sanitize_hdr()` instead of `verify_hdr()`, as in the `main` file.
- `qubes-core-admin` `main` is `73933dd1f5` (pull requests `#929`, `#991`, `#993`, 7 December), where the `s5b` and P6 `main` files no longer applied. Both were rebased onto `73933dd1f5` on 8 December 2026 and replace the older files (stack tree `035f75e8fb0c`; container builds, lint and unit tests). Dual `claude-fable-5-2` + `gemini-4-carbon` PASS: [Fable Dec-08 review](verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 / [P7 review](verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7 and [Gemini cross-signoff](verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8. A non-blocking Fable note: the unchanged `pass2-unified/qubes-core-admin-main.patch` adds `qubes/tests/test_security_hardening.py` without a `%files` entry in `rpm_spec/core-dom0.spec.in` if building an RPM.
- `qubes-core-admin-linux` `main` is `a2ff2c3b28` (pull request `#237`), where its three published files still apply.
- `qubes-manager` `main` is `55a87fe7ae` (commit dated 8 December 01:33 UTC, not yet visible at 01:41 UTC), where `frontiers/qubes-manager-main.patch` no longer applied (`qubesmanager/restore.py`). Both `main` files (`frontiers` and `s4`, which stacks on it) were rebased onto `55a87fe7ae` and re-authored together with their `release4.3` twins on 8 December 2026, replacing the older files. One `restore.py` conflict was resolved. Offscreen PyQt6 tests in a container: the upstream suite 422 passed, 1 skipped, and 80 of 80 lab regression tests, 50 of which fail without the patches. Dual Fable Dec-08 R1 to R2 / P7 R7 to R8 + Gemini R8 to R9 PASS.
- `qubes-app-linux-split-gpg`, `qubes-app-linux-split-gpg2`, `qubes-core-admin-client`, `qubes-core-qrexec`, `qubes-linux-utils`, `qubes-desktop-linux-i3-settings-qubes`, `qubes-desktop-linux-manager` (`969aa382cc`), `qubes-gui-agent-windows`, `qubes-vmm-xen-windows-pvdrivers`, `qubes-linux-kernel` and `qubes-anaconda` moved. The published files for the first eight of these still apply with `git am --whitespace=error` (the `main` files on `main`, the `r43` files on `release4.3`), and so do the `pvdrivers` files at their unchanged submodule pins. There is no patch file for `qubes-anaconda`.

**Kernel.** `qubes-linux-kernel` `stable-6.18` moved to kernel 6.18.66 on 5 December 2026 (`4d5ced87b9`). All 37 published in-tree kernel patches target 6.18.65 and apply there. On 6.18.66, 34 of 37 apply, and `linux-kernel/11331c`, `saturation/s3-linux-kernel/0004` and `post-saturation/p2-linux-618/0006` do not. 6.18.66 carries the upstream `gntdev` fix (`7620a997e4`) for the deadlock that `p2/0006` fixes. These kernel results are apply-only; nothing was rebased or built on 6.18.66.

All of these "still apply" results are apply-only checks. Apart from the rebased files named above (container builds and tests), nothing was built or tested on the new heads.

</details>

### Review record

Every patch set went through hostile reviews by models from different vendors. These are code, build and model reviews, not live tests.

<details>
<summary>Which models reviewed which patch sets, round by round</summary>

On this page, "dual review" means a hostile review by `claude-fable-5-2` and `gemini-4-carbon`, and "both review models" are these two. Folder `01` needs a finished hostile review by both of them.

**Reviews named in the tables above.**

| Item | Review |
|---|---|
| Rank 6, forum guides | The R4.3 netns model with `250+` phases: dual `claude-fable-5-2` + `gemini-4-carbon` Round-2 sign-off. |
| Rank 9, [08-MEDIUM][a1-08] | Placement reviewed by `claude-fable-5-2` and `gemini-4-carbon`, both "promote, MEDIUM"; code review by two models. |
| Advisory 45 | Dual `claude-fable-5-2` + `gemini-4-carbon` PASS for `0001` to `0018`, plus `gemini-4-neon` and `claude-opus-5-5` QA. `gemini-4-carbon` proposed the later `0019`, and `claude-fable-5-2` passed it after a fix to its commit message ([review](verification/verified-patches/post-saturation/reviews/fable-5-2-p1-0019-and-p3-0019-0020-review.md)). |
| Advisory 47 | `claude-fable-5-2` and `gemini-4-carbon` PASS for this commit (lab-assisted). |
| Advisory 48 | `gemini-4-carbon` 13/13 PASS and `claude-fable-5-2` 13/13 PASS. |
| Advisory 46 | `claude-fable-5-2` round 2 18/18 PASS with its one-sentence `0017` message correction applied, after round 1 found 4 patches needing changes; `gemini-4-carbon` + `claude-opus-5-5`. The second IDE suite (17/17) is the "Opus IDE" suite. |
| Advisories 53, 55, 51, 52, 54, 56 | Dual `claude-fable-5-2` + `gemini-4-carbon` PASS: 12/12 (53), and in Round 3 8/8 (55), 7/7 (51), 15/15 (52), 11/11 (54) and 12/12 (56). |
| Advisory 57 | 10/10 dual PASS. |
| Advisories 49 and 50 | Dual `claude-fable-5-2` + `gemini-4-carbon` review completed. |

**3 December.** Cross-family hostile reviews ran on direct `claude-opus-5-5` and direct `gemini-4-carbon` / `gemini-4-neon#xhigh` ([80-patch ledger][led-80], [frontier ledgers][led-frontiers], [saturation ledgers][led-saturation], [post-saturation ledger][led-post]). `claude-fable-5-2` completed 4 regression harnesses in the 3 December review before upstream Bedrock unavailability (recorded as incomplete).

**5 December.** In the post-saturation pass the required dual `claude-fable-5-2` + `gemini-4-carbon` hostile review completed only for the patch sets P5 ([Advisory 50][a2-50]) and P6 ([Advisory 49][a2-49]).

**6 December.** The missing `claude-fable-5-2` reviews were run.

- **P1** ([review](verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md)): 19/19 PASS for the 18 Xen patches plus `s1-xen-boot/0012`, with non-blocking follow-ups (`F1` and `F2` to `F8` in the review).
- **P2** ([review](verification/verified-patches/post-saturation/reviews/fable-5-2-p2-linux-618-review.md)): 13/13 PASS. With the 13/13 PASS of `gemini-4-carbon` the dual review of P2 is complete.
- **P3** ([review](verification/verified-patches/post-saturation/reviews/fable-5-2-p3-qemu-902-review.md)): round 1 found 4 patches needing changes. Round 2 gives 18/18 PASS on the corrected series published now, with its one-sentence `0017` message correction applied, which `gemini-4-carbon` also checked.
- **P4** ([review](verification/verified-patches/post-saturation/reviews/fable-5-2-p4-gui-x11-review.md)): round 1 asked for one change to commit 1/2. Round 2 passed all six published revisions. After live Trace 42 both `claude-fable-5-2` and `gemini-4-carbon` independently voted to move the title-bar report to folder `01` as [08-MEDIUM][a1-08] and to keep the `_NET_WORKAREA` exit in Advisory 47 ([Fable placement review](verification/verified-patches/post-saturation/reviews/fable-5-2-p4-01-trace-42-placement-review.md), [Gemini placement review](verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p4-01-trace-42-placement-review.md)).
- **P7** ([review](verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md)): round 3 21/23 PASS with 2 lint-only NEEDS-CHANGE. After the lint fix, round 4 gives 23/23 PASS and PASS for the `qubes-core-admin` `main` stack. Round 5 asked for one sentence of the commit message of the `main` `s5b` file to be corrected, and round 6 gives PASS for both `qubes-core-admin-linux` `s5b` files. On 8 December rounds 7 and 8 (full text in the [Dec-08 rebases review](verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 to R2) give PASS for all six Dec-08 rebased files plus the two re-authored `qubes-manager` `release4.3` twins. They note the non-blocking `verify_hdr()` vs `sanitize_hdr()` text in `qubesdb` `s6` commit 2/2, and `rpm_spec/core-dom0.spec.in` `%files` if building an RPM from `pass2-unified/qubes-core-admin-main.patch`. Both were resolved on 9 December.

**7 to 9 December.** By 7 and 8 December 2026 the [`gemini-4-carbon` cross-signoff](verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) passed the same files. Round 4: the six revised P4 files 6/6 and the corrected P3 `0017`. Round 5: the P7 files. Rounds 6 and 7: the ten lint-cleaned and rebased files. Rounds 8 and 9: all six Dec-08 rebased files and both re-authored `qubes-manager` `release4.3` twins. On 9 December 2026 two more independent `gemini-4-carbon` reviews completed the remaining gap: the [review of `p1-xen-419/0001` to `0011`](verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md) (11/11 PASS, including 32-bit `-m32 -ffreestanding` MiniOS LZ4 builds and full-object `xenstored` ASan/UBSan tests) and the [review of the P3 Round-2 changes](verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p3-round2-and-trim-uas-review.md) (4/4 PASS on `0007`, `0013`, `0017`, `0018`). So the dual `claude-fable-5-2` + `gemini-4-carbon` review is now complete across all post-saturation patch sets (P1, P1B, P2, P3, P4, P5, P6 and P7).

**9 and 10 December.** The lab mirror was expanded to [204/204 synced Qubes/Whonix/Kicksecure/contrib/Mirage repositories][refs-204] plus [34/34 top-used third-party Qubes community repositories (+ 2 Codeberg dev branches)][refs-34], with dual `claude-fable-5-2` + `gemini-4-carbon` reviews recorded in the [expansion ledger][led-expansion]. On 9 December 2026 the `release4.3` `qubes-core-admin` stack (`11317a-r43`..`11319-r43`, `s5b-r43`, `p6-r43`, `pass2-r43`) was lint-cleaned as well (0 new `pylint`/`black -l80`/`mypy` issues across all 35 `main` + `release4.3` states, `5` `ext_admin` tests registered on `release4.3`). `qubes-app-linux-usb-proxy` was rebased onto `v4.3.8` (`ae8b6034f7`, adding `-r43-v438.patch` while keeping `-r43.patch` for `<= v4.3.7`). The commit message of `qubesdb` `s6` was updated to `verify_hdr()`. Fedora 41 `rpmbuild -bb` `%files` fixes were verified across `qubes-core-admin`, `qubes-core-agent-linux` and `qubes-mgmt-salt-dom0-update` ([Fable review](verification/verified-patches/post-saturation/reviews/fable-5-2-dec09-v2-rebases-lint-and-rpm-review.md) Round 2 20/20 PASS; [Gemini review](verification/verified-patches/post-saturation/reviews/gemini-4-carbon-dec09-v2-rebases-lint-and-rpm-review.md) Round 2 20/20 PASS).

</details>

<!-- Link targets used on this page. -->
<!-- Traces -->
[t09]: traces/09-live-preloaded-disposables-keep-old-firewall.txt
[t10]: traces/10-live-named-disposable-firewall-after-qubesd-restart.txt
[t11]: traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt
[t12]: traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt
[t15]: traces/15-live-qubesdb-dom0-stack-aslr-leak.txt
[t16]: traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt
[t17]: traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt
[t23]: traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt
[t25]: traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt
[t26]: traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt
[t26-restore]: traces/README.md#post-fix-frontier-post-saturation-and-upstream-traces-2656
[t27]: traces/27-live-netback-m4-01-post-fix-10000-rounds.txt
[t28]: traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt
[t29]: traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt
[t33]: traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt
[t34]: traces/34-live-kernel-11315-blkback-uaf-post-fix.txt
[t36]: traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt
[t37]: traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt
[t38]: traces/38-live-notification-agent-panic-and-pipewire-domid0.txt
[t39]: traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt
[t40]: traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt
[t41]: traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt
[t42]: traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt
[t43]: traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt
[t44]: traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt
[t45]: traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt
[t46]: traces/46-pc-register-control-absence-and-boundary-proofs.txt
[t47]: traces/47-multi-step-cross-boundary-pc-chain-proofs.txt
[t48]: traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt
[t49]: traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt
[t50]: traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt
[t51]: traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt
[t52]: traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt
[t53]: traces/53-nested-xen-issue-9717-dev-xen-privcmd-evtchn-status-and-bind-static.txt
[t54]: traces/54-live-dom0-11308-whonix-anon-timezone-and-gtk-utils-clipboard.txt
[t55]: traces/55-live-dom0-11365-clone-safe-duplicate-ip-firewall-guard.txt
[t56]: traces/56-live-qrexec-11366-split-gpg2-rsa-signing-subkey-pkdecrypt.txt
[t57]: traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt
[t58]: traces/58-baremetal-hardened-stubdom-vtd-iommu-xhci-and-gui.txt
[t59]: traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt
[t60]: traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt
[t61]: traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt
[t62]: traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt
[t63]: traces/63-baremetal-qcwg-v2-raw-mac-ipv6-attribution.txt
[t64]: traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt
[t65]: traces/65-baremetal-openbsd76-hvm-mirage-v2full-flip.txt
[t66]: traces/66-baremetal-open-prs-live-verify-2026-12-12.txt

<!-- Advisories and workarounds -->
[a1-01]: advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md
[a1-02]: advisories/01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md
[a1-04]: advisories/01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md
[a1-06]: advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md
[a1-07]: advisories/01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md
[a1-08]: advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md
[a2-01]: advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md
[a2-04]: advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md
[a2-05]: advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md
[a2-07]: advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md
[a2-18]: advisories/02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md
[a2-20]: advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md
[a2-32]: advisories/02-outside-threat-model-worth-fixing/32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md
[a2-33]: advisories/02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md
[a2-34]: advisories/02-outside-threat-model-worth-fixing/34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md
[a2-35]: advisories/02-outside-threat-model-worth-fixing/35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md
[a2-36]: advisories/02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md
[a2-37]: advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md
[a2-38]: advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md
[a2-39]: advisories/02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md
[a2-40]: advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md
[a2-41]: advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md
[a2-42]: advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md
[a2-43]: advisories/02-outside-threat-model-worth-fixing/43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md
[a2-44]: advisories/02-outside-threat-model-worth-fixing/44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md
[a2-45]: advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md
[a2-46]: advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md
[a2-47]: advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md
[a2-48]: advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md
[a2-49]: advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md
[a2-50]: advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md
[a2-51]: advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md
[a2-52]: advisories/02-outside-threat-model-worth-fixing/52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md
[a2-53]: advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md
[a2-54]: advisories/02-outside-threat-model-worth-fixing/54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md
[a2-55]: advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md
[a2-56]: advisories/02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md
[a2-57]: advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md
[a2-58]: advisories/02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md
[a2-59]: advisories/02-outside-threat-model-worth-fixing/59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md
[a2-60]: advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md
[a2-61]: advisories/02-outside-threat-model-worth-fixing/61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md
[a2-62]: advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md
[a2-63]: advisories/02-outside-threat-model-worth-fixing/63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md
[a2-64]: advisories/02-outside-threat-model-worth-fixing/64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md
[a2-65]: advisories/02-outside-threat-model-worth-fixing/65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md
[a2-66]: advisories/02-outside-threat-model-worth-fixing/66-MEDIUM-dom0-initramfs-sd-card-booted-as-dom0-root.md
[a2-67-low]: advisories/02-outside-threat-model-worth-fixing/67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore.md
[a2-67-medium]: advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md
[a2-69]: advisories/02-outside-threat-model-worth-fixing/69-LOW-OPTIN-linux-igb-vf-mac-filter-takeover-and-reset-leak.md
[a2-75]: advisories/02-outside-threat-model-worth-fixing/75-LOW-openqa-trigger-api-repo-artifact-symlinks.md
[a2-76]: advisories/02-outside-threat-model-worth-fixing/76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md
[a2-77]: advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md
[a2-78]: advisories/02-outside-threat-model-worth-fixing/78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md
[a2-79]: advisories/02-outside-threat-model-worth-fixing/79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md
[a2-80]: advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md
[a2-81]: advisories/02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md
[a2-82]: advisories/02-outside-threat-model-worth-fixing/82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md
[a2-91]: advisories/02-outside-threat-model-worth-fixing/91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md
[a2-92]: advisories/02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md
[a3-01]: advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md
[a3-02]: advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md
[a1-00a]: advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md
[a1-05h]: advisories/01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md
[a2-index-bulletins]: advisories/02-outside-threat-model-worth-fixing/README.md#closest-official-qubes-bulletins-for-reports-in-this-folder
[a1-05m]: advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md
[advisories]: advisories/README.md
[adv-04]: advisories/04-community-projects/README.md
[a4-01]: advisories/04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md
[a4-11]: advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md
[adv-02]: advisories/02-outside-threat-model-worth-fixing/README.md
[proof-msix-race]: proofs/xenproject__xen__msix-desc-free-race/README.md
[ar-19]: advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md
[ar-00c]: advisories/retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md
[w-24]: advisories/WORKAROUNDS.md#24-bare-metal-microphone-detach-check-11368-opt-in-guivm-ask-scope-11367-qubes-core-wg-devuan-6--30-sys-audiopolicy-11-december-2026
[w-2]: advisories/WORKAROUNDS.md#2-gui-colored-border-bypass-on-override_redirect-windows-h03-01
[w-4]: advisories/WORKAROUNDS.md#4-named-disposables-losing-inherited-firewall-h05a-01
[w-5]: advisories/WORKAROUNDS.md#5-expiring-firewall-rules-expire-surviving-qubesd-restart-h05a-02
[w-7]: advisories/WORKAROUNDS.md#7-runtime-firewall-tightening-leaving-active-tcpudp-and-icmpgre-flows-open-h12-01-and-h12-02
[w-8]: advisories/WORKAROUNDS.md#8-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch
[w-17]: advisories/WORKAROUNDS.md#17-saturation-self-checks-pci-permissivefalse-trap-dispvm-domid-limit-qubes-app-yubikey-pam-and-qwt
[w-19]: advisories/WORKAROUNDS.md#19-whonix-18--kicksecure-intra-qube-status-files-directory-permissions-setup-wizard-dist
[w-20]: advisories/WORKAROUNDS.md#20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation
[w-21]: advisories/WORKAROUNDS.md#21-user-created-sys-dns-qube-13749--no-template-edit-vpn-drop-ins-50-sys-dns-fail-closed--50-vpn-fail-closed
[w-22]: advisories/WORKAROUNDS.md#22-third-party-wyng-encrypted-backups-wyng-backup--wyng-util-qubes-plaintext-archive-swap-self-check
[w-25]: advisories/WORKAROUNDS.md#25-self-checks-for-the-14-december-findings
[w-26]: advisories/WORKAROUNDS.md#26-arch-linux-template-updates-stop-at-xorg-server-2610-4
[w-181]: advisories/WORKAROUNDS.md#181-hvm-qubes-and-the-xen-io-apic-crash
[w-182]: advisories/WORKAROUNDS.md#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01
[w-183]: advisories/WORKAROUNDS.md#183-optional-emulated-devices-of-hvm-qubes
[w-184]: advisories/WORKAROUNDS.md#184-dns-flows-after-a-vpn-or-dns-change
[w-187]: advisories/WORKAROUNDS.md#187-usb-detach-reporting-success-after-a-failure
[w-0e]: advisories/WORKAROUNDS.md#0e-other-ring--1-xen-hypervisor-bugs-xen-419-m5-02-w2-1-01-w2-1-02-w22-02-m5-03-w2-1-03
[workarounds]: advisories/WORKAROUNDS.md

<!-- Issues and pull requests -->
[i1962]: https://github.com/QubesOS/qubes-issues/issues/1962
[i9717]: https://github.com/QubesOS/qubes-issues/issues/9717
[i11308]: https://github.com/QubesOS/qubes-issues/issues/11308
[i11315]: https://github.com/QubesOS/qubes-issues/issues/11315
[i11316]: https://github.com/QubesOS/qubes-issues/issues/11316
[i11318]: https://github.com/QubesOS/qubes-issues/issues/11318
[i11319]: https://github.com/QubesOS/qubes-issues/issues/11319
[i11321]: https://github.com/QubesOS/qubes-issues/issues/11321
[i11322]: https://github.com/QubesOS/qubes-issues/issues/11322
[i11325]: https://github.com/QubesOS/qubes-issues/issues/11325
[i11328]: https://github.com/QubesOS/qubes-issues/issues/11328
[i11350]: https://github.com/QubesOS/qubes-issues/issues/11350
[i11351]: https://github.com/QubesOS/qubes-issues/issues/11351
[i11420]: https://github.com/QubesOS/qubes-issues/issues/11420
[i11422]: https://github.com/QubesOS/qubes-issues/issues/11422
[i11423]: https://github.com/QubesOS/qubes-issues/issues/11423
[i11424]: https://github.com/QubesOS/qubes-issues/issues/11424
[i11425]: https://github.com/QubesOS/qubes-issues/issues/11425
[i11431]: https://github.com/QubesOS/qubes-issues/issues/11431
[i11432]: https://github.com/QubesOS/qubes-issues/issues/11432
[i11433]: https://github.com/QubesOS/qubes-issues/issues/11433
[i11434]: https://github.com/QubesOS/qubes-issues/issues/11434
[i11435]: https://github.com/QubesOS/qubes-issues/issues/11435
[i11436]: https://github.com/QubesOS/qubes-issues/issues/11436
[i11437]: https://github.com/QubesOS/qubes-issues/issues/11437
[i11438]: https://github.com/QubesOS/qubes-issues/issues/11438
[i11439]: https://github.com/QubesOS/qubes-issues/issues/11439
[i11354]: https://github.com/QubesOS/qubes-issues/issues/11354
[i11356]: https://github.com/QubesOS/qubes-issues/issues/11356
[i11357]: https://github.com/QubesOS/qubes-issues/issues/11357
[i11359]: https://github.com/QubesOS/qubes-issues/issues/11359
[i11360]: https://github.com/QubesOS/qubes-issues/issues/11360
[i11361]: https://github.com/QubesOS/qubes-issues/issues/11361
[i11362]: https://github.com/QubesOS/qubes-issues/issues/11362
[i11363]: https://github.com/QubesOS/qubes-issues/issues/11363
[i11364]: https://github.com/QubesOS/qubes-issues/issues/11364
[i11365]: https://github.com/QubesOS/qubes-issues/issues/11365
[i11366]: https://github.com/QubesOS/qubes-issues/issues/11366
[i11367]: https://github.com/QubesOS/qubes-issues/issues/11367
[i11368]: https://github.com/QubesOS/qubes-issues/issues/11368
[i11369]: https://github.com/QubesOS/qubes-issues/issues/11369
[i11391]: https://github.com/QubesOS/qubes-issues/issues/11391
[i11392]: https://github.com/QubesOS/qubes-issues/issues/11392
[i11393]: https://github.com/QubesOS/qubes-issues/issues/11393
[i11394]: https://github.com/QubesOS/qubes-issues/issues/11394
[i11395]: https://github.com/QubesOS/qubes-issues/issues/11395
[i11396]: https://github.com/QubesOS/qubes-issues/issues/11396
[i11397]: https://github.com/QubesOS/qubes-issues/issues/11397
[i11398]: https://github.com/QubesOS/qubes-issues/issues/11398
[i11402]: https://github.com/QubesOS/qubes-issues/issues/11402
[i11404]: https://github.com/QubesOS/qubes-issues/issues/11404
[i11406]: https://github.com/QubesOS/qubes-issues/issues/11406
[i11407]: https://github.com/QubesOS/qubes-issues/issues/11407
[i11408]: https://github.com/QubesOS/qubes-issues/issues/11408
[i11412]: https://github.com/QubesOS/qubes-issues/issues/11412
[i11413]: https://github.com/QubesOS/qubes-issues/issues/11413
[is-qubes-bsd-guests-1]: https://github.com/Nio692001/qubes-bsd-guests/issues/1
[is-qubes-core-wg-1]: https://github.com/James333666999/qubes-core-wg/issues/1
[is-qubes-mirage-firewall-238]: https://github.com/mirage/qubes-mirage-firewall/issues/238
[is-qubes-mirage-firewall-239]: https://github.com/mirage/qubes-mirage-firewall/issues/239
[is-qubes-os-helper-1]: https://github.com/Gizooyx/qubes-os-helper/issues/1
[is-whonix-installer-4]: https://github.com/Whonix/Whonix-Installer/issues/4
[is-wyng-backup-311]: https://codeberg.org/tasket/wyng-backup/issues/311
[pr-fwupd-11575]: https://github.com/fwupd/fwupd/pull/11575
[pr-fwupd-11617]: https://github.com/fwupd/fwupd/pull/11617
[pr-privleap-12]: https://github.com/Kicksecure/privleap/pull/12
[pr-qubes-anaconda-42]: https://github.com/QubesOS/qubes-anaconda/pull/42
[pr-qubes-anaconda-43]: https://github.com/QubesOS/qubes-anaconda/pull/43
[pr-qubes-anaconda-addon-30]: https://github.com/QubesOS/qubes-anaconda-addon/pull/30
[pr-qubes-app-linux-split-gpg-125]: https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125
[pr-qubes-app-linux-split-gpg2-43]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43
[pr-qubes-app-yubikey-25]: https://github.com/QubesOS/qubes-app-yubikey/pull/25
[pr-qubes-builder-archlinux-83]: https://github.com/QubesOS/qubes-builder-archlinux/pull/83
[pr-qubes-builderv2-273]: https://github.com/QubesOS/qubes-builderv2/pull/273
[pr-qubes-builderv2-274]: https://github.com/QubesOS/qubes-builderv2/pull/274
[pr-qubes-builderv2-275]: https://github.com/QubesOS/qubes-builderv2/pull/275
[pr-qubes-builderv2-276]: https://github.com/QubesOS/qubes-builderv2/pull/276
[pr-qubes-core-admin-999]: https://github.com/QubesOS/qubes-core-admin/pull/999
[pr-qubes-core-admin-1000]: https://github.com/QubesOS/qubes-core-admin/pull/1000
[pr-qubes-core-admin-1009]: https://github.com/QubesOS/qubes-core-admin/pull/1009
[pr-qubes-core-admin-1011]: https://github.com/QubesOS/qubes-core-admin/pull/1011
[pr-qubes-core-admin-1013]: https://github.com/QubesOS/qubes-core-admin/pull/1013
[pr-qubes-core-admin-1016]: https://github.com/QubesOS/qubes-core-admin/pull/1016
[pr-qubes-core-admin-1029]: https://github.com/QubesOS/qubes-core-admin/pull/1029
[pr-qubes-core-admin-1032]: https://github.com/QubesOS/qubes-core-admin/pull/1032
[pr-qubes-core-admin-1036]: https://github.com/QubesOS/qubes-core-admin/pull/1036
[pr-qubes-core-admin-1042]: https://github.com/QubesOS/qubes-core-admin/pull/1042
[pr-qubes-core-admin-1048]: https://github.com/QubesOS/qubes-core-admin/pull/1048
[pr-qubes-core-admin-addon-whonix-32]: https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32
[pr-qubes-core-admin-client-544]: https://github.com/QubesOS/qubes-core-admin-client/pull/544
[pr-qubes-core-admin-client-545]: https://github.com/QubesOS/qubes-core-admin-client/pull/545
[pr-qubes-core-admin-client-546]: https://github.com/QubesOS/qubes-core-admin-client/pull/546
[pr-qubes-core-admin-client-547]: https://github.com/QubesOS/qubes-core-admin-client/pull/547
[pr-qubes-core-admin-client-548]: https://github.com/QubesOS/qubes-core-admin-client/pull/548
[pr-qubes-core-admin-linux-251]: https://github.com/QubesOS/qubes-core-admin-linux/pull/251
[pr-qubes-core-admin-linux-253]: https://github.com/QubesOS/qubes-core-admin-linux/pull/253
[pr-qubes-core-admin-linux-254]: https://github.com/QubesOS/qubes-core-admin-linux/pull/254
[pr-qubes-core-admin-linux-255]: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
[pr-qubes-core-agent-linux-704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[pr-qubes-core-agent-linux-710]: https://github.com/QubesOS/qubes-core-agent-linux/pull/710
[pr-qubes-core-agent-linux-711]: https://github.com/QubesOS/qubes-core-agent-linux/pull/711
[pr-qubes-core-agent-windows-19]: https://github.com/QubesOS/qubes-core-agent-windows/pull/19
[pr-qubes-core-agent-windows-20]: https://github.com/QubesOS/qubes-core-agent-windows/pull/20
[pr-qubes-core-agent-windows-21]: https://github.com/QubesOS/qubes-core-agent-windows/pull/21
[pr-qubes-core-qrexec-260]: https://github.com/QubesOS/qubes-core-qrexec/pull/260
[pr-qubes-core-qrexec-263]: https://github.com/QubesOS/qubes-core-qrexec/pull/263
[pr-qubes-core-qubesdb-86]: https://github.com/QubesOS/qubes-core-qubesdb/pull/86
[pr-qubes-core-wg-2]: https://github.com/James333666999/qubes-core-wg/pull/2
[pr-qubes-desktop-linux-manager-365]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365
[pr-qubes-desktop-linux-manager-366]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366
[pr-qubes-dist-upgrade-26]: https://github.com/QubesOS/qubes-dist-upgrade/pull/26
[pr-qubes-doc-1787]: https://github.com/QubesOS/qubes-doc/pull/1787
[pr-qubes-doc-1788]: https://github.com/QubesOS/qubes-doc/pull/1788
[pr-qubes-fwupd-12]: https://github.com/QubesOS/qubes-fwupd/pull/12
[pr-qubes-gui-agent-linux-282]: https://github.com/QubesOS/qubes-gui-agent-linux/pull/282
[pr-qubes-gui-agent-windows-15]: https://github.com/QubesOS/qubes-gui-agent-windows/pull/15
[pr-qubes-gui-agent-windows-16]: https://github.com/QubesOS/qubes-gui-agent-windows/pull/16
[pr-qubes-gui-daemon-193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[pr-qubes-gui-daemon-196]: https://github.com/QubesOS/qubes-gui-daemon/pull/196
[pr-qubes-gui-daemon-198]: https://github.com/QubesOS/qubes-gui-daemon/pull/198
[pr-qubes-linux-kernel-1426]: https://github.com/QubesOS/qubes-linux-kernel/pull/1426
[pr-qubes-linux-kernel-1427]: https://github.com/QubesOS/qubes-linux-kernel/pull/1427
[pr-qubes-linux-kernel-1438]: https://github.com/QubesOS/qubes-linux-kernel/pull/1438
[pr-qubes-mgmt-salt-50]: https://github.com/QubesOS/qubes-mgmt-salt/pull/50
[pr-qubes-os-helper-2]: https://github.com/Gizooyx/qubes-os-helper/pull/2
[pr-qubes-core-agent-linux-712]: https://github.com/QubesOS/qubes-core-agent-linux/pull/712
[pr-sd-2071]: https://github.com/freedomofpress/securedrop-workstation/pull/2071
[is-sd-2070]: https://github.com/freedomofpress/securedrop-workstation/issues/2070
[pr-qubsd-14]: https://github.com/BawdyAnarchist/quBSD/pull/14
[pr-openqa-tests-qubesos-70]: https://github.com/QubesOS/openqa-tests-qubesos/pull/70
[pr-qubes-video-companion-48]: https://github.com/QubesOS/qubes-video-companion/pull/48
[pr-qubes-mirage-dnshole-13]: https://github.com/palainp/qubes-mirage-dnshole/pull/13
[pr-qubes-mirage-dnshole-14]: https://github.com/palainp/qubes-mirage-dnshole/pull/14
[pr-qubes-mirage-firewall-241]: https://github.com/mirage/qubes-mirage-firewall/pull/241
[pr-qubes-mirage-firewall-242]: https://github.com/mirage/qubes-mirage-firewall/pull/242
[pr-qubes-mirage-firewall-243]: https://github.com/mirage/qubes-mirage-firewall/pull/243
[pr-qubes-mirage-firewall-244]: https://github.com/mirage/qubes-mirage-firewall/pull/244
[pr-qubes-qubes-release-38]: https://github.com/QubesOS/qubes-qubes-release/pull/38
[pr-qubes-vmm-xen-226]: https://github.com/QubesOS/qubes-vmm-xen/pull/226
[pr-qubes-vmm-xen-227]: https://github.com/QubesOS/qubes-vmm-xen/pull/227
[pr-qubes-vmm-xen-231]: https://github.com/QubesOS/qubes-vmm-xen/pull/231
[pr-stubdom-linux-78]: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78
[pr-qubes-zfs-5]: https://github.com/QubesOS/qubes-zfs/pull/5
[pr-qubes-windows-utils-11]: https://github.com/QubesOS/qubes-windows-utils/pull/11
[pr-qvm-create-windows-qube-102]: https://github.com/QubesOS/qvm-create-windows-qube/pull/102
[pr-whonix-installer-5]: https://github.com/Whonix/Whonix-Installer/pull/5

<!-- Bulletins and upstream advisories -->
[qsb-042]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-042-2018.txt
[qsb-047]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-047-2019.txt
[qsb-064]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-064-2021.txt
[qsb-071]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-071-2021.txt
[qsb-072]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-072-2021.txt
[qsb-073]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-073-2021.txt
[qsb-075]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-075-2022.txt
[qsb-078]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt
[qsb-082]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-082-2022.txt
[qsb-084]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt
[qsb-088]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt
[qsb-091]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-091-2023.txt
[qsb-092]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-092-2023.txt
[qsb-103]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-103-2024.txt
[qsb-111]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-111-2026.txt
[qsb-115]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-115-2026.txt
[qsb-119]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-119-2026.txt
[qsb-120]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-120-2026.txt
[qsb-124]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-124-2026.txt
[qsb-126]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt
[qsb-127]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt
[qsb-128]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt
[qsb-129]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt
[qsb-130]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt
[qsb-131]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt
[qsb-132]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt
[qsb-all]: https://github.com/QubesOS/qubes-secpack/tree/main/QSBs
[xen-devel-rfc]: https://lore.kernel.org/all/179702194587.2145632.16535361742872397876@proton.me/
[xen-devel-gnttab]: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01346.html
[xsa-544]: https://xenbits.xen.org/xsa/advisory-544.html
[xsa-546]: https://xenbits.xen.org/xsa/advisory-546.html
[xsa-tracker]: https://www.qubes-os.org/security/xsa/

<!-- Patches -->
[p-11315]: patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch
[p-11316]: patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch
[p-11318]: patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch
[p-11318-main]: patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-main.patch
[p-11319]: patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch
[p-11319-main]: patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch
[p-11321]: patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-r43.patch
[p-11321-main]: patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-main.patch
[p-11322]: patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-r43.patch
[p-11325]: patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch
[p-baremetal]: patches/verified/baremetal-and-community-20261211/README.md
[p-c1]: patches/verified/expansion/c1-top-community/README.md
[p-c2]: patches/verified/expansion/c2-community-vpn-mirage-hardening/README.md
[p-c3]: patches/verified/expansion/c3-community-salt-split-tools/README.md
[p-core-python]: patches/verified/core-python/README.md
[p-core-wg]: patches/verified/baremetal-and-community-20261211/04-qubes-core-wg-hardening-v2.diff
[p-e1]: patches/verified/expansion/e1-whonix-priv-browser/README.md
[p-e2]: patches/verified/expansion/e2-whonix-net-system/README.md
[p-e3]: patches/verified/expansion/e3-contrib-mirage/README.md
[p-e4]: patches/verified/expansion/e4-qubes-extra/README.md
[p-eco]: patches/verified/ecosystem-xenstored-20261211/README.md
[p-eco-queue]: patches/verified/ecosystem-xenstored-20261211/qubes-core-pr-queue/README.md
[p-final]: patches/verified/final-completion-20261212/README.md
[p-frontiers]: patches/verified/frontiers/README.md
[p-full-tcb]: patches/verified/full-tcb-20261210/README.md
[p-linux]: patches/verified/linux-kernel/README.md
[p-mic-01]: patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff
[p-mic-02]: patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff
[p-old-16]: patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch
[p-p1]: patches/verified/post-saturation/p1-xen-419/
[p-p2]: patches/verified/post-saturation/p2-linux-618/
[p-p3]: patches/verified/post-saturation/p3-qemu-902/
[p-p4]: patches/verified/post-saturation/p4-gui-x11/README.md
[p-p5]: patches/verified/post-saturation/p5-ipc-userspace/
[p-p6]: patches/verified/post-saturation/p6-qubesd-net-whonix/
[p-p4-dir]: patches/verified/post-saturation/p4-gui-x11/
[p-p6-readme]: patches/verified/post-saturation/p6-qubesd-net-whonix/README.md
[p-qemu-master]: patches/verified/qemu-upstream-master/README.md
[p-qwt]: patches/verified/qwt-win64-upstream/README.md
[p-s1]: patches/verified/saturation/s1-xen-boot/
[p-s2]: patches/verified/saturation/s2-qemu-stubdom/
[p-s3]: patches/verified/saturation/s3-linux-kernel/
[p-s4]: patches/verified/saturation/s4-dom0-wm-gui/
[p-s5]: patches/verified/saturation/s5-admin-salt-ansible-aem/
[p-s6]: patches/verified/saturation/s6-ipc-unpacker-usb-auth/
[p-s7]: patches/verified/saturation/s7-windows-tools-pvdrivers/
[p-s8]: patches/verified/saturation/s8-whonix-kicksecure/
[p-staging-03]: patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff
[p-userspace-c]: patches/verified/userspace-c/README.md
[p-v3]: patches/verified/expansion/v3-windows-gui/README.md
[p-xen-qemu]: patches/verified/xen-qemu/README.md

<!-- Proofs and screenshots -->
[proof-adv20]: proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md
[proof-arch-xorg]: proofs/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/README.md
[proof-arch-r43]: proofs/QubesOS__qubes-issues__11425-r43-still-fails/README.md
[proof-btrfs-lvm]: proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md
[proof-copy-out]: proofs/QubesOS__qubes-builderv2__copy-out-isolation/README.md
[proof-devuan-mail]: proofs/waterfish__allinone__mail-series/README.md
[proof-disp-mgmt]: proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md
[proof-dnshole-14]: proofs/palainp__qubes-mirage-dnshole__14/README.md
[proof-dracut-lvm]: proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md
[proof-extra-rpm-keys]: proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md
[proof-gnttab]: proofs/QubesOS__qubes-linux-kernel__gnttab-deferred-count/README.md
[proof-gnttab-flush]: proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md
[proof-gnttab-integ]: proofs/QubesOS__qubes-core-admin__gnttab-deferred-integ-test/README.md
[proof-host-git]: proofs/QubesOS__qubes-builderv2__host-git-config/README.md
[proof-hvm-netvm]: proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2/README.md
[proof-netvm-tests]: proofs/QubesOS__qubes-core-admin__netvm-change-tests/README.md
[proof-mirage-243-244]: proofs/mirage__qubes-mirage-firewall__243-244/README.md
[proof-oemdrv]: proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md
[proof-qports]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md
[proof-qvm-template]: proofs/QubesOS__qubes-core-admin-client__546-r3/README.md
[proof-remotevm]: proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md
[proof-split-gpg]: proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md
[proof-upgrade-lvm]: proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/README.md
[proof-usb-keyboard]: proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md
[proof-whonix-5]: proofs/Whonix__Whonix-Installer__5/README.md
[proof-11350]: proofs/QubesOS__qubes-issues__11350/README.md
[proof-712]: proofs/QubesOS__qubes-core-agent-linux__712/README.md
[proof-712-keyring]: proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/README.md
[proof-qwt-19]: proofs/QubesOS__qubes-core-agent-windows__19/README.md
[proof-qwt-20]: proofs/QubesOS__qubes-core-agent-windows__20/README.md
[proof-qwt-21]: proofs/QubesOS__qubes-core-agent-windows__21/README.md
[proof-qwt-gui-15]: proofs/QubesOS__qubes-gui-agent-windows__15/README.md
[proof-split-ssh]: proofs/QubesOS__qubes-app-linux-split-ssh__agent-filter/README.md
[proof-qvc-49]: proofs/QubesOS__qubes-video-companion__49/README.md
[proof-yubikey]: proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md
[proof-tcp-7]: proofs/Kicksecure__tor-control-panel__7/README.md
[proof-olc-6]: proofs/Kicksecure__open-link-confirmation__6/README.md
[proof-systemcheck-8]: proofs/Kicksecure__systemcheck__8/README.md
[proof-grub]: proofs/gnu-grub__grub__multiboot-xen-cmdline/README.md
[proof-mirage-qubes-84]: proofs/mirage__mirage-qubes__84/README.md
[proof-shared-folders]: proofs/Rudd-O__qubes-shared-folders__symlink-escape/README.md
[proof-shaker]: proofs/unman__shaker__git-repo-argument/README.md
[proof-ansible-qubes-23]: proofs/Rudd-O__ansible-qubes__23/README.md
[proof-qubes-pass]: proofs/Rudd-O__qubes-pass__passread-exit-status/README.md
[proof-qusal-147]: proofs/ben-grande__qusal__147/README.md
[proof-os-helper-2]: proofs/Gizooyx__qubes-os-helper__2/README.md
[proof-idd-11]: proofs/arkenoi__qubes-win-idd-driver__11/README.md
[proof-dispvm-fetch-2]: proofs/arkenoi__qubes-dispvm-fetch__2/README.md
[proof-qvm-create-102]: proofs/QubesOS__qvm-create-windows-qube__102/README.md
[proof-usbip]: proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md
[proof-xen-net]: proofs/linux__xen-net__e2e-2026-12-12/README.md
[proof-xen-blk]: proofs/linux__xen-blk__e2e-2026-12-12/README.md
[proof-sd-2071]: proofs/freedomofpress__securedrop-workstation__2071/README.md
[proof-kloak-60]: proofs/Whonix__kloak__60/README.md
[proof-screenshooter]: proofs/nil0x42__qubes-screenshooter__unstripped-send/README.md
[proof-keepass]: proofs/codewhitesec__qubes-keepass__xfce-window-id/README.md
[proof-heads-2280]: proofs/linuxboot__heads__2280/README.md
[proof-qubsd-14]: proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md
[proof-usbproxy-65]: proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md
[proof-1017]: proofs/QubesOS__qubes-core-admin__1017/README.md
[proof-aem-49]: proofs/QubesOS__qubes-antievilmaid__49/README.md
[proof-rust-vmm-1]: proofs/QubesOS__rust-vmm__1/README.md
[proof-gentoo-41]: proofs/QubesOS__qubes-gentoo__41/README.md
[proof-tb-grub-49]: proofs/TrenchBoot__grub__issue-49-qemu/README.md
[proofs]: proofs/README.md
[shots-42]: traces/42-shots/
[shots-43]: traces/43-shots/
[shots-366]: traces/screenshots/qui-devices-366/README.md

<!-- Reviews, ledgers and instruction-pointer proofs -->
[led-80]: verification/verified-patches/80-patch-neon-and-fable-review-2026-12-03.md
[led-expansion]: verification/verified-patches/expansion/README.md
[led-frontiers]: verification/verified-patches/frontiers/
[led-post]: verification/verified-patches/post-saturation/README.md
[led-saturation]: verification/verified-patches/saturation/README.md
[pc-ledger]: verification/pc-control-proofs/README.md
[pc-ledger-m]: verification/pc-control-proofs/README.md#2-12-obscure-indirect-pc-control-mechanisms-evaluated-m1m12
[pc-proof-19]: verification/pc-control-proofs/proofs/lane-19-chain-hvm-stubdom-xen-dom0.md
[pc-proof-20]: verification/pc-control-proofs/proofs/lane-20-chain-blkback-slub-reclaim-dom0.md
[pc-proof-21]: verification/pc-control-proofs/proofs/lane-21-chain-grant-p2m-dma-cross-qube.md
[pc-proof-24]: verification/pc-control-proofs/proofs/lane-24-chain-windows-qwt-and-restore-wyng.md
[pc-proof-26]: verification/pc-control-proofs/proofs/lane-26-chain-whonix-vpn-builderv2-supplychain.md
[pc-suite]: reproducers/pc-control-proofs/README.md

<!-- Other pages -->
[adv-history]: advisories/README.md#status-changes-by-date
[adv-remain]: advisories/README.md#withdrawn-claims-and-the-source-bugs-that-remain
[xen-mapping]: verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md
[audit]: audit/README.md
[candidates]: verification/maintainer-triage/candidates/README.md
[census]: verification/full-tcb-proof-2026-12-10/README.md
[coverage]: docs/coverage-ledger-2026-12-12.md
[doc-9717]: docs/qubes-issue-9717-dev-xen-permissions-research.md
[doc-audio]: docs/community-forum-audio-qube-policy-audit.md
[doc-baremetal]: docs/baremetal-xen-419-verification-2026-12-11.md
[doc-core-wg]: docs/community-qubes-core-wg-audit.md
[doc-devuan]: docs/community-devuan-template-audit.md
[doc-mirage]: docs/mirage-firewall-openbsd-flip-audit.md
[fourth-pass]: patches/fourth-pass/README.md
[docs-folder]: docs/
[input-div]: docs/audits/input-diversion-2026-12-18.md
[manifest]: docs/audit-completion-and-submission-manifest-2026-12-11.md
[manifest-late]: docs/audit-completion-and-submission-manifest-2026-12-11.md#late-12-december-to-14-december-2026
[patches]: patches/verified/README.md
[refresh-script]: tools/refresh_submissions.py
[refs-34]: verification/maintainer-triage/community-repos-2026-12-09-34repos.json
[refs-124]: verification/maintainer-triage/upstream-refs-2026-12-04-124repos.json
[refs-204]: verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json
[reproducers]: reproducers/README.md
[security]: SECURITY.md
[submissions]: docs/submissions.md
[tb-freeze]: docs/audits/tor-browser-preloaded-freeze-2026-12-18.md
[upstream-status]: advisories/UPSTREAM-STATUS.md
[traces]: traces/README.md
[triage]: verification/maintainer-triage/README.md
[uncovered]: docs/uncovered-territories-coverage-2026-12-12.md
[weak-54]: verification/full-tcb-proof-2026-12-10/weak_54_verified_inventory.json
[withdrawn]: patches/WITHDRAWN.md

Models used: text of this page by Claude Fable 5.2 and Claude Fable 5.1, with edits by Claude Opus 5.5 and cuts by GPT 6.3 Astra. Review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5. The 29 and 30 December entry and the proof bundle links were added by Claude Sonnet 5.5, and Gemini 4 Carbon reviewed that text across model families. The wave 21 paragraph, table and index row, and the companion-bundle row and paragraph, were added by Claude Sonnet 5.5, and Gemini 4 Carbon reviewed them across model families. Claude Sonnet 5.5 added the wave 22 paragraphs, bundle table and audit index row, and Gemini 4 Carbon reviewed them across model families. Claude Sonnet 5.5 added the wave 23 paragraphs, bundle table and audit index row, and Gemini 4 Carbon reviewed them across model families.

Written with AI assistance.
