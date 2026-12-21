# Bug-Class Checklist — X43-0033 (`r43`, `xen/common/grant_table.c:1-1405`)

All 37 functions in `xen/common/grant_table.c:1-1405` were checked across classes `a`–`l`.
Scope note check (`scope.tsv` class `G`): `xen/common/grant_table.c` is guest-reachable via `do_grant_table_op` and `hvm_grant_table_op`, with three finer boundaries inside lines 1–1405 under Qubes 4.3 defaults: (1) boot/runtime parameter parsers (116–230) are boot/`XSM_PRIV` dom0-only; (2) grant table v2 paths (`_set_status_v2`, v2 branches in `shared_entry_header`, `nr_grant_entries`, `map_grant_ref`) are disabled by Qubes patch 1015 (`GNTTAB_MAX_VERSION 1`); (3) `grant_map_exists` (`GNTTABOP_cache_flush`) is rejected for HVM/PVH by `hvm_grant_table_op` (`xen/arch/x86/hvm/hypercall.c:57`) and reachable only by PV domains (including PV64 stub domains `<name>-dm`).

## a. Sizes, counts, and indices from a guest
- Checked `num_act_frames_from_sha_frames` (437–446), `grant_to_status_frames` (484–487), and `status_to_grant_frames` (489–492) and all callers (`grant_table_init:2037,2058`, `gnttab_setup_table:2112,2129`, `gnttab_grow_table:1936,1975`, `gnttab_get_status_frame_mfn:4166–4177`): guest-supplied frame counts are bounded by dom0-configured `max_grant_frames` (Qubes default 2048 via `xen.spec.in:773,783`) or validated with round-trip overflow check `grant_to_status_frames(nr_grant) != nr_status` (4173, rejecting all `nr_status >= 2^21`).
- Checked `nr_grant_entries` (714–741): `nr_grant_frames <= max_grant_frames`, no 32-bit shift overflow under dom0 limits.
- Checked `get_maptrack_handle` (634–711): `nr_maptrack_frames(lgt) < lgt->max_maptrack_frames` (654) bounds `lgt->maptrack[]` and `maptrack_limit` (`max_maptrack_frames` default 4096 in Qubes).
- Checked `map_grant_ref`: `ref >= nr_grant_entries(rgt)` (1074), per-byte 8-bit `act->pin` overflow guard `GNTPIN_incr2oflow_mask(pin_incr)` (374–378, 1089, capping each counter at 128), and 31-bit radix-tree refcount overflow guard `++node.cnt.rd`/`++node.cnt.wr` (1269–1275).
- Checked `gnttab_map_grant_ref` (1384–1405): `int i < count` is bounded by `do_grant_table_op:3709` (`(int)count < 0` rejected).
- Checked `grant_map_exists` (950–984): `*cur_ref + (1 << 12)` wraps to 0 only when `*cur_ref == 0xfffff000`, giving `max_iter = 0` and returning `ERR_PTR(-EINVAL)`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `maptrack_entry` (302–304): uses `array_index_nospec(e, t->maptrack_limit) / MAPTRACK_PER_PAGE`; second index `(e) % MAPTRACK_PER_PAGE` is masked to `< 256`.
- Checked `shared_entry_header` (324–343) and `nr_grant_entries` (714–741): use `block_speculation()` before dereference/return.
- Checked `_set_status` (922) and `map_grant_ref` (1083, 1100, 1114, 1351, 1360): use `shared_entry_header` (`block_speculation()`) before `active_entry_acquire` (1084) and `evaluate_nospec(rgt->gt_version == 1)` on version branches.
- Checked `grant_map_exists` (965–975): `*cur_ref` is guest-controlled (`cmd & GNTTABOP_ARG_MASK` from `do_grant_table_op:3702`). Loop check `for ( ref = *cur_ref; ref < max_iter; ref++ )` (967) immediately calls `active_entry_acquire(rgt, ref)` (969 -> `_active_entry(rgt, ref)` = `rgt->active[ref / 128][ref % 128]`) with no `block_speculation()` or `array_index_nospec()`, unlike sibling callers (`map_grant_ref:1083`, `unmap_common:1488`, `acquire_grant_for_copy:2630`, `swap_grant_ref:3508`).
- Leads: `X43-0033-03`.

## c. Double fetch and guest memory access (`copy_from_guest`, `__copy_*`, `guest_handle_okay`)
- Checked `gnttab_map_grant_ref` (1395, 1400): `__copy_from_guest_offset` and `__copy_to_guest_offset` are guarded by `guest_handle_okay(map, count)` in `do_grant_table_op:3723`; `map_grant_ref` operates on stack copy `op`.
- Checked `_set_status_v1` (770, 808): single `ACCESS_ONCE(*raw_shah)` snapshot updated via bounded (5 retries) `guest_cmpxchg`.
- Checked `_set_status_v2` (839, 877, 879): intentional Dekker write-barrier-recheck protocol (disabled under Qubes defaults).
- Checked `map_grant_ref` (1114–1116, 1137): reads `gfn` once into local variable before `get_paged_frame`; `cache_flags` (1137) is masked to `GTF_PAT | GTF_PWT | GTF_PCD` and passed only on the IOMEM path (1182).
- Leads: none.

## d. Locking, lock order, dropped locks, RCU, and teardown races
- Checked lock wrappers (410–428), `active_entry_acquire`/`release` (458–479), and maptrack freelist locking (538–711): `get_maptrack_handle` drops `lgt->maptrack_lock` before taking `curr->maptrack_freelist_lock` (659/670, 703/705) and orders `lgt->maptrack[]` write before `maptrack_limit` via `smp_wmb()` (700); `steal_maptrack_handle` holds at most one vCPU freelist lock at a time; `map_grant_ref` drops `rgt` read lock (1140) before taking `lgt` write lock (1256) and releases `rgt` read lock (1377) before `put_maptrack_handle` (1379).
- Checked `rcu_lock_domain_by_id(op->dom)` (1044) against `domain.c`: `grant_table_init` precedes `domain_hash` insertion and `grant_table_destroy` follows RCU grace period, so `rd->grant_table` is non-NULL; every exit path calls `rcu_unlock_domain(rd)`.
- Checked state reused across `grant_read_unlock(rgt)` (1140) -> `grant_read_lock(rgt)` (1349) in `map_grant_ref`:
  - `shah` (computed at 1083) is never recomputed on v2->v1 version switch for reserved refs (`1 <= ref < 8`), so `status = &shah->flags` (1361) points to `shared_entry_v1(rgt, 2 * ref).flags` instead of `ref`.
  - `(rgt->gt_version == 1) != (status == &shah->flags)` (1351) misses a v2->v1->v2 version cycle where `gnttab_unpopulate_status_frames` freed the xenheap status page, leaving `status` dangling into freed memory.
- Leads: `X43-0033-01`, `X43-0033-02`.

## e. Reference counts (pages, domains, RCU, grant pin/maptrack/IOMMU counts)
- Checked `get_paged_frame` (505–532): `check_get_page_from_gfn` drops its page ref on error; `p2m_is_foreign` branch calls `put_page(*page)` and clears `*page = NULL`.
- Checked `map_grant_ref` `refcnt`, `typecnt`, `act->pin`, `lgt->maptrack_tree`, and `handle` across all paths (`host_map`, `device_map`, both, `owner == dom_io`, `owner == rd`, `ld == rd` self-grant, and `undo_out`): `get_maptrack_handle` is paired with `put_maptrack_handle` on every error path (1379); `gnttab_host_mapping_get_page_type` matches `unmap_common_complete:1656` and `gnttab_release_mappings:3985`; `maptrack_tree` rollback (1295–1306) restores or deletes slots on `iommu_legacy_map` error.
- Checked `map_grant_ref` `undo_out` (1337–1348): `replace_grant_host_mapping()` (1339) ignores errors before `put_page_type` (1344), `put_page` (1347), and `act->pin -= pin_incr` (1368), dropping page/type/grant references while a live PV L1 PTE can remain in a detached pinned L1 page table.
- Leads: `X43-0033-04`.

## f. Error paths leaving state half-updated
- Checked `get_maptrack_handle` allocation and steal error paths (657–678): sentinel setup leaves a valid 1-entry freelist if the second steal fails.
- Checked `_set_status_v1` (783–820) and `_set_status_v2` (847–905): failed checks leave no stray `GTF_reading`/`GTF_writing` bits set.
- Checked `map_grant_ref` `unlock_out_clear` (1121 -> 1370) and `undo_out` (1336–1380): `undo_out` leaves half-reverted state in three cases — ignored `replace_grant_host_mapping()` failure (1339), stale `shah` leaving `ref` flags stuck and corrupting `2 * ref` on v2->v1 (1361), and dangling `status` on v2->v1->v2 (1351).
- Leads: `X43-0033-01`, `X43-0033-02`, `X43-0033-04`.

## g. Hypercall continuations and preemption
- Checked `gnttab_map_grant_ref` (1390–1402): calls `hypercall_preempt_check()` per entry when `i > 0`; `do_grant_table_op:3726–3730,3869–3870` advances `uop` and decrements `count` accurately.
- Checked `grant_map_exists` (965–981): bounds each pass to 4096 entries (`1 << GNTTABOP_CONTINUATION_ARG_SHIFT`), updates `*cur_ref`, and returns `NULL` so `gnttab_cache_flush:3686` checks `hypercall_preempt_check()`. Guest-supplied `*cur_ref` lacks speculative hardening before array indexing (see class `b`).
- Leads: `X43-0033-03`.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all assertions in lines 1–1405:
  - `shared_entry_header:339` and `nr_grant_entries:737`: `ASSERT_UNREACHABLE()` unreachable because `gt_version` is initialized to 1 (`grant_table_init:2026`) and restricted to 1 or 2 (`gnttab_set_version:3232`).
  - `GNTPIN_incr2oflow_mask:375`: `ASSERT` always satisfied by `map_grant_ref:1021–1026`.
  - `map_grant_ref:1278`: `ASSERT_UNREACHABLE()` unreachable because `grant_write_lock(lgt)` serializes `radix_tree_insert` and `radix_tree_lookup_slot`.
  - `get_paged_frame:515`: `default: ASSERT_UNREACHABLE();` is reachable when `check_get_page_from_gfn()` returns `-EPERM` (`xen/common/memory.c:1950–1955`) for a `p2m_mmio_direct` GFN in an HVM/PVH driver domain (e.g. `sys-net`, `sys-usb`).
- Leads: `X43-0033-05`.

## i. Uninitialized data copied to a guest
- Checked `gnttab_map_grant_ref` (1388–1401): `struct gnttab_map_grant_ref` (32 bytes, `include/public/grant_table.h:326–336`) has no padding holes and is fully initialized by `__copy_from_guest_offset` before `map_grant_ref` writes `status`, `handle`, and `dev_bus_addr` (`mfn_to_maddr(mfn)`, part of the `GNTTABOP_map_grant_ref` ABI used by `GNTTABOP_cache_flush`).
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `xen/common/compat/grant_table.c:21–23,59–61`: `CHECK_gnttab_map_grant_ref` and `CHECK_gnttab_cache_flush` confirm layout identity with 64-bit structs, so `compat_grant_table_op` routes straight to `do_grant_table_op` (32-bit HVM guests; `CONFIG_PV32` is off in Qubes).
- Checked PV vs HVM/PVH differences: `gnttab_flush_tlb` (432), `map_grant_ref:1035` (blocks `device_map`/`application_map`/`contains_pte` for HVM/PVH), `map_grant_ref:1164` (blocks IOMEM for HVM/PVH), `gnttab_host_mapping_get_page_type` (1213), `gnttab_need_iommu_mapping` (1246, PV+IOMMU only), `hvm_grant_table_op` (blocks `GNTTABOP_cache_flush` for HVM/PVH, leaving PV64 stubdoms able to reach `grant_map_exists`), and `p2m_mmio_direct` (`get_paged_frame:515`, HVM/PVH driver domains).
- Checked multi-vCPU interactions: concurrent vCPU calls to `GNTTABOP_set_version` or PV L2 `mmu_update` during `map_grant_ref` drive leads `X43-0033-01`, `X43-0033-02`, and `X43-0033-04`.
- Leads: `X43-0033-01`, `X43-0033-02`, `X43-0033-03`, `X43-0033-04`, `X43-0033-05`.

## k. XSM checks
- Checked `map_grant_ref:1051` (`xsm_grant_mapref(XSM_HOOK, ld, rd, op->flags)`) and boot/runtime param parsers (`xsm_hypfs_op(XSM_PRIV)` at `hypfs.c:686`, `xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`). Under Qubes defaults (`# CONFIG_XSM is not set`), dummy XSM permits `XSM_HOOK` and blocks `XSM_PRIV` for non-dom0; grant mapping access is controlled by `rd` naming `ld->domain_id` in its shared grant entry.
- Leads: none.

## l. Chunk XSA history
- Checked `xsa-history.tsv` and upstream `git log -L 1,1405:xen/common/grant_table.c` (including XSA-218/222/224/226/228/230/232/236/255/268/284/287/295/316/318/379/380/382/384/385/394/402/411/448/453/486/500/501/517/519/520/523/540):
  - XSA-501 (`96dfeb4177`, version-change races in `map_grant_ref:1351–1365`) is present in `r43`, but XSA-517 (`e0a0823ee0`, v2->v1->v2 status frame UAF) is missing in `r43` and `r44` (`X43-0033-02`), AND both XSA-501 and XSA-517 failed to recompute `shah` on v2->v1, leaving `&shah->flags` pointing to entry `2 * ref` even in upstream `HEAD` (`X43-0033-01`).
  - XSA-275 / Spectre v1 hardening in `grant_table.c` added `block_speculation()` / `array_index_nospec()` to `maptrack_entry`, `shared_entry_header`, `nr_grant_entries`, `map_grant_ref`, `unmap_common`, `acquire_grant_for_copy`, and `swap_grant_ref`, but missed `grant_map_exists:967–969` (`X43-0033-03`).
  - Commit `95906bf0f0` added `replace_grant_host_mapping()` to `map_grant_ref:1339` without checking its return value on the assumption that only crashing IOMMU errors reached `undo_out`, which subsequent `maptrack_tree` error paths broke (`X43-0033-04`).
  - XSA-378 (`753cb68e65`) added `-EPERM` return for `p2m_mmio_direct` in `check_get_page_from_gfn()` without updating `get_paged_frame:506–520` (`X43-0033-05`).
- Leads: `X43-0033-01`, `X43-0033-02`, `X43-0033-03`, `X43-0033-04`, `X43-0033-05`.
