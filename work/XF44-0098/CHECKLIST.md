# Bug-Class Checklist: X44-0098 (`xen/common/grant_table.c:2591-4073`)

Scope reviewed: tree `r44` (Xen 4.22.0 + Qubes `main` patches 501, 502, 1015), `xen/common/grant_table.c:2591-4073` (20 functions; 18 built, 2 not built on x86_64 under `CONFIG_HAS_GRANT_CACHE_FLUSH`). No verdicts or scores are recorded here; each entry lists what was checked, where, and any leads produced.

## a. Sizes, counts, and indices from a guest
- `acquire_grant_for_copy` (`2624, 2636-2645, 2833-2842`): checked `gref >= nr_grant_entries(rgt)` bounds check and `act->pin & GNTPIN_incr2oflow_mask(pin_incr)` 8-bit pin field overflow check. Checked `act->start` (15-bit bitfield at `382`) receiving `uint16_t sha2->sub_page.page_off` (`2833, 2841`): bit 15 is truncated for v2 sub-page grants, though v2 is disabled by Qubes patch 1015 (`GNTTAB_MAX_VERSION 1`) and `gnttab_copy_buf` still enforces `PAGE_SIZE` bounds (`3080-3085`).
- `gnttab_copy_buf` (`3080-3102`): checked `op->source.offset`, `op->dest.offset`, `op->len`, `src->ptr.offset`, `src->len`, `dest->ptr.offset`, `dest->len` — all `uint16_t` (`public/grant_table.h:443-457`), promoted to `int` in additions so `offset + len` cannot overflow before comparing against `PAGE_SIZE` and sub-page bounds.
- `gnttab_set_version` (`3234-3239, 3253-3254`): checked `op.version` restricted to `{1, 2}` and v2 blocked when `gt->max_version == 1`; loop bounded by `nr_grant_entries(gt)`.
- `gnttab_get_status_frames` (`3392, 3424, 3433`): checked `count != 1`, `op.nr_frames > nr_status_frames(gt)`, and `int i` loop counter bounded by `nr_status_frames(gt)` (well below `INT_MAX`).
- `swap_grant_ref` (`3497-3508`) and `gnttab_swap_grant_ref` (`3572-3575`): checked `ref_a`/`ref_b < nr_grant_entries(gt)`; `int i < count` in `gnttab_swap_grant_ref` is bounded because `do_grant_table_op` (`3714`) rejects `(int)count < 0`.
- `do_grant_table_op` (`3714-3718, 3803, 3872-3877`): checked `(int)count < 0`, `opaque_in` mask check, and `count - rc` continuation arithmetic.
- `gnttab_release_mappings` (`3904-3928, 4021-4022`): checked backwards `handle = gt->maptrack_limit` loop, `MAPTRACK_PER_PAGE` modulo boundary (`256` entries/page), and final `maptrack[0]` free (including `maptrack_limit == 0`).
- `grant_table_warn_active_grants` (`4041-4042`): checked `ref` iteration bounded by `nr_grant_entries(gt)`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `acquire_grant_for_copy` (`2624-2656`): checked `shared_entry_header()` (`330, 335`) executes `block_speculation()` before indexing `shared_v1`/`shared_v2`/`active`/`status`, and `evaluate_nospec(rgt->gt_version == 1)` guards v1/v2 dispatch (`2647`).
- `gnttab_copy_buf` (`3105`): checked `block_speculation()` follows all offset/length checks prior to `memcpy`.
- `swap_grant_ref` (`3511, 3533`): checked `block_speculation()` follows `ref_a`/`ref_b` bounds checks and `evaluate_nospec(gt->gt_version == 1)` guards v1/v2 dispatch.
- `gnttab_get_status_frames` (`3424-3436`): noted no `block_speculation()` or `array_index_nospec()` between `op.nr_frames > nr_status_frames(gt)` and the `for ( i = 0; i < op.nr_frames; i++ )` loop calling `gnttab_status_gfn(d, gt, i)` (`gt->status[i]`). `i` starts at `0` rather than an arbitrary guest offset, `gt->status` is zero-initialized (NULL under Qubes v1 defaults), and `__copy_to_guest_offset` runs each iteration with `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`.
- `gnttab_release_mappings` (`3929, 3950`): `maptrack_entry()` uses `array_index_nospec(e, t->maptrack_limit)` (`303`); `shared_entry_header()` uses `block_speculation()`.
- Leads produced: none.

## c. Guest memory double-fetch, private copies, and `__copy_*` / `guest_handle_okay`
- `acquire_grant_for_copy`: checked `barrier()` after loading `trans_domid` and `trans_gref` (`2675-2678`); v1 caches `gfn = shared_entry_v1(rgt, gref).frame` once (`2804`); v2 re-reads `sha2->full_page.frame` / `sha2->sub_page.frame` (`2816/2820`, `2827/2831`) solely for debug-only `act_set_gfn()` (compiled out under release `NDEBUG`), and re-reads `shah->flags` between `2659`, `_set_status_v2` (`839, 879`), and `2814` without bypassing ownership or bounds checks.
- `gnttab_set_version` (`3285-3332`): checked v2->v1 re-reads `shared_entry_v2(gt, i)` for reserved entries `0..7` between validation (`3287-3290`) and preservation (`3313-3320`); affects only caller's own shared grant table entries and v2 is disabled in Qubes.
- `__copy_*` vs `guest_handle_okay` audit across the entire chunk:
  - `gnttab_copy` (`3185, 3205`): `__copy_from_guest` / `__copy_field_to_guest` guarded by `guest_handle_okay(copy, count)` in `do_grant_table_op` (`3798`) and internal `nat.copy` in `compat_grant_table_op` (`common/compat/grant_table.c:113, 275`).
  - `gnttab_set_version` (`3230, 3375`): `copy_from_guest` validates `uop` before `__copy_to_guest`.
  - `gnttab_get_status_frames` (`3395, 3402, 3436, 3448`): `copy_from_guest` validates `uop` before `__copy_field_to_guest`; `guest_handle_okay(op.frame_list, op.nr_frames)` validates `frame_list` before `__copy_to_guest_offset`.
  - `gnttab_get_version` (`3461, 3479`): `copy_from_guest` validates `uop` before `__copy_field_to_guest`.
  - `gnttab_swap_grant_ref` (`3579, 3582`): guarded by `guest_handle_okay(swap, count)` in `do_grant_table_op` (`3833`).
  - `do_grant_table_op` (`3728, 3744, 3760, 3782, 3798, 3833`): every sub-op using `__copy_*` is preceded by `guest_handle_okay(..., count)`.
- Leads produced: none.

## d. Locking, lock drops, RCU, teardown races, and use-after-free
- `acquire_grant_for_copy` (`2622-2792`): checked `grant_read_lock(rgt)` -> `active_entry_acquire(rgt, gref)` ordering, lock drop around recursive transitive call (`2711-2721`) and retry cleanup (`2755-2767`) protected by `nr_v2_ops`. Noted a v2-only lock-drop race: two concurrent transitive callers with `old_pin == 0` both set `rd`'s `*status` via `_set_status_v2` and drop locks; if one fails and runs `reduce_status_for_pin` (`2727`) while `act->pin == 0` (or if `rd` runs `swap_grant_ref` while `act->pin == 0`), `rd`'s `*status` flags are cleared while the succeeding caller subsequently increments `act->pin` without re-setting `*status`. Unreachable under Qubes defaults (v2 disabled by patch 1015) and `td`'s page ref and status entry remain intact.
- `gnttab_copy_lock_domain` / `gnttab_copy_unlock_domains` / `gnttab_copy_lock_domains` / `gnttab_copy_one` / `gnttab_copy`: checked RCU domain locking and that `gnttab_copy_release_buf` always precedes `gnttab_copy_unlock_domains` (`3126-3128, 3213-3215`).
- `swap_grant_ref` (`3494-3563`): checked `grant_write_lock(gt)` excludes concurrent `active_entry_acquire`, and `ref_a == ref_b` returns early (`3514`) before acquiring `act_a`/`act_b`.
- `gnttab_release_mappings` (`3887-4027`) + `domain_teardown` (`xen/common/domain.c:712, 1327`) + `domain_relinquish_resources` (`xen/arch/x86/domain.c:2483, 2489`): checked teardown ordering against assigned PCI devices and IOMMU/P2M mappings. `gnttab_release_mappings()` drops foreign page/type references and clears `GTF_reading|GTF_writing` in `rd` while `d`'s `p2m_grant_map_rw`/`p2m_grant_map_ro` (HVM/PVH shared EPT or IOMMU) and 1:1 `iommu_legacy_map` (PV `GNTMAP_device_map`) entries remain live and before `pci_release_devices(d)` and `iommu_free_pgtables(d)` execute.
- `grant_table_warn_active_grants` (`4039-4070`): checked `grant_read_lock(gt)` -> per-entry `active_entry_acquire/release`.
- Leads produced: `X44-0098-01`.

## e. Reference counts (pages, domains, RCU, grant map counts, `nr_v2_ops`)
- `acquire_grant_for_copy` (`2696-2909`): audited `*page` refcounts, `td` RCU locks (kept on transitive success and matched in `release_grant_for_copy:2588`), `rgt->nr_v2_ops` inc/dec pairs (`2711, 2725, 2762, 2791, 2848`, matched by `release_grant_for_copy:2575`), and `act->pin` updates across all error and retry paths.
- `gnttab_copy_lock_domains` / `gnttab_copy_claim_buf` / `gnttab_copy_release_buf` / `gnttab_copy_one` / `gnttab_copy`: audited RCU domain refs, grant pins, `PGT_writable_page` typecounts, page refs, and `map_domain_page` mappings on every failure path (including `get_page_type` failure at `3046-3054`, cleaned up at `3199-3200` and `3213-3214`).
- `gnttab_get_status_frames` (`3405-3447`), `gnttab_get_version` (`3464-3477`), `swap_grant_ref` (`3488-3563`): verified balanced `rcu_lock_domain_*` / `rcu_unlock_domain` on all exit paths.
- `_cache_flush` (`3622-3627`, not built on x86_64): noted ARM-only page ref leak when `owner != NULL && !owner->grant_table` (fixed later upstream in `d543746a48`); compiled out under x86_64 Qubes config (`CONFIG_HAS_GRANT_CACHE_FLUSH` unset).
- `gnttab_release_mappings` (`3956-4006`): verified 1-to-1 balance of `put_page`, `put_page_type`, `put_page_and_type`, `act->pin` decrements, and `rcu_unlock_domain(rd)` against `map_grant_ref` (`1192-1230`), with premature timing before `pci_release_devices`/`iommu_free_pgtables` captured under `X44-0098-01`.
- Leads produced: `X44-0098-01`.

## f. Error paths leaving state half-updated
- `acquire_grant_for_copy`: checked `unlock_out_clear` (`2899-2900`), `2723-2731`, `2747-2772`, and `2850-2862`; `*page` is always reset to `NULL` on error and `act->pin` is only incremented at `2889` after all checks succeed. Debug-only `act_set_gfn` (`2809, 2820, 2831`) writes `act->gfn` before the `2850` mismatch check on ro->rw upgrade, but is compiled out in release builds (`#ifndef NDEBUG`).
- `gnttab_copy_claim_buf` (`3046-3056`): leaves `buf->page`/`buf->have_grant` set with `buf->virt == NULL` when `get_page_type` fails; verified `gnttab_copy_buf_valid` (`3069`, patch 501) rejects `!b->virt` and `gnttab_copy` (`3197-3201, 3213-3214`) unconditionally calls `gnttab_copy_release_buf`.
- `gnttab_set_version` (`3270-3273, 3335-3337`): `gnttab_populate_status_frames` frees newly allocated pages on `-ENOMEM`; `gnttab_unpopulate_status_frames` runs before clearing shared pages or changing `gt->gt_version`.
- `gnttab_release_mappings` (`3912-3925`): updates `gt->maptrack_limit` and frees the trailing maptrack page only after finishing all entries in that page, so `-ERESTART` resumes cleanly without double-processing or leaking pages.
- Leads produced: none.

## g. Hypercall continuations and preemption
- `gnttab_copy` (`3177-3196`) + `do_grant_table_op` (`3793-3807, 3869-3878`): checked per-op `hypercall_preempt_check()` (after `i > 0`), `ERESTART` return `count - i` (non-zero even when `i == 0`), handle advance by `count - rc`, and `count - (count - rc)` remaining count passed to `hypercall_create_continuation`.
- `gnttab_swap_grant_ref` (`3575-3585`) + `do_grant_table_op` (`3828-3842, 3869-3878`): checked per-op preemption returning `i` (`1 <= i < count`), handle advance by `rc`, and remaining `count - rc`.
- `gnttab_set_version` (`3254-3264, 3340-3341`): loops over `nr_grant_entries(gt)` (up to `2048 * 512 = 1,048,576` under Qubes's `gnttab_max_frames=2048`) without preemption, but unreachable under Qubes defaults (`gt->max_version == 1` returns early at `3238` or `3244`).
- `gnttab_release_mappings` (`3912-3925`): preempts once per maptrack page (`256` entries) returning `-ERESTART`, resumed via `PROG_gnttab_mappings` in `domain_teardown`; this preemption widens the DMA window in `X44-0098-01` (up to `4096` maptrack frames / `1,048,576` entries under Qubes's `gnttab_max_maptrack_frames=4096`).
- `grant_table_warn_active_grants` (`4042-4064`): loops over `nr_grant_entries(gt)` without preemption; dom0-only `XEN_DOMCTL_soft_reset` path.
- Leads produced: `X44-0098-01` (preemption widens teardown window).

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- `acquire_grant_for_copy`: `ASSERT(act->domid == ldom)` (`2864`, already enforced at `2637`); `ASSERT(mfn_valid(act->mfn))` (`2868`, guaranteed because `act->mfn` only comes from `get_paged_frame` returning a valid `*page`). Note: callee `get_paged_frame` (`515`, outside chunk) has `ASSERT_UNREACHABLE()` on `-EPERM` from `p2m_mmio_direct`, which compiles out in Qubes release builds (`CONFIG_DEBUG` unset) and falls through to `GNTST_bad_page`.
- `do_grant_table_op`: `ASSERT(rc <= 0)` (`3774, 3812`), `ASSERT(rc < count)` (`3874`), `ASSERT((opaque_out & GNTTABOP_CMD_MASK) == 0)` (`3875`) — all invariants verified against every sub-op return path.
- `gnttab_release_mappings`: `BUG_ON(!d->is_dying)` (`3899`, guaranteed by `domain_kill`/`domain_teardown`); `BUG_ON(!(act->pin & GNTPIN_*_mask))` (`3962, 3970, 3980, 3988`, guaranteed by 1-to-1 pin/maptrack invariants in `map_grant_ref`/`unmap_common`).
- `gnttab_set_version` -> `gnttab_unpopulate_status_frames` (`1875, 1890`, outside chunk): `domain_crash(d)` affects only the calling translated domain itself and is unreachable under Qubes v1-only defaults.
- Leads produced: none.

## i. Uninitialized data or struct padding copied to a guest
- `gnttab_copy` (`3205`): uses `__copy_field_to_guest(uop, &op, status)` — writes only `int16_t status`.
- `gnttab_set_version` (`3375`): `__copy_to_guest(uop, &op, 1)` on `struct gnttab_set_version { uint32_t version; }` (no padding).
- `gnttab_get_status_frames` (`3436, 3448`): writes `uint64_t gmfn` array elements and `__copy_field_to_guest(uop, &op, status)` only.
- `gnttab_get_version` (`3479`): uses `__copy_field_to_guest(uop, &op, version)` — writes only `uint32_t version` (does not copy `uint16_t pad`).
- `gnttab_swap_grant_ref` (`3582`): uses `__copy_field_to_guest(uop, &op, status)` — writes only `int16_t status`.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Compat (`xen/common/compat/grant_table.c`, active under `CONFIG_COMPAT=y` for 32-bit HVM guests): checked `compat_grant_table_op` for all chunk ops: `GNTTABOP_copy` (`253-296`, translates union `ref`/`gmfn` by `flags`, caps batch `n` to `COMPAT_ARG_XLAT_SIZE`, handles positive `rc = n - done` accurately), `GNTTABOP_get_status_frames` (`298-331`, checks `count == 1` and `compat_handle_okay` on `frame_list`), and direct pass-through to `do_grant_table_op` (`138`) for layout-identical `set_version`, `get_version`, `swap_grant_ref`.
- PV vs HVM/PVH differences: checked `gnttab_release_host_mappings(d)` (`arch/x86/include/asm/grant_table.h:64` = `paging_mode_external(d)`), which causes `gnttab_release_mappings()` to drop `GNTMAP_host_map` page/type refs immediately for HVM/PVH domains (including PCI-passthrough driver domains like `sys-net`/`sys-usb`) while P2M/EPT/IOMMU mappings remain active (`X44-0098-01`). For PV domains (`!paging_mode_external(d)`), `GNTMAP_host_map` page refs wait for PV page-table teardown, while `GNTMAP_device_map` refs are still dropped immediately in `gnttab_release_mappings()` without `iommu_legacy_unmap()`.
- Concurrent vCPUs: checked multi-vCPU races in `acquire_grant_for_copy`, `gnttab_set_version`, `swap_grant_ref`, and `gnttab_copy`; `gnttab_release_mappings` runs after `domain_pause(d)` (vCPUs stopped, but passthrough PCI device DMA is NOT stopped).
- Leads produced: `X44-0098-01`.

## k. XSM checks (dummy policy, stub domains, driver domains)
- `gnttab_copy_lock_domains` (`2966`): calls `xsm_grant_copy(XSM_HOOK, src->domain, dest->domain)` (permitted under dummy XSM because actual page access requires either a valid grant from `rd` to `current->domain` or `ptr->domid == DOMID_SELF` enforced by Qubes patch 502 at `3026`).
- `gnttab_get_status_frames` (`3411`): calls `xsm_grant_setup(XSM_TARGET, current->domain, d)` — allows self, stubdom targeting its HVM guest, or dom0; returns only `d`'s status frame GFNs (empty under v1).
- `gnttab_get_version` (`3468`): calls `xsm_grant_query_size(XSM_TARGET, current->domain, d)` — allows self, stubdom targeting its HVM guest, or dom0; returns only `gt_version`.
- `gnttab_set_version` (`3224`) and `swap_grant_ref` (`3488`): operate strictly on `current->domain` only.
- `gnttab_release_mappings` (`3887`) and `grant_table_warn_active_grants` (`4030`): reachable only through dom0 `domctl` (`XEN_DOMCTL_destroydomain`, `XEN_DOMCTL_soft_reset`).
- Leads produced: none.

## l. Chunk XSA history re-check
Checked all XSAs in `xsa-history.tsv` and upstream git history touching lines `2591-4073` of `xen/common/grant_table.c`:
- **XSA-380 (`b1ee10be56`, `gnttab_release_mappings` preemption):** Moved `gnttab_release_mappings(d)` from after `domain_relinquish_resources(d)` into `domain_teardown(d)` (`PROG_gnttab_mappings`) ahead of `evtchn_destroy(d)` and `domain_relinquish_resources(d)` (`pci_release_devices`, `iommu_free_pgtables`). Preemption itself works cleanly, **but the move introduced the teardown-ordering DMA UAF window documented in `X44-0098-01`**.
- **XSA-501 / XSA-502 (Qubes patches `0501` & `0502`, commits `266df0688c`, `cd4d68f86c`, `e0a0823ee0`):** Re-verified `gnttab_copy_buf_valid()` (`3065-3074`) checks `!b->virt`, `b->have_grant != has_gref`, and matching union field (`u.ref` vs `u.gmfn`), and `gnttab_copy_claim_buf()` (`3026-3027`) checks `ptr->domid != DOMID_SELF` on every frame claim; fix is complete.
- **XSA-230 / XSA-236 / XSA-268 / XSA-284 / XSA-384 / XSA-402 / XSA-500 (`acquire_grant_for_copy`, `gnttab_copy`, `gnttab_set_version`, `gnttab_get_status_frames`):** Re-verified pin/status fixups (`b066d57183`, `6e2a4c7356`), `ERESTART` continuation adjustment (`d6f22d5d9e`), `nr_v2_ops` version-change guard (`96dfeb4177`), active-entry consistency checks on already-pinned copies (`61b0a59ce2`), `gnttab_copy_one` zero-length fast path (`a4a790f432`), transitive lock-drop error path (`6e3aab858e`), and `gnttab_get_status_frames` capacity check (`ec820035b8`). Fixes are complete for v1 (Qubes default); noted minor residual v2-only status-flag race in `acquire_grant_for_copy` (`2727`) under class d.
- **XSA-232 / XSA-519 / XSA-520 / `d543746a48` (`_cache_flush` / `gnttab_cache_flush`):** Guarded by `#ifdef CONFIG_HAS_GRANT_CACHE_FLUSH` (`3589-3701`, `3844-3861`, commit `5642a6055c`), not built on x86_64.
- Leads produced: `X44-0098-01`.
