# Findings — X43-0047 (`xen/common/memory.c:1395-2007`, tree `r43`)

## LEAD X43-0047-01 | xen/common/memory.c:1641 | `XENMEM_remove_from_physmap` TOCTOU between `get_page_from_gfn()` and `guest_physmap_remove_page()` corrupts M2P and clobbers grant/PoD P2M entries in `r43`

- **Path from attacker to the line:**
  1. 64-bit HVM or PVH qube invokes `__HYPERVISOR_memory_op(XENMEM_remove_from_physmap, arg)` -> `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:33`) -> `do_memory_op()` (`xen/common/memory.c:1396`, `case XENMEM_remove_from_physmap:` at `1617-1654`). (32-bit HVM guests enter via `compat_memory_op()` at `xen/common/compat/memory.c:328-336, 481`; PV64 stub domains targeting an HVM qube enter `do_memory_op()` directly via `xen/include/hypercall-defs.c:243`.)
  2. `do_memory_op()` (`xen/common/memory.c:1632-1634`) verifies `paging_mode_translate(d)` and `xsm_remove_from_physmap(XSM_TARGET, curr_d, d)` (passes for any HVM/PVH qube on `DOMID_SELF`, or a PV stub domain on its HVM target).
  3. `do_memory_op()` (`xen/common/memory.c:1641`) calls `get_page_from_gfn(d, xrfp.gpfn, NULL, P2M_ALLOC)` (`xen/arch/x86/include/asm/p2m.h:562` -> `p2m_get_page_from_gfn()` at `xen/arch/x86/mm/p2m.c:366-404`), which takes `p2m_read_lock`, looks up `xrfp.gpfn -> mfn`, calls `get_page(page, d)`, and releases `p2m_read_lock` (`p2m.c:387`).
  4. `do_memory_op()` (`xen/common/memory.c:1644-1645`) then calls `guest_physmap_remove_page(d, _gfn(xrfp.gpfn), page_to_mfn(page), 0)` (`xen/arch/x86/mm/physmap.c:57-65`) -> `p2m_remove_page()` (`xen/arch/x86/mm/p2m.c:585-602`) -> `p2m_remove_entry()` (`xen/arch/x86/mm/p2m.c:523-582`) without holding any P2M lock across step 3 and step 4.

- **What the attacker controls and what goes wrong:**
  - The attacker controls `xrfp.gpfn` on vCPU 0 and concurrently issues `XENMEM_add_to_physmap` (`XENMAPSPACE_gmfn`, `XENMAPSPACE_grant_table`, or `XENMAPSPACE_shared_info`), `GNTTABOP_map_grant_ref` (`GNTMAP_host_map`), or (from a stub domain) `XENMEM_populate_physmap` (`XENMEMF_populate_on_demand`) targeting the same GFN on vCPU 1 in the unlocked window between `memory.c:1641` and `memory.c:1644`.
  - Quoted code in `r43`:
    ```c
    /* xen/common/memory.c:1641-1647 */
            page = get_page_from_gfn(d, xrfp.gpfn, NULL, P2M_ALLOC);
            if ( page )
            {
                rc = guest_physmap_remove_page(d, _gfn(xrfp.gpfn),
                                               page_to_mfn(page), 0);
                put_page(page);
            }
    ```
    ```c
    /* xen/arch/x86/mm/p2m.c:534-563 */
        for ( i = 0; i < (1UL << page_order); )
        {
            unsigned int cur_order;
            mfn_t mfn_return = p2m->get_entry(p2m, gfn_add(gfn, i), &t, &a, 0,
                                              &cur_order, NULL);

            if ( p2m_is_valid(t) &&
                 (!mfn_valid(mfn) || t == p2m_mmio_direct ||
                  !mfn_eq(mfn_add(mfn, i), mfn_return)) )
                return -EILSEQ;

            i += (1UL << cur_order) -
                 ((gfn_x(gfn) + i) & ((1UL << cur_order) - 1));
        }

        if ( mfn_valid(mfn) )
        {
            for ( i = 0; i < (1UL << page_order); i++ )
            {
                p2m->get_entry(p2m, gfn_add(gfn, i), &t, &a, 0, NULL, NULL);
                if ( !p2m_is_special(t) && !p2m_is_shared(t) )
                    set_gpfn_from_mfn(mfn_x(mfn) + i, INVALID_M2P_ENTRY);
            }
        }

        ioreq_request_mapcache_invalidate(p2m->domain);

        rc = p2m_set_entry(p2m, gfn, INVALID_MFN, page_order, p2m_invalid,
                           p2m->default_access);
    ```
  - Because `p2m_is_valid(t)` (`xen/arch/x86/include/asm/p2m.h:171`) expands to `P2M_RAM_TYPES | P2M_MMIO_TYPES`, it evaluates to **false** for `p2m_invalid`, `p2m_grant_map_rw`, `p2m_grant_map_ro`, `p2m_map_foreign`, and `p2m_populate_on_demand`. Consequently, when vCPU 1 changes the P2M entry at `G1` before vCPU 0 enters `p2m_remove_entry()`, the MFN/type consistency check at `p2m.c:540-543` is bypassed:
  - Consequences:
    1. `shown` **M2P invalidation of a live RAM page followed by `free_domheap_page()` while EPT/NPT and IOMMU mappings remain active (`XENMEM_exchange`):** vCPU 0 resolves `G1 -> M1` (`p2m_ram_rw`) at `memory.c:1641`. vCPU 1 calls `XENMEM_add_to_physmap(XENMAPSPACE_gmfn, idx=G1, gpfn=G2)`; `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2014-2104`) moves `M1` to `G2` (succeeding despite vCPU 0's extra page reference on `M1`), leaving `P2M[G1] = p2m_invalid`, `P2M[G2] = (M1, p2m_ram_rw)`, and `M2P[M1] = G2`. vCPU 0 enters `p2m_remove_entry(p2m, G1, M1, 0)`: `t` is `p2m_invalid`, so `p2m_is_valid(t)` is false (skips `-EILSEQ`), while `mfn_valid(M1)` and `!p2m_is_special(p2m_invalid) && !p2m_is_shared(p2m_invalid)` are true, executing `set_gpfn_from_mfn(mfn_x(M1), INVALID_M2P_ENTRY)` (`p2m.c:555`). Now `M1` remains mapped read/write at `G2` in `d`'s EPT/NPT and IOMMU while `M2P[M1] == INVALID_M2P_ENTRY`. When `d` subsequently calls `XENMEM_exchange` with `in = { G2 }`, `memory_exchange()` (`xen/common/memory.c:686-757`) steals `M1`, resolves `gfn = mfn_to_gfn(d, M1) == _gfn(INVALID_M2P_ENTRY)` (`memory.c:751`), passes `BUG_ON(SHARED_M2P(~0UL))` (`753`), gets `-EINVAL` from `guest_physmap_remove_page(d, _gfn(~0UL), M1, 0)` (`754`), calls `domain_crash(d)` (`755`, which only performs asynchronous `vcpu_pause_nosync()` at `xen/common/domain.c:1114` and leaves `d`'s EPT and IOMMU page tables intact until domain teardown), and then unconditionally calls `free_domheap_page(M1)` (`memory.c:756`). `M1` returns to Xen's global free pool while `P2M[G2] = (M1, p2m_ram_rw)` remains live in `d`'s IOMMU (for driver domains with passthrough devices such as `sys-net`/`sys-usb`, DMA retains access to freed host RAM until dom0 destroys the crashed domain) and in EPT for other running vCPUs until the asynchronous pause takes effect.
    2. `shown` **Live non-crashing Xen heap page UAF if `gnttab=max-ver:2` is enabled (non-default in Qubes):** Performing the same race on a grant v2 status frame (`XENMAPSPACE_grant_table`) clears `M2P[status_mfn]` to `INVALID_M2P_ENTRY` while `P2M[G2] = (status_mfn, p2m_ram_rw)` stays mapped. Calling `GNTTABOP_set_version(1)` enters `gnttab_unpopulate_status_frames()` (`xen/common/grant_table.c:1851-1908`), where `gnttab_get_frame_gfn()` returns `INVALID_GFN` (`mfn_to_gfn`), line `1864` skips P2M removal (`rc = 0`), `put_page_alloc_ref()` drops count to 0, and `free_xenheap_page()` frees the Xen heap page without crashing `d`, leaving `d` with live R/W EPT access to a freed Xen heap page.
    3. `shown` **Silently overwriting active `p2m_grant_map_rw`/`p2m_grant_map_ro` entries to `p2m_invalid`:** If vCPU 1 maps a grant (`GNTTABOP_map_grant_ref` with `GNTMAP_host_map` -> `p2m_add_page(..., p2m_grant_map_rw/ro)`) onto `G1` between `memory.c:1641` and `1644`, `p2m_remove_entry()` sees `p2m_is_valid(p2m_grant_map_rw) == false`, bypasses `-EILSEQ`, and overwrites the grant P2M entry with `p2m_invalid` behind `grant_table.c`'s back, causing subsequent `GNTTABOP_unmap_grant_ref` -> `replace_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:49-57`) to fail with `GNTST_general_error` (and leaving the maptrack entry pinned until `gnttab_release_mappings()` at domain teardown). Even in `r44` / upstream with commit `b04114ae2d`, `p2m_remove_entry()` checks `p2m_is_any_ram(t)` (which includes `P2M_GRANT_TYPES`), so a self-grant (`map_grant_ref` with `rd == ld`, allowed at `grant_table.c:1044-1135`) mapping the same `M1` onto `G1` still passes `!mfn_eq(M1, M1)` and wipes `p2m_grant_map_rw` to `p2m_invalid`.
    4. `shown` **Silently overwriting `p2m_populate_on_demand` entries without updating `p2m->pod.entry_count`:** If `G1` is changed to `p2m_populate_on_demand` between `memory.c:1641` and `1644` (reachable from a stubdom via `X43-0047-03`), `p2m_is_valid(p2m_populate_on_demand)` is false, so `p2m_remove_entry()` clears `M2P[M1]` and overwrites the PoD entry with `p2m_invalid` without decrementing `p2m->pod.entry_count`.

- **Preconditions under Qubes defaults:**
  - Consequence 1 and Consequence 3 require only a translated domain (`HVM` or `PVH`) with at least 2 vCPUs (the Qubes default for AppVMs and driver domains `sys-net`/`sys-usb`), default dummy XSM (`# CONFIG_XSM is not set`), and Qubes OS 4.3.2's `r43` Xen (`4.19.6-9`). For persistent post-crash DMA access to the freed page in Consequence 1, the attacker is a driver domain with a passed-through PCI device (`sys-net`, `sys-usb`); for the transient EPT UAF window before `vcpu_pause_nosync()` completes, any 2-vCPU PVH/HVM AppVM suffices.
  - Consequence 2 additionally requires `gnttab=max-ver:2` on the host Xen command line (off by default in Qubes).
  - Could not establish statically: exact timing reliability of winning the unlocked window between `memory.c:1641` and `1644` on bare metal (standard tight-loop multi-vCPU race, no sleeping inside the window), and how quickly dom0/libvirt tears down a crashed driver domain's IOMMU after `domain_crash(d)` in Qubes 4.3.2.

- **Decisive observation for a lab test:**
  - On Qubes OS 4.3.2 (`r43`), run concurrent `XENMEM_remove_from_physmap(G1)` and `XENMEM_add_to_physmap(XENMAPSPACE_gmfn, G1 -> G2)` in a 2-vCPU HVM/PVH test qube and observe `XENMEM_remove_from_physmap` returning `0` after `M1` moved to `G2`, followed by a subsequent `XENMEM_add_to_physmap(XENMAPSPACE_gmfn, G2 -> G3)` failing with `-EXDEV` (proving `M2P[M1] == INVALID_M2P_ENTRY` while `P2M[G2] == M1`), and a `XENMEM_exchange` on `G2` triggering `domain_crash` and freeing `M1` while `P2M[G2]` still maps `M1`. On `r44` (with `b04114ae2d`), verify that the `XENMEM_add_to_physmap` race returns `-EILSEQ` while a self-grant race with the same `M1` still wipes `p2m_grant_map_rw` and makes `GNTTABOP_unmap_grant_ref` fail with `GNTST_general_error`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, Xen 4.23-unstable):
    - `git log -L` on `XENMEM_remove_from_physmap` (`xen/common/memory.c:1751-1787`): last touched by `f3694f3acb` (*"memory: restrict XENMEM_remove_from_physmap to translated guests"*); the unlocked `get_page_from_gfn()` + `guest_physmap_remove_page()` sequence is **still present unchanged** at upstream `HEAD`.
    - `git log -L` on `p2m_remove_entry()` (`xen/arch/x86/mm/p2m.c:538-580`): upstream commit `b04114ae2da0cae0a3e13324ecad21e1327bf260` (*"x86/P2M: correct old entry checking in p2m_remove_entry()"*, 11 Mar 2025, first in `4.21.0-rc1`) replaced `p2m_is_valid(t)` with `p2m_is_any_ram(t) || p2m_is_broken(t) ? ... : !p2m_is_hole(t) || !mfn_eq(mfn, INVALID_MFN)`. That commit was **not issued as an XSA** and was **never backported to Xen 4.19 / `r43` (Qubes OS 4.3.2)**.
  - `xsa-history.tsv`: `XSA-378` (`753cb68e6530`) touched `p2m_remove_entry()` (`p2m.c:541`) to guard `p2m_mmio_direct` but left `p2m_is_valid(t)` broken for `p2m_invalid`, grant, foreign, and PoD types.
  - Tracker `/srv/qubes-lab/tracker`, `docs/submissions.md`, and `JUDGE-QUEUE`: zero hits for this `XENMEM_remove_from_physmap` TOCTOU or the unbackported `b04114ae2d` M2P/UAF bug. (Note: `X44-0116-02` in `XV-011`/`XV-013` found a different `p2m_remove_entry()` M2P-wiping path via `altp2m.c:543`, which requires `altp2m` — off by default in Qubes — whereas `X43-0047-01` requires no `altp2m` and works on every default 2-vCPU PVH/HVM qube on Qubes 4.3.2.)

- **Comparison with `r44`:**
  - `r44` (`xen/common/memory.c:1771-1808`) has the **exact same unlocked `XENMEM_remove_from_physmap` code**.
  - However, `r44` (`xen/arch/x86/mm/p2m.c:555-558`) includes commit `b04114ae2d`, which closes Consequences 1, 2, 4, and cross-domain grant clobbering (`p2m_invalid` with valid `mfn` returns `-EILSEQ`, `p2m_populate_on_demand` returns `-EILSEQ`, and cross-domain grants with `mfn_return != M1` return `-EILSEQ`). Because `b04114ae2d` still allows `p2m_is_any_ram(t)` (including `P2M_GRANT_TYPES`) when `mfn_return == mfn`, Consequence 3's same-MFN self-grant P2M clobber remains present in `r44` and upstream `HEAD`.

- **Variants checked:**
  - `xenidx.py similar r43:xen/common/memory.c:do_memory_op -k 15` and `xenidx.py query --tree r43 "get_page_from_gfn followed by guest_physmap_remove_page without p2m lock" -k 12`, plus `grep -rn guest_physmap_remove_page` across `r43/xen/`:
    - `guest_remove_page()` (`xen/common/memory.c:328, 421, 440`): holds `get_gfn_query()` across `guest_physmap_remove_page()` -> safe.
    - `gnttab_transfer()` (`xen/common/grant_table.c:2335-2355`): holds `get_gfn_unshare()` across `guest_physmap_remove_page()` -> safe.
    - `arch_domain_soft_reset()` (`xen/arch/x86/domain.c:1039`): holds `get_gfn_query()` across `guest_physmap_remove_page()` -> safe.
    - `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2059-2106`): holds `get_gfn_unshare()` across `p2m_remove_page()` -> safe.
    - `replace_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:49-64`): holds `get_gfn_query()` across `p2m_remove_page()` -> safe.
    - `do_memory_op:case XENMEM_remove_from_physmap` (`xen/common/memory.c:1641-1647`) is the **only** x86 caller invoking `guest_physmap_remove_page()` without holding the GFN/P2M lock across lookup and removal.

- **Optional features, modes, and parameters:**
  - `vcpus >= 2`: Qubes default is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`, `default=default_with_template("vcpus", 2, active=False)`). Guest cannot change it.
  - `virt_mode` (`PVH` / `HVM`, i.e., `paging_mode_translate(d)`): Qubes default is `PVH` for AppVMs and `HVM` for PCI driver domains (`sys-net`, `sys-usb`) and standalone HVMs (`qubes-core-admin/qubes/vm/qubesvm.py:840-848`). Guest cannot change it.
  - `XSM`: disabled by default (`# CONFIG_XSM is not set` in `r43/xen/.config`), using dummy policy (`xen/include/xsm/dummy.h`). Guest cannot change it.
  - `gnttab` max version (Consequence 2 only): `1` by default (`qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch`, `xen/common/grant_table.c:186` `#define GNTTAB_MAX_VERSION 1`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — clear unlocked TOCTOU in `XENMEM_remove_from_physmap` combined with missing `p2m_remove_entry()` type/hole checks in `r43` (missing upstream commit `b04114ae2d`), directly enabling M2P corruption of live mapped pages, `free_domheap_page()` while EPT/IOMMU mappings stay live, and clobbering of active grant/PoD P2M entries.
  - `trigger under Qubes defaults: high` — reachable from any default 2-vCPU PVH/HVM qube or PCI driver domain (`sys-net`/`sys-usb`) on Qubes OS 4.3.2 (`r43`) with zero non-default configuration (only Consequence 2's non-crashing xenheap UAF requires non-default `gnttab=max-ver:2`).

---

## LEAD X43-0047-02 | xen/common/memory.c:1838 | `XENMEM_reserved_device_memory_map` lacks any privilege/XSM check, leaking host IOMMU RMRR/IVRS physical memory map and PCI topology and enabling unprivileged AMD `pcidevs_lock` DoS

- **Path from attacker to the line:**
  1. Any 64-bit HVM or PVH qube: `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, arg)` -> `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:33`) -> `do_memory_op()` (`xen/common/memory.c:1396`, `case XENMEM_reserved_device_memory_map:` at `1838-1863`).
  2. Any PV64 stub domain or driver domain: `pv_hypercall` -> `do_memory_op()` (`xen/common/memory.c:1838-1863`).
  3. Any 32-bit HVM guest: `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:382-407`), which duplicates the exact same unchecked handler inline.
  4. `do_memory_op()` (`1853`) calls `iommu_get_reserved_device_memory(get_reserved_device_memory, &grdm)` (`xen/drivers/passthrough/iommu.c:677-689`), dispatching to `intel_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/vtd/dmar.c:1155-1181`) on Intel VT-d or `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:708-782`) on AMD-Vi.

- **What the attacker controls and what goes wrong:**
  - The attacker controls `grdm.map.flags` (`0` or `XENMEM_RDM_ALL`), `grdm.map.nr_entries`, `grdm.map.buffer`, and `grdm.map.dev.pci.{seg,bus,devfn}`.
  - Although `xen/include/public/memory.h:571-605` declares `XENMEM_reserved_device_memory_map` inside `#if defined(__XEN__) || defined(__XEN_TOOLS__)` as a toolstack-only hypercall (*"This hypercall enumerates those regions so the toolstack can avoid using them."*), and its only in-tree caller is `tools/libs/ctrl/xc_domain.c:797`, neither `do_memory_op()` nor `compat_memory_op()` nor `iommu_get_reserved_device_memory()` performs any `xsm_*` or `is_control_domain()` privilege check (no XSM hook even exists for it in `xen/include/xsm/` or `xen/xsm/flask/`). Compare `XENMEM_machine_memory_map` (`xen/arch/x86/mm.c:4849`, `xsm_machine_memory_map(XSM_PRIV)`), `XENMEM_claim_pages` (`memory.c:1680`, `xsm_claim_pages(XSM_PRIV, d)`), and `xsm_get_device_group` (`xen/include/xsm/dummy.h:390`, `XSM_PRIV`).
  - Quoted code in `r43`:
    ```c
    /* xen/common/memory.c:1837-1864 */
    #ifdef CONFIG_HAS_PASSTHROUGH
        case XENMEM_reserved_device_memory_map:
        {
            struct get_reserved_device_memory grdm;

            if ( unlikely(start_extent) )
                return -EINVAL;

            if ( copy_from_guest(&grdm.map, arg, 1) ||
                 !guest_handle_okay(grdm.map.buffer, grdm.map.nr_entries) )
                return -EFAULT;

            if ( grdm.map.flags & ~XENMEM_RDM_ALL )
                return -EINVAL;

            grdm.used_entries = 0;
            rc = iommu_get_reserved_device_memory(get_reserved_device_memory,
                                                  &grdm);

            if ( !rc && grdm.map.nr_entries < grdm.used_entries )
                rc = -ENOBUFS;
            grdm.map.nr_entries = grdm.used_entries;
            if ( __copy_to_guest(arg, &grdm.map, 1) )
                rc = -EFAULT;

            break;
        }
    #endif
    ```
    ```c
    /* xen/drivers/passthrough/amd/iommu_map.c:716-737 */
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
                    iommu = find_iommu_for_device(seg, bdf);
                if ( !iommu )
                    continue;
            }
    ```
  - Consequences:
    1. `shown` **Host physical memory map and PCI SBDF topology information leak (Intel VT-d and AMD-Vi):** Any unprivileged qube can pass `flags = XENMEM_RDM_ALL` to read all host ACPI DMAR RMRR physical address ranges (`start_pfn`, `nr_pages`) on Intel (`vtd/dmar.c:1162-1178`) or all IVRS Unity Map and IOMMU exclusion physical address ranges on AMD (`amd/iommu_map.c:754-775`). By calling with `flags = 0` and iterating `dev.pci.{seg,bus,devfn}` (even with `nr_entries = 0`, `buffer = NULL`, since `grdm.map.nr_entries` returns `grdm.used_entries`), an unprivileged qube can enumerate which host PCI SBDFs have reserved memory regions (e.g., integrated graphics, USB controllers, BMC/IPMI devices owned by dom0 or driver domains) and their exact host physical addresses.
    2. `shown` **Unprivileged non-preemptible CPU burn and global `pcidevs_lock` contention DoS on AMD-Vi hosts:** On AMD systems with IOMMU enabled, every single invocation of `XENMEM_reserved_device_memory_map` runs `amd_iommu_get_reserved_device_memory()` over `bdf = 0 .. ivrs_bdf_entries - 1` (up to 65,536 iterations) with **no preemption check** (`hypercall_preempt_check()`). For every `bdf` whose `ivrs_mappings[bdf].iommu` is NULL, it acquires and releases the global recursive spinlock `pcidevs_lock()` (`xen/drivers/passthrough/pci.c:53-64`) and linearly walks the entire segment-0 `pseg->alldevs_list` in `pci_get_pdev(NULL, sbdf)` (`pci.c:564-567`). Concurrent calls from multiple vCPUs of an unprivileged qube contend heavily on global `pcidevs_lock()` and consume unpreempted host PCPU time. (`inferred`: on AMD hosts with large `ivrs_bdf_entries`, many unmapped BDF gaps, and many PCI devices, sustained concurrent calls may starve dom0 PCI operations or induce severe host latency/soft-lockup.)
    3. `shown` **32-bit compat AMD-Vi bogus `{0, 0}` entry emission (variant in `xen/common/compat/memory.c:27-54, 382-407`):** `compat/memory.c`'s `get_reserved_device_memory()` omits `if ( !nr ) return 1;` (present in native `memory.c:1089-1090`), so on AMD-Vi `func(0, 0, sbdf.sbdf, ctxt)` (`amd/iommu_map.c:739`) writes spurious `{start_pfn=0, nr_pages=0}` entries and increments `used_entries` for every matched BDF.

- **Preconditions under Qubes defaults:**
  - Any unprivileged HVM, PVH, PV64 stub, or driver domain under Qubes defaults (`CONFIG_HAS_PASSTHROUGH=y`, IOMMU enabled by default on Qubes OS hardware, `# CONFIG_XSM is not set`).
  - Consequence 1 applies to both Intel VT-d and AMD-Vi hosts whenever firmware DMAR RMRR or IVRS IVMD/exclusion entries exist.
  - Consequence 2 applies specifically to AMD-Vi hosts (`amd_iommu_get_reserved_device_memory`); severity scales with `ivrs_bdf_entries`, the fraction of entries with `ivrs_mappings[bdf].iommu == NULL`, and the length of `pseg->alldevs_list` (cannot establish exact millisecond latency statically without measuring on an AMD Qubes host).

- **Decisive observation for a lab test:**
  - From an ordinary unprivileged PVH or HVM AppVM, invoke `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map)` with `flags = XENMEM_RDM_ALL` and `nr_entries = 0` (then with a buffer sized to the returned `nr_entries`), and verify that Xen returns `0` / `-ENOBUFS` with non-zero host RMRR/IVMD physical frame ranges (`start_pfn`, `nr_pages`) instead of `-EPERM`. On an AMD-Vi host, additionally measure single-call wall time and `pcidevs_lock` contention during repeated calls from an unprivileged qube.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, Xen 4.23-unstable): `git log -L` on `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1975-2001`) shows only two commits: `9568438113` (*"introduce XENMEM_reserved_device_memory_map"*) and `a66765eb06` (*"replace bogus -ENOSYS uses"*). **Unfixed at upstream `HEAD`.**
  - `xsa-history.tsv`: no XSA has ever touched `XENMEM_reserved_device_memory_map`.
  - Tracker `/srv/qubes-lab/tracker`, `docs/submissions.md`, and `JUDGE-QUEUE`: zero hits for `XENMEM_reserved_device_memory_map` or missing privilege check on `iommu_get_reserved_device_memory`.

- **Comparison with `r44`:**
  - `r44` (`xen/common/memory.c:1995-2021`, `xen/common/compat/memory.c`, and `xen/drivers/passthrough/amd/iommu_map.c:694-768`) has the **exact same code** with no privilege/XSM check and the same non-preemptible AMD `pcidevs_lock()` loop.

- **Variants checked:**
  - `xenidx.py similar r43:xen/common/memory.c:do_memory_op -k 15` and `xenidx.py query --tree r43 "memory hypercall returning IOMMU reserved device memory without XSM permission check" -k 12`:
    - `compat_memory_op()` (`xen/common/compat/memory.c:382-407`): **same missing privilege/XSM check** (plus missing `if ( !nr ) return 1;` in `compat/memory.c:27-54`).
    - `arch_memory_op()` (`xen/arch/x86/mm.c:4760-4984`): `XENMEM_machine_memory_map` (`4849`) properly checks `xsm_machine_memory_map(XSM_PRIV)`; `XENMEM_set_pod_target`/`get_pod_target` (`4941, 4950`) properly check `XSM_PRIV`; `XENMEM_set_memory_map` (`4782`) checks `xsm_domain_memory_map(XSM_TARGET, d)`.
    - `subarch_memory_op()` (`xen/arch/x86/x86_64/mm.c:945`): `XENMEM_machphys_mfn_list` has no XSM check (exposes M2P table MFNs, PV-era ABI; outside chunk).
    - `iommu_get_extra_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:726`): `__init`, boot-only.

- **Optional features, modes, and parameters:**
  - `CONFIG_HAS_PASSTHROUGH=y`: enabled in Qubes `r43/xen/.config` and `r44/xen/.config`. Guest cannot change it.
  - `iommu_enable` / `iommu_enabled`: enabled by default in Xen (`xen/drivers/passthrough/iommu.c:32`, `bool __initdata iommu_enable = 1`) and required on Qubes OS hardware. Guest cannot change it.
  - `XSM`: disabled by default (`# CONFIG_XSM is not set` in `r43/xen/.config`). Guest cannot change it.
  - `CONFIG_COMPAT=y`: enabled in `r43/xen/.config` (reaches compat variant from 32-bit HVM guests). Guest cannot change it.

- **Ratings:**
  - `defect: high` — unambiguous missing privilege/XSM check on a `#if defined(__XEN__) || defined(__XEN_TOOLS__)` toolstack-only hypercall, leaking host physical RMRR/IVRS addresses and PCI SBDFs on both Intel and AMD and exposing an unpreempted `pcidevs_lock()` loop on AMD-Vi.
  - `trigger under Qubes defaults: high` — callable directly from every unprivileged HVM, PVH, PV stub, or driver domain on every Qubes OS installation with IOMMU enabled (Consequence 1 on both Intel and AMD; Consequence 2 on AMD-Vi hosts).

---

## LEAD X43-0047-03 | xen/common/memory.c:1434 | `XENMEM_populate_physmap` allows a PV stub domain to pass `XENMEMF_populate_on_demand`, bypassing `XSM_PRIV` and `max_order()` for unpreempted PoD P2M loops (duplicate of `EXP-U4-04` / `X44-0122-06`)

- **Path from attacker to the line:**
  1. Compromised PV64 stub domain (`curr_d`, with `curr_d->target == d` where `d` is its HVM qube without PCI passthrough) invokes `__HYPERVISOR_memory_op(XENMEM_populate_physmap, arg)` -> `do_memory_op()` (`xen/common/memory.c:1396`, `1407-1478`).
  2. `do_memory_op()` (`xen/common/memory.c:1434-1436`) sets `args.memflags |= MEMF_populate_on_demand` if `reservation.mem_flags & XENMEMF_populate_on_demand`, then checks only `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` (`1438`), which succeeds under dummy XSM (`xen/include/xsm/dummy.h:84-95`) because `curr_d->target == d`.
  3. `populate_physmap()` (`xen/common/memory.c:171-173`) allows `a->extent_order` up to `MAX_ORDER` (`18`, 1 GiB = 262,144 pages, `xen/arch/x86/include/asm/config.h:25`) instead of `max_order(curr_d)` (`9`, 2 MiB), and line `212` only blocks `d == curr_d` before calling `guest_physmap_mark_populate_on_demand(d, gpfn, a->extent_order)` (`xen/arch/x86/mm/p2m-pod.c:1396-1416`).

- **What the attacker controls and what goes wrong:**
  - The compromised PV stub domain controls `reservation.mem_flags` (`XENMEMF_populate_on_demand`), `reservation.extent_order` (up to `MAX_ORDER = 18`), `reservation.nr_extents`, and each `gpfn` in `reservation.extent_start`.
  - Quoted code in `r43`:
    ```c
    /* xen/common/memory.c:1434-1442 */
            if ( op == XENMEM_populate_physmap
                 && (reservation.mem_flags & XENMEMF_populate_on_demand) )
                args.memflags |= MEMF_populate_on_demand;

            if ( xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d) )
            {
                rcu_unlock_domain(d);
                return start_extent;
            }
    ```
    ```c
    /* xen/common/memory.c:171-173 and 209-219 */
        if ( a->extent_order > (a->memflags & MEMF_populate_on_demand ? MAX_ORDER :
                                max_order(curr_d)) )
            return;
    ...
            if ( a->memflags & MEMF_populate_on_demand )
            {
                /* Disallow populating PoD pages on oneself. */
                if ( d == curr_d )
                    goto out;

                if ( is_hvm_domain(d) &&
                     guest_physmap_mark_populate_on_demand(d, gpfn,
                                                           a->extent_order) < 0 )
                    goto out;
            }
    ```
  - Consequences:
    1. `shown` **Privilege check / `max_order()` bypass & unpreempted P2M PoD loop:** Unlike `xsm_set_pod_target`/`xsm_get_pod_target` (`xen/include/xsm/dummy.h:368-380`, both `XSM_PRIV`), `XENMEMF_populate_on_demand` is reachable by a non-control stub domain targeting its non-PCI HVM qube (`!has_arch_pdevs(d) && !cache_flush_permitted(d)` at `p2m-pod.c:1406`). In `guest_physmap_mark_populate_on_demand()` (`p2m-pod.c:1399-1414`), `chunk_order = ffsl(gfn | left) - 1` is computed only once before the `do { ... } while` loop, so an unaligned (odd) `gpfn` with `extent_order = 18` runs up to 262,144 single-page `mark_populate_on_demand(d, gfn, 0)` calls without preemption (preemption is checked only between extents at `populate_physmap:200`), and an aligned `order = 18` call over a pre-shattered 4 KiB PoD range scans 262,144 entries under `gfn_lock(p2m)` without preemption. (Existing tracker measurement in `proofs/xenproject__xen__pod-order-and-chunk`: ~51 ms per extent on release builds, ~304 ms on debug builds — below Xen's 5-second watchdog threshold, so low-severity PCPU latency/hardening defect.)
    2. `shown` **Activates PoD on a non-PoD HVM domain:** Contradicts `scope.tsv`'s assumption that PoD is unreachable unless configured; a stub domain can unilaterally populate `p2m_populate_on_demand` entries on its non-PCI HVM target.

- **Preconditions under Qubes defaults:**
  - Compromised PV64 Linux stub domain (`linux-stubdom` default for HVM qubes without PCI passthrough, e.g., standalone HVM or Windows HVM qubes; `qubes-core-admin/templates/libvirt/xen.xml:196-202`), default dummy XSM (`# CONFIG_XSM is not set`). Does not apply to PCI driver domains (`sys-net`/`sys-usb`) because `guest_physmap_mark_populate_on_demand()` rejects `has_arch_pdevs(d) || cache_flush_permitted(d)` with `-ENOTEMPTY` (`p2m-pod.c:1406-1407`).

- **Decisive observation for a lab test:**
  - From a PV64 stub domain targeting a non-PCI HVM qube, invoke `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand`, `extent_order = 18`, `nr_extents = 1`, and an odd unused `gpfn` (e.g. `0x100001`), and observe `rc = 1` with ~50+ ms unpreempted execution time per extent instead of rejection (`rc = 0`).

- **Duplicate search:**
  - **DUPLICATE of existing tracker proof `proofs/xenproject__xen__pod-order-and-chunk` (`EXP-U4-04`, also wave lead `X44-0122-06`, verified in `tracker/work/XV-013/VERIFY.md:177`; RFC sent to `xen-devel` on 13 Dec 2026: `https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00937.html`).** Recorded here for completeness of chunk `X43-0047` only; do not resubmit.
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, Xen 4.23-unstable): `git log -L` on `xen/common/memory.c:1566-1577` shows the code is still unfixed at upstream `HEAD`.
  - `xsa-history.tsv`: `XSA-31` (`8f5a6d9790`) and `XSA-158` (`4a578b316e`) introduced `max_order()` bounds for memops, which this `XENMEMF_populate_on_demand` path bypasses for stub domains.

- **Comparison with `r44`:**
  - `r44` (`xen/common/memory.c:1588-1596`, `xen/arch/x86/mm/p2m-pod.c:1395-1416`) has the exact same `XENMEMF_populate_on_demand` gate and `chunk_order` loop (with `has_arch_io_resources(d)` replacing `cache_flush_permitted(d)` at `p2m-pod.c:1405`, identical effect for non-PCI HVM qubes).

- **Variants checked:**
  - `xenidx.py similar r43:xen/common/memory.c:do_memory_op -k 15` and `xenidx.py query --tree r43 "XENMEM_populate_physmap populate on demand extent_order MAX_ORDER without privilege check" -k 12`:
    - `populate_physmap()` (`xen/common/memory.c:158-313`) and `guest_physmap_mark_populate_on_demand()` (`xen/arch/x86/mm/p2m-pod.c:1396-1417`): directly part of this call chain.
    - `compat_memory_op()` (`xen/common/compat/memory.c:96-155, 481`): forwards `XENMEMF_populate_on_demand` identically to `do_memory_op()` (32-bit HVM compat cannot reach PoD as self due to `d == curr_d`, and Qubes stubdoms are PV64).
    - `XENMEM_set_pod_target` / `XENMEM_get_pod_target` (`xen/arch/x86/mm.c:4924-4960`): properly gated on `XSM_PRIV`.

- **Optional features, modes, and parameters:**
  - PV64 Linux stub domain for HVM qubes: Qubes default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196-202`, `qubes-vmm-xen/1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch`). Guest cannot change it.
  - `memop-max-order` / `MAX_ORDER`: `domu_max_order = 9`, `MAX_ORDER = CONFIG_PAGEALLOC_MAX_ORDER = 18` (`xen/arch/x86/include/asm/config.h:25-26`, `xen/common/memory.c:59`). Guest cannot change it.
  - `XSM`: disabled by default (`# CONFIG_XSM is not set` in `r43/xen/.config`). Guest cannot change it.

- **Ratings:**
  - `defect: medium` — clear `XSM_PRIV` / `max_order()` bypass for non-control stub domains plus single-computation `chunk_order` non-preemptible loop; prior lab measurements (`EXP-U4-04`) showed ~51 ms/extent on release builds (below Xen's 5 s NMI watchdog).
  - `trigger under Qubes defaults: high` — directly reachable by any compromised PV64 stub domain attached to a non-PCI HVM qube under Qubes OS defaults (already reported upstream in `EXP-U4-04`).
