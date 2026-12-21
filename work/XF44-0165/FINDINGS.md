# Findings — X44-0165 (`xen/drivers/passthrough/vtd/iommu.c:1486-2950`)

## LEAD X44-0165-03 | xen/drivers/passthrough/vtd/iommu.c:2184 | `intel_iommu_map_page()` and `intel_iommu_unmap_page()` call `queue_free_pt()` after releasing `mapping_lock`, racing with `iommu_free_pgtables()`

- **Call path:**
  - Attacker (compromised PV64 stub domain of an HVM driver domain `d`, e.g., `sys-net`/`sys-usb`) invokes hypercall `do_memory_op(XENMEM_populate_physmap)` (`xen/common/memory.c:1563`) with `domid = d->domain_id` (`rcu_lock_domain_by_any_id` at `1574`, allowed by `xsm_memory_adjust_reservation(XSM_TARGET)` in `xen/include/xsm/dummy.h:243`) and `extent_order = 9` (`<= CONFIG_DOMU_MAX_ORDER = 9`, `xen/arch/x86/include/asm/config.h:18`) -> `populate_physmap()` (`xen/common/memory.c:409`) -> `guest_physmap_add_page()` (`xen/arch/x86/mm/physmap.c:18`) -> `p2m_add_page()` -> `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:984`) -> `iommu_legacy_map()` (`xen/drivers/passthrough/iommu.c:384`) -> `iommu_map()` (`352`, `mapping_order()` returns 9) -> `intel_iommu_map_page()` (`xen/drivers/passthrough/vtd/iommu.c:2072`).
  - Analogous unmap path via `ept_set_entry()` (`p2m-ept.c:985`) / `iommu_map()` rollback (`iommu.c:364`) -> `iommu_unmap()` (`424`) -> `intel_iommu_unmap_page()` (`vtd/iommu.c:2191`).
  - Concurrent teardown on another pCPU: `do_domctl(XEN_DOMCTL_destroydomain)` -> `domain_kill(d)` (`xen/common/domain.c:1307`) -> `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2489`) -> `iommu_free_pgtables(d)` (`xen/drivers/passthrough/x86/iommu.c:592`).
- **Attacker control and defect:**
  - The stub domain controls `gpfn` (2 MB-aligned region already populated with 4 KB entries so `old` is a present non-superpage L2 PTE), `extent_order = 9`, and the timing of `xen-pcifront` detach during `libxl__domain_destroy()`.
  - `intel_iommu_map_page()` (`2175-2186`) and `intel_iommu_unmap_page()` (`2259-2267`) release `hd->arch.mapping_lock` before calling `queue_free_pt()`:
    ```c
    /* intel_iommu_map_page (2175-2186) */
    spin_unlock(&hd->arch.mapping_lock);
    unmap_vtd_domain_page(page);
    ...
    if ( dma_pte_present(old) )
    {
        *flush_flags |= IOMMU_FLUSHF_modified;

        if ( IOMMUF_order(flags) && !dma_pte_superpage(old) )
            queue_free_pt(hd, maddr_to_mfn(dma_pte_addr(old)),
                          IOMMUF_order(flags) / LEVEL_STRIDE);
    }
    ```
    ```c
    /* intel_iommu_unmap_page (2259-2267) */
    spin_unlock(&hd->arch.mapping_lock);
    unmap_vtd_domain_page(page);
    *flush_flags |= IOMMU_FLUSHF_modified;

    if ( order && !dma_pte_superpage(old) )
        queue_free_pt(hd, maddr_to_mfn(dma_pte_addr(old)),
                      order / LEVEL_STRIDE);
    ```
  - `iommu_free_pgtables()` (`xen/drivers/passthrough/x86/iommu.c:602-613`) relies solely on `spin_barrier(&hd->arch.mapping_lock)` and then drains `hd->arch.pgtables.list` without `hd->arch.pgtables.lock`:
    ```c
    spin_barrier(&hd->arch.mapping_lock);
    iommu_vcall(hd->platform_ops, clear_root_pgtable, d);
    while ( (pg = page_list_remove_head(&hd->arch.pgtables.list)) )
        free_domheap_page(pg);
    ```
  - Meanwhile, `queue_free_pt()` (`vtd/iommu.c:782-797`) calls `iommu_queue_free_pgtable()` (`x86/iommu.c:711-717`), which calls `page_list_del(pg, &hd->arch.pgtables.list)` and queues `pg` onto `per_cpu(free_pgt_list, cpu)` for `free_domheap_page(pg)`. Additionally, `intel_iommu_unmap_page()` does not check `d->is_dying`.
  - Consequences:
    - `shown`: `iommu_free_pgtables()` passes `spin_barrier(&hd->arch.mapping_lock)` immediately after line `2175` / `2259`, so `page_list_remove_head(&hd->arch.pgtables.list)` (unlocked) races directly with `page_list_del(pg, &hd->arch.pgtables.list)` inside `queue_free_pt()` -> `iommu_queue_free_pgtable()`.
    - `shown`: When `iommu_free_pgtables()` removes and frees `pg` before `queue_free_pt()` runs, `iommu_queue_free_pgtable()` queues the already-freed `pg` to `free_pgt_tasklet`, resulting in a second `free_domheap_page(pg)` (double free in Xen's domheap allocator), and for `order == 18` (`level == 2`), `queue_free_pt()` maps and walks freed page contents via `map_domain_page(mfn)` (use-after-free).
    - `inferred`: Host crash (`BUG()`/list corruption in `page_list_*` or `free_domheap_page`) or Xen heap memory corruption if the freed page is reallocated before `free_queued_pgtables()` runs.
- **Preconditions under Qubes defaults:**
  - HVM qube `d` with PCI passthrough and a PV64 stub domain (`sys-net`, `sys-usb`). Under Qubes patch `0606-libxl-add-pcidevs-to-stubdomain-earlier.patch`, the stub domain holds PCI frontend entries; during `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1144-1159`), stubdom and target destruction run asynchronously, and `destroy_domid_pci_done()` (`1274`) does not pause the stubdom until its PCI destroy completes.
  - Non-shared IOMMU page tables (`!iommu_use_hap_pt(d)`) with 2 MB VT-d superpages enabled (`iommu_ops.page_sizes & PAGE_SIZE_2M`). On Intel VT-d, `vtd_setup()` (`2694-2695`) automatically disables `iommu_hap_pt_share` whenever any DRHD fails `vtd_ept_page_compatible()` (e.g., CPU has 1 GB EPT while a DRHD supports only 2 MB superpages), or when booted with `iommu=no-sharept`. Could not establish what fraction of Qubes Intel hardware disables `iommu_hap_pt_share` automatically. On AMD IOMMU (variant below), `iommu_hap_pt_share` is always disabled by default.
- **Decisive lab observation:**
  - With `!iommu_use_hap_pt(d)` and 2 MB IOMMU superpages active, run concurrent superpage P2M replacement on `d` (from its stub domain) while triggering `domain_kill(d)`; observe a Xen crash/ASSERT in `page_list_del()` / `page_list_remove_head()` or `free_domheap_page()` (double-free / bad page state) when `queue_free_pt()` executes after `iommu_free_pgtables()` begins draining `hd->arch.pgtables.list`. Moving `queue_free_pt()` inside `hd->arch.mapping_lock` (matching line `2171`/`2255`) eliminates the race.
- **Duplicate search:**
  - Newest upstream `119f9b8f47` (`/srv/qubes-lab/repos/xen`): unfixed; `git blame` attributes `2183-2186` to `2e70db30b3b` (2022-07-25) and `2259-2267` to `fbf8e40f3b4` (2022-07-25).
  - `xsa-history.tsv`: no XSA covers this race.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for this race (`EXP-U67-02`/`X44-0098-01` is a distinct `gnttab_release_mappings` vs `pci_release_devices` ordering issue).
- **r43 status:** Identical code in `r43` (`vtd/iommu.c:2198-2209` and `2282-2291`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/drivers/passthrough/vtd/iommu.c:intel_iommu_map_page` and `intel_iommu_unmap_page`, plus `query "freeing IOMMU page tables after releasing mapping_lock racing with teardown"`:
    - `xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_map_page` (`471-480`) and `amd_iommu_unmap_page` (`539-547`): **SAME DEFECT.** Both release `hd->arch.mapping_lock` before calling `queue_free_pt()`, and `amd_iommu_unmap_page` lacks a `d->is_dying` check; AMD IOMMU unconditionally clears `iommu_hap_pt_share` (`amd/iommu_init.c:1474`) and supports 2 MB/1 GB superpages (`pci_amd_iommu.c:767`), making this active by default on all AMD Qubes systems.
    - `xen/drivers/passthrough/x86/iommu.c:iommu_free_pgtables` (`592-619`): root consumer relying on `spin_barrier(&hd->arch.mapping_lock)` without `pgtables.lock`.
    - `xen/drivers/passthrough/amd/iommu_map.c:amd_iommu_quarantine_teardown` (`882-896`) and `vtd/iommu.c:quarantine_teardown` (`2052-2070`): clean (serialized by `pcidevs_lock`).
- **Optional features and Qubes defaults:**
  - `iommu_hap_pt_share`: Xen default `true` (`xen/drivers/passthrough/iommu.c:61`), auto-cleared by `vtd_setup()` (`2694-2695`) on EPT/VT-d superpage mismatch and unconditionally cleared on AMD (`amd/iommu_init.c:1474`); Qubes boot cmdline override: `unknown` (no `sharept` setting in `/srv/qubes-lab/repos/qubes-vmm-xen`); guest cannot change it.
  - `iommu_superpages`: Xen default `true`; guest cannot change it.
  - `CONFIG_DOMU_MAX_ORDER`: `9` (2 MB) in `xen/arch/x86/include/asm/config.h:18` (not overridden in Qubes `xen/.config`); guest cannot change it.
  - PV64 stub domain with `XSM_TARGET` and early PCI attach: Qubes default for HVM qubes (`0606-libxl-add-pcidevs-to-stubdomain-earlier.patch`); guest cannot change it.
- **Ratings:**
  - `defect: high` — Unambiguous lock-drop race causing unlocked linked-list corruption, double-free in Xen's domheap allocator, and (for order 18) use-after-free page walk in both VT-d and AMD IOMMU.
  - `trigger under Qubes defaults: medium` — Reachable from a compromised stub domain during HVM driver-domain teardown; on Intel VT-d requires `!iommu_use_hap_pt(d)` (hardware-dependent or `iommu=no-sharept`), whereas on the AMD IOMMU variant it applies unconditionally by default.

---

## LEAD X44-0165-01 | xen/drivers/passthrough/vtd/iommu.c:1786 | `domain_context_mapping()` overwrites `devfn` in `find_upstream_bridge()` before error rollback and `pci_vtd_quirk()` check

- **Call path:**
  - Dom0 `XEN_DOMCTL_assign_device` / `deassign_device` (`xen/drivers/passthrough/pci.c:1842,1872`), `PHYSDEVOP_manage_pci_add` (`xen/arch/x86/physdev.c:475`), or boot (`setup_hwdom_device`, `2415`) -> `reassign_device_ownership()` (`2779`) / `intel_iommu_add_device()` (`2350`) -> `domain_context_mapping()` (`1683`). Dom0-only (`XSM_PRIV`); no untrusted guest directly invokes it.
- **Attacker control and defect:**
  - No direct attacker control of arguments; triggered on dom0 management of a `DEV_TYPE_PCI` device behind a bridge.
  - At line `1786`, `find_upstream_bridge(seg, &bus, &devfn, &secbus)` overwrites both `bus` and `devfn` with the upstream bridge's bus and devfn (`pci.c:1155-1156`):
    ```c
    if ( (ret = find_upstream_bridge(seg, &bus, &devfn, &secbus)) < 1 )
    ...
    if ( ret )
    {
        if ( !prev_present )
            domain_context_unmap(domain, devfn, pdev);
        else if ( pdev->domain != domain ) /* Avoid infinite recursion. */
            domain_context_mapping(pdev->domain, devfn, pdev);
    }
    ...
    if ( !ret && devfn == pdev->devfn )
        pci_vtd_quirk(pdev);
    ```
  - Compare `domain_context_unmap()` (`1986-1988`), which explicitly saves `tmp_bus`/`tmp_devfn` to avoid corrupting `devfn`.
  - Consequences:
    - `shown`: On any failure after line `1786` (e.g., `-EOPNOTSUPP` at `1802` for RMRR reassignment, or bridge/secbus context-mapping failure at `1810`/`1826`), rollback passes `bridge_devfn` instead of the original `devfn` to `domain_context_unmap()` (`1833`) or `domain_context_mapping()` (`1835`), which combine it with `pdev->bus` — leaving `(pdev->bus, orig_devfn)` mapped to the failed target domain and unmapping/remapping an unrelated `(pdev->bus, bridge_devfn)` slot.
    - `shown`: On success (`!ret`), line `1847` compares `bridge_devfn == pdev->devfn`, silently skipping `pci_vtd_quirk(pdev)` whenever `bridge_devfn != pdev->devfn`.
    - `inferred`: Retained stale DMA mapping to the wrong domain after failed assignment of a legacy PCI device behind a bridge.
- **Preconditions under Qubes defaults:**
  - Legacy `DEV_TYPE_PCI` device behind a PCI/PCIe-to-PCI bridge with `bridge_devfn != pdev->devfn`, plus dom0 PCI add/assign/deassign failure (for rollback) or quirked PCI device (for `1847`).
- **Decisive lab observation:**
  - Trigger a post-`find_upstream_bridge` failure in `domain_context_mapping()` for a `DEV_TYPE_PCI` device whose `pdev->devfn != bridge_devfn` (e.g., RMRR reassignment hitting `-EOPNOTSUPP` at `1802`): inspect the VT-d context table and observe `(pdev->bus, orig_devfn)` remains mapped to `domain` while `(pdev->bus, bridge_devfn)` is touched instead.
- **Duplicate search:**
  - Newest upstream `119f9b8f47`: unfixed; `git blame` shows `1786` (`f3401d65d9f`), `1831-1836` (`8f41e481b48`, XSA-400), `1847` (`5786718fbaa`, XSA-59).
  - `xsa-history.tsv`: XSA-59 and XSA-400 introduced these lines; no subsequent fix.
  - Tracker grep: no matches.
- **r43 status:** Identical code in `r43` (`vtd/iommu.c:1807-1869`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/drivers/passthrough/vtd/iommu.c:domain_context_mapping` and `query "find_upstream_bridge modifies bus and devfn used later in rollback or quirk"`:
    - `vtd/iommu.c:domain_context_unmap` (`1986-1989`): clean (uses `tmp_bus`, `tmp_devfn`).
    - `vtd/intremap.c:set_msi_source_id` (`466-480`): clean (no rollback/comparison against `pdev->devfn` after call).
    - `vtd/iommu.c:intel_iommu_group_id` (`2946`): clean (returns bridge BDF intentionally).
- **Optional features and Qubes defaults:**
  - PCI passthrough of legacy `DEV_TYPE_PCI` behind a bridge: hardware-dependent (modern systems mostly use PCIe endpoints); guest cannot change it.
- **Ratings:**
  - `defect: high` — Clear variable-clobbering bug in rollback and quirk paths, directly contradicting `domain_context_unmap()`'s `tmp_devfn` pattern.
  - `trigger under Qubes defaults: low` — Dom0-only management path requiring legacy PCI behind a bridge and an assignment error.

---

## LEAD X44-0165-02 | xen/drivers/passthrough/vtd/iommu.c:2022 | `domain_context_unmap()` returns `drhd` unconditionally, silently dropping non-zero `ret` errors

- **Call path:**
  - Dom0 `PHYSDEVOP_manage_pci_remove` -> `intel_iommu_remove_device()` (`2383`), or dom0 `XEN_DOMCTL_assign_device`/`deassign_device`/teardown -> `reassign_device_ownership()` (`2794`), or rollback in `domain_context_mapping()` (`1833`) -> `domain_context_unmap()` (`1938`). Dom0-only (`XSM_PRIV`).
- **Attacker control and defect:**
  - No direct attacker input control.
  - In `domain_context_unmap()`, `ret` is assigned non-zero error codes at `1969`, `1982`, `1993`, `2005`, `2008`, and checked at `2018`, but line `2022` ignores `ret` and returns `drhd`:
    ```c
    if ( !ret && pdev->devfn == devfn &&
         !QUARANTINE_SKIP(domain, pdev->arch.vtd.pgd_maddr) )
        check_cleanup_domid_map(domain, pdev, iommu);

    return drhd;
    ```
  - Callers `intel_iommu_remove_device()` (`2383-2385`) and `reassign_device_ownership()` (`2794-2795`) test `IS_ERR(drhd)` expecting `ERR_PTR(ret)` on failure.
  - Consequences:
    - `shown`: Any error from `domain_context_unmap_one()` or `find_upstream_bridge()` (`-ENXIO` when `domain->is_dying`, `is_hardware_domain(domain)`, or `domain == dom_io`) is silently converted into a valid non-error `drhd` pointer.
    - `shown`: `intel_iommu_remove_device()` (`2384-2407`) proceeds to unmap RMRRs, call `quarantine_teardown()`, and free `pseudo_domid`, and `reassign_device_ownership()` (`2795-2815`) moves `pdev` to `target->pdev_list`, even though the VT-d context entry failed to unmap/flush.
- **Preconditions under Qubes defaults:**
  - Dom0 PCI removal or unmap-only quarantine reassignment (`QUARANTINE_SKIP` true) encountering a VT-d flush/unmap error or `-ENXIO` from `find_upstream_bridge()`.
- **Decisive lab observation:**
  - Inject a negative return from `domain_context_unmap_one()` during `intel_iommu_remove_device()`: observe `domain_context_unmap()` returning non-`IS_ERR(drhd)` and `intel_iommu_remove_device()` returning `0` after tearing down RMRR/quarantine state instead of propagating `PTR_ERR(drhd)`.
- **Duplicate search:**
  - Newest upstream `119f9b8f47`: unfixed; `git blame` attributes line `2022` to `97af062b89d` (2022-04-05, XSA-400 series), which changed the return type from `int` to `const struct acpi_drhd_unit *` without returning `ret ? ERR_PTR(ret) : drhd`.
  - `xsa-history.tsv`: regression introduced by XSA-400 series; no later fix.
  - Tracker grep: no matches.
- **r43 status:** Identical code in `r43` (`vtd/iommu.c:2045`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/drivers/passthrough/vtd/iommu.c:domain_context_unmap` and `query "function returns non-error pointer ignoring negative ret instead of ERR_PTR"`: checked `domain_context_unmap_one`, `domain_context_mapping`, `intel_iommu_remove_device`, `reassign_device_ownership` — all return `int` properly; defect is isolated to `domain_context_unmap()`.
- **Optional features and Qubes defaults:**
  - `CONFIG_IOMMU_QUARANTINE_BASIC=y` in Qubes `xen/.config` (so `reassign_device_ownership` uses `domain_context_mapping` unless `pgd_maddr == 0`; `intel_iommu_remove_device` always calls `domain_context_unmap`); guest cannot change it.
- **Ratings:**
  - `defect: high` — Clear return-value bug silently swallowing errors and defeating caller `IS_ERR()` checks.
  - `trigger under Qubes defaults: low` — Dom0-only path requiring a hardware flush error or bridge-lookup error during unmap.

---

## LEAD X44-0165-04 | xen/drivers/passthrough/vtd/iommu.c:2400 | `intel_iommu_remove_device()` tears down quarantine page tables and frees `pseudo_domid` on phantom functions before main `devfn` is unmapped

- **Call path:**
  - Dom0 `PHYSDEVOP_manage_pci_remove` / `pci_device_remove` (`xen/arch/x86/physdev.c`, `xsm_resource_unplug_pci(XSM_PRIV)`) -> `pci_remove_device()` (`pci.c:883`) -> `iommu_remove_device()` (`pci.c:1548-1567`) -> `intel_iommu_remove_device(phantom_devfn, pdev)` first, then `intel_iommu_remove_device(pdev->devfn, pdev)`.
- **Attacker control and defect:**
  - No untrusted input; dom0-only PCI hot-unplug/removal of a quarantined device with `pdev->phantom_stride != 0`.
  - Lines `2400-2407` run unconditionally regardless of whether `devfn == pdev->devfn`:
    ```c
    quarantine_teardown(pdev, drhd);

    if ( drhd )
    {
        iommu_free_domid(pdev->arch.pseudo_domid,
                         drhd->iommu->pseudo_domid_map);
        pdev->arch.pseudo_domid = DOMID_INVALID;
    }
    ```
  - Consequences:
    - `shown`: On the first phantom-function call from `iommu_remove_device()` (`pci.c:1555`), `quarantine_teardown(pdev, drhd)` frees `pdev`'s quarantine page tables and clears `pseudo_domid` from `iommu->domid_map` while `pdev->devfn` (and any further phantom functions) still have live VT-d context entries referencing that page table and DID.
    - `inferred`: Brief DMA use-after-free window if the device issues DMA from `pdev->devfn` between the phantom-function unmap and the final `pdev->devfn` unmap.
- **Preconditions under Qubes defaults:**
  - Dom0 PCI removal of a quarantined (`CONFIG_IOMMU_QUARANTINE_BASIC=y`) PCI device that has `phantom_stride != 0`.
- **Decisive lab observation:**
  - Remove a quarantined device with `phantom_stride != 0`: trace `quarantine_teardown()` and `domain_context_unmap_one()` and observe `iommu_free_pgtables(dom_io)` freeing `pdev->arch.vtd.pgd_maddr` before `domain_context_unmap_one()` clears the context entry for `pdev->devfn`.
- **Duplicate search:**
  - Newest upstream `119f9b8f47`: unfixed; `git blame` shows `14dd241aad8` and `97af062b89d` (2022-04-05, XSA-400 series).
  - `xsa-history.tsv`: introduced in XSA-400 series; no later fix.
  - Tracker grep: no matches.
- **r43 status:** Identical code in `r43` (`vtd/iommu.c:2423-2430`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/drivers/passthrough/vtd/iommu.c:intel_iommu_remove_device` and `query "remove PCI device tearing down quarantine or freeing pseudo_domid per devfn"`:
    - `xen/drivers/passthrough/amd/pci_amd_iommu.c:amd_iommu_remove_device` (`686-689`): **SAME DEFECT.** Calls `amd_iommu_quarantine_teardown(pdev)` and `iommu_free_domid()` unconditionally on phantom-function calls without checking `devfn == pdev->devfn`.
- **Optional features and Qubes defaults:**
  - `CONFIG_IOMMU_QUARANTINE_BASIC=y` in Qubes `xen/.config`; `phantom_stride` requires `pci-phantom=` Xen boot option (default off); guest cannot change it.
- **Ratings:**
  - `defect: medium` — Missing `devfn == pdev->devfn` guard tears down shared per-`pdev` quarantine state prematurely on phantom-function unmap.
  - `trigger under Qubes defaults: low` — Dom0-only removal requiring `pci-phantom=` boot option and a quarantined device.

---

## LEAD X44-0165-05 | xen/drivers/passthrough/vtd/iommu.c:2427 | `clear_fault_bits()` omits `* PRIMARY_FAULT_REG_LEN` in loop bound (duplicate of tracked/mailed RFC patch)

- **Call path:**
  - Boot (`vtd_setup()` -> `init_vtd_hw(false)` at `2484`; `intel_iommu_enable_eim()` at `intremap.c:789`) and S3 resume (`vtd_resume()` -> `init_vtd_hw(true)` at `2484`) -> `clear_fault_bits()` (`2418`). A passthrough driver domain can populate fault recording registers `1..N-1` before S3 suspend via DMA faults.
- **Attacker control and defect:**
  - Indirect: passthrough device DMA faults set `DMA_FRCD_F` in fault recording registers `1..N-1` prior to S3 suspend.
  - Line `2427` computes `end` by adding register count `cap_num_fault_regs(iommu->cap)` directly to byte offset `reg`, while advancing `reg` by `PRIMARY_FAULT_REG_LEN` (16 bytes):
    ```c
    unsigned int reg = cap_fault_reg_offset(iommu->cap);
    unsigned int end = reg + cap_num_fault_regs(iommu->cap);

    do {
       dmar_writel(iommu->reg, reg + 12, DMA_FRCD_F);
       reg += PRIMARY_FAULT_REG_LEN;
    } while ( reg < end );
    ```
  - Consequences:
    - `shown`: Only `ceil(N / 16)` registers are cleared (only register 0 for any VT-d unit with `N <= 16`).
    - `shown`: Pending fault bits in registers `1..N-1` remain set across `clear_fault_bits()`, leaving `DMA_FSTS_PPF` asserted after boot or S3 resume.
- **Preconditions under Qubes defaults:**
  - Intel VT-d unit with `cap_num_fault_regs > 1` and pending faults in registers `1..N-1` at boot or S3 resume.
- **Decisive lab observation:**
  - On a VT-d unit with `N >= 2` fault registers where `FRCD[1].F == 1` before `clear_fault_bits()`, observe `FRCD[1].F` and `DMAR_FSTS_REG.PPF` remain `1` after `clear_fault_bits()` returns.
- **Duplicate search:**
  - **DUPLICATE (already tracked and mailed):** Present in `/srv/qubes-lab/tracker/work/XK-e2e2/kits/xen-vtd-fault-regs-rmrr/0001-VT-d-clear_fault_bits-should-walk-all-fault-recordin.patch`, `work/H2-public-fixes/`, and `work/XEN-VTD-REPLY-20261214/`; already sent to `xen-devel` in Dec 2026 (`[RFC PATCH 1/2] VT-d: clear_fault_bits() should walk all fault recording registers`).
  - Newest upstream `119f9b8f47`: still unfixed (`Fixes: 80589800ae6`).
  - `xsa-history.tsv`: no XSA.
- **r43 status:** Identical code in `r43` (`vtd/iommu.c:2450`).
- **Variants (`xenidx.py`):**
  - `similar r44:xen/drivers/passthrough/vtd/iommu.c:clear_fault_bits` and `query "clear IOMMU fault recording registers loop stride bug"`:
    - `vtd/iommu.c:__do_iommu_page_fault` (`1050`, `1061`, `1065`, `1069`): clean (multiplies `fault_index * PRIMARY_FAULT_REG_LEN`).
    - `amd/iommu_init.c:iommu_reset_log` (`358-396`): clean (ring-buffer head reset, no register stride loop).
- **Optional features and Qubes defaults:**
  - Intel VT-d enabled by default on Intel Qubes hosts; S3 suspend/resume is host-driven; guest cannot change it.
- **Ratings:**
  - `defect: high` — Unambiguous unit-mismatch bug skipping fault recording registers `1..N-1`.
  - `trigger under Qubes defaults: low` — Boot/S3-resume only; already reported upstream (`xen-devel`).
