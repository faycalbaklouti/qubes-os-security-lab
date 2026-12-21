# Findings: X44-0157 (`xen/drivers/passthrough/amd/iommu_map.c:1-906`, r44)

## LEAD X44-0157-01 | xen/drivers/passthrough/amd/iommu_map.c:479 | `queue_free_pt()` called after dropping `hd->arch.mapping_lock` races with lockless `iommu_free_pgtables()`

### Path from attacker to the line
- Path A (map path, `order >= 9`):
  1. PV64 stub domain (`curr_d->target == d`, where `d` is an HVM driver domain such as `sys-net` or `sys-usb` with `is_iommu_enabled(d) == true` and `need_iommu_pt_sync(d) == true` on AMD) invokes `__HYPERVISOR_memory_op(XENMEM_populate_physmap)` or `XENMEM_exchange` with `extent_order = 9` (`CONFIG_DOMU_MAX_ORDER = PAGETABLE_ORDER = 9`, `xen/arch/x86/include/asm/config.h:18`), targeting `d->domain_id` (`xen/common/memory.c:1563-1615`, `662-907`; authorized by `XSM_TARGET` at `xen/include/xsm/dummy.h:84-95`; does not acquire `domctl_lock`).
  2. `populate_physmap()` (`xen/common/memory.c:409`) or `memory_exchange()` (`memory.c:907`) calls `guest_physmap_add_page(d, _gfn(gpfn), mfn, 9)` -> `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:758`) -> `p2m_set_entry()` -> `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:750`).
  3. `p2m_pt_set_entry()` calls `iommu_legacy_map(d, _dfn(gfn), mfn, 512, iommu_pte_flags)` (`xen/drivers/passthrough/iommu.c:384-397`) -> `iommu_map()` (`iommu.c:326-353`, `mapping_order()` selects `order = 9`) -> `amd_iommu_map_page()` (`xen/drivers/passthrough/amd/iommu_map.c:399-483`).
  4. `amd_iommu_map_page()` overwrites an L2 PDE pointing to an existing L1 table (`old.pr == 1 && old.next_level == 1`), releases `hd->arch.mapping_lock` at `iommu_map.c:471`, and then calls `queue_free_pt(hd, _mfn(old.mfn), old.next_level)` at `iommu_map.c:479`.
- Path B (unmap/MMIO path, `order >= 9` or `18`, same defect at `iommu_map.c:539,546`):
  1. PV64 stub domain invokes `do_domctl(XEN_DOMCTL_memory_mapping)` (`xen/common/domctl.c:376,427-488`, explicitly handled before `domctl_lock` acquisition, authorized by `XSM_DM_PRIV` at `domctl.c:441`) with `add = 0` (`unmap_mmio_regions()`) or `add = 1` (`map_mmio_regions()`), targeting a `>= 2MB` (or `>= 1GB`) aligned MMIO range covering an existing lower-level IOMMU page table.
  2. Reaches `p2m_pt_set_entry()` (`p2m-pt.c:750-752`) -> `iommu_legacy_unmap()`/`iommu_legacy_map()` -> `amd_iommu_unmap_page()` (`iommu_map.c:485-550`), which releases `hd->arch.mapping_lock` at `iommu_map.c:539` and calls `queue_free_pt(hd, _mfn(old.mfn), old.next_level)` at `iommu_map.c:546`.
- Concurrent teardown thread:
  1. Dom0 calls `XEN_DOMCTL_destroydomain(d)` -> `domain_kill(d)` (`xen/common/domain.c:1307-1335`) -> `domain_relinquish_resources(d)` -> `arch_domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2489`) -> `iommu_free_pgtables(d)` (`xen/drivers/passthrough/x86/iommu.c:592-619`).

### What the attacker controls and what goes wrong
In `amd_iommu_map_page()` (`xen/drivers/passthrough/amd/iommu_map.c:471-480`):
```c
    spin_unlock(&hd->arch.mapping_lock);

    *flush_flags |= IOMMU_FLUSHF_added;
    if ( old.pr )
    {
        *flush_flags |= IOMMU_FLUSHF_modified;

        if ( IOMMUF_order(flags) && old.next_level )
            queue_free_pt(hd, _mfn(old.mfn), old.next_level);
    }
```
And identically in `amd_iommu_unmap_page()` (`xen/drivers/passthrough/amd/iommu_map.c:539-547`):
```c
    spin_unlock(&hd->arch.mapping_lock);

    if ( old.pr )
    {
        *flush_flags |= IOMMU_FLUSHF_modified;

        if ( order && old.next_level )
            queue_free_pt(hd, _mfn(old.mfn), old.next_level);
    }
```
Meanwhile `iommu_free_pgtables()` (`xen/drivers/passthrough/x86/iommu.c:601-616`) synchronizes with `amd_iommu_map_page()` / `amd_iommu_unmap_page()` solely via `spin_barrier(&hd->arch.mapping_lock)` and `clear_root_pgtable(d)`, and then removes and frees every page on `&hd->arch.pgtables.list` **without** taking `hd->arch.pgtables.lock`:
```c
    /* After this barrier, no new IOMMU mappings can be inserted. */
    spin_barrier(&hd->arch.mapping_lock);
...
    iommu_vcall(hd->platform_ops, clear_root_pgtable, d);

    while ( (pg = page_list_remove_head(&hd->arch.pgtables.list)) )
    {
        free_domheap_page(pg);
```
And `queue_free_pt()` (`iommu_map.c:379-397`) maps `mfn` (when `level > 1`) to walk child page tables and calls `iommu_queue_free_pgtable()` (`x86/iommu.c:707-718`), which calls `page_list_del(pg, &hd->arch.pgtables.list)` under `hd->arch.pgtables.lock` and appends `pg` to `per_cpu(free_pgt_list, cpu)` for `free_domheap_page(pg)` in `free_queued_pgtables()`.

Notice also that `amd_iommu_unmap_page()` (`iommu_map.c:501`) checks `!hd->arch.amd.root_table` rather than `d->is_dying`, so it remains enterable throughout `domain_teardown(d)`, `evtchn_destroy(d)`, and `pci_release_devices(d)` up until `clear_root_pgtable(d)` runs.

Consequences:
- **List corruption on `hd->arch.pgtables.list` or Xen's allocator free list (`shown`)**: Because `old.mfn` remains linked on `hd->arch.pgtables.list` after `spin_unlock(&hd->arch.mapping_lock)`, `iommu_free_pgtables()` passes `spin_barrier(&hd->arch.mapping_lock)` and runs lockless `page_list_remove_head(&hd->arch.pgtables.list)` concurrently with `iommu_queue_free_pgtable()`'s `page_list_del(pg, &hd->arch.pgtables.list)`, or removes and frees `pg` before `page_list_del()` writes through `pg->list` while `pg` is on another page list.
- **Double `free_domheap_page(pg)` (`shown`)**: Both `iommu_free_pgtables()` (`x86/iommu.c:612`) and `free_queued_pgtables()` (`x86/iommu.c:694`, scheduled by `queue_free_pt()`) call `free_domheap_page()` on the same `struct page_info *`, triggering a Xen allocator panic (`BUG`) or freeing a page already reallocated to another domain or Xen.
- **Use-after-free page walk in `queue_free_pt()` when `old.next_level >= 2` (`inferred`)**: If a 1GB mapping (`order == 18`) replaces an L2 table (`old.next_level == 2`), `queue_free_pt()` (`iommu_map.c:383-391`) maps `old.mfn` after `iommu_free_pgtables()` has freed it and recursively calls `queue_free_pt()` on any `pt[i].mfn` entries read from the freed or reallocated page.

### Preconditions under Qubes defaults
- Host uses AMD-Vi (`clear_iommu_hap_pt_share()` in `iommu_init.c:1474` makes `need_iommu_pt_sync(d)` always true for passthrough domains), `CONFIG_XSM` is off (`r44/xen/.config`), `CONFIG_DOMU_MAX_ORDER = 9`.
- Target domain `d` is an HVM domain with PCI passthrough (`sys-net` or `sys-usb`) and a running PV64 stub domain (`sys-net-dm` or `sys-usb-dm`, `stubdom->target == d`).
- `XEN_DOMCTL_destroydomain(d)` must execute while the stub domain's `XENMEM_populate_physmap` / `XENMEM_exchange` / `XEN_DOMCTL_memory_mapping` hypercall is past `iommu_map.c:471` (or `:539`).
- **Could not fully establish under normal Qubes VM shutdown**: In `tools/libs/light/libxl_domain.c:1139-1159,1227-1278`, `libxl__domain_destroy()` starts `libxl__destroy_domid()` on `stubdom` first, and because the stubdom has no PCI devices, `destroy_domid_pci_done()` calls `xc_domain_pause(stubdom)` synchronously before `domain`'s `libxl__device_pci_destroy_all()` finishes and `xc_domain_destroy(d)` runs. Whether any Qubes error/abort path (such as domain creation failure cleanup in `libxl_create.c` or direct `libvirt`/`xl` teardown of `d`) invokes `XEN_DOMCTL_destroydomain(d)` while the stubdom is still running was not established in full.

### Decisive observation for a lab test
With a debug Xen build (or instrumentation delaying `queue_free_pt()` briefly after `spin_unlock(&hd->arch.mapping_lock)`), run an order-9 `XENMEM_populate_physmap` over a 2MB GFN backed by an L1 IOMMU page table from a stub domain concurrently with `xc_domain_destroy()` on its target HVM passthrough domain; observe `page_list_del()` corrupting a removed/freed `struct page_info` or `free_queued_pgtables()` hitting a `BUG_ON` / double-free in `free_heap_pages()` on the L1 page table MFN already freed by `iommu_free_pgtables()`.

### Duplicate search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `git log -L 450,483:xen/drivers/passthrough/amd/iommu_map.c` shows `queue_free_pt()` was placed after `spin_unlock(&hd->arch.mapping_lock)` in `4b7c48b4ba` ("AMD/IOMMU: allow use of superpage mappings") and remains unfixed at `HEAD`.
- `xsa-history.tsv`: not covered by any historical XSA (`XSA-347` fixed deferred freeing for IOTLB flushes, not the `mapping_lock` vs `iommu_free_pgtables()` race).
- Tracker grep (`/srv/qubes-lab/tracker`): zero matches for `queue_free_pt` or this lock-ordering race.

### Comparison with r43
`r43` (`xen/drivers/passthrough/amd/iommu_map.c:485,493` and `:553,560`) has the exact same code.

### Variants
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_map_page -k 12`:
  - `xen/drivers/passthrough/vtd/iommu.c:intel_iommu_map_page` (rank 2, lines `2175,2184`) and `intel_iommu_unmap_page` (rank 10, lines `2259,2266`): **same defect** — both drop `hd->arch.mapping_lock` before calling VT-d's `queue_free_pt()` (`vtd/iommu.c:782-798`), racing with the same lockless `iommu_free_pgtables()` in `x86/iommu.c:592-619` (affects Intel VT-d when `iommu_use_hap_pt(d)` is false, e.g., `iommu=no-sharept` or PV domains).
  - `xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_unmap_page` (rank 4): same defect, covered above.
  - `iommu_map`, `iommu_unmap`, `iommu_legacy_map`, `iommu_legacy_unmap`, `intel_iommu_lookup_page`, `iommu_pde_from_dfn`, `amd_iommu_flush_iotlb_pages`, `iommu_memory_setup`: checked, no `queue_free_pt` after unlock.
- `xenidx.py query --tree r44 "spin_unlock mapping lock before queueing page table free racing with domain teardown" -k 10`:
  - `free_queued_pgtables`, `iommu_queue_free_pgtable`, `iommu_free_pgtables` (`x86/iommu.c:592-718`): confirms `iommu_free_pgtables()` does not take `hd->arch.pgtables.lock`, relying exclusively on `spin_barrier(&hd->arch.mapping_lock)`.
  - `vtd/iommu.c:queue_free_pt` (rank 3): same VT-d variant noted above.
  - `p2m_free_ptp`, `p2m_teardown`, `free_perdomain_mappings`: hold `p2m_lock` / teardown serialization cleanly.

### Optional features / Qubes defaults
- AMD-Vi non-shared IOMMU page tables (`iommu_hap_pt_share` cleared unconditionally at `iommu_init.c:1474`): always on for AMD passthrough domains; guest cannot change it.
- `CONFIG_DOMU_MAX_ORDER = PAGETABLE_ORDER (9)` (`xen/arch/x86/include/asm/config.h:18`): Qubes default; guest cannot change it.
- HVM with PV64 Linux stub domain (`sys-net`/`sys-usb`): Qubes default (`qubes-core-admin` / `libxl`); guest cannot change it.
- `CONFIG_XSM` disabled (`r44/xen/.config`): Qubes default; guest cannot change it.

### Ratings
- `defect: high` — Clear lock-ordering violation against `iommu_free_pgtables()`'s documented `mapping_lock` barrier, causing lockless page-list corruption, UAF, and double `free_domheap_page()`.
- `trigger under Qubes defaults: low` — Normal `libxl__domain_destroy()` pauses the stub domain before destroying the target HVM domain, so triggering requires a toolstack path that calls `XEN_DOMCTL_destroydomain(d)` while the stub domain is still unpaused.

---

## LEAD X44-0157-02 | xen/drivers/passthrough/amd/iommu_map.c:702 | Unprivileged `XENMEM_reserved_device_memory_map` triggers unpreempted up-to-65536-BDF loop hammering global `pcidevs_lock()` and lockless `find_iommu_for_device()`

### Path from attacker to the line
1. **Any unprivileged PVH, HVM, or PV qube** (no PCI passthrough required) invokes `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, &arg)` -> `do_memory_op()` (`xen/common/memory.c:1995-2020`, no XSM check) or `compat_memory_op()` (`xen/common/compat/memory.c:382-407`, no XSM check).
2. `do_memory_op()` calls `iommu_get_reserved_device_memory(get_reserved_device_memory, &grdm)` (`xen/drivers/passthrough/iommu.c:678-690`).
3. `iommu_get_reserved_device_memory()` dispatches `ops->get_reserved_device_memory` -> `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:694-768`).

### What the attacker controls and what goes wrong
The guest controls the hypercall invocation rate across all its vCPUs, `grdm.map.flags` (`0` or `XENMEM_RDM_ALL`), `grdm.map.dev.pci`, and `grdm.map.nr_entries`. In `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:694-725`):
```c
int cf_check amd_iommu_get_reserved_device_memory(
    iommu_grdm_t *func, void *ctxt)
{
    unsigned int seg = 0 /* XXX */, bdf;
    const struct ivrs_mappings *ivrs_mappings = get_ivrs_mappings(seg);
    /* At least for global entries, avoid reporting them multiple times. */
    enum { pending, processing, done } global = pending;

    for ( bdf = 0; bdf < ivrs_bdf_entries; ++bdf )
    {
        pci_sbdf_t sbdf = PCI_SBDF(seg, bdf);
        const struct ivrs_unity_map *um = ivrs_mappings[bdf].unity_map;
        unsigned int req = ivrs_mappings[bdf].dte_requestor_id;
        const struct amd_iommu *iommu = ivrs_mappings[bdf].iommu;
        int rc;

        if ( !iommu )
        {
            /* May need to trigger the workaround in find_iommu_for_device(). */
            const struct pci_dev *pdev;

            pcidevs_lock();
            pdev = pci_get_pdev(NULL, sbdf);
            pcidevs_unlock();

            if ( pdev )
                iommu = find_iommu_for_device(sbdf);
            if ( !iommu )
                continue;
        }
```
Consequences:
- **Unpreempted `O(ivrs_bdf_entries * nr_pci_devs)` hypervisor CPU DoS and global `pcidevs_lock()` contention (`shown`)**: `ivrs_bdf_entries` is derived from the highest BDF in ACPI IVRS (`get_last_bdf_ivhd()`, `iommu_acpi.c:1190-1258`, up to `65536` when IVRS covers high buses such as `0xc0..0xff` on multi-root-complex AMD Ryzen/EPYC platforms). The loop at line 702 has **no preemption check**. For every BDF whose `ivrs_mappings[bdf].iommu` is `NULL` (all unpopulated bus gaps between IVHD entries), each hypercall acquires and releases the global recursive spinlock `pcidevs_lock()` and linearly scans the entire host `pseg->alldevs_list` via `pci_get_pdev(NULL, sbdf)` (`xen/drivers/passthrough/pci.c:548-571`). Even when all BDFs have `.iommu != NULL`, all `ivrs_bdf_entries` iterations still run without preemption. Multi-vCPU unprivileged AppVMs calling this in a loop monopolize CPUs in non-preemptible hypervisor context and continuously contend on global `pcidevs_lock()`, starving dom0 PCI management, device assignment, and teardown (`pci_release_devices()`).
- **Unsynchronized data race in `find_iommu_for_device()` (`shown`)**: Line 717 drops `pcidevs_lock()` before calling `find_iommu_for_device(sbdf)` at line 720. Inside `find_iommu_for_device()` (`pci_amd_iommu.c:42-60`), if an existing multi-function device's function > 0 was absent from ACPI IVRS, it performs an unlocked 40+-byte struct assignment `ivrs_mappings[sbdf.bdf] = tmp;` (copying `bd0`'s `intremap_lock`, `intremap_table`, `intremap_inuse`, and `unity_map`) followed by `printk(XENLOG_WARNING ...)`. Two concurrent unprivileged vCPUs hitting this path simultaneously race on `ivrs_mappings[sbdf.bdf]` without any lock.
- **Unchecked `get_ivrs_mappings(0)` (`shown`)**: Line 698 dereferences `ivrs_mappings[bdf]` without checking `if ( !ivrs_mappings )` (unlike `pci_amd_iommu.c:39,600`), which would NULL-dereference on a platform whose only AMD IOMMU is on PCI segment > 0.
- **Unprivileged host IVMD/exclusion range disclosure (`shown`, previously assessed in `EXP-U19/covered-clean.md:73`)**: Any unprivileged AppVM can read host ACPI IVMD and AMD IOMMU exclusion physical address ranges (`iommu_map.c:740-761`).

### Preconditions under Qubes defaults
- Host uses AMD-Vi (`iommu_enabled == true`, Qubes default on AMD hardware).
- Any unprivileged PVH or HVM AppVM (zero special privileges, no PCI passthrough needed, `CONFIG_XSM` off).
- Magnitude of `pcidevs_lock()` hammering depends on `ivrs_bdf_entries` and how many BDFs in `[0, ivrs_bdf_entries)` have `ivrs_mappings[bdf].iommu == NULL` in the host's ACPI IVRS table (not measured on specific AMD hardware here; highest impact on systems with discrete IVHD bus ranges leaving large gaps up to high bus numbers).

### Decisive observation for a lab test
On an AMD-Vi Qubes host, inspect `ivrs_bdf_entries` and count entries with `ivrs_mappings[bdf].iommu == NULL`; invoke `XENMEM_reserved_device_memory_map` from an unprivileged PVH AppVM and measure hypercall execution latency per call and contention/delay on dom0 `pcidevs_lock()` operations (e.g. `xl pci-list` / PCI config ops) under concurrent calls from multiple vCPUs.

### Duplicate search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `git log -L 694,768:xen/drivers/passthrough/amd/iommu_map.c` shows only refactoring commits (`2209c36007` initial introduction, `991a06d71a` CFI, `54a71fe63b` `PCI_SBDF`, `a37f9ea7a6` `pci_get_pdev`, `b301814c57` `find_iommu_for_device` signature); unfixed at `HEAD`.
- `xsa-history.tsv`: no XSA covers `amd_iommu_get_reserved_device_memory()`.
- Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U19/covered-clean.md:73` and `XF44-0007/CHECKLIST.md:79` noted only the lack of an XSM check on `XENMEM_reserved_device_memory_map` for static RMRR/IVMD address disclosure; zero tracker entries mention the AMD-Vi unpreempted 65,536-BDF loop, global `pcidevs_lock()` hammering, lockless `find_iommu_for_device()` write race, or unchecked `get_ivrs_mappings(0)`.

### Comparison with r43
`r43` (`xen/drivers/passthrough/amd/iommu_map.c:708-782`) has the exact same code (only `find_iommu_for_device(seg, bdf)` signature differs).

### Variants
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_get_reserved_device_memory -k 12`:
  - `xen/drivers/passthrough/vtd/dmar.c:intel_iommu_get_reserved_device_memory` (rank 2, lines `1155-1181`): **does not share the DoS/lock bug** — iterates only the short `acpi_rmrr_units` list without acquiring `pcidevs_lock()`.
  - `iommu_get_reserved_device_memory` (`iommu.c:678`), `get_reserved_device_memory` (`memory.c:1227`, `compat/memory.c:27`): thin wrappers/callbacks, no loop.
  - `iommu_get_extra_reserved_device_memory` (`iommu.c:727`): iterates `nr_extra_reserved_ranges <= 20`, bounded and lockless.
  - `register_range_for_*` (`iommu_acpi.c`): `__init` boot-only.
- `xenidx.py query --tree r44 "unbounded loop over PCI BDFs acquiring pcidevs_lock without preemption check" -k 10`:
  - Checked `scan_pci_devices` / `_scan_pci_devices` (`pci.c:1213-1259`, `__init` boot-only) and `pci_get_pdev` / `pci_get_real_pdev` (`pci.c:529-578`, linear scan over `pseg->alldevs_list`, confirming `O(nr_pci_devs)` cost inside each iteration of `amd_iommu_get_reserved_device_memory`).

### Optional features / Qubes defaults
- AMD-Vi enabled (`iommu_enabled == true`): default on AMD Qubes systems (`iommu.c:30`); guest cannot change it.
- `CONFIG_HAS_PASSTHROUGH=y` and `CONFIG_XSM` disabled (`r44/xen/.config`): Qubes defaults; guest cannot change them.
- `ivrs_bdf_entries` and gap count: determined by host firmware ACPI IVRS table; guest cannot change it.

### Ratings
- `defect: high` — Unprivileged guests should not execute up to 65,536 unpreempted iterations repeatedly acquiring global `pcidevs_lock()` and scanning `alldevs_list`, nor trigger unlocked `ivrs_mappings[]` mutations.
- `trigger under Qubes defaults: high` — Reachable directly from any unprivileged AppVM on AMD Qubes systems with zero preconditions (severity of lock contention depends on the host IVRS table layout).

---

## LEAD X44-0157-03 | xen/drivers/passthrough/amd/iommu_map.c:572 | `amd_iommu_print_entries()` walks IOMMU page tables locklessly without `mfn_valid()` from IRQ tasklet

### Path from attacker to the line
1. An HVM driver domain (`sys-net` or `sys-usb`) with a passed-through PCI device programs the device to issue DMA to an unmapped IOVA (`addr`), generating an `IOMMU_EVENT_IO_PAGE_FAULT` event in the AMD IOMMU event log.
2. Hardware triggers the AMD IOMMU event interrupt -> `amd_iommu_irq_tasklet` -> `iommu_check_event_log()` (`xen/drivers/passthrough/amd/iommu_init.c:586-596`) -> `iommu_read_log()` -> `parse_event_log_entry()` (`iommu_init.c:526-584`).
3. If `iommu_verbose` is enabled (`iommu_init.c:573`), `parse_event_log_entry()` calls `amd_iommu_print_entries(iommu, device_id, daddr_to_dfn(addr))` (`xen/drivers/passthrough/amd/iommu_map.c:552-594`).

### What the attacker controls and what goes wrong
The driver domain controls both the faulting DMA address `dfn` and the lifetime/contents of its own IOMMU page tables (by allocating/freeing sparse GFNs via `XENMEM_populate_physmap` / `XENMEM_decrease_reservation` / `XENMEM_add_to_physmap` on another vCPU, which frees empty L1/L2 page tables via `iommu_queue_free_pgtable()` -> `free_domheap_page()`, allowing the guest to reclaim the freed MFN as normal guest RAM and write arbitrary 64-bit values into it).

In `amd_iommu_print_entries()` (`xen/drivers/passthrough/amd/iommu_map.c:557-594`):
```c
    const struct amd_iommu_dte *dt = iommu->dev_table.buffer;

    if ( !dt[dev_id].tv )
    {
        printk("%pp: no root\n", &PCI_SBDF(iommu->sbdf.seg, dev_id));
        return;
    }

    pt_mfn = _mfn(dt[dev_id].pt_root);
    level = dt[dev_id].paging_mode;
    printk("%pp root @ %"PRI_mfn" (%u levels) dfn=%"PRI_dfn"\n",
           &PCI_SBDF(iommu->sbdf.seg, dev_id), mfn_x(pt_mfn), level, dfn_x(dfn));

    while ( level )
    {
        const union amd_iommu_pte *pt = map_domain_page(pt_mfn);
        unsigned int idx = pfn_to_pde_idx(dfn_x(dfn), level);
        union amd_iommu_pte pte = pt[idx];

        unmap_domain_page(pt);

        printk("  L%u[%03x] = %"PRIx64" %c%c\n", level, idx, pte.raw,
               pte.pr ? pte.ir ? 'r' : '-' : 'n',
               pte.pr ? pte.iw ? 'w' : '-' : 'p');

        if ( !pte.pr )
            break;

        if ( pte.next_level >= level )
        {
            printk("  L%u[%03x]: next: %u\n", level, idx, pte.next_level);
            break;
        }

        pt_mfn = _mfn(pte.mfn);
        level = pte.next_level;
    }
```
Consequences:
- **Use-after-free and arbitrary physical address `map_domain_page()` dereference / Xen `#PF` crash (`shown`)**: `amd_iommu_print_entries()` holds neither `iommu->lock` nor `hd->arch.mapping_lock`, and never validates `mfn_valid(pt_mfn)` before `map_domain_page(pt_mfn)` and `pt[idx]`. If an L2 (or L3) IOMMU page table whose MFN was just loaded into `pt_mfn` at line 591 is concurrently unlinked and freed by `amd_iommu_unmap_page()` -> `free_queued_pgtables()` on another CPU and reallocated to the guest, the guest can populate `pt[idx]` with `pr = 1`, `next_level = 1` (`< level`), and an out-of-range 40-bit `pte.mfn` (up to `0xffffffffff`, outside `max_page` and Xen's direct map). On the next loop iteration, `map_domain_page(pt_mfn)` returns an unmapped directmap virtual address (or MMIO address) and `pt[idx]` triggers a fatal hypervisor page fault (`#PF` panic).
- **Non-atomic torn DTE reads (`shown`)**: Lines 559, 565, and 566 read `dt[dev_id].tv`, `dt[dev_id].pt_root`, and `dt[dev_id].paging_mode` in separate accesses without `iommu->lock`, racing with DTE reprogramming.
- **Un-ratelimited console log flood (`inferred`)**: Each DMA fault prints up to 7 `printk` lines without `printk_ratelimit()`.

### Preconditions under Qubes defaults
- Requires `iommu_verbose` to be enabled (`iommu=verbose` or `iommu=debug` on Xen's command line).
- Requires an HVM driver domain (`sys-net` or `sys-usb`) with a passed-through PCI device capable of issuing faulting DMA while another vCPU frees and reallocates IOMMU page tables.
- Under Qubes defaults, `iommu_verbose` is `false` (`xen/drivers/passthrough/iommu.c:35`, and `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56` does not pass `iommu=verbose` or `iommu=debug`).

### Decisive observation for a lab test
Boot Xen on AMD-Vi with `iommu=verbose`; have a driver domain repeatedly free an L2/L1 IOMMU page table and reclaim the freed MFN filled with crafted 64-bit values (`pr=1, next_level=1, mfn=0xfffffffff`) while triggering `IO_PAGE_FAULT` DMA events; observe `amd_iommu_print_entries()` logging the guest-written 64-bit `L2[...]` value and faulting (`#PF` hypervisor panic) on the subsequent `L1` read.

### Duplicate search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `git log -L 552,594:xen/drivers/passthrough/amd/iommu_map.c` shows `0e461c2d7f` (initial introduction) and `a6b1b892e4` (`iommu->sbdf.seg` rename); unfixed at `HEAD`.
- `xsa-history.tsv`: no XSA covers `amd_iommu_print_entries()`.
- Tracker grep (`/srv/qubes-lab/tracker`): zero matches for `amd_iommu_print_entries`.

### Comparison with r43
`r43` (`xen/drivers/passthrough/amd/iommu_map.c:566-608`) has the exact same code (only `iommu->seg` vs `iommu->sbdf.seg` differs).

### Variants
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_print_entries -k 12`:
  - `xen/drivers/passthrough/vtd/utils.c:print_vtd_entries` (rank 4, lines `90-155`): **same defect** — called from `iommu_page_fault_do_one()` (`vtd/iommu.c:997-999`) when `iommu_verbose` is set, walks VT-d page tables without `hd->arch.mapping_lock` or `mfn_valid()` checks.
  - `amd_dump_page_table_level` / `amd_dump_page_tables` (`pci_amd_iommu.c:708-764`) and `vtd_dump_page_table_level` (`vtd/iommu.c:3055-3092`): debug-key `'o'` only (dom0/console admin only), though similarly lockless.
  - `dump_intremap_table` (`iommu_intr.c:718`): debug-key only.
- `xenidx.py query --tree r44 "walk IOMMU page tables to print entries on page fault without lock or mfn_valid" -k 10`:
  - Confirmed `print_vtd_entries` via `do_iommu_page_fault` / `__do_iommu_page_fault` (`vtd/iommu.c:1023-1110`) is the Intel VT-d counterpart; `arch/x86/traps.c:show_page_walk` (rank 3) checks `mfn_valid()`.

### Optional features / Qubes defaults
- `iommu_verbose` (`xen/drivers/passthrough/iommu.c:35`): defaults to `false`; Qubes default Xen command line (`qubes-anaconda/qubesos.conf:56`: `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`) does not set `iommu=verbose` or `iommu=debug`; guest cannot change it.

### Ratings
- `defect: high` — Lockless UAF and unvalidated `map_domain_page()` dereference of freed/reclaimed page-table pointers from IRQ tasklet context causing hypervisor panic.
- `trigger under Qubes defaults: low` — Gated on `iommu_verbose`, which is disabled by default in Xen and Qubes OS.

---

## LEAD X44-0157-04 | xen/drivers/passthrough/amd/iommu_map.c:638 | Missing XSA-537 in `r44` leaves stale AMD-Vi PDEs for freed page tables via `XENMEM_add_to_physmap`; line 619 also checks `IOMMU_FLUSHF_modified` before `IOMMU_FLUSHF_all`

### Path from attacker to the line
1. An HVM driver domain (`sys-net` or `sys-usb`, `is_iommu_enabled(d) == true`, `need_iommu_pt_sync(d) == true` on AMD) calls `__HYPERVISOR_memory_op(XENMEM_add_to_physmap)` with `domid = DOMID_SELF`, `space = XENMAPSPACE_gmfn_range`, `size = 1`, `idx = src_gfn`, `gpfn = dst_gfn` (`xen/common/memory.c:1695-1728`; authorized by `XSM_TARGET` at `memory.c:1270`).
2. `xenmem_add_to_physmap()` (`memory.c:1022-1026`) sets `this_cpu(iommu_dont_flush_iotlb) = 1`.
3. `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2088,2092`) calls `p2m_remove_page()` -> `iommu_legacy_unmap(d, _dfn(src_gfn), 1)` -> `amd_iommu_unmap_page()` (`iommu_map.c:485-550`) and `p2m_add_page()` -> `iommu_legacy_map(d, _dfn(dst_gfn), mfn, 1, ...)` -> `amd_iommu_map_page()` (`iommu_map.c:399-483`).
4. When unmapping `src_gfn` empties an L1/L2 page table (`iommu_map.c:523-536`) or mapping `dst_gfn` coalesces 512 contiguous entries into a 2MB/1GB superpage (`iommu_map.c:452-469`), `amd_iommu_unmap_page:533-534` / `amd_iommu_map_page:466-467` sets `*flush_flags |= IOMMU_FLUSHF_all` and calls `iommu_queue_free_pgtable(hd, pg)`.
5. `iommu_legacy_unmap()` (`iommu.c:461`) and `iommu_legacy_map()` (`iommu.c:393`) skip `iommu_iotlb_flush()` because `this_cpu(iommu_dont_flush_iotlb) == 1`, discarding `IOMMU_FLUSHF_all`.
6. `xenmem_add_to_physmap()` (`memory.c:1058-1078`) clears `iommu_dont_flush_iotlb` and invokes `iommu_iotlb_flush(d, _dfn(...), done=1, IOMMU_FLUSHF_modified)` (without `IOMMU_FLUSHF_all`) -> `amd_iommu_flush_iotlb_pages()` (`iommu_map.c:606-647`) -> `amd_iommu_flush_pages(d, dfn_l, 0)` (`iommu_map.c:638`) -> `invalidate_iommu_pages()` (`iommu_cmd.c:104-158`).

### What the attacker controls and what goes wrong
In `amd_iommu_flush_iotlb_pages()` (`xen/drivers/passthrough/amd/iommu_map.c:618-645`):
```c
    /* Unless a PTE was modified, no flush is required */
    if ( !(flush_flags & IOMMU_FLUSHF_modified) )
        return 0;

    /* If so requested or if the range wraps then just flush everything. */
    if ( (flush_flags & IOMMU_FLUSHF_all) || dfn_l + page_count < dfn_l )
    {
        amd_iommu_flush_all_pages(d);
        return 0;
    }
...
    if ( page_count == 1 ) /* order 0 flush count */
        amd_iommu_flush_pages(d, dfn_l, 0);
```
And in `invalidate_iommu_pages()` (`xen/drivers/passthrough/amd/iommu_cmd.c:109-118`):
```c
    int sflag = 0, pde = 0;
...
    if ( order || (io_addr == INV_IOMMU_ALL_PAGES_ADDRESS ) )
    {
        sflag = 1;
        pde = 1;
    }
```
Consequences:
- **Stale AMD-Vi cached PDE pointing to freed IOMMU page table in `r44` (`shown`, duplicate of XSA-537 / `EXP-U60-01` / `EXP-U16-01`)**: With `done == 1` and `IOMMU_FLUSHF_all` lost, `amd_iommu_flush_iotlb_pages:638` sends `INVALIDATE_IOMMU_PAGES` with `S = 0, PDE = 0`, which invalidates only a single 4KB PTE and **does not** invalidate cached PDEs in AMD-Vi's page directory cache. On hypercall return, `free_queued_pgtables()` frees the unlinked L1/L2 page table to Xen's domheap while AMD-Vi still holds a cached PDE pointing to it. Similarly, if `xenmem_add_to_physmap_one()` fails after `p2m_remove_page()` on iteration 0 (`done == 0`), `iommu_iotlb_flush()` (`iommu.c:485`) performs no flush at all before freeing the queued page table. If the freed page is reallocated to the guest, DMA using the cached PDE reads guest-controlled PTEs, enabling arbitrary host physical memory DMA.
- **Secondary defensive ordering defect in `iommu_map.c:533,619` (`shown`, independent of XSA-537)**: `amd_iommu_flush_iotlb_pages:619` returns early when `!(flush_flags & IOMMU_FLUSHF_modified)` *before* checking `flush_flags & IOMMU_FLUSHF_all` at line 623. Meanwhile `amd_iommu_unmap_page:533` sets only `*flush_flags |= IOMMU_FLUSHF_all` inside the empty-table freeing loop (without `IOMMU_FLUSHF_modified`, which is only set at line 543 when `old.pr` is true). If an empty intermediate table exists (e.g., left behind in dom0 after an OOM during `iommu_pde_from_dfn()`), a subsequent unmap of a non-present entry frees that table with `flush_flags == IOMMU_FLUSHF_all` and line 619 skips the flush.

### Preconditions under Qubes defaults
- Part 1 (XSA-537): Default Qubes OS on AMD-Vi running `r44` (`qubes-vmm-xen main 4.22.0-1`, which has not yet backported `0511-xsa537.patch`), from `sys-net` or `sys-usb`. Already patched in `r43` (`4.19.6-9`).
- Part 2 (`iommu_map.c:533,619`): Requires an empty page table to already exist in the IOMMU tree when unmapping a non-present entry; for non-hwdom domains, OOM in `iommu_pde_from_dfn()` calls `domain_crash(d)` (`iommu_map.c:443`), so this secondary path is only reachable in dom0 or if a caller passes `IOMMU_FLUSHF_all` without `IOMMU_FLUSHF_modified`.

### Decisive observation for a lab test
On `r44` (`4.22.0-1`) with AMD-Vi, have `sys-net` map a single 4KB page in a 2MB-aligned slot, trigger DMA to cache the L2 PDE, and issue `XENMEM_add_to_physmap(XENMAPSPACE_gmfn_range, size=1)` to move that page; observe `iommu_queue_free_pgtable()` freeing the L1 page table while `invalidate_iommu_pages()` is called only with `order = 0` (`sflag = 0, pde = 0`).

### Duplicate search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `xen/common/memory.c:1043-1060` STILL has the pre-XSA-537 narrow flush (unpatched in `dev-qubes` checkout and `r44` `4.22.0-1`), while Xen upstream fixed it as **XSA-537 / CVE-2026-119786** (`0511-xsa537.patch` in `r43` `4.19.6-9`). `amd_iommu_flush_iotlb_pages:619` (`git log -L 606,647`) has not changed since `79faa321f2`.
- `xsa-history.tsv`: `XSA-275` (`1a7ffe466cd0`) addressed earlier AMD flush checks; `XSA-537` is applied in `r43` (`memory.c:939`) but missing in `r44`.
- Tracker grep (`/srv/qubes-lab/tracker`): **Part 1 is a known duplicate of XSA-537 / `EXP-U60-01` / `EXP-U16-01`** (documented in `work/EXP-U68/covered-clean.md:24,32` and `work/EXP-U68/logs/source/xsa537.patch`). Part 2 (`iommu_map.c:533,619` ordering) has no tracker issue (`EXP-U68/covered-clean.md:52` checked the normal `old.pr == 1` case).

### Comparison with r43
`r43` has the exact same `amd_iommu_flush_iotlb_pages()` (`iommu_map.c:620-661`), but `r43/xen/common/memory.c:939-940` has `0511-xsa537.patch` applied (`iommu_iotlb_flush_all(d, IOMMU_FLUSHF_added | IOMMU_FLUSHF_modified)`), closing Part 1 in `r43`.

### Variants
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_flush_iotlb_pages -k 12`:
  - `xen/drivers/passthrough/vtd/iommu.c:iommu_flush_iotlb` (rank 2, lines `726-780`): checks `flush_flags & IOMMU_FLUSHF_all` first (line 736) before checking `IOMMU_FLUSHF_modified` (line 771), so VT-d does not have the line 619 ordering issue; VT-d was equally affected by XSA-537 when `iommu_use_hap_pt(d)` is false (e.g. `iommu=no-sharept`).
  - `iommu_iotlb_flush` / `iommu_iotlb_flush_all` (`iommu.c:478-530`), `amd_iommu_flush_pages` / `_amd_iommu_flush_pages` (`iommu_cmd.c:330-365`): verified `order == 0` sets `sflag = 0, pde = 0`.
- `xenidx.py query --tree r44 "skip IOMMU IOTLB flush when modified flag is absent even if flush all is set" -k 10`:
  - Checked `iommu_iotlb_flush_all`, `iommu_iotlb_flush`, `vtd/iommu.c:iommu_flush_iotlb`, `vtd_flush_iotlb_reg`, `iommu_flush_iotlb_psi`: only `amd_iommu_flush_iotlb_pages:619` returns early on `!(flush_flags & IOMMU_FLUSHF_modified)` before checking `IOMMU_FLUSHF_all`.

### Optional features / Qubes defaults
- AMD-Vi non-shared page tables (`clear_iommu_hap_pt_share()`, `iommu_init.c:1474`): always on for AMD passthrough domains; guest cannot change it.
- HVM driver domains (`sys-net`, `sys-usb`): Qubes default; guest cannot change it.

### Ratings
- `defect: high` — Unpatched XSA-537 in `r44` leaves stale AMD-Vi PDEs pointing to freed page tables (hardware UAF); standalone `iommu_map.c:533,619` ordering defect is `low`.
- `trigger under Qubes defaults: high` — Directly triggerable on `r44` (`4.22.0-1`) from `sys-net`/`sys-usb` via `XENMEM_add_to_physmap` (already fixed in `r43` `4.19.6-9`; once `0511-xsa537.patch` is applied to `r44`, residual trigger rating for line 619 is `low`).

---

## LEAD X44-0157-05 | xen/drivers/passthrough/amd/iommu_map.c:452 | `amd_iommu_map_page()` coalescing loop ignores `hd->platform_ops->page_sizes`

### Path from attacker to the line
1. An HVM driver domain (`sys-net` or `sys-usb`) or its stub domain maps 512 contiguous 4KB pages aligned to a 2MB boundary (e.g. via `XENMEM_populate_physmap` or `XENMEM_add_to_physmap` -> `p2m_pt_set_entry()` -> `iommu_legacy_map()` -> `iommu_map()` -> `amd_iommu_map_page()` at `xen/drivers/passthrough/amd/iommu_map.c:399-483`).

### What the attacker controls and what goes wrong
In `amd_iommu_map_page()` (`xen/drivers/passthrough/amd/iommu_map.c:448-469`):
```c
    /* Install mapping */
    old = set_iommu_pte_present(pt_mfn, dfn_x(dfn), mfn_x(mfn), level,
                                flags & IOMMUF_writable,
                                flags & IOMMUF_readable, &contig);

    while ( unlikely(contig) && ++level < hd->arch.amd.paging_mode )
    {
        struct page_info *pg = mfn_to_page(_mfn(pt_mfn));
        unsigned long next_mfn;

        if ( iommu_pde_from_dfn(d, dfn_x(dfn), level, &pt_mfn, flush_flags,
                                false) )
            BUG();
        BUG_ON(!pt_mfn);

        next_mfn = mfn_x(mfn) & (~0UL << (PTE_PER_TABLE_SHIFT * (level - 1)));
        set_iommu_pte_present(pt_mfn, dfn_x(dfn), next_mfn, level,
                              flags & IOMMUF_writable,
                              flags & IOMMUF_readable, &contig);
        *flush_flags |= IOMMU_FLUSHF_modified | IOMMU_FLUSHF_all;
        iommu_queue_free_pgtable(hd, pg);
        perfc_incr(iommu_pt_coalesces);
    }
```
Consequences:
- **Bypasses `iommu=no-superpages` (`shown`)**: When `iommu=no-superpages` (`iommu_superpages = false`, `xen/drivers/passthrough/x86/iommu.c:132-133`) restricts `iommu_ops.page_sizes` to `PAGE_SIZE_4K`, `amd_iommu_map_page:452` still coalesces contiguous L1 tables into 2MB L2 superpages and L2 tables into 1GB L3 superpages because it never checks `hd->platform_ops->page_sizes` (unlike VT-d `vtd/iommu.c:2150-2152`).
- **Coalesces beyond `page_sizes` (`PAGE_SIZE_1G`) on 5/6-level IOMMU (`shown`)**: If `hd->arch.amd.paging_mode >= 5` (e.g. `domain_max_paddr_bits > 48` or `amd_iommu_min_paging_mode >= 5`), `++level < hd->arch.amd.paging_mode` permits coalescing to `level = 4` (512GB leaf) or `level = 5` (256TB leaf), even though `amd_iommu_ops.page_sizes` is `PAGE_SIZE_4K | PAGE_SIZE_2M | PAGE_SIZE_1G` (`pci_amd_iommu.c:767`).

### Preconditions under Qubes defaults
- `iommu_superpages` defaults to `true` (`xen/drivers/passthrough/x86/iommu.c:36`, not overridden in `qubes-anaconda/qubesos.conf:56`), so 2MB/1GB superpages are already allowed under Qubes defaults.
- Coalescing to `level = 4` (512GB) requires both `hd->arch.amd.paging_mode >= 5` and 512GB of physically contiguous RAM assigned to a single passthrough qube.

### Decisive observation for a lab test
Boot Xen on AMD-Vi with `iommu=no-superpages` (`iommu_ops.page_sizes == PAGE_SIZE_4K`); map 512 contiguous 2MB-aligned 4KB pages in a passthrough domain and dump IOMMU page tables (`xl debug-keys o`); observe an L2 leaf superpage (`next_level == 0`) installed despite `iommu=no-superpages`.

### Duplicate search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `git log -L 450,483:xen/drivers/passthrough/amd/iommu_map.c` shows line 452 was introduced in `0f91f75eb7` and remains unfixed at `HEAD`.
- `xsa-history.tsv`: no XSA covers this.
- Tracker grep (`/srv/qubes-lab/tracker`): zero matches.

### Comparison with r43
`r43` (`xen/drivers/passthrough/amd/iommu_map.c:466`) has the exact same code.

### Variants
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_map_page -k 12`:
  - `xen/drivers/passthrough/vtd/iommu.c:intel_iommu_map_page` (rank 2, lines `2147-2152`): explicitly checks `hd->platform_ops->page_sizes & (1UL << level_to_offset_bits(level + 1))`, so VT-d is not affected.
- `xenidx.py query --tree r44 "coalesce contiguous IOMMU page tables into superpage checking supported page_sizes" -k 10`:
  - Checked `intel_iommu_map_page` (has the check), `vtd_ept_page_compatible` (`vtd/iommu.c:2302`, checks `iommu_superpages`), `quirk_iommu_caps` (`vtd/quirks.c:616`): only `amd_iommu_map_page:452` omits the `page_sizes` check.

### Optional features / Qubes defaults
- `iommu_superpages` (`xen/drivers/passthrough/x86/iommu.c:36`): defaults to `true`; guest cannot change it.
- `hd->arch.amd.paging_mode` (`pci_amd_iommu.c:371-381`): 4 on 48-bit physical-address AMD hosts; guest cannot change it.

### Ratings
- `defect: medium` — Clear missing check against `hd->platform_ops->page_sizes` breaking `iommu=no-superpages` on AMD-Vi (and exceeding `page_sizes` at `paging_mode >= 5`).
- `trigger under Qubes defaults: low` — `iommu=superpages` is enabled by default in Qubes OS and no security boundary breaks on standard AMD hardware with superpages enabled.

---

## LEAD X44-0157-06 | xen/drivers/passthrough/amd/iommu_map.c:853 | `amd_iommu_quarantine_init()` IVMD unity mapping is silently skipped by `d == dom_io` check at line 655 (CVE-2022-26361 / XSA-400 regression)

### Path from attacker to the line
- Dom0-only PCI management path (noted per brief rule for clear dom0 bugs; indirectly triggered whenever an HVM driver domain `sys-net`/`sys-usb` shuts down, reboots, or crashes and dom0 deassigns and quarantines its passthrough PCI device):
  1. Dom0 toolstack invokes `XEN_DOMCTL_assign_device` -> `assign_device()` (`xen/drivers/passthrough/pci.c:1626`) or `XEN_DOMCTL_deassign_device` / `XEN_DOMCTL_destroydomain` -> `pci_release_devices()` -> `deassign_device()` (`pci.c:913`).
  2. Both call `iommu_quarantine_dev_init()` (`xen/drivers/passthrough/iommu.c:532-541`) -> `amd_iommu_quarantine_init(pdev, scratch_page)` (`xen/drivers/passthrough/amd/iommu_map.c:823-880`).
  3. `amd_iommu_quarantine_init()` calls `amd_iommu_reserve_domain_unity_map(dom_io, ivrs_mappings[req_id].unity_map, 0)` at `iommu_map.c:853`.

### What the attacker controls and what goes wrong
In `amd_iommu_quarantine_init()` (`xen/drivers/passthrough/amd/iommu_map.c:846-872`):
```c
    pdev->arch.amd.root_table = iommu_alloc_pgtable(hd, 0);
    if ( !pdev->arch.amd.root_table )
        return -ENOMEM;

    /* Transiently install the root into DomIO, for iommu_identity_mapping(). */
    hd->arch.amd.root_table = pdev->arch.amd.root_table;

    rc = amd_iommu_reserve_domain_unity_map(dom_io,
                                            ivrs_mappings[req_id].unity_map,
                                            0);

    iommu_identity_map_teardown(dom_io);
    hd->arch.amd.root_table = NULL;

    if ( rc )
        AMD_IOMMU_WARN("%pp: quarantine unity mapping failed\n", &pdev->sbdf);
    else if ( scratch_page )
    {
        union amd_iommu_pte *root;
        struct page_info *pgs[IOMMU_MAX_PT_LEVELS] = {};

        root = __map_domain_page(pdev->arch.amd.root_table);
        rc = fill_qpt(root, level - 1, pgs);
        unmap_domain_page(root);

        pdev->arch.leaf_mfn = page_to_mfn(pgs[0]);
    }
```
However, `amd_iommu_reserve_domain_unity_map()` (`xen/drivers/passthrough/amd/iommu_map.c:649-657`) immediately returns `0` whenever `d == dom_io`:
```c
int amd_iommu_reserve_domain_unity_map(struct domain *d,
                                       const struct ivrs_unity_map *map,
                                       unsigned int flag)
{
    int rc;

    if ( d == dom_io )
        return 0;
```
Commit `899272539cbe` (XSA-378, Aug 2021) added `if ( d == dom_io ) return 0;` to skip unity mapping during `amd_iommu_assign_device(dom_io, ...)`. Commit `14dd241aad` (CVE-2022-26361 / XSA-400, Apr 2022) later added per-device quarantine page tables to keep ACPI IVMD unity regions mapped during quarantine, calling `amd_iommu_reserve_domain_unity_map(dom_io, ...)` at line 853, which was already an unconditional no-op for `dom_io` (verified that `set_identity_p2m_entry(dom_io, ...)` at `xen/arch/x86/mm/physmap.c:67-76` would otherwise map the pages into `hd->arch.amd.root_table` via `iommu_legacy_map()`).

Consequences:
- **Complete nullification of CVE-2022-26361 (XSA-400) on AMD-Vi (`shown`)**: Under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`scratch_page == false`), `pdev->arch.amd.root_table` is installed as an empty page table with zero IVMD unity mappings, disconnecting devices with ACPI IVMD regions from their firmware-required unity mappings whenever quarantined (triggering `IO_PAGE_FAULT` or device/firmware lockup/corruption on ongoing BIOS/platform DMA).
- **IVMD addresses redirected to scratch page under `iommu=quarantine=scratch-page` (`shown`)**: Because `amd_iommu_reserve_domain_unity_map(dom_io, ...)` leaves all PTEs non-present (`!pte->pr`), `fill_qpt()` (`iommu_map.c:781,809`) fills the IVMD address slots with the quarantine scratch page instead of preserving unity mappings.

### Preconditions under Qubes defaults
- Dom0-only path (no untrusted guest hypercall reaches `amd_iommu_quarantine_init()`; a driver domain crashing/shutting down causes dom0 to deassign and quarantine its PCI device).
- Host uses AMD-Vi with a passed-through PCI device that has an ACPI IVMD unity mapping (`ivrs_mappings[req_id].unity_map != NULL`), under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`r44/xen/.config`) or `iommu=quarantine=scratch-page`.

### Decisive observation for a lab test
On an AMD-Vi host (or QEMU with an IVMD entry) with a PCI device that has an IVMD unity map, assign and deassign the device so `amd_iommu_quarantine_init()` runs; inspect `pdev->arch.amd.root_table` (or check `pdev->arch.pgtables_list` count): in basic quarantine mode `pgtables_list` contains only the single zeroed root table page and zero IVMD PTEs are installed, whereas VT-d `intel_iommu_quarantine_init()` (`vtd/iommu.c:3199`) installs full identity page tables for RMRRs.

### Duplicate search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `git log -L 649,672` and `git log -L 823,880` confirm line 655 (`899272539cbe`) and line 853 (`14dd241aad`) are unchanged and unfixed at `HEAD`.
- `xsa-history.tsv`: `XSA-378` introduced line 655; `XSA-400` (`14dd241aad`, CVE-2022-26361) introduced line 853; `XSA-445` (`fe1e4668b373`) touched `amd_iommu_quarantine_init()` and explicitly assumed IVMD regions were mapped ("Note that IVMD regions are not affected by this issue, as those areas are mapped...").
- Tracker grep (`/srv/qubes-lab/tracker`): zero matches for `amd_iommu_reserve_domain_unity_map` skipping `dom_io` in `amd_iommu_quarantine_init`.

### Comparison with r43
`r43` (`xen/drivers/passthrough/amd/iommu_map.c:669` and `:867`) has the exact same code.

### Variants
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_quarantine_init -k 12` and `similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_reserve_domain_unity_map -k 10`:
  - `xen/drivers/passthrough/vtd/iommu.c:intel_iommu_quarantine_init` (rank 2, line `3199`): calls `iommu_identity_mapping(dom_io, ...)` directly without a `d == dom_io` short-circuit, so Intel VT-d is **not** affected by this bug.
  - `amd_iommu_reserve_domain_unity_unmap` (`iommu_map.c:679`): also checks `if ( d == dom_io ) return 0;`, which is intentional because `amd_iommu_quarantine_init:857` calls `iommu_identity_map_teardown(dom_io)` directly.
- `xenidx.py query --tree r44 "quarantine page table init clear_domain_page leaf_mfn unity map dom_io" -k 10`: confirmed only AMD-Vi routes `dom_io` quarantine unity mapping through `amd_iommu_reserve_domain_unity_map()`.

### Optional features / Qubes defaults
- `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`r44/xen/.config`): Qubes default (`iommu_quarantine == IOMMU_quarantine_basic`, `scratch_page == false`); guest cannot change it.
- ACPI IVMD unity map on a passthrough PCI device: platform firmware dependent; guest cannot change it.

### Ratings
- `defect: high` — Unconditional `if ( d == dom_io ) return 0;` completely disables the AMD-Vi CVE-2022-26361 (XSA-400) quarantine unity-mapping fix.
- `trigger under Qubes defaults: medium` — Dom0-only path (not directly callable by a guest hypercall), but automatically hit on any AMD Qubes host that assigns/quarantines a PCI device with an ACPI IVMD region.

---

## LEAD X44-0157-07 | xen/drivers/passthrough/amd/iommu_map.c:842 | `amd_iommu_quarantine_init()` clears uninitialized `leaf_mfn` (MFN 0) on re-quarantine when `scratch_page=false` and `unity_map!=NULL` (duplicate of `EXP-U39-06`)

### Path from attacker to the line
- Dom0-only PCI assign/deassign path (triggered on the first assign + deassign cycle, e.g. when `sys-net` or `sys-usb` starts and then shuts down/crashes/restarts):
  1. Dom0 assigns PCI device with an IVMD `unity_map` -> `assign_device()` (`xen/drivers/passthrough/pci.c:1626`) -> `iommu_quarantine_dev_init()` (`iommu.c:539`) -> `amd_iommu_quarantine_init(pdev, false)` (`xen/drivers/passthrough/amd/iommu_map.c:823-880`), allocating `pdev->arch.amd.root_table` while leaving `pdev->arch.leaf_mfn == _mfn(0)` (zero-initialized by `xzalloc` in `alloc_pdev()` at `pci.c:328`; `arch_pci_init_pdev()` at `x86/iommu.c:532-535` sets only `pseudo_domid`).
  2. Dom0 later deassigns the PCI device -> `deassign_device()` (`pci.c:913`) -> `iommu_quarantine_dev_init()` -> `amd_iommu_quarantine_init(pdev, false)` enters line 840 (`if ( pdev->arch.amd.root_table )`) and executes line 842.

### What the attacker controls and what goes wrong
In `amd_iommu_quarantine_init()` (`xen/drivers/passthrough/amd/iommu_map.c:835-845`):
```c
    if ( !scratch_page && !ivrs_mappings[req_id].unity_map )
        return 0;

    ASSERT(pdev->arch.pseudo_domid != DOMID_INVALID);

    if ( pdev->arch.amd.root_table )
    {
        clear_domain_page(pdev->arch.leaf_mfn);
        return 0;
    }
```
Consequences:
- **Corrupts host physical page 0 (`shown`, duplicate of `EXP-U39-06`)**: Because `scratch_page` is `false`, line 862 (`else if ( scratch_page )`) never ran and `pdev->arch.leaf_mfn` remained `_mfn(0)`. Line 842 omits an `if ( scratch_page )` check and calls `clear_domain_page(_mfn(0))` (`xen/common/memory.c:2037-2043`), zeroing host physical address `0x00000000..0x00000fff` (real-mode IVT / low BIOS memory).

### Preconditions under Qubes defaults
- Dom0-only PCI assign + deassign cycle (not directly guest-callable, though a driver domain shutting down or crashing causes dom0 to deassign its PCI device).
- Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`scratch_page == false`, `r44/xen/.config`) on a host with an IVMD unity map on a passthrough PCI device.

### Decisive observation for a lab test
Read host physical memory at `0x0` before and after assigning and then deassigning a PCI device with an IVMD unity map under `CONFIG_IOMMU_QUARANTINE_BASIC=y`; observe `0x00000000..0x00000fff` overwritten with zeroes on the second `amd_iommu_quarantine_init()` call (already live-reproduced for VT-d in `EXP-U39/finding-06/report.md`).

### Duplicate search
- Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `git log -L 823,880` confirms line 842 (`14dd241aad`) is unchanged and unfixed at `HEAD`.
- `xsa-history.tsv`: `XSA-445` (`fe1e4668b373`) touched `amd_iommu_quarantine_init()` without fixing line 842.
- Tracker grep (`/srv/qubes-lab/tracker` and `aws:/srv/qubes-lab/runs/completion-20261212/EXP-U39/finding-06/report.md`): **known duplicate of `EXP-U39-06` (C7)**, which covers both `intel_iommu_quarantine_init()` and `amd_iommu_quarantine_init()`.

### Comparison with r43
`r43` (`xen/drivers/passthrough/amd/iommu_map.c:856`) has the exact same code.

### Variants
- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_quarantine_init -k 12`:
  - `xen/drivers/passthrough/vtd/iommu.c:intel_iommu_quarantine_init` (rank 2, lines `3171-3175`): **exact same defect** (`clear_domain_page(pdev->arch.leaf_mfn)` without checking `scratch_page`, covered by `EXP-U39-06`).
- `xenidx.py query --tree r44 "quarantine page table init clear_domain_page leaf_mfn unity map dom_io" -k 10`:
  - Confirmed `amd_iommu_quarantine_init:842` and `intel_iommu_quarantine_init:3173` are the only two callers of `clear_domain_page(pdev->arch.leaf_mfn)`.

### Optional features / Qubes defaults
- `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`r44/xen/.config`): Qubes default (`scratch_page == false`); guest cannot change it.
- ACPI IVMD unity map on a passthrough PCI device: platform firmware dependent; guest cannot change it.

### Ratings
- `defect: high` — Unconditionally zeroes host physical page 0 (`0x00000000..0x00000fff`) on re-quarantine.
- `trigger under Qubes defaults: medium` — Dom0-only path (not directly guest-hypercall-triggered), hit automatically on normal assign/deassign cycles of a passthrough device with an IVMD region under Qubes defaults (already tracked as `EXP-U39-06`).
