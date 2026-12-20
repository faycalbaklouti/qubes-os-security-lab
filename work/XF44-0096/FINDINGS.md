# Findings for Chunk X44-0096 (`xen/common/grant_table.c:1-1407`, tree `r44`)

## LEAD X44-0096-01 | xen/common/grant_table.c:1362 | Stale v2 shah pointer in map_grant_ref() undo_out corrupts shared_v1[2 * ref].flags after v2->v1 switch

- **Path from attacker to line:**
  `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3730`) -> `gnttab_map_grant_ref()` (`:1400`) -> `map_grant_ref()` (`:1004`), racing with `HYPERVISOR_grant_table_op(GNTTABOP_set_version)` -> `gnttab_set_version()` (`:3221`).
- **Attacker control and bug:**
  When `rd` uses grant table v2 and `ld` (which may equal `rd`) maps a reserved grant reference `1 <= ref < GNTTAB_NR_RESERVED_ENTRIES` (`1..7`), `map_grant_ref()` caches `shah = shared_entry_header(rgt, ref)` (`:1085`), which under v2 points to `&shared_v2[0][ref].hdr` at byte offset `16 * ref` in `rgt->shared_raw[0]`. After incrementing `act->pin` (`:1134`) and releasing `rgt->lock` (`:1142`) without incrementing `rgt->nr_v2_ops`, `rd` can switch `v2 -> v1` via `gnttab_set_version(1)` because `gnttab_set_version()` skips pin checks for `i < GNTTAB_NR_RESERVED_ENTRIES` (`:3254`). If `map_grant_ref()` then fails (e.g., invalid `host_addr` or flags in `create_grant_host_mapping()`) and enters `undo_out`:
  ```c
  /* xen/common/grant_table.c:1353-1367 */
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
  ```
  `shah` is never recomputed for v1 (8-byte stride `&shared_entry_v1(rgt, ref).flags`), so `&shah->flags` points to `&shared_entry_v1(rgt, 2 * ref).flags`. `reduce_status_for_pin()` (`:1373`) clears `GTF_reading | GTF_writing` on entry `2 * ref` (e.g., `ref = 1` clears active flags on `ref = 2`, `GNTTAB_RESERVED_CONSOLE`, even if another domain holds a live mapping) while leaving `shared_v1[ref].flags` stuck set.
- **Preconditions under Qubes defaults:**
  Requires grant table v2 enabled (`gt->max_version == 2`). Under Qubes OS defaults, patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` sets `GNTTAB_MAX_VERSION 1`, disabling v2 unless booted with `gnttab=max-ver:2`. Enabled by default on upstream Xen. XSM dummy policy permits self- or peer-mapping.
- **Decisive observation for a lab test:**
  On a Xen build with `gnttab=max-ver:2`, when a reserved v2 grant (`1 <= ref < 8`) races a failing `GNTTABOP_map_grant_ref` against `GNTTABOP_set_version(1)`, observe `shared_v1[2 * ref].flags` having `GTF_reading | GTF_writing` unexpectedly cleared while `shared_v1[ref].flags` retains stale `GTF_reading | GTF_writing` with `act->pin == 0`.
- **Duplicate search:**
  - Upstream `4.23-unstable` (`/srv/qubes-lab/repos/xen/xen/common/grant_table.c:1365-1380`): **still unfixed** even after XSA-501 (`96dfeb4177`) and XSA-517 (`e0a0823ee0`), which kept `status = evaluate_nospec(rgt->gt_version == 1) ? &shah->flags : ...` without recomputing `shah`.
  - `xsa-history.tsv`: XSA-501 and XSA-517 touched this exact block but did not fix the stale `shah` offset on `v2 -> v1`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no entry for stale `shah` / `shared_v1[2 * ref]`.
- **r43 comparison:**
  `r43` has the exact same code at `xen/common/grant_table.c:1351-1365`.
- **Variants:**
  Checked `xenidx.py similar r44:xen/common/grant_table.c:map_grant_ref` and `xenidx.py query --tree r44 "recalculating grant table status or shared entry pointer after dropping grant read lock and version change"`: `unmap_common_complete` (`:1630`), `release_grant_for_copy` (`:2546`), and `gnttab_release_mappings` (`:3950`) recompute `&shared_entry_v1(rgt, ref).flags` fresh under `rgt->lock`; `acquire_grant_for_copy` (`:2711`) blocks `v2 -> v1` via `rgt->nr_v2_ops`. No other variant found.
- **Confidence:**
  **medium** — the code defect is unambiguous and unfixed upstream, but impact is constrained under Qubes defaults by patch `1015` (v2 off unless `gnttab=max-ver:2`) and the corruption stays within `rd`'s own shared grant table flags.

---

## LEAD X44-0096-02 | xen/common/grant_table.c:1341 | map_grant_ref() undo_out ignores replace_grant_host_mapping() error before dropping page references

- **Path from attacker to line:**
  `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3730`) -> `gnttab_map_grant_ref()` (`:1400`) -> `map_grant_ref()` (`:1004`), combined with `HYPERVISOR_mmu_update` on another vCPU of a PV domain with IOMMU.
- **Attacker control and bug:**
  After `create_grant_host_mapping()` installs a `_PAGE_GNTTAB` L1 PTE for `rd`'s page (`host_map_created = true`, `:1228-1232`), if `ld != rd && gnttab_need_iommu_mapping(ld)` fails in `radix_tree_insert()` or `iommu_legacy_map()` (`:1249-1316`), control jumps to `undo_out`:
  ```c
  /* xen/common/grant_table.c:1338-1349 */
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
  Unlike `unmap_common()` (`:1525`), `undo_out` discards the return value of `replace_grant_host_mapping()`. If another vCPU of PV domain `ld` concurrently clears the grant L1 PTE via `HYPERVISOR_mmu_update` (`mod_l1_entry` -> `put_page_from_l1e` at `xen/arch/x86/mm.c:1234`, which already drops the page/type ref) or unlinks the L2 entry while keeping the L1 table pinned (so `replace_grant_pv_mapping` returns `GNTST_general_error` and later L1 teardown calls `put_page_from_l1e`, even after `domain_crash(ld)`), `undo_out` still executes `put_page_type(pg)` and `put_page(pg)`, causing a double reference drop / refcount underflow on `rd`'s page. Commit `95906bf0f0` assumed `domain_crash(ld)` on IOMMU error makes this benign, overlooking both `put_page_from_l1e` during domain teardown and `radix_tree_insert` `-ENOMEM` (which does not crash `ld`).
- **Preconditions under Qubes defaults:**
  Requires an untrusted PV domain `ld` with `gnttab_need_iommu_mapping(ld)` (`!paging_mode_translate(ld) && need_iommu_pt_sync(ld)`) AND a failure in `radix_tree_insert()` or `iommu_legacy_map()`. Under Qubes OS defaults, AppVMs are PVH, driver domains (`sys-net`, `sys-usb`) are HVM, and PV64 stubdomains have no PCI passthrough/IOMMU, so only dom0 (trusted) or non-default PV driver domains satisfy `gnttab_need_iommu_mapping(ld)`.
- **Decisive observation for a lab test:**
  In a PV domain with IOMMU enabled, force `iommu_legacy_map()` or `radix_tree_insert()` to return an error during `map_grant_ref()` while a second vCPU concurrently clears or moves the L1 mapping installed at `op->host_addr`; observe `replace_grant_pv_mapping()` failing and `pg->count_info` / `type_info` underflowing or hitting a page-reference assertion on teardown.
- **Duplicate search:**
  - Upstream `4.23-unstable` (`/srv/qubes-lab/repos/xen/xen/common/grant_table.c:1348`): **still unfixed** (last touched by `95906bf0f0`).
  - `xsa-history.tsv`: no XSA covers unchecked `replace_grant_host_mapping()` in `map_grant_ref()` `undo_out`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no entry for this bug (hits for `replace_grant_host_mapping` are ARM-only XSA-540).
- **r43 comparison:**
  `r43` has the exact same code at `xen/common/grant_table.c:1337-1347`.
- **Variants:**
  Checked `xenidx.py similar r44:xen/common/grant_table.c:map_grant_ref` and `xenidx.py query --tree r44 "ignoring error return from replace_grant_host_mapping before dropping page reference count"`: `unmap_common()` (`:1525`) checks `replace_grant_host_mapping() < 0` and aborts before setting `op->done` so `unmap_common_complete()` does not drop references. No other caller ignores the error return.
- **Confidence:**
  **low** — the missing error check and double-put mechanism are verified in code, but reachability requires a non-default PV driver domain (not used in Qubes defaults) plus triggering a post-host-map `radix_tree_insert`/`iommu_legacy_map` failure.

---

## LEAD X44-0096-03 | xen/common/grant_table.c:1353 | Unpatched XSA-517 v2->v1->v2 status frame use-after-free write in map_grant_ref() undo_out

- **Path from attacker to line:**
  `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3730`) -> `gnttab_map_grant_ref()` (`:1400`) -> `map_grant_ref()` (`:1004`), racing with two `GNTTABOP_set_version` calls (`v2 -> v1`, then `v1 -> v2`) via `gnttab_set_version()` (`:3221`).
- **Attacker control and bug:**
  On a v2 grant table, `map_grant_ref()` stores `status = &status_entry(rgt, ref)` (`:1102`), increments `act->pin` for a reserved entry `0 <= ref < 8`, and unlocks `rgt` (`:1142`) without incrementing `rgt->nr_v2_ops`. A second vCPU switches `v2 -> v1` (`gnttab_unpopulate_status_frames()` calls `free_xenheap_page(gt->status[0])` at `:1908`) and then `v1 -> v2` (`gnttab_populate_status_frames()` allocates a new page at `:1824`). In `undo_out`:
  ```c
  /* xen/common/grant_table.c:1353-1354 */
  if ( unlikely(evaluate_nospec((rgt->gt_version == 1) !=
                                (status == &shah->flags))) )
  ```
  Both comparisons are `false`, so `status` is not recalculated and `reduce_status_for_pin()` (`:1373`) executes `lock andw` (`gnttab_clear_flags`) on the freed (and potentially reallocated) Xen heap page.
- **Preconditions under Qubes defaults:**
  Requires `gnttab=max-ver:2` on the Xen command line; Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` sets `GNTTAB_MAX_VERSION 1` so `GNTTABOP_set_version(2)` returns `-ENOSYS` by default.
- **Decisive observation for a lab test:**
  Under `gnttab=max-ver:2`, race a failing reserved-ref `GNTTABOP_map_grant_ref` against `set_version(1)` + page reclamation + `set_version(2)`; observe `gnttab_clear_flags()` clearing bits in the freed/reallocated page at offset `2 * ref`.
- **Duplicate search:**
  - Upstream `4.23-unstable`: **fixed** by commit `e0a0823ee0` (`XSA-517` / `CVE-2026-79610`, 2026-09-29).
  - `xsa-history.tsv`: listed as `XSA-517`.
  - Tracker grep (`/srv/qubes-lab/tracker`): already documented as absent in r43/r44 because Qubes marks XSA-517 not affecting default Qubes OS (`proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md:59`).
- **r43 comparison:**
  `r43` has the exact same unpatched code at `xen/common/grant_table.c:1351-1352`.
- **Variants:**
  Checked `xenidx.py similar r44:xen/common/grant_table.c:map_grant_ref` and query for lock-drop version recalculation: `acquire_grant_for_copy` (`:2711`) prevents `v2 -> v1` via `rgt->nr_v2_ops`; `unmap_common_complete` and `release_grant_for_copy` recompute `status` under lock.
- **Confidence:**
  **low** — already fixed upstream as XSA-517 and already recorded in the tracker; unreachable under Qubes OS defaults due to patch `1015` (affects only `gnttab=max-ver:2` setups).

---

## LEAD X44-0096-04 | xen/common/grant_table.c:506 | get_paged_frame() omits writable p2m_ram_ro/p2m_ioreq_server check and -EPERM case before ASSERT_UNREACHABLE

- **Path from attacker to line:**
  `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref | GNTTABOP_copy)` -> `do_grant_table_op()` (`xen/common/grant_table.c:3730,3786`) -> `map_grant_ref()` (`:1120`) / `acquire_grant_for_copy()` (`:2806`) / `gnttab_copy_claim_buf()` (`:3030`) -> `get_paged_frame()` (`:498`).
- **Attacker control and bug:**
  An HVM/PVH guest controls `gfn` and `readonly` in a grant entry or `GNTTABOP_copy`:
  ```c
  /* xen/common/grant_table.c:506-530 */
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
  if ( p2m_is_foreign(p2mt) )
  {
      put_page(*page);
      *page = NULL;
      return GNTST_bad_page;
  }
  ```
  1. `check_get_page_from_gfn()` returns `-EPERM` when `p2mt == p2m_mmio_direct` (`xen/common/memory.c:2112`), hitting `default: ASSERT_UNREACHABLE()`. In Qubes release builds (`# CONFIG_DEBUG is not set`), `ASSERT_UNREACHABLE()` is a no-op and falls through to `GNTST_bad_page`; in debug builds a driver domain granting a passthrough MMIO GFN crashes Xen.
  2. `get_paged_frame()` checks only `p2m_is_foreign(p2mt)` and omits `!readonly && (p2mt == p2m_ram_ro || p2mt == p2m_ioreq_server)`, allowing writable grant maps/copies to bypass intra-domain EPT read-only or ioreq write traps.
- **Preconditions under Qubes defaults:**
  Reachable from any HVM qube or driver domain under Qubes defaults (dummy XSM), but Qubes ships non-debug Xen (`ASSERT_UNREACHABLE()` is compiled out), and the `p2m_ram_ro`/`p2m_ioreq_server` write-trap bypass is intra-domain (outside the cross-domain threat model).
- **Decisive observation for a lab test:**
  For `-EPERM`, observe a debug Xen build hitting `ASSERT_UNREACHABLE()` in `get_paged_frame()` when a driver domain grants a `p2m_mmio_direct` GFN (release build returns `GNTST_bad_page`). For `p2m_ioreq_server`/`p2m_ram_ro`, observe a writable `GNTTABOP_copy` modifying the target GFN without triggering an ioreq write trap.
- **Duplicate search:**
  - Upstream `4.23-unstable`: **still unfixed** (last touched by `02ede7dc03`).
  - `xsa-history.tsv`: no XSA for either issue.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already tracked** in `advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md` (Bug 9) and `proofs/xen__staging-rfc-e2e-2026-12-12/03-gnttab-eperm-1/`.
- **r43 comparison:**
  `r43` has the exact same code at `xen/common/grant_table.c:498-533`.
- **Variants:**
  Checked `xenidx.py similar r44:xen/common/grant_table.c:get_paged_frame` and `xenidx.py query --tree r44 "check_get_page_from_gfn return EPERM p2m_mmio_direct or readonly p2m_ram_ro p2m_ioreq_server check"`: `hvmemul_acquire_page()` (`xen/arch/x86/hvm/emulate.c:496-510`, outside this chunk) uses the same `switch (check_get_page_from_gfn(...))` pattern without `case -EPERM:` before `ASSERT_UNREACHABLE()`.
- **Confidence:**
  **low** — both issues are already tracked in `/srv/qubes-lab/tracker`, `-EPERM` is a no-op in Qubes release builds, and the `p2m_ram_ro`/`p2m_ioreq_server` bypass is intra-domain.
