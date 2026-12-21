# Summary: XF44-0249-R (`tools/xenstored/core.c:1501-2929`)

Chunk: `X44-0249` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | `tools/xenstored/core.c:1501-2929` (1,429 lines, 48 functions).

## Function Counts (`LEDGER.tsv`)

- Total functions: 48
- `clean`: 28
- `lead`: 8 (`create_node`, `do_write`, `delnode_sub`, `rm_node`, `do_set_perms`, `walk_node_tree`, `clean_store_`, `dump_input_buffered_data`)
- `unreachable`: 12 (`get_connection_by_id`, `manual_node_perms`, `manual_node`, `setup_structure`, `usage`, `get_optval_uint`, `what_matches`, `set_timeout`, `set_quota`, `set_one_quota`, `set_trace_switch`, `dump_state_global`)
- `not-built`: 0
- `ledger_check.py`: `OK X44-0249 rows=48` (exit 0)

## Leads by Confidence (defect / trigger under Qubes defaults)

### High defect, high trigger under Qubes defaults (4 leads)

1. **`X44-0249R-01`** (`tools/xenstored/core.c:1867`, also `core.c:1621`): `do_set_perms` and `do_write` discard `write_node()`'s non-zero error (`EIO` from `write_node_raw:856` -> `db_write:628` -> `domain_memory_add:2085` on `ACC_MEM` hard quota without setting `errno`) and return `errno`. In `do_set_perms`, `domain_nbentry_inc` at line 1864 just zeroed `errno = 0` (`domain.c:1057`), so `do_set_perms` (and `do_write` when `errno == 0`) returns `0` without calling `send_reply()`, deterministically aborting dom0 `xenstored` (`SIGABRT`) at `consider_message:2158` `assert(conn->in == NULL)`. Same bug class as XSA-481 / CVE-2026-23555; present in both `r44` and `r43` and unfixed on upstream `HEAD`.
2. **`X44-0249R-02`** (`tools/xenstored/core.c:1551`): `create_node` checks `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` on every loop iteration, reading only uncommitted `d->acc_val[ACC_NODES] + 1` while `domain_nbentry_inc` buffers `+1` in `conn->acc_list` (`ACC_NODES < ACC_REQ_N`). One deep `XS_MKDIR`/`XS_WRITE` path (up to `XENSTORE_REL_PATH_MAX = 2048`) creates up to 1024 nodes past the hard quota (up to 2022 nodes vs quota 1000). Regression introduced in `r44` (Xen 4.22) by commit `70fcc2531c`; not present in `r43`.
3. **`X44-0249R-03`** (`tools/xenstored/core.c:1844`): `do_set_perms` runs `domain_alloc_permrefs()` and checks `perms.p[0].perms & XS_PERM_IGNORE -> ENOENT` before `get_node()` (`XS_PERM_OWNER`) and before the unprivileged owner-change rejection (`EPERM`), giving any unprivileged qube a real-time cross-domain domid existence oracle (`ENOENT` vs `EACCES`/`EPERM`) and triggering un-accounted `alloc_domain()` calls for unintroduced existing domains. Present in both `r44` and `r43`.
4. **`X44-0249R-04`** (`tools/xenstored/core.c:1981`, with `core.c:1737-1748`): `walk_node_tree` maps `read_node()` failing with `ENOSPC` (when a guest transaction hits `ACC_TRANSNODES = 1024`) to `WALK_TREE_ERROR_STOP`, causing `rm_node:1744` to call `corrupt()` -> full host-wide `check_store()` DB walk and dom0 log spam. Because `transaction_lookup` does not reject `trans->fail` transactions and no WRL debit applies, one guest can invoke full `check_store()` scans in an unthrottled loop. Present in both `r44` and `r43`.

### High defect, low trigger under Qubes defaults (1 lead)

5. **`X44-0249R-05`** (`tools/xenstored/core.c:1700`): `delnode_sub` mutates `trans->accessed` via `access_node(NODE_ACCESS_DELETE)` (`i->modified = true`, `i->ta_node = false`) before `domain_nbentry_dec()` at line 1704; if `domain_nbentry_dec()` fails, `delnode_sub` returns `WALK_TREE_ERROR_STOP` without calling `db_delete()` or `fail_transaction()`, permanently orphaning `<gen>/<node>` in `nodes` and leaving the transaction committable in a corrupt state (deleting the global node without updating its parent's child list). Requires dom0 `xenstored` OOM in `acc_get_changed_domain()` or missing-domain state. Present in both `r44` and `r43`.

### Medium defect, low trigger under Qubes defaults (3 leads)

6. **`X44-0249R-06`** (`tools/xenstored/core.c:2427`): `clean_store_` truncates transaction keys `"<gen>/<path>"` at the first `'/'` (`*slash = 0`) and calls `db_delete(NULL, name, NULL)` with `"<gen>"` instead of `key`, so `check_store()` can never remove orphaned transaction entries. Present in both `r44` and `r43`.
7. **`X44-0249R-07`** (`tools/xenstored/core.c:2920`): `dump_input_buffered_data` calls `fwrite(&in->hdr, hlen, 1, fp) != 1` without guarding `hlen > 0`; if a guest races `req_prod` back to `req_cons` between `conn_can_read` and `readchn`, `in->inhdr && in->used == 0` yields `hlen == 0`, causing `fwrite` to return `0 != 1` and abort dom0 live-update. Present in both `r44` and `r43`.
8. **`X44-0249R-08`** (`tools/xenstored/core.c:1563`): `create_node` on `domain_nbentry_inc()` failure calls only `destroy_node_rm(conn, i)` and returns `NULL` instead of `goto err`, skipping rollback of previously written child nodes and skipping `fail_transaction()` (incomplete XSA-414/XSA-415 fix). Present in both `r44` and `r43`.

## Model Record (from transcript)

- Source review, ledger, bug-class pass, duplicate/variant checks, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback triggered). Source-review-only lane; no submitted patches or public prose written.
