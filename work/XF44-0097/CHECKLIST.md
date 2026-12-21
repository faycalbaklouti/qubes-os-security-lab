# Bug-Class Checklist — X44-0097 (`xen/common/grant_table.c:1408-2590`, tree `r44`)

## a. Sizes, counts, and indices from a guest
- `unmap_common` (1426, 1435): `op->handle` (`grant_handle_t`, `uint32_t`) checked `< lgt->maptrack_limit` (`unsigned int`) before `maptrack_entry()`.
- `unmap_common` (1469-1470, 1480) & `unmap_common_complete` (1628, 1632): `ref` (`grant_ref_t`, `uint32_t`) checked `< nr_grant_entries(rgt)` at 1480, but `op->ref` was read separately from unlocked `map->ref` at 1469 and is passed unchecked to `active_entry_acquire(rgt, op->ref)` at 1628. **Lead: `X44-0097-01`**.
- `gnttab_unmap_grant_ref` (1700-1743) & `gnttab_unmap_and_replace` (1765-1808): `count` (`unsigned int`) is rejected when `(int)count < 0` in `do_grant_table_op` (3714), bounding `count <= INT_MAX` so `done += c` cannot overflow `int`. Batch size `c = min(count, 32U)` matches `common[GNTTAB_UNMAP_BATCH_SIZE]`.
- `gnttab_populate_status_frames` (1817, 1822-1832) & `gnttab_grow_table` (1926-1964): `grant_to_status_frames(req_nr_frames)` (`DIV_ROUND_UP(req_nr_frames * 256, 2048)`) and `num_act_frames_from_sha_frames(req_nr_frames)` (`DIV_ROUND_UP(req_nr_frames * 512, ACGNT_PER_PAGE)`) do not overflow for `req_nr_frames <= gt->max_grant_frames` (bounded by callers; Qubes `xen.spec.in` sets `gnttab_max_frames=2048`).
- `grant_table_init` (1991-2018): dom0/boot-only; checks `max_grant_version` in `1..opt_gnttab_max_version` and `max_grant_frames >= INITIAL_NR_GRANT_FRAMES`.
- `gnttab_setup_table` (2089, 2095, 2114-2127, 2143): `count == 1`; `op.nr_frames` (`uint32_t`) checked against `guest_handle_okay`, `gt->max_grant_frames`, and `limit_max`.
- `gnttab_query_size` (2177): `count == 1`.
- `gnttab_prepare_for_transfer` (2231) & `gnttab_transfer` (2299, 2381-2385, 2413-2414): `count <= INT_MAX` from caller; `ref < nr_grant_entries(rgt)` at 2231; shift `mfn_x(mfn) >> (max_bitsize - PAGE_SHIFT)` guarded by `max_bitsize < BITS_PER_LONG + PAGE_SHIFT` (shift width `< 64`); `e->tot_pages + 1` overflow checked at 2414 alongside `domain_tot_pages(e) >= e->max_pages` at 2413.
- `release_grant_for_copy` (2543, 2548, 2554): `gref` validated by `acquire_grant_for_copy`; v2 status index rechecked `< nr_grant_entries(rgt)` at 2554.

## b. Guest-controlled array indices and speculation barriers (`array_index_nospec` / `evaluate_nospec`)
- `unmap_common`: `maptrack_entry` (303) applies `array_index_nospec(e, (t)->maptrack_limit)`; `ref < nr_grant_entries(rgt)` (1480) is followed by `block_speculation()` (1490) before `active_entry_acquire(rgt, ref)`.
- `unmap_common_complete`: `evaluate_nospec(!op->done)` (1615), `evaluate_nospec(rgt->gt_version == 1)` (1630), `evaluate_nospec(op->ref < nr_grant_entries(rgt))` (1632).
- `gnttab_populate_status_frames` (1820) & `gnttab_unpopulate_status_frames` (1851): `block_speculation()` after version checks.
- `gnttab_grow_table` (1955): `evaluate_nospec(gt->gt_version > 1)`.
- `gnttab_setup_table` (2114-2145): no `block_speculation()` or `array_index_nospec()` on `gt->shared_raw[i]` in the sequential `i = 0 .. op.nr_frames - 1` loop, unlike direct-indexed `gnttab_get_shared_frame_mfn` (4227). Because `i` starts at 0 (always `< nr_grant_frames(gt)`) and each iteration calls out-of-line `__copy_to_guest_offset`, a mispredicted `op.nr_frames` cannot jump directly to a guest-chosen OOB offset in a single step; noted as checked, no lead.
- `gnttab_prepare_for_transfer` (2231, 2240): `shared_entry_header()` executes `block_speculation()` on every branch.
- `gnttab_transfer`: `evaluate_nospec(ver)` (2447), `evaluate_nospec(e->grant_table->gt_version != ver)` (2480), `evaluate_nospec(ver == 1)` (2486), plus `grant_read_lock()` memory/speculation fence before line 2478.
- `release_grant_for_copy`: `evaluate_nospec(rgt->gt_version == 1)` (2546) and `evaluate_nospec(gref < nr_grant_entries(rgt))` (2554).
- Leads produced: none (beyond `X44-0097-01`'s architectural double-read bypassing the bounds check).

## c. Double fetches and guest-memory copy checks
- `unmap_common` (1469-1470): reads unlocked `map->ref` twice (`op->ref = map->ref; ref = map->ref;`) without `read_atomic()` under `-fno-strict-aliasing`, while concurrent vCPUs of `ld` mutate `map->ref` (`put_maptrack_handle` writes `MAPTRACK_TAIL`, `map_grant_ref` writes a new ref). **Lead: `X44-0097-01`**.
- `unmap_common` (1445, 1504): `dom = map->domid` is cached locally and rechecked against `map->domid` under `act->lock`; `flags` is read atomically via `read_atomic(&map->flags)` under `act->lock` (1502).
- `gnttab_prepare_for_transfer` (2241, 2259): shared header read once with `ACCESS_ONCE(*raw_shah)` and updated via `guest_cmpxchg`.
- `gnttab_transfer` (2490, 2498): `sha->frame` / `sha->full_page.frame` read once per call as a value argument to `guest_physmap_add_page`.
- Checked all guest copies and handles in chunk:
  - `gnttab_unmap_grant_ref` (1714, 1718): `__copy_from_guest` / `__copy_field_to_guest` preceded by `guest_handle_okay(unmap, count)` in `do_grant_table_op` (3744).
  - `gnttab_unmap_and_replace` (1779, 1783): preceded by `guest_handle_okay(unmap, count)` in `do_grant_table_op` (3760).
  - `gnttab_setup_table` (2092, 2095, 2150, 2163): `copy_from_guest` validates `uop`; `guest_handle_okay(op.frame_list, op.nr_frames)` validates `frame_list` before `__copy_to_guest_offset`.
  - `gnttab_query_size` (2180, 2210): `copy_from_guest` validates `uop` before `__copy_to_guest`.
  - `gnttab_transfer` (2308, 2515): preceded by `guest_handle_okay(transfer, count)` in `do_grant_table_op` (3782) and in `compat_grant_table_op` (109).

## d. Locking, RCU, teardown races, and use-after-free
- `unmap_common` (1426-1435): unlocked read of `lgt->maptrack_limit` paired with `smp_rmb()` (1434) and `smp_wmb()` in `get_maptrack_handle` (700).
- `unmap_common` (1466-1550) & `unmap_common_complete` (1623-1676): `unmap_common` drops `rcu_unlock_domain(rd)` (1603) and `unmap_common_complete` re-enters `rcu_lock_domain(rd)` (1623); verified `gnttab_unmap_grant_ref` / `gnttab_unmap_and_replace` do not invoke `process_pending_softirqs()` or preempt between the two loops, and Xen RCU quiescent states only occur in `RCU_SOFTIRQ` / idle, so no grace period can complete on the running CPU between 1603 and 1623.
- `unmap_common` (1466, 1492, 1526) & `gnttab_transfer` (2477, 2478, 2490): lock order is `grant_read_lock` -> `act->lock` -> `p2m_lock`. Checked `xen/arch/x86/mm/` (`xenmem_add_to_physmap_one` -> `gnttab_map_frame_begin` takes `grant_write_lock` -> `p2m_lock`; no path takes `p2m_lock` before a grant lock). In `gnttab_transfer` (2319-2471), `steal_page` rejects `paging_mode_external(d)`, so sender `d` is PV and `get_gfn_unshare(d)` takes no `p2m_lock`.
- `unmap_common` (1469-1470): racing unmap/remap of `maptrack` entry between unlocked reads of `map->ref`. **Lead: `X44-0097-01`**.
- `gnttab_unpopulate_status_frames` (1853-1904) + `gnttab_set_version` (3241, 3336, 3370): partial teardown clears `page_set_owner(pg, NULL)` on frame `0` (1903), then on failure at frame `i >= 1` in translated domains calls asynchronous `domain_crash(d)` and unlocks `grant_write_lock(gt)` with `gt_version == 2` intact, allowing a second vCPU queued on `grant_write_lock(gt)` to re-enter and trigger `BUG_ON(page_get_owner(pg) != d)` (1880). **Lead: `X44-0097-02`**.
- `release_grant_for_copy` (2577-2589): drops `act->lock` and `grant_read_lock(rgt)` before recursing to `td` to avoid AB-BA lock inversion between `rgt` and `td->grant_table`.

## e. Reference counts (pages, domains, RCU, grant map/pin counts)
- `unmap_common` / `unmap_common_complete`: `rcu_lock_domain_by_id` paired with `rcu_unlock_domain` on all return paths (1457, 1603); `put_page` / `put_page_type` / `act->pin` decrements in `unmap_common_complete` (1637-1671) match `map_grant_ref` (1194-1223), except when `X44-0097-01` passes a mismatched `op->ref`, which corrupts/underflows the wrong `act->pin` and leaks the real entry's pin. **Lead: `X44-0097-01`**.
- `unmap_common` (1563-1596): on PV IOMMU `err != 0`, `lgt->maptrack_tree` node count is not decremented while `put_maptrack_handle` already ran and `op->done` remains set so `unmap_common_complete` still drops page/type refs (already tracked in `/srv/qubes-lab/tracker/work/EXP-U68-ver/SUMMARY.md` as `EXP-U68-H1`, non-security hardening; default Qubes driver domains are HVM).
- `gnttab_unpopulate_status_frames` (1880-1903): `put_page_alloc_ref(pg)` and `page_set_owner(pg, NULL)` are rolled back on PV (`1892-1899`) but not on `paging_mode_translate(d)`, breaking the `page_get_owner(pg) == d` invariant on concurrent re-entry. **Lead: `X44-0097-02`**.
- `gnttab_transfer` (2339-2472): `get_gfn_unshare`/`put_gfn`, `steal_page`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, `domain_adjust_tot_pages(e, +1)`/`get_knownalive_domain(e)` with rollback `domain_adjust_tot_pages(e, -1)`/`put_domain(e)` (2457-2465), and `free_domheap_page(page)` on all failure paths before `assign_pages` are balanced.
- `release_grant_for_copy` (2561-2589): `act->pin` decrements, `nr_v2_ops` decrement on last pin of `is_sub_page` (including transitive grants), and `rcu_unlock_domain(td)` match `acquire_grant_for_copy` (2711, 2788, 2791, 2848).

## f. Error paths leaving half-updated state
- `gnttab_unpopulate_status_frames` (1864-1904): for `paging_mode_translate(d)`, error on frame `i >= 1` leaves frames `0..i-1` unmapped from P2M with `_PGC_allocated` cleared and `owner == NULL`, while `gt->gt_version == 2` and `gt->nr_status_frames` remain unchanged. **Lead: `X44-0097-02`**.
- `unmap_common` (1450): `rcu_lock_domain_by_id(dom) == NULL` returns after `domain_crash(ld)` without setting `op->status`. **Lead: `X44-0097-03`**.
- `unmap_common` (1584-1595): PV IOMMU error after `put_maptrack_handle` leaves `op->done` set (already tracked as `EXP-U68-H1`).
- `gnttab_populate_status_frames` (1836-1842) & `gnttab_grow_table` (1968-1984): `ENOMEM` paths free all newly allocated status/shared/active pages and null array slots before any sharing or updating `nr_status_frames`/`nr_grant_frames`.
- `gnttab_transfer` (2480-2512): if `gt_version != ver` (`-EILSEQ`) or `guest_physmap_add_page()` fails after `assign_pages()`, `page` stays owned by `e` unmapped (reclaimed on `e` destroy), and on `guest_physmap_add_page()` error `GTF_transfer_completed` is still set while `gop.status` returns `GNTST_general_error`; no Xen memory leak or cross-domain impact.

## g. Hypercall continuations and preemption
- `gnttab_unmap_grant_ref` (1707-1735) & `gnttab_unmap_and_replace` (1772-1800): batches of 32 (`GNTTAB_UNMAP_BATCH_SIZE`), checks `if ( count && hypercall_preempt_check() ) return done;`; `do_grant_table_op` (3747-3751, 3763-3767) advances `uop` by `done` and creates continuation with `count - done`.
- `gnttab_transfer` (2299-2306): checks `if ( i && hypercall_preempt_check() ) return i;`; `do_grant_table_op` (3785-3789) and `compat_grant_table_op` (231-250, 339-345) preserve progress and resume remaining count.
- `gnttab_grow_table` (1936-1963) & `gnttab_setup_table` (2143): no preemption checks; bounded by `gt->max_grant_frames` (one-shot growth per domain; note Qubes `xen.spec.in:773,783` raises `gnttab_max_frames` to `2048`, up to ~10,240 xenheap pages per domain grow).
- `gnttab_populate_status_frames` / `gnttab_unpopulate_status_frames`: bounded by `grant_to_status_frames(max_grant_frames)` (at most 256 frames for 2048 shared frames; v2 off by default).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- `unmap_common:1450`: `domain_crash(ld)` if `rcu_lock_domain_by_id(dom) == NULL` (only crashes caller `ld`, but omits setting `op->status`). **Lead: `X44-0097-03`**.
- `unmap_common:1576`: `BUG()` on `lgt->maptrack_tree` refcount underflow (only when `gnttab_need_iommu_mapping(ld)`, i.e. PV+IOMMU; `map_grant_ref` inserts into `maptrack_tree` before publishing `mt->flags` with `smp_wmb()`, preventing underflow).
- `unmap_common_complete:1647,1664`: `ASSERT(act->pin & ...)` compiled out in Qubes release build (`CONFIG_DEBUG` off); under `X44-0097-01` ref mismatch, `act->pin` underflows silently instead of asserting. **Lead: `X44-0097-01`**.
- `gnttab_unpopulate_status_frames:1875,1890`: `domain_crash(d)` on translated-domain error without rollback; directly enables a concurrent vCPU to hit `BUG_ON(page_get_owner(pg) != d)` at line **1880** (compiled into release builds -> host panic). **Lead: `X44-0097-02`**.
- `gnttab_grow_table:1928`: `ASSERT(req_nr_frames <= gt->max_grant_frames)` (debug-only; verified all four callers enforce the upper bound in release builds).
- `gnttab_setup_table:2148`: `BUG_ON(SHARED_M2P(gmfn))` (unreachable: `CONFIG_MEM_SHARING` is off and P2M rejects `SHARED_M2P_ENTRY`).

## i. Uninitialized data copied to a guest
- `unmap_common` (1450) + `unmap_grant_ref` (1688-1695) + `gnttab_unmap_grant_ref` (1705, 1718) and `unmap_and_replace` (1754-1761) + `gnttab_unmap_and_replace` (1770, 1783): `common[i].status` is uninitialized on the stack and never written on the `domain_crash(ld)` path at line 1450, copying 2 uninitialized Xen stack bytes to `uop->status`. **Lead: `X44-0097-03`**.
- `gnttab_setup_table` (2150, 2163): copies initialized scalar `gmfn` and initialized `op.status`.
- `gnttab_query_size` (2180, 2210): `copy_from_guest(&op, uop, 1)` initializes every byte of `op` (including padding) from the guest before `__copy_to_guest(uop, &op, 1)`.
- `gnttab_transfer` (2515): copies only `gop.status`, initialized on every path leading to `copyback`.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- `xen/common/compat/grant_table.c`: `gnttab_unmap_grant_ref`, `gnttab_unmap_and_replace`, and `gnttab_query_size` pass `CHECK_*` layout checks and delegate directly to `do_grant_table_op`. `gnttab_setup_table` enforces `count <= 1`, `compat_handle_okay`, and `limit_max` for the xlat buffer. `gnttab_transfer` translates batches into `nat.xfer` and adjusts `i`/`n` on preemption (`rc > 0`). (`CONFIG_PV32` is off; 32-bit HVM guests still reach `compat_grant_table_op` via `CONFIG_COMPAT=y`.)
- PV vs HVM/PVH differences:
  - `gnttab_unpopulate_status_frames` (1864-1901): PV branch rolls back frames `0..i-1` via `share_xen_page_with_guest`, whereas the `paging_mode_translate(d)` (HVM/PVH) branch skips rollback and calls `domain_crash(d)` -> **Lead: `X44-0097-02`**.
  - `gnttab_transfer` (2339): `steal_page()` returns `-EOPNOTSUPP` for `paging_mode_external(d)`, limiting senders to PV domains (PV64 stubdoms under Qubes defaults), while receivers may be PV, HVM, or PVH.
  - `unmap_common` (1563): PV IOMMU radix-tree block runs only for `!paging_mode_translate(ld) && need_iommu_pt_sync(ld)`.
- Other vCPUs: multi-vCPU races drive both **`X44-0097-01`** (concurrent map/unmap of same handle in `ld`) and **`X44-0097-02`** (concurrent `GNTTABOP_set_version(1)` queued on `grant_write_lock(gt)`).

## k. XSM checks for stub domains and driver domains
- Checked `xen/include/xsm/dummy.h` (`CONFIG_XSM` is off in Qubes):
  - `unmap_common:1454`: `xsm_grant_unmapref(XSM_HOOK, ld, rd)` — allows any domain that holds a valid maptrack handle.
  - `gnttab_setup_table:2105`: `xsm_grant_setup(XSM_TARGET, curr->domain, d)` — allows self, stubdom targeting its HVM domain, or dom0; matches design.
  - `gnttab_query_size:2190`: `xsm_grant_query_size(XSM_TARGET, current->domain, d)` — read-only query; allows self, stubdom targeting its HVM domain, or dom0.
  - `gnttab_transfer:2367`: `xsm_grant_transfer(XSM_HOOK, d, e)` — requires target `e` to have explicitly placed `GTF_accept_transfer` with `domid == d->domain_id` in its own grant table.
  - `grant_table_init`: only called by `domain_create` (dom0 `XEN_DOMCTL_createdomain` / boot).
- Leads produced: none.

## l. Chunk XSA history (recurring bugs and fix completeness)
- Reviewed `xsa-history.tsv` and git history on `/srv/qubes-lab/repos/xen` for chunk `1408-2590`:
  - **XSA-218 (`b7f6cbb9d4`) & XSA-224 (`11fc7ccb72`) & Spectre v1 hardening (`a62776332c`)** on `unmap_common` / `unmap_common_complete`: XSA-218/224 moved `put_maptrack_handle` to `unmap_common` and copied `op->ref = map->ref;` once before checking `op->ref >= nr_grant_entries(rgt)`. Commit `a62776332c` then introduced a second unlocked read `ref = map->ref;` right below `op->ref = map->ref;` and switched all bounds and stability checks to `ref`, breaking the single-fetch invariant for `op->ref`. **Lead: `X44-0097-01`**.
  - **XSA-255 (`38bfcc165d`) & XSA-379 (`1b78d4c636`)** on `gnttab_unpopulate_status_frames`: XSA-255 replaced `BUG_ON(pg->count_info & ~PGC_xen_heap)` with a two-loop cleanup returning `-EBUSY` on active references, and chose `domain_crash(d)` instead of rolling back frames `0..i-1` for translated domains. That fix is incomplete under concurrent vCPUs because `page_set_owner(pg, NULL)` runs in the first loop and `domain_crash(d)` does not stop a second vCPU queued on `grant_write_lock(gt)` from re-entering and hitting `BUG_ON(page_get_owner(pg) != d)` at line 1880. **Lead: `X44-0097-02`**.
  - **XSA-226 / XSA-501 (`96dfeb4177`)** on v1/v2 version-change races in `unmap_common_complete`, `gnttab_transfer`, and `release_grant_for_copy`: checked `evaluate_nospec(op->ref < nr_grant_entries(rgt))` (1632), `gt_version != ver` (2480), `nr_v2_ops` handling in `release_grant_for_copy` (2574-2575) paired with `acquire_grant_for_copy` (2711, 2788, 2791, 2848) and `gnttab_set_version` (3276); complete in this chunk.
  - **XSA-26 (`23d9492080`) / XSA-295 (`4b0c004beb`) / XSA-380 / XSA-402 / XSA-453**: checked `guest_cmpxchg` in `gnttab_prepare_for_transfer` (2259), `gnttab_transfer` refcount reservation/rollback (2412-2468), and `gnttab_grow_table` rollback (1968-1984); complete in this chunk.
