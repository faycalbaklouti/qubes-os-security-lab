# X44-0170 Bug-Class Checklist — `xen/drivers/passthrough/x86/iommu.c:1-846`

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; `.config`: `CONFIG_PV=y`, `CONFIG_PV32=n`, `CONFIG_HVM=y`, `CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_IOMMU_QUARANTINE_BASIC=y`, `CONFIG_DEBUG=n`).

## Reachability Note Check (`scope.tsv`)
- `scope.tsv` class `G` is accurate, but its boilerplate note (*"IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*) is inaccurate for `x86/iommu.c`.
- This file has no fault handling, pirq/MSI binding, MSI-X emulation, or device interrupt delivery. Eighteen of 27 functions are boot-only (`__init`/`__hwdom_init`) or dom0-only (`assign_device`, PCI add/remove, CPU hotplug, S3 resume).
- Actual guest/stubdom reachability in `x86/iommu.c` is: (1) P2M map/unmap operations on non-shared-PT domains (`!iommu_use_hap_pt(d)`, always false on AMD) reaching `iommu_alloc_pgtable()`, `iommu_queue_free_pgtable()`, and `free_queued_pgtables()`; (2) domain teardown reaching `iommu_free_pgtables()` (raceable by a still-running stubdom), `iommu_identity_map_teardown()`, and `arch_iommu_domain_destroy()`; and (3) indirect driver-domain GSI EOI/mask reaching `iommu_update_ire_from_apic()` and `iommu_read_apic_from_ire()` with Xen-internal arguments.

## Bug-Class Pass

### a. Sizes, counts, and indices from a guest
- Checked all 27 functions and file-scope globals (`1-846`). No function accepts a guest-supplied size, count, or index directly.
- Checked internal arithmetic: `iommu_identity_mapping()` (`229-230`, `253`, `275`) uses ACPI RMRR/IVMD inclusive `[base, end]` with `base < end` and `PAGE_ALIGN_4K(end) >> PAGE_SHIFT_4K`; `iommu_init_domid()` / `iommu_alloc_domid()` / `iommu_free_domid()` (`544-589`) size the bitmap to `UINT16_MAX - DOMID_MASK` (`0x8000` bits) and map allocated pseudo-domids to `0x8000..0xFFFF`, disjoint from `DOMID_INVALID` (`0x7FF4`); `iommu_alloc_pgtable()` (`646-658`) loops `i = 4; i < 512; i += 4` (strictly within 512 `uint64_t` entries); `map_subtract_iomemcap()`, `identity_map()`, `arch_iommu_hwdom_init()`, and `iommu_unity_region_ok()` are boot-only (`__init`/`__hwdom_init`).
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in the file: `p[0..3]` and `p[i+0..3]` in `iommu_alloc_pgtable()` (`646-657`, fixed loop bounds), and `e820.map[i]` in `arch_iommu_hwdom_init()` (`460`, boot-only). No guest-controlled array indices exist in this chunk.
- Leads: none.

### c. Guest memory double fetch / `copy_*_guest` / `guest_handle_okay`
- Checked lines `1-846`: despite `#include <xen/guest_access.h>` (`20`), no function performs `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest handle dereferences.
- Leads: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked `hd->arch.mapping_lock`, `hd->arch.pgtables.lock`, `pcidevs_lock`, and per-CPU lockless `free_pgt_list` across `iommu_identity_mapping()` (`224-308`), `iommu_identity_map_teardown()` (`310-320`), `iommu_alloc_domid()` (`556-577`), `iommu_free_domid()` (`579-590`), `iommu_free_pgtables()` (`592-619`), `iommu_alloc_pgtable()` (`621-671`), `free_queued_pgtables()` (`684-705`), `iommu_queue_free_pgtable()` (`707-718`), and `cpu_callback()` (`720-753`).
- `iommu_free_pgtables()` (`602-617`) drains `hd->arch.pgtables.list` via `page_list_remove_head()` without acquiring `hd->arch.pgtables.lock`, and relies on `spin_barrier(&hd->arch.mapping_lock)` + `clear_root_pgtable()`, which do not serialize against `amd_iommu_{map,unmap}_page()` (`amd/iommu_map.c:479,546`) and `intel_iommu_{map,unmap}_page()` (`vtd/iommu.c:2184,2266`) invoking `queue_free_pt()` -> `iommu_queue_free_pgtable()` after `spin_unlock(&hd->arch.mapping_lock)`.
- `free_queued_pgtables()` (`684-705`) and `iommu_queue_free_pgtable()` (`707-718`) rely on an unverified assumption (`673-678`) that a paging-structure-cache-invalidating IOTLB flush occurs before the per-CPU tasklet frees queued page tables; `xenmem_add_to_physmap()` (`xen/common/memory.c:1022-1076`) sets `this_cpu(iommu_dont_flush_iotlb) = 1`, which discards `IOMMU_FLUSHF_all` (causing AMD `PDE=0` on `size=1`) and skips flushing completely on error when `done == 0` (on both AMD-Vi and non-shared-PT Intel VT-d).
- Non-security dom0-only observation (`cpu_callback()` line `748`): on `CPU_DOWN_FAILED`, `tasklet_schedule(tasklet)` schedules `cpu`'s tasklet on the calling CPU (`smp_processor_id()`) instead of `tasklet_schedule_on_cpu(tasklet, cpu)`, violating `ASSERT(list == &this_cpu(free_pgt_list))` (`690`) and lockless per-CPU ownership of `free_pgt_list`. Only reachable via dom0 CPU hotplug.
- `iommu_identity_mapping()` / `iommu_identity_map_teardown()` and `iommu_{alloc,free}_domid()` are properly serialized under `pcidevs_lock` (or zero-ref single-threaded final destroy).
- Leads: `X44-0170-01`, `X44-0170-02`.

### e. Reference counts
- Checked `map->count` in `iommu_identity_mapping()` (`253, 257, 283`): balanced across add/remove, frees `map` and clears identity p2m entries only at zero.
- Checked `alloc_domheap_page(NULL, memflags)` (`633`) vs `free_domheap_page(pg)` (`612`, `694`): IOMMU page-table pages carry no domain ownership refs; under `X44-0170-01`, the same `pg` can be freed once by `iommu_free_pgtables()` (`612`) and queued for a second `free_domheap_page(pg)` by `queue_free_pt()` -> `iommu_queue_free_pgtable()` -> `free_queued_pgtables()` (`694`).
- `iommu_alloc_pgtable()` allocation count for HVM/PVH domains is bounded by the domain's HAP P2M memory pool (`p2m_set_entry` allocates P2M tables first).
- Leads: `X44-0170-01`.

### f. Error paths leaving state half-updated
- Checked `iommu_hardware_setup()` (`119-125`, `139-144`), `iommu_identity_mapping()` (`286-305`), `iommu_alloc_pgtable()` (`634-635`), and `iommu_unity_region_ok()` (`808-834`).
- In `xenmem_add_to_physmap()` (`xen/common/memory.c:1031-1064`), a failure in `p2m_add_page()` (`p2m.c:2092`) after `p2m_remove_page()` (`p2m.c:2088`) already coalesced and queued an IOMMU page table via `iommu_queue_free_pgtable()` breaks out with `done` unincremented, leaving the queued page table to be freed by `free_queued_pgtables()` with no IOTLB/PDC flush (`X44-0170-02`).
- Non-security dom0-boot-only observation (`identity_map()` lines `382-403`): if `info->mmio_ro` is true and `!iomem_access_permitted(d, s, e)` and the per-frame `iommu_map()` fails (`rc < 0`), `break` at `391` exits the permission-checking loop with `s <= e` and falls into the unchecked bulk `iommu_map(d, _dfn(s), _mfn(s), e - s + 1, ...)` at `398`. Strictly `__hwdom_init` boot-only for dom0.
- Leads: `X44-0170-02`.

### g. Hypercall continuations and preemption
- Checked `iommu_free_pgtables()` (`614-615`): returns `-ERESTART` every 256 pages on `general_preempt_check()`; `domain_relinquish_resources()` (`arch/x86/domain.c:2487-2491`) preserves `PROG_iommu_pagetables` across continuations. Quarantine callers (`amd/iommu_map.c:893`, `vtd/iommu.c:2064`) spin `while (iommu_free_pgtables(dom_io) == -ERESTART)` on tiny quarantine trees under dom0 PCI removal.
- Checked `free_queued_pgtables()` (`701-702`): calls `process_pending_softirqs()` every 512 pages; `free_pgt_tasklet` runs in idle vCPU context (`tasklet_init`, `t->is_running = 1`), so softirq processing cannot re-enter `free_queued_pgtables()`.
- Checked `identity_map()` (`370, 395, 403`): calls `process_pending_softirqs()` (boot-only).
- Leads: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Under Qubes release config (`CONFIG_DEBUG=n`), all `ASSERT()` calls (`109, 137, 213, 234, 235, 336, 363, 394, 406, 549, 565, 581, 586, 644, 690`) compile out. Checked every site:
  - `690` (`ASSERT(list == &this_cpu(free_pgt_list))`): compiled out in release, masking the dom0-only `CPU_DOWN_FAILED` bug at `748`.
  - `213` (`arch_iommu_domain_destroy`): entire function becomes a no-op in release; `iommu_teardown` runs immediately before it (`passthrough/iommu.c:296`).
  - `234-235`, `549`, `565`, `581`, `586`: all callers hold `pcidevs_lock` and pass internal/ACPI-validated values.
- `BUG()` at `589` (`iommu_free_domid`): dom0-only PCI paths; every caller resets `pseudo_domid = DOMID_INVALID` immediately after freeing.
- `BUG_ON` (`425`) and `panic` (`187, 190, 449, 456, 480, 486, 496, 508`): all inside `__hwdom_init` boot-only functions.
- Leads: none.

### i. Uninitialized data copied to a guest
- Checked lines `1-846`: no structure or buffer is copied to guest memory anywhere in this file.
- Leads: none.

### j. 32-bit compat; PV / HVM / PVH differences; state of other vCPUs
- `CONFIG_PV32` is disabled in Qubes `.config`; no compat code exists in `x86/iommu.c`.
- HVM/PVH shared-PT vs non-shared-PT split: Intel VT-d with shared EPT (`iommu_use_hap_pt(d) == true`) bypasses `iommu_alloc_pgtable` / `iommu_queue_free_pgtable` / `free_queued_pgtables` / `iommu_free_pgtables` (list stays empty). AMD-Vi unconditionally disables shared page tables (`amd/iommu_init.c:1474`), and Intel hosts without EPT-VT-d sharing or with `iommu=no-sharept` also have `iommu_use_hap_pt(d) == false`, exposing both `X44-0170-01` and `X44-0170-02` to HVM driver domains (`sys-net`/`sys-usb`) and their PV64 stubdoms.
- Cross-vCPU/cross-domain concurrency: `X44-0170-01` involves another CPU (stubdom vCPU) concurrently executing `queue_free_pt()` against `iommu_free_pgtables()` during teardown; `X44-0170-02` involves passed-through PCI DMA referencing stale IOMMU PDC/IOTLB entries after `free_queued_pgtables()` frees the page table on the idle tasklet.
- Leads: `X44-0170-01`, `X44-0170-02`.

### k. XSM checks
- No `xsm_*` calls in `x86/iommu.c` (despite `#include <xsm/xsm.h>` at `25`). Entry-point authorization occurs in callers: under Qubes defaults (`CONFIG_XSM=n`), dummy `XSM_TARGET` allows an HVM driver domain to invoke `XENMEM_add_to_physmap(XENMAPSPACE_gmfn_range)` on `DOMID_SELF` (`X44-0170-02`), and allows a PV64 stubdom (`curr_d->target == d`) to invoke `XENMEM_populate_physmap` / `XENMEM_exchange` / `XENMEM_add_to_physmap` on `d` (`X44-0170-01`, `X44-0170-02`).
- Leads: none (XSM checks themselves are as designed; interaction noted under `X44-0170-01` and `X44-0170-02`).

### l. Chunk XSA history (`XSA-285`, `XSA-378`, `XSA-460`)
- **XSA-285 (`1f0b0bb7773d`):** Type-refcount race in `arch_iommu_populate_page_table()`, which has since been removed from `x86/iommu.c`.
- **XSA-378 (`c0e19d7c6c42`):** Generalized RMRR/IVMD tracking into `iommu_identity_mapping()` (`224-308`) with overlap/access-mismatch rejection (`249-250, 275-276`); checks remain intact.
- **XSA-460 (`beadd68b5490`):** Moved `list_add_tail(&map->list, &hd->arch.identity_maps)` ahead of `set_identity_p2m_entry()` loop (`290-305`) so partial failures remain tracked for teardown; fix is intact in `x86/iommu.c`.
- Reviewing the file's other lifecycle/deferred-freeing paths for the same class of race/ordering bugs yielded `X44-0170-01` and `X44-0170-02`.
- Leads: `X44-0170-01`, `X44-0170-02`.
