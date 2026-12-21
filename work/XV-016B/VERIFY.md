# XV-016B verdicts on the XF44-0146..0155 leads

VERDICT X44-0146-01: needs-lab
VERDICT X44-0146-02: needs-lab
VERDICT X44-0146-03: duplicate EXP-U39-03
VERDICT X44-0146-04: code-note
VERDICT X44-0147-01: duplicate EXP-U39-04
VERDICT X44-0147-02: duplicate EXP-U39-03
VERDICT X44-0147-03: duplicate EXP-U55-01
VERDICT X44-0147-04: code-note
VERDICT X44-0147-05: duplicate EXP-U39-07
VERDICT X44-0147-06: code-note
VERDICT X44-0147-07: code-note
VERDICT X44-0149-01: code-note
VERDICT X44-0150-01: code-note
VERDICT X44-0152-01: duplicate db85cf0d08
VERDICT X44-0152-02: code-note
VERDICT X44-0153-01: needs-lab
VERDICT X44-0153-02: duplicate 847d34f232
VERDICT X44-0153-03: code-note
VERDICT X44-0153-04: code-note
VERDICT X44-0154-01: needs-lab
VERDICT X44-0154-02: code-note
VERDICT X44-0154-03: code-note
VERDICT X44-0155-01: needs-lab
VERDICT X44-0155-02: duplicate X44-0154-02
VERDICT X44-0155-03: duplicate X44-0154-03

Second review, on Claude Opus 5.5. Every verdict comes from reading the code. No test was run, and no test or fix code was written. The reviewer lanes were configured for Gemini 4 Neon, and eight of them ran only on Gemini models. In XF44-0147 and XF44-0149, Claude Opus 5.5 wrote the LEAD texts through the refusal fallback. So the verdicts on X44-0147-01 to -07 and X44-0149-01 are not a second-family check, as SUMMARY.md explains under Models.

Tree: /srv/lanes/xenwave/trees/r44, which is Xen 4.22.0 with the qubes-vmm-xen main queue, the Xen of Qubes OS 4.4. Newer code: dev-qubes at 119f9b8f47, dated 2026-11-22, in /srv/qubes-lab/repos/xen. Qubes defaults follow the xenwave README. AppVMs are PVH. HVM qubes with passed-through devices, such as sys-net and sys-usb, run their device model in a PV64 Linux stub domain. XSM is off and uses the dummy policy, so XSM_DM_PRIV means dom0 or the stub domain whose target is the domain.

## X44-0146-01 | xen/arch/x86/irq.c:3003 | pirq 0 reads as "no pirq", so one irq can get two pirqs
Verdict: needs-lab.

- Code: `allocate_pirq()` (irq.c:2924) returns an explicit pirq unchanged when the irq has no pirq yet, and `map_domain_pirq()` (irq.c:2199) rejects only `pirq < 0` or `pirq >= d->nr_pirqs`, so pirq 0 is accepted. `domain_irq_to_pirq()` (asm/irq.h:211) returns 0 both when the irq has no radix slot and when its slot holds pirq 0.
- Defect: once irq N is mapped to pirq 0, a second GSI map of N with pirq P passes `allocate_pirq()` and the "already mapped" test in `map_domain_pirq()` (irq.c:2209-2216 sees old_pirq 0), and the GSI branch stores P in N's slot (irq.c:2382). N then has two pirqs. The first unmap clears and deletes N's slot (irq.c:2479, 2497). The second unmap, or `free_domain_pirqs()` at domain destruction (irq.c:2516, which walks every pirq from 0 up), calls `clear_domain_irq_pirq()` (irq.c:1343), where `radix_tree_lookup_slot()` returns NULL and `radix_tree_replace_slot()` writes through it. The order of the two unmaps doesn't matter.
- Reach: `physdev_map_pirq()` (physdev.c:112) requires `xsm_map_domain_pirq(XSM_DM_PRIV, d)`, so the caller is dom0 or the stub domain whose target is d. `allocate_and_map_gsi_pirq()` (irq.c:2988) also needs the caller to hold its own mapping of the GSI, which the stub domain of an HVM qube with a passed-through device has (sys-net, sys-usb). The MSI path accepts pirq 0 as well (irq.c:3057), but a second MSI map of the same irq stops in `__pci_enable_msi()` (msi.c:1012, -EEXIST) or at the "in use" test (irq.c:2277-2286), so the two-pirq state needs the GSI path. An HVM guest that maps on itself goes to `physdev_hvm_map_pirq()`; a PVH guest gets -EPERM from the dummy policy.
- Effect: a NULL pointer write in Xen (Xen crash) at the second unmap, or when the guest is destroyed. A test should, from the stub domain of an HVM guest with a passed-through device, map its GSI to pirq 0 and then to a second pirq of the guest, destroy the guest, and look for a Xen page fault in `clear_domain_irq_pirq()`.
- Newer code: dev-qubes has the same `allocate_pirq()`, `map_domain_pirq()` and unmap code (its irq.c differs only by an ASSERT in `map_domain_emuirq_pirq()` and one `IRQ_REPLAY` line). The XSA fixes that touched `map_domain_pirq()` (XSA-36, XSA-46, XSA-237, XSA-458) didn't change the pirq 0 handling. The r43 tree has the same code: lead X43-0048-01 (parallel lane, cross-reference only). The calibration lane XFC-0001 noted the same pattern as C-0001-03.

## X44-0146-02 | xen/arch/x86/irq.c:3070 | a new MSI irq is leaked when the requested pirq is already in use
Verdict: needs-lab.

- Code: `allocate_and_map_msi_pirq()` (irq.c:3020) creates a new irq for MAP_PIRQ_TYPE_MSI with index -1 and for every MAP_PIRQ_TYPE_MULTI_MSI call. `create_irq()` (irq.c:265) reserves an irq_desc, assigns it a vector and grants the calling domain access. For an explicit pirq, `allocate_pirq()` only compares against the new irq's current pirq (0), so it doesn't notice that the pirq is already in use. `map_domain_pirq()` then returns 0, not an error, when that pirq is mapped to another irq (irq.c:2209-2216). The caller treats 0 as success, writes the pirq back (irq.c:3066) and skips `destroy_irq()` (irq.c:3069-3078).
- Defect: the new irq is left reserved, with its vector, but mapped to no pirq. Unmap and domain destruction work by pirq, and that pirq still points at the old irq, so nothing frees it later.
- Reach: dom0 or the target's stub domain (XSM_DM_PRIV). The early return comes before the device lookup, so the call itself needs no device, but the target must already have a pirq mapped to a real irq, as an HVM qube with a passed-through device has (sys-net, sys-usb).
- Effect: each call leaks one dynamic irq and one vector. Repeated calls use up the dynamic irq range (`nr_irqs_gsi` to `nr_irqs`) or the vectors. After that `create_irq()` returns -ENOSPC for every domain, so new MSI setup fails host-wide (dom0 and other driver domains included). A test should repeat the call with index -1 and an already mapped pirq, check that each call returns 0, and compare the irqs in use (debug key `i`) before the calls and after the guest and its stub domain are destroyed.
- Newer code: unchanged in dev-qubes. XSA-46, XSA-237 and XSA-458 changed other parts of `map_domain_pirq()`, not this return path. No earlier report of this path in the tracker. Related but separate: lead X44-0145-02 (XF44-0145), an irq leak in the multi-MSI rollback inside `map_domain_pirq()`.

## X44-0146-03 | xen/arch/x86/irq.c:3057 | MULTI_MSI with an explicit pirq skips the vector count check
Verdict: duplicate EXP-U39-03.

- Code: `allocate_pirq()` checks the MULTI_MSI count (`*nr`, which is `msi->entry_nr`: 1 to MAX_MSI_IRQS, rounded up to a power of two, and != 1 only with interrupt remapping) only in its `pirq < 0` branch (irq.c:2941-2950). With an explicit pirq the count reaches `__pci_enable_msi()` and `msi_capability_init()` unchecked. `msi_capability_init()` (msi.c:593) only refuses `nvec > dev->msi_maxvec` (msi.c:608).
- Effect: with a count of 0, `alloc_msi_entry(0)` (msi.c:616) gets `ZERO_BLOCK_PTR` from `xmalloc_array()` (0xBAD0BAD0BAD0BAD0 on x86, asm/config.h:53, a non-canonical address), and `INIT_LIST_HEAD()` (msi.c:487) writes to it: a general protection fault in Xen. A count that isn't a power of two makes `multi_msi_enable()` program fewer vectors in the device than Xen sets up.
- Reach: dom0 or the target's stub domain (XSM_DM_PRIV), and `map_domain_pirq()` needs the device assigned to the target (`pci_get_pdev(d, ...)`, irq.c:2260), as for sys-net and sys-usb.
- Earlier report: EXP-U39-03 ("allocate_pirq() skips MAP_PIRQ_TYPE_MULTI_MSI validation when pirq >= 0 ... alloc_msi_entry(0)"), checked by EXP-U39-ver (DoS only, bug:low, tracker only). Same root cause as X44-0147-02, and also raised as X44-0145-04 (XF44-0145) and C-0001-01 (calibration lane XFC-0001). Unchanged in dev-qubes.

## X44-0146-04 | xen/arch/x86/irq.c:3036 | create_irq()/destroy_irq() outside d->event_lock race with an explicit-index map
Verdict: code-note.

- Code: `allocate_and_map_msi_pirq()` calls `create_irq()` before it takes `d->event_lock` (irq.c:3056) and `destroy_irq()` after it drops it. `physdev_map_pirq()` holds `d->pci_lock` only as a reader (physdev.c:125), so two map calls for the same d can overlap.
- Defect: if a second call maps the new irq N by explicit index (MAP_PIRQ_TYPE_MSI, index N) inside that window, the first call then fails in `allocate_pirq()` (-EEXIST) or in `map_domain_pirq()` (-EEXIST from `__pci_enable_msi()`, or "in use" -EBUSY) and runs `destroy_irq(N)` while N is mapped to the second call's pirq. That pirq then refers to a shut-down irq whose `msi_desc` is NULL, and a later unmap trips `BUG_ON(desc->msi_desc != msi_desc + i)` (irq.c:2476).
- Reach: both calls need XSM_DM_PRIV over d and access to N. `create_irq()` grants N only to the calling domain, so both calls come from one domain at the same time. Under Qubes defaults that is the stub domain, which has one vCPU (libxl_dm.c:2085 sets `max_vcpus = 1` for stub domains) and can't run two hypercalls at once, or dom0, which is trusted.
- So it is a real ordering defect that only dom0 can trigger under Qubes defaults.
- Newer code: unchanged in dev-qubes.
- Earlier reports: none found.

## X44-0147-01 | xen/arch/x86/msi.c:425 | guest_mask_msi_irq() reads desc->msi_desc, which is NULL for a GSI pirq
Verdict: duplicate EXP-U39-04.

- Code: `guest_mask_msi_irq()` (msi.c:423-426) reads `desc->msi_desc->msi_attrib.host_masked` without a NULL check. `pt_irq_destroy_bind()` calls it for PT_IRQ_TYPE_MSI on the irq behind `machine_irq` (hvm.c:599-611) without checking that the irq is an MSI, and `pt_irq_create_bind()` does the same when the guest flags carry XEN_DOMCTL_VMSI_X86_UNMASKED (hvm.c:395-406).
- Defect: a pirq that is mapped to a GSI irq (no `msi_desc`) and passed as PT_IRQ_TYPE_MSI reaches a NULL read.
- Reach: XEN_DOMCTL_unbind_pt_irq needs XSM_DM_PRIV (domctl.c:662) and the caller's access to the irq (domctl.c:668). The stub domain of an HVM qube with a passed-through device has both for that device's GSI.
- Effect: a NULL pointer read in Xen, so a Xen crash.
- Earlier report: EXP-U39-04 ("pt_irq_create_bind() and pt_irq_destroy_bind() (PT_IRQ_TYPE_MSI) dereference NULL desc->msi_desc on a mapped GSI pirq"), checked by EXP-U39-ver (DoS only, bug:low, tracker only). The redo lane XF44-0147-R raised it again as X44-0147R-03. dev-qubes changes only the locking around these calls (hvm.c keeps `d->event_lock` across the create path and adds an `is_dying` check); the missing MSI check is still there.

## X44-0147-02 | xen/arch/x86/msi.c:608 | MULTI_MSI with an explicit pirq reaches msi_capability_init() with an unchecked count
Verdict: duplicate EXP-U39-03.

- Same root cause as X44-0146-03: the count check in `allocate_pirq()` runs only for `pirq < 0` (irq.c:2941-2950), and `msi_capability_init()` refuses only `nvec > dev->msi_maxvec` (msi.c:608-609). A count of 0 ends in the write to `ZERO_BLOCK_PTR` in `alloc_msi_entry()` (msi.c:487); a count that isn't a power of two programs fewer vectors in the device (`multi_msi_enable()`, msi.c:611) than Xen sets up.
- Earlier report: EXP-U39-03, also raised as X44-0145-04 and C-0001-01. Unchanged in dev-qubes (only an ASSERT was removed from `msi_capability_init()`).

## X44-0147-03 | xen/arch/x86/msi.c:564 | msi_free_irq() frees descriptors that the HVM MSI-X handlers may still walk
Verdict: duplicate EXP-U55-01.

- Code: `msixtbl_read()` and `msixtbl_write()` (vmsi.c:329, 400) hold only `rcu_read_lock(&msixtbl_rcu_lock)` and walk `entry->pdev->msi_list` in `msixtbl_addr_to_desc()` (vmsi.c:216). `msi_free_irq()` (msi.c:545) unlinks the descriptor with `list_del()` and frees it with `xfree()` at once (msi.c:564-565), with no grace period. Only the msixtbl entry itself is freed through `call_rcu()` (vmsi.c:613).
- Reach: a guest vCPU's access to the MSI-X table runs the reader; the unmap runs from the stub domain or dom0 while another vector of the same device keeps the msixtbl entry registered.
- Effect: Xen reads freed memory.
- Earlier report: EXP-U39-08, re-verified as EXP-U55-01 ("msi_free_irq() frees MSI-X descriptors while msixtbl_addr_to_desc() walks them without a lock"), which EXP-U55-ver confirmed live. Unchanged in dev-qubes.

## X44-0147-04 | xen/arch/x86/msi.c:332 | msi_set_mask_bit() updates the shared MSI mask register under one vector's lock
Verdict: code-note.

- Code: for multi-vector MSI with per-vector masking, all vectors of a device share one 32-bit mask register at `entry->msi.mpos`. `msi_set_mask_bit()` reads it, changes this vector's bit and writes it back (msi.c:332-335), holding only `desc->lock` of this vector's irq (msi.c:322). Each vector has its own irq_desc, so two CPUs can update two vectors of one device at the same time, and one of the two updates is lost.
- Reach: only MULTI_MSI with more than one vector puts several vectors behind one register. The callers are the mask and unmask paths of that device's own interrupts; no guest-chosen value decides which register is touched.
- Effect: a vector of that device left masked (lost interrupts) or left unmasked. It stays with the device's owner.
- Newer code: unchanged in dev-qubes. EXP-U39 listed `msi_set_mask_bit()` as covered and clean. The MSI-X branch has the same per-device read-modify-write of `host_maskall` and the control register; that is lead X44-0147R-05 of the redo lane XF44-0147-R.

## X44-0147-05 | xen/arch/x86/msi.c:775 | msix_capability_init() leaves host_maskall set on its error returns
Verdict: duplicate EXP-U39-07.

- Code: `msix_capability_init()` sets `msix->host_maskall = 1` and writes MASKALL (msi.c:775-778), then returns -ENXIO (784), -ENOMEM (794), -ENXIO (828), -ENODATA (858) or a negative index (883) without writing back the saved value; only the success path does (msi.c:985). `msi_set_mask_bit()` carries the stale value forward (msi.c:339, 373-375), so MASKALL stays set.
- Effect: the device's MSI-X vectors stay masked, and EXP-U39 saw later assignment fail with -EBUSY. It stays with the device and its owner.
- Earlier report: EXP-U39-07, confirmed as a bug by EXP-U39-ver. The redo lane XF44-0147-R raised it again as X44-0147R-07. Unchanged in dev-qubes.

## X44-0147-06 | xen/arch/x86/msi.c:1313 | pci_msi_conf_write_intercept() sets guest_masked from any bit at or above the vector
Verdict: code-note.

- Code: `guest_masked` is `bool guest_masked : 1` (asm/msi.h:104). `entry->msi_attrib.guest_masked = *data >> entry->msi_attrib.entry_nr;` (msi.c:1313-1314) converts the shifted value to bool, so the flag is set when any bit from `entry_nr` up is set, not only bit `entry_nr`. `(*data >> entry_nr) & 1` is what the loop means.
- Defect: on a multi-vector MSI device, masking vector k also marks every vector below k as guest-masked. `unmask_msi_irq()` passes `guest_masked` on (msi.c:416-420), so those vectors stay masked. On a single-vector device the flag follows any set bit of the register, including reserved ones.
- Reach: the intercept runs for PV config space writes (`pci_conf_write_intercept()`, pv/emul-priv-op.c:264 and pv/ro-page-fault.c:332), which under Qubes means dom0, including writes dom0 makes for a qube's device. The value only decides the mask state of that device's own vectors.
- Effect: lost interrupts on the device whose register was written; it stays with the device's owner.
- Newer code: unchanged in dev-qubes. The tracking came with XSA-129 (aa7c1fdf9dd0), when the field was `__u8 guest_masked : 1` and the assignment kept only the low bit. d58f3941ce (2023-02-21, "x86/MSI: use standard C types in structures/unions") changed it to `bool`, which turned the truncation into a test for any set bit.
- Earlier reports: none found.

## X44-0147-07 | xen/arch/x86/msi.c:141 | memory_decoded() checks the PF's PCI_COMMAND memory bit for an SR-IOV VF
Verdict: code-note.

- Code: for a VF, `memory_decoded()` (msi.c:131-142) reads PCI_COMMAND_MEMORY of the physical function. A VF's BARs are decoded when the PF's SR-IOV control register has PCI_SRIOV_CTRL_MSE set, and Xen itself checks that bit for VFs in `read_pci_mem_bar()` (msi.c:687) and in `pci_add_device()` (pci.c:743).
- Defect: when the two bits differ, `memory_decoded()` gives the wrong answer. With the PF's memory bit off and VF MSE on, `msix_capability_init()` refuses the VF (-ENXIO, msi.c:780-785) and `msi_set_mask_bit()` falls back to MASKALL (msi.c:363-367). With the PF's bit on and VF MSE off, Xen writes MSI-X table entries that the VF doesn't decode.
- Reach: VFs exist only when the PF's driver enables SR-IOV, which under Qubes is dom0. Qubes passes no VF to a qube by default, and the PF's command register is set by the PF's owner.
- Effect: wrong masking or a refused MSI-X setup on the VF. It stays with the VF's owner, and under Qubes defaults only dom0 sets the bits involved.
- Newer code: unchanged in dev-qubes. EXP-U39 listed `memory_decoded()` as covered and clean.

## X44-0149-01 | xen/arch/x86/nmi.c:497 | nmi_watchdog_tick() counts every NMI toward the stuck-CPU panic
Verdict: code-note.

- Code: `nmi_watchdog_tick()` (nmi.c:486) increments `alert_counter` for any NMI that arrives while the CPU's `nmi_timer_ticks` hasn't moved (nmi.c:491-499), and only afterwards checks the perf counter to decide whether the NMI came from the watchdog (nmi.c:512-548). The panic threshold is `opt_watchdog_timeout * nmi_hz` NMIs (nmi.c:498), while `nmi_timer_ticks` advances once a second (nmi.c:211-212). With the watchdog on, a burst of that many non-watchdog NMIs within one second would end in a false "CPU stuck" panic, so the counting is wrong in that mode.
- Reach: `do_nmi()` calls the function only when `nmi_watchdog != NMI_NONE` (traps.c:1970-1972), and that needs the `watchdog` boot option. The Qubes default Xen command line has no `watchdog` (qubes-anaconda patch 0007, GRUB_CMDLINE_XEN_DEFAULT), and neither has the live command line of the Qubes OS 4.3.2 host perf3bm (`xl info`). The extra NMIs would come from Xen itself (NMI IPIs), the vPMU (off by default) or the platform (SERR or IOCHK on the boot CPU, which `pci_serr_error()` then disables); a guest chooses none of them.
- So it is a real miscount, but only in the non-default watchdog mode, and no guest can produce the extra NMIs (dom0 can, with debug key `N`, nmi.c:603).
- Newer code: dev-qubes changes only whitespace in this function.
- Earlier reports: none. earlier-reviews.tsv lists nmi.c only in the source lists of EXP-U56.

## X44-0150-01 | xen/common/irq.c:30 | init_one_irq_desc() sets desc->handler before the rest of the descriptor
Verdict: code-note.

- Code: `irq_desc_initialized()` means `desc->handler != NULL` (xen/irq.h:116). `init_one_irq_desc()` (common/irq.c:19) stores `desc->handler = &no_irq_type` (common/irq.c:30) before `spin_lock_init(&desc->lock)`, before the affinity mask is filled, and before `arch_init_one_irq_desc()` (x86/irq.c:396) allocates `desc->arch.cpu_mask` and its other masks. On failure it sets the handler back to NULL after the masks are freed.
- Defect: two readers act on a descriptor after testing only `irq_desc_initialized()`. `setup_vector_irq()` (x86/irq.c:758, called from `start_secondary()` at smpboot.c:409) reads `desc->arch.cpu_mask` (x86/irq.c:770-774). With CONFIG_NR_CPUS=256, `cpumask_var_t` is a pointer (cpumask.h:311) and is still NULL in a descriptor that was never initialized. `dump_msi()` (debug key `M`, msi.c:1464-1468) takes `desc->lock`, which `spin_lock_init()` may then overwrite while it is held. `create_irq()` reserves the descriptor (x86/irq.c:271-275) but that doesn't stop these readers, so a first-time `create_irq()` on one CPU can overlap them on another.
- Reach: the first-time `create_irq()` can come from a stub domain's MSI map. The readers run only when a CPU is brought up after boot (under Qubes that is dom0's CPU online request; boot and S3 resume run with no concurrent map calls) or when dom0 sends debug key `M`. The other readers either skip `no_irq_type` descriptors (`dump_irqs()`, x86/irq.c:2551) or run under stop_machine (`fixup_irqs()` from `__cpu_disable()`).
- Effect: a NULL read in `setup_vector_irq()` (Xen crash), or a lock whose ticket counters no longer match, so the next locker of that irq spins. Setting the handler last, after the rest of the descriptor, would close the window.
- Newer code: xen/common/irq.c is identical in dev-qubes, and `setup_vector_irq()` is unchanged.
- Earlier reports: none of this defect. EXP-U56 and EXP-U71 listed xen/common/irq.c as covered and clean.

## X44-0152-01 | xen/drivers/passthrough/amd/iommu_acpi.c:417 | parse_ivmd_block() swaps the IVMD read and write flags
Verdict: duplicate db85cf0d08.

- Code: for a unity-map IVMD block, r44 sets `iw` from ACPI_IVMD_READ and `ir` from ACPI_IVMD_WRITE (iommu_acpi.c:417-418). A region that the firmware marks read-only gets write-only access in the unity mapping Xen sets up for the named devices, and the reverse.
- Reach: IVMD blocks come from the firmware's IVRS table and the `ivmd=` boot option, not from a guest. The wrong permissions apply to the devices those blocks name, and such a device can be passed through to a qube.
- Effect: on firmware with one-sided IVMD flags, a device gets write access to a reserved region that should be read-only, or loses read access it needs. Flags with both bits set, the usual case, aren't affected.
- Newer code: fixed in dev-qubes by db85cf0d08 "xen/amd/iommu: Don't swap the IVMD read and write permissions" (Stefano Stabellini, 2026-10-20). r44 doesn't have it, so this is a backport question for the Xen 4.22 package, not a new report.

## X44-0152-02 | xen/drivers/passthrough/amd/iommu_acpi.c:1129 | an IO-APIC missing from IVRS indexes one past ioapic_sbdf[]
Verdict: code-note.

- Code: in `parse_ivrs_table()` the loop over IO-APICs (iommu_acpi.c:1121-1155) gets `idx == MAX_IO_APICS` from `ioapic_id_to_index()` for an IO-APIC the IVRS table doesn't describe. It prints an error and returns -ENXIO only when `amd_iommu_perdev_intremap` is set (iommu_acpi.c:1129-1135). Otherwise it goes on with that index: it reads `ioapic_sbdf[MAX_IO_APICS]`, one element past the array (iommu_intr.c:75), and may store an `xmalloc_array()` pointer there and memset through it (iommu_acpi.c:1138-1148).
- Reach: boot-time ACPI parsing. It needs firmware that leaves an IO-APIC out of IVRS and the non-default `iommu=no-amd-iommu-perdev-intremap` option (`amd_iommu_perdev_intremap` defaults to true, iommu_init.c:38; the option is parsed in drivers/passthrough/iommu.c:129-131). No guest value is involved.
- Effect: Xen reads and writes the memory just past `ioapic_sbdf[]` at boot. A `continue` after the error message would avoid it.
- Newer code: unchanged in dev-qubes.
- Earlier reports: none. EXP-U56 listed iommu_acpi.c as covered and clean.

## X44-0153-01 | xen/drivers/passthrough/amd/iommu_cmd.c:60 | a nested flush_command_buffer() shares the per-CPU poll slot
Verdict: needs-lab.

- Code: `flush_command_buffer()` (iommu_cmd.c:57) resets this CPU's `poll_slot` to CMD_COMPLETION_INIT (iommu_cmd.c:75), queues a COMPLETION_WAIT that stores CMD_COMPLETION_DONE into it, and spins until it reads DONE (iommu_cmd.c:81), with interrupts as the caller left them. The MSI ack path calls it again on the same CPU: `do_IRQ()` runs `desc->handler->ack()` (irq.c:2041), `ack_nonmaskable_msi_irq()` runs `move_native_irq()` for a pending move (irq.c:813), and `set_msi_affinity()`, `write_msi_msg()` (msi.c:206) and `update_intremap_entry_from_msi_msg()` end in `amd_iommu_flush_intremap()` (iommu_intr.c:472-476, iommu_cmd.c:381-385).
- Defect: the nested call resets the same slot and waits for DONE. If the outer call's COMPLETION_WAIT completes after that reset, the nested call returns before its own interrupt-table invalidation is done. Its own COMPLETION_WAIT writes DONE later; if the next `flush_command_buffer()` on that CPU has reset the slot by then, that call can also return before its own command, for example a page invalidation, is done.
- Reach: the outer call runs with interrupts enabled for the IOMMU page flushes that follow p2m changes, which a guest with a passed-through device causes with ordinary memory operations. The nested call needs an MSI with a pending affinity move (IRQ_MOVE_PENDING) to arrive on that CPU; moves follow the guest's vCPU or an MSI destination the guest programs. Only AMD hosts run this code.
- Effect: Xen treats an IOMMU invalidation as complete while the IOMMU may still use the old interrupt-remapping or translation entry. A test on an AMD host should record, at each exit from the wait loop, whether the IOMMU command head (IOMMU_CMD_BUFFER_HEAD_OFFSET) has passed that call's own COMPLETION_WAIT entry. An exit before that point shows the defect.
- Newer code: unchanged in dev-qubes. The per-CPU slot came with b175fc0c12 (2021-06-29, "AMD/IOMMU: redo awaiting of command completion"), not with an XSA fix. The VT-d queued-invalidation wait uses the same pattern: lead X44-0167-01 (XF44-0167).
- Earlier reports: none in the tracker. EXP-U56 listed iommu_cmd.c as covered and clean.

## X44-0153-02 | xen/drivers/passthrough/amd/iommu_cmd.c:213 | invalidate_iotlb_pages() passes the S flag mask as its shift
Verdict: duplicate 847d34f232.

- Code: `set_field_in_reg_u32(sflag, 0, IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK, IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK, &entry)` (iommu_cmd.c:213-215) passes the mask (0x1) where the shift (0) belongs (iommu-defs.h:224-225), so `(sflag << 1) & 0x1` is always 0 and the size bit is never set. A multi-page device IOTLB invalidation goes out as a single-page one.
- Reach: the function runs only from `amd_iommu_flush_iotlb()`, which returns at once unless the non-default `ats` option is on (iommu_cmd.c:285-286, ats.c:21-22).
- Effect: with `ats` on, a device's ATS cache can keep translations for the rest of a range that Xen unmapped.
- Newer code: fixed in dev-qubes by 847d34f232 "amd-vi: set the size flag in the IOTLB page invalidation command" (Stefano Stabellini, 2026-10-27). r44 doesn't have it.

## X44-0153-03 | xen/drivers/passthrough/amd/iommu_cmd.c:317 | amd_iommu_flush_all_iotlbs() walks d->pdev_list without its lock
Verdict: code-note.

- Code: `amd_iommu_flush_all_iotlbs()` (iommu_cmd.c:312) walks `for_each_pdev(d, pdev)` (iommu_cmd.c:317) holding neither `d->pci_lock` nor `pcidevs_lock()`. Its caller `_amd_iommu_flush_pages()` runs for every IOMMU page flush. Device assignment, deassignment and removal change that list under `pcidevs_lock()` and the write side of `d->pci_lock`.
- Reach: the walk runs only when `ats_enabled` is set (iommu_cmd.c:343), which needs the non-default `ats` option (ats.c:21-22). With it, the list changes come from dom0's device assignment and removal.
- Effect: with `ats` on, a walk that overlaps a device move or removal can follow a pdev that has left the list or been freed.
- Newer code: unchanged in dev-qubes.
- Earlier reports: none in the tracker. EXP-U56 listed iommu_cmd.c as covered and clean.

## X44-0153-04 | xen/drivers/passthrough/amd/iommu_cmd.c:288 | amd_iommu_flush_iotlb() calls pci_ats_enabled(), which BUG()s on a device without ATS
Verdict: code-note.

- Code: `amd_iommu_flush_all_iotlbs()` calls `amd_iommu_flush_iotlb()` (iommu_cmd.c:279) for every device of the domain, and that calls `pci_ats_enabled(pdev)` (iommu_cmd.c:288) before any ATS check. `pci_ats_enabled()` hits `BUG_ON(!pos)` when the device has no ATS capability (ats.h:35-36).
- Reach: only with the non-default `ats` option. Under Qubes defaults `amd_iommu_flush_iotlb()` returns at its first test (iommu_cmd.c:285-286) and `_amd_iommu_flush_pages()` skips the walk (iommu_cmd.c:343).
- Effect: with `ats` on, the first IOMMU page flush for a domain that owns a device without ATS stops Xen with a BUG.
- Newer code: unchanged in dev-qubes. The same defect is lead X44-0159-04 (XF44-0159, at ats.h:36).
- Earlier reports: only lead X44-0159-04 named above. EXP-U56 listed iommu_cmd.c as covered and clean.

## X44-0154-01 | xen/drivers/passthrough/amd/iommu_init.c:558 | each IO page fault is logged at host level and scans every BDF
Verdict: needs-lab.

- Code: for every IO_PAGE_FAULT event, `parse_event_log_entry()` prints a line at `XENLOG_ERR` (iommu_init.c:558), a host log level, so the default rate limit for guest-caused messages doesn't apply. It then walks all `ivrs_bdf_entries` BDFs, up to 65536, to find the device's aliases (iommu_init.c:576-579), and calls `pci_check_disable_device()`, which takes `pcidevs_lock()` (pci.c:1187). VT-d prints the same kind of fault at `XENLOG_G_WARNING` (vtd/iommu.c:971). The AMD work runs in the softirq tasklet `do_amd_iommu_irq()`, which is scheduled again while new entries keep arriving (iommu_init.c:615, 625).
- Defect: a fault that a guest's device causes is logged as a host error without the guest rate limit, and each one costs a full BDF scan in softirq context.
- Reach: a driver domain (sys-net, sys-usb) programs DMA in its passed-through device, and DMA to an address that isn't mapped makes the IOMMU log an IO_PAGE_FAULT. `pci_check_disable_device()` turns off bus mastering after PT_FAULT_THRESHOLD (10) faults close together (pci.c:1189-1205, pci.h:162), and the driver domain can turn bus mastering back on with a config space write.
- Effect: Xen CPU time in softirq context and console ring spam for every round of faults. A test on an AMD host should repeat that cycle from a driver domain, measure the time spent in `do_amd_iommu_irq()` and the console line rate, and check whether other domains' vCPUs on that CPU lose time.
- Newer code: unchanged in dev-qubes. r43 twin: X43-0050-01.
- Earlier reports: only the r43 twin named above. EXP-U56 listed iommu_init.c as covered and clean.

## X44-0154-02 | xen/drivers/passthrough/amd/iommu_init.c:884 | enable_iommu() on S3 resume takes iommu->lock twice in XT mode
Verdict: code-note.

- Code: `enable_iommu()` takes `iommu->lock` (iommu_init.c:858) and, when the IOMMU interrupt uses XT (x2APIC) mode, calls `set_x2apic_affinity()` with it held (iommu_init.c:882-884). `set_x2apic_affinity()` takes `iommu->lock` again (iommu_init.c:509). The lock is a plain `spinlock_t` (iommu.h:78), so the CPU spins forever.
- Reach: at boot, XT mode sets the interrupt up only in `amd_iommu_init_late()`: `amd_iommu_init()` passes `intr = !xt` (iommu_init.c:1486) and `amd_iommu_init_one()` skips the handler (iommu_init.c:1084), so the boot-time `enable_iommu()` never takes this branch. `amd_iommu_resume()` calls `enable_iommu()` once the interrupt exists (iommu_init.c:1606-1607), so every S3 resume on an AMD host in XT mode (`int_cap_xt_en`, set at iommu_init.c:1437 when Xen runs x2APIC and the IOMMU supports XT) takes it. Only dom0 starts S3.
- Effect: the host hangs on resume from S3. The code shows this without a test; it only depends on the host using XT mode.
- Newer code: unchanged in dev-qubes. r43 twins: X43-0050-02 and X43-0051-02.
- Earlier reports: only the r43 twins named above. EXP-U56 listed iommu_init.c as covered and clean.

## X44-0154-03 | xen/drivers/passthrough/amd/iommu_init.c:201 | resume resets the hardware ring pointers but keeps the software ones
Verdict: code-note.

- Code: on resume, `enable_iommu()` writes 0 to the hardware command buffer head and tail (`set_iommu_command_buffer_control()`, iommu_init.c:197-210, called at 897) and to the event and PPR log head and tail (iommu_init.c:250-286). Nothing resets `iommu->cmd_buffer.tail` or the logs' `head`: `disable_iommu()` leaves them, and only `iommu_reset_log()` sets `log->head = 0` (iommu_init.c:393).
- Defect: the next `send_iommu_command()` writes at the old software tail and moves the hardware tail past it (iommu_cmd.c:34-52), so the IOMMU runs the stale commands from slot 0 up to there again. Their COMPLETION_WAIT entries store DONE into per-CPU poll slots and can end the first wait after resume on that CPU early. If the old tail was the last slot, the new tail wraps to 0, equals the hardware head, and `send_iommu_command()` waits for a free slot forever (iommu_cmd.c:38-45). For the logs, `iommu_read_log()` starts at the old head, finds cleared entries, waits IOMMU_LOG_ENTRY_TIMEOUT (1000 times 1 us) and gives up without moving on (iommu_init.c:323-333), so new events stay unread until the log overflows and `iommu_reset_log()` runs.
- Reach: S3 resume only, which dom0 starts. In XT mode, X44-0154-02 hangs the resume before this matters.
- Effect: early completion of the first flushes after resume, a rare hang, and IOMMU events that go unread after resume.
- Newer code: unchanged in dev-qubes. r43 twins: X43-0050-03 and X43-0051-03.
- Earlier reports: only the r43 twins named above. EXP-U56 listed iommu_init.c as covered and clean.

## X44-0155-01 | xen/drivers/passthrough/amd/iommu_init.c:1582 | amd_iommu_suspend() turns translation off even when force_iommu is set
Verdict: needs-lab.

- Code: `amd_iommu_suspend()` calls `amd_iommu_crash_shutdown()` (iommu_init.c:1580-1582), which runs `disable_iommu()` on every IOMMU (iommu_init.c:1592) and clears translation, the command buffer and the logs. The VT-d suspend path leaves translation on when `force_iommu` is set (vtd/iommu.c:2978-2980). Xen sets `force_iommu` itself when it runs x2APIC with interrupt remapping (apic.c:844-845), so on such AMD hosts the flag is set under defaults.
- Defect: on an AMD host with `force_iommu` set, DMA passes the IOMMU untranslated between `amd_iommu_suspend()` and the platform's entry into S3, while the VT-d driver keeps translating in the same case.
- Reach: dom0 starts S3. DMA in that window comes from devices that driver domains (sys-net, sys-usb) program, if a device is still mastering when dom0 suspends.
- Effect: untranslated DMA from a passed-through device for the length of the window. A test on an AMD host should keep a passed-through device doing DMA while dom0 enters S3, and check whether a device write to an address outside its domain's IOMMU mappings is still blocked after `amd_iommu_suspend()`.
- Newer code: unchanged in dev-qubes. r43 twin: X43-0051-01. The VT-d side of the same window, when `force_iommu` is off, is lead X44-0166-01 (XF44-0166).
- Earlier reports: only the r43 twin named above. EXP-U56 listed iommu_init.c as covered and clean.

## X44-0155-02 | xen/drivers/passthrough/amd/iommu_init.c:1607 | amd_iommu_resume() deadlocks on iommu->lock in XT mode
Verdict: duplicate X44-0154-02.

- The same double lock as X44-0154-02, seen from its caller: `amd_iommu_resume()` (iommu_init.c:1606-1607) calls `enable_iommu()`, which holds `iommu->lock` (858) when it calls `set_x2apic_affinity()` (884), and that takes the lock again (509).

## X44-0155-03 | xen/drivers/passthrough/amd/iommu_init.c:1607 | amd_iommu_resume() leaves the software ring pointers as they were
Verdict: duplicate X44-0154-03.

- The same state as X44-0154-03, seen from its caller: after `amd_iommu_resume()` the hardware command head and tail and the log pointers are 0, while `iommu->cmd_buffer.tail` and the logs' `head` keep their values from before suspend.
