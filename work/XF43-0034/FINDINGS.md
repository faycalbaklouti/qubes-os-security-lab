# Findings — X43-0034 (`xen/common/grant_table.c:1406-2588`, `r43`)

## LEAD X43-0034-01 | xen/common/grant_table.c:1467 | unmap_common() double-reads unlocked map->ref into op->ref and ref before validating only ref

- **Path:** HVM/PVH guest (`hvm_grant_table_op` at `xen/arch/x86/hvm/hypercall.c:52,61` -> `do_grant_table_op` at `xen/common/grant_table.c:3734-3741`) or PV64 stub domain (`do_grant_table_op` at `:3734-3741` or `:3750-3757`) -> `gnttab_unmap_grant_ref` (`:1714`) / `gnttab_unmap_and_replace` (`:1779`) -> `unmap_grant_ref` (`:1692`) / `unmap_and_replace` (`:1758`) -> `unmap_common` (`:1467-1468`), followed by `unmap_common_complete` (`:1626-1631`, invoked at `:1724,:1739,:1789,:1804`).
- **Attacker control and defect:** A multi-vCPU guest controls `op->handle` and concurrent map/unmap calls on the same handle, which mutate `lgt->maptrack` entries without holding `rgt` or `act->lock` (`put_maptrack_handle` writes `MAPTRACK_TAIL = ~0u` to `map->ref` at `:617`; `map_grant_ref` writes a new `map->ref` at `:1325`). Before acquiring `act->lock`, `unmap_common()` reads `map->ref` twice without `ACCESS_ONCE`/`read_atomic`:
  ```c
  /* xen/common/grant_table.c:1466-1508 */
  op->rd = rd;
  op->ref = map->ref;
  ref = map->ref;
  ...
  smp_rmb();
  if ( unlikely(ref >= nr_grant_entries(rgt)) )
      ...
  block_speculation();
  act = active_entry_acquire(rgt, ref);
  flags = read_atomic(&map->flags);
  smp_rmb();
  if ( unlikely(!flags) || unlikely(map->domid != dom) ||
       unlikely(map->ref != ref) )
      ...
  ```
  `unmap_common()` checks `ref < nr_grant_entries(rgt)` (`:1478`) and `map->ref == ref` (`:1503`), but never checks or reassigns `op->ref`. `unmap_common_complete()` then consumes `op->ref` directly:
  ```c
  /* xen/common/grant_table.c:1626-1631 */
  act = active_entry_acquire(rgt, op->ref);
  if ( evaluate_nospec(rgt->gt_version == 1) )
      status = &shared_entry_v1(rgt, op->ref).flags;
  ```
  Consequences:
  - `shown`: Under C semantics and `-fno-strict-aliasing` (`Config.mk:174`), lines `:1467-1468` form an unguarded double read of concurrently modified memory where `op->ref` is neither validated nor updated to `ref`.
  - `inferred`: If the compiler emits two distinct memory loads for `map->ref`, a concurrent unmap/remap of `op->handle` between `:1467` and `:1468` lets `op->ref` hold `MAPTRACK_TAIL` (`~0u`) or a stale ref while `ref` matches the remapped entry at `:1503`, causing `unmap_common_complete()` (`:1626-1629`) to access `rgt->active` / `rgt->shared_v1` out of bounds or decrement `act->pin` on the wrong active entry (without catching underflow in release builds where `ASSERT` at `:1645,:1662` is compiled out).
- **Preconditions under Qubes defaults:** Multi-vCPU HVM, PVH, driver domain, or PV64 stub domain; XSM off (`xsm_grant_unmapref` returns 0); requires the compiled hypervisor binary to emit two separate loads of `map->ref` at `:1467-1468`. Could not inspect `r43`'s compiled `xen-syms` in this source-only review; tracker `XV-011` found that GCC 14.3.1 on the matching `r44` build coalesced both reads into a single register load.
- **Decisive observation:** Disassemble `unmap_common` (and its inlined sites in `gnttab_unmap_grant_ref` and `gnttab_unmap_and_replace`) in the shipped `r43` `xen-syms` to check whether `map->ref` is loaded once or twice; if loaded twice, racing unmap/remap on the same handle would enter `unmap_common_complete()` with `op->ref != ref`.
- **Duplicate search:**
  - `git log -L` in newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): still present at `xen/common/grant_table.c:1482-1483`; introduced by commit `a62776332cac` ("grant_table: harden bound accesses", 2019-07-31) when `ref = map->ref;` was added below `op->ref = map->ref;`.
  - `xsa-history.tsv`: `unmap_common` was modified by XSA-218 (`b7f6cbb9d43f`) and XSA-224 (`11fc7ccb7217`), both predating `a62776332cac`; no XSA addresses this double-read.
  - Tracker `/srv/qubes-lab/tracker`: duplicate of `X44-0097-01` (`work/XV-011/VERIFY.md:88`, `work/XV-011/drafts/X44-0097-01.md`).
- **Comparison with `r44`:** Identical code at `r44/xen/common/grant_table.c:1469-1470`.
- **Variants:** Ran `xenidx.py similar r43:xen/common/grant_table.c:unmap_common` and `xenidx.py query --tree r43 "read shared maptrack or grant entry field twice without atomic copy before bounds check"`. Checked hits `gnttab_release_mappings` (`:3926`, single read at teardown), `map_grant_ref` (`:1073`, local stack copy `op->ref`), `unmap_common_complete` (`:1605`), `grant_map_exists` (`:950`), `put_maptrack_handle` (`:609`), `get_maptrack_handle` (`:634`), `_get_maptrack_handle` (`:538`), and `steal_maptrack_handle` (`:577`); none exhibit an unlocked double-read of a maptrack entry.
- **Optional features/modes/parameters:** Grant table v1 (`GNTTAB_MAX_VERSION = 1` via Qubes patch 1015 at `xen/common/grant_table.c:186`; `gnttab_max_frames=2048` and `gnttab_max_maptrack_frames=4096` from `qubes-vmm-xen/xen.spec.in:773,783`, not guest-changeable); >= 2 vCPUs (default in `qubes-core-admin` for standard qubes, not guest-changeable); compiler codegen (`gcc 14.3.1-4.fc41`, package build time, not guest-changeable).
- **Ratings:**
  - `defect: medium` — Source performs two unsynchronized non-atomic reads of `map->ref` and validates only the second copy while forwarding the first to an unchecked consumer.
  - `trigger under Qubes defaults: low` — Source-level fragility; GCC 14.3.1 `-O2` coalesces the two reads in the matching `r44` build (`XV-011`), making divergence unlikely in the shipped `r43` binary unless codegen differs.

## LEAD X43-0034-02 | xen/common/grant_table.c:1448 | unmap_common() returns after domain_crash(ld) without setting op->status, leaking 2 uninitialized Xen stack bytes

- **Path:** HVM/PVH guest (`hvm_grant_table_op` at `xen/arch/x86/hvm/hypercall.c:52,61` -> `do_grant_table_op` at `xen/common/grant_table.c:3734-3741`) or PV64 stub domain (`do_grant_table_op` at `:3734-3741` or `:3750-3757`) -> `gnttab_unmap_grant_ref` (`:1703,1714,1716`) / `gnttab_unmap_and_replace` (`:1768,1779,1781`) -> `unmap_grant_ref` (`:1686-1693`) / `unmap_and_replace` (`:1752-1759`) -> `unmap_common` (`:1444-1450`).
- **Attacker control and defect:** `gnttab_unmap_grant_ref()` (`:1703`) and `gnttab_unmap_and_replace()` (`:1768`) allocate `struct gnttab_unmap_common common[GNTTAB_UNMAP_BATCH_SIZE]` uninitialized on the Xen stack. Both `unmap_grant_ref()` (`:1687-1690`) and `unmap_and_replace()` (`:1753-1756`) initialize `done`, `new_addr`/`dev_bus_addr`, `rd`, and `mfn`, but not `common->status`:
  ```c
  /* xen/common/grant_table.c:1686-1694 */
  /* Intialise these in case common contains old state */
  common->done = 0;
  common->new_addr = 0;
  common->rd = NULL;
  common->mfn = INVALID_MFN;

  unmap_common(common);
  op->status = common->status;
  ```
  In `unmap_common()`, when `rcu_lock_domain_by_id(dom)` returns `NULL`, it calls `domain_crash(ld)` and returns without setting `op->status`:
  ```c
  /* xen/common/grant_table.c:1443-1450 */
  dom = map->domid;
  if ( unlikely((rd = rcu_lock_domain_by_id(dom)) == NULL) )
  {
      /* This can happen when a grant is implicitly unmapped. */
      gdprintk(XENLOG_INFO, "Could not find domain %d\n", dom);
      domain_crash(ld); /* naughty... */
      return;
  }
  ```
  Because `domain_crash(ld)` does not abort the current hypercall, execution returns to `unmap_grant_ref:1693` / `unmap_and_replace:1759`, copying uninitialized 16-bit `common->status` into `op->status`, and `gnttab_unmap_grant_ref:1716` / `gnttab_unmap_and_replace:1781` writes those 2 uninitialized Xen stack bytes to guest memory via `__copy_field_to_guest(uop, &op, status)`.
  Consequences:
  - `shown`: 2 bytes of uninitialized Xen stack memory (`common[i].status` on the first batch, or prior batch status later) are written to guest memory `uop->status` whenever `rcu_lock_domain_by_id(dom)` returns `NULL`.
  - `inferred`: A cooperating domain sharing the `uop` guest page (or another vCPU of `ld` racing before `domain_crash`'s asynchronous `vcpu_pause_nosync` halts it) can read the 2 leaked Xen stack bytes even though `ld` is crashed.
- **Preconditions under Qubes defaults:** Requires a maptrack entry in `ld` with `map->flags != 0` whose `map->domid` points to a domain already removed from `domain_hash`. Under Qubes defaults this is reachable by a PV64 domain (stub domain) that implicitly overwrites a grant PTE (releasing the page reference while leaving the maptrack entry active, per `:1446` and `xen/arch/x86/mm.c:1206-1215`) once the granting peer domain exits and is reaped, or via a narrow race if `rd` is destroyed between `:1435` and `:1444`. Observing the leaked bytes requires a second cooperating domain mapped to the `uop` page or a concurrent vCPU of `ld`. Could not verify `r43`'s compiled stack layout in this source-only review; tracker `XV-011` confirmed `common[].status` is not zeroed in `r44`'s GCC 14.3.1 binary.
- **Decisive observation:** Pre-fill `uop[0].status` in a page shared with an observer domain with a sentinel value, trigger `GNTTABOP_unmap_grant_ref` on a handle whose `map->domid` was already reaped, and observe that `uop[0].status` changes to a non-`GNTST_*` 16-bit Xen stack value while `ld` crashes.
- **Duplicate search:**
  - `git log -L` in newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`): still unfixed at `xen/common/grant_table.c:1459-1465`, `:1701-1708`, `:1767-1774` (present since 2007 commits `f42eb8636f52` / `0dbfd093a200` / `606ab7a46826` / `e26560a4b056`).
  - `xsa-history.tsv`: no XSA fixes this uninitialized status write.
  - Tracker `/srv/qubes-lab/tracker`: duplicate of `X44-0097-03` (`work/XV-011/SUMMARY.md:20`, `work/XV-011/VERIFY.md:104`, `work/XV-011/drafts/X44-0097-03.md`).
- **Comparison with `r44`:** Identical code at `r44/xen/common/grant_table.c:1446-1452`, `:1688-1696`, `:1754-1762`, `:1705,1718`, `:1770,1783`.
- **Variants:** Ran `xenidx.py similar r43:xen/common/grant_table.c:unmap_common` and `xenidx.py query --tree r43 "return early after domain_crash without initializing status field copied to guest"`, plus grep of `domain_crash` and `->status` across `xen/common/grant_table.c`. Checked `unmap_and_replace` / `gnttab_unmap_and_replace` (same root defect via `unmap_common:1448`, included above), `map_grant_ref` (sets `op->status` on all return paths `:1031,:1040,:1047,:1055,:1065,:1331,:1378`), `gnttab_setup_table`, `gnttab_query_size`, `gnttab_transfer`, and `gnttab_unpopulate_status_frames` (returns error code directly, no uninitialized struct status copied to guest).
- **Optional features/modes/parameters:** Grant table v1 (`GNTTAB_MAX_VERSION = 1` via Qubes patch 1015); implicit PTE-overwrite path requires a PV64 guest (`CONFIG_PV=y` in `xen/.config`; HVM qubes run with PV64 Linux stub domains configured by `qubes-core-admin` / `libxl`; guest cannot change its own domain type); XSM off (dummy policy).
- **Ratings:**
  - `defect: high` — Unconditional omission of `op->status` on `unmap_common:1448` combined with uninitialized `common[].status` copies 2 uninitialized Xen stack bytes to guest memory.
  - `trigger under Qubes defaults: low` — Requires a PV64 stubdom with an implicitly unmapped grant whose granter domain is subsequently destroyed, crashes the caller domain, and leaks only 2 stack bytes requiring a cooperating domain sharing the `uop` page (or pre-pause vCPU race) to read.
