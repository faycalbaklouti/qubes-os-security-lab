# HW-AMD1BM-20261217: hardware-only checks on the bare-metal AMD Zen 5 host (17 Dec 2026)

All four checks of the brief ran on amd1bm, a bare-metal Qubes OS 4.3.2 host with an AMD Ryzen 7 9700X (Zen 5), Xen 4.19.6-9, KSM off. Lazy FPU switching leaks the previous qube's AVX-in-use state on real Zen 5 too, for PVH, HVM and PV, and `spec-ctrl=eager-fpu=1` removes it. That option made no measured load slower, and it made two loads faster. On real SVM, NPT and AMD-Vi, the XTF suite found no failure. The XSA-538 bounds test fails on the unfixed 4.19.6-7 and passes on 4.19.6-9. Both reported MSI-X bugs reproduce on bare metal. The BMC's virtual USB devices weren't available, so row 11's USB/IP checks couldn't run. A host reset during the physical xHCI passthrough turned out to match the open qubes-issues#8322. Nothing was queued. The host is back on its default command line with no test qube left.

**New security issue: none.** The lazy-FPU signal is advisory 77 and our #11369 comment, now confirmed on real AMD hardware. The MSI-X results are EXP-U55-01 and EXP-U55-02, already mailed to security@xenproject.org on 17 Dec. The xHCI host resets are a reliability problem that only dom0 can start, related to the user-reported qubes-issues#8322. Details are in `proof-for-publish/QubesOS__qubes-issues__amd-zen5-xhci-usb-qube/`.

Paths below are relative to `/srv/qubes-lab/runs/completion-20261212/HW-AMD1BM-20261217/` on aws.

## One row per check

| # | Check | What ran | Result | Evidence | Still needs hardware we don't have |
|---|---|---|---|---|---|
| 1 | Lazy FPU on real AMD (brief item 1; plan row 5) | The recheck's `xin_rx`/`burst_tx` set with two PVH qubes pinned to pCPU 4: 7 covert and passive runs, plus 4 runs with the sender kept runnable. The same with HVM qubes (4 runs). The nested record's raw `xl create` probe in PVH and PV. Stock boot (lazy), then a one-time boot with `spec-ctrl=eager-fpu=1`. The 7-run set repeated on 2 more stock boots and 1 more eager boot | Holds on real Zen 5. Lazy, the default: 64/64 payload bits at 20 bit/s in PVH and 63/64 in HVM; passive AVX2 and OpenSSL SHA-512 20/20 windows with no false positive; raw PVH and PV 47.4% of reads, 19/19 slots. In total 2,739,147,436 of 15,431,609,147 reads in 34 runs over 3 lazy boots. Eager: 0 of 11,152,328,511 reads in 24 runs over 2 eager boots. Qubes have XCR0 0x2e7 (PKRU), raw PV 0xe7; the signal shows with both | `proof-for-publish/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/` (README, results.md, logs/, raw-domains/, src/) | Other AMD generations on bare metal (Zen 2 to 4); Intel parts outside family 6. Register contents were not tested (the probe reads XINUSE bits only) |
| 2 | Cost of `eager-fpu=1` on AMD (brief item 2) | 5 boots, alternating: lazy, eager, lazy, lazy, eager. Each ran the recheck's cost set: dom0 hypercalls 7 runs, 90 qrexec calls, 5 x 1 GiB qrexec, 3 qube starts. Also a qube-to-qube qrexec ping-pong, 10 runs of 20,000 round trips, pinned to one pCPU and unpinned. And FPU loads with 5 runs each: AVX2 and AVX-512 alone, two AVX loops sharing a pCPU, AVX-512 next to a waking qube. Under ondemand, then under the performance governor. Welch 95% intervals over boot means (3 vs 2) and over pooled runs | Two loads differ beyond the between-boot interval, both faster with eager: ping-pong on one pCPU -2.75% (-4.79 to -1.85 us; -2.59% under performance), and two AVX-512 loops on one pCPU +0.76% blocks (+0.08 to +0.32 M; +0.73% under performance). For every other load the interval includes zero: unpinned ping-pong, dom0 qrexec call, bulk qrexec, qube start, hypercalls, AVX alone, AVX2 shared, the waking qube. Numbers only, no conclusion beyond them | `proof-for-publish/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/` (README, cost-table.md, cost.json, logs/, src/) | Other AMD generations; qubes with more than one vCPU and loads with many qubes; power use |
| 3a | SVM and NPT (plan rows 1 and 3, section 3.1) | Upstream XTF `453490df6f65`, categories functional, xsa and special, all environments and variations. 132 runs, HVM environments as PVH, on the shipped 4.19.6-9 | 76 SUCCESS, 27 SKIP (18 need `hvm_fep`, 9 other), 1 ERROR (xsa-255 needs grant table v2, which the build doesn't offer), 0 FAILURE, 28 can't run on this build (20 PV32, 5 shadow paging, 3 xsa-472 need Viridian). No host crash | `proof-for-publish/QubesOS__qubes-vmm-xen__4.19.6-9-amd-zen5-svm-npt/xtf/` (summary.md lists each non-pass) | None for SVM/NPT. The `hvm_fep` tests need a debug hypervisor build, which wasn't booted on bare metal by choice |
| 3b | XSA-538 class on real NPT (EXP-U68's emulator-only arm) | EXP-U68's `gfn-bounds` XTF test, unchanged, as a 32 MiB PVH domain. Shipped 4.19.6-9 on the stock boot, and the signed 4.19.6-7 hypervisor (rpm -K OK, key 7f3fada4) on a one-time boot | 4.19.6-9: all 5 ops rejected, `max_gpfn` stays 0xfefff, SUCCESS. 4.19.6-7: 5 of 5 ALIASED, `max_gpfn` 0x800000000000120, FAILURE, the same as Bochs. 32-bit: SUCCESS on both. Own-p2m effect only, no host effect | `proof-for-publish/QubesOS__qubes-vmm-xen__4.19.6-9-amd-zen5-svm-npt/gfn-bounds/` | The IOMMU half of XSA-538 needs a device that the test domain can drive to DMA (not attempted). The rebuilt rev538 arm was not booted: a self-built hypervisor that fails to boot could leave the host down, since aws2 can't power-cycle it |
| 3c | AMD-Vi with a spare MSI-X function (plan row 3, section 3.1) | I210 port 2 (07:00.0, 5 MSI-X vectors) in a throwaway HVM net qube (2 vCPUs, stub domain). Stale entry: the EXP-U55-ver run02 sequence with dom0 as the new owner. Race: published `msix-race.c` (1 reader, 300 s budget) twice, and a control arm whose reader reads BAR0 STATUS instead of the table | Stale entry (EXP-U55-02) reproduced: after `xl pci-detach -f` the old owner read dom0's live mask bits (0,0,0,0) and masked dom0's IRQ 116-119 (`G/1`). dom0's igb logged `NETDEV WATCHDOG ... transmit queue 1 timed out 5008 ms` and `Reset adapter`, and the unmask restored the interrupts. Race (EXP-U55-01): the host restarted 2 of 2 times, 17 to 27 s and about 3 s in; the control ran 0 of 1 times, with no restart in 303 s (4,941 toggles, 211,170,145 reads) at the same toggle rate. The first stale run is invalid: dom0 couldn't bind igb because `driver_override=pciback` was left set | `proof-for-publish/xenproject__xen__msix-bare-metal-amd-vi/` | None. Remainders: the Xen crash message, which needs the SOL capture from the workstation (`sol-capture.sh`), and a guest as the new owner |
| 4 | Row 11: USB behind qvm-usb with a physical xHCI (brief item 4) | BMC check: lsusb, port connect types and the in-band IPMI state on all 3 controllers. Passthrough of xHCI 08:00.3 (the two on-board Genesys hubs) to a throwaway HVM USB qube: first try, a stepwise retest with fsynced markers, 1 s ring snapshots and the BMC watchdog, and a one-time boot with `xhci_pci` blacklisted so that dom0 never drives the controller | No BMC virtual device on any bus; all root ports `hotplug`. The BMC presents them only during a KVM or virtual-media session through the OVH account, so row 11's USB/IP checks (qvm-usb attach of a device) couldn't run. Passthrough: the host reset 2 of 2 times at the USB qube start when dom0's xhci_hcd had driven the controller in that boot. Stages that passed first: dom0 release to pciback, pm reset, and Xen AMD-Vi assignment to a PV test domain. With dom0 never driving the controller, the qube started in 8 s, its xhci_hcd bound with MSI-X (92 interrupts), both hubs enumerated, `qubes-usb-proxy-4.3.6` present, `qvm-usb list` rc 0, clean shutdown. This matches qubes-issues#8322 (open, user-reported, Ryzen 7000), where the `qvm.usb-keyboard` path leaves controllers in dom0 until sys-usb takes them | `proof-for-publish/QubesOS__qubes-issues__amd-zen5-xhci-usb-qube/` | A USB device on the passed-through controller: a BMC remote-console or virtual-media session from the workstation's OVH account, or a physical device. A desktop board for #8322. The Xen and platform cause of the reset needs serial (SOL) capture |

## Hardware-bound remainders of plan section 3.1 that this host doesn't cover

| Row | Still needs |
|---:|---|
| 5 | E-core L2 clusters and CPUID leaf 0x1F: an Intel 12th to 15th generation hybrid CPU. The HWP clock channel is Intel-only. This host's Xen uses the powernow driver with ondemand and 2 P-states. The cooperative frequency channel (`freq_rx`) can run here but wasn't in this brief and didn't run |
| 12 | physical FireWire, Thunderbolt 3 or USB4, and CardBus controllers |
| 13 | an Intel GPU with SR-IOV (`xe`) |
| 37, 39, 40, 97 | two or more monitors with hotplug; a GPU for passthrough and in the backend domain (this host has only the ASPEED BMC VGA) |
| 44, 82 | a FIDO2/U2F key; a YubiKey |
| 56 | Intel TXT or AMD SKINIT with a TPM (not checked on this board) |
| 58 | a coreboot or Dasharo board |
| 95 | a FRED CPU (Intel Panther Lake or Diamond Rapids, or AMD Zen 6) |

## Host changes and final state

Every change is logged in amd1bm's `/root/e2e/SWAP.log` (copy, scrubbed: `proof-for-publish/*/host-changes.txt`). Reboots and Xen command-line changes were approved by this lane's brief. One one-time dom0 kernel option for row 11 (`rd.driver.blacklist=xhci_pci modprobe.blacklist=xhci_pci`) was a judgment call on that approval: its default is unchanged and it was removed right after boot.

| Boot | boot_id | Purpose |
|---|---|---|
| L0 | c7005865 | stock (lazy): xinuse, HVM, raw probe, XTF, gfn-bounds 4.19.6-9, cost set |
| E1 | 1eae1072 | one-time `spec-ctrl=eager-fpu=1`: xinuse, HVM, raw probe, cost set |
| L1 | f8bc13c0 | stock: quick xinuse + cost set; first USB qube start, **host reset** about 22:28:35Z |
| L2 | 7fec2931 | stock (after the reset): quick xinuse + cost set |
| E2 | 906edb3a | one-time eager: quick xinuse + cost set |
| B7 | 3e58fed6 | one-time boot of the signed 4.19.6-7 hypervisor (`/boot/xen-4.19.6-7-test.gz`, removed right after boot): gfn-bounds before-fix arm |
| L3 | 269868f4 | stock: stepwise xHCI retest, **host reset** at stage S4, about 23:09:09Z |
| - | c30c87ab | stock: I210 stale entry (2 runs), first race run, **host reset** about 23:19Z |
| - | 89cd1cc3 | stock: race control arm (no restart in 303 s) |
| H1 | 91e190b2 | one-time `xhci_pci` blacklist: USB qube start without dom0 driving the controller (works); second race run, **host reset** about 23:36:40Z |
| - | 84cbc385 | stock, final |

Final state on boot 84cbc385 (checked 23:41Z, see the end of SWAP.log):
- stock Xen and dom0 command lines, `/boot/grub2/custom.cfg` absent, no `next_entry`, no extra file in /boot;
- the sha256 of grub.cfg, the ESP grub.cfg and /etc/default/grub match the lane start;
- qubes `e2e-HW-AMD1BM-20261217-{rx,tx,net,usb}` removed with their PCI assignments and LVM volumes, `/etc/qubes/policy.d/30-e2e-hwamd1bm.policy` removed, `xl list` shows dom0 only;
- 07:00.0 on igb, all three xHCI on xhci_hcd, no driver_override;
- KSM 0;
- `rpm -V xen-hypervisor` shows only `.M.......` on the ESP copy, a mode difference that FAT can't hold, not content.

The BMC watchdog is stopped. My `mc watchdog off` left its timer use at SMS/OS with "no action", and the BIOS sets FRB2 again at the next POST. Left in `/root/e2e/HW-AMD1BM-20261217/` on amd1bm: logs, scripts and a copy of the `ipmitool` binary from the signed Fedora 41 package (not installed, rpm -K OK). No lab VM was started on aws3, aws4 or e2e1.

## Proof folders for the judge

| Folder in `proof-for-publish/` | Content | README style-check |
|---|---|---|
| `QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu` | check 1 | `--kind issue --repo QubesOS/qubes-vmm-xen`: 0 failures, 1 warning |
| `QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost` | check 2 | same: 0 failures, 1 warning |
| `QubesOS__qubes-vmm-xen__4.19.6-9-amd-zen5-svm-npt` | checks 3a and 3b | same: 0 failures, 1 warning |
| `xenproject__xen__msix-bare-metal-amd-vi` | check 3c | same: 0 failures, 1 warning |
| `QubesOS__qubes-issues__amd-zen5-xhci-usb-qube` | check 4 | `--repo QubesOS/qubes-core-admin`: 0 failures, 1 warning |

- WARN answer: the only warning on each is `models-line` ("the per-step model list belongs on the proof page"). These READMEs are the proof pages, so the model list stays.
- Publishing order: the svm-npt README links `../QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/README.md`, which is EXP-U68's proof folder and is still unpublished (`EXP-U68/proof-for-publish/`). Publish it first or together. All other linked tracker pages exist.
- Scrubbing: logs went through `scratch/lab/scrub_copy.py`. It maps lane, host and qube names to role names and `<lab>`, and public IPv4, MAC-derived addresses and SSH key fingerprints to placeholders. Audit lines are dropped from the ring snapshots. A forbidden-string scan (host names, the lane ID, the four lab IPs, the MAC prefix, lab paths) passed on every file.
- `git -C /srv/qubes-lab/tracker check-ignore` on every file: only the `!proofs/**/*.log` re-include rule matches.
- Item for the orchestrator, not queued (non-security submissions are stopped, 14 Dec): the xHCI result is new data for the open, user-reported qubes-issues#8322. On Zen 5 the reset needs the controller to come from dom0's running driver, and it doesn't happen when dom0 never drove it.

## Notes and mistakes

- The copied recheck scripts sourced `/root/recheck/lib.sh`, so the first qube setup did nothing. Fixed; a correction line is in SWAP.log.
- I ran the `ipmitool` binary (read-only `mc info` and `watchdog get`) before `rpm -K` of its package. The check afterwards: Fedora 41 key e99d6ad1 OK, binary hash = payload.
- The first USB check had neither the watchdog nor flushed markers, and its log was empty after the reset. The stepwise retest added both. Lesson: arm the BMC watchdog and fsync markers before any device-ownership change on this host.
- The first HVM covert-50 run is invalid: the sender started after the receiver's window. It is kept under `excluded/`, and the rerun had a warm-up.
- The first stale-entry run is invalid (`driver_override` left at pciback); the second run cleared it.
- The lab image omits the qubes-pciback dracut hook (`/etc/dracut.conf.d/99-lab-generic.conf`), so `rd.qubes.hide_all_usb` can't work there. The xhci_pci blacklist was used instead.
- Several of my waits were sleep loops instead of monitors (memory note `system/self-aware.md`). No effect on results.

## Models used

Every step was done by Claude Opus 5.5 (`anthropic/claude-opus-5-5`): test design, harness changes and new harnesses (`pingpong.c`, `wake_loop.c`, `avx512_count.c`, `msix-race-ctrl.c`, all scripts), all runs on amd1bm, statistics, scrubbing, and the five proof READMEs. That is 1,062 of 1,062 assistant messages in `/srv/lanes/HW-AMD1BM-20261217/out.jsonl`, with no refusal fallback. Fable was unavailable at lane start (`family.note`), so Opus 5.5 wrote the READMEs. Reused code was written by earlier lanes, whose proof pages name their models: the recheck probes, the nested raw probe, EXP-U68's gfn-bounds test, and the published `msix-race.c` and `msix-stale.c`. No council ran and no judge item was made, because nothing is meant for upstream submission.

## Files in the lane dir

- `SUMMARY.md` (this file), `NOTES.md`, `STATUS` (written last).
- `proof-for-publish/` with the five folders above.
- Scratch on aws2: `/srv/lanes/HW-AMD1BM-20261217/scratch/`. It holds the unscrubbed dom0 copy (`dom0-copy/`), the builds, the README sources (`readme/`) and the lab scripts (`lab/`).
