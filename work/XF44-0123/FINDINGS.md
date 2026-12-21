# Findings — X44-0123 (`xen/arch/x86/mm/p2m-pt.c:1-1186`)

## Scope Note Check (`scope.tsv` vs `r44` code)

Before listing the leads in `xen/arch/x86/mm/p2m-pt.c`, checking `scope.tsv`'s reachability note (`"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"`) against the `r44` tree showed three discrepancies:

1. **AMD/Hygon HVM and PVH only (not Intel VMX and not PV64 domains' own memory):** `p2m_initialise()` (`xen/arch/x86/mm/p2m-basic.c:37-46`) returns early when `!is_hvm_domain(d)` and calls `ept_p2m_init(p2m)` when `hap_enabled(d) && using_vmx()`. Under Qubes defaults (`# CONFIG_SHADOW_PAGING is not set` in `xen/.config`), `p2m_pt_init()` runs only for HVM and PVH domains on AMD (or Hygon) SVM/NPT hosts. A PV64 stub domain reaches `p2m-pt.c` only when operating on its target HVM qube's P2M, not for its own PV memory.
2. **PV `MMU hypercalls` do not reach `p2m-pt.c`:** `do_mmu_update()`, `do_mmuext_op()`, and `do_update_va_mapping()` are PV-only (`!paging_mode_translate(d)`) and do not invoke `p2m-pt.c`.
3. **`XENMEM_access_op` never reaches `p2m-pt.c`, even from a stub domain on its target:** `mem_access_memop()` (`xen/common/mem_access.c:47, 55`) rejects the call unless `p2m_mem_access_sanity_check(d)` (`xen/arch/x86/mm/mem_access.c:468-471`, which requires `cpu_has_vmx`) and `vm_event_check_ring(d->vm_event_monitor)` (enabled only by dom0 `XEN_DOMCTL_VM_EVENT_OP` at `xen/common/vm_event.c:705`) both succeed.

---

## LEAD X44-0123-01 | xen/arch/x86/mm/p2m-pt.c:174 | 64-bit GFN upper-bit truncation in p2m_find_entry() and missing GFN upper-bound checks in p2m_pt_set_entry()/p2m_pt_get_entry()

- **Path from attacker to defect:**
  1. `do_memory_op()` (`xen/common/memory.c:1613` `XENMEM_populate_physmap`, `memory.c:1610` `XENMEM_decrease_reservation`, `memory.c:1638` `XENMEM_exchange`, `memory.c:1718` `XENMEM_add_to_physmap`, or `memory.c:1759` `XENMEM_add_to_physmap_batch`) invoked by a 64-bit HVM or PVH guest on `DOMID_SELF` (or by a PV64 stub domain on its target HVM qube).
  2. `populate_physmap()` (`xen/common/memory.c:409`) -> `guest_physmap_add_page()` (`xen/arch/x86/mm/physmap.c:53`) -> `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:658, 758`), or `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2062, 2092`), or `guest_remove_page()` (`xen/common/memory.c:442, 535`) -> `guest_physmap_remove_page()` (`xen/arch/x86/mm/physmap.c:64`) -> `p2m_remove_page()` (`xen/arch/x86/mm/p2m.c:616`) -> `p2m_remove_entry()` (`xen/arch/x86/mm/p2m.c:552, 579`).
  3. Lookup path: `p2m_get_gfn_type_access()` (`xen/arch/x86/mm/p2m.c:308`) -> `p2m_pt_get_entry()` (`xen/arch/x86/mm/p2m-pt.c:768-815`).
  4. Write path: `p2m_set_entry()` (`xen/arch/x86/mm/p2m.c:442`) -> `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:567-760`) -> `do_recalc()` (`p2m-pt.c:617`) and `p2m_next_level()` (`p2m-pt.c:622`) -> `p2m_find_entry()` (`xen/arch/x86/mm/p2m-pt.c:169-184`).

- **Attacker-controlled inputs and what goes wrong:**
  - The caller supplies a 64-bit guest frame number `gpfn` (`xen_pfn_t`, passed as `unsigned long gfn` into `p2m_pt_set_entry` and `p2m_pt_get_entry`) with one or more of bits `59..63` set (excluding `INVALID_GFN == ~0UL`) and bits `36..58` clear, e.g. `gfn = (1UL << 59) | gfn_low` where `gfn_low < (1UL << 36)`.
  - Unlike `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:824`, `if ( ... || ((u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER)) || ... ) return -EINVAL;`), `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:567-626`) performs no check that `gfn` fits within the 4-level P2M address space (`36` GFN bits = `48` physical address bits):
    ```c
    /* xen/arch/x86/mm/p2m-pt.c:169-184 */
    static l1_pgentry_t *
    p2m_find_entry(void *table, unsigned long *gfn_remainder,
                       unsigned long gfn, uint32_t shift, uint32_t max)
    {
        u32 index;

        index = *gfn_remainder >> shift;
        if ( index >= max )
        {
            ...
            return NULL;
        }
        *gfn_remainder &= (1 << shift) - 1;
        return (l1_pgentry_t *)table + index;
    }
    ```
  - At the L4 walk (`p2m-pt.c:622-624`), `shift` is `L4_PAGETABLE_SHIFT - PAGE_SHIFT` (`39 - 12 = 27`) and `max` is `L4_PAGETABLE_ENTRIES` (`512`). Shifting 64-bit `*gfn_remainder` right by `27` places bits `59..63` of `gfn` into bits `32..36`, which assigning to `u32 index` (`p2m-pt.c:174`) silently truncates to `0`. With bits `36..58` clear, `index` equals `(gfn_low >> 27) < 512`, passing `index >= max`, and `*gfn_remainder &= (1 << 27) - 1` (`p2m-pt.c:182`) strips all upper bits for L3, L2, and L1.
  - Meanwhile, `p2m_pt_set_entry()` updates `p2m->max_mapped_pfn` and calls AMD IOMMU map/unmap using the untruncated 64-bit `gfn` (`p2m-pt.c:743-752`), and `p2m_pt_get_entry()` (`p2m-pt.c:774, 794, 812`) shifts `addr = ((paddr_t)gfn) << PAGE_SHIFT` and extracts `l4_table_offset(addr)` (`((addr) >> 39) & 511`) without checking `gfn >> 36`:
    ```c
    /* xen/arch/x86/mm/p2m-pt.c:743-752 */
    if ( p2mt != p2m_invalid
         && (gfn + (1UL << page_order) - 1 > p2m->max_mapped_pfn) )
        p2m->max_mapped_pfn = gfn + (1UL << page_order) - 1;

    if ( need_iommu_pt_sync(p2m->domain) &&
         (iommu_old_flags != iommu_pte_flags || old_mfn != mfn_x(mfn)) )
        rc = iommu_pte_flags
             ? iommu_legacy_map(d, _dfn(gfn), mfn, 1UL << page_order,
                                iommu_pte_flags)
             : iommu_legacy_unmap(d, _dfn(gfn), 1UL << page_order);
    ```
    ```c
    /* xen/arch/x86/mm/p2m-pt.c:773-774, 794, 811-812 */
    unsigned long gfn = gfn_x(gfn_);
    paddr_t addr = ((paddr_t)gfn) << PAGE_SHIFT;
    ...
    if ( gfn > p2m->max_mapped_pfn ) { ... return INVALID_MFN; }
    ...
        l4_pgentry_t *l4e = map_domain_page(mfn);
        l4e += l4_table_offset(addr);
    ```
  - Consequences:
    1. `shown` (**Bypass of pre-write `p2m_is_special()` and M2P cleanup in `p2m_add_page()`, corrupting the domain's P2M/M2P**): Before `p2m->max_mapped_pfn` is raised, `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:658, 687-704`) queries `p2m->get_entry(p2m, gfn, ...)` with the high-bit `gfn > p2m->max_mapped_pfn`, receiving `INVALID_MFN` and `ot = p2m_mmio_dm` instead of the entry actually present at `gfn_low`. `p2m_add_page()` therefore skips the `if ( p2m_is_special(ot) ) { ... domain_crash(d); return -EPERM; }` guard (allowing the guest to overwrite active `p2m_grant_map_rw`/`p2m_grant_map_ro` or `p2m_mmio_direct` PTEs at `gfn_low`), skips invalidating the displaced RAM page's M2P entry (`p2m.c:703`), overwrites the P2M PTE at `gfn_low` via `p2m_find_entry()` truncation, writes the unmasked high-bit `gfn` into `M2P[mfn]` (`p2m.c:765`), and raises `p2m->max_mapped_pfn` to `>= (1UL << 59)`.
    2. `shown` (**Arbitrary upper-bit GFN aliasing in `p2m_pt_get_entry()` after `max_mapped_pfn` inflation**): Once `p2m->max_mapped_pfn >= (1UL << 59)`, `p2m_pt_get_entry()` (`p2m-pt.c:794`) no longer returns early for out-of-range GFNs `<= max_mapped_pfn`, and `l4_table_offset(((paddr_t)gfn) << PAGE_SHIFT)` (`p2m-pt.c:774, 812`) drops bits `36..63` of `gfn`, returning the MFN and type stored at `gfn & ((1UL << 36) - 1)`.
    3. `shown` (**AMD IOMMU / NPT desynchronization leaving a freed domheap page DMA-mapped on passthrough domains**): On an HVM domain with PCI passthrough (`need_iommu_pt_sync(d) == true`, such as `sys-net` or `sys-usb` on AMD), `p2m_pt_set_entry()` raises `p2m->max_mapped_pfn` at line `745` *before* calling `iommu_legacy_map(d, _dfn(gfn), ...)` at line `750`. In `amd_iommu_map_page()` (`xen/drivers/passthrough/amd/iommu_map.c:290-291, 437-444`), `iommu_pde_from_dfn()` sees `dfn >> (9 * level)` non-zero and returns `0` with `pt_mfn == 0`, causing `amd_iommu_map_page()` to call `domain_crash(d)` and return `-EFAULT`. Because `domain_crash(d)` pauses other vCPUs asynchronously and `guest_remove_page()` (`xen/common/memory.c:429-564`) does not check `d->is_shutting_down`, a second vCPU concurrently executing `XENMEM_decrease_reservation` with `(1UL << 59) | gfn_target` looks up `mfn_target` at `gfn_target` via `p2m_pt_get_entry()` (now `<= p2m->max_mapped_pfn`), clears the NPT PTE at `gfn_target` via `p2m_find_entry()` truncation, calls `iommu_legacy_unmap(d, _dfn((1UL << 59) | gfn_target), 1)` (`p2m-pt.c:752`) — which succeeds (`rc = 0`) because `amd_iommu_unmap_page()` (`iommu_map.c:290-291, 507, 516`) treats `pt_mfn == 0` as nothing mapped — and drops the page allocation reference (`put_page_alloc_ref(page)` + `put_page(page)` at `memory.c:550-552`), returning `mfn_target` to Xen's free heap while `_dfn(gfn_target)` remains present and DMA-writable in the AMD IOMMU page tables.
    4. `shown` (**Multi-billion-iteration loops on `p2m->max_mapped_pfn` and foreign-ref leak if `p2m_map_foreign` is present**): Inflating `p2m->max_mapped_pfn` to `>= (1UL << 59)` causes any subsequent `XEN_DMOP_map_mem_type_to_ioreq_server` unmap sweep (`xen/arch/x86/hvm/dm.c:423-441`, when `p2m->ioreq.entry_count > 0`) to iterate across `[0, max_mapped_pfn]` in 256-GFN continuations; if an HVM domain also had any `p2m_map_foreign` L1 entry, replacing its 2 MiB range via `(1UL << 59) | gfn_2m` with `extent_order = 9` bypasses `p2m_is_special()` in `p2m_add_page()` and frees the L1 table via `p2m_free_entry()` (`p2m-pt.c:760`), leaking the foreign page reference and leaving `p2m->nr_foreign > 0` so `relinquish_p2m_mapping()` (`p2m.c:2148-2182`) must step across `0 .. (1UL << 59)` in 1 GiB (`1UL << 27`) increments ($2^{32}$ iterations).

- **Preconditions under Qubes defaults:**
  - Host must run an AMD (or Hygon) x86_64 CPU using SVM Nested Page Tables (`p2m_pt_init()` at `xen/arch/x86/mm/p2m-basic.c:46`) and an `r44` hypervisor build without XSA-538 (`qubes-vmm-xen` `main` `9b0525df4bcc`, `4.22.0-1`).
  - Consequence 1 & 2 (own-P2M corruption, `p2m_is_special` bypass, `max_mapped_pfn` inflation): any unprivileged 64-bit PVH or HVM qube (default AppVMs are PVH; no PCI device or stubdom compromise needed; `xsm_memory_adjust_reservation` / `xsm_add_to_physmap` allow self-target under dummy XSM).
  - Consequence 3 (freed page left mapped in AMD IOMMU): an HVM driver domain with an assigned PCI device (`sys-net` or `sys-usb` under Qubes defaults) and `>= 2` vCPUs on an AMD host with AMD-Vi enabled (`need_iommu_pt_sync(d) == true`).
  - What could not be established from source alone: the practical race window width between `p2m->max_mapped_pfn` update (`p2m-pt.c:745`) + `domain_crash(d)` IPI (`iommu_map.c:443`) on vCPU 0 and `guest_remove_page()` completion (`memory.c:442-552`) on vCPU 1 on physical AMD hardware.

- **Decisive observation for a lab test:**
  - On an AMD SVM+NPT system (or SVM-capable emulator) running `r44` (`xen-4.22.0-1`), invoke `XENMEM_populate_physmap` or `XENMEM_add_to_physmap` (`XENMAPSPACE_gmfn`) from a 64-bit PVH test domain with `gpfn = (1UL << 59) | gfn_low` and observe whether the hypercall returns `0` (aliasing `gfn_low` and raising `XENMEM_maximum_gpfn` to `>= 0x0800000000000000`, defect present) versus returning `-EINVAL` with `XENMEM_maximum_gpfn` unchanged (defect fixed, as on `r43` `4.19.6-9`).

- **Duplicate search:**
  - **Known upstream XSA-538 / CVE-2026-119787** (`366ad1900b11415631f1b52dbc75516a6007199e`, `"x86/p2m: Add missing bounds check for gfns in p2m_pt_set_entry()"`, listed in `xsa-history.tsv`).
  - Checked `/srv/qubes-lab/repos/xen` (`dev-qubes`, `06cf6cdab4`): `366ad1900b11` is not yet merged into `dev-qubes`.
  - Checked `/srv/qubes-lab/tracker/` and earlier reviews: tracked in `EXP-U60-02`, `EXP-U68-S1`, `FINDINGS-HW-AMD1BM-20261217`, `proofs/QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/`, and `advisories/02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md` (fixed in Qubes R4.3 `xen-4.19.6-8` via QSB-130; unpatched in R4.4 `rdevel` `xen-4.22.0-1`).

- **Comparison with `r43`:**
  - `r43` (`xen-4.19.6-9`) includes `0512-xsa538.patch`, adding at `xen/arch/x86/mm/p2m-pt.c:597-598`:
    ```c
    if ( gfn >> (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT) )
        return -EINVAL;
    ```
    That check blocks out-of-range GFNs in `p2m_pt_set_entry()` and keeps `p2m->max_mapped_pfn < (1UL << 36)` in `r43` (though `p2m_find_entry()` at `r43:p2m-pt.c:174` still uses `u32 index`). `r44` lacks `0512-xsa538.patch` and is vulnerable.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/mm/p2m-pt.c:p2m_find_entry` and `p2m_pt_set_entry`:
    - `xen/arch/x86/mm/p2m-ept.c:ept_set_entry` (`795-1005`, score `0.8596`): safe; checks `((u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER))` at `p2m-ept.c:824` before any walk.
    - `xen/arch/x86/mm/p2m-ept.c:ept_get_entry` (`1008-1117`, score `0.8338`): bounded by `gfn > p2m->max_mapped_pfn` (`p2m-ept.c:1029`) because `ept_set_entry` bounds `max_mapped_pfn`.
    - `xen/arch/x86/mm/p2m.c:p2m_set_entry` (`422-453`), `p2m_add_page` (`623-812`), `p2m_remove_entry` (`538-600`), `set_typed_p2m_entry` (`1059-1172`): all delegate GFN bounds checking to `p2m->set_entry` / `p2m->get_entry`.
  - `xenidx.py query --tree r44 "64-bit guest frame number shifted into 32-bit page table index without upper bound check"`:
    - Checked `hap_gva_to_gfn` (`hap/guest_walk.c:28-33`), `paging_gva_to_gfn` (`p2m.c:1632-1681`), `_hvm_map_guest_frame` (`hvm/hvm.c:2706-2749`), and `guest_l*e_get_gfn` (`asm/guest_pt.h`): all derive GFNs from masked architectural PTE `PADDR_MASK` (`< 2^40` GFNs) or go through `get_page_from_gfn` -> `p2m->get_entry`.

- **Qubes defaults for optional features/modes:**
  - `virt_mode`: PVH by default for AppVMs/TemplateVMs without PCI devices, HVM by default when PCI devices are assigned (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`, `_default_virt_mode`); guest cannot change it.
  - `hap`: enabled by default for HVM and PVH domains in libxl (`p2m-basic.c:43-46` selects `p2m_pt_init` on non-VMX HAP hosts); guest cannot change it.
  - `vcpus`: `>= 2` by default for standard Qubes AppVMs and `sys-net`/`sys-usb` (`qubes-core-admin/templates/libvirt/xen.xml:20`); guest cannot increase `max_vcpus`.
  - `XSM`: disabled in Qubes `xen/.config` (`# CONFIG_XSM is not set`, dummy policy in `xen/include/xsm/dummy.h`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Unvalidated 64-bit GFN truncated to `u32` at L4 directly corrupts P2M/M2P state, bypasses `p2m_is_special()`, and desynchronizes NPT vs AMD IOMMU unmapping (upstream XSA-538).
  - `trigger under Qubes defaults: high` — Directly reachable in `r44` from any default 64-bit PVH or HVM qube on an AMD host via unprivileged `XENMEM_*` hypercalls, and the IOMMU half is reachable from default HVM driver domains (`sys-net`, `sys-usb`) on AMD hosts.

---

## LEAD X44-0123-02 | xen/arch/x86/mm/p2m-pt.c:482 | do_recalc() transitions p2m_ioreq_server entries back to p2m_ram_rw/p2m_ram_logdirty without restoring non-shared IOMMU mappings

- **Path from attacker to defect:**
  1. A PV64 stub domain (device model for an HVM qube `d` with PCI passthrough, such as `sys-net` or `sys-usb` on an AMD host) invokes `do_dm_op()` (`xen/arch/x86/hvm/dm.c:397, 560`, authorized by `xsm_dm_op(XSM_DM_PRIV, d)` at `dm.c:356`):
     - `XEN_DMOP_map_mem_type_to_ioreq_server` (`flags = XEN_DMOP_IOREQ_MEM_ACCESS_WRITE`, `dm.c:410` -> `ioreq_server_map_mem_type()` at `xen/common/ioreq.c:978` -> `p2m_set_ioreq_server()` at `xen/arch/x86/mm/p2m.c:212`).
     - `XEN_DMOP_set_mem_type` (`mem_type = HVMMEM_ioreq_server`, `dm.c:275` -> `p2m_change_type_one()` at `p2m.c:835` -> `p2m_pt_set_entry()` at `p2m-pt.c:747-752`), which calls `iommu_legacy_unmap(d, _dfn(gfn), 1)` because `p2m_get_iommu_flags(p2m_ioreq_server, ...)` is `0` (`xen/arch/x86/include/asm/p2m.h:1030-1031`).
  2. The stub domain then detaches `HVMMEM_ioreq_server` via `XEN_DMOP_map_mem_type_to_ioreq_server` with `flags = 0` (`dm.c:409-442`) (or destroys the ioreq server via `XEN_DMOP_destroy_ioreq_server` -> `arch_ioreq_server_destroy()` at `xen/arch/x86/hvm/ioreq.c:241`):
     - `arch_ioreq_server_map_mem_type_completed()` (`xen/arch/x86/hvm/ioreq.c:256-257`) calls `p2m_change_entry_type_global(d, p2m_ioreq_server, p2m_ram_rw)` -> `p2m_pt_change_entry_type_global()` (`p2m-pt.c:936-974`), marking present L4 NPT entries `set_recalc`.
     - Either `dm.c:427` calls `p2m_finish_type_change()` (`p2m.c:1019`) -> `finish_type_change()` (`p2m.c:990`) -> `do_recalc(p2m, gfn)`, or the HVM guest faults on `gfn` (`svm_vmexit_handler()` at `xen/arch/x86/hvm/svm/svm.c:2979` -> `p2m_pt_handle_deferred_changes()` at `p2m-pt.c:532` -> `do_recalc()`), or a subsequent `p2m_pt_set_entry()` calls `do_recalc(p2m, gfn)` at `p2m-pt.c:617`.
  3. `do_recalc()` executes lines `480-509` of `xen/arch/x86/mm/p2m-pt.c`.

- **Attacker-controlled inputs and what goes wrong:**
  - The stub domain controls which guest RAM `gfn`s are switched to `p2m_ioreq_server` and when `p2m->ioreq.server` is cleared, triggering `do_recalc(p2m, gfn)` on a domain where `need_iommu_pt_sync(p2m->domain)` is `true` (always true for IOMMU-enabled domains on AMD because `amd_iommu_init_late()` calls `clear_iommu_hap_pt_share()` at `xen/drivers/passthrough/amd/iommu_init.c:1474`).
  - In `do_recalc()` (`xen/arch/x86/mm/p2m-pt.c:480-509`):
    ```c
    ot = p2m_flags_to_type(l1e_get_flags(e));
    nt = p2m_recalc_type_range(true, ot, p2m, gfn & mask, gfn | ~mask);
    if ( nt != ot )
    {
        unsigned long mfn = l1e_get_pfn(e);
        unsigned long flags = p2m_type_to_flags(p2m, nt,
                                                _mfn(mfn), level);
        ...
        e = l1e_from_pfn(mfn, flags);
        ASSERT(!needs_recalc(l1, e));
    }
    else
        clear_recalc(l1, e);
    err = write_p2m_entry(p2m, gfn, pent, e, level + 1);
    ASSERT(!err);
    ```
  - Consequences:
    1. `shown` (**Missing IOMMU remap on `p2m_ioreq_server -> p2m_ram_rw` / `p2m_ram_logdirty` transition**): When `ot == p2m_ioreq_server` and `p2m->ioreq.server == NULL`, `p2m_recalc_type_range()` (`xen/arch/x86/include/asm/p2m.h:847-860`) returns `nt = p2m_ram_rw` (or `p2m_ram_logdirty`). `do_recalc()` writes the updated `p2m_ram_rw` PTE into the CPU NPT L1 table (`write_p2m_entry` at `p2m-pt.c:505`, decrementing `p2m->ioreq.entry_count`), but performs no `need_iommu_pt_sync(p2m->domain)` check and never calls `iommu_legacy_map()`. `_dfn(gfn)` remains unmapped (`pr = 0`) in the AMD IOMMU page tables while mapped as normal `p2m_ram_rw` RAM in the CPU NPT table.
    2. `shown` (**Self-masking in `p2m_pt_set_entry()` prevents recovery via `XEN_DMOP_set_mem_type(HVMMEM_ram_rw)`**): Even if the stub domain explicitly calls `XEN_DMOP_set_mem_type(d, gfn, HVMMEM_ram_rw)` (`p2m_change_type_one()`) while `needs_recalc` is pending, `p2m_pt_set_entry()` first executes `rc = do_recalc(p2m, gfn);` at line `617` (rewriting `*p2m_entry` to `p2m_ram_rw` without updating the IOMMU), and only afterwards reads `old_mfn` and `iommu_old_flags` from `*p2m_entry` at lines `687-691`. At line `748`, `iommu_old_flags` (`IOMMUF_readable | IOMMUF_writable`) equals `iommu_pte_flags` and `old_mfn == mfn_x(mfn)`, so `p2m_pt_set_entry()` skips `iommu_legacy_map()` as well. Note that because `p2m_recalc_type_range()` only transitions changeable entries *to* `p2m_ram_rw` or `p2m_ram_logdirty` (both carrying `IOMMUF_readable | IOMMUF_writable`), this desynchronization always fails closed (leaving `_dfn(gfn)` unmapped for DMA in `d`'s own IOMMU rather than leaving a stale writable mapping).

- **Preconditions under Qubes defaults:**
  - AMD (or Hygon) host with AMD-Vi and an HVM domain with an assigned PCI device (`sys-net` or `sys-usb`, so `need_iommu_pt_sync(d) == true`).
  - Caller holds `XSM_DM_PRIV` over `d` (the PV64 stub domain running QEMU for `sys-net` or `sys-usb`). Stock QEMU in Qubes does not issue `XEN_DMOP_map_mem_type_to_ioreq_server` (`HVMMEM_ioreq_server` is used by XenGT/custom emulators or a compromised stub domain).
  - Everything needed to establish the code path and fail-closed direction was verified in source.

- **Decisive observation for a lab test:**
  - On an AMD host with an HVM domain that has IOMMU page tables enabled (`need_iommu_pt_sync(d) == true`), map an ioreq server to `HVMMEM_ioreq_server`, transition one RAM GFN `G` to `HVMMEM_ioreq_server` via `XEN_DMOP_set_mem_type`, unmap the ioreq server via `XEN_DMOP_map_mem_type_to_ioreq_server` (`flags = 0`), and query `iommu_lookup_page(d, _dfn(G), ...)` (or perform device DMA to `G`): `p2m_pt_get_entry` reports `G` as `p2m_ram_rw` with a valid MFN while the AMD IOMMU page table lookup fails / raises an `IO_PAGE_FAULT`.

- **Duplicate search:**
  - `git log -L 480,509:xen/arch/x86/mm/p2m-pt.c` in `/srv/qubes-lab/repos/xen` (`06cf6cdab4`): introduced when commit `854a49a7486a` (`"x86/mm: Clean IOMMU flags from p2m-pt code"`, 2019-08-14) removed IOMMU handling from both `do_recalc()` and `p2m_pt_set_entry()`, and commit `ee91a49a440b` (`"partially revert 'x86/mm: Clean IOMMU flags from p2m-pt code'"`, 2019-08-29) restored `need_iommu_pt_sync` / `iommu_legacy_map` only in `p2m_pt_set_entry()`, omitting `do_recalc()`. Still unfixed in newest upstream `xen`.
  - Checked `xsa-history.tsv` and grepped `/srv/qubes-lab/tracker/` for `do_recalc`, `854a49a748`, `ee91a49a44`, and `resolve_misconfig`: no prior record found.

- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/mm/p2m-pt.c:480-509`) has the exact same code and defect.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/mm/p2m-pt.c:do_recalc` and `xenidx.py query --tree r44 "recalculate p2m entry type from ioreq_server to ram_rw without updating IOMMU mapping"`:
    - `xen/arch/x86/mm/p2m-ept.c:resolve_misconfig` (`623-765`, lines `668-677`): exhibits the same omission when `!iommu_use_hap_pt(d) && need_iommu_pt_sync(d)` (non-default `iommu=no-sharept` on Intel VT-d; under default Intel VT-d `iommu_use_hap_pt(d)` is `true` so EPT and VT-d share page tables).
    - `xen/arch/x86/mm/p2m-pt.c:p2m_pt_set_recalc_range` (`320-382`, score `0.8945`): only clears `_PAGE_USER | _PAGE_ACCESSED` in CPU NPT PTEs without changing P2M types.
    - `xen/arch/x86/mm/p2m.c:p2m_change_type_one` (`819-842`, score `0.7381`): goes through `p2m_set_entry` -> `p2m_pt_set_entry`, which syncs the IOMMU except when pre-empted by `do_recalc` at `p2m-pt.c:617` as noted above.

- **Qubes defaults for optional features/modes:**
  - `linux-stubdom` (PV64 stub domain for HVM qubes): enabled by default for all HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-198`, `linux-stubdom` default `True`); guest cannot change it.
  - PCI passthrough / IOMMU sync (`need_iommu_pt_sync`): active by default for `sys-net` and `sys-usb` on AMD hosts (`qubesvm.py:262-263` forces `virt_mode = "hvm"`, and `amd_iommu_init_late()` at `xen/drivers/passthrough/amd/iommu_init.c:1474` disables `iommu_hap_pt_share` so `hd->need_sync = true` at `xen/drivers/passthrough/iommu.c:235`).
  - `CONFIG_IOREQ_SERVER`: enabled in Qubes `xen/.config` (`CONFIG_IOREQ_SERVER=y`).

- **Ratings:**
  - `defect: high` — `do_recalc()` silently desynchronizes CPU NPT entries (`p2m_ram_rw`) from AMD IOMMU page tables (left unmapped), and `p2m_pt_set_entry()`'s pre-recalc call prevents `p2m_change_type_one()` from repairing the IOMMU mapping.
  - `trigger under Qubes defaults: medium` — Directly reachable by a compromised PV64 stub domain of `sys-net` or `sys-usb` on AMD hosts via standard `XEN_DMOP_*` calls, though stock QEMU does not invoke `HVMMEM_ioreq_server` and the resulting fail-closed DMA fault affects only the stub domain's own target HVM qube.

---

## LEAD X44-0123-03 | xen/arch/x86/mm/p2m-pt.c:188 | Superpage replacement frees intermediate L1 P2M tables via p2m_free_entry() without decrementing p2m->ioreq.entry_count

- **Path from attacker to defect:**
  1. The PV64 stub domain of an HVM qube `d` on an AMD NPT host attaches `HVMMEM_ioreq_server` via `XEN_DMOP_map_mem_type_to_ioreq_server` (`xen/arch/x86/hvm/dm.c:410`) and marks one or more 4 KiB GFNs inside a 2 MiB-aligned range `[gfn_2m, gfn_2m + 512)` as `p2m_ioreq_server` via `XEN_DMOP_set_mem_type` (`dm.c:275` -> `p2m_change_type_one()` at `p2m.c:835` -> `write_p2m_entry()` at `p2m-pt.c:700` -> `p2m_entry_modify()` at `xen/arch/x86/include/asm/p2m.h:1062`, incrementing `p2m->ioreq.entry_count`).
  2. Either the HVM guest `d` itself or its stub domain invokes `do_memory_op(XENMEM_populate_physmap)` (`xen/common/memory.c:1613` -> `populate_physmap()` at `memory.c:409`, or `XENMEM_exchange` at `memory.c:907`) with `extent_order = 9` (`PAGE_ORDER_2M`, permitted for unprivileged guests because `CONFIG_DOMU_MAX_ORDER = 9`) at `gpfn = gfn_2m`.
  3. `guest_physmap_add_page()` (`xen/arch/x86/mm/physmap.c:53`) -> `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:656-717, 758`): because `p2m_ioreq_server` is included in `P2M_RAM_TYPES` (`asm/p2m.h:88`) and excluded from `P2M_SPECIAL_TYPES` (`asm/p2m.h:151-153`), `p2m_add_page()` permits overwriting the range and calls `p2m_set_entry(p2m, gfn, mfn, PAGE_ORDER_2M, p2m_ram_rw, ...)`.
  4. `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:705-761`) saves `intermediate_entry = *p2m_entry` (`line 725`), overwrites the L2 PDE with a 2 MiB superpage via `write_p2m_entry(..., level = 2)` (`line 736`), and calls `p2m_free_entry(p2m, &intermediate_entry, page_order)` (`line 760`).

- **Attacker-controlled inputs and what goes wrong:**
  - The guest/stubdom triggers a `PAGE_ORDER_2M` (or `PAGE_ORDER_1G` from dom0/PoD) P2M mapping over an L2 (or L3) intermediate entry whose child L1 page table still holds `p2m_ioreq_server` leaf entries:
    ```c
    /* xen/arch/x86/mm/p2m-pt.c:188-206 */
    static void
    p2m_free_entry(struct p2m_domain *p2m, l1_pgentry_t *p2m_entry, int page_order)
    {
        /* End if the entry is a leaf entry. */
        if ( page_order == PAGE_ORDER_4K 
             || !(l1e_get_flags(*p2m_entry) & _PAGE_PRESENT)
             || (l1e_get_flags(*p2m_entry) & _PAGE_PSE) )
            return;

        if ( page_order > PAGE_ORDER_2M )
        {
            l1_pgentry_t *l3_table = map_domain_page(l1e_get_mfn(*p2m_entry));

            for ( int i = 0; i < L3_PAGETABLE_ENTRIES; i++ )
                p2m_free_entry(p2m, l3_table + i, page_order - 9);
            unmap_domain_page(l3_table);
        }

        p2m_free_ptp(p2m, l1e_get_page(*p2m_entry));
    }
    ```
  - At `p2m-pt.c:729`, `check_entry(mfn, p2mt, p2m_flags_to_type(flags), page_order)` checks `p2m_flags_to_type(flags)` of the L2 PDE itself (`P2M_BASE_FLAGS | _PAGE_RW` -> type `0 == p2m_invalid`), so even in debug builds `ASSERT(old != p2m_ioreq_server)` (`p2m-pt.c:553`) does not inspect the L1 entries. At `p2m-pt.c:736`, `write_p2m_entry(..., 2)` calls `p2m_entry_modify(..., level = 2)`, which immediately returns `0` because `level != 1` (`asm/p2m.h:1052`). Finally, `p2m_free_entry()` frees the L1 page-table page via `p2m_free_ptp()` without walking its 512 L1 entries to decrement per-leaf accounting.
  - Consequences:
    1. `shown` (**Permanent `p2m->ioreq.entry_count` leak for the domain's lifetime**): Each `p2m_ioreq_server` L1 entry in the freed L1 table leaves `p2m->ioreq.entry_count` permanently elevated (`> 0`) with no remaining `p2m_ioreq_server` PTEs in the P2M to decrement it.
    2. `shown` (**Permanent `-EBUSY` denial of subsequent ioreq-server memory-type attachment and global log-dirty mode on that domain**): Once `p2m->ioreq.entry_count` cannot return to `0`, `p2m_set_ioreq_server()` (`xen/arch/x86/mm/p2m.c:209`) rejects any subsequent non-zero `XEN_DMOP_map_mem_type_to_ioreq_server` call with `-EBUSY`, `hap_enable_log_dirty()` (`xen/arch/x86/mm/hap/hap.c:183`) rejects enabling global log-dirty mode with `-EBUSY`, and `XEN_DMOP_map_mem_type_to_ioreq_server` with `flags = 0` (`xen/arch/x86/hvm/dm.c:423-441`) scans all GFNs up to `p2m->max_mapped_pfn` (with preemption checks) instead of terminating early.

- **Preconditions under Qubes defaults:**
  - AMD (or Hygon) host with an HVM qube (having a PV64 stub domain so `XEN_DMOP_map_mem_type_to_ioreq_server` + `XEN_DMOP_set_mem_type` can create `p2m_ioreq_server` L1 entries), followed by an order-9 (`2 MiB`) `XENMEM_populate_physmap` or `XENMEM_exchange` from the guest or stub domain.
  - All preconditions and guard boundaries (`P2M_SPECIAL_TYPES` blocking `p2m_map_foreign` / `p2m_grant_map_*` / `p2m_mmio_direct` once `X44-0123-01` is fixed) were established in source.

- **Decisive observation for a lab test:**
  - Map one 4 KiB GFN inside a 2 MiB-aligned region of an HVM domain on AMD NPT as `HVMMEM_ioreq_server`, replace that 2 MiB region via `XENMEM_populate_physmap` with `extent_order = 9`, detach the ioreq server (`XEN_DMOP_map_mem_type_to_ioreq_server` with `flags = 0`), and then attempt to re-attach `XEN_DMOP_map_mem_type_to_ioreq_server` (`flags = XEN_DMOP_IOREQ_MEM_ACCESS_WRITE`): re-attachment fails with `-EBUSY` because `p2m->ioreq.entry_count` remains `1`.

- **Duplicate search:**
  - `git log -L 188,206:xen/arch/x86/mm/p2m-pt.c` in `/srv/qubes-lab/repos/xen` (`06cf6cdab4`): unchanged in newest upstream `xen`.
  - Not in `xsa-history.tsv`.
  - Checked `/srv/qubes-lab/tracker/` and earlier audit notes: matches `H3-xen-boundary/logs/notes-08.md` (`11327-08`, L1 superpage accounting gap, held as non-security because it requires stubdom `XSM_DM_PRIV` setup and all effects stay within the target domain).

- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/mm/p2m-pt.c:188-206, 705-764`) has the identical code and accounting leak.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/mm/p2m-pt.c:p2m_free_entry` and `xenidx.py query --tree r44 "freeing intermediate p2m page table subtree when replacing with superpage"`:
    - `xen/arch/x86/mm/p2m-ept.c:ept_free_entry` (`229-245`, score `0.8959`): identical defect on Intel EPT (`ept_free_entry` frees L1 EPT tables without calling `p2m_entry_modify` on L1 entries).
    - `xen/arch/x86/mm/p2m-basic.c:p2m_teardown` (`148-194`, score `0.7987`) and `xen/arch/x86/mm/p2m.c:relinquish_p2m_mapping` (`2132-2190`): runs only during domain destruction (`d->is_dying`), where `relinquish_p2m_mapping` explicitly drops `p2m_map_foreign` references beforehand.

- **Qubes defaults for optional features/modes:**
  - `CONFIG_DOMU_MAX_ORDER`: `9` (`PAGE_ORDER_2M`) on x86 (`xen/arch/x86/include/asm/config.h:18`), allowing unprivileged HVM/PVH domains to request order-9 superpages if 2 MiB contiguous memory is available and within `d->max_pages`; guest cannot raise `max_order` or `max_pages`.
  - `linux-stubdom`: enabled by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-198`).
  - `CONFIG_IOREQ_SERVER`: `y` in Qubes `xen/.config`.

- **Ratings:**
  - `defect: medium` — Missing L1 leaf accounting when a superpage replaces an intermediate P2M table permanently leaks `p2m->ioreq.entry_count`.
  - `trigger under Qubes defaults: low` — Requires a compromised stub domain on an HVM qube to set `HVMMEM_ioreq_server` (unused by stock Qubes QEMU) plus an order-9 superpage allocation, with domain-local impact only.

---

## LEAD X44-0123-04 | xen/arch/x86/mm/p2m-pt.c:815 | Lockless p2m_pt_get_entry() reads P2M PTEs without read_atomic() and walks page-table pages without synchronization against dying-domain p2m_teardown()

- **Path from attacker to defect:**
  1. Unlocked P2M lookup entry points reachable on AMD NPT:
     - Remote / cross-domain from a PV64 stub domain on its target HVM qube `d`: `do_hvm_op(HVMOP_get_mem_type)` -> `hvmop_get_mem_type()` (`xen/arch/x86/hvm/hvm.c:5037-5054`, holding only `rcu_lock_domain_by_any_id(a.domid)` with no `!d->is_dying` check and no `p2m_lock`) -> `get_gfn_query_unlocked(d, a.pfn, &t)` (`xen/arch/x86/include/asm/p2m.h:541-548`).
     - Intra-domain on `current->domain` (`d`) during VMEXIT / emulation: `subpage_mmio_accept()` (`xen/arch/x86/hvm/mmio.c:16`), `hvmemul_do_io()` / `hvmemul_rep_*()` (`xen/arch/x86/hvm/emulate.c:353, 1855, 1937, 2016, 2017, 2157`), `memory_type_changed()` / `hvm_get_mem_pinned_cacheattr()` (`xen/arch/x86/hvm/mtrr.c:350`), and `svm_do_nested_pgfault()` (`xen/arch/x86/hvm/svm/svm.c:1605, 1630`).
  2. `_get_gfn_type_access(..., locked = 0)` (`asm/p2m.h:481`) -> `p2m_get_gfn_type_access(..., locked = false)` (`xen/arch/x86/mm/p2m.c:306-308`, `gfn_lock_if(false, ...)` is a no-op) -> `p2m_pt_get_entry()` (`xen/arch/x86/mm/p2m-pt.c:768-934`).

- **Attacker-controlled inputs and what goes wrong:**
  - The caller supplies `gfn` while neither `p2m->lock` nor `paging_lock(d)` is held:
    ```c
    /* xen/arch/x86/mm/p2m-pt.c:811-823, 867-931 */
        l4_pgentry_t *l4e = map_domain_page(mfn);
        l4e += l4_table_offset(addr);
        ...
        if ( (l4e_get_flags(*l4e) & _PAGE_PRESENT) == 0 ) { ... }
        mfn = l4e_get_mfn(*l4e);
        recalc = needs_recalc(l4, *l4e);
        unmap_domain_page(l4e);
    ...
    l2e = map_domain_page(mfn);
    l2e += l2_table_offset(addr);
    ...
    flags = l2e_get_flags(*l2e);
    if ( !(flags & _PAGE_PRESENT) ) { ... }
    if ( flags & _PAGE_PSE ) { ... }
    mfn = l2e_get_mfn(*l2e);
    if ( needs_recalc(l2, *l2e) )
        recalc = 1;
    unmap_domain_page(l2e);

    l1e = map_domain_page(mfn);
    l1e += l1_table_offset(addr);
    ...
    flags = l1e_get_flags(*l1e);
    l1t = p2m_flags_to_type(flags);
    ...
    mfn = l1e_get_mfn(*l1e);
    ```
  - Consequences:
    1. `shown` (**Lockless use-after-free of freed P2M page-table pages against `p2m_teardown()` on a dying target domain**): When target HVM domain `d` is dying (`domain_kill(d)` -> `domain_relinquish_resources(d)` -> `p2m_teardown(hp2m, true, &preempted)` at `xen/arch/x86/mm/p2m-basic.c:174-187`), `p2m_teardown()` does not acquire `p2m_lock(p2m)` in release builds (`#ifdef CONFIG_DEBUG` around `p2m_lock` at `p2m-basic.c:156, 192`), removes P2M PTPs from `p2m->pages`, and calls `hap_free_p2m_page()` -> `hap_free()` (`xen/arch/x86/mm/hap/hap.c:265-270`), which for `d->is_dying` immediately calls `free_domheap_page(pg)` (returning the page-table MFNs to Xen's global heap) without clearing `p2m->phys_table` until the final iteration or synchronizing with lockless readers. A concurrent `HVMOP_get_mem_type(target_domid, gfn)` from `d`'s unpaused stub domain reads `pagetable_get_mfn(p2m_get_pagetable(p2m))` (`p2m-pt.c:808`) and intermediate `mfn`s (`lines 820, 861, 900`) after those pages have been freed to domheap and potentially reallocated.
    2. `shown` (**Missing `read_atomic()` on `*l4e`, `*l3e`, `*l2e`, `*l1e` in C source; elided in `r44` release `xen-syms` by GCC register caching**): Unlike `ept_next_level()` (`xen/arch/x86/mm/p2m-ept.c:331-334`, which explicitly uses `e = atomic_read_ept_entry(ept_entry)` because unlocked queries race with concurrent P2M writers), `p2m_pt_get_entry()` dereferences `*l4e`, `*l3e`, `*l2e`, and `*l1e` multiple times in C without `read_atomic()`. If a compiler reloaded `*l2e` between `flags = l2e_get_flags(*l2e)` (`line 873`) and `mfn = l2e_get_mfn(*l2e)` (`line 900`) while a second vCPU installed an order-9 superpage (`XENMEM_populate_physmap`), `map_domain_page(mfn)` (`line 905`) would map the guest's writable 2 MiB RAM page as an L1 P2M table and interpret guest-controlled bytes as an `l1_pgentry_t` (returning a guest-forged `mfn` and `*t` in release builds, or tripping `ASSERT(mfn_valid(mfn) || ...)` at `line 932` in debug builds). Disassembly of Qubes `r44`'s built `xen-syms` (`0xffff82d0402ea360..0xffff82d0402ea8c0`, GCC 14.3.1-4.fc41 `-O2`) verified that in this binary GCC loads each PTE once into a register (`mov (%rdi),%r12` at L4 `+0x7c`; `mov (%r15),%r12` at L3 `+0xda`; `mov (%r12),%rax` at L2 `+0x262`; `mov (%r15),%rdx` at L1 `+0x3fb`), preventing the intra-guest reload race in this build (while live non-dying `p2m_free_entry()` keeps freed PTPs inside `d->arch.paging.freelist` at `hap.c:272-274`).

- **Preconditions under Qubes defaults:**
  - AMD (or Hygon) host (`p2m-pt.c`).
  - For Consequence 1 (dying-domain teardown UAF): HVM qube with a PV64 stub domain where `domain_kill(target)` runs while the stub domain is still unpaused and issuing `HVMOP_get_mem_type(target_domid, gfn)`. Under normal Qubes `libxl` VM shutdown, `libxl` destroys/pauses the stub domain together with the target qube; whether an asynchronous target teardown path in `libxl` / `libvirt` leaves the stub domain running during `DOMCTL_destroydomain` on `target` was not established from hypervisor source alone (`unknown`).
  - For Consequence 2 (non-atomic PTE reloads): neutralized in the GCC 14.3.1 `-O2` `r44` release build by register caching, but latent under unoptimized/debug builds or future compiler register-spill changes.

- **Decisive observation for a lab test:**
  - On an AMD NPT host, repeatedly invoke `HVMOP_get_mem_type(target_domid, gfn)` from a stub domain (or test driver domain) concurrently with `XEN_DOMCTL_destroydomain` (`domain_kill`) on `target_domid` under page-scrubbing/poisoning (`opt_bootscrub` / debug page poison) and observe whether `p2m_pt_get_entry()` reads poisoned/reallocated domheap pages (e.g. invalid MFN walk or `#PF` in `map_domain_page` when following garbage upper bits from a reallocated PTP).

- **Duplicate search:**
  - `git log -L 810,934:xen/arch/x86/mm/p2m-pt.c` in `/srv/qubes-lab/repos/xen` (`06cf6cdab4`): unchanged in newest upstream `xen`.
  - Not in `xsa-history.tsv`.
  - Checked `/srv/qubes-lab/tracker/`: overlaps and corroborates `XF44-0038` (`work/XF44-0038/FINDINGS.md`, `LEAD X44-0038-01` on `hvmop_get_mem_type` at `xen/arch/x86/hvm/hvm.c:5054`), and resolves `XF44-0038`'s open `objdump` check on `p2m_pt_get_entry` in `build-r44/xen/xen-syms`.

- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/mm/p2m-pt.c:768-937`) has the exact same `p2m_pt_get_entry()` implementation.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/mm/p2m-pt.c:p2m_pt_get_entry` and `xenidx.py query --tree r44 "unlocked lockless p2m page table walk reading PTE entries concurrently with superpage modification"`:
    - `xen/arch/x86/mm/p2m-ept.c:ept_get_entry` (`1008-1117`, score `0.8726`) and `ept_next_level` (`313-364`): uses `atomic_read_ept_entry()` (`read_atomic`) for intermediate levels (`p2m-ept.c:334`), avoiding the non-atomic multi-read at L4..L2 (though `ept_get_entry` leaf accesses at `p2m-ept.c:1075-1105` read `ept_entry->...` fields directly and share the dying-domain `p2m_teardown` race via `hvmop_get_mem_type` noted in `XF44-0038`).
    - `xen/arch/x86/mm/p2m.c:p2m_get_page_from_gfn` (`381-419`, score `0.8507`): fast path uses `get_gfn_type_access` (`locked = true`), holding `p2m_lock`.
    - `xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_hap_walk_L1_p2m` (`1119-1142`, score `0.7294`): calls `p2m_get_page_from_gfn` (locked); `nestedhvm` is also disabled in Qubes.

- **Qubes defaults for optional features/modes:**
  - `linux-stubdom`: enabled by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-198`); guest cannot change it.
  - `XSM`: disabled (`# CONFIG_XSM is not set`), so `xsm_hvm_param(XSM_TARGET, d, op)` (`xen/include/xsm/dummy.h:548`) permits both the HVM/PVH guest itself and its PV64 stub domain (`current->domain->target == d`) to call `HVMOP_get_mem_type`.

- **Ratings:**
  - `defect: medium` — `p2m_pt_get_entry()` lacks `read_atomic()` on lockless PTE reads and lacks synchronization against `p2m_teardown()` freeing P2M page-table pages to domheap when `d->is_dying`.
  - `trigger under Qubes defaults: low` — GCC 14.3.1 `-O2` elides the intra-guest multi-load race in Qubes `r44`'s `xen-syms` via single-register loads, and the remaining teardown UAF requires an unpaused stub domain to race `HVMOP_get_mem_type` against `domain_kill(target)`.
