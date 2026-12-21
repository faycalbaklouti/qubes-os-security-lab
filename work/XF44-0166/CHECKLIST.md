# Bug-Class Checklist: X44-0166 (`xen/drivers/passthrough/vtd/iommu.c:2951-3297`)

Checked all 8 functions (`vtd_suspend`, `vtd_crash_shutdown`, `vtd_resume`, `vtd_dump_page_table_level`, `vtd_dump_page_tables`, `fill_qpt`, `intel_iommu_quarantine_init`, `vtd_quiesce`) and trailing `vtd_ops` / `intel_iommu_init_ops` tables (lines 3251-3287).

## a. Sizes, counts, and indices from a guest
- Checked `iommu_state[i]` indexing (`i = iommu->index`) in `vtd_suspend:2974-2976` and `vtd_resume:3045-3048`: `nr_iommus` is fixed at `__init` in `iommu_alloc` (`iommu.c:1277`) before `iommu_state` allocation (`iommu.c:2647`); no guest input.
- Checked `pt_vaddr[i]` (`0 <= i < PTE_NUM`, `PTE_NUM == 512`) in `vtd_dump_page_table_level:3069` and `this[i]` in `fill_qpt:3111`: fixed compile-time bound.
- Checked `pgs[level]` in `fill_qpt:3117-3139` and `intel_iommu_quarantine_init:3160,3216,3219`: `level = agaw_to_level(hd->arch.vtd.agaw)` (max 6, so `level - 1 <= 5` fits `pgs[6]`).
- Leads produced: none.

## b. Guest-controlled array indices without nospec
- Checked all array accesses (`iommu_state[i]`, `pt_vaddr[i]`, `this[i]`, `pgs[level]`) across lines 2951-3297. None use guest-supplied indices.
- Leads produced: none.

## c. Guest memory read twice / copy_*_guest / handles
- No `copy_from_guest`, `copy_to_guest`, or guest handles exist in this chunk.
- Checked PTE reads in `vtd_dump_page_table_level:3075-3088`: `*pte` is read multiple times without `READ_ONCE` or `hd->arch.mapping_lock` while `process_pending_softirqs()` runs at line 3072 (dom0 debug key `o` only; HAP-shared domains are skipped at `iommu.c:255`).
- Leads produced: none.

## d. Locking, RCU, teardown races, use-after-free
- Checked `vtd_suspend:2952-2993` and `vtd_resume:3016-3053`: run on BSP under `pm_lock` with domains frozen, non-boot CPUs offline, and local IRQs disabled (`power.c:181-213`). `vtd_resume` takes `iommu->register_lock` around MMIO writes (`3030`, `3047`); `vtd_suspend:2976` reads `DMAR_FECTL_REG` unlocked with single CPU and IRQs off.
- Checked `vtd_quiesce:3233-3249`: intentionally lockless MMIO write to avoid deadlock in crash/shutdown context (`smp_send_stop`, `nmi_shootdown_cpus`).
- Checked `vtd_dump_page_table_level:3055-3092` and `vtd_dump_page_tables:3094-3102`: called under `rcu_read_lock(&domlist_read_lock)` (`iommu.c:248`) without `hd->arch.mapping_lock`; concurrent PTE clearing or domain teardown can race with the walk (dom0 debug key `o` only).
- Checked `intel_iommu_quarantine_init:3154-3231` and `fill_qpt:3104-3152`: temporary use of `dom_io`'s `hd->arch.vtd.pgd_maddr` and `hd->arch.pgtables.list` is serialized by `pcidevs_lock()` (`pci.c:905,1606`, asserted at `3167`).
- Leads produced: none.

## e. Reference counts
- Checked page allocations in `fill_qpt:3124` and `intel_iommu_quarantine_init:3181`: pages come from `iommu_alloc_pgtable(hd, 0)` (tracked on `hd->arch.pgtables.list`), moved to `pdev->arch.pgtables_list` at `3225`, and released via `quarantine_teardown` (`3228`) on error or when `!scratch_page && !rmrr_found`.
- Checked domain/IRQ/grant refcounts: none acquired or released in this chunk; `map_vtd_domain_page` / `unmap_vtd_domain_page` pairs are balanced across `3066/3091`, `3133/3135`, `3145/3147`, and `3218/3220`.
- Leads produced: none.

## f. Error paths and half-updated state
- Checked `vtd_suspend:2962-2990`: returns early on `iommu_flush_all()` error before mutating hardware; however, when `!force_iommu`, line `2982` disables VT-d DMA translation while passed-through PCI devices in untrusted driver domains remain powered on before S3/S5 entry, and line `2988` skips `disable_qinval` when `iommu_intremap && !iommu_x2apic_enabled` though `lapic_suspend` only disables x2APIC IR when `iommu_x2apic_enabled`.
- Checked `vtd_resume:3039-3052`: if `init_vtd_hw(true)` fails and `!force_iommu`, it falls through and still calls `iommu_enable_translation(drhd)` (hardware/firmware error path only; no guest trigger).
- Checked `fill_qpt:3124-3142`: on recursive `-ENOMEM` (`3134`), lines `3139-3141` still populate `*pte` before loop exit, and `fill_qpt` omits `iommu_sync_cache()` on populated tables (unreachable under Qubes `CONFIG_IOMMU_QUARANTINE_BASIC=y`; on error caller invokes `quarantine_teardown`).
- Checked `intel_iommu_quarantine_init:3171-3228`: under `scratch_page=false`, `pdev->arch.leaf_mfn` remains `0` while `pdev->arch.vtd.pgd_maddr` is retained for RMRR devices, causing the next call to call `clear_domain_page(_mfn(0))` at `3173`. Also, if `scratch_page=true` and `fill_qpt` fails before allocating `pgs[0]`, line `3222` evaluates `page_to_mfn(NULL)` (unused since `quarantine_teardown` runs at `3228`).
- Checked `vtd_dump_page_tables:3100`: omits a `!hd->arch.vtd.pgd_maddr` guard before calling `vtd_dump_page_table_level` (dom0 debug key `o` only).
- Leads produced: `X44-0166-01`, `X44-0166-02`.

## g. Hypercall continuations and preemption
- Checked `vtd_dump_page_table_level:3071-3072`: calls `process_pending_softirqs()` every 2 PTEs (dom0 debug key `o` only).
- Checked `vtd_suspend`, `vtd_resume`, `vtd_crash_shutdown`, `vtd_quiesce`: loop bounded by `nr_iommus` (small fixed DRHD count).
- Checked `fill_qpt` (`3111`): bounded to at most 512 iterations per allocated/RMRR-populated level (max depth 5; unreachable under Qubes defaults).
- Checked `intel_iommu_quarantine_init:3190`: bounded by ACPI RMRR entry count.
- Leads produced: none.

## h. ASSERT-only checks, BUG/BUG_ON/domain_crash/panic paths
- `CONFIG_DEBUG` is off in Qubes `xen/.config`, so `ASSERT`s at `intel_iommu_quarantine_init:3167-3169` are compiled out; checked all callers (`pci.c:905,1606`) confirm `pcidevs_lock()` is held and `dom_io` state is clean on entry.
- Checked `panic()` at `vtd_resume:3040`: only triggered if `init_vtd_hw(true)` fails on S3 resume with `force_iommu` set; hardware/firmware failure only, not guest-triggerable.
- No `BUG()`, `BUG_ON()`, or `domain_crash()` in this chunk.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- No data is copied to any guest in this chunk (`vtd_dump_page_table_level` prints only to the Xen console).
- Leads produced: none.

## j. 32-bit compat, PV/HVM/PVH differences, other vCPU state
- No 32-bit compat or guest-mode branching in this chunk; `CONFIG_PV32` is off.
- `vtd_suspend`/`vtd_resume` run after `freeze_domains()` and `disable_nonboot_cpus()`, stopping guest vCPUs but not passed-through PCI bus-master DMA (`X44-0166-01`).
- `iommu_dump_page_tables` skips HAP-shared HVM/PVH domains (`iommu.c:255`).
- Leads produced: `X44-0166-01`.

## k. XSM checks for stub / driver domains
- Checked hypercall gates reaching this chunk under dummy XSM (`CONFIG_XSM` is off):
  - `XENPF_enter_acpi_sleep` (`vtd_suspend`, `vtd_resume`): `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`, dom0 only).
  - `XEN_SYSCTL_debug_keys` (`vtd_dump_page_tables*`): `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:45`, dom0 only).
  - `XEN_DOMCTL_assign_device` / `deassign_device`: dom0-only domctl; however, domain teardown (`pci_release_devices`) invokes `deassign_device` -> `intel_iommu_quarantine_init` whenever a driver domain exits or crashes (`X44-0166-02`).
- Leads produced: `X44-0166-02`.

## l. Chunk XSA history (`xsa-history.tsv`)
- Checked all 15 XSAs listed for `xen/drivers/passthrough/vtd/iommu.c`. Two directly touched this chunk:
  - **XSA-302 (`319f9a0ba94c`)**: introduced PCI quarantine (`intel_iommu_quarantine_init`). Later rework (`14dd241aad`) introduced the `clear_domain_page(pdev->arch.leaf_mfn)` MFN-0 zeroing bug (`X44-0166-02`) and dropped `iommu_sync_cache()` from `fill_qpt`.
  - **XSA-445 (`3af0a4f9228c`)**: fixed `agaw` level selection in `intel_iommu_quarantine_init:3159` (`hd->arch.vtd.agaw`), which is complete for the level bound (`pgs[6]`), but left the adjacent `leaf_mfn` defect at line `3173`.
- Also reviewed commit `3890bbbfc3` (historical security fix keeping VT-d enabled during suspend when `force_iommu` is set): incomplete because `force_iommu` stays false under Qubes defaults when `iommu_x2apic_enabled` is false (`X44-0166-01`).
- Leads produced: `X44-0166-01`, `X44-0166-02`.

## `scope.tsv` reachability check
- `scope.tsv` classifies `vtd/iommu.c` as `G` with reachability note citing DMA mappings/faults, pirq/MSI binding, EOI/MSI-X writes, and device interrupts. For chunk `X44-0166` (`2951-3297`), none of the 8 functions are reached via pirq/MSI binding or MSI-X writes; instead, driver-domain reachability enters via domain teardown/quarantine (`intel_iommu_quarantine_init`) and active PCI DMA across dom0-initiated S3/S5 suspend (`vtd_suspend`), while the other 6 functions are dom0-only or unreachable under Qubes defaults.
