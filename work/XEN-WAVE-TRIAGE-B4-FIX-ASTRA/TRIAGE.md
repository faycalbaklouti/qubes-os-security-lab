# B4: triage of seven Xen leads

Original triage: XEN-WAVE-TRIAGE-B4-20261221, Claude Opus 5.5, 21 Dec 2026. The first-person observations and searches below refer to that pass. XEN-WAVE-TRIAGE-B4-FIX-ASTRA applied the B4 review on 22 Dec 2026 (see `CHANGES.md`). Nothing was posted, mailed or queued.

skills loaded: qubes-description-quality, qubes-code-quality (references/repos/xen.md listed), clear-human-communication, 21 Dec 2026 14:40 UTC.

Trees: r44 = Xen 4.22.0 + qubes-vmm-xen main 9b0525df4bcc; r43 = Xen 4.19.6 + release4.3 60777e871b5a (rel 9). Upstream, from my own partial clone of xenbits xen.git: staging 28bd01fa26 (21 Dec), stable-4.22 59e7e39179, stable-4.19 f671f965a5, tags RELEASE-4.22.0, RELEASE-4.22.1 (27 Nov), RELEASE-4.19.6. QubesOS/xen dev-qubes 119f9b8f47 (22 Nov), read on the lab host. Neither Qubes queue has moved since the tree snapshots (main still 9b0525d, release4.3 still 60777e8).

## Rules applied

- Xen's own `AGENTS.md` section 5.1 (staging), three steps: who triggers it (an unprivileged guest or a passed-through device counts; dom0, boot-time input, debug options and a stub domain acting on its own target don't), whether the feature is security supported in `SUPPORT.md`, and whether the effect crosses a boundary (a host crash or stall from a guest counts).
- The user's 21 Dec rule: QubesOS/qubes-issues only for `sec:*` items under the Qubes threat model, never `[bug:*]` and never DoS-only. So DoS findings that Xen counts as security get a Xen security mail and no Qubes issue.
- The lane brief's wave plan asks for a Qubes issue for every verified unpatched problem. Where that conflicts with the user's 21 Dec rule (the three DoS-only leads), the later user rule wins.
- Evidence tiers kept apart: live nested, live bare metal, emulated CPU, and code reading.

## Decisions

| Lead | Verdict | Kind:priority (Qubes) | Xen policy | Lab | Route |
|---|---|---|---|---|---|
| X44-0134-01 | agree | sec:mid if the lab shows the stale access, else bug:low | in principle yes, code already fixed (XSA-511 patch) | needed | qubes-issue + xen-security note, after the lab |
| X44-0155-01 | agree | sec:low | probably yes | needed | xen-security + qubes-issue, after the lab |
| V-016-01 | agree on re-entry, effect unshown | bug:low for now | not settled | needed, bare-metal VT-d | hold |
| V-016-02 | agree | bug:low | yes | not needed | xen-security |
| X44-0122-04 | agree, with XL-017's corrections | bug:low | yes | not needed | xen-security |
| X44-0343-01 | agree | sec:mid | yes | not needed | xen-security + qubes-issue |
| X44-0343-02 | agree | sec:low | probably yes (command-line caveat) | not needed | xen-security + qubes-issue |

No lead is a duplicate of something we or anyone else already reported. No two leads share a root cause, so none is merged.

---

## X44-0134-01: the deferred TLB flush in populate_physmap() is dead code

**Code check.** I read r44 `page_alloc.c` 966-970 and 1096-1110, `memory.c` 244-258 and 396-422, and the union in `asm/mm.h` (type_info at 164, need_tlbflush at 188). `alloc_heap_pages()` skips `accumulate_tlbflush()` under `MEMF_no_tlbflush` and then calls `init_free_page_fields()`, which writes `u.inuse.type_info = 0` over the same storage. `populate_physmap()` later tests `u.free.need_tlbflush`, which is always 0, so `filtered_flush_tlb_mask()` at 421 never runs during a domain build. r43 has the same (page_alloc.c 1041-1045, memory.c 185, 285-290, 306-307). The 2016 commit that added the deferral, bbb17f6f12, already cleared the union right after the skip (`git show bbb17f6f12:xen/common/page_alloc.c` lines 830-836). So the deferral has never worked, since 4.8.0. I agree with XV-014.

**Novelty.** The XSA-511 patch (staging ed7e656e6c, stable-4.22 7c95e794d9, stable-4.19 6dd278418c) removes `MEMF_no_tlbflush` and always flushes in the allocator. I confirmed it is in RELEASE-4.22.1, not in RELEASE-4.19.6, and that staging, stable-4.22 and stable-4.19 have no `MEMF_no_tlbflush` left. The XSA-511 advisory text (fetched from xenbits) describes only scrubbing before the flush under `xsm=silo scrub-domheap`. The Qubes XSA tracker page lists XSA-511 as "No". Neither Qubes queue carries it. Our tracker marked XSA-511 inapplicable and `populate_physmap()` clean (work/EXP-U24-ver/SUMMARY.md:19, work/EXP-U68/covered-clean.md:37,87). That needs a correction whatever happens next. qubes-issues mentions XSA-511 only in our own #11369, in an unrelated performance table (a run count that contains "511"). So the code is fixed upstream, but the consequence and the Qubes exposure are new. This is not a duplicate in the sense of the brief, because nobody has reported the default-configuration case.

**Applies to.** Both trees, upstream code. No Qubes patch touches these files.

**Grounds.** Attacker: a PV stub domain after a device model compromise (Qubes has no other unprivileged PV domains). Boundary: stub domain to a qube being built. Precondition: default Qubes, 2+ CPUs, and a stale TLB entry surviving on the stub domain's CPU until a qube start picks up the freed page. Effect if it holds: cross-domain read and write.

**Kind and priority.** The lab showed the flush is missing while `tlbflush_filter()` said a CPU needed it (`filter_mask=0x2`, 3/3 on each tree). It did not show a stale entry actually being used. A missing flush that Xen's own filter says is needed is strong, but without the observed access the claim bar for `sec` isn't met. So: `sec:mid` once the access is shown (cross-domain read and write, but it needs a stub domain compromise, and an upstream patch exists). `bug:low` tracker note otherwise. Xen policy: a stub domain reaching another domain than its target counts (5.1 step 1 excludes only its own target). But the fix is public in every stable branch, so the only thing worth telling the team is that XSA-511's "Vulnerable systems" text is narrower than the fix.

**Evidence.** XL-014: instrumented release builds of both trees, KSM off. Read-only counters (the patches add printk and counters only). 181 and 173 deferred calls, 0 deferred flushes, every flag cleared. Shipped Fedora builds disassembled to the same sequence. The lab used an XTF PV64 domain in place of a stub domain. It runs the same `decrease_reservation` path. Lab: needed. The test should show whether a PV test domain still reaches a page it freed after dom0 gave it to a new domain and wrote a marker into it.

**Route.** qubes-issue (carry XSA-511 in both trees) plus a short xen-security note on the advisory scope, both after the lab; tracker-note otherwise. FACTS-X44-0134-01.md.

## X44-0155-01: amd_iommu_suspend() ignores force_iommu

**Code check.** r44 `amd/iommu_init.c` 1580-1593 and `disable_iommu()` 920-947: translation is turned off at 941 on every IOMMU, with no `force_iommu` test. `vtd_suspend()` at `vtd/iommu.c` 2978-2980 skips the disable when `force_iommu` is set, which 3890bbbfc3d4 (2009) added for exactly this reason. `apic.c:845` sets `force_iommu = 1` when x2APIC goes through IOMMU interrupt remapping. `power.c` `device_power_down()` (103) runs from `enter_state()` (215) before the cache flush and the sleep entry. r43 has the same (1602-1615, 937-964, write at 958; apic.c 885). I agree with XV-016 and XV-016B.

**Novelty.** No change upstream: the commits to `iommu_init.c` since 4.22.0 (ab77da87e9, d7378932b1) are about the device table. No xen-devel thread (August to December 2026 subject index, 9,027 entries) about x86 AMD suspend; the suspend threads are Arm. No XSA (the file's XSAs are 36, 373, 378, 442, 524). Nothing in qubes-issues for `amd_iommu_suspend` (0 hits) or for AMD suspend with IOMMU and DMA (7 unrelated hits). Not in our tracker or RECHECK. EXP-U56 marked the file clean.

**Applies to.** Both trees, upstream code. r43 patch 0503 changes `disable_iommu()` elsewhere, not the translation write.

**Grounds.** Attacker: a passed-through device under a compromised driver qube. Boundary: device DMA around the IOMMU. Precondition: AMD host with `force_iommu` (the default with x2APIC and interrupt remapping), dom0 entering S3 or S5, device still bus master. In a default Qubes install, S3 depends on the firmware. Our AMD bare-metal host offers only s2idle (`/sys/power/mem_sleep` = `[s2idle]`), and the same holds for many current AMD laptops. S5 powers devices off soon after. Effect if it holds: untranslated DMA to host memory for the length of the window.

**Kind and priority.** `sec:low` once the device write is shown, because the reach is narrow. Xen policy: probably yes. A passed-through device is a listed attacker in 5.1, and VT-d's 2009 fix shows the project treats the window as a security matter. The team may still weigh that only dom0 starts the suspend.

**Evidence.** XL-016 under QEMU TCG with emulated EPYC and emulated AMD-Vi, `iommu=force` (QEMU doesn't offer XT/GA), stock release builds of both trees, KSM off: IOMMU_CONTROL 0x1f40f to 0x402 during S3 (3/3 on r44, 1/1 on r43) and S5 (1/1). The device stayed bus master. Before suspend the IOMMU blocked its DMA to an unmapped address. VT-d control kept TES=1. The path depends only on Xen's own logic and the IOMMU control register, so the emulation is faithful for "translation goes off". It is not faithful for timing. The DMA in the window was not shown: QEMU stops device timers when the VM enters its suspended state. Lab: needed. With a diagnostic delay right after `iommu_suspend()`, the passed-through `edu` device's DMA to an address outside its mappings should land while the stock code runs and stay blocked with a `force_iommu` check.

**Route.** xen-security + qubes-issue after the lab. FACTS-X44-0155-01.md.

## V-016-01: queue_invalidate_wait() shares one per-CPU poll slot with a nested IRQ-time call

**Code check.** r44 `vtd/qinval.c` 153-214: one per-CPU `poll_slot`, reset to 0 at 164 under `register_lock`, the lock dropped with interrupts restored at 177, then a poll at 190 for the value 1. An interrupt on the same CPU can run `move_native_irq()` to `iommu_flush_iec_index()` and re-enter the function, sharing the slot. The re-entry is real. Upstream made the slot per-CPU in 8970834eb9 (2019, "Don't DMA to the stack") and didn't consider nesting. r43 is byte-identical.

**Evidence limit.** XL-016 saw 56 re-entries, not an early return. QEMU retired descriptors synchronously inside the tail write (`async_pend=0`, `premature=0`, `spin_iters=0` over 238,800 waits). No stale IOTLB or interrupt-remapping entry was observed. Xen's 5.3 rule ("Do not rely on assumed hardware behaviour") applies.

**Novelty.** XV-018 marks X44-0167-01 as a duplicate of V-016-01. X44-0153-01 is the AMD twin (`amd/iommu_cmd.c:60`), not a second Intel finding. No upstream change (no commits to `qinval.c` since 4.22.0 on any branch). No xen-devel thread, no XSA (the file's only XSA is 373), nothing in qubes-issues (`qinval` finds one unrelated closed issue). Not in our tracker. EXP-U39 marked the file clean.

**Grounds (provisional).** Attacker: a guest whose memory operations cause IOTLB flushes, together with any interrupt moving on that CPU. Boundary: an early return leaves a stale IOTLB entry, which would be device to host memory. Precondition: Intel VT-d with queued invalidation and interrupt remapping (default), a passthrough qube. Effect: not shown.

**Kind and priority.** `bug:low` until the early return is shown. `sec:low` or higher after that. Xen policy: not settled.

**Hardware limits.** An early return means the wait exits before `DMAR_IQH_REG` has passed that wait's own descriptor. The two cases are distinct:

- Single DRHD: perf3bm and perf2bm each have only `iommu 0`. With FIFO retirement, the outer completion could end the inner IEC wait early. The outstanding inner completion could then wake a later wait. Neither would demonstrate cross-DRHD reordering.
- Multiple DRHDs: the cross-DRHD outer IOTLB case requires at least two units. Only then could the inner completion on one unit precede the outer completion on another.

**Route.** Hold for evidence on asynchronous VT-d hardware. The shared `/root/e2e/LOCK` rule applies to any instrumented hypervisor. If no early return is observed in a long run, keep a tracker note. No fact sheet.

## V-016-02: __pci_disable_msix() races msi_set_mask_bit() on host_maskall

**Code check.** r44 `msi.c` 1120-1154: `maskall` saved at 1126, `host_maskall = 1` at 1132 when MSI-X is off, restored at 1148, control written at 1151. `irq.c` calls `pci_disable_msi()` at 2458, before `desc->lock` at 2473. `vmsi.c` `msixtbl_write()` takes only `desc->lock` (474) and calls the mask path (481), which reaches `msi_set_mask_bit()` (315-386, flag writes at 344 and 373). Both read-modify-write the same per-device flag and control register under different locks. r43 is the same (1139-1171; irq.c 2438 before 2453; vmsi.c 516, 523). The function body in staging and stable-4.22 has the same checksum as r44. The save, set and restore pattern came with 0dba393db0 (2015, first in 4.6.0). I agree with XV-016 and XV-016B.

**Novelty.** Not in staging or stable (79a7206451 removed a redundant check elsewhere in `msi.c`; the function body is unchanged). No xen-devel thread, no XSA (the file's XSAs are 129, 237, 337). Nothing in qubes-issues for `maskall` (two unrelated closed issues). In our tracker, the same symptom (a stuck mask, -EBUSY) comes from two other causes: advisory 87 (an MSI enable while MSI-X is mapped, mailed to the Xen security team on 17 Dec) and proof `xenproject__xen__msix-host-maskall-leak` (an early `msix_capability_init()` error, reached from dom0). Advisory 85 is a different MSI-X race that crashes the host. RECHECK items 5, 11 and 12 cover those. None is this race. The sibling race in `msi_set_mask_bit()` alone (X44-0147-04, X44-0147R-05) is untested. The fact sheet asks for a fix that covers both.

**Grounds.** Attacker: the kernel of an HVM qube with an MSI-X device and two vCPUs (`sys-net`, `sys-usb`). Boundary: guest to the next domain that gets the device. Precondition: default for the net and USB qubes. Effect: the device stays masked, and reassignment fails with -EBUSY until reboot.

**Kind and priority.** `bug:low`, DoS only. So no Qubes issue under the 21 Dec rule. Xen policy: yes, a guest denies service to another domain. That matches the advisory 87 mail.

**Evidence.** XL-016, nested KVM with emulated VT-d, KSM off: unmodified r44 release 4/5 boots and unmodified r43 release 1/1 left `0x4004` and `-EBUSY`. The sequential control stayed `0004` and reassignment worked. A read-only diagnostic attributed the leak to `__pci_disable_msix()`. Nested is enough here: the race is in Xen's locking, and the emulated e1000e's MSI-X behaviour is architectural. Lab: not needed.

**Route.** xen-security. FACTS-V-016-02.md.

## X44-0122-04: non-preemptible PoD cache drain in decrease_reservation()

**Code check.** r44 `p2m-pod.c` 510-518 (gfn_lock, pod_lock) and 677-682: `p2m_pod_set_cache_target(p2m, entry_count, 0)` with preemption off. `p2m.c:803` in `p2m_add_page()` lowers `entry_count` without touching the cache. r43 is the same (676-680, p2m.c 785). I agree with XV-013, and I take XL-017's corrections: `XENMEM_exchange` fails with -EOPNOTSUPP for HVM and PVH guests, and `XENMEM_add_to_physmap` populates before removing, so neither opens the gap. A self-grant map over PoD GFNs does, and so does `populate_physmap` when maxmem is raised.

**Novelty.** XSA-150 bounded the emergency sweep. This drain kept its non-preemptible call since the 2011 file split (aef3f22758, 4.2.0). The commits after 4.22.0 (41ddcfe808, ca76983599, 372497ce42) don't touch it. Patch 11/39 of the 17 Dec p2m series changes only `mark_populate_on_demand()` (I read the posted diff). Our 13 Dec RFC and RECHECK item 7 are about MAX_ORDER marking in `populate_physmap()`, a different path. qubes-issues for "populate-on-demand": 22 unrelated hits.

**Grounds.** Attacker: an HVM or PVH guest kernel with PoD. Boundary: guest to hypervisor (a stalled host CPU). Precondition under Qubes: HVM qubes with memory balancing and no PCI device, PVH qubes without memory hotplug. I checked qubes-core-admin: `use_memory_hotplug` is on automatically for PVH qubes whose dom0-provided kernel advertises it, and the Qubes OS 4.3.2 host perf2bm has `memory-hotplug-supported` in every kernel directory. So default PVH AppVMs are not affected. Effect: a stall that grows with the cache, 505 ms for 24 GiB.

**Kind and priority.** `bug:low` (DoS). So no Qubes issue under the 21 Dec rule. Xen policy: yes (5.1 step 3 lists "an unbounded loop without preemption", and PoD is Supported for x86 HVM in SUPPORT.md). It is the same class as XSA-150, which Qubes rated "No".

**Evidence.** XL-017: the shipped xen-hypervisor-4.19.6-9.fc41 on bare-metal Qubes OS 4.3.2 (perf2bm, KSM off, under /root/e2e/LOCK), plus nested r44 release and debug, KSM off. There was a co-pinned probe, xentrace, and no-gap controls (9 us). The timing claim rests on the bare-metal numbers. Lab: not needed.

**Route.** xen-security. FACTS-X44-0122-04.md.

## X44-0343-01: CPU 0's xen_spec_ctrl misses BHI_DIS_S

**Code check.** r44 `spec_ctrl.c` 2148-2149 (the comment says "(Re)init BSP state now that default_scf has been calculated") comes before `bhi_calculations()` at 2413, which adds BHI_DIS_S at 1713 and sets `BHB_NONE` at 1722. The only writers of `xen_spec_ctrl` are `setup.c:1157`, `spec_ctrl.c:2149` and `smpboot.c:1078` (APs). Entry paths load it at `vmx/entry.S:52`, `svm/entry.S:140` and `spec_ctrl_asm.h:211`. r43 is the same (2280 before 2546). Same in staging and stable-4.22 (2181 before 2449) and stable-4.19 (2280 before 2546). The order dates from XSA-456's commit 62a1106415 (first in 4.19.0). I agree with XV-044.

**Novelty.** No change upstream (the commits to `spec_ctrl.c` since 4.22.0 are the November TSA work). No xen-devel thread (the October DO_COND_BHB_SEQ series changes entry macros only). qubes-issues for "BHI" finds one unrelated issue. Our #11369 is a feature request about other mitigation defaults. Not in our tracker or RECHECK. The r43 lane raised the same defect (X43-0112-01).

**Grounds.** Any qube on CPU 0, on Intel hosts with eIBRS and BHI_CTRL and without BHI_NO (Alder Lake and later, common for Qubes). Boundary: guest to hypervisor (the mitigation is missing). Effect: CPU 0 runs Xen after guest entry with neither BHI_DIS_S nor a BHB sequence. No leak was shown.

**Kind and priority.** `sec:mid`. It is a real, default-configuration loss of a mitigation Qubes rated as needed (XSA-456, QSB-102) on common hardware. But it hits one CPU and no leak was shown, so not high. Xen policy: yes, an incomplete XSA-456 fix.

**Evidence.** XL-042 read `cpu_info->xen_spec_ctrl` through QMP on unmodified r44 (3 release boots, 1 debug) and r43 (1 release boot). Only r44 ran the read-only `rdmsrl(MSR_SPEC_CTRL)` probe in `xen/common/kernel.c` after HVM, PVH and PV entries (3 separate release boots). Both checks gave 0x3 on CPU 0 and 0x403 on CPUs 1-3 while dmesg said `BHI_DIS_S+`. The nested KVM lab used Granite Rapids with KSM off. A `KVM_SET_CPUID2` preload shim kept QEMU 8.2.2 from stripping the host's real `BHI_CTRL` bit. Lab: not needed.

**Route.** xen-security + qubes-issue. FACTS-X44-0343-01.md.

## X44-0343-02: unpriv-mmio's SC_VERW_IDLE suppresses the TAA TSX disable under smt=off

**Code check.** r44 `spec_ctrl.c` 2275 (`opt_verw_mmio = cpu_has_fb_clear`), 2311-2314 (`SC_VERW_IDLE` forced by `opt_verw_mmio` alone with hardware SMT), 2377-2383 (TSX disabled only if `(hw_smt_enabled && opt_smt) || !SC_VERW_IDLE`), 1847-1852 (VERW for a domain only through the PV/HVM options or with an IOMMU), and `cpu-policy.c` 579-583 (clear RTM and set RTM_ALWAYS_ABORT when RTM is disabled). The Qubes `config` has `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` on main and release4.3, and `xen.spec.in` adds `smt=off`. I read the commit that added `opt_fb_clear_mmio` to the `SC_VERW_IDLE` condition (8c24b70fed, 2022, 4.17.0): it didn't touch the TAA check from 8c4330818f (XSA-305). r43 is the same (`spec_ctrl.c` 2410, 2446-2449, 2511-2517, 1978-1983; `cpu-policy.c` 580-584). I agree with XV-044.

**Novelty.** No change upstream. No xen-devel thread. Xen's `tsx` documentation says the default is off on TAA-affected parts, and Qubes' options silently override that. qubes-issues for "TSX": 8 hits, none about this. #11369 (ours) records the built-in option, not this interaction. The r43 lane raised it as X43-0112-02.

**Grounds.** Any qube without a PCI device, on a TAA-affected Intel CPU with usable TSX and FB_CLEAR and SMT on in firmware (Cascade Lake and similar). Boundary: guest to hypervisor and other guests (the TAA mitigation is lost). Precondition: Qubes defaults on that hardware. Effect: usable TSX and no VERW on entry. No sampling was done.

**Kind and priority.** `sec:low`. A real loss of the XSA-305 mitigation in Qubes' default configuration, but on a narrow, older set of CPUs, with no leak shown, and with a one-option workaround (`tsx=0`). Xen policy: probably yes. 5.1 lists command-line input as not security, but the input here only selects a documented configuration and the attacker is a guest. The report should say so and leave it to the team.

**Evidence.** XL-042 on bare-metal Cascade Lake (06-55-07, microcode 0x05003901, HT on, KSM off), unmodified Qubes-patched Xen 4.22.0, 3/3 stock boots: `TSX+`, no VERW for PV or HVM guests, `RTM usable` in 9/9 guest runs per boot. Two controls (`spec-ctrl=no-unpriv-mmio` and `tsx=0`) each gave `TSX-` and `RTM always aborting`. r43 was not booted but has the same code. dom0 was Ubuntu, which doesn't affect Xen's boot-time choice. Lab: not needed.

**Route.** xen-security + qubes-issue (Minor bug report template, with the `tsx=0` workaround for the Qubes team). FACTS-X44-0343-02.md.

---

## Duplicate searches I ran

| Where | How | Result |
|---|---|---|
| Upstream xen.git | own partial clone; `git log RELEASE-4.22.0..staging`, `..stable-4.22`, `RELEASE-4.19.6..stable-4.19` on each cited file; grep for each defect's code on each branch; `git tag --contains` for introducing commits | only X44-0134-01 is fixed (XSA-511 patch); the other six are unchanged on every branch |
| XSA list | `xsa.json` from xenbits (550 entries), titles grepped for BHI, TAA, TSX, TLB, suspend, PoD, queue, invalidation, MSI-X, IOMMU; advisory 511 text read | XSA-511 matches X44-0134-01's code only; XSA-150, 305, 456 are the parents of X44-0122-04, X44-0343-02, X44-0343-01 |
| xsa-history.tsv | rows for the seven files | XSA-511 under page_alloc.c and memory.c; no other match |
| xen-devel archive | lists.xenproject.org monthly subject indexes, August to December 2026 (9,027 subjects), grepped for each topic; read 2026-12/msg01382 (p2m series patch 11/39) and 2026-10/msg00864 (DO_COND_BHB_SEQ) | no posted patch for any lead (lore.kernel.org answered with a bot check) |
| QubesOS/qubes-issues | anonymous search API from the lab host: XSA-511, amd_iommu_suspend, suspend IOMMU AMD DMA, populate-on-demand, BHI, TSX, maskall, qinval, spec_ctrl | only our #11369, unrelated to these defects; nothing else relevant |
| Our records | tracker grep (advisories, proofs, work), docs/submissions.md, ops/.../ACTIONS.md (all security@xenproject.org mails), JUDGE-QUEUE items, claimed, done, held, RECHECK.md and REVIEW.md, GITHUB-SNAPSHOT #11369 | no item covers any lead; related but distinct: advisories 85 and 87, proof msix-host-maskall-leak, RECHECK items 5, 7, 11, 12, 34 |
| Wave records | XV-032/XV-032S (X43-0051-01), XF43-0112, XEN-WAVE-TRIAGE-B1 to B3 tables | r43 twins of X44-0155-01, X44-0343-01, X44-0343-02; no earlier triage of these leads |

## Disagreements with the lanes

- X44-0122-04: the finder and XV-013 list `XENMEM_exchange` (and the finder `XENMEM_add_to_physmap`) as ways to open the gap. XL-017 showed both don't, and I agree from the code (`steal_page()` refuses external paging; `xenmem_add_to_physmap_one()` populates with `P2M_ALLOC` first). The fact sheet names only the working paths.
- X44-0134-01: the finder rated it as a shown cross-domain read and write. It is not shown. The lab showed only the missing flush, so the sheet is lab-gated.
- X44-0155-01: the finder's "Even when `force_iommu == 0`, the untranslated DMA window exists" is true but applies to VT-d too in that case. The security point is the `force_iommu` case only.
- V-016-01: XV-016 lists the early-return effect as following from the re-entry. It depends on hardware retirement order, which no lab has seen, so I hold it.

## Models

The original triage ran on Claude Opus 5.5, the B4 review on Gemini 4 Neon and the record corrections on GPT-6.3 Astra. See `SUMMARY.md` for the model record by step.
