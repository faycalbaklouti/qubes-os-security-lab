# Findings — X43-0033 (`r43`, `xen/common/grant_table.c:1-1405`)

## LEAD X43-0033-01 | xen/common/grant_table.c:1361 | map_grant_ref undo_out uses stale v2 shah pointer after v2->v1 version switch, corrupting entry 2*ref

- **Path from attacker:**
  1. Guest (any PV, HVM, or PVH domain when grant table v2 is enabled) invokes `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref, ...)` -> `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:51`) or PV hypercall entry -> `do_grant_table_op()` (`xen/common/grant_table.c:3725`) -> `gnttab_map_grant_ref()` (`xen/common/grant_table.c:1398`) -> `map_grant_ref()` (`xen/common/grant_table.c:1002`).
  2. In `map_grant_ref()`: `shared_entry_header(rgt, ref)` (`1083`), `status = &status_entry(rgt, ref)` (`1100`), `act->pin += pin_incr` (`1133`), `grant_read_unlock(rgt)` (`1140`).
  3. Concurrently on a second vCPU, `rd` (which may equal `ld` via self-grant `op->dom = ld->domain_id`) calls `HYPERVISOR_grant_table_op(GNTTABOP_set_version, {version=1})` -> `do_grant_table_op()` (`3811`) -> `gnttab_set_version()` (`3219–3365`).
  4. `map_grant_ref()` fails (e.g., invalid `op->host_addr` in `create_grant_host_mapping()` at `1222`) -> `undo_out:` (`1336`) -> `grant_read_lock(rgt)` (`1349`) -> `status = &shah->flags` (`1360–1361`) -> `reduce_status_for_pin()` (`1371`, `947`) -> `gnttab_clear_flags()` (`xen/arch/x86/include/asm/grant_table.h:62`).

- **Attacker control and defect:**
  `ld`/`rd` controls `op->dom`, reserved grant index `op->ref` (`1 <= ref < GNTTAB_NR_RESERVED_ENTRIES`, i.e., `1..7`), invalid `op->host_addr` to force entry into `undo_out`, and concurrent `GNTTABOP_set_version(1)`. At `1083`, while `rgt->gt_version == 2`, `shah` is computed with 16-byte v2 stride (`(char *)rgt->shared_raw[0] + 16 * ref`). Because `gnttab_set_version()` skips active-pin checks for `i < GNTTAB_NR_RESERVED_ENTRIES` (`3251`), `rd` can switch `rgt->gt_version` from 2 to 1 while `map_grant_ref()` has released `rgt->lock` (`1140`). `gnttab_set_version()` copies reserved entries `0..7` into v1 layout (8-byte stride, `3346`). When `map_grant_ref()` reaches `undo_out`, `shah` is never recomputed:
  ```c
  // xen/common/grant_table.c:1083
  shah = shared_entry_header(rgt, ref);
  ...
  // xen/common/grant_table.c:1351-1371
  if ( unlikely(evaluate_nospec((rgt->gt_version == 1) !=
                                (status == &shah->flags))) )
  {
      if ( ref < GNTTAB_NR_RESERVED_ENTRIES )
          status = evaluate_nospec(rgt->gt_version == 1)
                   ? &shah->flags
                   : &status_entry(rgt, ref);
      else
          status = NULL;
  }
  act = active_entry_acquire(rgt, op->ref);
  act->pin -= pin_incr;
  unlock_out_clear:
  reduce_status_for_pin(rd, act, status, op->flags & GNTMAP_readonly);
  ```
  `&shah->flags` still addresses byte offset `16 * ref`, which in v1 is `&shared_entry_v1(rgt, 2 * ref).flags` instead of `&shared_entry_v1(rgt, ref).flags`.
  - **Consequence 1 (`shown`):** `reduce_status_for_pin()` clears `GTF_reading` (and `GTF_writing` if writable) on wrong v1 entry `2 * ref` (`2, 4, 6, 8, 10, 12, 14` for `ref = 1..7`), corrupting another entry's flags (including non-reserved entries `8, 10, 12, 14` that may already be actively granted to another domain after the switch to v1).
  - **Consequence 2 (`shown`):** `shared_entry_v1(rgt, ref).flags` never has `GTF_reading`/`GTF_writing` cleared even though `act->pin` dropped to 0, leaving reserved entry `ref` stuck marked active in the shared table.
  - **Consequence 3 (`inferred`):** If `rd` granted non-reserved v1 entry `2 * ref` (`8, 10, 12, 14`) to a peer domain after switching to v1 and that peer maps it before `undo_out` runs, clearing `GTF_reading`/`GTF_writing` on entry `2 * ref` can cause `rd`'s guest kernel to observe an inactive status and prematurely recycle a page still actively mapped by the peer domain.

- **Preconditions under Qubes defaults:**
  Requires grant table v2 (`gt->max_version == 2`), which is **disabled** under Qubes OS defaults by patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION 1` at `grant_table.c:186`). Enabled only if the administrator passes `gnttab=max-ver:2` on the Xen boot command line. XSM is off (`# CONFIG_XSM is not set`), and `xsm_grant_mapref(XSM_HOOK)` permits any domain to map grants from `rd` (including self-grant). Requires a domain with >= 2 vCPUs (or two domains) to win the race window between `1140` and `1349`. Nothing essential was left unestablished.

- **Decisive lab observation:**
  With `gnttab=max-ver:2`, run a v2 `GNTTABOP_map_grant_ref` on reserved `ref` in `1..7` designed to fail `create_grant_host_mapping` while concurrently calling `GNTTABOP_set_version(1)` and populating v1 entry `2 * ref` with `GTF_reading | GTF_writing`. Observe that after the failed map returns, v1 entry `ref` still retains `GTF_reading`/`GTF_writing` while v1 entry `2 * ref` had its `GTF_reading`/`GTF_writing` bits cleared by Xen.

- **Duplicate search:**
  - Upstream `git log` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): XSA-501 (`96dfeb4177`) introduced `status = &shah->flags` at `undo_out`, and XSA-517 (`e0a0823ee0`) modified the `if` condition above it without changing line 1376 (`? &shah->flags`); `shah` is still computed only once at line 1092 in upstream `HEAD`. **Not fixed upstream.**
  - `xsa-history.tsv`: XSA-501 and XSA-517 touched this exact block, making this an incomplete fix of XSA-501/XSA-517.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding reports the stale v2 `shah` (`2 * ref`) corruption.

- **Comparison with `r44`:**
  `r44` (`xen/common/grant_table.c:1363`) has the identical code (`? &shah->flags` without recomputing `shah`).

- **Variants:**
  - `xenidx.py similar r43:xen/common/grant_table.c:map_grant_ref`: checked `unmap_common_complete` (1605–1675), `release_grant_for_copy` (2529–2588), `acquire_grant_for_copy` (2597–2907), `gnttab_release_mappings` (3880–4020). Both `unmap_common_complete:1631` and `release_grant_for_copy:2548` already recompute `&shared_entry_v1(rgt, ref).flags` instead of caching `shah` (changed in `96dfeb4177`). `acquire_grant_for_copy:2709` increments `rgt->nr_v2_ops` before dropping `rgt->lock`, blocking `gnttab_set_version(1)` with `-EAGAIN`.
  - `xenidx.py query --tree r43 "grant table lock dropped and reacquired while grant version can change leaving stale status or shared entry pointer"`: checked top hits (`release_grant_for_copy`, `gnttab_set_version`, `gnttab_prepare_for_transfer`, `shared_entry_header`); `gnttab_transfer:2478` rejects version changes with `-EILSEQ` before indexing. No other variant found.

- **Optional features / Qubes defaults:**
  - `opt_gnttab_max_version`: Qubes default is `1`, set by `qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION 1` at `grant_table.c:186`); `libxl_create.c:440–448` inherits this limit into `gt->max_version`. Guests cannot raise `opt_gnttab_max_version` or `gt->max_version` (`gnttab_set_version:3236` returns `-ENOSYS`).

- **Ratings:**
  - `defect: high` — Unpatched upstream incomplete fix of XSA-501/XSA-517 that writes to the wrong grant entry (`2 * ref`, including active non-reserved entries 8/10/12/14) and leaks status flags on `ref`.
  - `trigger under Qubes defaults: low` — Blocked by Qubes patch 1015 (`GNTTAB_MAX_VERSION 1`) unless `gnttab=max-ver:2` is explicitly enabled on the Xen command line.

---

## LEAD X43-0033-02 | xen/common/grant_table.c:1351 | map_grant_ref undo_out fails to detect v2->v1->v2 status frame reallocation, causing xenheap UAF write (unbackported XSA-517)

- **Path from attacker:**
  1. Guest (any PV, HVM, or PVH domain when grant table v2 is enabled) invokes `GNTTABOP_map_grant_ref` -> `do_grant_table_op()` (`3725`) -> `gnttab_map_grant_ref()` (`1398`) -> `map_grant_ref()` (`1002`).
  2. Under `rgt->gt_version == 2`, `map_grant_ref()` caches `status = &status_entry(rgt, ref)` (`1100`, pointer into xenheap page `rgt->status[0]`), pins reserved `ref < 8` (`1133`), and releases `grant_read_unlock(rgt)` (`1140`).
  3. Concurrently on another vCPU, `rd` (can be `ld` itself) calls `GNTTABOP_set_version(1)` -> `gnttab_set_version()` (`3333`) -> `gnttab_unpopulate_status_frames()` (`1907`, `free_xenheap_page(gt->status[0])`), then `GNTTABOP_set_version(2)` -> `gnttab_populate_status_frames()` (`1822`, allocates a new xenheap page for `gt->status[0]`).
  4. `map_grant_ref()` fails (e.g., invalid `op->host_addr` at `1222`) -> `undo_out:` (`1336`) -> `grant_read_lock(rgt)` (`1349`) -> version check (`1351–1352`) -> `reduce_status_for_pin()` (`1371`, `947`) -> `gnttab_clear_flags()` (`asm/grant_table.h:62`).

- **Attacker control and defect:**
  `rd`/`ld` controls `op->ref` (`0 <= ref < 8`), `op->host_addr` (forcing `undo_out`), and the v2->v1->v2 version cycle while `grant_read_lock(rgt)` is dropped (`1140`..`1349`). When `rd` has no guest mappings of `gt->status[0]`, `gnttab_unpopulate_status_frames()` immediately frees the old status page (`free_xenheap_page()` at `1907`). Switching back to v2 restores `rgt->gt_version == 2` with a newly allocated page. In `undo_out`:
  ```c
  // xen/common/grant_table.c:1351-1371
  if ( unlikely(evaluate_nospec((rgt->gt_version == 1) !=
                                (status == &shah->flags))) )
  {
      ...
  }
  act = active_entry_acquire(rgt, op->ref);
  act->pin -= pin_incr;
  unlock_out_clear:
  reduce_status_for_pin(rd, act, status, op->flags & GNTMAP_readonly);
  ```
  Because `rgt->gt_version == 1` is `false` and `status == &shah->flags` is `false`, `false != false` evaluates to `false`, so `status` is never recalculated.
  - **Consequence 1 (`shown`):** `reduce_status_for_pin()` -> `gnttab_clear_flags()` executes an atomic 16-bit bit-clear (`lock andw $~(GTF_reading|GTF_writing), *status`) directly into the freed xenheap page `P_old` at byte offset `2 * ref` (`0..14`), a hypervisor xenheap use-after-free write.
  - **Consequence 2 (`inferred`):** If `P_old` was reallocated to Xen metadata or another domain before line 1371 executes, clearing bits 3–4 at offset `0..14` corrupts hypervisor or cross-domain memory.

- **Preconditions under Qubes defaults:**
  Requires grant table v2 (`gnttab=max-ver:2` on Xen cmdline), which is disabled under Qubes defaults by patch 1015 (`GNTTAB_MAX_VERSION 1`). Also requires a multi-vCPU guest (or two domains) racing `set_version(1)` + `set_version(2)` during `map_grant_ref` `1140..1349`, with `gt->status[0]` unmapped in `rd` so `gnttab_unpopulate_status_frames()` frees it instead of returning `-EBUSY`.

- **Decisive lab observation:**
  With `gnttab=max-ver:2`, instrument or observe `rgt->status[0]` pointer before `1140` (`P_old`) versus at `1351` (`P_new != P_old`), and observe `gnttab_clear_flags()` writing to `P_old + 2 * ref` (e.g., detected by xenheap poisoning/KASAN or by observing bits 3–4 cleared in a freshly reallocated page from `P_old`).

- **Duplicate search:**
  - Upstream `git log` (`/srv/qubes-lab/repos/xen`): fixed upstream by commit `e0a0823ee0` ("gnttab: address fallout from XSA-501", XSA-517 / CVE-2026-79610, 29 Sep 2026), which is **not backported** to `r43` (`4.19.6-9`) or `r44` (`4.22.0-1`).
  - `xsa-history.tsv`: lists `XSA-517` for `xen/common/grant_table.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `work/EXP-U67/covered-clean.md:72` already notes that `4.19.6-9` lacks XSA-517 in `undo_out` (v2 only).

- **Comparison with `r44`:**
  `r44` (`4.22.0-1`, `xen/common/grant_table.c:1353–1367`) also lacks XSA-517 and has the identical vulnerable check.

- **Variants:**
  - Same `xenidx.py similar` and `query` runs as `X43-0033-01`: `unmap_common_complete` (`1628–1631`) and `release_grant_for_copy` (`2544–2553`) recompute `status` fresh under `rgt->lock` rather than holding a pointer across unlock; `acquire_grant_for_copy` (`2709`) holds `rgt->nr_v2_ops` across unlock, blocking v2->v1. No other variant found.

- **Optional features / Qubes defaults:**
  - `opt_gnttab_max_version`: Qubes default is `1` (`qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch`; `libxl_create.c:440–448`). Guests cannot enable v2 without admin boot parameter `gnttab=max-ver:2`.

- **Ratings:**
  - `defect: high` — Unbackported XSA-517 xenheap use-after-free atomic write in both `r43` and `r44`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because patch 1015 disables grant table v2 (`GNTTAB_MAX_VERSION 1`).

---

## LEAD X43-0033-03 | xen/common/grant_table.c:967 | grant_map_exists indexes rgt->active[] with guest-controlled continuation offset without block_speculation or array_index_nospec

- **Path from attacker:**
  1. Compromised PV64 stub domain (`<name>-dm`, e.g., `sys-net-dm` or `sys-usb-dm`; HVM/PVH domains are blocked by `hvm_grant_table_op()` at `xen/arch/x86/hvm/hypercall.c:57`) invokes `HYPERVISOR_grant_table_op(GNTTABOP_cache_flush | (guest_idx << 12), uop, count)`.
  2. `do_grant_table_op()` (`xen/common/grant_table.c:3702, 3712, 3846`) extracts `opaque_in = cmd & GNTTABOP_ARG_MASK` (allowing non-zero `opaque_in` for `GNTTABOP_cache_flush`) and passes `&opaque_in` as `cur_ref` to `gnttab_cache_flush()` (`3680`).
  3. `_cache_flush()` (`3586–3629`) resolves `cflush->a.dev_bus_addr` to `mfn`, looks up `owner = page_get_owner_and_reference(page)` (`3618`), and for any `owner != d` calls `grant_map_exists(d, owner->grant_table, mfn, cur_ref)` (`3629`).
  4. `grant_map_exists()` (`965–969`) loops `for ( ref = *cur_ref; ref < max_iter; ref++ )` and calls `active_entry_acquire(rgt, ref)` (`969` -> `470`: `&_active_entry(rgt, ref)` = `&rgt->active[ref / ACGNT_PER_PAGE][ref % ACGNT_PER_PAGE]`).

- **Attacker control and defect:**
  The attacker controls both `cflush->a.dev_bus_addr` (any valid MFN owned by another domain such as dom0, e.g., obtained from `op->dev_bus_addr` of any grant map at `1329`) and the 20-bit continuation value `*cur_ref = cmd & 0xfffff000` (arbitrary multiple of 4096 up to `0xfffff000`).
  ```c
  // xen/common/grant_table.c:965-975
  max_iter = min(*cur_ref + (1 << GNTTABOP_CONTINUATION_ARG_SHIFT),
                 nr_grant_entries(rgt));
  for ( ref = *cur_ref; ref < max_iter; ref++ )
  {
      struct active_grant_entry *act = active_entry_acquire(rgt, ref);

      if ( act->pin && act->domid == ld->domain_id &&
           mfn_eq(act->mfn, mfn) )
          return act;
      active_entry_release(act);
  }
  ```
  `nr_grant_entries(rgt)` runs `block_speculation()` before `max_iter` is computed, not after the loop branch `ref < max_iter` (`967`). Unlike all four other guest-reachable `active_entry_acquire()` callers (`map_grant_ref:1083`, `unmap_common:1488`, `acquire_grant_for_copy:2630`, `swap_grant_ref:3508`), there is neither `block_speculation()` nor `array_index_nospec(ref, max_iter)` between the bounds check (`967`) and indexing `rgt->active[ref / ACGNT_PER_PAGE]` (`470`).
  - **Consequence 1 (`shown`):** Speculative misprediction of `ref < max_iter` executes `rgt->active[ref / ACGNT_PER_PAGE]` with an attacker-controlled out-of-bounds index (spanning up to `2^25` pointer slots past `rgt->active`), followed by dependent speculative loads of `act->lock`, `act->pin`, `act->domid`, and `act->mfn`.
  - **Consequence 2 (`inferred`):** Creates a Spectre v1 speculative out-of-bounds read gadget in Xen despite `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` being enabled in Qubes `xen/.config`.

- **Preconditions under Qubes defaults:**
  Reachable on Qubes 4.3 (`r43`, Xen `4.19.6-9`) from any PV64 stub domain (`<name>-dm`, default for HVM qubes including `sys-net` and `sys-usb`). Does not require non-default Xen boot options, grant v2, or XSM changes; `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` are enabled. Not reachable from HVM/PVH qubes (`hvm_grant_table_op:57` returns `-ENOSYS` for `GNTTABOP_cache_flush`). Whether the resulting speculative sequence yields a measurable microarchitectural side channel on specific Intel/AMD CPUs was not tested in source review.

- **Decisive lab observation:**
  Inspect compiled `xen-syms` disassembly of `grant_map_exists` (or `_cache_flush` if inlined) in `r43`: verify there is no `lfence` (`block_speculation`) or conditional-move mask (`array_index_nospec`) between the `ref < max_iter` branch and the `rgt->active[ref >> 7]` load, and confirm from a PV64 stub domain that `GNTTABOP_cache_flush | (idx << 12)` reaches `grant_map_exists` with arbitrary `idx` (returning `-EINVAL` architecturally when `idx << 12 >= nr_grant_entries`).

- **Duplicate search:**
  - Upstream `git log` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): commit `5642a6055c` ("x86/gnttab: do not implement GNTTABOP_cache_flush", May 2025) disabled `GNTTABOP_cache_flush` on x86 via `#ifdef CONFIG_HAS_GRANT_CACHE_FLUSH` (remaining enabled on ARM with the exact same unhardened loop at `968–970`). Not backported to `r43` (`4.19.6-9`).
  - `xsa-history.tsv`: no XSA for missing nospec in `grant_map_exists`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `work/EXP-U67/covered-clean.md:82` reports an unrelated `CLFLUSH` `#PF` crash in `_cache_flush` (`4.19.6-9`), not the missing `block_speculation()`/`array_index_nospec()` in `grant_map_exists`.

- **Comparison with `r44`:**
  `r44` (`4.22.0-1`) wraps `grant_map_exists` in `#ifdef CONFIG_HAS_GRANT_CACHE_FLUSH` (`950`), which is off on x86, so `r44` x86 does not build this function (though the unhardened code itself is unchanged on ARM).

- **Variants:**
  - `xenidx.py similar r43:xen/common/grant_table.c:grant_map_exists` and `xenidx.py query --tree r43 "guest-controlled continuation offset used to index active grant table array without block_speculation or array_index_nospec"`: checked `map_grant_ref:1083`, `unmap_common:1488`, `acquire_grant_for_copy:2630`, `swap_grant_ref:3508` (all call `block_speculation()`), `gnttab_get_shared_frame_mfn:4217` and `gnttab_get_status_frame_mfn:4186` (both use `array_index_nospec()`). `grant_map_exists` is the sole unhardened guest-indexed `active_entry_acquire` caller.

- **Optional features / Qubes defaults:**
  - PV64 stub domains: Qubes default for every HVM qube (`qubes-core-admin/qubes/vm/qubesvm.py:869,1135`, including `sys-net` and `sys-usb`).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`: enabled in `r43/xen/.config`.
  - `GNTTABOP_cache_flush`: unconditionally built on x86 in `r43` (no Kconfig toggle in Xen 4.19).

- **Ratings:**
  - `defect: medium` — Missing Spectre v1 bounds-check hardening (`block_speculation`/`array_index_nospec`) on a guest-controlled array index where Xen explicitly hardens every sibling caller of `active_entry_acquire`.
  - `trigger under Qubes defaults: high` — Directly reachable in Qubes 4.3 (`r43`) from any compromised PV64 stub domain with default configuration.

---

## LEAD X43-0033-04 | xen/common/grant_table.c:1339 | map_grant_ref undo_out ignores replace_grant_host_mapping() error return before releasing page, type, and pin references

- **Path from attacker:**
  1. A PV domain `ld` with IOMMU page-table sync enabled (`!paging_mode_translate(ld) && need_iommu_pt_sync(ld)`) invokes `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref)` (`op->flags` includes `GNTMAP_host_map`, without `GNTMAP_contains_pte`, and `op->dom = rd != ld`) -> `do_grant_table_op()` (`3725`) -> `gnttab_map_grant_ref()` (`1398`) -> `map_grant_ref()` (`1002`).
  2. `map_grant_ref()` installs the writable PV L1 PTE (`_PAGE_PRESENT | _PAGE_RW | _PAGE_GNTTAB`) into `ld`'s pinned L1 page table via `create_grant_host_mapping()` (`1222` -> `xen/arch/x86/pv/grant_table.c:100`) and sets `host_map_created = true` (`1226`).
  3. Line `1246` enters `if ( ld != rd && gnttab_need_iommu_mapping(ld) )`; failure in `radix_tree_insert()` (`1258`, e.g., `-ENOMEM`), `node.cnt` overflow (`1269`, `-EBUSY`), or `iommu_legacy_map()` (`1293`, e.g., `iommu_iotlb_flush` error without `domain_crash`) sets `rc = GNTST_general_error` and branches to `undo_out` (`1314`).
  4. Concurrently on a second vCPU of `ld`, an `mmu_update` clears the L2 entry pointing to that pinned L1 page table (leaving the pinned `PGT_l1_page_table` intact with its new grant PTE).
  5. `undo_out:` (`1336–1348`) calls `replace_grant_host_mapping(op->host_addr, mfn, 0, op->flags)` (`1339` -> `xen/arch/x86/pv/grant_table.c:256`, where `map_guest_l1e()` returns `NULL` and returns `GNTST_general_error`), discards the return value, and executes `put_page_type(pg)` (`1344`), `put_page(pg)` (`1347`), and `act->pin -= pin_incr` (`1368`).

- **Attacker control and defect:**
  `ld` controls `op->host_addr`, the L2/L1 page-table hierarchy (via `MMUEXT_PIN_L1_TABLE` + `mmu_update`), and timing of concurrent vCPUs. Look at `undo_out`:
  ```c
  // xen/common/grant_table.c:1336-1348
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
  Unlike `unmap_common()` (`1524–1527`), which checks `replace_grant_host_mapping() < 0` and refuses to drop references on failure, line 1339 ignores the return code completely. Commit `95906bf0f0` (2017) assumed only `iommu_map()` errors could reach `undo_out` with `host_map_created == true` and that `iommu_map()` always calls `domain_crash(ld)` (`iommu.c:370`); however, `radix_tree_insert()` (`-ENOMEM`), `node.cnt` overflow (`-EBUSY`), and `iommu_iotlb_flush()` errors return failure without calling `domain_crash(ld)`.
  - **Consequence 1 (`shown`):** When `replace_grant_pv_mapping()` fails (e.g., `map_guest_l1e()` returns `NULL` because the pinned L1 table was detached from L2), the writable L1 PTE (`_PAGE_PRESENT | _PAGE_RW | _PAGE_GNTTAB`) remains installed in `ld`'s pinned L1 page table while `map_grant_ref()` releases `pg`'s `PGT_writable_page` type reference, page reference, and `act->pin`/`GTF_reading`/`GTF_writing`.
  - **Consequence 2 (`inferred`):** Re-attaching the pinned L1 table to L2 gives `ld` a dangling writable hardware PTE to `mfn` after `rd` frees or returns `mfn` to Xen, allowing arbitrary read/write of a reallocated Xen or other-domain page (cross-domain/hypervisor memory corruption).

- **Preconditions under Qubes defaults:**
  Requires an untrusted PV domain with `gnttab_need_iommu_mapping(ld)` (`!paging_mode_translate(ld) && need_iommu_pt_sync(ld)`), i.e., a PV domain with PCI passthrough, PLUS a failure in `1258–1293` (e.g., Xen heap `-ENOMEM` in `radix_tree_insert` or `iommu_iotlb_flush` error; `node.cnt` 31-bit overflow is prevented by `max_maptrack_frames`). Under Qubes OS defaults, untrusted driver domains (`sys-net`, `sys-usb`) run in `hvm` mode (`paging_mode_translate == true`), PV64 stubdoms have no PCI devices (`need_iommu_pt_sync == false`), and only trusted dom0 is PV+IOMMU. Could not establish a deterministic guest-controlled non-crashing failure in `1258–1293` without Xen heap memory pressure.

- **Decisive lab observation:**
  In a PV domain with `need_iommu_pt_sync(ld)` (e.g., with fault injection on `radix_tree_insert` at `1258`), detach a pinned L1 table from L2 between `create_grant_host_mapping` (`1222`) and `replace_grant_host_mapping` (`1339`), and observe that `map_grant_ref` returns `GNTST_general_error`, drops `pg`'s page/type refcounts and `act->pin` to 0, yet the pinned L1 table still contains a present writable PTE for `mfn`.

- **Duplicate search:**
  - Upstream `git log` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): introduced in `95906bf0f0` (2017) and unchanged at upstream `HEAD` line 1348. **Not fixed upstream.**
  - `xsa-history.tsv`: no XSA addresses this ignored return value.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding reports ignored `replace_grant_host_mapping()` return in `map_grant_ref:1339`.

- **Comparison with `r44`:**
  `r44` (`xen/common/grant_table.c:1341`) has the identical code.

- **Variants:**
  - `grep replace_grant_host_mapping` and `xenidx.py query --tree r43 "undo error path unmapping grant host mapping ignores error return before calling put_page and put_page_type"`: only one other caller of `replace_grant_host_mapping` exists (`unmap_common:1524`), which properly checks `rc < 0` and aborts before clearing `map->flags` or dropping page/type refs. No other variant found.

- **Optional features / Qubes defaults:**
  - `virt_mode` for PCI driver domains: Qubes defaults to `hvm` (`qubes-core-admin/qubes/vm/qubesvm.py:261,840`, `paging_mode_translate == true`); PV64 stubdoms have no PCI passthrough (`need_iommu_pt_sync == false`). Guests cannot change their own `virt_mode` or IOMMU assignment.

- **Ratings:**
  - `defect: high` — Dropping page/type/grant references while ignoring a failed PV PTE teardown leaves a dangling writable hardware PTE (page UAF) in `r43`, `r44`, and upstream `HEAD`.
  - `trigger under Qubes defaults: low` — Untrusted Qubes domains do not combine PV mode with `need_iommu_pt_sync` under defaults (only trusted dom0 does), and triggering `1258–1293` failure without `domain_crash` additionally requires Xen heap `-ENOMEM` or IOTLB flush failure.

---

## LEAD X43-0033-05 | xen/common/grant_table.c:515 | get_paged_frame hits ASSERT_UNREACHABLE() when check_get_page_from_gfn() returns -EPERM for p2m_mmio_direct

- **Path from attacker:**
  1. HVM/PVH driver domain with PCI passthrough (`sys-net`, `sys-usb`) holds `p2m_mmio_direct` P2M entries for its assigned PCI BARs.
  2. Guest invokes `HYPERVISOR_grant_table_op(GNTTABOP_copy)` with `source`/`dest` `domid == DOMID_SELF`, `!gref_flag`, and `u.gmfn` set to a `p2m_mmio_direct` GFN -> `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:50`) -> `do_grant_table_op()` (`3795`) -> `gnttab_copy()` -> `gnttab_copy_one()` -> `gnttab_copy_claim_buf()` (`3028`) -> `get_paged_frame()` (`498`). (Also reachable by granting that GFN and calling `GNTTABOP_map_grant_ref` -> `map_grant_ref:1118` or `acquire_grant_for_copy:2804,2814,2825`.)
  3. `get_paged_frame()` calls `check_get_page_from_gfn(rd, _gfn(gfn), readonly, &p2mt, page)` (`505` -> `xen/common/memory.c:1950–1955`), which returns `-EPERM` when `p2mt == p2m_mmio_direct`.
  4. `switch ( rc )` (`506–520`) lacks `case -EPERM:` and enters `default: ASSERT_UNREACHABLE();` (`515`).

- **Attacker control and defect:**
  The driver domain supplies `gfn` pointing to any of its `p2m_mmio_direct` PCI BAR frames.
  ```c
  // xen/common/grant_table.c:505-520
  rc = check_get_page_from_gfn(rd, _gfn(gfn), readonly, &p2mt, page);
  switch ( rc )
  {
  case 0:
      break;

  case -EAGAIN:
      return GNTST_eagain;

  default:
      ASSERT_UNREACHABLE();
      /* Fallthrough */

  case -EINVAL:
      return GNTST_bad_page;
  }
  ```
  - **Consequence 1 (`shown`):** On `CONFIG_DEBUG=y` Xen builds (`xen/include/xen/bug.h:142`), `ASSERT_UNREACHABLE()` invokes `assert_failed("unreachable")`, immediately crashing the host hypervisor.
  - **Consequence 2 (`shown`):** On Qubes release builds (`# CONFIG_DEBUG is not set`, `xen/include/xen/bug.h:145`), `ASSERT_UNREACHABLE()` compiles to `do { } while (0)` and safely falls through to `return GNTST_bad_page;` (with no page reference leaked because `check_get_page_from_gfn` calls `put_page` at `memory.c:1953`).

- **Preconditions under Qubes defaults:**
  Any HVM/PVH driver domain with PCI passthrough (`sys-net`, `sys-usb`) deterministically reaches line 515 under Qubes defaults, with no special Xen command-line options or XSM changes. However, Qubes ships release builds (`# CONFIG_DEBUG is not set` in `qubes-vmm-xen/config:140` / `r43/xen/.config`), where `ASSERT_UNREACHABLE()` is a no-op. Only debug hypervisors (`CONFIG_DEBUG=y`) crash.

- **Decisive lab observation:**
  On a `CONFIG_DEBUG=y` Xen build, issue `GNTTABOP_copy` with `DOMID_SELF` and a `p2m_mmio_direct` PCI BAR GFN from an HVM driver domain and observe Xen panicking with `Assertion 'unreachable' failed at common/grant_table.c:515`. On a release Qubes build, observe `GNTST_bad_page` returned cleanly.

- **Duplicate search:**
  - Upstream `git log` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): unchanged since `9781b51efd`; `-EPERM` was added to `check_get_page_from_gfn()` later by XSA-378 (`753cb68e65`). **Not fixed upstream.**
  - `xsa-history.tsv`: no XSA fixes `get_paged_frame:515`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **known duplicate** of tracker item `11327-09` (`work/EXP-U67/SUMMARY.md:20` `EXP-U67-D03`, `work/XK-e2e2/kits/03-gnttab-eperm`, `work/XV-004/VARIANTS.md:24` `X44-0096-04`).

- **Comparison with `r44`:**
  `r44` (`xen/common/grant_table.c:515`) has the identical code.

- **Variants:**
  - `xenidx.py similar r43:xen/common/grant_table.c:get_paged_frame` and `xenidx.py query --tree r43 "switch on check_get_page_from_gfn return code missing EPERM reaches ASSERT_UNREACHABLE"`: hit `xen/arch/x86/hvm/emulate.c:468–500` (`hvmemul_acquire_page`), which has the exact same `switch` missing `case -EPERM:` and hitting `ASSERT_UNREACHABLE()` at `483` (also tracked in `work/XV-004/VERIFY.md:97` / `X44-0031-03`). Other callers of `check_get_page_from_gfn()` (`hvm.c:2741`, `memory.c:1976`, `domain.c:1572`, `altp2m.c:62`) treat any non-zero return as error.

- **Optional features / Qubes defaults:**
  - PCI passthrough (`p2m_mmio_direct`): enabled by default for `sys-net` and `sys-usb` in Qubes OS (`qubes-core-admin`).
  - `CONFIG_DEBUG`: off by default in Qubes (`qubes-vmm-xen/config:140`, `# CONFIG_DEBUG is not set`; `xen.spec.in:500` enables only for `%bcond_with debug`). Guests cannot change it.

- **Ratings:**
  - `defect: medium` — Missing `-EPERM` case hits `ASSERT_UNREACHABLE()`, causing a guest-triggerable host crash on debug Xen builds (duplicate of `11327-09`).
  - `trigger under Qubes defaults: low` — Line 515 is reached by `sys-net`/`sys-usb` under Qubes defaults, but Qubes ships `# CONFIG_DEBUG is not set`, so `ASSERT_UNREACHABLE()` is compiled out to a no-op returning `GNTST_bad_page`.
