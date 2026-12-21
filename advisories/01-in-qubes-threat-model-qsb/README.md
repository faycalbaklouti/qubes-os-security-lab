# Reports about Qubes isolation

This folder lists the active reports. In each one the attacker is a compromised qube that controls its own software, or in the first report a compromised stubdomain. It acts against a protection that dom0, Xen or a net qube provides. The table identifies assisted live tests on Qubes OS 4.3.2. None of these pages is an official Qubes Security Bulletin. Start with the [ranked overview][overview] or the [tested workarounds][workarounds]. Retracted pages moved to [`../retracted/`][retracted] on 12 December 2026.

This audit used third-party AI services. Material shared with them and published here cannot be treated as confidential. The [security and disclosure guidance][security] explains this.

## The reports, most important first

Fix status is as of 21 December 2026. Each report below includes traces, upstream status and the fix.

| Advisory and impact in plain English | How it was proven | Verified fix |
|---|---|---|
| [`00a-HIGH`][a00a]: a stubdomain under attacker control lets its qube keep a host page mapped after Xen gave the page to another qube. | Live, [Trace 23][t23]. The dom0 code execution was shown only with a test helper in dom0. | A patch that was booted and tested live, [Trace 33][t33]. No Qubes package has it. |
| [`04-HIGH`][a04]: a named disposable loses its inherited firewall rule when `qubesd` restarts. | Live, [Trace 10][t10] | A patch tested live, [Trace 28][t28]. The upstream pull request is open. |
| [`01-HIGH`][a01]: dom0 uses freed kernel memory when a block device is torn down. | Live, [Trace 17][t17], with a test disk that the lab delayed. | Fixed by [QSB-129][qsb129] in three versions of the Linux kernel packages, such as `6.18.66-2`. Fixed kernels for all three series, including `6.18.68-1`, reached stable on 20 December 2026. |
| [`02-HIGH`][a02]: a qube hides the colored border of its popup windows. | Live on the dom0 display, [Trace 29][t29] | Fixed by [QSB-128][qsb128] in version 4.3.20 of the GUI daemon, in the stable repositories since 16 December 2026. |
| [`05-HIGH`][a05h]: a qube keeps receiving microphone audio after the microphone is detached. | Live on bare metal, [Trace 57][t57] | A patch tested on bare metal. The upstream pull request is open. |
| [`05-MEDIUM`][a05m]: a temporary firewall rule stays active after it expired, if `qubesd` restarted before. | Live, [Trace 11][t11] | An earlier revision of the patch was tested live, [Trace 28][t28]. The upstream pull request is open. |
| [`07-MEDIUM`][a07]: tightening the firewall of a running qube can leave existing connections open. | Live, [Trace 12][t12] | A patch tested live, [Trace 28][t28]. The upstream pull request is open. |
| [`08-MEDIUM`][a08]: a qube hides the name in its title bar and three sides of its window frame. | Live in an assisted test, [Trace 42][t42] | Fixed by [QSB-132][qsb132] in version 4.3.21 of the GUI daemon. It is only in security-testing and current-testing. |
| [`06-MEDIUM`][a06]: a qube crashes its net qube through a race in the netback driver. | Live, [Trace 25][t25]. Only the crash was shown. | Fixed by [QSB-129][qsb129] in the kernel versions listed for it below, such as `6.18.66-2`. By default, net qubes boot kernels that dom0 provides. Fixed kernels for all three series, including `6.18.68-1`, reached stable on 20 December 2026. |

## Official Qubes bulletins related to this audit

Four Qubes Security Team bulletins cover active reports in this audit. The first two were checked on 8 December 2026. QSB-129 followed on 11 December 2026 and QSB-132 on 17 December 2026.

| Bulletin | What it covers, and the fixed version |
|---|---|
| [QSB-128][qsb128], "Colored frame bypass on certain windows" | [`02-HIGH`][a02], qubes-issues#11316. It credits faycalbaklouti. Fixed in `qubes-gui-daemon` 4.3.20. |
| [QSB-127][qsb127], "Global clipboard injection" | The clipboard injection in [`04-MEDIUM`][f02a04] of folder `02`. It credits hippalecryon first, then faycalbaklouti. Fixed in `qubes-gui-daemon` 4.3.20. |
| [QSB-129][qsb129], for XSA-544 and XSA-546 | [`01-HIGH`][a01], qubes-issues#11315, and [`06-MEDIUM`][a06], qubes-issues#11328. Fixed in the Linux kernel packages `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. |
| [QSB-132][qsb132], "Override-redirect window state confusion for minimized windows" | [`08-MEDIUM`][a08], qubes-issues#11351. Fixed in `qubes-gui-daemon` 4.3.21. |

The QSB-127 page stays in folder `02` to preserve links and because this audit showed the bug only in a test harness, not live.

QSB-129 covers advisories of the Xen Project. XSA-546 credits Jiwoo Kim, and XSA-544 credits nobody.

## Details for each report

### 00a-HIGH: the Xen `ioreq` page lifetime

A compromised device-model stubdomain made Xen free a host page while the HVM qube it serves kept the page mapped read-write. After Xen reassigned the page, that qube could still read and write it. The test used the stubdomains `sys-usb-dm` and `sys-net-dm`. The page moved between `sys-usb` and `sys-net`. The dom0 code execution was shown only with a test helper in dom0. [Trace 23][t23] is the run before the fix and [Trace 33][t33] the run after it.

The fix is [`11325-xen-419-ioreq-p2m-uaf.patch`][p11325]. It was booted and verified live. In Trace 33 the probe reported `PROBE_MAPPED=0` from dom0 and from both stubdomains. The patch supersedes the snapshot [`01-xen-419`][p01xen]. It is not part of the Xen `4.19.6-7` / QSB-126 update, which adds only XSA-543. It is also missing from the two updates of 15 December 2026, Xen 4.19.6-8 for QSB-130 and 4.19.6-9 for QSB-131.

Upstream:

- [`qubes-issues#11325`][i11325] is the issue. The finding was reported to `security@xenproject.org` on 2 December 2026, with follow-ups on 10 and 21 December. The team hadn't answered the first two when the third went out.
- [`qubes-vmm-xen#227`][pr227] was declined: "we will apply the official patch when available".
- The duplicate [`qubes-vmm-xen#228`][pr228] was opened on 11 December 2026 and closed by this audit on 12 December 2026 with an apology.
- An [RFC patch][rfc11325] was posted publicly to xen-devel on 11 December 2026.

### 04-HIGH: the disposable firewall

A named disposable lost its inherited `0 drop` firewall rule after `qubesd` restarted. Started again, it leaked outbound HTTP packets (`HTTP=200`). [Trace 10][t10] is the run before the fix and [Trace 28][t28] the run after it.

The fix is [`11318-qubes-core-admin-dispvm-firewall-{main,r43}.patch`][corepy]. It was verified live: `0 drop` was preserved across a `qubesd` restart in Trace 28. A [direct-save workaround][workarounds] exists. The [old patch 03][p03] is withdrawn.

Upstream, [`qubes-issues#11318`][i11318] and the pull request [`qubes-core-admin#1000`][pr1000] were open on 18 December 2026. ben-grande reviewed the pull request on 16 December 2026, and a revised version went out the same day.

### 01-HIGH: the `xen-blkback` use after free in dom0

On block-device teardown with delayed in-flight I/O, dom0 freed `xenbus_device`. It then dereferenced that freed pointer twice in `__unbind_from_irq()`. Zero slab reclaims and no dom0 code execution occurred. [Trace 17][t17] is the run before the fix and [Trace 34][t34] the run after it.

This repository's fix is [`11315-linux-xen-blkback-events-uaf.patch`][p11315]. It was booted and verified live: `W2_POINTER_MATCHES count=0` on the booted `6.18.65-patched` kernel in Trace 34. It supersedes the draft [`01-linux-xen-blkback`][p01blk].

Upstream, [`qubes-issues#11315`][i11315] was closed as completed on 10 December 2026. The Xen advisory is XSA-544, which says the issue was "disclosed in public". No credit is claimed here. The pull request [`qubes-linux-kernel#1426`][pr1426] was merged, in `6.18.66-2`. The Qubes bulletin is [QSB-129][qsb129].

### 02-HIGH: the border of popup windows

A compromised qube hid the mandatory 2-pixel colored Qubes border on raised `override_redirect=1` popup windows: `0/1264` red border pixels. [Trace 29][t29] records the runs before and after the fix on the live dom0 display `:0`. [Trace 16][t16] is an Xvfb run.

This repository's fix is [`11316-qubes-gui-daemon-override-redirect-border-{main,r43}.patch`][userc]. It was verified live: `0/1264 -> 1264/1264` red border pixels on the live dom0 display in Trace 29. This patch is for `<= v4.3.18` trees only.

Upstream fixed the bug on 5 December 2026, with the Qubes bulletin [QSB-128][qsb128]. `QubesOS/qubes-gui-daemon` merged its own `border-bypass` fix into two branches:

| Branch | Commit |
|---|---|
| `main` | `4d8c2519ec` |
| `release4.3`, tag `v4.3.20` | `0542143e1b` |

`qubes-gui-daemon-4.3.20-1.fc41` reached the stable current repository on 16 December 2026 ([updates-status#7078][us7078]). The upstream fix in `4.3.20` was also checked again live on the dom0 display, in an assisted test: `0/1264 -> 1264/1264` in [Trace 43][t43], part A. The issue is [`qubes-issues#11316`][i11316].

### 05-HIGH: microphone capture after the detach

`qvm-device mic detach` reported the microphone as detached. A compromised qube kept the PipeWire capture in dom0 open by throttling or pausing its reads on Xen vchan port 4714. In two runs it received 881,856 B and 881,852 B of `0x5A` PCM audio that was played after the detach, 5.00 s each. [Trace 57][t57] records the runs before and after the fix on bare-metal Qubes OS 4.3.2. A later series of runs saw such audio in 1 of 6 runs, and the advisory reports both.

The first version of the fix is [`01-qubes-gui-daemon-pacat-mic-detach.diff`][pmic1], verified on bare metal and under ASan/UBSan. In Trace 57 it gave 0 B of post-detach PCM, and the status key `/audio-input/test-vm` went to 0 in 78.1 to 83.7 ms. The full patch is [`02-...diff`][pmic2]. A [self-check and reset workaround][wmic] exists.

The issue upstream is [`qubes-issues#11368`][i11368]. The PGP-signed pull request [`qubes-gui-daemon#198`][pr198] is open. Since 16 December 2026 it carries a revised commit, which was tested on bare metal in its [own record][proof198r].

### 05-MEDIUM: the expired firewall rule

`qubesd` restarted before a timed `expire=` allow rule expired. The firewall qube then kept allowing traffic past the deadline, even though `qvm-firewall` showed `0 drop`. [Trace 11][t11] is the run before the fix and [Trace 28][t28] the run after it.

The fix is [`11319-qubes-core-admin-firewall-expire-reload-{main,r43}.patch`][corepy]. An earlier revision, which still applied on its own, was verified live in Trace 28. The current files need earlier patches first. A [resync workaround][workarounds] exists. The [old patch 03][p03] is withdrawn.

Upstream, [`qubes-issues#11319`][i11319] and the pull request [`qubes-core-admin#999`][pr999] were open on 18 December 2026.

### 07-MEDIUM: firewall tightening

After the firewall of a running qube was tightened, an ICMP `ping` that was already running continued to receive replies. The `conntrack` entries of a TCP port range remained open too. [Trace 12][t12] is the run before the fix and [Trace 28][t28] the run after it.

The fix is [`11321-qubes-core-agent-linux-conntrack-tightening-{main,r43}.patch`][corepy]. It was verified live: `dport=18080` and ICMP entries were evicted, with `delta=0` replies in Trace 28. A [`conntrack -D` workaround][workarounds] exists. The [old patch 05][p05] is withdrawn.

Upstream, [`qubes-issues#11321`][i11321] and the pull request [`qubes-core-agent-linux#704`][pr704] were open on 18 December 2026.

### 08-MEDIUM: the qube name and three frame sides hidden

A compromised qube made one of its own windows cover the `[qube-name]` text of its title bar, and the colored frame on its left, right and bottom sides, on the default Xfce desktop. Only a 9-pixel band in the qube's color stayed visible at the top. The test was assisted: a test program replaced the GUI agent in the qube, and in four of the five runs `qubes-guid` was started by hand. [Trace 42][t42] records the runs before and after the fix on the live dom0 display `:0`, with [screenshots][shots42].

This repository's fix is commit 1/2 of [`p4-gui-x11/`][p4], the first version of the pull request [`qubes-gui-daemon#193`][pr193]. Trace 42 compares builds of 4.3.18 and 4.3.20 live, in an assisted test: 5 of 5 faulty before, 0 of 5 after. Two models reviewed the code. `qubes-gui-daemon` 4.3.20, the QSB-128 update, does not fix it.

A [`qvm-features` workaround][w182] exists. It was tested live on stock 4.3.18 in Trace 42, and on the unpacked 4.3.20 in [Trace 43][t43], part B.

Upstream, marmarek merged the third version of the pull request on 17 December 2026, which was tested on bare metal in its [own record][proof193r4]. [`qubes-issues#11351`][i11351] is closed. The Qubes bulletin is [QSB-132][qsb132] of 17 December 2026. It names `qubes-gui-daemon` 4.3.21 as the fix, which on 18 December 2026 was only in security-testing and current-testing.

The severity in this repository is MEDIUM. The upstream priority is `P: critical`, set by the Qubes maintainers, and the titles are tagged `[sec:high]`. Two models reviewed the placement, and both said "promote, MEDIUM".

### 06-MEDIUM: the net qube crash

An isolated guest made the kernel of its throwaway net qube hit a `BUG` on `list_del` and panic. The bug is in the driver `xen-netback`. This audit showed only the loss of availability, with no code execution and no dom0 escape. [QSB-129][qsb129] says: "this could allow the backend to be compromised, but the most probable outcome is a crash." [Trace 25][t25] is the run before the fix. [Trace 27][t27], after the fix, recorded 10,000 rounds on each of two queues.

This repository's fixes are the split patches [`11328a` to `11328c`][linuxk]. Trace 27 tested the multicast race live with all three patches installed: 2 x 10,000 rounds with `rc=0`, `count=0` and 3/3 ICMP replies. The other two fixes were checked with harnesses only. The [old patch 16][p16] is withdrawn.

Upstream, XSA-546 was applied in the three QSB-129 kernel packages, such as `6.18.66-2`, built from `qubes-linux-kernel`. XSA-547 came with the Linux `stable` updates instead. Linux 6.18.68, 7.3.9 and 6.12.122 contain it, and their Qubes packages, such as `6.18.68-1`, reached the stable repository on 20 December 2026. The Qubes bulletin is [QSB-129][qsb129]. [`qubes-issues#11328`][i11328] was closed as completed on 12 December 2026. XSA-546 notes that it was "(also) reported in public", and no credit is claimed here.

## Closest official Qubes bulletins

These bulletins are precedents for the kind of bug in each report. Four reports now also have a bulletin of their own: 01-HIGH, 02-HIGH, 06-MEDIUM and 08-MEDIUM.

| Report | Bulletins |
|---|---|
| `00a-HIGH` | [QSB-125][qsb125]: XSA-535, a freed page that a guest could still reach |
| `01-HIGH` | [QSB-129][qsb129] now covers this bug itself (XSA-544). An earlier precedent is [QSB-064][qsb064]: XSA-365, `blkback`. |
| `02-HIGH` | [QSB-128][qsb128] is the Qubes bulletin for this bug. It is dated 5 December 2026, fixed in `qubes-gui-daemon` 4.3.20, and credits `faycalbaklouti`. Earlier precedents are [QSB-026][qsb026] and [QSB-072][qsb072]: windows without the colored border. |
| `04-HIGH`, `05-MEDIUM`, `07-MEDIUM` | [QSB-047][qsb047]: network limits that do not take effect. QSB-047 was about disposables. |
| `06-MEDIUM` | [QSB-129][qsb129] now covers this bug itself (XSA-546). Earlier precedents are [QSB-042][qsb042] and [QSB-092][qsb092]: a qube attacking the `netback` driver of its net qube. |
| `08-MEDIUM` | [QSB-073][qsb073]: "hiding some sides is possible", on Xfce, the same kind of effect. [QSB-072][qsb072] and [QSB-128][qsb128] are more than this issue: no frame in the qube's own color at all. [QSB-132][qsb132] of 17 December 2026 is the Qubes bulletin for this bug, fixed in `qubes-gui-daemon` 4.3.21. |

## Code execution: what was checked

[Trace 46][t46] was recorded on 10 December 2026, and all 31 of its proof suites passed. After the fixes, its models and binaries report `PC_CONTROLLED = 0` for the analyzed findings of the pages that were in this folder then. The run covered eight of the active reports above and six reports now in [`../retracted/`][retracted]. The microphone report [`05-HIGH`][a05h] was added the following day. The [proof ledger][pcledger] has the results, and a [runnable suite][pcsuite] repeats them.

<details>
<summary>The state before the fixes, page by page</summary>

Before the fixes, two pages involve a writable page that stays reachable across domains (`Class D`):

- [`00a-HIGH`][a00a] was demonstrated live only with lab assistance for the page placement. The 11 `ioreq` symbols have `0` indirect branches. Heap reuse in the hypervisor under `!SEPARATE_XENHEAP` was not tested.
- The retracted page [`00c-CRITICAL`][r00c] concerns the defect that this repository's patch `11327-01` fixes, which is upstream XSA-543 / QSB-126. A stale writable grant mapping was modeled (`classD_grantor_canary = 1` in Proof 17e) and not tested live here.

[`01-HIGH`][a01] has `0` indirect calls across all 109 functions in `xen-blkback.ko`, and in `__unbind_from_irq` / `handle_irq_for_port` in `events_base.o`. The SLUB freeptr at `+512` is disjoint from `+960`/`+964`. The decrement at `+960` is bounded by the frontend queues, `<= num_online_cpus()`. Increments of the upper word wrap out of the kernel `.text`. A PV dom0 has no hardware SMEP, so lower-half targets fault only when they are unmapped or NX.

[`06-MEDIUM`][a06] traps on `ud2` (`CONFIG_LIST_HARDENED=y`) with `0` indirect calls.

[`02-HIGH`][a02] and [`08-MEDIUM`][a08] are logic bugs in how the GUI daemon handles window borders and frames. [`04-HIGH`][a04], [`05-MEDIUM`][a05m] and [`07-MEDIUM`][a07] are logic bugs in Python, and so is the retracted [`03-HIGH`][r03]. The retracted [`06-MEDIUM`][r06] is a logic bug in `nf_tables`. All of them have `PC_CONTROLLED = 0` before and after the fixes.

</details>

## Retracted pages

These pages claimed more than was shown. They are now in [`../retracted/`][retracted]. Narrower source patches for the underlying defects are verified.

| Retracted page | What was retracted, and what remains |
|---|---|
| [`03-HIGH`][r03], the assisted backup-restore demonstration, [`qubes-issues#11317`][i11317] | The claim of an unassisted path from the archive to a child qube is retracted ([bounded note][n11317]). The narrower source defects have patches, described below the table. |
| [`06-MEDIUM`][r06], the uplink forwarding of a user-created VPN qube, [`qubes-issues#11320`][i11320] | Moved to the scope of [user-created VPN qubes][vpn03]. The standalone `iifgroup 1` patches for `main` and `r43` are in the [core Python patches][corepy], named `11320-qubes-core-agent-linux-nft-uplink-forward`. [Trace 28][t28] shows their IPv4 rule loaded live, with no traffic test of it. |
| [`00b`][r00b], the QEMU stubdomain, [`qubes-issues#11326`][i11326] | The exploit chain against a default installation is retracted ([QEMU/Linux correction][nqemu]). |
| [`00e`][r00e], the reverse boundary, [`qubes-issues#11329`][i11329] | The exploit chain against a default installation is retracted ([QEMU/Linux correction][nqemu]). |
| [`00c`][r00c] and [`00f`][r00f], Xen, [`qubes-issues#11327`][i11327] | The exploit chains against a default installation are retracted ([Xen notes][nxen]). |

For the first row, split patches that were verified live cover all three narrower source defects in `qubes-core-admin` and `admin-client`. They are `11317a` to `11317d` in the [core Python patches][corepy], with [Trace 31][t31].

The last three rows have replacement patches for all 16 underlying C source defects. The patches compile with `-Werror` and are verified under ASan/UBSan. They are in [`patches/verified/xen-qemu/`][xenqemu] and [`patches/verified/linux-kernel/`][linuxk]. [Trace 32][t32] and [Trace 35][t35] booted patched builds of the hypervisor `xen.gz`, of the C xenstored and of the `6.18.65-patched` kernels.

Upstream, XSA-543 of 3 December 2026 covers the grant-unmap part of `00c`, which the patch `11327-01` of this repository fixes. Its Qubes bulletin is [QSB-126][qsb126] of 4 December 2026, with Xen `4.19.6-7`. XSA-552 of 15 December 2026 covers the race on the vCPU time area of `00c`, which the patch `11327-02` fixes. The same day, Qubes OS published [QSB-131][qsb131] for it, with the fix in its Xen package 4.19.6-9, which reached the stable repository on 20 December 2026. The page [`00f`][r00f] lists the advisories for the other Xen defects. The claims of this audit stay retracted.

## Provenance

The [maintainer evidence matrix][matrix] and the historical ledgers record the full provenance: the [fourth pass][ledger4], the [third pass][ledger3] and the [second pass][ledger2].

[overview]: ../../README.md
[workarounds]: ../WORKAROUNDS.md
[retracted]: ../retracted/README.md
[security]: ../../SECURITY.md
[a00a]: 00a-HIGH-xen-ioreq-p2m-host-page-uaf.md
[a01]: 01-HIGH-dom0-kernel-xen-blkback-uaf.md
[a02]: 02-HIGH-gui-daemon-override-redirect-border-bypass.md
[a04]: 04-HIGH-named-disposable-loses-inherited-firewall.md
[a05h]: 05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md
[a05m]: 05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md
[a06]: 06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md
[a07]: 07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md
[a08]: 08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md
[f02a04]: ../02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md
[r00b]: ../retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md
[r00c]: ../retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md
[r00e]: ../retracted/RETRACTED-00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md
[r00f]: ../retracted/RETRACTED-00f-HIGH-xen-ring-minus-1-guest-host-panics.md
[r03]: ../retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md
[r06]: ../retracted/RETRACTED-06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md
[vpn03]: ../03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md
[t10]: ../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt
[t11]: ../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt
[t12]: ../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt
[t16]: ../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt
[t17]: ../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt
[t23]: ../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt
[t25]: ../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt
[t27]: ../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt
[t28]: ../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt
[t29]: ../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt
[t31]: ../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt
[t32]: ../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt
[t33]: ../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt
[t34]: ../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt
[t35]: ../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt
[t42]: ../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt
[t43]: ../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt
[t46]: ../../traces/46-pc-register-control-absence-and-boundary-proofs.txt
[t57]: ../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt
[shots42]: ../../traces/42-shots/
[p11325]: ../../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch
[p01xen]: ../../patches/fourth-pass/01-xen-419-ioreq-p2m-uaf.patch
[p11315]: ../../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch
[p01blk]: ../../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch
[p03]: ../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch
[p05]: ../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch
[p16]: ../../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch
[p4]: ../../patches/verified/post-saturation/p4-gui-x11/README.md
[pmic1]: ../../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff
[pmic2]: ../../patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff
[corepy]: ../../patches/verified/core-python/README.md
[userc]: ../../patches/verified/userspace-c/README.md
[linuxk]: ../../patches/verified/linux-kernel/README.md
[xenqemu]: ../../patches/verified/xen-qemu/README.md
[wmic]: ../WORKAROUNDS.md#24-bare-metal-microphone-detach-check-11368-opt-in-guivm-ask-scope-11367-qubes-core-wg-devuan-6--30-sys-audiopolicy-11-december-2026
[w182]: ../WORKAROUNDS.md#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01
[i11315]: https://github.com/QubesOS/qubes-issues/issues/11315
[i11316]: https://github.com/QubesOS/qubes-issues/issues/11316
[i11317]: https://github.com/QubesOS/qubes-issues/issues/11317
[i11318]: https://github.com/QubesOS/qubes-issues/issues/11318
[i11319]: https://github.com/QubesOS/qubes-issues/issues/11319
[i11320]: https://github.com/QubesOS/qubes-issues/issues/11320
[i11321]: https://github.com/QubesOS/qubes-issues/issues/11321
[i11325]: https://github.com/QubesOS/qubes-issues/issues/11325
[i11326]: https://github.com/QubesOS/qubes-issues/issues/11326
[i11327]: https://github.com/QubesOS/qubes-issues/issues/11327
[i11328]: https://github.com/QubesOS/qubes-issues/issues/11328
[i11329]: https://github.com/QubesOS/qubes-issues/issues/11329
[i11351]: https://github.com/QubesOS/qubes-issues/issues/11351
[i11368]: https://github.com/QubesOS/qubes-issues/issues/11368
[pr193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[pr198]: https://github.com/QubesOS/qubes-gui-daemon/pull/198
[pr227]: https://github.com/QubesOS/qubes-vmm-xen/pull/227
[pr228]: https://github.com/QubesOS/qubes-vmm-xen/pull/228
[pr704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[pr999]: https://github.com/QubesOS/qubes-core-admin/pull/999
[pr1000]: https://github.com/QubesOS/qubes-core-admin/pull/1000
[pr1426]: https://github.com/QubesOS/qubes-linux-kernel/pull/1426
[rfc11325]: https://lore.kernel.org/all/179702194587.2145632.16535361742872397876@proton.me/
[qsb026]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-026-2016.txt
[qsb042]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-042-2018.txt
[qsb047]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-047-2019.txt
[qsb064]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-064-2021.txt
[qsb072]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-072-2021.txt
[qsb073]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-073-2021.txt
[qsb092]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-092-2023.txt
[qsb125]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-125-2026.txt
[qsb126]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt
[qsb127]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt
[qsb128]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt
[qsb129]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt
[qsb131]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt
[qsb132]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt
[us7078]: https://github.com/QubesOS/updates-status/issues/7078
[proof198r]: ../../proofs/QubesOS__qubes-gui-daemon__198-revision/README.md
[proof193r4]: ../../proofs/QubesOS__qubes-gui-daemon__193-r4/README.md
[n11317]: ../../verification/maintainer-triage/11317-bounded-restore-observation.md
[nqemu]: ../../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md
[nxen]: ../../verification/maintainer-triage/11327-bounded-xen-source-notes.md
[pcledger]: ../../verification/pc-control-proofs/README.md
[pcsuite]: ../../reproducers/pc-control-proofs/README.md
[matrix]: ../../verification/maintainer-triage/README.md
[ledger4]: ../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md
[ledger3]: ../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md
[ledger2]: ../../verification/adversarial-review/07-second-pass-hostile-review.md

Models used: text by Claude Fable 5.2, with edits by Claude Opus 5.5. Each report names the models of its own steps. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
