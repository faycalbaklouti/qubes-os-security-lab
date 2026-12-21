# X44-0170 Findings — `xen/drivers/passthrough/x86/iommu.c:1-846`

## LEAD X44-0170-01 | xen/drivers/passthrough/x86/iommu.c:610 | `iommu_free_pgtables()` drains `pgtables.list` without `pgtables.lock` and races with out-of-lock `queue_free_pt()`

### Attacker Path and Call Chain
Two concurrent execution paths on a non-shared-PT HVM driver domain `d` (e.g., `sys-net` or `sys-usb`, `is_iommu_enabled(d) == true`, `iommu_use_hap_pt(d) == false`):

- **CPU 0 (teardown path):**
  1. `XEN_DOMCTL_destroydomain` -> `domain_kill(d)` (`xen/common/domain.c:1307-1335`): pauses `d` (not its stubdom `d_stub`), sets `d->is_dying = DOMDYING_dying`, runs `domain_teardown(d)` and `evtchn_destroy(d)`.
  2. `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2442-2491`) -> `pci_release_devices(d)` (`2483`) -> `PROG_iommu_pagetables`: `iommu_free_pgtables(d)` (`xen/drivers/passthrough/x86/iommu.c:592-619`).
  3. `iommu_free_pgtables(d)` executes `spin_barrier(&hd->arch.mapping_lock)` (`602`), `clear_root_pgtable(d)` (`608`), and drains `&hd->arch.pgtables.list` with `page_list_remove_head()` (`610`) and `free_domheap_page(pg)` (`612`) without acquiring `hd->arch.pgtables.lock`.

- **CPU 1 (concurrent compromised PV64 stubdom `d_stub` with `d_stub->target == d`):**
  1. `__HYPERVISOR_memory_op(XENMEM_populate_physmap)` (`xen/common/memory.c:1559-1615`, `extent_order = 9`, permitted by `CONFIG_DOMU_MAX_ORDER = PAGETABLE_ORDER = 9` at `xen/arch/x86/include/asm/config.h:18` and `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` at `memory.c:1592`) or `XENMEM_exchange` (`memory.c:680, 745-755, 907`, `out.extent_order = 9`, `xsm_memory_exchange(XSM_TARGET, d)`).
  2. `populate_physmap()` (`memory.c:409`) or `memory_exchange()` (`memory.c:907`) -> `guest_physmap_add_page(d, _gfn(gpfn), mfn, 9)` (`xen/arch/x86/mm/physmap.c:53`) -> `p2m_add_page(d, gfn, mfn, 9, p2m_ram_rw)` (`xen/arch/x86/mm/p2m.c:623, 758`) -> `p2m_set_entry()`.
  3. `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:750`, AMD) or `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:984`, Intel non-shared-PT) -> `iommu_legacy_map(d, _dfn(gfn), mfn, 512, iommu_flags)` (`xen/drivers/passthrough/iommu.c:391`) -> `iommu_map()` (`352`).
  4. `amd_iommu_map_page()` (`xen/drivers/passthrough/amd/iommu_map.c:399-480`, `level = 2`) or `intel_iommu_map_page()` (`xen/drivers/passthrough/vtd/iommu.c:2073-2186`, `level = 2`): acquires `hd->arch.mapping_lock`, replaces a non-leaf L2 PTE (pointing to an L1 IOMMU table `old`) with a 2MB superpage PTE, **releases `hd->arch.mapping_lock`** (`amd/iommu_map.c:471`, `vtd/iommu.c:2175`), and then calls `queue_free_pt(hd, old_mfn, level)` (`amd/iommu_map.c:479`, `vtd/iommu.c:2184`) outside `mapping_lock` -> `iommu_queue_free_pgtable(hd, mfn_to_page(mfn))` (`xen/drivers/passthrough/x86/iommu.c:707-718`). (The same out-of-lock `queue_free_pt()` call exists in `amd_iommu_unmap_page()` at `amd/iommu_map.c:539-546` and `intel_iommu_unmap_page()` at `vtd/iommu.c:2259-2267`.)

### Attacker Control, Defect, and Quoted Code
The stubdom chooses a 2MB-aligned `gpfn` currently populated with 4K mappings (backing an L1 IOMMU page table `P_L1` on `hd->arch.pgtables.list`) and supplies `extent_order = 9` to `XENMEM_populate_physmap` or `XENMEM_exchange` targeting `d`. Because `amd_iommu_map_page()` / `intel_iommu_map_page()` drop `hd->arch.mapping_lock` before calling `queue_free_pt()`, neither `spin_barrier(&hd->arch.mapping_lock)` nor `clear_root_pgtable(d)` in `iommu_free_pgtables()` waits for `queue_free_pt()` to finish. Furthermore, `iommu_free_pgtables()` pops from `&hd->arch.pgtables.list` without holding `hd->arch.pgtables.lock`, while `iommu_queue_free_pgtable()` concurrently calls `page_list_del(pg, &hd->arch.pgtables.list)` under `hd->arch.pgtables.lock`:

```c
/* xen/drivers/passthrough/x86/iommu.c:601-617 */
    /* After this barrier, no new IOMMU mappings can be inserted. */
    spin_barrier(&hd->arch.mapping_lock);

    /*
     * Pages will be moved to the free list below. So we want to
     * clear the root page-table to avoid any potential use after-free.
     */
    iommu_vcall(hd->platform_ops, clear_root_pgtable, d);

    while ( (pg = page_list_remove_head(&hd->arch.pgtables.list)) )
    {
        free_domheap_page(pg);

        if ( !(++done & 0xff) && general_preempt_check() )
            return -ERESTART;
    }
```

```c
/* xen/drivers/passthrough/x86/iommu.c:707-718 */
void iommu_queue_free_pgtable(struct domain_iommu *hd, struct page_info *pg)
{
    unsigned int cpu = smp_processor_id();

    spin_lock(&hd->arch.pgtables.lock);
    page_list_del(pg, &hd->arch.pgtables.list);
    spin_unlock(&hd->arch.pgtables.lock);

    page_list_add_tail(pg, &per_cpu(free_pgt_list, cpu));

    tasklet_schedule(&per_cpu(free_pgt_tasklet, cpu));
}
```

```c
/* xen/drivers/passthrough/amd/iommu_map.c:471-480 (identical pattern in vtd/iommu.c:2175-2186) */
    spin_unlock(&hd->arch.mapping_lock);

    *flush_flags |= IOMMU_FLUSHF_added;
    if ( old.pr )
    {
        *flush_flags |= IOMMU_FLUSHF_modified;

        if ( IOMMUF_order(flags) && old.next_level )
            queue_free_pt(hd, _mfn(old.mfn), old.next_level);
    }
```

Consequences:
- **Unsynchronized concurrent mutation of `hd->arch.pgtables.list` (`shown`):** `iommu_free_pgtables()` executes `page_list_remove_head(&hd->arch.pgtables.list)` without `hd->arch.pgtables.lock` concurrently with `iommu_queue_free_pgtable()` executing `page_list_del(pg, &hd->arch.pgtables.list)` under `hd->arch.pgtables.lock`, corrupting `struct page_info` list pointers or dereferencing stale links.
- **Double-free of IOMMU page-table page (`shown`):** `iommu_free_pgtables()` removes `P_L1` and calls `free_domheap_page(P_L1)` (`612`); CPU 1's `queue_free_pt()` subsequently passes the same `P_L1` to `iommu_queue_free_pgtable()` -> `per_cpu(free_pgt_list)` -> `free_queued_pgtables()` -> second `free_domheap_page(P_L1)` (`694`), causing Xen heap allocator corruption or `BUG_ON` host crash (`inferred` host crash/memory corruption).
- **Use-after-free read in `queue_free_pt()` when `level > 1` (`shown` for order=18 callers; `inferred` for dom0/higher-order):** For `level > 1` (e.g., 1GB superpage replacement), `queue_free_pt()` calls `map_domain_page(mfn)` and walks PTEs of a page already freed and potentially reallocated by `iommu_free_pgtables()`, passing attacker-controlled or reallocated MFNs to recursive `iommu_queue_free_pgtable()` calls. (A stubdom is capped at `CONFIG_DOMU_MAX_ORDER = 9`, which hits `level = 1` directly and triggers the list corruption + double-free without the recursive walk.)

### Preconditions Under Qubes Defaults
- Target domain `d` is an HVM driver domain with PCI passthrough (`sys-net`/`sys-usb`: `is_iommu_enabled(d) == true`) and a PV64 Linux stubdom `d_stub` (`d_stub->target == d`), `CONFIG_XSM=n`.
- `iommu_use_hap_pt(d) == false`: always true on AMD Qubes hosts (`amd/iommu_init.c:1474`), and on Intel hosts where EPT/VT-d page-table sharing is unavailable or disabled.
- `d_stub` must still be executing when `domain_kill(d)` enters `iommu_free_pgtables(d)`, and must pass `assign_pages()` (`!d->is_dying`) and `amd_iommu_map_page()`/`intel_iommu_map_page()`'s `if (d->is_dying)` check just before `d->is_dying = DOMDYING_dying` is set. Under `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1139-1159`), `libxl__destroy_domid(&dds->stubdom)` and `libxl__destroy_domid(&dds->domain)` run concurrently; `xc_domain_pause(stubdom)` runs in `destroy_domid_pci_done()` (`1274`) only after stubdom's `libxl__device_pci_destroy_all()` completes, so `d_stub` remains unpaused if its `pcifront` teardown lags `dds->domain`'s teardown (or if `xc_domain_destroy(d)` is called directly).
- Could not establish from source alone: exact race-window win rate in `libxl__domain_destroy()` on Qubes when `dds->domain` waits on `pci_remove_detached()` -> `libxl__device_pci_remove_common(stubdom)` (`libxl_pci.c:2191`).

### Decisive Lab Observation
On an AMD or Intel (`iommu=no-sharept`) Xen host with a debug build (or instrumented `iommu_free_pgtables()` + `queue_free_pt()`), pause CPU 1 between `spin_unlock(&hd->arch.mapping_lock)` and `queue_free_pt()` during a stubdom `XENMEM_populate_physmap(..., order=9)` on an HVM domain `d` with `is_iommu_enabled(d) == true`, then invoke `xc_domain_destroy(d)` on CPU 0 and release CPU 1. Look for `page_list_del()` fault/corruption on `&hd->arch.pgtables.list` or a Xen `free_heap_pages()` double-free `BUG_ON` when `free_queued_pgtables()` frees the page already freed by `iommu_free_pgtables()`.

### Duplicate Search
- **Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`):** Unfixed. `git log -L :iommu_free_pgtables:xen/drivers/passthrough/x86/iommu.c` ends at `f66e3d6afc`; `iommu_free_pgtables()` (`592-619`), `iommu_queue_free_pgtable()` (`707-718`), `amd/iommu_map.c:471-480,539-547`, and `vtd/iommu.c:2175-2186,2259-2267` are identical to `r44`.
- **`xsa-history.tsv`:** Lists `XSA-285`, `XSA-378`, `XSA-460`; none address `iommu_free_pgtables()` / `queue_free_pt()` synchronization.
- **Tracker (`aws:/srv/qubes-lab/tracker`, `docs/submissions.md`, `JUDGE-QUEUE`):** `EXP-U67-02` / `X44-0098-01` cover `gnttab_release_mappings()` running before `pci_release_devices()`/`iommu_free_pgtables()`, which is a distinct defect. No existing finding or submission covers the `iommu_free_pgtables()` vs `queue_free_pt()` race.

### Comparison with `r43`
Identical code in `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/x86/iommu.c` (diff between `r43` and `r44` only touches `#include <xen/param.h>`, `iommu_inclusive_mapping`, and `rangeset_subtract`).

### Variants Checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/x86/iommu.c:iommu_free_pgtables`:
  - `amd_iommu_quarantine_teardown()` (`amd/iommu_map.c:882-896`) and `quarantine_teardown()` (`vtd/iommu.c:2052-2070`): clean; operate on `dom_io` under `pcidevs_lock`, where `queue_free_pt()` is never called.
  - `iommu_clear_root_pgtable()` (`vtd/iommu.c:2025-2032`) and `amd_iommu_clear_root_pgtable()` (`amd/pci_amd_iommu.c:552-559`): both acquire `mapping_lock`, confirming they do not block post-unlock `queue_free_pt()`.
- `xenidx.py similar r44:xen/drivers/passthrough/x86/iommu.c:iommu_queue_free_pgtable`:
  - `vtd/iommu.c:queue_free_pt` (`782-798`) and `amd/iommu_map.c:queue_free_pt` (`379-397`): **both** vendors share the exact same out-of-lock `queue_free_pt()` pattern in both `map_page` and `unmap_page`.
  - `xen/arch/x86/mm/p2m.c:p2m_free_ptp` (`475-491`): clean; holds `p2m_lock` during both `p2m_free_entry()` and `p2m_teardown()`.
- `xenidx.py query --tree r44 "free page table pages without holding lock or before IOTLB flush completes"`:
  - Checked `p2m_teardown()` (`xen/arch/x86/mm/p2m-basic.c:148-194`): acquires `p2m_lock` when draining `p2m->pages`, unlike `iommu_free_pgtables()`.

### Optional Features / Modes / Defaults
- `iommu_hap_pt_share`: default `true` in Xen (`xen/drivers/passthrough/iommu.c:61`), unconditionally cleared to `false` on AMD by `amd/iommu_init.c:1474`, and cleared on Intel if hardware lacks compatible EPT/VT-d sharing (`vtd/iommu.c:2695`, `hvm.c:182`) or `iommu=no-sharept` is passed. Qubes does not override `sharept` in `qubes-vmm-xen` or `qubes-core-admin`; guest cannot change it.
- `CONFIG_DOMU_MAX_ORDER`: `PAGETABLE_ORDER` (`9`) in `xen/arch/x86/include/asm/config.h:18`; not overridden in Qubes `xen/.config`; guest cannot change it.
- PCI passthrough / Linux stubdom (`sys-net`, `sys-usb`): enabled by default in Qubes for HVM driver domains via `qubes-core-admin` / `libxl`; guest cannot change it.

### Ratings
- `defect: high` — Unambiguous hypervisor locking/lifetime bug: `iommu_free_pgtables()` mutates `hd->arch.pgtables.list` without `hd->arch.pgtables.lock` and frees page-table pages while `queue_free_pt()` -> `iommu_queue_free_pgtable()` executes outside `hd->arch.mapping_lock`, yielding list corruption and a Xen page double-free.
- `trigger under Qubes defaults: medium` — Reaches `r43` and `r44` on AMD Qubes hosts (and non-shared-PT Intel hosts) from a compromised `sys-net`/`sys-usb` stubdom, but requires both a tight race window around `domain_kill(d)` and `d_stub` remaining unpaused while `domain_kill(d)` runs `iommu_free_pgtables(d)`.

---

## LEAD X44-0170-02 | xen/drivers/passthrough/x86/iommu.c:694 | `free_queued_pgtables()` frees IOMMU page tables after `XENMAPSPACE_gmfn_range` omits PDC/IOTLB invalidation

### Attacker Path and Call Chain
Directly triggered by an unprivileged HVM driver domain `d` (`sys-net` or `sys-usb`, `is_iommu_enabled(d) == true`, `iommu_use_hap_pt(d) == false`) on `DOMID_SELF` (or by its PV64 stubdom `d_stub` targeting `d`):

1. `__HYPERVISOR_memory_op(XENMEM_add_to_physmap)` with `domid = DOMID_SELF`, `space = XENMAPSPACE_gmfn_range`, `size = 1`, `idx = G_old` (sole mapped 4K GFN in an L1 IOMMU table `P_L1`):
   - `do_memory_op()` (`xen/common/memory.c:1693-1720`) -> `xatp_permission_check(d, XENMAPSPACE_gmfn_range)` (`1257-1271`, passes `paging_mode_translate(d)` and `xsm_add_to_physmap(XSM_TARGET, curr_d, d)`).
2. `xenmem_add_to_physmap()` (`xen/common/memory.c:1022-1026`): because `is_iommu_enabled(d)` is true, sets `this_cpu(iommu_dont_flush_iotlb) = 1`.
3. `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2058-2093`):
   - `get_gfn(d, gfn_x(gfn), &p2mt)` (`2058`): returns `INVALID_MFN` (`p2m_mmio_dm`) when `gpfn` is unmapped or exceeds `p2m->max_mapped_pfn` (`p2m-pt.c:795-806`, `p2m-ept.c:1028-1035`).
   - `p2m_remove_page(d, _gfn(G_old), mfn, PAGE_ORDER_4K)` (`2088`) -> `p2m_pt_set_entry()` (`p2m-pt.c:752`) or `ept_set_entry()` (`p2m-ept.c:985`) -> `iommu_legacy_unmap(d, _dfn(G_old), 1)` (`xen/drivers/passthrough/iommu.c:456-464`) -> `iommu_unmap()` (`424`).
   - `amd_iommu_unmap_page()` (`xen/drivers/passthrough/amd/iommu_map.c:521-536`) or `intel_iommu_unmap_page()` (`xen/drivers/passthrough/vtd/iommu.c:2241-2257`): clears the last present 4K PTE in `P_L1`, detects empty table via `pt_update_contig_markers()`, clears the parent L2 PDE, sets `*flush_flags |= IOMMU_FLUSHF_all`, and calls `iommu_queue_free_pgtable(hd, P_L1)` (`xen/drivers/passthrough/x86/iommu.c:707-718`), appending `P_L1` to `per_cpu(free_pgt_list, cpu)` and scheduling `per_cpu(free_pgt_tasklet, cpu)`.
   - Back in `iommu_legacy_unmap()` (`xen/drivers/passthrough/iommu.c:461`): `if ( !this_cpu(iommu_dont_flush_iotlb) && !rc )` is false, so **no IOTLB flush runs and `IOMMU_FLUSHF_all` is lost**.
4. **Two broken post-loop flush paths in `xenmem_add_to_physmap()` (`xen/common/memory.c:1031-1076`):**
   - **Path A — Error path (`done == 0`, affects BOTH AMD-Vi and non-shared-PT Intel VT-d):** If `gpfn` exceeds P2M address width (e.g., `1ULL << 36`, `!= INVALID_GFN`) or HAP P2M pool is exhausted, `p2m_add_page(d, _gfn(gpfn), mfn, PAGE_ORDER_4K, p2m_ram_rw)` (`p2m.c:2092`) fails in `ept_set_entry()` (`p2m-ept.c:821-824`, `-EINVAL`) or `p2m_pt_set_entry()` -> `p2m_next_level()` -> `p2m_find_entry()` (`p2m-pt.c:175-182, 224-225`, `-ENOENT`) or `-ENOMEM`, **without crashing `d`**. `xenmem_add_to_physmap()` hits `if ( rc < 0 ) break;` (`memory.c:1033-1034`) with `done == 0`, resets `iommu_dont_flush_iotlb = 0`, and calls `iommu_iotlb_flush(d, ..., done /* 0 */, ...)` (`1063`, `1074`), which returns `0` immediately because `!page_count` (`passthrough/iommu.c:484-486`). **Zero IOTLB or paging-structure cache invalidation occurs.** (Similarly, failure on iteration `k > 0` only flushes `[0..k-1]`, never flushing the unmapped `idx` of iteration `k`.)
   - **Path B — Normal success path (`size == 1`, `done == 1`, affects AMD-Vi):** With any valid `gpfn`, `xenmem_add_to_physmap()` succeeds with `done == 1` and calls `iommu_iotlb_flush(d, _dfn(G_old), 1, IOMMU_FLUSHF_modified)` (`memory.c:1063`) **without `IOMMU_FLUSHF_all`**. `amd_iommu_flush_iotlb_pages()` (`amd/iommu_map.c:618-638`) sees `!(flush_flags & IOMMU_FLUSHF_all)` and `page_count == 1`, so it calls `amd_iommu_flush_pages(d, G_old, 0)` -> `invalidate_iommu_pages(..., order = 0)` (`amd/iommu_cmd.c:105-120`), which emits `INVALIDATE_IOMMU_PAGES` with **`sflag = 0, pde = 0`**, leaving AMD's Page Directory Cache (PDC) uninvalidated. (The same occurs on map coalescing at `G_new` via `amd_iommu_map_page()` line `467` and `memory.c:1074`.)
5. When `d`'s vCPU next blocks/yields on that pCPU, `do_tasklet()` runs `free_queued_pgtables()` (`xen/drivers/passthrough/x86/iommu.c:684-705`), calling `free_domheap_page(P_L1)` (`694`) and returning `P_L1` to Xen's global domheap allocator while `P_L1` remains cached in the IOMMU hardware's paging-structure cache (and IOTLB in Path A).

### Attacker Control, Defect, and Quoted Code
The attacker controls `idx` (`G_old`), `gpfn`, and `size` in `XENMEM_add_to_physmap(XENMAPSPACE_gmfn_range)`, deterministically causing an L1 (and higher-level L2/L3) IOMMU page table to coalesce and be queued to `free_pgt_list`, then freed by `free_queued_pgtables()` without the paging-structure-cache flush that `x86/iommu.c:673-678` explicitly assumes:

```c
/* xen/drivers/passthrough/x86/iommu.c:673-705 */
/*
 * Intermediate page tables which get replaced by large pages may only be
 * freed after a suitable IOTLB flush. Hence such pages get queued on a
 * per-CPU list, with a per-CPU tasklet processing the list on the assumption
 * that the necessary IOTLB flush will have occurred by the time tasklets get
 * to run. (List and tasklet being per-CPU has the benefit of accesses not
 * requiring any locking.)
 */
static DEFINE_PER_CPU(struct page_list_head, free_pgt_list);
static DEFINE_PER_CPU(struct tasklet, free_pgt_tasklet);

static void cf_check free_queued_pgtables(void *arg)
{
    struct page_list_head *list = arg;
    struct page_info *pg;
    unsigned int done = 0;

    ASSERT(list == &this_cpu(free_pgt_list));

    while ( (pg = page_list_remove_head(list)) )
    {
        free_domheap_page(pg);
```

```c
/* xen/common/memory.c:1022-1066 */
    if ( is_iommu_enabled(d) )
    {
       this_cpu(iommu_dont_flush_iotlb) = 1;
       extra.ppage = &pages[0];
    }
    while ( xatp->size > done )
    {
        rc = xenmem_add_to_physmap_one(d, XENMAPSPACE_gmfn, extra,
                                       xatp->idx, _gfn(xatp->gpfn));
        if ( rc < 0 )
            break;
        ...
        if ( xatp->size > ++done && ... )
    }
    if ( is_iommu_enabled(d) )
    {
        this_cpu(iommu_dont_flush_iotlb) = 0;
        if ( likely(adjust > 0) )
            adjust = done;
        ret = iommu_iotlb_flush(d, _dfn(xatp->idx - adjust), done,
                                IOMMU_FLUSHF_modified);
```

```c
/* xen/drivers/passthrough/amd/iommu_cmd.c:109-119 */
    int sflag = 0, pde = 0;

    ASSERT ( order == 0 || order == 9 || order == 18 );

    /* All pages associated with the domainID are invalidated */
    if ( order || (io_addr == INV_IOMMU_ALL_PAGES_ADDRESS ) )
    {
        sflag = 1;
        pde = 1;
    }
```

Consequences:
- **IOMMU page-table page freed to global Xen domheap while still cached in hardware IOMMU (`shown`):** `free_queued_pgtables()` unconditionally executes `free_domheap_page(P_L1)` (`x86/iommu.c:694`) even though Path A skipped all IOTLB/PDC flushes (`page_count == 0` at `passthrough/iommu.c:485`) and Path B emitted AMD `INVALIDATE_IOMMU_PAGES` with `PDE = 0` (`amd/iommu_cmd.c:109-119`), dropping `IOMMU_FLUSHF_all` set at `amd/iommu_map.c:533`.
- **DMA use-after-free / arbitrary host physical memory DMA access (`inferred`):** Once `P_L1` is returned to Xen's free page pool, if the attacker domain (or another domain) reallocates `P_L1`'s MFN as writable guest RAM and populates it with crafted IOMMU PTEs, a DMA request from the driver domain's passed-through PCI device hitting the stale IOMMU PDC entry translates through the attacker-controlled page, bypassing IOMMU isolation to read/write arbitrary host/dom0/other-qube physical memory.

### Preconditions Under Qubes Defaults
- Attacker controls an HVM driver domain `d` with PCI passthrough (`sys-net`, `sys-usb`: `is_iommu_enabled(d) == true`, `paging_mode_translate(d) == true`), or its PV64 stubdom `d_stub`. `CONFIG_XSM=n` (default).
- `iommu_use_hap_pt(d) == false`: **always true on AMD Qubes hosts** (`amd/iommu_init.c:1474`), and true on Intel hosts where VT-d/EPT sharing is unavailable or `iommu=no-sharept` is set. (Intel hosts with shared EPT/VT-d active do not allocate/free IOMMU page tables via `iommu_queue_free_pgtable()`.)
- No race condition is required; triggered deterministically by a single hypercall.
- Could not establish from source alone: whether specific Intel/AMD IOMMU silicon implementations retain a given L1 PDC entry long enough across page reallocation for DMA to hit it without hardware testing (the missing invalidation + immediate `free_domheap_page()` itself is directly observable in software/hypervisor instrumentation).

### Decisive Lab Observation
On an AMD Qubes host (or Intel host with `iommu=no-sharept`), instrument `iommu_queue_free_pgtable()`, `free_queued_pgtables()`, and `amd_iommu_flush_iotlb_pages()` / `iommu_flush_iotlb()`. From an HVM driver domain with one 4K RAM page alone in a 2MB-aligned GFN `G_old`, issue `XENMEM_add_to_physmap(DOMID_SELF, XENMAPSPACE_gmfn_range, size=1, idx=G_old, gpfn=1ULL<<36)` (Path A) and `gpfn=<valid_unmapped_gfn>` (Path B). Look for: (Path A, AMD and VT-d) `iommu_queue_free_pgtable()` queues `P_L1`, `iommu_iotlb_flush()` exits early on `!page_count` with zero vendor `iotlb_flush` calls, and `free_queued_pgtables()` frees `P_L1` to domheap while `d` stays alive; (Path B, AMD) `amd_iommu_unmap_page()` sets `IOMMU_FLUSHF_all` and queues `P_L1`, `invalidate_iommu_pages()` is issued with `order=0, pde=0`, and `free_queued_pgtables()` frees `P_L1`.

### Duplicate Search
- **Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`):** Unfixed. `xen/common/memory.c:1002-1055`, `xen/drivers/passthrough/x86/iommu.c:684-718`, `xen/drivers/passthrough/amd/iommu_map.c:606-646`, and `amd/iommu_cmd.c:105-120` are unchanged.
- **`xsa-history.tsv`:** Lists `XSA-285`, `XSA-378`, `XSA-460`; none address `free_queued_pgtables()` or `iommu_dont_flush_iotlb`.
- **Tracker (`aws:/srv/qubes-lab/tracker`, `docs/submissions.md`, `JUDGE-QUEUE`):** No tracker finding, advisory, or submission covers this defect. Note: cached `xen-devel` mail index (`EXP-U67-ver/logs/xen-devel-idx/2026-10.html`, `2026-11.html`) shows an upstream RFC/patch series `"[PATCH v2 2/4] IOMMU: record the flushes skipped under iommu_dont_flush_iotlb"` on `xen-devel`, which has **not** landed in `r43`, `r44`, or `dev-qubes` `119f9b8f47`.

### Comparison with `r43`
Identical code in `/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/x86/iommu.c`, `xen/common/memory.c`, `xen/drivers/passthrough/amd/iommu_map.c`, and `xen/drivers/passthrough/amd/iommu_cmd.c`.

### Variants Checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/x86/iommu.c:free_queued_pgtables`:
  - `xen/arch/x86/mm/p2m.c:p2m_free_ptp` (`475-491`): clean — explicitly invokes `p2m_tlb_flush_sync(p2m)` before returning `pg` to the paging pool, highlighting the missing flush enforcement in `free_queued_pgtables()`/`iommu_queue_free_pgtable()`.
  - `xen/drivers/passthrough/vtd/iommu.c:queue_free_pt` (`782-798`) and `amd/iommu_map.c:queue_free_pt` (`379-397`): only reached with `order > 0`, whereas `xenmem_add_to_physmap()` only issues `order = 0` (`PAGE_ORDER_4K`); coalescing calls `iommu_queue_free_pgtable()` directly at `amd/iommu_map.c:467,534` and `vtd/iommu.c:2171,2255`.
- Checked all other uses of `iommu_dont_flush_iotlb` across `r44` (`grep -rn iommu_dont_flush_iotlb`): only `xenmem_add_to_physmap()` (`memory.c:1024,1058`) sets it to `1`; `guest_remove_page()` (`memory.c:530-538`) explicitly saves/clears it before calling `guest_physmap_remove_page()`, confirming no other caller suppresses flushes this way.

### Optional Features / Modes / Defaults
- `iommu_hap_pt_share`: default `true` in Xen (`xen/drivers/passthrough/iommu.c:61`), unconditionally `false` on all AMD systems (`amd/iommu_init.c:1474`), and `false` on Intel systems lacking compatible EPT/VT-d sharing or configured with `iommu=no-sharept`. Not overridden by Qubes defaults; guest cannot change it.
- `iommu_superpages`: default `true` (`xen/drivers/passthrough/x86/iommu.c:36`); controls superpage/coalescing support (`iommu_ops.page_sizes`). Not overridden by Qubes defaults; guest cannot change it. (Note: even with `iommu=no-superpage`, `amd_iommu_unmap_page` / `intel_iommu_unmap_page` still coalesce empty L1 tables into `PTE_kind_null` and call `iommu_queue_free_pgtable()`!)
- HVM driver domain with PCI passthrough (`sys-net`, `sys-usb`): enabled by default in Qubes OS; guest cannot change it.

### Ratings
- `defect: high` — Clear IOMMU page-table use-after-free: `free_queued_pgtables()` returns coalesced IOMMU page tables to Xen's global domheap after `XENMAPSPACE_gmfn_range` suppresses `IOMMU_FLUSHF_all` (AMD `PDE=0`) or skips all IOTLB/PDC flushes on error (`done == 0`, both AMD and non-shared-PT VT-d).
- `trigger under Qubes defaults: high` — Deterministic single-hypercall trigger from an unprivileged HVM driver domain (`sys-net`/`sys-usb`) on every AMD Qubes OS 4.3/4.4 host (where `iommu_use_hap_pt(d)` is always `false`) and on Intel hosts without shared EPT/VT-d.
