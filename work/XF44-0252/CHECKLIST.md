# Bug-Class Checklist: X44-0252 (`tools/xenstored/domain.c:1-1446`, tree `r44`)

## a. Sizes, counts, and indices from a guest
- Checked WRL fixed-point math (`wrl_xfer_credit:207-228`, `wrl_credit_update:252-296`, `wrl_check_timeout:298-328`, `wrl_apply_debit_actual:333-358`): `wrl_credit_update` widens to `int64_t` and clamps `msec` to `1e9`, whereas `wrl_check_timeout:318` multiplies `(-domain->wrl_credit * 1000)` in signed 32-bit `int` before casting to `uint64_t` while a single non-transactional `XS_RM` can debit `2 * N` times via `delnode_sub()` + `remove_child_entry()`.
- Checked quota comparisons (`domain_quota_val_exceeds:411-423`, `domain_quota_add_exceeds:425-431`) and transaction node deltas (`acc_fix_domains:991-1011`, `acc_add_changed_dom:1046-1063`): `add` is bounded by `0..ACC_TRANSNODES` (1024), preventing unsigned wrap.
- Checked xenbus ring index checks and chunk bounds (`check_indexes:433-436`, `get_output_chunk:438-446`, `get_input_chunk:448-456`, `writechn:458-487`, `readchn:489-517`): unsigned `uint32_t` modular arithmetic bounds offsets and copy lengths to `XENSTORE_RING_SIZE` (1024).
- Checked permission compaction loop (`domain_tree_remove_sub:598-606`), `fire_special_watches:653-656` (`name_dom[24]` with `snprintf`), and `parse_domid:805-814` (bounds to `0..65535`; accepts empty string as `0` and reserved domids, gated by callers).
- Leads produced: `X44-0252-05`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses across lines 1-1446 (`quotas[what]`, `quota_adm[i]`, `d->acc[what]`, `d->acc_val[what]`, `intf->req` / `intf->rsp`).
- Userspace `xenstored` does not use hypervisor nospec helpers; ring accesses mask validated indices with `MASK_XENSTORE_IDX` after `xen_mb()` (`mfence`), and quota indices come from internal `enum accitem` constants or fixed `0..ACC_N-1` loops.
- Leads produced: none.

## c. Guest memory double fetch and unchecked handles
- Checked all reads/writes of the guest-mapped `struct xenstore_domain_interface` (`writechn:467-482`, `readchn:497-512`, `domain_can_write:523`, `domain_can_read:540`, `domain_conn_reset:1075-1077`, `ignore_connection:1093`, `introduce_domain:1125-1137`, `do_introduce:1188-1192`).
- `writechn`/`readchn` latch `cons`/`prod` into locals before `xen_mb()` and validate before `memcpy`; `rsp_prod += len` and `req_cons += len` perform a read-modify-write only on guest-owned ring indices.
- `introduce_domain:1125-1126` reads `interface->evtchn_port` twice without `ACCESS_ONCE`; a racing value of `0` causes `xenevtchn_bind_interdomain` to fail cleanly.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- `xenstored` is single-threaded; reviewed talloc ownership, reference counts, and pointer lifetimes across `destroy_domain:666-690`, `do_check_domain:692-732`, `domain_conn_reset:1065-1078`, `ignore_connection:1087-1105`, `do_set_target:1212-1242`, `do_release:1263-1280`, and `core.c` (`destroy_conn`, `handle_input`, `perm_allows_conn`).
- `do_release:1275` calls `talloc_free(domain->conn)` on a connection referenced by a stubdom (`talloc.c:558`), dropping the stubdom's reference instead of unlinking autofree ownership and leaving `stubdom->conn->target` dangling after subsequent free.
- `domain_conn_reset:1073` calls `talloc_free(conn->in)` without clearing `conn->in = NULL`, leaving a dangling pointer used in `handle_input()` on the next ring write.
- `do_check_domain:720-729` clears `domain->conn = NULL` and forces `*notify = false` even when a stubdom `talloc_reference` keeps `conn` alive so `destroy_domain()` does not run, suppressing `@releaseDomain` and leaving `domain->conn == NULL` in `domhash` (`introduced == true`), which `do_introduce` -> `domain_conn_reset` dereferences without a NULL check.
- Leads produced: `X44-0252-01`, `X44-0252-02`, `X44-0252-04`.

## e. Reference counts, resource leaks, and underflows
- Checked `talloc_reference`/`talloc_unlink`/`talloc_free` pairing across `do_set_target:1236`, `do_check_domain:724`, `do_release:1275`, and `destroy_conn` (`core.c:429`).
- Checked `map_interface:550` / `unmap_interface:560`, `xenevtchn_bind_interdomain` / `xenevtchn_unbind`, and `wrl_domain_new` / `wrl_domain_destroy` pairing in `new_domain:932-973`, `introduce_domain:1107-1157`, and `destroy_domain:666-690`: `new_domain` increments `wrl_ndomains` before bind failure checks and sets `domain->introduced = true` before `new_connection()` (dom0-only error paths); `do_set_target:1236` does not unlink a prior `target` or check `talloc_reference` NULL (dom0-only).
- Leads produced: `X44-0252-01`, `X44-0252-04`.

## f. Error paths leaving state half-updated
- Checked error paths in `domain_tree_remove_sub:576,609`, `do_check_domain:720-729`, `alloc_domain:891-895`, `new_domain:938-967`, `acc_fix_domains:1000-1006`, `acc_add_changed_dom:1053-1060`, `domain_conn_reset:1073`, `introduce_domain:1120-1154`, `do_release:1273-1275`, and `do_get_domain_path:1311-1313`.
- Noted dom0-only partial states in `new_domain:944-967` and `introduce_domain:1150-1154` (unbinds old port and returns `domain` with `port = 0` on rebind failure).
- Leads produced: `X44-0252-01`, `X44-0252-02`, `X44-0252-04`.

## g. Continuations, preemption, and unbounded work
- Checked event-loop work in `domain_tree_remove:620-631` (walks `/`, `@releaseDomain`, `@introduceDomain` at teardown), `acc_fix_domains:991-1011` and `acc_find_changed_domain:1013-1024` (bounded by `ACC_TRANSNODES = 1024`), and WRL throttling (`wrl_check_timeout:298-328`, `domain_can_read:526-541`).
- Leads produced: `X44-0252-05`.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, and `barf()` paths
- Checked `acc_add_changed_dom:1051` (`assert(what < ARRAY_SIZE(cd->acc))`, only called with `ACC_NODES = 0 < 1`) and `handle_event:790,796` (`barf_perror` on `/dev/xen/evtchn` read/write error, not guest-triggerable).
- Checked downstream `assert(conn->in == NULL)` (`core.c:2158`) reachable via `domain_conn_reset:1073`.
- Leads produced: `X44-0252-02`.

## i. Uninitialized data copied to a guest
- Checked `writechn:480`, `do_get_domain_path:1315`, `do_reset_watches:1350`, and `do_get_feature:1390`: all replies copy initialized NUL-terminated strings or `"OK\0"` with exact byte lengths.
- Leads produced: none.

## j. 32-bit compat, PV/HVM/PVH differences, and other vCPUs
- Checked ring layout (`struct xenstore_domain_interface`, fixed `uint32_t` indices) and domain-type specifics: PVH, HVM, driver domains, and PV64 stubdoms share identical ring handling, while PV64 stubdoms receive `XS_SET_TARGET` (`do_set_target:1236`), which creates the `talloc_reference` and shared target node access exercised in `do_release`, `do_check_domain`, and `wrl_check_timeout`.
- Leads produced: `X44-0252-01`, `X44-0252-04`, `X44-0252-05`.

## k. XSM and privilege checks
- Checked every `do_*` handler in lines 1-1446 against `wire_funcs` (`core.c:2012-2050`), `control.c:343`, and `watch.c:84-121,240-262`.
- `do_introduce`, `do_release`, `do_resume`, `do_set_target`, `do_is_domain_introduced`, `do_set_feature`, `domain_get_quota`, and `domain_max_global_acc` are restricted to `priv_domid`.
- `do_get_domain_path`, `do_reset_watches`, and 0-arg `do_get_feature` (args branch enforces `!domain_is_unprivileged`) are guest-accessible.
- `fire_special_watches:652-659` fires `@releaseDomain/<domid>` (`WATCH_DOM`) against the world-readable `@releaseDomain` node (`core.c:2333,2347`) with `XENSTORE_SERVER_FEATURE_WATCHDEPTH` enabled for all domains (`domain.c:47,884`), leaking cross-domain domids and shutdown/destroy timing to any unprivileged qube.
- Leads produced: `X44-0252-01`, `X44-0252-03`.

## l. Chunk XSA history (`xsa-history.tsv`)
- Checked all 11 historical XSAs touching `tools/xenstored/domain.c`:
  - `XSA-115` (`fa2307be61`): privilege check on `XS_IS_DOMAIN_INTRODUCED` (still gated via `XS_FLAG_PRIV` at `core.c:2036`).
  - `XSA-206` (`083996c46b`): added WRL; `wrl_check_timeout:318` still assumes credit `>= -wrl_config_writecost`, broken by multi-debit `XS_RM`.
  - `XSA-233` (`562a1c0f7e`): changed `check_domain` to `talloc_unlink(talloc_autofree_context(), conn)` and nulled `domain->conn`; `do_release:1275` was left on `talloc_free(domain->conn)` and `do_check_domain:725` still clears `*notify` when unlink leaves `conn` alive.
  - `XSA-322` (`496306324d`) and `XSA-419` (`755d3f9deb`): orphan node and permission cleanup in `domain_tree_remove_sub` (complete for destroyed domains; delayed if `do_release`/`do_check_domain` leaves `conn` pinned by stubdom).
  - `XSA-325` (`d2fa370d3e`): `ignore_connection` properly clears `conn->in = NULL` (`domain.c:1101`), while `domain_conn_reset:1073` missed clearing `conn->in`.
  - `XSA-326` (`9c484bef83`), `XSA-416` (`2a587de219`), `XSA-417` (`ab12821822`), `XSA-418`, `XSA-440`: quota accounting, request ctx separation, permission checks, and dead-domain cleanup remain intact in lines 1-1446.
- Leads produced: `X44-0252-01`, `X44-0252-02`, `X44-0252-04`, `X44-0252-05`.
