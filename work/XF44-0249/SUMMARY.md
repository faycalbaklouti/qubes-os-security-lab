# Summary: XF44-0249 (`X44-0249`, `tools/xenstored/core.c:1501-2929`)

## Counts

- Chunk: `X44-0249` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `G`, `tools/xenstored/core.c:1501-2929`)
- Functions reviewed: `48` (`ledger_check.py`: `OK X44-0249 rows=48`)
  - `clean`: `27`
  - `lead`: `8` functions (`create_node`, `do_write`, `rm_node`, `do_set_perms`, `walk_call_func`, `walk_node_tree`, `consider_message`, `dump_input_buffered_data`), corresponding to `6` distinct defects (`X44-0249-01` through `X44-0249-06`)
  - `unreachable`: `13` (`new_connection`, `get_connection_by_id`, `manual_node_perms`, `manual_node`, `setup_structure`, `usage`, `get_optval_uint`, `what_matches`, `set_timeout`, `set_quota`, `set_one_quota`, `set_trace_switch`, `dump_state_global`)
  - `not-built`: `0`

## Scope note verification

- `scope.tsv` says: `C xenstored (what Qubes runs, OCaml tools are off): parses every qube's xenbus ring messages and keeps the per-domain nodes, watches, transactions and quotas`.
- Confirmed against `qubes-vmm-xen/xen.spec.in` (`%define build_ocaml 0`), `qubes-core-admin-linux/system-config/75-qubes-dom0.preset` (`enable xenstored.service`), and `tools/xenstored/core.c`: every PVH/HVM qube, PV stub domain, and driver domain reaches `handle_input()` -> `consider_message()` -> `process_message()` -> `wire_funcs[]`.
- Refinement: 13 startup/CLI/live-update-only functions in this range are not directly reachable by unprivileged guests, though `setup_structure()` (`core.c:2333,2347`) grants `DOMID_ANY: XS_PERM_READ` on `@releaseDomain` (already reported as duplicate of `ENTRY-XEN-20261217` FINDING-02 in tracker) and `dump_input_buffered_data()` (`core.c:2913-2929`) operates on guest-influenced `c->in` during dom0 live-update.

## Leads by confidence

### High defect, high trigger under Qubes defaults
1. **`X44-0249-01`** (`tools/xenstored/core.c:1867`, also `1621` and `2158`): `do_set_perms()` and `do_write()` discard `write_node()`'s non-zero error code (`EIO`) and execute `return errno;` when `db_write()` -> `domain_memory_add()` rejects a node update crossing the 2.5 MB `ACC_MEM` hard quota without setting `errno`. In `do_set_perms()`, lines `1861`/`1864` deterministically zero `errno = 0` via `acc_add_changed_dom()`, so `do_set_perms()` returns `0` without calling `send_ack()` or `send_error()`, leaving `conn->in != NULL` and aborting dom0 `xenstored` (`SIGABRT`) at `assert(conn->in == NULL)` (`core.c:2158`) — the exact same crash class as `XSA-481`/`CVE-2026-23555`. Present in `r44`, `r43`, and `dev-qubes`.
2. **`X44-0249-02`** (`tools/xenstored/core.c:1737`, also `1981`): `rm_node()` assumes `WALK_TREE_ERROR_STOP` from `walk_node_tree()` cannot be triggered by an unprivileged guest and calls `corrupt()` -> full `check_store()` walk + 3 `syslog(LOG_ERR)` lines. In fact, an unprivileged guest inside a transaction at `ACC_TRANSNODES = 1024` causes `read_node()` in `walk_node_tree()` (`core.c:1973-1981`) to fail with `ENOSPC` and return `WALK_TREE_ERROR_STOP`. Because `corrupt()` does not disconnect `conn` and no WRL debit is applied, repeating a single `XS_RM` message in that transaction repeatedly runs `check_store()` across the entire host Xenstore DB. Present in `r44`, `r43`, and `dev-qubes`.
3. **`X44-0249-03`** (`tools/xenstored/core.c:1844`): `do_set_perms()` invokes `domain_alloc_permrefs()` and returns `ENOENT` on `perms.p[0].perms & XS_PERM_IGNORE` (`core.c:1844-1847`) before `get_node()` (`core.c:1850`) and the unprivileged owner-change check (`core.c:1856-1858`). Any unprivileged qube can probe arbitrary domids with `XS_SET_PERMS` (`ENOENT` if non-existent vs `EACCES`/`EPERM` if live) with zero WRL debit, enumerating all running domains on both `r43` and `r44`. Present in `r44`, `r43`, and `dev-qubes`.
4. **`X44-0249-04`** (`tools/xenstored/core.c:1551`, also `1564`): In `create_node()`, commit `70fcc2531c` replaced `domain_nbentry(conn)` with `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)`, which checks only committed `d->acc_val[ACC_NODES]` and ignores uncommitted increments buffered in `conn->acc_list`, allowing one multi-component `XS_MKDIR`/`XS_WRITE` to overshoot the 1000-node hard quota by up to ~1024 nodes (still capped by `ACC_MEM = 2.5 MB`; `r44` and `dev-qubes` regression, not in `r43`). Separately, `core.c:1563-1566` calls `destroy_node_rm(conn, i); return NULL;` on `domain_nbentry_inc()` error instead of `destroy_node()`/`goto err;`, skipping `fail_transaction()` and rollback of earlier iterations (present in `r43`, `r44`, and `dev-qubes`).

### High/medium defect, low trigger under Qubes defaults
5. **`X44-0249-05`** (`tools/xenstored/core.c:1915`): `walk_call_func()` replaces `WALK_TREE_RM_CHILDENTRY` with `rm_from_parent()`'s `WALK_TREE_OK` (`0`) instead of `WALK_TREE_SKIP_CHILDREN` (`1`), violating `core.h:460` and causing `check_store()` to descend into a duplicated child entry's subtree and delete legitimate child links. Requires pre-existing DB corruption. Present in `r44`, `r43`, and `dev-qubes`.
6. **`X44-0249-06`** (`tools/xenstored/core.c:2920`): `dump_input_buffered_data()` omits a `hlen > 0` check before `fwrite(&in->hdr, hlen, 1, fp) != 1`; if a guest leaves `c->in` allocated with `inhdr == true && used == 0`, `fwrite(..., 0, 1, fp)` returns `0 != 1` and aborts dom0 `XS_CONTROL live-update` (not used by default in Qubes OS). Present in `r44`, `r43`, and `dev-qubes`.

## Known duplicates noted during review (not re-filed as new leads)
- `setup_structure()` (`tools/xenstored/core.c:2333,2347`) making `@releaseDomain` readable by `DOMID_ANY` in `r44`: duplicate of `ENTRY-XEN-20261217` FINDING-02 (`proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch`).
- `domain_alloc_permrefs()` (`tools/xenstored/domain.c:1784`) dom0-only `DOMID_ANY` NULL deref called from `do_set_perms()`: duplicate of `ENTRY-XEN-20261217` FINDING-03 (outside this chunk).
- `handle_input()` (`tools/xenstored/core.c:2178`) soft-reset UAF: root cause is `domain_conn_reset()` (`tools/xenstored/domain.c:1073`, outside this chunk; duplicate of `H1-e2e`).

## Model record (from session transcript)

- Source review, ledger, bug-class checklist, duplicate checks, variant searches, and findings writeup: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
- Proof folders to publish: none (source review lane only; no patches, PRs, issues, or mails queued).
