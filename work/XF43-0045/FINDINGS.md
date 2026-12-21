# Findings — Chunk X43-0045 (`xen/arch/x86/mm/p2m.c:1478-2213`)

## LEAD X43-0045-01 | xen/arch/x86/mm/p2m.c:1622 | Bitfield truncation zeroes npfec.write_access and npfec.insn_fetch in paging_gva_to_gfn()

### Entry point and call chain
- HVM/PVH L2 guest executing an emulated memory access, linear copy, or descriptor access when nested HVM (HAP) is enabled:
  - `hvmemul_linear_to_phys()` (`xen/arch/x86/hvm/emulate.c:874,889`) -> `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1605`)
  - `hvm_translate_get_page()` (`xen/arch/x86/hvm/hvm.c:3285`) -> `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1605`)
  - `hvm_map_entry()` (`xen/arch/x86/hvm/hvm.c:2853`) -> `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1605`)
- Inside `paging_gva_to_gfn()` when `is_hvm_vcpu(v) && paging_mode_hap(v->domain) && nestedhvm_is_n2(v)` (`p2m.c:1612`):
  - `p2m.c:1620-1624` builds `struct npfec npfec`
  - `p2m.c:1635-1636` calls `nhvm_hap_walk_L1_p2m(..., npfec)` ->
    - Intel VMX: `nvmx_hap_walk_L1_p2m()` (`xen/arch/x86/hvm/vmx/vvmx.c:2343`) -> `nept_translate_l2ga()` (`xen/arch/x86/mm/hap/nested_ept.c:212`)
    - AMD SVM: `nsvm_hap_walk_L1_p2m()` (`xen/arch/x86/hvm/svm/nestedsvm.c:1196`) -> `paging_ga_to_gfn_cr3()` (`nestedsvm.c:1212`)

### Attacker control and defect
In `xen/include/xen/mm.h:183-190`, `struct npfec` declares 1-bit `unsigned int` (not `bool`) bitfields:
```c
struct npfec {
    unsigned int read_access:1;
    unsigned int write_access:1;
    unsigned int insn_fetch:1;
    unsigned int present:1;
    unsigned int gla_valid:1;
    unsigned int kind:2;  /* npfec_kind_t */
};
```
In `xen/arch/x86/include/asm/processor.h:37,40`:
```c
#define PFEC_write_access   (_AC(1,U) << 1)
#define PFEC_insn_fetch     (_AC(1,U) << 4)
```
In `xen/arch/x86/mm/p2m.c:1620-1624`:
```c
        struct npfec npfec = {
            .read_access  = 1,
            .write_access = *pfec & PFEC_write_access,
            .insn_fetch   = *pfec & PFEC_insn_fetch,
        };
```
Because `PFEC_write_access` is `2` (`0b10`) and `PFEC_insn_fetch` is `16` (`0b10000`), assigning `*pfec & PFEC_write_access` or `*pfec & PFEC_insn_fetch` without `!!` (or `!= 0`) to a 1-bit `unsigned int` bitfield truncates the value to bit 0, so `npfec.write_access` and `npfec.insn_fetch` are unconditionally `0`.

Both backends rely directly on those two bits to enforce L1's EPT/NPT permissions:
- `xen/arch/x86/hvm/vmx/vvmx.c:2351-2352`:
  ```c
  uint32_t rwx_rights =
      (npfec.insn_fetch << 2) | (npfec.write_access << 1) | npfec.read_access;
  ```
- `xen/arch/x86/hvm/svm/nestedsvm.c:1205-1209`:
  ```c
  pfec = PFEC_user_mode | PFEC_page_present;
  if ( npfec.write_access )
      pfec |= PFEC_write_access;
  if ( npfec.insn_fetch )
      pfec |= PFEC_insn_fetch;
  ```

Consequences:
- **L1 EPT/NPT write-protection bypass for emulated L2 writes (`shown`)**: When an L2 guest triggers an emulated write (or `hvm_copy_to_guest_linear` via `hvm_translate_get_page`) to an L2 page that L1 marked readable but non-writable in L1's EPT/NPT, `*pfec` has `PFEC_write_access` set, but `npfec.write_access` evaluates to `0`. `nhvm_hap_walk_L1_p2m()` only verifies read permission (`rwx_rights == 1` on VMX; no `PFEC_write_access` on SVM) and returns `NESTEDHVM_PAGEFAULT_DONE`, allowing Xen to translate the L1 GPA and write to L1's read-only L2 page instead of failing translation.
- **L1 EPT/NPT execute-disable bypass for emulated L2 instruction fetches (`shown`)**: When `*pfec` has `PFEC_insn_fetch` set, `npfec.insn_fetch` evaluates to `0`, so L1 EPT/NPT execute permission is never checked (and `.read_access = 1` is unconditionally required even for execute-only EPT pages).
- **L2->L1 isolation break (`inferred`)**: Within a nested-HVM guest where L1 isolates an L2 guest via EPT/NPT read-only or NX mappings, L2 can modify L1-write-protected memory through any Xen-emulated write path. This breaks L2->L1 isolation inside a nested-virt domain, not L0 Xen host isolation.

### Preconditions under Qubes defaults
- Domain must be an HVM domain with nested virtualization enabled (`XEN_DOMCTL_CDF_nested_virt` set at domain creation, `xen/arch/x86/domain.c:638`) and an L1 hypervisor running an L2 guest in HAP guest mode (`nestedhvm_is_n2(v)`).
- Under Qubes OS defaults, nested virtualization is disabled and unprivileged guests cannot enable it (`HVM_PARAM_NESTEDHVM` returns `-EINVAL` at `xen/arch/x86/hvm/hvm.c:4203`).
- XSM is off by default; XSM does not affect this path.
- Could not establish: whether any non-default Qubes user configuration enables nested HVM for specific VMs.

### Decisive observation for lab verification
- In a nested-HVM domain (with HAP enabled), configure L1's EPT or NPT to mark an L2 GPA read-only (R=1, W=0), then trigger a Xen-emulated write from L2 to a GVA mapping that L2 GPA (via `hvmemul_linear_to_phys` or `hvm_translate_get_page`).
- Before fix: `paging_gva_to_gfn()` returns the valid `l1_gfn` instead of `INVALID_GFN`, and the read-only L2 page is modified without an L1 EPT/NPT violation.
- After fix (adding `!!` to both bitfield initializers): `nhvm_hap_walk_L1_p2m()` rejects the write with `NESTEDHVM_PAGEFAULT_INJECT` and `paging_gva_to_gfn()` returns `INVALID_GFN`.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L :paging_gva_to_gfn:xen/arch/x86/mm/p2m.c` shows commit `ddf820e1d6` ("x86/hvm: Rework nested hap functions to reduce parameters") introduced lines `.write_access = *pfec & PFEC_write_access` and `.insn_fetch = *pfec & PFEC_insn_fetch`. Still unfixed at `xen/arch/x86/mm/p2m.c:1653-1654` with `struct npfec` still using `unsigned int : 1` (`xen/include/xen/mm.h:198-200`).
- `xsa-history.tsv`: no XSA fixes this site.
- Tracker grep (`/srv/qubes-lab/tracker`): no matches for this bug (`XV-013/VARIANTS.md` checked `paging_gva_to_gfn` callers for `PFEC_implicit`, not this bitfield truncation).

### Comparison with r44
- Identical defective code in `r44` at `/srv/lanes/xenwave/trees/r44/xen/arch/x86/mm/p2m.c:1647-1651` with identical `struct npfec` (`unsigned int : 1`) at `/srv/lanes/xenwave/trees/r44/xen/include/xen/mm.h:197-204`.

### Variants checked
- `xenidx.py similar r43:xen/arch/x86/mm/p2m.c:paging_gva_to_gfn -k 10`: checked `hap_gva_to_gfn` (`hap/guest_walk.c:28-33`), `hap_p2m_ga_to_gfn` (`hap/guest_walk.c:35-125`), `hap_gva_to_gfn_real_mode` (`hap/hap.c:817-821`) — none construct `struct npfec`.
- `xenidx.py query --tree r43 "construct struct npfec bitfields from pfec flags for nested p2m walk" -k 10`: checked `nvmx_update_pfec` (`vmx/vvmx.c:755-761`), `nestedhap_walk_L0_p2m` (`hap/nested_hap.c:107-141`), `nsvm_hap_walk_L1_p2m` (`svm/nestedsvm.c:1196-1219`) — all consume `npfec` without truncating initialization.
- Exhaustive grep of all `struct npfec` initializers in `r43/xen/arch/x86/`:
  - `xen/arch/x86/hvm/svm/svm.c:1604-1609`: properly uses `!!(pfec & PFEC_write_access)` and `!!(pfec & PFEC_insn_fetch)`.
  - `xen/arch/x86/mm/shadow/multi.c:2127-2131`: properly uses `!!(regs->error_code & PFEC_write_access)`.
  - `xen/arch/x86/hvm/vmx/vmx.c:3791-3795`: assigns 1-bit qualification fields (`q.write`, `q.fetch`) directly.
  - `p2m.c:1622-1623` is the sole defective `struct npfec` initializer in Xen.

### Optional feature / parameter defaults
- Nested HVM (`XEN_DOMCTL_CDF_nested_virt` / `nested_hvm`): disabled by default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:25-27` disables `vmx` and `svm` CPU features with `<!-- disable nested HVM -->`, and `tools/libs/light/libxl_create.c:529` sets `libxl_defbool_setdefault(&b_info->nested_hvm, false)`). Guest cannot change it (`HVM_PARAM_NESTEDHVM` returns `-EINVAL` at `xen/arch/x86/hvm/hvm.c:4203`).

### Ratings
- `defect: high` — Unconditional C bitfield truncation bug; `npfec.write_access` and `npfec.insn_fetch` are always `0`, completely disabling L1 EPT/NPT write and execute permission checks on the nested `paging_gva_to_gfn()` path.
- `trigger under Qubes defaults: low` — Nested HVM is disabled by default in Qubes OS and cannot be enabled by an untrusted guest; also breaks L2->L1 isolation rather than L0 host isolation.

---

## LEAD X43-0045-02 | xen/arch/x86/mm/p2m.c:2080 | Incomplete XSA-535/XSA-537 fix lets special pages be freed before EPT/NPT and IOMMU TLB flushes

### Entry point and call chain
- Path A (EPT/NPT stale PTE/TLB UAF, any multi-vCPU HVM or PVH guest with grant table v2 enabled):
  - vCPU 0: `do_memory_op()` (`xen/common/memory.c:1536,1576`) -> `XENMEM_add_to_physmap` / `XENMEM_add_to_physmap_batch` -> `xatp_permission_check()` (`common/memory.c:1109-1123`) -> `xenmem_add_to_physmap()` (`common/memory.c:872,904`) or `xenmem_add_to_physmap_batch()` (`common/memory.c:1008`) -> `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:1985`) with `space == XENMAPSPACE_gmfn` or `XENMAPSPACE_shared_info` -> `p2m.c:2059` (`get_gfn_unshare` increments `p2m->defer_flush`) -> `p2m.c:2080-2082` (`is_special_page` -> `p2m_remove_page`) -> `p2m_remove_entry()` (`p2m.c:555` clears M2P before `p2m.c:561` `p2m_set_entry` and before `put_gfn()` at `p2m.c:2106,2116` flushes EPT TLB).
  - Also reachable by a PV64 stub domain targeting its HVM guest via `XEN_DMOP_relocate_memory` (`xen/arch/x86/hvm/dm.c:575`) -> `xenmem_add_to_physmap()`.
  - Concurrent vCPU 1 (same domain): `do_grant_table_op(GNTTABOP_set_version, version=1)` -> `gnttab_set_version()` (`xen/common/grant_table.c:3243,3332`) -> `gnttab_unpopulate_status_frames()` (`xen/common/grant_table.c:1844-1910`) -> `gnttab_get_frame_gfn()` (`asm/grant_table.h:41-46`) -> `put_page_alloc_ref()` (`grant_table.c:1880`) -> `free_xenheap_page()` (`grant_table.c:1907`).
- Path B (IOMMU stale IOTLB UAF, driver domain with `is_iommu_enabled(d)` and grant table v2 enabled):
  - vCPU 0: `XENMEM_add_to_physmap(XENMAPSPACE_gmfn_range)` -> `xenmem_add_to_physmap()` (`common/memory.c:895-946`, sets `this_cpu(iommu_dont_flush_iotlb) = 1` at line 897) -> `xenmem_add_to_physmap_one()` (`p2m.c:2080-2082` for `prev_mfn` being a status frame, OR `p2m.c:2099-2134` when source `mfn` is a status frame and `p2m_add_page()` fails at `p2m.c:2103` before `iommu_iotlb_flush_all()` at `common/memory.c:939`).
  - Concurrent vCPU 1: `gnttab_unpopulate_status_frames()` (`grant_table.c:1844-1910`) frees the status page to the Xen heap while the domain's passed-through PCI device retains a stale RW IOMMU IOTLB entry.

### Attacker control and defect
The attacker (an HVM/PVH qube or driver domain with >=2 vCPUs when grant table v2 is available) controls `space` (`XENMAPSPACE_gmfn`, `XENMAPSPACE_gmfn_range`, or `XENMAPSPACE_shared_info`), `idx`, `gfn`, and concurrent `GNTTABOP_set_version(1)` calls on another vCPU.

Grant table v2 status frames are allocated via `alloc_xenheap_page()` + `share_xen_page_with_guest()` (`xen/common/grant_table.c:1822-1828`), so `is_xen_heap_page(pg)` is true, making `is_special_page(pg)` true (`xen/include/xen/mm.h:235-238`). When mapped into the guest's P2M via `XENMAPSPACE_grant_table`, their P2M type is `p2m_ram_rw` (`p2m.c:2103`) and their M2P entry stores their mapped GFN.

In `xen/arch/x86/mm/p2m.c:2059-2138` (with `0508-xsa535-2.patch` applied):
```c
    prev_mfn = get_gfn_unshare(d, gfn_x(gfn), &p2mt);
...
    /* Remove previously mapped page if it was present. */
    if ( p2mt == p2m_mmio_direct )
        rc = -EPERM;
    else if ( mfn_valid(prev_mfn) )
    {
        if ( is_special_page(mfn_to_page(prev_mfn)) )
            /* Special pages are simply unhooked from this phys slot. */
            rc = p2m_remove_page(d, gfn, prev_mfn, PAGE_ORDER_4K);
        else if ( !mfn_eq(mfn, prev_mfn) )
        {
            prev_page = mfn_to_page(prev_mfn);
            if ( !get_page(prev_page, d) )
            {
                prev_page = NULL;
                rc = -ENXIO;
                goto put_all;
            }
            /* Normal domain memory is freed, to avoid leaking memory. */
            rc = guest_remove_page(d, gfn_x(gfn));
        }
    }
```
And at `p2m.c:2105-2138`:
```c
 put_all:
    put_gfn(d, gfn_x(gfn));

 put_both:
    switch ( space )
    {
    case XENMAPSPACE_gmfn:
        put_gfn(d, gmfn);
        if ( !rc && extra.ppage )
        {
            *extra.ppage = page;
            page = NULL;
        }
        break;
...
    if ( page )
        put_page(page);

    if ( prev_page )
        put_page(prev_page);
```

Three defects combine when a grant table v2 status frame `S` is unmapped here (while `space != XENMAPSPACE_grant_table`, so `grant_write_lock(d->grant_table)` is NOT held):
1. **No page reference held on `is_special_page` (`p2m.c:2080-2082`)**: XSA-535 (`0508-xsa535-2.patch`) added `get_page(prev_page, d)` only to the `else if` branch (`p2m.c:2083-2094`). On the `is_special_page` branch, `p2m_remove_page(d, gfn, prev_mfn, PAGE_ORDER_4K)` calls `p2m_remove_entry()`, which writes `set_gpfn_from_mfn(mfn_x(mfn), INVALID_M2P_ENTRY)` (`p2m.c:555`, because `p2m_is_special(p2m_ram_rw)` is false) **before** `p2m_set_entry()` (`p2m.c:561`) removes the EPT/NPT entry and while `p2m->defer_flush > 0` (`mm-locks.h:320`, deferring Intel EPT TLB flush until the outermost `put_gfn()` at `p2m.c:2106`/`2116`, `p2m-ept.c:1275`).
2. **No `iommu_dont_flush_iotlb` suspension on `is_special_page` (`p2m.c:2080-2082`)**: Under `XENMAPSPACE_gmfn_range` with `is_iommu_enabled(d)`, `common/memory.c:897` sets `this_cpu(iommu_dont_flush_iotlb) = 1`. While `guest_remove_page()` suspends `iommu_dont_flush_iotlb` (`common/memory.c:416-425`), `p2m.c:2082` calls `p2m_remove_page()` directly, skipping the IOMMU IOTLB flush (`p2m-ept.c:974`, `iommu.c:463`) for up to 16 loop iterations until `iommu_iotlb_flush_all()` at `common/memory.c:939`.
3. **Premature `put_page(page)` before IOMMU IOTLB flush on error (`p2m.c:2117-2134`)**: Under `XENMAPSPACE_gmfn_range` with `is_iommu_enabled(d)`, if source `idx` maps `S` and `p2m_add_page()` fails at `p2m.c:2103` (e.g., out-of-range `gfn` returning `-EINVAL`) after `p2m_remove_page(d, _gfn(old_gfn), mfn, PAGE_ORDER_4K)` at `p2m.c:2099` cleared `M2P[S]` and removed the IOMMU entry without flushing IOTLB, `p2m.c:2117` (`if ( !rc && extra.ppage )`) does not transfer `page` to `*extra.ppage`, and `p2m.c:2134` calls `put_page(page)` before `common/memory.c:939` flushes the IOMMU IOTLB.

Meanwhile, a concurrent vCPU calling `gnttab_unpopulate_status_frames()` (`xen/common/grant_table.c:1853-1908`) executes:
```c
        struct page_info *pg = virt_to_page(gt->status[i]);
        gfn_t gfn = gnttab_get_frame_gfn(gt, true, i);

        if ( paging_mode_translate(d) )
        {
            int rc = gfn_eq(gfn, INVALID_GFN)
                     ? 0
                     : gnttab_set_frame_gfn(gt, true, i, INVALID_GFN,
                                            page_to_mfn(pg));
            ...
        }

        BUG_ON(page_get_owner(pg) != d);
        put_page_alloc_ref(pg);

        if ( pg->count_info & ~PGC_xen_heap )
            ...
        page_set_owner(pg, NULL);
    }
    for ( i = 0; i < nr_status_frames(gt); i++ )
    {
        free_xenheap_page(gt->status[i]);
```
Because `M2P[S]` is already `INVALID_M2P_ENTRY`, `gnttab_get_frame_gfn()` returns `INVALID_GFN`, so `gnttab_unpopulate_status_frames()` skips `gnttab_set_frame_gfn()` (never taking `p2m_lock` and never flushing EPT/NPT or IOMMU TLBs), drops `PGC_allocated`, sees `(pg->count_info & ~PGC_xen_heap) == 0`, clears ownership, and frees `S` to the Xen heap via `free_xenheap_page()`.

Consequences:
- **Xen heap page use-after-free via live EPT/NPT PTE and deferred EPT TLB (`shown`)**: In any multi-vCPU HVM/PVH domain with grant table v2 enabled, `S` is returned to the Xen heap via `free_xenheap_page()` while still present in the EPT/NPT page table (between `p2m.c:555` and `p2m.c:561` on both Intel and AMD) and while cached RW in remote vCPUs' EPT TLBs until `put_gfn()` completes `p2m_unlock_and_tlb_flush()` (`p2m.c:2106`/`2116`, Intel EPT).
- **Xen heap page DMA use-after-free via stale IOMMU IOTLB (`shown`)**: In a driver domain with `is_iommu_enabled(d)` and grant table v2 enabled, `S` is freed via `free_xenheap_page()` while the domain's passed-through PCI device retains a stale RW IOMMU IOTLB translation across up to 16 `XENMAPSPACE_gmfn_range` iterations (Path B via `p2m.c:2080-2082`) or between `p2m.c:2134` and `common/memory.c:939` (Path B error path via `p2m.c:2099-2134`).
- **Host Xen memory corruption / cross-domain memory access (`inferred`)**: Because `S` is freed to the global Xen heap (`free_xenheap_page`), Xen or another domain can immediately reallocate `S` while the attacking domain's other vCPU (via stale EPT TLB) or PCI device (via stale IOTLB) still has RW access to `S`.

### Preconditions under Qubes defaults
- Requires grant table v2 enabled (`opt_gnttab_max_version >= 2`, i.e., `gnttab=max-ver:2` on Xen command line) and an HVM/PVH domain with >=2 vCPUs (Path A) or PCI passthrough with IOMMU enabled (Path B).
- Under Qubes OS defaults, `qubes-vmm-xen` applies `Patch1015: 1015-gnttab-disable-grant-tables-v2-by-default.patch`, which overrides `GNTTAB_MAX_VERSION` to `1` (`xen/common/grant_table.c:186`). With grant table v2 disabled, no `is_special_page` mapped in a guest P2M (`d->shared_info`, `gt->shared_raw[i]`) can be freed at runtime before domain destruction (only `gt->status[i]` is freed by `gnttab_unpopulate_status_frames()`).
- On upstream Xen (where `GNTTAB_MAX_VERSION` defaults to `2`) or on Qubes OS booted with `gnttab=max-ver:2`, any unprivileged multi-vCPU HVM/PVH qube or driver domain meets all preconditions with XSM off.
- Could not establish: whether any Qubes OS user setup or upstream Xen-on-Qubes configuration boots with `gnttab=max-ver:2`.

### Decisive observation for lab verification
- Boot Xen with `gnttab=max-ver:2` (upstream default) and a 2+ vCPU HVM/PVH guest (or IOMMU-enabled driver domain).
- Instrument `p2m.c:2082` (or `p2m_remove_entry:555-561`) and `gnttab_unpopulate_status_frames` (`grant_table.c:1907`) with trace/delay markers, map a v2 status frame at `gfn_dst`, then race `XENMEM_add_to_physmap(XENMAPSPACE_gmfn_range)` overwriting `gfn_dst` on vCPU 0 against `GNTTABOP_set_version(1)` on vCPU 1.
- Before fix: `gnttab_unpopulate_status_frames()` observes `gfn == INVALID_GFN` and reaches `free_xenheap_page(gt->status[i])` before vCPU 0 completes `p2m_unlock_and_tlb_flush()` (for EPT) and before `iommu_iotlb_flush_all()` at `common/memory.c:939` (for IOMMU).
- After fix (taking `get_page(prev_page, d)` on the `is_special_page` branch and releasing after `put_gfn()` + IOMMU flush, and transferring `page` to `*extra.ppage` or flushing IOTLB before `put_page(page)` on `p2m.c:2103` failure): `gnttab_unpopulate_status_frames()` sees non-zero `pg->count_info & ~PGC_xen_heap` and refuses to free `S` (crashing the racing domain instead of freeing the Xen heap page early).

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L :xenmem_add_to_physmap_one:xen/arch/x86/mm/p2m.c` shows `XSA-384` (`eb6bbf7b30da`) and `XSA-486` (`02708d3b51b0`) addressed races only when `space == XENMAPSPACE_grant_table`; `XSA-535` (`0508-xsa535-2.patch` / `0509-xsa535-3.patch` in `r43`) pinned `prev_page` only on the non-special branch; `XSA-537` (`0511-xsa537.patch` in `r43`) changed `common/memory.c:939` to `iommu_iotlb_flush_all()` without pinning `is_special_page` `prev_mfn` or fixing the `rc != 0` `put_page(page)` path at `p2m.c:2117-2134`. Both `xen/arch/x86/mm/p2m.c:2082` and `1958` in `dev-qubes` still unmap `is_special_page` without pinning.
- `xsa-history.tsv`: lists `XSA-384`, `XSA-486`, `XSA-535`, none of which fix the `is_special_page` branch or the `rc != 0` IOMMU `put_page` ordering.
- Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U34` tracks missing XSA-535 patches in R4.4 and `EXP-U67` notes XSA-535/XSA-537 as distinct issues; no tracker entry documents this incomplete-fix gap in `xenmem_add_to_physmap_one()` / `p2m_add_foreign()`.

### Comparison with r44
- `r44` (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/mm/p2m.c:2078-2080,2106-2124` and `1954-1956`) has the same unpinned `is_special_page` `p2m_remove_page` code and the same `if ( !rc && extra.ppage )` error-path `put_page(page)` ordering (in addition to `r44` not yet carrying `0508-xsa535-2.patch`, `0509-xsa535-3.patch`, or `0511-xsa537.patch`, which is already recorded in tracker `EXP-U34`).

### Variants checked
- `xenidx.py similar r43:xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one -k 10` and `xenidx.py query --tree r43 "remove special page from p2m without holding page reference across deferred TLB or IOMMU flush" -k 10`:
  - **`p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1935-1937`) — CONFIRMED SIBLING VARIANT**: Has the exact same unpinned `if ( is_special_page(mfn_to_page(prev_mfn)) ) rc = p2m_remove_page(tdom, _gfn(gpfn), prev_mfn, 0);` left untouched by `0509-xsa535-3.patch` (CVE-2026-119783). Only reachable if `tdom` is a translated domain passing `xsm_map_gmfn_foreign` (e.g., PVH dom0 or PVH stub domain; unreachable under Qubes defaults where dom0 and stub domains are PV64).
  - `guest_remove_page()` (`xen/common/memory.c:315-456`): checked — safely pins `page` with `get_page(page, d)` before `guest_physmap_remove_page()`, suspends `iommu_dont_flush_iotlb` (`memory.c:416-425`), and releases `page` after `put_gfn()` (`memory.c:440-449`).
  - `p2m_remove_entry()` (`xen/arch/x86/mm/p2m.c:523-582`): clears `M2P` at line 555 before `p2m_set_entry()` at line 561, which is what allows `gnttab_get_frame_gfn()` to observe `INVALID_GFN` without taking `p2m_lock`.
  - `p2m_free_ptp()` (`p2m.c:460-476`): calls `p2m_tlb_flush_sync(p2m)` before freeing P2M page-table pages (XSA-480). Clean.
  - `relinquish_p2m_mapping()` (`p2m.c:2146-2204`): runs only when `d->is_dying` and domain is paused. Clean.
  - `p2m_teardown()` (`p2m-basic.c:148-194`), `clear_identity_p2m_entry()` (`physmap.c:82-92`), `p2m_flush_table_locked()` (`p2m.c:1357-1399`): teardown / MMIO / nested-p2m paths, do not free guest status pages.

### Optional feature / parameter defaults
- Grant tables v2 (`opt_gnttab_max_version` / `GNTTAB_MAX_VERSION`): disabled by default in Qubes OS via `qubes-vmm-xen` `Patch1015: 1015-gnttab-disable-grant-tables-v2-by-default.patch` (`xen.spec.in:159`, changing `#define GNTTAB_MAX_VERSION 2` to `1` at `xen/common/grant_table.c:186`). Enabled by default in upstream Xen (`GNTTAB_MAX_VERSION 2`), or in Qubes OS if dom0 admin passes `gnttab=max-ver:2` on Xen command line. Guest cannot change `opt_gnttab_max_version` (`grant_table.c:1999`).
- IOMMU (`is_iommu_enabled(d)` for Path B): enabled by default in Qubes OS for driver domains with PCI passthrough (`sys-net`, `sys-usb`). Path A does not require IOMMU.

### Ratings
- `defect: high` — Real Xen heap page use-after-free (both EPT/NPT stale PTE/TLB and IOMMU stale IOTLB) caused by incomplete XSA-535 and XSA-537 handling of `is_special_page` and error-path `put_page` ordering in `xenmem_add_to_physmap_one()` (and sibling `p2m_add_foreign()`).
- `trigger under Qubes defaults: low` — Blocked under Qubes OS defaults solely because Qubes carries `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION == 1`), which prevents guests from creating/freeing grant table v2 status frames. Would be `high` on upstream Xen defaults or any Qubes system booted with `gnttab=max-ver:2`.
