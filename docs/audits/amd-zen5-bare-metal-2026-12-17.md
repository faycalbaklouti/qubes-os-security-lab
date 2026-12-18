# Audit notes: Qubes OS 4.3.2 on a bare-metal AMD Zen 5 host, 17 December 2026

Checks on a bare-metal AMD Ryzen 7 9700X found no new security issue. They confirmed the signal in [advisory 77][adv77]: with Xen's default lazy FPU switching, a qube sees whether the qube before it on its core used AVX. The Xen option `spec-ctrl=eager-fpu=1` removed the signal, and no load got slower beyond the spread between boots of the same setting.

The upstream XTF suite found no failure in Xen 4.19.6-9 on real SVM, nested paging and AMD-Vi. The XSA-538 bounds test confirmed the fix on real nested paging. Both MSI-X bugs that we reported to the Xen Project security team on 17 December also showed on bare metal. The one that crashes the host restarted it in both runs on this host, but its crash message wasn't captured.

Starting a USB qube with a USB controller of the CPU reset the host when dom0's driver had used it earlier in the boot. That is a reliability bug, and it looks like the open, user-reported [QubesOS/qubes-issues#8322][i8322].

## Findings

| Check | Verdict | Tag | Where it went | Record |
|---|---|---|---|---|
| With lazy FPU switching, a qube sees whether the qube before it on its core used AVX | confirmed on real Zen 5 for PVH and HVM qubes and for PV domains; gone with `eager-fpu=1` | `sec:low` | [advisory 77][adv77], for [QubesOS/qubes-issues#11369][i11369] | [proof][lazy] |
| Cost of `spec-ctrl=eager-fpu=1` | two loads faster with eager switching, none slower beyond the spread between boots | none, a measurement | [advisory 77][adv77], for [#11369][i11369] | [proof][cost] |
| Upstream XTF suite on real SVM, nested paging and AMD-Vi | no failure in 132 runs: 76 passed, 27 skipped, 28 can't run on this build, 1 error (no grant table v2) | none, clean | this page | [proof][svm] |
| XSA-538 bounds check on real nested paging | 4.19.6-9 rejects all five out-of-range frames; the 4.19.6-7 hypervisor aliases all five | `sec:high` | [advisory 81][adv81], a known XSA fixed in R4.3 since 4.19.6-8 | [bare metal][svm], [emulator][u68] |
| MSI-X: after `xl pci-detach -f`, the old owner can still mask the interrupts of the device's new owner | reproduced on bare metal; dom0's NIC driver had to reset the adapter | `sec:low` for Xen; the Qubes OS tools never force a detach | duplicate of our report to the Xen Project security team of 17 December; [advisory 86][adv86] | [proof][msix] |
| MSI-X: reading the table while MSI-X is turned off and on crashes the host | the host restarted in both bare-metal runs and not in a 303 s control run; the fault itself was captured only in the earlier nested runs | `sec:mid` for Xen, `bug:mid` for Qubes OS | duplicate of our report to the Xen Project security team of 17 December; [advisory 85][adv85] | [proof][msix] |
| A USB qube with a CPU USB controller resets the host when dom0's driver used the controller first | confirmed twice; the qube works when dom0 never drove the controller | `bug:mid` | this page, [below][usbnote]; related to [#8322][i8322] | [proof][xhci] |
| A USB device through `qvm-usb` behind a passed-through controller | not run: the server had no USB device to pass | none | [still needs hardware](#what-still-needs-hardware-we-dont-have) | [proof][xhci] |

## What ran

| Part | Details |
|---|---|
| Host | a rented bare-metal server with an AMD Ryzen 7 9700X (Zen 5, family 0x1a model 0x44), microcode `0x0b40403b`, AMD-Vi with interrupt remapping |
| Qubes OS | 4.3.2 from the official ISO, dom0 updated from `current` and `security-testing` on 17 December 2026 |
| Xen | `xen-hypervisor-4.19.6-9.fc41` with the Qubes OS default command line (`smt=off`, so 8 CPUs); each test boot came from a one-time GRUB entry |
| dom0 and VM kernel | `6.18.66-2.qubes.fc41` |
| KSM | off in dom0 on every boot (`/sys/kernel/mm/ksm/run` was 0), because memory merging changes timing and could add a side channel of its own |

[host-changes.txt][hc] lists every change across eleven boots.

| Boot | boot_id | What ran |
|---|---|---|
| stock | `c7005865` | FPU signal, XTF suite, XSA-538 test on 4.19.6-9, cost set |
| `spec-ctrl=eager-fpu=1` | `1eae1072` | FPU signal, cost set |
| stock | `f8bc13c0` | FPU signal, cost set, first USB qube start: host reset |
| stock | `7fec2931` | FPU signal, cost set |
| `spec-ctrl=eager-fpu=1` | `906edb3a` | FPU signal, cost set |
| signed 4.19.6-7 hypervisor | `3e58fed6` | XSA-538 test before the fix |
| stock | `269868f4` | USB qube start in stages: host reset at the start |
| stock | `c30c87ab` | MSI-X stale entry, first race run: host reset |
| stock | `89cd1cc3` | MSI-X race control run |
| dom0's xHCI driver blocked | `91e190b2` | USB qube start (worked), second race run: host reset |
| stock | `84cbc385` | final state, all test qubes removed |

## Lazy FPU switching and the cost of eager switching

In the 34 lazy runs on three stock boots, 2,739,147,436 of 15,431,609,147 reads showed AVX state in use. In the 24 runs on two boots with `spec-ctrl=eager-fpu=1`, none of 11,152,328,511 did. Between cooperating qubes the covert test decoded 64 of 64 bits at 20 bit/s in PVH qubes and 63 of 64 in HVM qubes. The passive test saw the AVX2 and OpenSSL SHA-512 bursts of the other qube in 20 of 20 windows, with no false positive. The signal persisted with XCR0 `0x2e7`, which includes PKRU state. The probes read only whether AVX state is in use, never register contents.

With eager switching and the default ondemand governor, a qrexec ping-pong between two qubes on one CPU was 2.75% faster, and two AVX-512 loops sharing a CPU did 0.76% more work. For every other row in the [cost record][cost], the 95% interval between boots includes zero. With three stock and two eager boots, the intervals still allow slowdowns of up to 4.9% in the 99th percentile of the ping-pong on one CPU and 2.7% for a qrexec call from dom0. Pooled over all runs, a dom0 loop of `EVTCHNOP_status` hypercalls was 4 ns (0.33%) slower with eager switching. The three stock boots alone differed by up to 13 ns on that loop.

## Host resets when a USB qube takes a controller from dom0

Starting an HVM USB qube with the CPU's USB 3.1 controller reset the host twice. Both times dom0's USB driver had used the controller earlier that boot. In a boot where dom0 never loaded its xHCI driver, the same qube started in 8 s, its driver found both hubs of the board over MSI-X, and it shut down cleanly.

Qubes OS normally hides USB controllers from dom0 at boot when it creates sys-usb (`rd.qubes.hide_all_usb`). With the USB keyboard option, the `qvm.usb-keyboard` salt state replaces that option with `usbcore.authorized_default=0`, so dom0 drives the controllers until sys-usb takes them. That is the case that reset this host. The reporter of [#8322][i8322] saw hardware resets on a Ryzen 9 7950X and traced them to one USB controller assigned to sys-usb, probably the CPU's own.

The cause is unknown. The last kernel lines show pciback handing over the controller before the second reset. The lab couldn't access the serial console. A host reset is a denial of service, which Qubes OS excludes from security issues. New non-security reports from this audit are on hold, so this bug stays in this tracker as data for #8322.

## The independent check

The check compared every result with the logs and Xen source and repeated some tests on the same host. It confirmed all results and corrected these details:

- The lazy FPU results table now marks the previously unlabelled HVM run as excluded, and its decoding command omits the `.meta` suffix that the script adds.
- The USB qube record called the resets non-security because only dom0 can move a controller. The check rests that verdict on the reset being a denial of service, because a second start after the qube's own driver had used the controller wasn't tried.
- Two logs of the USB qube record keep the audit records of the lab's SSH sessions, with addresses and key fingerprints replaced. The record had said they were removed.

The [cost record][cost] has two caveats. Its statistics script approximates the t quantile, but exact quantiles give the same conclusions. Under ondemand, the fifth run of the load next to the waking qube had 7,285 to 7,909 wakeups against 1,039 to 1,273 in the other runs, on every boot, lazy and eager alike.

## What still needs hardware we don't have

- A USB device behind a controller passed through to a USB qube, to test `qvm-usb`. The server's BMC presents virtual USB devices only during a remote console or virtual media session, which needs the hosting account.
- A desktop board like the one in [#8322][i8322], and serial console capture, to find what resets the host.
- A device that the test domain can make do DMA, for the IOMMU half of XSA-538.
- Other AMD generations on bare metal for the FPU signal and its cost, and Intel CPUs outside family 6.
- An Intel 12th to 15th generation hybrid CPU, for the shared L2 of E-core clusters and CPUID leaf 0x1F. The HWP clock channel is Intel-only too.
- Physical FireWire, Thunderbolt 3 or USB4, and CardBus controllers.
- An Intel GPU with SR-IOV (`xe`).
- Two or more monitors with hotplug, and a GPU for passthrough and for a GUI backend domain. This server has only the BMC's VGA.
- A FIDO2 or U2F key, and a YubiKey.
- Intel TXT or AMD SKINIT with a TPM, for Anti Evil Maid and TrenchBoot. This board wasn't checked for them.
- A coreboot or Dasharo board, for firmware protections that QEMU doesn't model.
- A CPU with FRED: Intel Panther Lake or Diamond Rapids, or AMD Zen 6.

[adv77]: ../../advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md
[adv81]: ../../advisories/02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md
[adv85]: ../../advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md
[adv86]: ../../advisories/02-outside-threat-model-worth-fixing/86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md
[i11369]: https://github.com/QubesOS/qubes-issues/issues/11369
[i8322]: https://github.com/QubesOS/qubes-issues/issues/8322
[lazy]: ../../proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/README.md
[cost]: ../../proofs/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/README.md
[svm]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-amd-zen5-svm-npt/README.md
[u68]: ../../proofs/QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/README.md
[msix]: ../../proofs/xenproject__xen__msix-bare-metal-amd-vi/README.md
[xhci]: ../../proofs/QubesOS__qubes-issues__amd-zen5-xhci-usb-qube/README.md
[hc]: ../../proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/host-changes.txt
[usbnote]: #host-resets-when-a-usb-qube-takes-a-controller-from-dom0

Models used: Claude Opus 5.5 did the runs on the host, the new harnesses, the statistics, the five bare-metal records and the XSA-538 emulator record. Gemini 4 Neon did the independent checks of both. Claude Opus 5.5 made the fixes to the records and wrote this page and the paragraph in advisory 77. Text review by GPT 6.3 Astra.

Written with AI assistance: AI models did every step, from the runs on the host to this page, with no step checked by hand.
