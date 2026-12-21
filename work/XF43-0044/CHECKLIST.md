# Bug-Class Checklist: X43-0044 (`xen/arch/x86/mm/p2m.c:1-1477`, tree `r43`)

## Scope.tsv Reachability Check
Checked `scope.tsv` line 189 (`r43`, `xen/arch/x86/mm/p2m.c`, class `G`). The note accurately classifies the file as guest-reachable via `XENMEM_*`/MMU hypercalls and HAP, with `altp2m`, PoD, and `nestedp2m` disabled by default. Refinements against `p2m.c:1-1477`:
- Stub domains reach `p2m_set_ioreq_server`, `p2m_get_ioreq_server`, `p2m_change_entry_type_global`, `p2m_change_type_one`, `p2m_change_type_range`, `change_type_range`, `p2m_finish_type_change`, `finish_type_change`, `p2m_enable_hardware_log_dirty`, and `p2m_flush_hardware_cached_dirty` through `XEN_DMOP_*` (`dm.c`, `hap_track_dirty_vram`), not only `XENMEM_access_op`.
- Driver domains (`is_iommu_enabled(d)`) reach `p2m_memory_type_changed` / `_memory_type_changed` via MTRR/CR0.CD writes (`mtrr.c:784`).
- `set_foreign_p2m_entry`, `set_mmio_p2m_entry`, `clear_mmio_p2m_entry`, `p2m_add_identity_entry`, and `p2m_remove_identity_entry` are not reached by untrusted domains under Qubes defaults (dom0 and stubdoms are PV64; `X86_EMU_VPCI` is hwdom-only in `domain.c:753-758`).

## a. Sizes, counts, and indices from a guest
- Checked `1UL << page_order` in `p2m_set_entry` (`p2m.c:411,420-434`), `p2m_remove_entry` (`p2m.c:534,545,551,571`), `p2m_add_page` (`p2m.c:638,702,745,760`), `set_typed_p2m_entry` (`p2m.c:1098,1129,1140`), and `set_mmio_p2m_entry` (`p2m.c:1164`). Guest-reachable callers cap `page_order` via `max_order()` (`domu_max_order=9`, `ptdom_max_order=12`; `arch/x86/include/asm/config.h:26-27`, `common/memory.c:83-99`).
- Checked `end = end_exclusive - 1` and `invalidate_start < invalidate_end` in `change_type_range` (`p2m.c:834,851-870`): wrap when `end_exclusive == 0` is clipped by `host_max_pfn` and rejected by `start > end`; strict `<` at line 870 skips recalc on 1-page ranges (`start == end`, functional off-by-one only).
- Checked `last_gfn = gfn + max_nr - 1` in `finish_type_change` (`p2m.c:963-966`): sole caller `dm.c:426` passes `max_nr = 256` and `first_gfn <= max_mapped_pfn` (`< 2^36`).
- Leads: none.

## b. Guest-controlled array indices without nospec barriers
- Inspected all array accesses in `p2m.c:1-1477`: `d->arch.altp2m_eptp[i]`, `d->arch.altp2m_p2m[i]` (`p2m.c:110,112,145,147,936,938,1009,1011`), and `d->arch.nested_p2m[i]` (`p2m.c:1426,1446`). All use constant-bounded internal loop indices (`0 .. MAX_ALTP2M-1` / `0 .. MAX_NESTEDP2M-1`), not guest-supplied indices.
- Checked `gfn_lock_if` (`mm-locks.h:338-345`) called at `p2m.c:291`: emits `block_lock_speculation()` on the unlocked branch (XSA-453).
- Leads: none.

## c. Guest memory double fetch and copy helpers
- Checked `p2m.c:1-1477` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_*`: none exist in this chunk; all guest copies occur in upstream hypercall layers (`common/memory.c`, `arch/x86/hvm/dm.c`).
- Leads: none.

## d. Locking, lock order, RCU, teardown races, and UAF
- Checked `p2m_get_page_from_gfn` (`p2m.c:366-404`): slow path acquires `p2m` write lock (`p2m.c:399`) but calls `put_gfn(p2m->domain, ...)` (`p2m.c:401`), unlocking `hostp2m` instead of `p2m`.
- Checked `p2m_change_type_range` (`p2m.c:930-945`) and sibling altp2m loops (`p2m_change_entry_type_global`:104-119, `p2m_memory_type_changed`:139-154, `p2m_finish_type_change`:1003-1021): all walk `d->arch.altp2m_eptp[i]` and `d->arch.altp2m_p2m[i]` without `altp2m_list_lock(d)`, racing `p2m_destroy_altp2m_by_id` -> `p2m_reset_altp2m` -> `p2m_free_logdirty` (`rangeset_add_range`/`rangeset_remove_range` NULL deref).
- Checked `p2m_set_ioreq_server` / `p2m_get_ioreq_server` (`p2m.c:159-222`): serialized by `p2m->ioreq.lock`; `ioreq_server_destroy` pauses target domain before `xfree(s)` (`common/ioreq.c:719-734`).
- Checked `p2m_unlock_and_tlb_flush` (`p2m.c:269-278`) and `p2m_tlb_flush_sync` (`p2m.c:257-264`): `ept_sync_domain_prepare` sets `ept->invalidate` before lock release; `p2m_free_ptp` flushes synchronously under lock (`p2m.c:471`).
- Checked `p2m_remove_entry` (`p2m.c:523-582`) against unlocked caller `XENMEM_remove_from_physmap` (`common/memory.c:1641-1646`).
- Checked `p2m_flush_table_locked` (`p2m.c:1357-1399`), `p2m_flush_nestedp2m` (`p2m.c:1420-1433`), and `np2m_flush_base` (`p2m.c:1435-1457`): `MM_LOCK_ORDER_nestedp2m` (8) < `MM_LOCK_ORDER_p2m` (16); `nestedhvm_vmcx_flushtlb` sets `nv_p2m=NULL`/`stale_np2m=true`.
- Leads: `X43-0044-01`, `X43-0044-02`, `X43-0044-03`, `X43-0044-05`.

## e. Reference counts
- Checked `get_page_from_mfn_and_type` (`p2m.c:331-363`): checks `mfn_valid`, calls `get_page(page, d)` for RAM and `page_get_owner_and_reference` with `fdom != d` guard + `put_page` rollback for foreign pages (`p2m.c:351-359`).
- Checked `p2m_alloc_ptp` (`p2m.c:440-458`) and `p2m_free_ptp` (`p2m.c:460-476`): domain paging pool allocation/free balanced via `p2m->pages`.
- Checked M2P/P2M consistency and indirect xenheap page-freeing impact via `gnttab_unpopulate_status_frames` (`common/grant_table.c:1854-1909`) when `p2m_remove_entry` (`p2m.c:554`) or `p2m_add_page` (`p2m.c:734`) wipes M2P entries while P2M mappings stay active.
- Leads: `X43-0044-02`, `X43-0044-03`, `X43-0044-04`.

## f. Error paths leaving state half-updated
- Checked `p2m_add_page` (`p2m.c:638-794`): Loop 1 wipes M2P (`p2m.c:685`) before Loop 2 calls `p2m_remove_entry` (`p2m.c:733`); failure jumps to `goto out` (`p2m.c:734`), bypassing the M2P rollback loop (`p2m.c:753-780`).
- Checked `p2m_remove_entry` (`p2m.c:534-582`): loop 1 (`p2m.c:540`) skips `-EILSEQ` for holes, grants, and foreign mappings; loop 2 (`p2m.c:554`) wipes M2P without `!p2m_is_hole(t)` (unlike rollback at `p2m.c:574`); partial `p2m_set_entry` failure rolls back M2P at lines 571-579.
- Checked `set_typed_p2m_entry` (`p2m.c:1084-1124`): partial `p2m_set_entry` failure updates M2P/PoD for succeeded sub-pages.
- Checked `p2m_alloc_table` (`p2m.c:486-520`): unlocks `p2m` on all error exits.
- Leads: `X43-0044-02`, `X43-0044-03`, `X43-0044-04`.

## g. Hypercall continuations and preemption
- Checked loops in `p2m_set_entry` (`p2m.c:416`), `p2m_remove_entry` (`p2m.c:534,551,571`), `p2m_add_page` (`p2m.c:638,702,745,760`), `finish_type_change` (`p2m.c:967`), and `set_typed_p2m_entry` (`p2m.c:1098,1129`). All guest/stubdom-reachable callers bound iterations per call (`dm.c:426` caps `max_nr=256` with `hypercall_preempt_check`; `memory.c` caps `extent_order` at `domu_max_order=9` / `ptdom_max_order=12` and checks preemption between extents; `dm.c:287` checks preemption every 256 iterations).
- Checked `p2m_change_entry_type_global`, `p2m_memory_type_changed`, and `change_type_range`: backend operations mark at most O(512) L4/boundary entries.
- Leads: none.

## h. ASSERT()-only checks, BUG(), BUG_ON(), domain_crash(), and panic()
- Audited all 36 `ASSERT`/`BUG_ON`/`domain_crash` sites in `p2m.c:1-1477`.
- `p2m_put_gfn` (`p2m.c:326`) relies on `ASSERT(gfn_locked_by_me(p2m, gfn_x(gfn)))` which is compiled out in release builds (`CONFIG_DEBUG` off); when hit by `p2m_get_page_from_gfn` (`p2m.c:401`), lock mismatch silently underflows `hostp2m->defer_flush`/`recurse_count` and leaves `mm_lock_level` elevated until `_check_lock_level` hits release-build `BUG()` (`mm-locks.h:68`).
- `p2m_change_type_one` (`p2m.c:811`) has `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))`; verified `dm.c:allow_p2m_type_change` and all other callers cannot pass special types.
- `p2m_add_page` (`p2m.c:765,786`) and `set_typed_p2m_entry` (`p2m.c:1118,1141`) `BUG_ON` on `pod.entry_count < 0` hold `p2m_lock` continuously from count to decrement.
- `domain_crash(d)` sites (`p2m.c:318,678,891,912,1072`) only crash the owning/target domain `d`.
- Leads: `X43-0044-01`.

## i. Uninitialized data copied to a guest
- Checked all functions in `p2m.c:1-1477`: no structs are copied to guest memory from this chunk; out-parameters (`*t`, `*a`, `*page_order`, `*flags`) are internal kernel outputs initialized before use (`p2m_get_ioreq_server` sets `*flags`, `p2m_get_page_from_gfn` defaults NULL `t`/`a` to stack temporaries).
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked compat/PV/HVM/PVH paths: `p2m.c:1-1477` applies only to translated (HVM/PVH) domains (`paging_mode_translate(d)` checks in `p2m_remove_page`, `p2m_add_page`, `set_typed_p2m_entry`, `clear_mmio_p2m_entry`, `p2m_add_identity_entry`, `p2m_remove_identity_entry`); no 32-bit compat struct translation occurs here.
- Checked multi-vCPU interactions across `XENMEM_remove_from_physmap` + `XENMEM_add_to_physmap`/`GNTTABOP_map_grant_ref` (`p2m_remove_entry`), stubdom `XEN_DMOP_track_dirty_vram` vs `p2m_destroy_altp2m_by_id` (`p2m_change_type_range`), and Intel EPT vs AMD NPT TLB flushing (`p2m_free_ptp`, `p2m_unlock_and_tlb_flush`).
- Leads: `X43-0044-02`, `X43-0044-03`, `X43-0044-05`.

## k. XSM checks for stub domains and driver domains
- Audited XSM checks on all entry points reaching `p2m.c:1-1477`: `xsm_remove_from_physmap(XSM_TARGET)` (`memory.c:1633`), `xsm_add_to_physmap(XSM_TARGET)`, `xsm_grant_mapref(XSM_HOOK)`, `xsm_dm_op(XSM_DM_PRIV)` (`dm.c`), `xsm_map_gmfn_foreign(XSM_TARGET)` (`p2m.c:1903`), `xsm_domain_resource_map(XSM_DM_PRIV)` (`memory.c:1283`), domctl `XSM_PRIV` gates for `p2m_enable/disable_hardware_log_dirty` and `map/unmap_mmio_regions`. No missing XSM check lets a stubdom or driver domain reach dom0-only operations in this chunk.
- Leads: none.

## l. Chunk XSA history re-check
- Reviewed `xsa-history.tsv` and upstream `git log --grep="XSA-"` on `xen/arch/x86/mm/p2m.c` (XSA-11, 14, 22, 27, 30, 89, 125, 150, 173, 222, 288, 304, 378, 379, 384, 389, 400, 410, 453, 460, 480, 486, 535, 540).
- **XSA-389 (`74a11c43fd`, partial `p2m_set_entry` M2P rollback):** added rollback in `p2m_add_page` (`p2m.c:753-780`) and `p2m_remove_entry` (`p2m.c:571-579`), but left `p2m_add_page` line 734 (`goto out` on `p2m_remove_entry` failure) bypassing M2P rollback -> `X43-0044-04`.
- **XSA-384 (`eb6bbf7b30`) / XSA-486 (`02708d3b51`, grant v2 status-frame unpopulate/map race):** fixed the `xenmem_add_to_physmap_one` / `gnttab_unpopulate_status_frames` race, but in `r43`, `p2m_remove_entry` (`p2m.c:540,554`) still allows racing `XENMEM_remove_from_physmap` to clear M2P on a moved page (fixed later in upstream `b04114ae2d`, not backported to `r43`) -> `X43-0044-02`, `X43-0044-03`.
- **XSA-480 (`4bc2e5333a`, EPT sync flush before freeing paging pages):** added `p2m_tlb_flush_sync(p2m)` to `p2m_free_ptp` (`p2m.c:471`); `p2m_flush_table_locked` (`p2m.c:1396`) calls `d->arch.paging.free_page(d, pg)` directly without `p2m_tlb_flush_sync`, though its altp2m callers (`p2m_reset_altp2m`) pause all other domain vCPUs (`domain_pause_except_self`) and reinit EPT (`ept_p2m_init`) before unpausing (and altp2m/nestedhvm are off under Qubes defaults; previously tracked in `XF44-0124` as `X44-0124-03`).
- **XSA-453 (`03cf7ca23e`, speculative conditional locking):** `gfn_lock_if` (`p2m.c:291`) properly calls `block_lock_speculation()`.
- **XSA-535 (Qubes patches 508, 509):** touch `p2m.c:1881-2137` (outside this chunk's line range `1-1477`).
- Leads: `X43-0044-02`, `X43-0044-03`, `X43-0044-04`.
