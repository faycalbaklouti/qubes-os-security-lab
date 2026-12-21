# XF44-0170 Summary — Chunk `X44-0170` (`xen/drivers/passthrough/x86/iommu.c:1-846`)

## Counts
- Total functions: 27
- `clean`: 6 (`iommu_update_ire_from_apic`, `iommu_read_apic_from_ire`, `arch_iommu_domain_destroy`, `iommu_identity_mapping`, `iommu_identity_map_teardown`, `iommu_alloc_pgtable`)
- `lead`: 3 (`iommu_free_pgtables`, `free_queued_pgtables`, `iommu_queue_free_pgtable`) — covering 2 distinct defects
- `unreachable`: 18
- `not-built`: 0
- `ledger_check.py`: `OK X44-0170 rows=27`

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- **X44-0170-02** (`xen/drivers/passthrough/x86/iommu.c:694`, `free_queued_pgtables()` / `iommu_queue_free_pgtable()`): `free_queued_pgtables()` frees coalesced IOMMU page tables to Xen's global domheap assuming an IOTLB and paging-structure-cache flush completed, but `XENMEM_add_to_physmap(XENMAPSPACE_gmfn_range)` sets `this_cpu(iommu_dont_flush_iotlb) = 1` (`xen/common/memory.c:1024`), which (a) on error in `p2m_add_page()` (`done == 0`, e.g., out-of-range `gpfn`) skips all IOTLB/PDC flushes on both AMD-Vi and non-shared-PT Intel VT-d, and (b) on normal `size == 1` success discards `IOMMU_FLUSHF_all`, causing AMD-Vi to issue `INVALIDATE_IOMMU_PAGES` with `PDE = 0`. Deterministically triggerable by an unprivileged HVM driver domain (`sys-net`/`sys-usb`) on `DOMID_SELF` on all AMD Qubes hosts and non-shared-PT Intel hosts. Present identically in `r43`, `r44`, and upstream `dev-qubes` `119f9b8f47` (note: an unmerged `xen-devel` series `"[PATCH v2 2/4] IOMMU: record the flushes skipped under iommu_dont_flush_iotlb"` appeared on-list in Oct/Nov 2026).

### High defect / Medium trigger under Qubes defaults
- **X44-0170-01** (`xen/drivers/passthrough/x86/iommu.c:610`, `iommu_free_pgtables()` / `iommu_queue_free_pgtable()`): `iommu_free_pgtables()` drains and frees `hd->arch.pgtables.list` without acquiring `hd->arch.pgtables.lock`, while `amd_iommu_{map,unmap}_page()` and `intel_iommu_{map,unmap}_page()` invoke `queue_free_pt()` -> `iommu_queue_free_pgtable()` after releasing `hd->arch.mapping_lock`. Neither `spin_barrier(&hd->arch.mapping_lock)` nor `clear_root_pgtable()` waits for in-flight `queue_free_pt()`, allowing concurrent list corruption and double-free of IOMMU page-table pages if a compromised stubdom executes `XENMEM_populate_physmap`/`XENMEM_exchange` (`extent_order = 9`) on a non-shared-PT HVM driver domain concurrently with `domain_kill(d)` -> `iommu_free_pgtables(d)`. Present identically in `r43`, `r44`, and upstream `dev-qubes` `119f9b8f47`.

## Non-Security Observations (Dom0 / Boot Only)
- `cpu_callback()` (`iommu.c:748`): on `CPU_DOWN_FAILED`, calls `tasklet_schedule(tasklet)` instead of `tasklet_schedule_on_cpu(tasklet, cpu)`, scheduling `cpu`'s per-CPU `free_pgt_tasklet` on the driving CPU (`smp_processor_id()`). Only reachable via dom0 CPU hotplug.
- `identity_map()` (`iommu.c:382-403`): on `info->mmio_ro` when `!iomem_access_permitted(d, s, e)` and a per-frame `iommu_map()` fails (`rc < 0`), `break` exits the permission loop with `s <= e` and falls into the bulk `iommu_map()` at line `398`. Strictly `__hwdom_init` dom0 boot-only.

## Reachability Note (`scope.tsv`)
- Class `G` is accurate, but `scope.tsv`'s generic note (claiming fault handling, pirq/MSI binding, MSI-X writes, and device interrupts) does not match `x86/iommu.c`. Actual guest/stubdom reachability is through P2M-driven IOMMU page-table allocation/freeing (`iommu_alloc_pgtable`, `iommu_queue_free_pgtable`, `free_queued_pgtables`), domain teardown (`iommu_free_pgtables`, `iommu_identity_map_teardown`, `arch_iommu_domain_destroy`), and indirect GSI EOI/mask wrappers (`iommu_update_ire_from_apic`, `iommu_read_apic_from_ire`).

## Model Record
- Source audit, sequential function review (`LEDGER.tsv`), bug-class sweep (`CHECKLIST.md`), lead verification and duplicate/variant checks (`FINDINGS.md`), and summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, all assistant turns in session transcript; no refusal fallbacks occurred). Source review only; no submitted code or public prose was written.
