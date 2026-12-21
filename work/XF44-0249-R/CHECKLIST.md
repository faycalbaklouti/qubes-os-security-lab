# Bug-Class Checklist: X44-0249 (`tools/xenstored/core.c:1501-2929`)

Chunk scope: 48 functions in `tools/xenstored/core.c:1501-2929` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue; class `G`, C `xenstored` daemon running in dom0 and processing xenbus ring messages from every qube, stub domain, and driver domain).

## a. Sizes, counts, and indices from a guest
- Checked `create_node` (`core.c:1548-1568`): `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` checks only `d->acc_val[ACC_NODES] + 1` on each loop iteration while `domain_nbentry_inc` buffers `+1` deltas in `conn->acc_list` (`ACC_NODES < ACC_REQ_N`), allowing a single deep `XS_MKDIR`/`XS_WRITE` path (up to `XENSTORE_REL_PATH_MAX = 2048`, 1024 path components) to exceed `ACC_NODES` quota by up to 1024 nodes. Produces: `X44-0249R-02`.
- Checked `do_write` (`core.c:1603-1608`): `get_strings(in, vec, 1) >= 1` guarantees a NUL within `[0, in->used - 1]`, bounding `offset = strlen(vec[0]) + 1 <= in->used` and `datalen = in->used - offset <= XENSTORE_PAYLOAD_MAX` (4096) with no underflow or overflow.
- Checked `memdel` (`core.c:1657-1660`), `remove_child_entry` (`core.c:1662-1671`), `delete_child` (`core.c:1673-1689`), and `rm_from_parent` (`core.c:1883-1901`): child offsets are scanned over packed NUL-terminated entries bounded by `uint32_t node->hdr.childlen`; `parent->childoff` is always incremented by `strlen(...) + 1 >= 1` before `rm_from_parent` decrements from `childoff - 1`.
- Checked `do_set_perms` (`core.c:1828-1842`): `xenstore_count_strings(in->buffer, in->used)` counts NUL terminators inside `in->used <= 4096`; requires `>= 2` NULs, decrements to permission count, checks `ACC_NPERM` (default 5) via `domain_max_chk`, and steps `permstr = in->buffer + strlen(in->buffer) + 1` safely inside `in->buffer`.
- Checked `sockmsg_string` (`core.c:2054`) and `process_message` (`core.c:2074`): `enum xsd_sockmsg_type type` is cast to `unsigned int` before bounds comparison against `ARRAY_SIZE(wire_funcs)` / `XS_TYPE_COUNT`.
- Checked `handle_input` (`core.c:2182-2228`): header length bounded by `sizeof(in->hdr)` (16); `uint32_t in->hdr.msg.len > XENSTORE_PAYLOAD_MAX` (4096) checked before allocation; payload reads check `bytes < 0` and cap at `in->hdr.msg.len - in->used`.
- Checked `set_timeout` (`core.c:2638`): `val * 1000` multiplies `unsigned int` (up to `INT_MAX`) before assigning to `uint64_t timeout_watch_event_msec`, which can wrap 32-bit unsigned multiplication on huge dom0 CLI inputs (dom0 startup only, unreachable by guests).
- Checked `dump_input_buffered_data` (`core.c:2917-2926`): when `in->inhdr` is true and `in->used == 0`, `hlen` is `0` and `fwrite(&in->hdr, 0, 1, fp)` returns `0 != 1`, causing live-update dump failure. Produces: `X44-0249R-07`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all guest-indexed lookups in the chunk: `wire_funcs[type]` in `sockmsg_string` (`core.c:2054`) and `process_message` (`core.c:2074,2080,2086,2102`). `xenstored` is a dom0 userspace daemon (not hypervisor kernel code) and does not use `array_index_nospec()` anywhere in `tools/xenstored/`. No leads.

## c. Guest memory read twice (double fetch) / copy helpers
- Checked `handle_input` (`core.c:2165-2235`): reads header and payload from the guest's shared xenbus ring via `conn->funcs->read` (`readchn` in `domain.c:489`) into private talloc buffers (`in->hdr`, `in->buffer`). All message handlers (`do_write`, `do_mkdir`, `do_rm`, `do_get_perms`, `do_set_perms`, `process_message`) parse only the private buffer.
- Checked interaction between `conn_can_read` (`domain.c:526`) and `handle_input` (`core.c:2171-2191`): `conn_can_read` observes `req_prod != req_cons`, `handle_input` allocates `conn->in` (`inhdr=true, used=0`), and `readchn` re-reads `req_prod`/`req_cons` from the shared ring. If the guest rolls `req_prod` back to `req_cons` between those two reads, `readchn` returns `0` bytes and leaves `conn->in` allocated with `inhdr=true, used=0`, feeding the zero-length `fwrite` failure in `dump_input_buffered_data`. Produces: `X44-0249R-07`.

## d. Locking, ordering, RCU, teardown races, and use-after-free
- `xenstored` is single-threaded with a `poll()` event loop (`main`, `core.c:2828-2893`), so there are no concurrent thread or RCU races.
- Checked `main` (`core.c:2856-2880`): holds extra `talloc_increase_ref_count` references on both `next` and `conn` across `handle_input` and `handle_output` so freeing another connection during list traversal cannot cause UAF (XSA-425 fix intact).
- Checked `process_message` (`core.c:2093-2103`): allocates a dedicated `ctx` per request and frees it after handler return (XSA-416 fix intact).
- Checked `walk_node_tree` (`core.c:1947-1956,2000`): saves `parent = node->parent` before `walk_call_func(..., funcs->exit)` and `talloc_free(node)`, and frees `tmpctx` on exit.
- Checked `process_delayed_message` (`core.c:2110-2128`): saves and restores `conn->in` around `process_message(req->data, req->in)`.
- No UAF leads in this chunk.

## e. Reference counts and resource accounting
- Checked node count accounting (`ACC_NODES`) in `create_node` (`core.c:1550-1567`), `delnode_sub` (`core.c:1704`), `do_set_perms` (`core.c:1861-1865`), and `setup_structure` (`core.c:2350`):
  - `create_node:1551` checks `d->acc_val[ACC_NODES] + 1` ignoring buffered per-request and transaction `ACC_NODES` deltas. Produces: `X44-0249R-02`.
  - `create_node:1563-1566` on `domain_nbentry_inc` failure skips rollback of earlier created nodes and `fail_transaction`. Produces: `X44-0249R-08`.
  - `delnode_sub:1700-1708` updates `trans->accessed` (`i->ta_node = false`) before `domain_nbentry_dec`, leaking `<gen>/<node>` in `nodes` on error. Produces: `X44-0249R-05`.
- Checked domain struct allocation (`domhash`) in `do_set_perms` (`core.c:1844-1847`): calls `domain_alloc_permrefs` before checking permissions or owner, allocating un-accounted `struct domain` objects for unintroduced existing domains and exposing domain existence. Produces: `X44-0249R-03`.
- Checked `remember_string` (`core.c:2354-2361`): `k = talloc_strdup(NULL, str)` is leaked if `hashtable_add` returns non-zero (`EEXIST` or `ENOMEM`), since `hashtable_add` only calls `talloc_steal` on success; not directly guest-exploitable because `check_store_step` checks `hashtable_search` first and transaction generations are unique.
- Checked `talloc_increase_ref_count` / `talloc_free` pairing in `main` (`core.c:2856-2880`): balanced on all loop exit and `continue` paths.

## f. Error paths that leave state half-updated
- Checked every `return errno` and error unwind path across lines 1501-2929:
  - `do_set_perms` (`core.c:1867-1868`) and `do_write` (`core.c:1621-1622`): `if (write_node(conn, node, NODE_MODIFY, false)) return errno;` discards `write_node()`'s non-zero error (`EIO` from `write_node_raw:856` when `db_write` hits `ACC_MEM` hard quota without setting `errno`). In `do_set_perms`, `domain_nbentry_inc` at line 1864 explicitly cleared `errno = 0` (`domain.c:1057`), so `do_set_perms` (and `do_write` whenever `errno == 0`) returns `0` without calling `send_ack`/`send_reply` or `acc_commit`/`acc_drop`, leaving `conn->in` non-NULL and aborting `xenstored` at `consider_message:2158`. Produces: `X44-0249R-01`.
  - `create_node` (`core.c:1563-1566`): if `domain_nbentry_inc` fails, only `destroy_node_rm(conn, i)` runs and the function returns `NULL` instead of `goto err`, leaving earlier nodes in the chain orphaned in `nodes` and failing to call `fail_transaction`. Produces: `X44-0249R-08`.
  - `delnode_sub` (`core.c:1700-1708`): calls `access_node(NODE_ACCESS_DELETE)` (setting `i->modified = true; i->ta_node = false`) before `domain_nbentry_dec()`; if `domain_nbentry_dec()` fails, `db_delete()` and `fail_transaction()` are skipped, permanently orphaning `<gen>/<node>` in `nodes` and allowing transaction commit to delete the global node without updating its parent. Produces: `X44-0249R-05`.
  - `clean_store_` (`core.c:2420-2428`): truncates `name` in-place at the first `'/'` (`*slash = 0`) and passes truncated `name` (`"<gen>"`) instead of `key` (`"<gen>/<path>"`) to `db_delete(NULL, name, NULL)`, so orphaned transaction entries are never removed. Produces: `X44-0249R-06`.
  - `check_store_step` (`core.c:2384-2387`): returning `WALK_TREE_RM_CHILDENTRY` from `.enter` causes `walk_call_func` (`core.c:1914-1915`) to convert it to `WALK_TREE_OK`, so `walk_node_tree` still descends into the duplicate node's children; only reachable on an already-corrupted DB containing duplicate child entries.

## g. Continuations, preemption, and unbounded work
- Checked `walk_node_tree` (`core.c:1920-2003`), `rm_node` (`core.c:1721-1755`), `corrupt` (`core.c:2502-2521`), and `check_store` (`core.c:2460-2498`):
  - When a guest issues `XS_RM` on a 1-child directory inside a transaction at `trans->nodes == 1023` (`ACC_TRANSNODES = 1024`), `walk_node_tree:1973` calls `read_node()`, which fails with `errno = ENOSPC`. `walk_node_tree:1981` maps this to `WALK_TREE_ERROR_STOP`, causing `rm_node:1744` to invoke `corrupt()` -> `check_store()`, which synchronously walks the entire host XenStore database and logs corruption on every request without WRL debit (and `transaction_lookup` allows reusing the same failed transaction indefinitely). Produces: `X44-0249R-04`.

## h. `assert()` / `BUG()` / `corrupt()` paths reachable by a guest
- Verified `tools/xenstored` is built without `-DNDEBUG`, so `assert()` is active in shipped `xenstored` binaries.
- Checked `consider_message` (`core.c:2158`): `assert(conn->in == NULL)` is deterministically triggered by any unprivileged guest via `do_set_perms:1867` or `do_write:1621` when `write_node()` fails on `ACC_MEM` hard quota with `errno == 0`, aborting dom0 `xenstored` (`SIGABRT`). Produces: `X44-0249R-01`.
- Checked `process_message` (`core.c:2071,2099`): `assert(conn->in == in)` and `assert(conn->transaction == NULL)` hold on both callers (`consider_message`, `process_delayed_message`).
- Checked `rm_node` (`core.c:1744`): `corrupt(conn, ...)` is reachable by any unprivileged guest via `walk_node_tree:1981` hitting `ACC_TRANSNODES` `ENOSPC`. Produces: `X44-0249R-04`.
- Checked `destroy_node_rm` (`core.c:1505`) and `delete_child` (`core.c:1685`): `corrupt()` only triggers if `"/"` is created/destroyed or a parent's child list disagrees with the DB.

## i. Uninitialized data copied to a guest
- Checked `do_write` (`core.c:1626`), `do_mkdir` (`core.c:1651`), `do_rm` (`core.c:1777,1794`), `do_get_perms` (`core.c:1815`), `do_set_perms` (`core.c:1871`), and `dump_state_global` (`core.c:2896-2911`). All replies send static `"OK\0"` or fully populated permission strings; `dump_state_global` writes a dom0-only live-update header and two-`int32_t` struct with all fields assigned. No leads.

## j. 32-bit compat translation; PV / HVM / PVH / stubdom / driver domain differences
- `xenstored` runs as a 64-bit dom0 daemon over the fixed-width `xenstore_domain_interface` ring (`XENSTORE_RING_SIZE = 1024`, `uint32_t` header fields). All guest-reachable paths apply identically to PVH AppVMs, HVM qubes, PV64 Linux stub domains (which additionally have access to their target domain's nodes via `conn->target`), and driver domains (`sys-net`, `sys-usb`). No ABI-compat leads.

## k. XSM and privilege checks (`XS_FLAG_PRIV`, `domain_is_unprivileged`)
- Checked every entry in `wire_funcs[]` (`core.c:2012-2050`): `XS_CONTROL`, `XS_INTRODUCE`, `XS_RELEASE`, `XS_IS_DOMAIN_INTRODUCED`, `XS_RESUME`, `XS_SET_TARGET`, `XS_SET_FEATURE`, `XS_GET_QUOTA`, and `XS_SET_QUOTA` all carry `XS_FLAG_PRIV`, enforced at `process_message:2080-2084`. `XS_WATCH_EVENT` and `XS_ERROR` have `func == NULL` and return `ENOSYS` at `process_message:2074-2078`.
- Checked `do_set_perms` (`core.c:1844-1858`): runs `domain_alloc_permrefs()` and checks `perms.p[0].perms & XS_PERM_IGNORE -> ENOENT` before `get_node(..., XS_PERM_WRITE | XS_PERM_OWNER)` and before `domain_is_unprivileged(conn) && perms.p[0].id != get_node_owner(node) -> EPERM`, giving any unprivileged guest a cross-domain domid existence oracle and triggering un-accounted `alloc_domain()` calls. Produces: `X44-0249R-03`.
- Checked `do_rm` / `rm_node` / `delnode_sub` (`core.c:1691-1797`): verified against `oxenstored` (`tools/ocaml/xenstored/store.ml:291-303`) that checking `XS_PERM_WRITE` on the target node without re-checking descendants is standard XenStore semantics.
- Checked `setup_structure` (`core.c:2347-2348`): `@releaseDomain` grants `DOMID_ANY: XS_PERM_READ` in `r44` (commit `258263a4fb`); already documented in the tracker (`proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch/README.md`) as an upstream Xen 4.22 design change.

## l. Chunk XSA history (`xsa-history.tsv`)
- **XSA-481 / CVE-2026-23555 (`4c61822b04`)**: fixed `canonicalize()` returning `NULL` with `errno == 0` triggering `assert(conn->in == NULL)` in `consider_message()`. The same `return errno` with `errno == 0` defect remains unfixed in `do_set_perms:1867` and `do_write:1621`. Produces: `X44-0249R-01`.
- **XSA-115 / XSA-326 (`705c7d8956`, `00e9e32d02`)**: per-domain node/memory quotas. Regressed in `r44` by commit `70fcc2531c` in `create_node:1551`. Produces: `X44-0249R-02`.
- **XSA-414 / XSA-415 (`1cd3cc7ea2`, `5d71766bd1`) and XSA-421 (`2dd823ca72`)**: rollback and transaction-failure hardening on DB write errors. Incomplete in `delnode_sub:1700-1705` and `create_node:1563-1566`. Produces: `X44-0249R-05`, `X44-0249R-08`.
- **XSA-418 (`ea16962053`, `297ac246a5`)**: switched recursive deletion to `walk_node_tree` + `delnode_sub`; subsequent `a4ffaa0824` added `corrupt()` in `rm_node:1744` assuming `WALK_TREE_ERROR_STOP` is not guest-triggerable, missing `walk_node_tree:1973-1981` returning `WALK_TREE_ERROR_STOP` on `ACC_TRANSNODES` `ENOSPC`. Produces: `X44-0249R-04`.
- **XSA-72 (`8b2c441a1b`), XSA-206 (`083996c46b`), XSA-322 (`496306324d`), XSA-324 (`5a3f7a05a3`), XSA-325 (`d2fa370d3e`), XSA-416 (`2a587de219`), XSA-417 (`ab12821822`), XSA-419 (`d174fefa90`), XSA-425 (`10ced96ce9`)**: checked corresponding fixes across this chunk (`send_reply`, WRL hooks, `domain_adjust_node_perms`, `send_event`, `ignore_connection`, per-request `ctx`, `get_node_chk_perm`, in-memory hashtable, `main()` refcounted loop); no regression found at those sites.
