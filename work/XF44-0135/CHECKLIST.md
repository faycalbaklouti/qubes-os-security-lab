# Chunk X44-0135 Bug-Class Checklist (`xen/common/page_alloc.c:1485-2973`)

## a. Sizes, counts and indices from a guest
- Checked `order` shift expressions (`1 << order`, `1u << order`, `1UL << order`) across `free_heap_pages` (`xen/common/page_alloc.c:1553, 1574-1578, 1587, 1608, 1630`), `alloc_xenheap_pages` (`2525`), `free_xenheap_pages` (`2543`), `assign_page` (`2671`), `alloc_domheap_pages` (`2716`), and `free_domheap_pages` (`2754, 2757, 2771, 2790`). Guest-supplied `extent_order` values from `XENMEM_increase_reservation`, `XENMEM_populate_physmap`, and `XENMEM_exchange` are bounded before reaching these helpers by `max_order(current->domain)` in `xen/common/memory.c:130, 260, 679` and by `if ( unlikely(order > MAX_ORDER) ) return NULL;` in `alloc_heap_pages` (`xen/common/page_alloc.c:995`, `MAX_ORDER == 20`).
- Checked 32-bit `unsigned int` page-count arithmetic in `assign_pages` (`xen/common/page_alloc.c:2609-2650`): `tot_pages = domain_tot_pages(d)` (`d->tot_pages - d->extra_pages`, `xen/include/xen/sched.h:693-698`) is checked via `tot_pages > d->max_pages` (`2618`) before subtracting `d->max_pages - tot_pages` (`2626`), and `d->tot_pages + nr < nr` (`2637`) checks 32-bit unsigned wrap-around and rolls back `d->extra_pages -= nr` (`2642-2643`).
- Checked `MEMF_bits` extraction and zone index clamping in `alloc_xenheap_pages` (`xen/common/page_alloc.c:2516-2519`), `alloc_domheap_pages` (`2678, 2683-2686, 2701-2707`), and `avail_domheap_pages_region` (`2828-2836`). `bits_to_zone(b)` (`xen/common/page_alloc.c:476`) clamps `b < PAGE_SHIFT + 1` (`b < 13`) to `1U` (`MEMZONE_XEN + 1`), and `min(bits_to_zone(bits), zone_hi)` clamps the upper bound to `NR_ZONES - 1`.
- Checked `node` and `zone` indexing into `avail[node][zone]`, `node_need_scrub[node]`, and `heap(node, zone, order)` in `free_heap_pages` (`1545-1546, 1574-1578, 1603, 1633, 1639`), `reserve_heap_page` (`1685-1695`), `_init_heap_pages` (`1907, 1911`), `pagealloc_info` (`2847-2867`), and `dump_heap` (`2889-2903`). `mfn_to_nid(mfn)` and `page_to_zone(pg)` derive indices from internal `struct page_info *` descriptors rather than raw guest indices.
- Checked `node_need_scrub[node] += 1 << order` in `free_heap_pages` (`xen/common/page_alloc.c:1578`) when `pg_offlined` is set (`1555-1556, 1641-1642`): `free_heap_pages` adds all `1 << order` pages to `node_need_scrub[node]`, and `reserve_offlined_page` (`1161-1262`) decrements `avail[node][zone]` and `total_avail_pages` (`1250-1252`) for `PGC_state_offlined` pages without decrementing `node_need_scrub[node]`.
- Leads produced: X44-0135-01

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked every array subscript in `xen/common/page_alloc.c:1485-2973`: `pg[i]` (`1555-1561, 2155-2156, 2526, 2544, 2598-2660, 2718-2721, 2755, 2773-2783, 2961-2969`), `avail[node][zone]` (`1574, 1911, 2895`), `node_need_scrub[node]` (`1578, 2900-2902`), `free_colored_pages[color]` and `color_heap(color)` (`2051-2056, 2077-2096, 2150, 2166-2168`), `bootmem_region_list[i]` (`2178, 2189`), and `region[node]` / `region[i]` (`2226, 2317-2328, 2338, 2388-2400`).
- Checked `get_pg_owner(domid_t domid)` (`xen/common/page_alloc.c:2916-2944`), which is the only function in the chunk taking a direct guest-controlled identifier (`domid`) and delegates domain hash lookup to `rcu_lock_domain_by_any_id(domid)` (`xen/common/domain.c:1271`). No guest-controlled array index is subscripted directly inside this chunk.
- Leads produced: none

## c. Double fetches and guest-memory copy helpers
- Checked the entire range `xen/common/page_alloc.c:1485-2973` for `copy_from_guest`, `copy_to_guest`, `__copy_from_guest*`, `__copy_to_guest*`, `guest_handle_okay`, and direct guest virtual/physical memory reads. None appear in this chunk; guest handle copying and validation happen in hypercall callers (`xen/common/memory.c`, `xen/common/sysctl.c`, `xen/arch/x86/mm.c`, `xen/common/grant_table.c`).
- Checked direct physical page mappings inside the chunk and its immediate helpers (`__map_domain_page` in `scrub_one_page`, `poison_one_page`, `check_one_page` at `xen/common/page_alloc.c:796-839`, invoked from `free_heap_pages:1561` and `smp_scrub_heap_pages:2259`): these only write scrub/poison patterns or compare against `SCRUB_PATTERN` on unowned heap pages.
- Leads produced: none

## d. Locking, lock order, RCU, and teardown races
- Checked `heap_lock` usage in `free_heap_pages` (`1551-1644`), `mark_page_offline` (`1659`), `offline_page` (`1753-1768`), `online_page` (`1831-1862`), `query_page_offline` (`1881-1892`), `init_heap_pages` (`1970-1972`), `alloc_color_heap_page` (`2073-2103`), `scrub_heap_pages` (`2342-2344, 2399-2401`), and `unprepare_staticmem_pages` (`2957-2972`).
- Checked `d->page_alloc_lock` acquisition and lock ordering in `assign_pages` (`nrspin_lock` at `2582-2664`) and `free_domheap_pages` (`rspin_lock` at `2752-2760` and `2769-2792` to allow recursive calls from `relinquish_memory`). Verified that neither function acquires `heap_lock` while holding `d->page_alloc_lock` (`free_heap_pages` is called at `2818` after `rspin_unlock(&d->page_alloc_lock)` at `2792`), matching the lock hierarchy documented in `domain_set_outstanding_pages` (`528-534`).
- Checked `d->is_dying` and `mem_paging_enabled(d)` reads at `free_domheap_pages` (`2801`) after `rspin_unlock(&d->page_alloc_lock)` (`2792`): when `drop_dom_ref` is true, the caller still holds the domain reference until `put_domain(d)` at `2822`; when `drop_dom_ref` is false, Xen hypervisor execution between `2792` and `2802` does not schedule or process softirqs, preventing an RCU grace period from completing `complete_domain_destroy` (`xen/common/domain.c:1561`).
- Checked lockless `count_info` interaction in dom0/MCE-only `offline_page` -> `mark_page_offline` (`1661-1677, 1755-1759`) vs `scrub_free_pages` (`1408`): `mark_page_offline` updates `pg->count_info` via `cmpxchg` under `heap_lock` before `reserve_heap_page` -> `reserve_offlined_page` calls `check_and_stop_scrub(head)` (`1172`), while `scrub_free_pages` runs without `heap_lock` and clears `PGC_need_scrub` with non-atomic `pg[i].count_info &= ~PGC_need_scrub` (`1408`). Noted as a dom0/MCE-only concurrency defect (outside untrusted guest trigger scope).
- Checked RCU domain locking in `get_pg_owner` (`2929, 2933, 2937`): returns an RCU-locked domain (`rcu_lock_domain` / `rcu_lock_domain_by_any_id`), paired with `put_pg_owner` (`rcu_unlock_domain`) on every return path in callers (`xen/arch/x86/mm.c:3500, 3507, 4052/put_pg_owner, 4594`).
- Leads produced: none

## e. Reference counts
- Checked page reference initialization in `assign_pages` (`xen/common/page_alloc.c:2655-2659`): sets `page_set_owner(&pg[i], d)`, issues `smp_wmb()`, and sets `pg[i].count_info = (pg[i].count_info & PGC_preserved) | PGC_allocated | 1`.
- Checked domain reference counting tied to page ownership: `assign_pages` (`2648-2649`) calls `get_knownalive_domain(d)` when `domain_adjust_tot_pages(d, nr) == nr` (transition from `0` to `nr`), and `free_domheap_pages` (`2757-2758, 2790, 2821-2822`) calls `put_domain(d)` after `free_heap_pages` when `d->xenheap_pages` or `d->tot_pages` reaches `0`.
- Checked `d->extra_pages` accounting across `alloc_domheap_pages` (`2712-2723`), `assign_pages` (`2609-2613, 2642-2643`), `steal_page` (`xen/arch/x86/mm.c:4399`, rejecting `is_special_page`), and `free_domheap_pages` (`2783-2787`). Every `PGC_extra` page assigned to `d` increments both `d->extra_pages` and `d->tot_pages` (via `memflags &= ~MEMF_no_refcount` at `2612`) and decrements both on free.
- Checked `node_need_scrub[node]` reference/dirty-page counter across `free_heap_pages` (`1576-1580`) and `reserve_offlined_page` (`1161-1262`): offlined pages incremented in `node_need_scrub[node]` are removed from the heap without a matching decrement.
- Leads produced: X44-0135-01

## f. Error paths that leave state half-updated
- Checked `assign_pages` (`xen/common/page_alloc.c:2584-2650`): `d->is_dying` (`2584`) exits before modifying `d->extra_pages` or `d->tot_pages`; for non-`PGC_extra` pages, `tot_pages > d->max_pages` (`2618`) and `nr > d->max_pages - tot_pages` (`2626`) exit before modifying counters; on `d->tot_pages + nr < nr` (`2637`), `if ( pg[0].count_info & PGC_extra ) d->extra_pages -= nr;` (`2642-2643`) restores `d->extra_pages` before unlocking and returning `-E2BIG`.
- Checked `alloc_domheap_pages` (`xen/common/page_alloc.c:2730-2735`): when `assign_page(pg, order, d, memflags)` returns non-zero, `free_heap_pages(pg, order, memflags & MEMF_no_scrub)` frees `pg`, resets `count_info` (clearing any `PGC_extra` bit set at `2721`), and schedules scrubbing if `MEMF_no_scrub` had skipped allocation-time scrubbing. (Claimed pages subtracted in `alloc_heap_pages:1054-1076` are intentionally not restored during pre-creation build failure, as documented at `1061-1070`.)
- Checked dom0-only `online_page` (`xen/common/page_alloc.c:1834-1860`): `page_list_del(pg, &page_offlined_list)` (`1846`) runs inside the `cmpxchg` retry loop under `heap_lock`.
- Leads produced: none

## g. Hypercall continuations and preemption
- Checked loop bounds in guest-reachable functions of the chunk:
  - `free_heap_pages` (`1553`, `1585`): loops `1 << order` (`<= 2^20`) and `order < MAX_ORDER` (`<= 20` iterations).
  - `alloc_xenheap_pages` (`2525`) and `free_xenheap_pages` (`2543`): `1u << order` iterations.
  - `assign_pages` (`2652`), `alloc_domheap_pages` (`2716`), and `free_domheap_pages` (`2754, 2771`): `1 << order` iterations; guest hypercalls (`increase_reservation`, `populate_physmap`, `memory_exchange`, `relinquish_memory`) check `hypercall_preempt_check()` between extents in `xen/common/memory.c` and `xen/arch/x86/domain.c`, and restrict guest `extent_order` via `max_order(current->domain)`.
- Checked indirect idle-loop non-termination caused by `free_heap_pages` (`1578, 1642`) leaving `node_need_scrub[node] > 0` after `reserve_offlined_page` removes an offlined page: `scrub_free_pages()` (`1361-1484`) scans all zones/orders on `node`, finds zero dirty buddies (`cnt == 0`, so `cnt > 800 && softirq_pending(cpu)` at `1438` never triggers inside `scrub_free_pages`, though `idle_loop` checks `do_softirq()` between calls at `xen/arch/x86/domain.c:177`), and returns `true` (`1483`), preventing idle CPUs from entering `pm_idle()` (`xen/arch/x86/domain.c:169-176`).
- Leads produced: X44-0135-01

## h. Checks that exist only as `ASSERT()`, and `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` paths
- Checked every `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, and `panic` in `xen/common/page_alloc.c:1485-2973`:
  - `mark_page_free`: `ASSERT(mfn_x(mfn) == mfn_x(page_to_mfn(pg)))` (`1490`); `BUG_ON(pg->count_info & PGC_broken)` on `PGC_state_inuse` (`1506`, safe because `mark_page_offline` sets `PGC_state_offlining` or `PGC_state_offlined` atomically in the same `cmpxchg` that sets `PGC_broken` at `1664-1677`); `default: BUG()` (`1522`, not entered for valid in-use/offlining pages).
  - `free_heap_pages`: `ASSERT(order <= MAX_ORDER)` (`1549`, enforced upstream by `alloc_heap_pages:995` and `max_order()` in `memory.c`); `ASSERT(order == 0)` (`1566`, dead on x86_64 because `PGC_colored` is `0` at `166`).
  - `mark_page_offline`: `ASSERT(page_is_offlinable(...))` (`1658`, checked by caller `offline_page:1734`); `ASSERT(spin_is_locked(&heap_lock))` (`1659`, locked at `1753`).
  - `offline_page`: `domain_crash(owner)` (`1749`, dom0 sysctl / hardware MCE path when an already-`PGC_broken` page is still owned by a guest).
  - `_init_heap_pages`: `BUG_ON(n > nr_pages)` (`1918`, boot/hotadd only).
  - `init_color_heap_pages`: `panic(...)` (`2147`, `!CONFIG_LLC_COLORING` dead code on x86_64).
  - `heap_init_late`: `ASSERT_UNREACHABLE()` (`2425`, boot-only).
  - `xenheap_max_mfn`: `ASSERT(!first_node_initialised)` and `ASSERT(!xenheap_bits)` (`2497-2498`, boot-only).
  - `alloc_xenheap_pages` / `free_xenheap_pages` / `init_domheap_pages` / `alloc_domheap_pages` / `free_domheap_pages`: `ASSERT_ALLOC_CONTEXT()` (`2514, 2536, 2561, 2681, 2747`).
  - `assign_pages`: `#ifndef NDEBUG` block (`2592-2607`) and `ASSERT(page_get_owner(&pg[i]) == NULL)` (`2654`). Verified all callers (`alloc_domheap_pages`, `populate_physmap`, `memory_exchange`, `gnttab_transfer`) satisfy these invariants in release builds (`steal_page` rejects `PGC_extra` at `xen/arch/x86/mm.c:4399`).
  - `alloc_domheap_pages`: `ASSERT(zone_hi != 0)` (`2687`, guaranteed in release builds because `bits_to_zone` at `476` returns `>= 1U` and `NR_ZONES - 1 >= 1`); `ASSERT(!(pg[i].count_info & ...))` (`2718-2720`).
  - `free_domheap_pages`: `if ( pg[i].u.inuse.type_info & PGT_count_mask ) BUG();` (`2773-2781`, invariant enforced by `put_page` / `cleanup_page_mappings` / `relinquish_memory` only freeing pages whose general and type refcounts reached zero); `ASSERT(d->extra_pages)` (`2785`); `ASSERT(!d || !order)` (`2813`).
- Checked hardware-broken page access in `free_heap_pages` (`1561` -> `poison_one_page` at `811-823`): `poison_one_page` lacks the `if ( unlikely(pg->count_info & PGC_broken) ) return;` guard present in `scrub_one_page` (`800`), writing to `PGC_broken` memory when `scrub_debug` is active.
- Leads produced: X44-0135-01

## i. Uninitialized data copied to a guest
- Checked whether any structure, buffer, or page in `xen/common/page_alloc.c:1485-2973` is copied or exposed to a guest without initialization:
  - `online_page`, `offline_page`, and `query_page_offline` write `*status` (`1720, 1835, 1880`) for dom0 `XEN_SYSCTL_page_offline_op` (which also pre-fills `status` via `memset` at `xen/common/sysctl.c:202`).
  - `alloc_domheap_pages` delegates page zeroing/scrubbing to `alloc_heap_pages` (`1111-1144`) unless `MEMF_no_scrub` is requested by an internal hypervisor caller (such as `alloc_xenheap_pages:2521` or `!d->creation_finished` in `populate_physmap` at `xen/common/memory.c:348-390`, which scrubs every `PGC_need_scrub` page before calling `assign_page`).
  - `free_xenheap_pages` (`2546`) always passes `need_scrub = true` to `free_heap_pages`, ensuring freed hypervisor heap pages are marked `PGC_need_scrub`.
  - `free_domheap_pages` (`2801-2816`) sets `scrub = true` when `d == NULL`, `d == dom_cow`, `d->is_dying`, `mem_paging_enabled(d)`, `scrub_debug`, or `opt_scrub_domheap`. (Note: Inactive `#ifdef CONFIG_STATIC_MEMORY` function `unprepare_staticmem_pages` at `2966` calls `scrub_one_page(pg, true)` instead of `scrub_one_page(&pg[i], true)`, which is not compiled on x86_64.)
- Leads produced: none

## j. 32-bit compat translation; PV, HVM and PVH differences; state of other vCPUs
- Checked PV vs HVM/PVH differences across the chunk:
  - `mark_page_free` (`1526-1532`): records `need_tlbflush` and `page_set_tlbflush_timestamp(pg)` whenever `page_get_owner(pg) != NULL`, and resets the M2P entry via `set_gpfn_from_mfn(mfn_x(mfn), INVALID_M2P_ENTRY)`.
  - `alloc_domheap_pages` (`2683-2684`): `domain_clamp_alloc_bitsize` clamps allocations to `d->arch.pv.physaddr_bitsize` when non-zero (`xen/arch/x86/include/asm/mm.h:619-625`); in Qubes x86_64 builds `# CONFIG_PV32 is not set`.
  - `get_pg_owner` (`2916-2944`): reached by PV64 stub domains via `do_mmu_update`, `do_mmuext_op`, and `do_update_va_mapping_otherdomain`, and by HVM/PVH domains via `do_mmuext_op` (which restricts HVM/PVH callers at `xen/arch/x86/mm.c:3525` and rejects non-PV `pg_owner` at `3498`). `compat_update_va_mapping_otherdomain` (`xen/arch/x86/mm.c:4619`) is `#ifdef CONFIG_PV32` (disabled in Qubes `xen/.config`).
- Leads produced: none

## k. XSM checks for stub domains and driver domains
- Checked access control on every privileged or cross-domain entry reaching `xen/common/page_alloc.c:1485-2973` under Qubes defaults (`# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h`):
  - `offline_page`, `online_page`, `query_page_offline`, `avail_domheap_pages_region`, `avail_node_heap_pages`, `pagealloc_info`, `dump_heap`: gated by `xsm_sysctl(XSM_PRIV, op)` in `do_sysctl` (`xen/common/sysctl.c:45`), rejecting PV64 stub domains and driver domains (`XSM_PRIV` requires `is_control_domain(d)`).
  - `init_domheap_pages` -> `init_heap_pages` -> `_init_heap_pages` runtime hot-add path: gated by `xsm_platform_op(XSM_PRIV, op->cmd)` in `do_platform_op` (`xen/arch/x86/platform_hypercall.c:254`), rejecting stub and driver domains.
  - `get_pg_owner` (`2916-2944`): performs domain lookup only (`DOMID_IO`, `DOMID_XEN`, or `rcu_lock_domain_by_any_id`) after rejecting `domid == curr->domain_id`; every caller enforces `XSM_TARGET` via `xsm_mmuext_op` (`xen/arch/x86/mm.c:3504`), `xsm_mmu_update` (`4100`), or `xsm_update_va_mapping` (`4485`), which under `dummy.h` (`xsm_default_action(XSM_TARGET, src, dst)`) permits a PV64 stub domain only on itself and its designated HVM target (`src->target == dst`), never arbitrary domains, `dom_xen`, or `dom_io` (except IOMEM access explicitly authorized via `iomem_access_permitted`).
  - `alloc_domheap_pages` / `assign_pages` / `free_domheap_pages` via `XENMEM_*`: gated by `xsm_memory_adjust_reservation`, `xsm_memory_exchange`, etc. (`XSM_TARGET` in `xen/common/memory.c`), permitting a stub domain only on itself or `curr->target`.
- Leads produced: none

## l. Chunk XSA history (`xsa-history.tsv`)
- Reviewed all 9 XSA fixes listed for `xen/common/page_alloc.c` in `xsa-history.tsv`:
  - `XSA-100` (`4bd78937ec32`): scrubbing freed xenheap and anonymous domheap pages. Verified `free_xenheap_pages` (`2546`) passes `need_scrub = true` and `free_domheap_pages` (`2815`) sets `scrub = 1` when `d == NULL` or `d == dom_cow`.
  - `XSA-231` (`2fece3530352`): bounds-checking `MEMF_get_node(memflags) < MAX_NUMNODES` in `get_free_buddy` (`895-899`) and `propagate_node` (`memory.c`). Verified no unchecked `MEMF_get_node` index exists in `1485-2973`.
  - `XSA-241` (`23a183607a42`): atomic/IRQ-safe `page_set_tlbflush_timestamp(pg)` in `mark_page_free` (`1528`). Verified `mark_page_free` uses `page_set_tlbflush_timestamp(pg)` and no raw `tlbflush_current_time()` assignment remains in this chunk.
  - `XSA-245` (`ec6d9023e1f5`): updating `first_valid_mfn` under `heap_lock` in `init_heap_pages` (`1970-1972`). Present and locked in `r44`.
  - `XSA-282` (`8617e69fb830`): `init_boot_pages` badpage order handling (outside chunk).
  - `XSA-287` (`3d4868a481ee`): `steal_page` / `assign_pages` `count_info` invariants. Verified `assign_pages` (`2598, 2657-2658`) preserves only `PGC_preserved` and sets `PGC_allocated | 1` after `page_set_owner` and `smp_wmb()`.
  - `XSA-364` (`3b1cc15f1931`): `flush_page_to_ram` ordered after scrubbing in `alloc_heap_pages` (`1153-1155`) and `alloc_color_heap_page` (`2116-2117`). Present in both places.
  - `XSA-385` (`143501861d48`): 32-bit `tot_pages` / `max_pages` overflow checks in `assign_pages` (`2616-2650`). Verified both `nr > d->max_pages - tot_pages` and `d->tot_pages + nr < nr` (with `d->extra_pages` rollback) are complete.
  - `XSA-511` (`ed7e656e6c18`, `xen/page_alloc: ensure TLB flush is done ahead of page scrubbing`): not applied in `r44` or `r43` (see `alloc_color_heap_page` lines `2069, 2098, 2113-2114` inside this chunk, which is not compiled on x86_64 because `!CONFIG_LLC_COLORING`, and `alloc_heap_pages` / `scrub_free_pages` in chunk `X44-0134`). Checked tracker records (`EXP-U24-ver/SUMMARY.md:19`, `EXP-U68/covered-clean.md:37, 87`) and `advisory-511.txt`: XSA-511 specifically addresses a PV covert channel in deployments using `xsm=silo scrub-domheap`, neither of which is enabled in Qubes (`# CONFIG_XSM is not set`, `opt_scrub_domheap == false`), and `alloc_color_heap_page` in this chunk is not compiled on x86_64.
- Leads produced: none
