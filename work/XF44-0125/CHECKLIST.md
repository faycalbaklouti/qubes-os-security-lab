# Chunk X44-0125 Bug-Class Checklist (`xen/arch/x86/mm/p2m.c:1499-2267`, tree `r44`)

## `scope.tsv` reachability-note check

`scope.tsv` records for `r44` `xen/arch/x86/mm/p2m.c`:
`memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`

Checked against the code for the functions in `p2m.c:1499-2267`:
- `XENMEM_add_to_physmap` and `XENMEM_add_to_physmap_batch` (`xen/common/memory.c:980,1031,1156`) reach `xenmem_add_to_physmap_one()` (`p2m.c:1992`) for every HVM/PVH qube targeting itself and every PV64 stub domain targeting its HVM qube (`xatp_permission_check()`, `memory.c:1257`, `XSM_TARGET`).
- `XEN_DMOP_relocate_memory` (`xen/arch/x86/hvm/dm.c:576`), `XEN_DMOP_track_dirty_vram` (`dm.c:459` -> `hap.c:127` -> `p2m_log_dirty_range()`, `p2m.c:2192`), and `XEN_DOMCTL_memory_mapping` (`xen/common/domctl.c:467,479` -> `map_mmio_regions()` / `unmap_mmio_regions()`, `p2m.c:1713,1748`) are also reached from a PV64 stub domain on its target HVM qube (`XSM_DM_PRIV`); the `scope.tsv` note omits `dm_op` and `XEN_DOMCTL_memory_mapping`.
- Precision correction on `XENMEM_access_op`: while `xsm_mem_access(XSM_DM_PRIV, d)` (`xen/common/mem_access.c:50`) permits a stub domain on its target HVM qube, `mem_access_memop()` next checks `if ( unlikely(!vm_event_check_ring(d->vm_event_monitor)) ) goto out;` (`xen/common/mem_access.c:55`), returning `-ENODEV` before calling `p2m_set_mem_access*()` -> `xenmem_access_to_p2m_access()` (`p2m.c:2221`). Enabling `d->vm_event_monitor` requires `XEN_DOMCTL_vm_event_op` (`xen/common/vm_event.c:705`, `XSM_PRIV`, dom0 only), which Qubes OS does not enable by default.
- Nested p2m (`nestedhvm_enabled(d)`, `p2m.c:1500-1681`) and `altp2m` (`d->nr_altp2m`, `xen/arch/x86/hvm/hvm.c:4627`) are off under Qubes OS defaults, matching `scope.tsv`.

---

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound

- `p2m_get_nestedp2m_locked` (`p2m.c:1512,1517,1544`): `np2m_base` (`uint64_t`) has low 12 bits masked (`&= ~0xfffULL`) so it cannot collide with `P2M_BASE_EADDR` (`~0ULL`); loop index `i` is bounded by `MAX_NESTEDP2M` (`10`).
- `paging_gva_to_gfn` (`p2m.c:1646,1668,1674`): `l1_page_order` comes from Xen's `nhvm_hap_walk_L1_p2m()` (`0`, `9`, or `18`), so `1UL << l1_page_order` does not shift past 63.
- `mmio_order` (`p2m.c:1683-1709`): `1UL << PAGE_ORDER_2M` uses `1UL` (64-bit); `nr >> PAGE_ORDER_2M` tests `nr >= 512` without overflow.
- `map_mmio_regions` and `unmap_mmio_regions` (`p2m.c:1713-1781`):
  - Caller `XEN_DOMCTL_memory_mapping` (`xen/common/domctl.c:432,436-439`) checks `mfn_end < mfn` (including `nr_mfns == 0` where `mfn == 0` wraps `mfn_end` to `ULONG_MAX`, rejected by `mfn_end >> (paddr_bits - PAGE_SHIFT)`), `((mfn | mfn_end) >> (paddr_bits - PAGE_SHIFT))`, and `(gfn + nr_mfns - 1) < gfn`.
  - Caller `vpci` `map_range` (`xen/drivers/vpci/header.c:60-90`) runs only for domains with `has_vpci(d)` (dom0 on x86) on validated PCI BAR PFN ranges `[s, e]`.
  - Loop `for ( iter = i = 0; i < nr && iter < MAP_MMIO_MAX_ITER; i += 1UL << order, ++iter )` caps `iter` at `64` and `order` at `PAGE_ORDER_2M` (`9`), so `i <= 64 * 512 = 32768`, which fits in the `int` return value without truncation or sign flip. Inner retry `order = ret - 1` strictly decreases `order` (`ret <= order` from `cur_order + 1` at `p2m.c:1082,1221`) and terminates at `order == 0`.
- `p2m_add_foreign` (`p2m.c:1903-1990`) and `xenmem_add_to_physmap_one` (`p2m.c:1992-2126`):
  - Callers `xenmem_add_to_physmap` (`xen/common/memory.c:973,986-998`) and `xenmem_add_to_physmap_batch` (`memory.c:1153`) reject `gpfn == gfn_x(INVALID_GFN)` and range wrap.
  - `XENMAPSPACE_shared_info` (`p2m.c:2009`) accepts only `idx == 0`; other `idx` values leave `mfn = INVALID_MFN` and return `-EINVAL` at `p2m.c:2045-2048`.
  - `XENMAPSPACE_grant_table` (`p2m.c:2014`) delegates `idx` bounds checks (including `XENMAPIDX_grant_table_status` mask) to `gnttab_map_frame_begin()` (`xen/common/grant_table.c:4317-4355`).
  - `XENMAPSPACE_gmfn` (`p2m.c:2021`) passes `gmfn = idx` to `get_gfn_unshare()`, where `ept_get_entry()` (`p2m-ept.c:1029`) and `p2m_pt_get_entry()` (`p2m-pt.c:794`) reject `gfn > p2m->max_mapped_pfn` with `INVALID_MFN`.
- `relinquish_p2m_mapping` (`p2m.c:2148,2175`): `gfn <= p2m->max_mapped_pfn`; `p2m->max_mapped_pfn` is bounded by physical/EPT address width (`<< 52`), so `gfn += 1UL << order` (`order <= 18`) cannot wrap `unsigned long`.
- `p2m_log_dirty_range` (`p2m.c:2192-2218`): sole caller `hap_track_dirty_vram` (`hap.c:127`) via `track_dirty_vram` (`dm.c:51,60`) enforces `nr <= (GB(1) >> PAGE_SHIFT)` (`262144`) and allocates `dirty_bitmap` of `DIV_ROUND_UP(nr, 8)` bytes (`<= 32768`). `unsigned int i` (`0..262143`) cannot overflow, `i >> 3` stays within `dirty_bitmap`, and `1 << (i & 7)` shifts by at most 7. If `begin_pfn + nr` wraps `unsigned long`, `pfn < begin_pfn + nr` is false at `i = 0`, executing zero iterations.
- `xenmem_access_to_p2m_access` (`p2m.c:2221-2257`): `xenmem_access_t` has only non-negative enumerators (`0..11`, unsigned underlying type in GCC); `case 0 ... ARRAY_SIZE(memaccess) - 1:` bounds `xaccess` to `0..10` (`ARRAY_SIZE(memaccess) == 11`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

- `p2m_get_nestedp2m_locked` (`p2m.c:1546`): `d->arch.nested_p2m[i]` uses fixed loop counter `0 .. MAX_NESTEDP2M - 1`, not a guest index.
- `p2m_log_dirty_range` (`p2m.c:2213`): `dirty_bitmap[i >> 3]` uses sequential loop counter `i` (`0 .. nr - 1`) into a zeroed per-call buffer allocated for `nr`.
- `xenmem_access_to_p2m_access` (`p2m.c:2244-2245`): uses `xaccess = array_index_nospec(xaccess, ARRAY_SIZE(memaccess));` before reading `memaccess[xaccess]`.
- Leads produced: none.

## c. Guest memory read twice (double fetch), or used after a check without a private copy; `copy_from_guest` / `copy_to_guest` / `__copy_*`

- No function in `p2m.c:1499-2267` dereferences guest handles or calls `copy_from_guest` / `copy_to_guest` directly.
- Checked upstream callers into this chunk:
  - `xenmem_add_to_physmap` (`xen/common/memory.c:1718`) copies `struct xen_add_to_physmap` once into a stack local `xatp` via `copy_from_guest(&xatp, arg, 1)`.
  - `xenmem_add_to_physmap_batch` (`xen/common/memory.c:1123-1126,1147-1159`) checks `guest_handle_subrange_okay()` on `idxs`, `gpfns`, and `errs` before using `__copy_from_guest_offset` / `__copy_to_guest_offset` into private stack locals `idx`, `gpfn`, `rc`.
  - `dm_op` (`xen/arch/x86/hvm/dm.c:373,387`) copies `op` once into a stack local; `hap_track_dirty_vram` (`hap.c:68,133`) uses a private `vzalloc` buffer `dirty_bitmap` and copies it out once via `copy_to_guest`.
- Leads produced: none.

## d. Locking: missing lock, wrong order, lock dropped while state reused, RCU, races with vCPU or domain teardown, use-after-free

- `p2m_get_nestedp2m_locked` (`p2m.c:1522-1567`): acquires `nestedp2m_lock(d)` (`MM_LOCK_ORDER_nestedp2m = 16`) before `p2m_lock(p2m)` (`MM_LOCK_ORDER_p2m = 24`), matching `xen/arch/x86/mm/mm-locks.h`. At `1558`, `p2m_flush_table(p2m)` acquires and releases `p2m_lock(p2m)` before `1559` re-acquires `p2m_lock(p2m)`, all under `nestedp2m_lock(d)`.
- `np2m_schedule` (`p2m.c:1601-1629`): reads `p2m = nv->nv_p2m` on `current` (`curr`), acquires `p2m_lock(p2m)`, re-validates `p2m->np2m_base` and `p2m->np2m_generation`, and unlocks. `d->arch.nested_p2m[]` instances live until `p2m_final_teardown()` after all vCPUs cease running.
- `p2m_add_foreign` (`p2m.c:1915-1988`): holds RCU lock on `fdom` (`rcu_lock_domain(dom_xen)` or `rcu_lock_remote_domain_by_id`) across the entire call and releases it at `out:` (`1986-1987`). Calls `get_page_from_gfn(fdom, fgfn, ...)` (acquiring/releasing `fdom`'s `p2m_lock` while retaining a `page` ref) before calling `get_gfn(tdom, gpfn, ...)` (acquiring `tdom`'s `p2m_lock`), avoiding cross-domain `p2m_lock` nesting. However, `get_gfn(tdom, gpfn, ...)` at `1951` increments `tdom`'s `p2m->defer_flush`, inhibiting the P2M TLB flush inside `guest_remove_page(tdom, gpfn)` at `1959` when `prev_mfn` is freed without an extra page reference (`X44-0125-02`), and `1952-1956` lacks a `p2m_is_special(p2mt_prev)` guard before calling `p2m_remove_page()` (`X44-0125-03`).
- `xenmem_add_to_physmap_one` (`p2m.c:2013-2120`):
  - For `XENMAPSPACE_grant_table`, `gnttab_map_frame_begin()` (`2014`) acquires `grant_write_lock(d->grant_table)` (`XSA-486`, `02708d3b51`) before `get_gfn()` (`2062`) acquires `p2m_lock`, and `gnttab_map_frame_end()` (`2118`) releases `grant_write_lock` after `put_gfn()` (`2095`) releases `p2m_lock`.
  - For `XENMAPSPACE_gmfn` (`2019-2039,2062-2105`), `grant_write_lock(d->grant_table)` is **not** acquired. If a domain running with grant table v2 moves an already-mapped v2 status frame via `XENMAPSPACE_gmfn` concurrently with `GNTTABOP_set_version` (`2 -> 1`, `gnttab_unpopulate_status_frames()`), `p2m_remove_page()` (`2088`) and `p2m_add_page()` (`2092`, `p2m.c:703`) clear the status frame's M2P entry to `INVALID_M2P_ENTRY` while `gnttab_unpopulate_status_frames()` reads M2P without `p2m_lock`, allowing `gnttab_unpopulate_status_frames()` to free the Xen-heap status frame while `p2m_add_page()` maps or leaves it mapped RW in `d`'s P2M (`X44-0125-04`).
  - For `XENMAPSPACE_gmfn`, `get_gfn_unshare(d, gmfn, &p2mt)` (`2022`) acquires `d`'s recursive `p2m_lock` (`defer_flush = 1`) and `get_gfn(d, gfn_x(gfn), &p2mt)` (`2062`) increments recursion (`defer_flush = 2` or `1` for other spaces). Calling `guest_remove_page(d, gfn_x(gfn))` at `2083` without holding an extra reference on `prev_mfn` frees `prev_mfn` back to the domain heap before `put_gfn()` (`2095`/`2105`) drops `defer_flush` to `0` and flushes the P2M TLB (`X44-0125-01`).
- `p2m_log_dirty_range` (`p2m.c:2209-2217`): acquires `p2m_lock(p2m)` (recursive write lock, `defer_flush++`), updates entries via `p2m_change_type_one()`, unlocks `p2m_unlock(p2m)`, and flushes `guest_flush_tlb_mask(d, d->dirty_cpumask)` while `hap_track_dirty_vram` holds `domain_pause(d)`.
- Leads produced: `X44-0125-01`, `X44-0125-02`, `X44-0125-03`, `X44-0125-04`.

## e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, grant map counts

- `p2m_add_foreign` (`p2m.c:1915-1988`):
  - `fdom` RCU lock is balanced across all return paths (`1920` returns only on failure of `rcu_lock_remote_domain_by_id`; `1925,1930,1940,1946,1961` all flow through `out:` `rcu_unlock_domain(fdom)`).
  - `page` ref from `get_page_from_gfn(fdom, fgfn, ...)` (`1936`) is released at `put_one:` (`1983`); `set_foreign_p2m_entry()` takes its own foreign page reference inside `p2m_entry_modify()` (`asm/p2m.h:1072`).
  - Missing extra `get_page(prev_page, tdom)` around `guest_remove_page(tdom, gpfn)` at `1959` (`X44-0125-02`) and missing `p2m_is_special(p2mt_prev)` check before `p2m_remove_page()` at `1956` (`X44-0125-03`).
- `xenmem_add_to_physmap_one` (`p2m.c:1999-2125`):
  - `XENMAPSPACE_grant_table`: if `gnttab_map_frame_begin()` fails (`2015`), returns immediately with no lock or page ref held; if it succeeds, `mfn` is valid so `2045` does not branch, and `put_all:` -> `put_both:` always runs `gnttab_map_frame_end(d, mfn)` (`2118`), dropping the page ref and `grant_write_lock`.
  - `XENMAPSPACE_gmfn`: if `2030` rejects `p2mt`, `put_gfn(d, gmfn)` runs at `2032` (`page` is still `NULL`). If `get_page_from_mfn(mfn, d)` (`2035`) fails, `mfn = INVALID_MFN`, `2045-2048` branches to `put_both:`, `put_gfn(d, gmfn)` runs at `2105`, `rc` is `-EINVAL` so `extra.ppage` is not written, and `page` is `NULL`. On success with `extra.ppage != NULL` (`XENMAPSPACE_gmfn_range` with IOMMU enabled, `memory.c:1025,1075`), ownership of `page` transfers to `*extra.ppage` and `page` is nulled (`2106-2110`); otherwise `put_page(page)` runs at `2123`.
  - Missing extra `get_page(prev_page, d)` around `guest_remove_page(d, gfn_x(gfn))` at `2083` (`X44-0125-01`) and missing `p2m_is_special(p2mt)` check at `2074` (`X44-0125-03`).
- `relinquish_p2m_mapping` (`p2m.c:2155-2173`):
  - Calls `_get_gfn_type_access(p2m, _gfn(gfn), &t, &a, 0, &order, 0)` (which takes **no** `struct page_info` reference on the mapped MFN) and then calls `p2m_set_entry(p2m, _gfn(gfn), INVALID_MFN, order, p2m_invalid, p2m->default_access)` at `2163-2164`.
  - Inside `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1090-1110`, added by commit `ac607edc2e`), `ot == p2m_map_foreign` requires `(ci & PGC_count_mask) > (ci & PGC_allocated ? 2 : 1)` (expecting the caller to hold an extra page reference in addition to any `PGC_allocated` reference and the `p2m_map_foreign` reference itself). When the foreign page has only its allocation reference plus this foreign P2M reference (`PGC_allocated | 2`), or only this foreign P2M reference (`1` after the owner freed it or an IOREQ server was destroyed), `(ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1)` is true: `p2m_entry_modify()` executes `ASSERT_UNREACHABLE()` and returns `-EILSEQ` without calling `put_page(pg)` or decrementing `p2m->nr_foreign`, leaking the foreign page reference and aborting `relinquish_p2m_mapping()` (`X44-0125-05`).
- Leads produced: `X44-0125-01`, `X44-0125-02`, `X44-0125-03`, `X44-0125-05`.

## f. Error paths that leave state half-updated

- `map_mmio_regions` and `unmap_mmio_regions` (`p2m.c:1728-1745,1763-1780`): if iteration `i > 0` fails with `ret < 0`, the function returns positive `i` (number of pages already processed) so the caller (`domctl.c` / `vpci`) advances by `i` and re-invokes at the failing GFN (`i == 0`), which then returns `ret < 0`.
- `xenmem_add_to_physmap_one` (`p2m.c:2074-2093`): if `guest_remove_page()` (`2083`) succeeds and `p2m_remove_page(d, _gfn(old_gfn), mfn, 0)` (`2088`) or `p2m_add_page()` (`2092`) fails, `gfn` is left unmapped (`p2m_invalid`), which is consistent P2M/page-ref state, EXCEPT when `mfn` is a grant-table v2 status frame in `p2m_add_page()` (`p2m.c:703,751`), where `p2m_add_page()` clears M2P entries to `INVALID_M2P_ENTRY` before alias removal and does not restore M2P if alias removal fails, contributing to the v2 status-frame race (`X44-0125-04`).
- `relinquish_p2m_mapping` (`p2m.c:2163-2185`): when `p2m_set_entry()` returns `-EILSEQ` (`2165`), the loop breaks without advancing `gfn` and stores `p2m->teardown_gfn = gfn` (`2185`), returning `-EILSEQ` to `domain_relinquish_resources()` (`xen/arch/x86/domain.c:2522`) -> `domain_kill()` (`xen/common/domain.c:1333`), leaving `d` permanently stuck in `DOMDYING_dying` with unfreed P2M and foreign references on release builds (`X44-0125-05`).
- Leads produced: `X44-0125-04`, `X44-0125-05`.

## g. Hypercall continuations and preemption: guest-controlled counters, progress kept, unbounded work

- `map_mmio_regions` and `unmap_mmio_regions` (`p2m.c:1711,1728,1763`): capped at `MAP_MMIO_MAX_ITER` (`64` outer iterations, at most 2 inner attempts per outer iteration at orders 9 and 0).
- `xenmem_add_to_physmap_one` (`p2m.c:1992-2126`): processes a single 4K page per call; batch/range callers in `xen/common/memory.c:1045,1163` check `hypercall_preempt_check()` per page (and every 16 pages when `extra.ppage` is active).
- `relinquish_p2m_mapping` (`p2m.c:2145,2175-2185`): checks `if ( !(++count & 0xff) && hypercall_preempt_check() )` every 256 iterations, advances `gfn += 1UL << order` before checking preemption so forward progress is preserved in `p2m->teardown_gfn = gfn`, and returns `-ERESTART`. (When `-EILSEQ` occurs at `2165`, `relinquish_p2m_mapping` returns `-EILSEQ` rather than `-ERESTART`; see `X44-0125-05`.)
- `p2m_log_dirty_range` (`p2m.c:2211-2214`): non-preemptible loop over `nr` 4K pages, where `track_dirty_vram` (`xen/arch/x86/hvm/dm.c:51`) bounds `nr <= (GB(1) >> PAGE_SHIFT)` (`262144` pages) with TLB flushes deferred by `p2m_lock(p2m)` and identical IOMMU flags for `p2m_ram_rw` and `p2m_ram_logdirty`.
- Leads produced: none (teardown abort covered under `X44-0125-05`).

## h. Checks that exist only as `ASSERT()`, and `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths a guest can reach

- `np2m_schedule` (`p2m.c:1594`): `ASSERT(dir == NP2M_SCHEDLE_IN || dir == NP2M_SCHEDLE_OUT);` — callers pass compile-time constants (`domain.c:2189,2236`, `vvmx.c:1438`).
- `paging_gva_to_gfn` (`p2m.c:1674-1675`): `ASSERT((l2_gfn & ((1UL << l1_page_order) - 1)) == (l1_gfn & ((1UL << l1_page_order) - 1)));` — inside `nestedhvm_is_n2(v)` (nested HVM disabled in Qubes), and `nhvm_hap_walk_L1_p2m` preserves superpage low offset bits when translating `pfn_to_paddr(l2_gfn)`.
- `map_mmio_regions` (`p2m.c:1724,1739`) and `unmap_mmio_regions` (`p2m.c:1759,1774`): `ASSERT_UNREACHABLE()` on `!paging_mode_translate(d)` is guarded by `domctl.c:442` (`!paging_mode_translate(d)`) and `has_vpci(d)` (PVH only); `ASSERT(ret <= order)` holds because `set_mmio_p2m_entry` / `clear_mmio_p2m_entry` return `cur_order + 1` only when `cur_order < order`.
- `xenmem_add_to_physmap_one` (`p2m.c:2066`): `ASSERT(!SHARED_M2P(old_gfn));` — `CONFIG_MEM_SHARING` is unset in Qubes `xen/.config`, `XENMAPSPACE_gmfn` unshares via `get_gfn_unshare` and checks `p2mt == p2m_ram_rw || p2mt == p2m_ram_logdirty` (`2030`), `shared_info` and grant frames are never `PGT_shared_page`.
- `xenmem_add_to_physmap_one` (`p2m.c:2074-2080`) and `p2m_add_foreign` (`p2m.c:1952-1956`): missing `p2m_is_special()` check lets `p2m_remove_page()` reach `p2m_entry_modify()` (`asm/p2m.h:1104`) `ASSERT_UNREACHABLE()` on debug builds when replacing a `p2m_map_foreign` `is_special_page` slot (`X44-0125-03`).
- `relinquish_p2m_mapping` (`p2m.c:2141,2156,2160,2161,2170,2184`):
  - `BUG_ON(!d->is_dying)` (`2141`) holds because `domain_relinquish_resources()` is only called from `domain_kill()` after `d->is_dying = DOMDYING_dying`.
  - `ASSERT(IS_ALIGNED(gfn, 1UL << order))` (`2156`) holds because `gfn` starts at `0`, `_get_gfn_type_access` returns an `order` aligned to `gfn` (or `0`), and `gfn` advances by `1UL << order`.
  - `ASSERT_UNREACHABLE()` at `2170` (and `asm/p2m.h:1104`) triggers on debug builds whenever `p2m_set_entry()` unmaps a `p2m_map_foreign` entry whose backing page has no extra third-party reference (`X44-0125-05`).
- Leads produced: `X44-0125-03`, `X44-0125-05`.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)

- None of the 15 functions in `p2m.c:1499-2267` prepares or copies structs to guest memory.
- Checked `p2m_log_dirty_range` (`p2m.c:2192-2218`): its caller `hap_track_dirty_vram` (`hap.c:68`) allocates `dirty_bitmap` with `vzalloc(size)` (zero-initialized) before `p2m_log_dirty_range` ORs dirty bits into it and `copy_to_guest` copies `size` bytes out.
- Checked `xenmem_add_to_physmap_batch` (`xen/common/memory.c:1159`): copies out fully initialized `int rc` returned by `xenmem_add_to_physmap_one`.
- Leads produced: none.

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs

- `CONFIG_PV32` is unset in Qubes `xen/.config`; 32-bit HVM/PVH guests use compat hypercall wrappers:
  - `compat_memory_op` (`xen/common/compat/memory.c`) translates `XENMEM_add_to_physmap` and `XENMEM_add_to_physmap_batch` into native `xen_add_to_physmap` / `xen_add_to_physmap_batch` before `xenmem_add_to_physmap*` calls `xenmem_add_to_physmap_one`.
  - `compat_dm_op` (`xen/arch/x86/hvm/dm.c:657-695`) translates `dm_op_buf` array and `xen_dm_op_track_dirty_vram` has identical 32/64-bit layout (`CHECK_dm_op_track_dirty_vram`, `dm.c:643`).
- PV vs HVM/PVH differences:
  - `map_mmio_regions`, `unmap_mmio_regions`, `xenmem_add_to_physmap_one`, and `relinquish_p2m_mapping` all check `paging_mode_translate(d)` (true for HVM and PVH, false for PV64).
  - Under Qubes defaults, stub domains are PV64 (`libxl_dm.c:2070,2082`, `LIBXL_DOMAIN_TYPE_PV`) and dom0 is PV64, so `paging_mode_translate(d)` rejects a PV64 stub domain targeting itself in `XENMEM_add_to_physmap*`, while permitting a PV64 stub domain targeting its translated HVM guest `d` (except `XENMAPSPACE_gmfn_foreign`, where `xsm_map_gmfn_foreign(XSM_TARGET, hvm_d, fdom)` fails because `hvm_d->target == NULL`).
- Multi-vCPU races:
  - A multi-vCPU HVM or PVH qube can run `xenmem_add_to_physmap_one()` on vCPU 0 while vCPU 1 retains a cached EPT/NPT TLB translation for `gfn`, exposing `prev_mfn` after `guest_remove_page()` frees it and before `put_gfn()` flushes remote physical CPUs in `d->dirty_cpumask` (`X44-0125-01`, and `X44-0125-02` for `p2m_add_foreign`).
  - A multi-vCPU HVM/PVH qube (when `gnttab=max-ver:2` is enabled) can race `XENMAPSPACE_gmfn` on vCPU 0 against `GNTTABOP_set_version` (`2 -> 1`) on vCPU 1 (`X44-0125-04`).
- Leads produced: `X44-0125-01`, `X44-0125-02`, `X44-0125-04`.

## k. XSM: privileged operation that a stub domain or driver domain reaches without the right `xsm_*` check

- `map_mmio_regions` / `unmap_mmio_regions`: gated in `domctl.c:441,459,473` by `xsm_iomem_mapping(XSM_DM_PRIV, d, ...)` AND `iomem_access_permitted(current->domain, mfn, mfn_end)` (plus `iomem_access_permitted(d, mfn, mfn_end)` on add), so a stub domain can only map/unmap MMIO ranges explicitly granted to both the stub domain and its target HVM qube.
- `p2m_add_foreign` (`p2m.c:1928`): gated by `xsm_map_gmfn_foreign(XSM_TARGET, tdom, fdom)` after `if ( tdom == fdom ) goto out;` (`1924`). Under dummy XSM (`xen/include/xsm/dummy.h:541-546`), `xsm_default_action(XSM_TARGET, tdom, fdom)` requires `tdom == fdom` (excluded at `1924`), `tdom->target == fdom` (only when `tdom` itself is the stub domain), or `is_control_domain(tdom)` (dom0). A driver domain (`sys-net`, `sys-usb`) has `target == NULL`, and a PV64 stub domain cannot pass itself as `tdom` because `!paging_mode_translate(stubdom)` fails `xatp_permission_check(stubdom)` (`xen/common/memory.c:1257`).
- `xenmem_add_to_physmap_one`: gated in `xatp_permission_check()` (`xen/common/memory.c:1257`) by `xsm_add_to_physmap(XSM_TARGET, current->domain, d)` (or `xsm_dm_op(XSM_DM_PRIV, d)` via `XEN_DMOP_relocate_memory`, `dm.c:363,576`).
- `p2m_log_dirty_range`: gated in `dm_op()` (`xen/arch/x86/hvm/dm.c:363`) by `xsm_dm_op(XSM_DM_PRIV, d)`.
- `xenmem_access_to_p2m_access`: gated by `xsm_mem_access(XSM_DM_PRIV, d)` + `vm_event_check_ring(d->vm_event_monitor)` (`xen/common/mem_access.c:50,55`) or `xsm_hvm_altp2mhvm_op` + `d->nr_altp2m > 0` (`hvm.c:4627,4633`).
- Leads produced: none.

## l. The chunk's own XSA history: same class of bug again in this chunk, including completeness at fixed sites

Checked all 24 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/mm/p2m.c`; the ones touching lines `1499-2267` are:
- `XSA-125` (`c3c756bde3fe`, large pages for MMIO mappings in `mmio_order`, `map_mmio_regions`, `unmap_mmio_regions`): `1G` pages remain disabled (`if ( 0 && ... )`, `p2m.c:1696`), iteration count is capped at `MAP_MMIO_MAX_ITER` (`64`), and M2P cleanup on RAM ranges cannot be reached via `set_mmio_p2m_entry` (refuses non-invalid/non-MMIO types).
- `XSA-222` (`a0cce6048d01`, check return value of `guest_remove_page()` / `p2m_remove_page()` in `p2m_add_foreign`): `rc` is checked at `p2m.c:1960` (`if ( rc ) goto put_both;`) and in `xenmem_add_to_physmap_one` at `p2m.c:2087,2091` (`if ( !rc ... )`).
- `XSA-379` (`f147422bf947`, widen locked region in `xenmem_add_to_physmap_one` via `get_gfn(d, gfn_x(gfn), ...)` across `old_gfn` check, remove, and add): present at `p2m.c:2062-2095`. However, holding `get_gfn()` across `guest_remove_page()` deferred the P2M TLB flush (`p2m->defer_flush > 0`), introducing the `XSA-535` premature page free in both `xenmem_add_to_physmap_one` (`X44-0125-01`) and `p2m_add_foreign` (`X44-0125-02`).
- `XSA-384` (`eb6bbf7b30da`) and `XSA-486` (`02708d3b51b0`, `gnttab_map_frame_begin` / `gnttab_map_frame_end` holding `grant_write_lock` and a page ref across `XENMAPSPACE_grant_table` in `xenmem_add_to_physmap_one`): present in `r44` at `p2m.c:2014,2118`, **but incomplete**: `XSA-486` protected only `XENMAPSPACE_grant_table` and left `XENMAPSPACE_gmfn` (`p2m.c:2019-2039,2088-2092`) able to move an already-mapped v2 grant status frame and clobber its M2P entry without `grant_write_lock`, racing `gnttab_unpopulate_status_frames()`. Upstream later fixed this in `XSA-540` (`d2cb35d1b1cc`), which is absent from `r44` (`X44-0125-04`).
- `XSA-535` (`a644c78e9740` and `768deeb73ee9`, extra `prev_page` ref + `get_gfn_unshare` in `xenmem_add_to_physmap_one` and `p2m_add_foreign`): **absent** from `r44` (`X44-0125-01`, `X44-0125-02`). Checking the same class of premature `put_page()` under `p2m_lock` for special P2M entries and foreign teardown also identified the missing `p2m_is_special()` guard (`4565af2182`, `X44-0125-03`) and the missing extra page reference in `relinquish_p2m_mapping()` against `p2m_entry_modify()` (`X44-0125-05`).
- `XSA-540` (`d2cb35d1b1cc`, keep v2 status frames for domain lifetime and update `gnttab_map_frame_end` in `xenmem_add_to_physmap_one`): **absent** from `r44` (`X44-0125-04`).
- Also noted in `p2m_get_nestedp2m_locked` (`p2m.c:1549-1550`): missing `p2m_flush_table_locked(p2m)` when `nv->nv_flushp2m` is set on AMD SVM nested TLB flush (fixed after 4.22.0 in upstream commit `5e529e4e7b`), which affects only L2->L1 isolation inside a nested-HVM domain when `XEN_DOMCTL_CDF_nested_virt` is enabled (disabled in Qubes OS `templates/libvirt/xen.xml:25-27`).
- Leads produced: `X44-0125-01`, `X44-0125-02`, `X44-0125-03`, `X44-0125-04`, `X44-0125-05`.
