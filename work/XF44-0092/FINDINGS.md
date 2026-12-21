# Findings — X44-0092 (`xen/arch/x86/hvm/grant_table.c:1-75`, tree `r44`)

## LEAD X44-0092-01 | xen/arch/x86/hvm/grant_table.c:29 | create_grant_p2m_mapping leaves P2M entry installed on partial p2m_add_page failure

### Consequences
- (`shown`) When `p2m_add_page()` installs `(gfn -> frame, p2m_grant_map_rw/ro)` in the host P2M and subsequently returns a non-zero error code (from `p2m_altp2m_propagate_change()`, `iommu_legacy_map()`, or `iommu_iotlb_flush()`), `create_grant_p2m_mapping()` returns `GNTST_general_error` without removing the installed host P2M entry.
- (`shown`) Caller `map_grant_ref()` sees `rc != GNTST_okay`, leaves `host_map_created == false`, skips `replace_grant_host_mapping()`, and immediately executes `put_page_type(pg)`, `put_page(pg)`, `act->pin -= pin_incr`, and `reduce_status_for_pin()`, releasing all grant pins, page references, and writable typecounts on the granting domain's frame while the caller's host P2M still maps that frame.
- (`shown`) On Intel EPT when `altp2m` is active, `p2m_altp2m_propagate_change()` returns `-ENOMEM` without calling `domain_crash(d)` (unlike `p2m_altp2m_lazy_copy()`), leaving the calling guest alive with a live host EPT (and IOMMU) read-write mapping to a foreign frame whose grant pin and page references have already been dropped.
- (`shown`) On post-write IOMMU errors (`iommu_legacy_map()` in AMD NPT `p2m_pt_set_entry()` or non-shared Intel `ept_set_entry()`, or `iommu_iotlb_flush()` in shared-EPT `ept_set_entry()`), `iommu_map()` / `iommu_iotlb_flush()` calls `domain_crash(d)` for non-hardware domains, which only calls async `vcpu_pause_nosync(v)` (`xen/common/domain.c:1415`) and does not synchronously pause sibling vCPUs or deassign passed-through PCI devices before `map_grant_ref:undo_out` drops `pg`.
- (`inferred`) Once the granting domain observes the grant unmapped and frees `frame`, Xen can reallocate `frame` to dom0, Xen heap, or another domain while the uncounted P2M (and, in the `altp2m` or shared-EPT `iommu_iotlb_flush` error paths, IOMMU) mapping still permits read/write access to `frame` (cross-domain/host use-after-free).

### Path from attacker to line
1. HVM or PVH guest invokes `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref, ...)` -> `do_grant_table_op()` (`xen/common/grant_table.c`) or `compat_gnttab_op()` (`xen/common/compat/grant_table.c`).
2. `gnttab_map_grant_ref()` (`xen/common/grant_table.c:1386-1407`) -> `map_grant_ref()` (`xen/common/grant_table.c:1004-1383`).
3. `map_grant_ref()` pins `mfn` (`get_paged_frame` / `get_page` / `get_page_type`), then calls `create_grant_host_mapping(op->host_addr, mfn, op->flags, 0)` (`xen/common/grant_table.c:1224`).
4. `create_grant_host_mapping()` (`xen/arch/x86/include/asm/grant_table.h:17-24`) checks `paging_mode_external(current->domain)` (true for HVM/PVH) and calls `create_grant_p2m_mapping(addr, frame, flags, cache_flags)` (`xen/arch/x86/hvm/grant_table.c:15-35`).
5. `create_grant_p2m_mapping()` calls `p2m_add_page(current->domain, _gfn(addr >> PAGE_SHIFT), frame, PAGE_ORDER_4K, p2mt)` (`xen/arch/x86/hvm/grant_table.c:29-30`) -> `p2m_set_entry()` (`xen/arch/x86/mm/p2m.c:758`) -> `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:795-1005`) or `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:567-765`).

### Attacker control and defective code
The guest controls `op->host_addr` (`addr`), `op->flags` (`flags`), `op->dom`, and `op->ref`, and (indirectly via prior P2M allocations) its HAP paging pool occupancy.

`xen/arch/x86/hvm/grant_table.c:29-34`:
```c
    rc = p2m_add_page(current->domain, _gfn(addr >> PAGE_SHIFT),
                      frame, PAGE_ORDER_4K, p2mt);
    if ( rc )
        return GNTST_general_error;
    else
        return GNTST_okay;
```

`xen/common/grant_table.c:1224-1228` and `1338-1350`:
```c
            rc = create_grant_host_mapping(op->host_addr, mfn, op->flags, 0);
            if ( rc != GNTST_okay )
                goto undo_out;

            host_map_created = true;
...
 undo_out:
    if ( host_map_created )
    {
        replace_grant_host_mapping(op->host_addr, mfn, 0, op->flags);
        gnttab_flush_tlb(ld);
    }

    while ( typecnt-- )
        put_page_type(pg);

    while ( refcnt-- )
        put_page(pg);
```

`xen/arch/x86/mm/p2m-ept.c:956-1004` writes the host EPT entry and syncs EPT before post-write IOMMU and altp2m steps:
```c
    rc = atomic_write_ept_entry(p2m, ept_entry, new_entry, target);
    ...
    else
    {
        entry_written = 1;
        ...
    }
out:
    if ( needs_sync )
        ept_sync_domain(p2m);

    if ( rc == 0 && p2m_is_hostp2m(p2m) &&
         need_modify_vtd_table )
    {
        if ( iommu_use_hap_pt(d) && !this_cpu(iommu_dont_flush_iotlb) )
            rc = iommu_iotlb_flush(d, _dfn(gfn), 1ul << order, ...);
        else if ( need_iommu_pt_sync(d) )
            rc = iommu_flags ?
                iommu_legacy_map(d, _dfn(gfn), mfn, 1ul << order, iommu_flags) :
                iommu_legacy_unmap(d, _dfn(gfn), 1ul << order);
    }
    ...
    if ( hvm_altp2m_supported() && entry_written && p2m_is_hostp2m(p2m) )
    {
        ret = p2m_altp2m_propagate_change(d, _gfn(gfn), mfn, order, p2mt, p2ma);
        if ( !rc )
            rc = ret;
    }

    return rc;
```

`xen/arch/x86/mm/altp2m.c:626-636` returns `-ENOMEM` without `domain_crash(d)`:
```c
        else if ( !mfn_eq(get_gfn_type_access(p2m, gfn_x(gfn), &t, &a, 0,
                                              NULL), INVALID_MFN) )
        {
            int rc = p2m_set_entry(p2m, gfn, mfn, page_order, p2mt, p2ma);

            /* Best effort: Don't bail on error. */
            if ( !ret )
                ret = rc;

            p2m_put_gfn(p2m, gfn);
        }
```

Similarly, on AMD NPT (`xen/arch/x86/mm/p2m-pt.c:700-752`), `write_p2m_entry()` installs the NPT entry at line 700, and then line 747-752 runs `iommu_legacy_map()` (always active for AMD HVM/PVH driver domains because `amd/iommu_init.c:1474` calls `clear_iommu_hap_pt_share()`). Neither `p2m_pt_set_entry()`, `ept_set_entry()`, `p2m_add_page()` (`p2m.c:771-811`), nor `create_grant_p2m_mapping()` rolls back the installed host P2M entry when returning `rc != 0`.

### Preconditions under Qubes defaults and unknowns
- **Domain type**: HVM or PVH qube (`paging_mode_external(d) == true`; default for all Qubes AppVMs and HVM driver domains `sys-net`/`sys-usb`).
- **Config / XSM**: `CONFIG_HVM=y`, `CONFIG_GRANT_TABLE=y`, `CONFIG_XSM` disabled (`xen/.config`).
- **Sub-path 1 (`altp2m`, no domain crash)**: requires Xen booted with `altp2m=1` (`opt_altp2m_enabled`, defaults to `false` in `xen/arch/x86/hvm/hvm.c:108`) AND domain created with altp2m enabled (disabled by default in `libxl` and `qubes-core-admin`).
- **Sub-path 2 (IOMMU post-write failure under Qubes defaults)**: requires an HVM/PVH driver domain with PCI passthrough (`is_iommu_enabled(d) == true`, e.g., `sys-net` or `sys-usb`). Triggering `iommu_legacy_map` failure on AMD requires either `iommu_alloc_pgtable` domheap OOM, an AMD host with `domain_max_paddr_bits(d) <= 39` (so `hd->arch.amd.paging_mode == 3` rejects `dfn >= 1<<27` while 4-level NPT accepts it; modern AMD Zen hosts have 48-bit `paddr_bits` -> `paging_mode == 4`), or an IOMMU hardware IOTLB flush error. Triggering on Intel requires domheap OOM in non-shared VT-d mode (`need_iommu_pt_sync`) or a VT-d IOTLB flush error in shared-EPT mode. All IOMMU failure sub-paths call `domain_crash(d)` (async `vcpu_pause_nosync`).
- **Unknowns**: whether any supported Qubes AMD platform has `hap_paddr_bits <= 39` (unlikely on modern AMD64 CPUs, where `x86_phys_bits` is 40 or 48), and exact timing window of async `vcpu_pause_nosync` on sibling vCPUs / pending DMA before dom0 domain teardown.

### Decisive observation for a lab test
- With `altp2m=1` and an active altp2m view whose target GFN sits inside a 2 MiB superpage while the guest's HAP paging pool has only enough pages to split the host P2M superpage (leaving 0 pages for the altp2m split): observe `GNTTABOP_map_grant_ref` returning `GNTST_general_error`, the granting domain's grant status flags remaining `0` (`GTF_reading == 0`, `GTF_writing == 0`) and `act->pin == 0`, while the calling domain stays alive and its host EPT (via `xl debug-keys` EPT dump or guest memory read/write at `gfn`) still maps `gfn` to the granted `mfn` with `p2m_grant_map_rw`.
- On an IOMMU-enabled HVM/PVH domain where `iommu_legacy_map` or `iommu_iotlb_flush` returns an error after P2M write: observe `map_grant_ref` returning `GNTST_general_error` and clearing `act->pin` / `GTF_reading|GTF_writing` while the host P2M entry `(gfn -> mfn, p2m_grant_map_rw)` remains present in the crashed domain's P2M until teardown.

### Duplicate search
- Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen`, branch `dev-qubes`): `git log -L 15,35:xen/arch/x86/hvm/grant_table.c` ends at `fa4b4fa61d` (`x86/P2M: introduce p2m_{add,remove}_page()`, 2022-04-07). Verified `xen/arch/x86/mm/p2m-ept.c:986,1001`, `xen/arch/x86/mm/p2m-pt.c:750`, and `xen/arch/x86/mm/altp2m.c:629` in `dev-qubes` retain the exact same unrolled-back post-write error returns. Not fixed upstream.
- `xsa-history.tsv`: lists only `XSA-234` and `XSA-543` for `xen/arch/x86/hvm/grant_table.c` (both about RO/RW unmap checking, unrelated to this defect).
- Tracker grep (`ssh aws`, `/srv/qubes-lab/tracker/`): no advisory, proof, or issue covers post-write P2M retention on `create_grant_p2m_mapping` / `p2m_add_page` / `p2m_altp2m_propagate_change` failure. Earlier lane `EXP-U67/covered-clean.md:73` marked `create_grant_p2m_mapping` clean without tracing post-write failures in `ept_set_entry` / `p2m_pt_set_entry`.

### Comparison with `r43`
- `r43` (`xen/arch/x86/hvm/grant_table.c:15-35`) has byte-identical `create_grant_p2m_mapping()`, and `r43` `p2m-ept.c:975,981,996`, `p2m-pt.c:751`, and `altp2m.c:560` have the same unrolled-back post-write error returns. Both `r44` and `r43` are affected.

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/hvm/grant_table.c:create_grant_p2m_mapping -k 15` and `xenidx.py query --tree r44 'p2m mapping installed before error return without rollback leaving dangling reference' -k 15`:
  - `xen/arch/x86/mm/p2m.c:p2m_add_foreign` (rank 11 similar): calls `set_foreign_p2m_entry` -> `set_typed_p2m_entry` -> `p2m_set_entry`; NOT vulnerable to uncounted-ref UAF because `p2m_entry_modify()` (`arch/x86/include/asm/p2m.h:1065-1076`) takes its own reference on `mfn` and increments `p2m->nr_foreign` atomically when writing the entry, and `relinquish_p2m_mapping()` (`p2m.c:2132-2190`) cleans up `p2m_map_foreign` entries on teardown.
  - `xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one` (rank 9 similar, rank 12 query): calls `p2m_add_page(..., p2m_ram_rw)` for domain-owned pages (`shared_info`, grant frames, `gmfn`), not externally refcounted foreign grant pages.
  - `xen/arch/x86/pv/grant_table.c:create_grant_pv_mapping` (rank 4 similar): installs PV L1 PTE via `UPDATE_ENTRY`, which either succeeds completely (`GNTST_okay`) or fails before updating the PTE; PV IOMMU updates happen afterwards in `map_grant_ref` (`grant_table.c:1248-1317`) with `host_map_created == true`, so `undo_out` explicitly calls `replace_grant_host_mapping()`.
  - `xen/arch/x86/mm/physmap.c:set_identity_p2m_entry` (rank 6 similar, rank 15 query): identity MMIO mapping (`p2m_mmio_direct`), dom0/toolstack path, no foreign page refcount.
  - `xen/arch/x86/mm/p2m.c:set_typed_p2m_entry` (rank 8 similar, rank 9 query): used for foreign/MMIO/RAM typed entries; foreign entries are refcounted inside `p2m_entry_modify()`.
  - `xen/arch/x86/mm/altp2m.c:p2m_altp2m_propagate_change` (rank 10 query): direct co-cause of the no-crash sub-path (returns `rc` without crashing domain or rolling back host P2M).
  - `xen/arch/x86/hvm/grant_table.c:replace_grant_p2m_mapping` (rank 2 similar, rank 3 query): on post-write `p2m_remove_page` error, `unmap_common` leaves `map->flags` set and does not drop page refs (leaks handle until domain teardown, no UAF).

### Optional features / Qubes defaults
- `altp2m` Xen boot option (`opt_altp2m_enabled`, `xen/arch/x86/hvm/hvm.c:108-109`): default `false`; guest cannot change it.
- Per-domain `altp2m` mode (`tools/libs/light/libxl_x86.c:831`, `libxl_create.c:485-493,698-717`): default `LIBXL_ALTP2M_MODE_DISABLED` (`altp2m_count = 0`); `qubes-core-admin` never enables `altp2m` (no matches in `/srv/qubes-lab/repos/qubes-core-admin/`); guest cannot change it.
- `virt_mode` (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`): default `pvh` for AppVMs, `hvm` for qubes with assigned PCI devices (`sys-net`, `sys-usb`); guest cannot change it.
- `iommu_hap_pt_share` (`xen/drivers/passthrough/iommu.c:61`, `xen/drivers/passthrough/amd/iommu_init.c:1474`): default `true` on Intel when VT-d supports shared EPT, unconditionally `false` on AMD (`need_iommu_pt_sync(d) == true` on AMD HVM/PVH driver domains); guest cannot change it.
- `XSM` (`qubes-vmm-xen/xen.spec.in:25-26`, `xen/.config`): `# CONFIG_XSM is not set` (dummy policy); guest cannot change it.

### Ratings
- `defect: high` — `create_grant_p2m_mapping()` violates `map_grant_ref()`'s error-path contract by returning `GNTST_general_error` without rolling back a P2M entry that `p2m_add_page()` -> `ept_set_entry()` / `p2m_pt_set_entry()` already installed, causing `map_grant_ref:undo_out` to drop all grant pins and page/type references while the host P2M (and possibly IOMMU) entry stays live.
- `trigger under Qubes defaults: low` — the clean, no-crash, guest-controllable trigger requires `altp2m=1` (disabled under Qubes defaults); under Qubes defaults (`altp2m=0`), reaching post-write failure in a driver domain requires domheap OOM, a <=39-bit AMD host `paddr_bits`, or an IOMMU hardware IOTLB flush failure, and those paths invoke `domain_crash(d)` (narrowing exposure to the async `vcpu_pause_nosync` window or active PCI DMA before teardown).

---

## LEAD X44-0092-02 | xen/arch/x86/hvm/grant_table.c:49 | replace_grant_p2m_mapping omits read-only vs read-write grant type check (unpatched XSA-543 in r44)

### Consequences
- (`shown`) `replace_grant_p2m_mapping()` checks only `!p2m_is_grant(type)` (which accepts both `p2m_grant_map_ro` and `p2m_grant_map_rw`) without verifying that `type` matches `flags & GNTMAP_readonly`.
- (`shown`) An HVM or PVH guest that maps the same granted frame twice — once read-write at `gfn_rw` (`handle_rw`) and once read-only at `gfn_ro` (`handle_ro`) — can call `GNTTABOP_unmap_grant_ref` with `handle = handle_rw` and `host_addr = gfn_ro << PAGE_SHIFT`. `replace_grant_p2m_mapping()` removes `gfn_ro` (`p2m_grant_map_ro`), leaving `gfn_rw` (`p2m_grant_map_rw`) live in EPT/NPT (and `IOMMUF_writable` in the IOMMU for driver domains).
- (`shown`) `unmap_common_complete()` (`xen/common/grant_table.c:1654-1671`) then treats the read-write handle as unmapped: it decrements `act->pin` by `GNTPIN_hstw_inc`, clears `GTF_writing` in the granting domain's grant status (`reduce_status_for_pin`, line 943-947), and when `gnttab_host_mapping_get_page_type(false, ld, rd)` is true (always true when the grantor `rd` is a PV64 domain such as a Qubes PV64 stubdomain or dom0, or on self-grant `ld == rd`), calls `put_page_type(pg)`, releasing the `PGT_writable_page` type reference.
- (`shown`) Once `rd` (e.g., a PV64 stubdomain in the same HVM qube's untrusted boundary, or PV64 dom0) has no other writable mappings to `mfn`, `(pg->u.inuse.type_info & PGT_count_mask) == 0`, so `_get_page_type()` (`xen/arch/x86/mm.c:2917-2932`) permits transitioning `mfn` to a PV page table (`PGT_l1..l4_page_table`) or descriptor table despite `handle_ro` still holding a general `count_info` reference — violating Xen's invariant (`mm.c:3043-3045`) while `ld` retains a live hardware-writable `p2m_grant_map_rw` mapping at `gfn_rw`.
- (`shown`) Subsequent writes by `ld` through `gfn_rw` also bypass `gnttab_mark_dirty(rd, op->mfn)` (`grant_table.c:1599`) when `handle_ro` is later unmapped (`flags & GNTMAP_readonly`).
- (`inferred`) A compromised HVM qube colluding with its own PV64 stubdomain (both untrusted under the Qubes threat model) can write unvalidated PTEs into a live PV page table of the stubdomain through `gfn_rw`, obtaining arbitrary host physical memory read/write and full hypervisor/dom0 compromise.

### Path from attacker to line
1. HVM or PVH guest invokes `HYPERVISOR_grant_table_op(GNTTABOP_unmap_grant_ref, ...)` (or `GNTTABOP_unmap_and_replace` with `new_addr == 0`) -> `do_grant_table_op()` (`xen/common/grant_table.c`) or `compat_gnttab_op()` (`xen/common/compat/grant_table.c`).
2. `gnttab_unmap_grant_ref()` (`xen/common/grant_table.c:1700-1743`) -> `unmap_grant_ref()` (`1680-1696`) -> `unmap_common()` (`1410-1604`).
3. `unmap_common()` resolves `op->handle` to `map` (`flags = map->flags`, `op->mfn = act->mfn`) and calls `replace_grant_host_mapping(op->host_addr, op->mfn, op->new_addr, flags)` (`xen/common/grant_table.c:1526-1528`).
4. `replace_grant_host_mapping()` (`xen/arch/x86/include/asm/grant_table.h:26-33`) checks `paging_mode_external(current->domain)` and calls `replace_grant_p2m_mapping(addr, frame, new_addr, flags)` (`xen/arch/x86/hvm/grant_table.c:37-65`).

### Attacker control and defective code
The guest controls `op->handle` (selecting `handle_rw`, whose stored `flags` omit `GNTMAP_readonly`) and `op->host_addr` (supplying `gfn_ro << PAGE_SHIFT`, where `frame` is mapped as `p2m_grant_map_ro`).

`xen/arch/x86/hvm/grant_table.c:37-65`:
```c
int replace_grant_p2m_mapping(uint64_t addr, mfn_t frame,
                              uint64_t new_addr, unsigned int flags)
{
    unsigned long gfn = (unsigned long)(addr >> PAGE_SHIFT);
    p2m_type_t type;
    mfn_t old_mfn;
    struct domain *d = current->domain;

    if ( new_addr != 0 || (flags & GNTMAP_contains_pte) )
        return GNTST_general_error;

    old_mfn = get_gfn_query(d, gfn, &type);
    if ( !p2m_is_grant(type) || !mfn_eq(old_mfn, frame) )
    {
        put_gfn(d, gfn);
        gdprintk(XENLOG_WARNING,
                 "old mapping invalid (type %d, mfn %" PRI_mfn ", frame %"PRI_mfn")\n",
                 type, mfn_x(old_mfn), mfn_x(frame));
        return GNTST_general_error;
    }
    if ( p2m_remove_page(d, _gfn(gfn), frame, PAGE_ORDER_4K) )
    {
        put_gfn(d, gfn);
        return GNTST_general_error;
    }

    put_gfn(d, gfn);
    return GNTST_okay;
}
```

`xen/arch/x86/include/asm/p2m.h:99-100,172` defines `p2m_is_grant(type)` to match both `p2m_grant_map_rw` and `p2m_grant_map_ro`. In `xen/common/grant_table.c:1654-1671`, `unmap_common_complete()` then executes `put_page_type(pg)` (when `gnttab_host_mapping_get_page_type(false, ld, rd)` holds) and clears `GTF_writing` based on `handle_rw`'s `flags` rather than the removed P2M entry's type.

### Preconditions under Qubes defaults and unknowns
- **Domain type**: any HVM or PVH qube (`paging_mode_external(ld) == true`) mapping a writable grant from a PV64 domain (e.g., an HVM qube with its default PV64 Linux stubdomain under the same untrusted qube boundary, or any HVM/PVH qube granted a writable page by PV64 dom0 or another domain).
- **Config / XSM**: `CONFIG_HVM=y`, `CONFIG_PV=y`, `CONFIG_GRANT_TABLE=y`, `CONFIG_XSM` disabled (`xen/.config`, `xsm_grant_mapref` uses `XSM_HOOK` -> returns 0 in `xen/include/xsm/dummy.h:194-199`).
- **Package scope**: affects `r44` (`qubes-vmm-xen main`, `xen-4.22.0-1`, commit `9b0525df4bcc`, unreleased Qubes R4.4 development repository). Does NOT affect supported Qubes R4.3 `r43` (`xen-4.19.6-7`..`4.19.6-9`), which ships `0510-xsa543.patch` (QSB-126).
- **Unknowns**: none on the code defect or reachability.

### Decisive observation for a lab test
- On `r44` (`xen-4.22.0-1`): have an HVM/PVH guest map a writable grant ref from a PV64 domain twice — once with `GNTMAP_host_map` at `gfn_rw` (`handle_rw`) and once with `GNTMAP_host_map | GNTMAP_readonly` at `gfn_ro` (`handle_ro`) — then call `GNTTABOP_unmap_grant_ref(handle=handle_rw, host_addr=gfn_ro << 12)`. Observe `GNTST_okay` returned (expected with XSA-543: `GNTST_general_error`), `GTF_writing` cleared in the grantor's grant entry, the grantor able to pin the page as `PGT_l1_page_table` (after removing its own writable mapping), and the HVM/PVH guest still able to write to the page via `gfn_rw` without an EPT/NPT violation.

### Duplicate search
- **Known upstream advisory (duplicate)**: **XSA-543 / CVE-2026-142564** (3 Dec 2026, `x86/hvm: check the type of grant mappings on unmap`) and **QSB-126** (4 Dec 2026).
- `xsa-history.tsv`: lists `XSA-234,XSA-543` for `xen/arch/x86/hvm/grant_table.c`.
- Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen`, branch `dev-qubes`): `git log -L 37,65:xen/arch/x86/hvm/grant_table.c` ends at `fa4b4fa61d` (2022-04-07); `XSA-543` is NOT yet merged into `QubesOS/xen dev-qubes` or `QubesOS/qubes-vmm-xen main` (`9b0525d`, `4.22.0-1`). (Upstream `xen.git` `stable-4.22` includes XSA-543 in commit `0dba024`.)
- Tracker grep (`ssh aws`, `/srv/qubes-lab/tracker/`): already recorded in `/srv/qubes-lab/tracker/proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md` (and `recheck-2026-12-15/README.md`, `docs/audits/exp-u60-2026-12-15.md`), which noted that R4.4 `rdevel/current-testing` `xen-4.22.0-1.18` lacks XSA-543 (and that Qubes maintainers stated on `QubesOS/qubes-vmm-xen#229` that `main` takes XSA fixes via upstream point releases rather than per-XSA patches). Earlier audit `EXP-U67/covered-clean.md:73` checked upstream `stable-4.22`/`staging` rather than `qubes-vmm-xen main` (`r44`).

### Comparison with `r43`
- `r43` (`xen/arch/x86/hvm/grant_table.c:41-50`) does **not** have this defect: it carries `0510-xsa543.patch`, defining `exp_type = (flags & GNTMAP_readonly) ? p2m_grant_map_ro : p2m_grant_map_rw` and checking `if ( type != exp_type || !mfn_eq(old_mfn, frame) )`.

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/hvm/grant_table.c:replace_grant_p2m_mapping -k 15` and `xenidx.py query --tree r44 'unmap grant mapping checks type without verifying readonly versus readwrite permission' -k 15`:
  - `xen/arch/x86/pv/grant_table.c:replace_grant_pv_mapping` (rank 4 similar): checks `((l1e_get_flags(ol1e) ^ grant_pte_flags) & (_PAGE_PRESENT | _PAGE_RW))` at lines 280-281 (fixed in XSA-234 / `16b1414de91b`). Not vulnerable.
  - `xen/common/grant_table.c:unmap_common` / `unmap_common_complete` (ranks 5-6 query): rely on `replace_grant_host_mapping()` to enforce RO/RW matching against `flags`, and on PV IOMMU (`gnttab_need_iommu_mapping`) track separate `node.cnt.rd` / `node.cnt.wr` counts in `maptrack_tree`.
  - `xen/arch/arm/mm.c:replace_grant_host_mapping` (checked via grep; outside x86 index): lines 436-449 pass `frame` to `guest_physmap_remove_page` without checking RO vs RW grant type (out of scope for x86 Qubes).
  - `xen/arch/x86/mm/p2m.c:p2m_change_type_one` (rank 13 similar): checks `ot` explicitly against `pt` and `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))`. Not vulnerable.

### Optional features / Qubes defaults
- `virt_mode` (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`): default `pvh` for AppVMs, `hvm` for qubes with PCI devices (`sys-net`, `sys-usb`) and HVM qubes; guest cannot change it.
- PV64 Linux stubdomain (`qubes-core-admin/templates/libvirt/xen.xml:195-200`): `linux-stubdom` defaults to `True` for all HVM qubes (`type="stubdom-linux"`); guest cannot change it.
- `XSM` (`qubes-vmm-xen/xen.spec.in:25-26`, `xen/.config`): `# CONFIG_XSM is not set` (dummy policy permits `xsm_grant_mapref` between any two domains); guest cannot change it.

### Ratings
- `defect: high` — missing `type != exp_type` permission check on HVM/PVH grant unmap (`XSA-543` / `CVE-2026-142564`), breaking PV page-type safety when an HVM/PVH guest maps a writable grant from a PV64 domain (such as an HVM qube's own PV64 stubdomain or dom0) and retaining hardware-writable EPT/NPT and IOMMU access after `GTF_writing` and `PGT_writable_page` are released.
- `trigger under Qubes defaults: high` (on `r44` / unreleased R4.4 `xen-4.22.0-1`; **not affected** on supported R4.3 `r43` `xen-4.19.6-7+` where `0510-xsa543.patch` / QSB-126 is already applied) — every default HVM qube runs with a PV64 stubdomain under the same untrusted boundary and XSM dummy policy permits cross-domain grant mapping.
