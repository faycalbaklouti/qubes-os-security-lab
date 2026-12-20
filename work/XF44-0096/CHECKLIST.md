# Chunk X44-0096 Bug-Class Checklist (`xen/common/grant_table.c:1-1407`, tree `r44`)

## Scope & Reachability Note Check
- `scope.tsv` describes `xen/common/grant_table.c` as class `G`: "grant table hypercalls, mapping and copy paths, used by every qube and by its backends".
- Verified accurate for lines 290–1407: PVH/HVM AppVMs, PV64 stub domains, and HVM driver domains all reach these paths via `HYPERVISOR_grant_table_op` (and 32-bit HVM guests via `compat_grant_table_op` falling through to `do_grant_table_op`).
- Refinements for this chunk: lines 116–230 are boot-only (`__init`) or dom0-only (`do_hypfs_op` gated by `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687`); `update_gnttab_par` (137–140) and `grant_map_exists` (951–985) are not built under Qubes `xen/.config` (`CONFIG_HYPFS=y`, `CONFIG_HAS_GRANT_CACHE_FLUSH` unset); grant table v2 paths are disabled under Qubes defaults by patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION 1`), requiring `gnttab=max-ver:2` on the Xen boot command line.

## Bug-Class Pass

### a. Sizes, counts, and indices from a guest
- Checked: `parse_gnttab_limit` (143–160, `val > INT_MAX`), `num_act_frames_from_sha_frames` (437–446), `grant_to_status_frames` (484–487), `status_to_grant_frames` (489–492), `nr_grant_entries` (714–741), `map_grant_ref` `ref` bounds (`1076`), `GNTPIN_incr2oflow_mask` (369–373, 1091), `maptrack_node` 31-bit refcount wrap check (1269), and `gnttab_map_grant_ref` `int i` vs `unsigned int count` (1388–1392).
- Found: Clean. `do_grant_table_op` rejects `(int)count < 0` (`3713`), preventing `int i` signed overflow. `gnttab_get_status_frame_mfn` (`4178–4185`) checks `nr_status == 0` and round-trip `grant_to_status_frames(nr_grant) == nr_status`, which catches all `status_frames >= 2^21` 32-bit multiplications. `GNTPIN_incr2oflow_mask` caps each 8-bit pin field at 128 (`0x80`). `maptrack_node` rejects `++rd`/`++wr` wrap to 0. `op->flags` truncation to `uint16_t mt->flags` (1327) drops bits 16..31 (`GNTMAP_guest_avail_mask`), which are only needed at PV PTE creation and not unmap.

### b. Guest-controlled array indices and speculation hardening
- Checked: `maptrack_entry` (302–304), `shared_entry_header` (324–343), `active_entry_acquire` (458–474), `nr_grant_entries` (714–741), `_set_status` (922), `map_grant_ref` (1076–1118, 1353–1369).
- Found: Clean. `maptrack_entry` uses `array_index_nospec(e, t->maptrack_limit)` before page indexing (`% MAPTRACK_PER_PAGE` stays within the 4 KiB page). `nr_grant_entries` and `shared_entry_header` invoke `block_speculation()` on every branch; version branches use `evaluate_nospec()`.

### c. Guest memory double fetch and guest copy helpers
- Checked: `_set_status_v1` (768–819), `_set_status_v2` (840–904), `map_grant_ref` (`gfn` at 1116, `cache_flags` at 1138), `gnttab_map_grant_ref` (1397–1401).
- Found: Clean. `_set_status_v1` loads 32-bit `flags|domid` via `ACCESS_ONCE` and commits via `guest_cmpxchg` (max 5 retries). `_set_status_v2` uses Dekker-style `smp_mb()` + second `ACCESS_ONCE` load with `gnttab_clear_flags` rollback. `gfn` is loaded once into a local before `get_paged_frame()`. `do_grant_table_op` (`3729`) calls `guest_handle_okay(map, count)` before `gnttab_map_grant_ref` uses `__copy_from_guest_offset`/`__copy_to_guest_offset`.

### d. Locking, lock drops, RCU, teardown races, and UAF
- Checked: `grant_read/write_lock` (410–428), `active_entry_acquire/release` (458–479), maptrack freelist and `maptrack_lock` ordering in `_get_maptrack_handle` / `steal_maptrack_handle` / `put_maptrack_handle` / `get_maptrack_handle` (538–711), and lock-drop handling in `map_grant_ref` (1141–1379).
- Found: **Leads `X44-0096-01` and `X44-0096-03`**. `map_grant_ref` drops `grant_read_unlock(rgt)` at line 1142 without incrementing `rgt->nr_v2_ops`, allowing concurrent `GNTTABOP_set_version` on reserved entries (`ref < 8`). In `undo_out` (1353–1367), `r44`/`r43` lack XSA-517 (`v2 -> v1 -> v2` frees and reallocates `rgt->status[0]`, causing a Xen heap UAF write in `reduce_status_for_pin` — `X44-0096-03`), and even on `v2 -> v1` (still unfixed upstream after XSA-517), `status = &shah->flags` reuses the stale v2 `shah` pointer (`16 * ref` offset = `shared_v1[2 * ref].flags`), corrupting an unrelated grant entry's flags (`X44-0096-01`). Maptrack freelist locking and `smp_wmb()` publication in `get_maptrack_handle` are clean. `rcu_lock_domain_by_id(op->dom)` keeps `rd` and `rd->grant_table` alive until `rcu_unlock_domain`.

### e. Reference counts and error-path leaks/underflows
- Checked: `get_paged_frame` (498–533), `map_grant_ref` `pg`/`refcnt`/`typecnt`/`act->pin`/`maptrack_tree` across all normal and `undo_out` paths (1062–1383).
- Found: **Lead `X44-0096-02`**. In `map_grant_ref` `undo_out` (1338–1349), `replace_grant_host_mapping(op->host_addr, mfn, 0, op->flags)` return value is ignored before unconditionally running `put_page_type(pg)` and `put_page(pg)`. For a PV domain with `gnttab_need_iommu_mapping(ld)` (non-default in Qubes), if `radix_tree_insert` or `iommu_legacy_map` fails while another vCPU clears or moves the L1 grant PTE, `put_page_from_l1e` and `undo_out` both release the page/type reference, causing double `put_page()` / refcount underflow. All other `refcnt`/`typecnt`/`rcu_unlock_domain`/`put_maptrack_handle` error paths balance cleanly.

### f. Error paths leaving state half-updated
- Checked: `get_maptrack_handle` (659–677), `_set_status_v2` (882–904), `map_grant_ref` (`iommu_legacy_map` rollback 1296–1311, `undo_out` 1338–1382).
- Found: Covered by `X44-0096-01` (stale `shah` leaves `shared_v1[ref].flags` stuck set and clears `shared_v1[2 * ref].flags`) and `X44-0096-02` (failed `replace_grant_host_mapping` leaves PTE or double-drops refs). `maptrack_tree` rollback (1296–1308) cleanly decrements/deletes on `iommu_legacy_map` error.

### g. Hypercall continuations and preemption
- Checked: `gnttab_map_grant_ref` (1386–1407) with caller `do_grant_table_op` (3725–3738, 3868–3879).
- Found: Clean. Checks `hypercall_preempt_check()` on every iteration `i > 0`, returns progress `i` (`0 < i < count`), advances `uop` by `rc` and decrements `count` by `rc` via `hypercall_create_continuation`.

### h. `ASSERT()` / `ASSERT_UNREACHABLE()` / `BUG()` / `domain_crash()` paths
- Checked: `shared_entry_header` (339), `GNTPIN_incr2oflow_mask` (370), `get_paged_frame` (515), `nr_grant_entries` (737), `map_grant_ref` (1278).
- Found: **Lead `X44-0096-04`** (already in tracker). `get_paged_frame` (`506–520`) omits `case -EPERM:` returned by `check_get_page_from_gfn` for `p2m_mmio_direct` (`xen/common/memory.c:2112`), reaching `ASSERT_UNREACHABLE()`. In Qubes release builds (`# CONFIG_DEBUG is not set`, `NDEBUG` defined), `ASSERT_UNREACHABLE()` is `do { } while (0)` and falls through to `GNTST_bad_page`, so only debug builds crash. All other `ASSERT_UNREACHABLE()` sites in this chunk are genuinely unreachable under valid invariants.

### i. Uninitialized data copied to guest
- Checked: `gnttab_map_grant_ref` (1390–1403) and `struct gnttab_map_grant_ref`.
- Found: Clean. `op` is populated via `__copy_from_guest_offset` before `map_grant_ref` updates output fields (`dev_bus_addr`, `handle`, `status`) and copies back, so no hypervisor stack padding is disclosed.

### j. 32-bit compat translation and PV/HVM/PVH differences
- Checked: `xen/common/compat/grant_table.c:21,117`, `xen/arch/x86/hvm/grant_table.c`, `xen/arch/x86/pv/grant_table.c`, `get_paged_frame` (498–533), `map_grant_ref` (1039–1047, 1159–1233, 1249–1318).
- Found: `struct gnttab_map_grant_ref` is layout-identical between 32-bit compat and 64-bit native (`CHECK_gnttab_map_grant_ref`), so compat HVM calls dispatch directly to `do_grant_table_op`. HVM/PVH rejects `GNTMAP_device_map | GNTMAP_application_map | GNTMAP_contains_pte` and IOMEM grant maps; `create_grant_p2m_mapping` rejects non-zero `cache_flags` and any flag bit outside `GNTMAP_host_map | GNTMAP_readonly`. `get_paged_frame` omits `!readonly` rejection of HVM `p2m_ram_ro`/`p2m_ioreq_server` pages (`X44-0096-04`, already in tracker).

### k. XSM checks for stub domains and driver domains
- Checked: `parse_gnttab_*` (`do_hypfs_op` -> `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687`), `map_grant_ref` (`xsm_grant_mapref(XSM_HOOK, ld, rd, op->flags)` at `1055`, `iomem_access_permitted` at `1179`).
- Found: Clean. No privileged operation in this chunk lacks its XSM or `iomem_access_permitted` gate.

### l. Chunk XSA history re-check
- Checked: `xsa-history.tsv` entries touching lines 1–1407, including XSA-218/224/226/255/295/379/380/402/501/517.
- Found: **XSA-501 (`96dfeb4177`) and XSA-517 (`e0a0823ee0`) fixes at `map_grant_ref` `undo_out` are incomplete**:
  1. `r44` and `r43` include XSA-501 (`96dfeb4177`) but omit XSA-517 (`e0a0823ee0`), leaving the `v2 -> v1 -> v2` Xen heap UAF present if `gnttab=max-ver:2` is enabled (`X44-0096-03`, noted in tracker).
  2. Neither XSA-501 nor XSA-517 recomputes `shah` (`&shared_entry_v1(rgt, ref).flags`) on a `v2 -> v1` transition, leaving `status = &shah->flags` pointing to `shared_v1[2 * ref].flags` in `r44`, `r43`, and upstream `4.23-unstable` (`X44-0096-01`).
  3. Commit `95906bf0f0` added `replace_grant_host_mapping()` in `undo_out` without checking its return value (`X44-0096-02`).
