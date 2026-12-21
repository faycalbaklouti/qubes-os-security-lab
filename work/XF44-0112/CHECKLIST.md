# Bug-Class Checklist — X44-0112 (`xen/arch/x86/mm.c:1405-2892`, tree `r44`)

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked loop bounds and slot index arithmetic across `promote_l2_table` (`mm.c:1425`), `promote_l3_table` (`mm.c:1544`), `promote_l4_table` (`mm.c:1764`), `demote_l1_table` (`mm.c:1855`), `demote_l2_table` (`mm.c:1869,1882`), `demote_l3_table` (`mm.c:1921,1935`), and `demote_l4_table` (`mm.c:1968,1976`):
  - Verified `page->nr_validated_ptes` bitfield width in `xen/arch/x86/include/asm/mm.h:283` (`PAGETABLE_ORDER + 1 = 10` bits, holds `0..512`).
  - Verified `i = page->nr_validated_ptes - !(partial_flags & PTF_partial_set)` in `demote_l{2,3,4}_table` cannot underflow below `0` because every producer of `PGT_partial` sets either `nr_validated_ptes >= 1` or `partial_flags = PTF_partial_set`.
  - Checked `demote_l3_table` (`mm.c:1952`) and `demote_l4_table` (`mm.c:1983`) boundary check `i < LN_PAGETABLE_ENTRIES - 1`: off-by-one/missing `partial_flags & PTF_partial_set` check when `i == 511` on a `PGT_partial` table -> **`X44-0112-01`**.
  - Checked `promote_l3_table` (`mm.c:1588,1604`) and `promote_l4_table` (`mm.c:1795`) boundary check `if ( i )`: misses `i == 0` when `partial_flags == PTF_partial_set` -> **`X44-0112-02`**.
  - Checked `demote_l4_table` (`mm.c:1994`) `atomic_dec(&d->arch.pv.nr_l4_pages)`: unbalanced decrement without corresponding increment on partial L4 demotion allows counter underflow -> **`X44-0112-03`**.
- Checked `init_xen_l4_slots` (`mm.c:1653-1728`): verified `ROOT_PAGETABLE_FIRST_XEN_SLOT=256`, `ROOT_PAGETABLE_LAST_XEN_SLOT=271`, `ROOT_PAGETABLE_PV_XEN_SLOTS=16`, `ROOT_PAGETABLE_XEN_SLOTS=255`, `l4_table_offset(XEN_VIRT_START)=261`; `memcpy` copies slots `261..271` (PV) or `261..510` (HVM/idle) with no out-of-bounds access.
- Checked `mod_l{1,2,3,4}_entry` (`mm.c:2152-2446`): `pgentry_ptr_to_slot` (`asm/page.h:204`) divides page offset by 8; caller `do_mmu_update` (`mm.c:4072`) masks `req.ptr & (sizeof(l1_pgentry_t) - 1)` so `pl{1,2,3,4}e` is always 8-byte aligned and slot index is `0..511`.
- Checked reference-count overflow guards in `page_lock_unsafe` (`mm.c:2054-2058`, checks `!(nx & PGT_count_mask)`), `page_get_owner_and_reference` (`mm.c:2551`, `((x + 2) & PGC_count_mask) <= 2` rejects `0`, `PGC_count_mask - 1`, and `PGC_count_mask`, reserving 1 count for `get_page_light`), and `get_page_light` (`mm.c:2599-2600`, `PGC_count_width` is 56 bits on x86-64).
- Leads: `X44-0112-01`, `X44-0112-02`, `X44-0112-03`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Audited every array dereference in `mm.c:1405-2892`:
  - `pl{1,2,3,4}e[i]` in `promote_l{2,3,4}_table` and `demote_l{1,2,3,4}_table`: indexed only by hypervisor loop counter `i` (`0..511`) derived from hypervisor-owned `page->nr_validated_ptes`.
  - `l4t[l4_table_offset(...)]` and `idle_pg_table[...]` in `init_xen_l4_slots`, `fill_ro_mpt`, `zap_ro_mpt`: compile-time constant slot indices.
  - Lock speculation barriers checked: `page_lock` macro (`xen/arch/x86/include/asm/mm.h:399`) wraps `page_lock_unsafe` in `lock_evaluate_nospec()`; `l3t_lock` (`mm.c:2116`) calls `block_lock_speculation()` (built with `CONFIG_SPECULATIVE_HARDEN_LOCK=y`).
- Leads: none.

## c. Guest memory read twice (double fetch), unchecked `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Verified there are no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_*` calls in `mm.c:1405-2892`.
- Checked page-table entry reads from guest-owned mapped frames:
  - `promote_l2_table` (`mm.c:1428`), `promote_l3_table` (`mm.c:1547`), `promote_l4_table` (`mm.c:1772`): each reads `plNe[i]` once into a local variable `lNe` while the page is validate-locked (`type_info = PGT_lN | 1`, no writable mappings after `_get_page_type`'s TLB flush).
  - `demote_l{1,2,3,4}_table`: read entries while devalidation-locked (`PGT_validated` and `PGT_partial` cleared, no writable mappings).
  - `mod_l{1,2,3,4}_entry` (`mm.c:2157,2280,2342,2404`): read `olNe = lNe_read(plNe)` once under `page_lock`; hardware A/D updates are handled via `UPDATE_ENTRY` `cmpxchg` loop (`pv/mm.h:80-97`).
  - `fill_ro_mpt` (`mm.c:1735`): reads `l4tab[256]` once and writes constant `idle_pg_table[256]`.
- Leads: none.

## d. Locking: missing lock, wrong order, lock dropped while state reused, RCU, races with vCPU/domain teardown, use-after-free
- Checked `page_lock_unsafe` (`mm.c:2045-2064`), `page_unlock` (`mm.c:2066-2082`), `l3t_lock` (`mm.c:2106-2117`), `l3t_unlock` (`mm.c:2119-2128`):
  - Verified lock ordering: `mod_l{2,3,4}_entry` run under `page_lock` and pass `PTF_defer` to `put_page_from_l{2,3,4}e` (`mm.c:2319,2382,2444`) so `_put_page_type` never runs under `page_lock`.
  - Verified `mod_l1_entry` (`mm.c:2184`) acquires HVM `p2m_lock` inside `get_page_from_gfn(pg_dom, ...)` while holding PV `page_lock(gl1pg)`; no reverse lock order exists because HVM domains do not use PV `page_lock` (`CONFIG_MEM_SHARING` is disabled).
  - Verified `_put_page_type` (`mm.c:2879-2886`) refuses to drop the second-to-last type ref while `PGT_locked` is held so `page_unlock` never drops the last ref.
  - Verified `fill_ro_mpt` (`mm.c:1730-1744`) and `zap_ro_mpt` (`mm.c:1746-1752`) operate on caller-validated L4 tables with single aligned 64-bit entry writes.
- Checked concurrent validation/devalidation race between `_get_page_type` and `_put_page_type(..., PTF_partial_set | PTF_preemptible)` (`mm.c:2837-2890`) propagating `-EINTR` through `demote_l3_table` (`mm.c:1952`) / `demote_l4_table` (`mm.c:1983`) into `_put_final_page_type` (`mm.c:2772`) -> **`X44-0112-01`**.
- Checked cross-domain TLB synchronization on writable-page type teardown in `mod_l1_entry` (`mm.c:2255`) and `demote_l1_table` (`mm.c:1856`): calling `put_page_from_l1e(ol1e, pt_dom)` drops a foreign PV domain's `PGT_writable_page` ref to 0 without flushing `pt_dom->dirty_cpumask`, while `_get_page_type` (`mm.c:3050`) flushes only `page_get_owner(page)->dirty_cpumask` -> **`X44-0112-04`**.
- Leads: `X44-0112-01`, `X44-0112-04`.

## e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant map counts; leaks and underflows on every error path
- Audited every `get_page`, `put_page`, `get_page_light`, `page_get_owner_and_reference`, `get_page_from_l{1,2,3,4}e`, `put_page_from_l{1,2,3,4}e`, and `map_domain_page`/`unmap_domain_page` pair across `mm.c:1405-2892`:
  - All 10 `map_domain_page`/`__map_domain_page` calls in the chunk have matching `unmap_domain_page` on every return path (`mm.c:1415/1501, 1532/1637, 1732/1741, 1748/1751, 1759/1842, 1853/1858, 1871/1892, 1923/1945, 1965/1990, 2508/2511`).
  - `mod_l1_entry` (`mm.c:2184-2256`): temporary `page` ref from `get_page_from_gfn` is released on all 4 exit paths (`2189`, `2219`, `2227`, `2238`); `UPDATE_ENTRY` failure swaps `ol1e = nl1e` before `put_page_from_l1e` (`2243,2255`).
  - `get_page` (`mm.c:2563-2580`): drops ref on owner mismatch (`2576-2577`).
  - `put_page` (`mm.c:2517-2536`) and `cleanup_page_mappings` (`mm.c:2462-2515`): frees page only when `PGC_count_mask` hits 0 and `cleanup_page_mappings` returns 0.
  - `promote_l3_table` (`mm.c:1588,1604`), `promote_l4_table` (`mm.c:1795`), and `validate_page` (`mm.c:2652-2669`): when resumed at `i == 0` with `partial_flags == PTF_partial_set`, failure with `-EINVAL` (when `old_guest_table == NULL`) or `-EINTR` drops `PGT_partial`/`type_info` without calling `put_page` on `pl{3,4}e[0]`, permanently leaking the retained general page reference -> **`X44-0112-02`**.
  - `demote_l4_table` (`mm.c:1994`): decrements `d->arch.pv.nr_l4_pages` on partial L4 demotion without a prior increment -> **`X44-0112-03`**.
- Leads: `X44-0112-02`, `X44-0112-03`.

## f. Error paths that leave state half-updated
- Checked error/preemption exits of `promote_l{2,3,4}_table`, `demote_l{2,3,4}_table`, `mod_l{1,2,3,4}_entry`, `cleanup_page_mappings`, `validate_page`, `devalidate_page`, `_put_final_page_type`, and `_put_page_type`:
  - `_put_final_page_type` (`mm.c:2767-2773`): on `-EINTR` returned from `demote_l{3,4}_table` at slot `511` of a `PGT_partial` table, sets `PGT_validated` on a partially-validated/uninitialized page table -> **`X44-0112-01`**.
  - `promote_l3_table` (`mm.c:1588,1604`), `promote_l4_table` (`mm.c:1795`), `validate_page` (`mm.c:2652-2669`): on `-EINVAL`/`-EINTR` at `i == 0` with `partial_flags == PTF_partial_set`, clears `type_info`/`PGT_count_mask` while leaving child's retained general ref orphaned -> **`X44-0112-02`**.
  - `demote_l4_table` (`mm.c:1992-1996`): leaves `d->arch.pv.nr_l4_pages` decremented below actual validated L4 count after a failed promotion is torn down -> **`X44-0112-03`**.
  - `cleanup_page_mappings` (`mm.c:2480-2512`): on `iommu_legacy_unmap` error, leaves `PGT_writable_page` intact and returns error so `put_page` does not free the frame.
- Leads: `X44-0112-01`, `X44-0112-02`, `X44-0112-03`.

## g. Hypercall continuations and preemption: guest-controlled counters, progress kept correctly, unbounded work without preemption
- Checked every loop and preemption point in `mm.c:1405-2892`:
  - `promote_l2_table` (`1430`), `promote_l3_table` (`1549`), `demote_l2_table` (`1885`), `demote_l3_table` (`1938`): check `hypercall_preempt_check()` per slot after making forward progress (`i > page->nr_validated_ptes` or after decrementing `i`).
  - `promote_l4_table` (`1764-1834`) and `demote_l4_table` (`1970-1976`): no direct `hypercall_preempt_check()` in the outer loop, bounded to 496 guest slots; any slot promoting/demoting an L3 checks preemption inside `promote_l3_table`/`demote_l3_table`.
  - `demote_l1_table` (`1855`): bounded to 512 non-recursive leaf entries.
  - `_put_page_type` (`2889`): checks `preemptible && hypercall_preempt_check()` on retry after `cmpxchg` failure or `PGT_locked | 1` spin.
  - Checked preemption progress preservation at boundary slots (`i == 0` on promotion, `i == 511` on demotion): broken in both directions -> **`X44-0112-01`**, **`X44-0112-02`**.
- Leads: `X44-0112-01`, `X44-0112-02`.

## h. Checks that exist only as `ASSERT()`, and `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` paths a guest can reach
- Audited every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, and `domain_crash` in `mm.c:1405-2892` (note: Qubes builds release hypervisors with `CONFIG_DEBUG` unset, so all `ASSERT`s compile out):
  - `mm.c:2814` `_put_page_type`: `BUG_ON((x & PGT_partial) || !((x & PGT_validated) || page_get_owner(page)->is_dying))` — **reachable in release builds** after `X44-0112-01` clears `old_guest_table_partial` on `-EINTR` and retries demoting a `PGT_partial` child without `PTF_partial_set` -> **`X44-0112-01`**.
  - `mm.c:2125` `l3t_unlock`: `BUG_ON(!(x & PGT_locked))` — internal Xen L3 table lock only (`L3T_UNLOCK` checks `page != ZERO_BLOCK_PTR`).
  - `mm.c:2599-2600` `get_page_light`: `BUG_ON(!(x & PGC_count_mask))` and `BUG_ON(!(nx & PGC_count_mask))` — callers hold an active ref and 56-bit `PGC_count_mask` cannot be overflowed.
  - `mm.c:2642` `validate_page` and `mm.c:2735` `devalidate_page`: `BUG()` on invalid `PGT_type_mask` — unreachable because callers dispatch only `PGT_l1..l4` (and `PGT_seg_desc_page` in `validate_page`).
  - `mm.c:2776` `_put_final_page_type`: `BUG_ON(rc != -ERESTART)` — `devalidate_page` only returns `0`, `-EINTR`, or `-ERESTART` (`_put_page_type:2875` `-EILSEQ` is unreachable since `page_lock` always holds a type ref).
  - `mm.c:2819` `_put_page_type`: `BUG_ON((x & PGT_count_mask) != 1)` — `PGT_partial` always maintains type count 1.
  - `mm.c:2860` `_put_page_type`: `BUG_ON(!IS_ENABLED(CONFIG_PV_LINEAR_PT))` — unreachable because `get_l{2,3,4}_linear_pagetable` returns 0 when `CONFIG_PV_LINEAR_PT=n` and self-linear slots are skipped by `put_page_from_l{2,3,4}e`.
  - `pv_l1tf_check_l{1,2,3,4}e` (`asm/shadow.h:212`): calls `domain_crash(d)` on non-present L1TF-unsafe PTEs (self-crash of offending PV domain only, intended mitigation when `CONFIG_SHADOW_PAGING=n`).
  - `ASSERT`s in `promote_l{2,3,4}_table` (`1456,1468,1484,1623,1627,1818,1822`), `page_lock_unsafe`/`page_unlock` (`2049,2070,2074,2078`), `mod_l1_entry` (`2161,2201,2232`), `cleanup_page_mappings` (`2489`), `put_page` (`2522`), `page_get_owner_and_reference` (`2557`), `validate_page` (`2623,2627,2631,2653,2658,2671`), `devalidate_page` (`2700-2702,2720,2724,2728`), `_put_final_page_type` (`2762,2769`), `_put_page_type` (`2792,2821,2876`): verified none acts as the sole security guard for a guest-controlled value. Note that `_put_final_page_type:2769` `ASSERT((page->u.inuse.type_info & (PGT_count_mask|PGT_validated|PGT_partial)) == 1)` does not even catch `X44-0112-01` on debug builds because `PGT_partial` was already cleared into `x` before calling `_put_final_page_type`.
- Leads: `X44-0112-01`.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Verified no structures are copied to guest memory in `mm.c:1405-2892`.
- Checked `init_xen_l4_slots` (`mm.c:1653-1728`): overwrites all 16 PV Xen L4 slots (`256..271`) cleanly with hypervisor entries or `l4e_empty()`, leaving no uninitialized hypervisor data visible to guests.
- Leads: none.

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs
- Checked `CONFIG_PV32` (disabled in Qubes `xen/.config`): `is_pv_32bit_domain(d)` is compile-time `false` and `PGT_pae_xen_l2` is `0`, so PAE branches in `promote_l2_table:1498`, `promote_l3_table:1521,1541,1551`, `init_xen_l4_slots:1688` (PV32 part), `demote_l2_table:1896`, and `mod_l3_entry:2339` are dead.
- Checked PV vs HVM/PVH reachability (and checked `scope.tsv` note for `xen/arch/x86/mm.c`):
  - PV page-table promotion/demotion/modification functions (`promote_l{2,3,4}_table`, `demote_l{1,2,3,4}_table`, `mod_l{1,2,3,4}_entry`, `fill_ro_mpt`, `zap_ro_mpt`, `page_lock_unsafe`, `page_unlock`, `validate_page`, `devalidate_page`, `_put_final_page_type`, `_put_page_type`, `get_page_light`) are reachable only by PV64 domains (under Qubes defaults: PV64 Linux stub domains, which run with `max_vcpus = 1` per `tools/libs/light/libxl_dm.c:2085`, and any user-configured `virt_mode=pv` qube, which defaults to `vcpus = 2` per `qubes/vm/qubesvm.py:903`), NOT directly by HVM or PVH qubes (`paging_mode_refcounts`/`paging_mode_external` enabled).
  - General refcount/mapping helpers (`put_page`, `get_page`, `page_get_owner_and_reference`, `cleanup_page_mappings`, `init_xen_l4_slots`, `l3t_lock`/`l3t_unlock`) are reached by all domain types (HVM, PVH, PV64 stubdoms, driver domains).
- Checked multi-vCPU state interactions:
  - `X44-0112-01` requires another vCPU contesting `_put_page_type`'s `cmpxchg` at `mm.c:2837` (so requires `>= 2` vCPUs in a PV64 domain).
  - `X44-0112-02` works on a single-vCPU (`max_vcpus = 1`) PV64 stub domain via event-callback execution during hypercall preemption, as well as on multi-vCPU PV64 domains (via both `-EINVAL` and `-EINTR`).
  - `X44-0112-04` works with two colluding single-vCPU (`max_vcpus = 1`) PV64 stub domains running on different pCPUs.
- Leads: `X44-0112-01`, `X44-0112-02`, `X44-0112-04`.

## k. XSM: privileged operation reachable by a stub domain or driver domain without the right `xsm_*` check
- Verified no `xsm_*` calls reside inside `mm.c:1405-2892`; checked caller XSM gates:
  - `do_mmu_update` (`mm.c:4100`) checks `xsm_mmu_update(XSM_TARGET, d, pt_owner, pg_owner, xsm_needed)` before calling `mod_l{1,2,3,4}_entry`.
  - `__do_update_va_mapping` (`mm.c:4485`) checks `xsm_update_va_mapping(XSM_TARGET, d, pg_owner, val)` before calling `mod_l1_entry`.
  - `do_mmuext_op` (`mm.c:3594`) checks `xsm_memory_pin_page(XSM_HOOK, currd, pg_owner, page)`.
  - For PV64 stub domains mapping their HVM target domain via `mod_l1_entry` (`mm.c:2176-2223`), `get_page_from_gfn` and `get_page_from_l1e` enforce ownership (`real_pg_owner == pg_owner`) and `iomem_access_permitted` on both `pg_owner` and `l1e_owner` (`mm.c:885-909`).
  - Under Qubes defaults (`CONFIG_XSM` disabled), any two PV64 stub domains can establish grant mappings between each other via `GNTTABOP_map_grant_ref` (`xsm_grant_mapref` is a dummy no-op), enabling `X44-0112-04`.
- Leads: `X44-0112-04`.

## l. Chunk's XSA history: look for the same class of bug again, including at the fixed sites
- `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`, so we checked upstream `git log --grep=XSA -- xen/arch/x86/mm.c` in `/srv/qubes-lab/repos/xen`:
  - **XSA-299** (`18b0ab6978`, `3c15a2d8cc`, `2f126247ef`, `c40b33d726`, `77beba7c92`) and **XSA-310** (`4e70f4476c` "x86/mm: alloc/free_lN_table: Retain partial_flags on -EINTR"): directly audited all fixed sites in `promote_l{2,3,4}_table`, `demote_l{2,3,4}_table`, `validate_page`, `devalidate_page`, `_put_final_page_type`, and `_put_page_type`.
    - Found XSA-310 (`4e70f4476c`) left `else if ( rc == -EINTR && i < LN_PAGETABLE_ENTRIES - 1 )` unchanged in `demote_l{2,3,4}_table` and left `_put_final_page_type:2772` unconditionally setting `PGT_validated` on `-EINTR` -> **`X44-0112-01`**.
    - Found XSA-299 (`18b0ab6978`, `3c15a2d8cc`) and XSA-310 (`4e70f4476c`) left `if ( i )` unchanged in `promote_l{2,3,4}_table` (`mm.c:1458,1469,1588,1604,1795`) even though `PTF_partial_set` can be set at `i == 0` -> **`X44-0112-02`**.
    - Found `demote_l4_table:1994` (`be05b5385f`) was not guarded against partial L4 demotion after failed `promote_l4_table` -> **`X44-0112-03`**.
  - **XSA-286 / XSA-345 / XSA-396 / `16a20963b3`** (PV TLB flush on paging/type changes): audited `mod_l{1,2,3,4}_entry`, `demote_l{1,2,3,4}_table`, and `_put_page_type` for cross-domain stale TLB entries -> **`X44-0112-04`**.
  - **XSA-453** (`03cf7ca23e`, `42a572a38e`): checked speculative lock hardening on `page_lock` (`lock_evaluate_nospec`) and `l3t_lock` (`block_lock_speculation`); complete.
  - **XSA-378** / `c1c9cae3a9` (non-coherent mappings & PV IOMMU): checked `cleanup_page_mappings` (`mm.c:2480-2512`); complete.
- Leads: `X44-0112-01`, `X44-0112-02`, `X44-0112-03`, `X44-0112-04`.
