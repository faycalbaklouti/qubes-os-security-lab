# Bug-Class Checklist — Chunk X44-0253 (`tools/xenstored/domain.c:1447-2506`, r44)

Scope checked: all 49 functions across lines 1447–2506 of `tools/xenstored/domain.c` in Xen r44 (`RELEASE-4.22.0` + Qubes `main` queue; no Qubes patches touch `tools/xenstored/domain.c`).

## a. Sizes, counts, and indices from a guest
- Checked `do_get_quota` (`1448-1513`) and `do_set_quota` (`1515-1557`): `n_pars` checked against `ARRAY_SIZE(vec)` (`1463`, `1530`), `q` and `idx` validated by `parse_quota_name()` (`1425-1446`, bounded by `ACC_N` and `{Q_IDX_HARD, Q_IDX_SOFT}`), both gated by `XS_FLAG_PRIV` (`core.c:2047, 2049, 2080-2084`). Note `do_set_quota` uses `atoi()` (`1536, 1546`) without syntax/sign validation (dom0-only).
- Checked `domain_alloc_permrefs` (`1774-1800`): `perms->num` capped by `ACC_NPERM` in `do_set_perms` (`core.c:1833`); `perms->p[i].id` is arbitrary `uint32_t` from `strtol()` in `xenstore_strings_to_perms()`.
- Checked `domain_adjust_node_perms` (`1806-1836`): `node->hdr.num_perms * sizeof(*perms)` (`1825`) bounded by `ACC_NPERM` / `XENSTORE_PAYLOAD_MAX`; loop starts at `i = 1` (`1812`).
- Checked `domain_acc_valid_max` (`1838-1848`) and `domain_acc_add_valid` (`1850-1872`): `what` is always a compile-time `enum accitem` (`< ACC_N`); signed `add` vs unsigned `d->acc_val[what]` clamping at `1856-1866` (`d->acc_val` stays in `[0, INT_MAX]`, callers never supply `INT_MIN`).
- Checked `domain_max_chk` (`1990-2002`) and `domain_nbentry_inc`/`dec`/`fix` (`2004-2019`): `domain_quota_val_exceeds()` uses `val >= quota` (`422`, off-by-one stricter than r43 `>`). In `domain_nbentry_inc` (`2004-2008`), staging `+1` in `conn->acc_list` while `create_node()` (`core.c:1551`) checks `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` against uncommitted `d->acc_val[ACC_NODES]` misses the per-request node count upper bound across deep paths.
- Checked `domain_chk_quota` (`2021-2069`) and `domain_memory_add` (`2071-2098`): `ret + mem` (`int`) is passed as `unsigned int mem` to `domain_chk_quota()` (`2084`) even when `mem < 0` (`no_quota_check = true`), wrapping negative sums to `~UINT_MAX`; and `ret` is read for `domid` while `domain_chk_quota()` checks against `conn->domain`.
- Checked `dump_state_connections` (`2130-2188`), `read_state_connection` (`2190-2238`), `get_quota_size` (`2241-2261`), `build_quota_data` (`2263-2284`), `parse_quota_data` (`2286-2296`), `dump_state_domain`/`domains`/`glb_quota` (`2298-2401`), `read_state_domain`/`glb_quota` (`2347-2410`): dom0 live-update paths only; `sc.data_in_len + sc.data_out_len` bounded by `ACC_MEM`, `get_quota_size`/`build_quota_data` iterate `0..ACC_N-1`.
- Checked `domain_check_acc_*` (`2417-2496`): `-d->acc_val[ACC_NODES]` (`2433`) safe because `acc_val <= INT_MAX`; `d->acc_val[ACC_NODES] += dom->nodes` (`2488`) reconstructs exact non-negative node count.
- Leads: `X44-0253-05`, `X44-0253-06`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array indexing site in `1447-2506`: `quota[q].val[idx]` (`1473, 1479, 1505, 1552`), `quota_adm[q]` (`1471, 1475, 1482, 2248, 2270`), `perms->p[i]` (`1782, 1786, 1793, 1813-1815, 1832`), `d->acc[what]` / `quotas[what]` / `d->acc_val[what]` (`1844-1847, 1856-1868, 1927-1930, 1974, 1984`), `cd->acc[what]` (`1908, 1958-1960`).
- This file is userspace dom0 `xenstored` (not the Xen hypervisor); Xen does not use `array_index_nospec()` in `tools/xenstored/`. Furthermore, `what` is always a compile-time `enum accitem` constant, `q`/`idx` are dom0-only (`XS_FLAG_PRIV`), and `perms->p[i]` is a sequential loop index `0..perms->num-1` bounded by `ACC_NPERM`.
- Leads: none.

## c. Guest memory double fetch / unchecked guest handle copies
- Checked all functions in `1447-2506`: none map or copy directly from guest shared ring pages (`readchn`/`writechn` and `map_interface` sit earlier in `domain.c`, outside this chunk).
- `init_domain` (`1590-1591`) writes `domain->interface->connection = XENSTORE_CONNECTED` during boot initialization only. All request handlers in this chunk (`do_get_quota`, `do_set_quota`, `domain_alloc_permrefs`, accounting helpers) operate solely on daemon-local talloc copies (`in->buffer`, `struct node`, `struct xs_permissions`).
- Leads: none.

## d. Locking, ordering, RCU, teardown races, and use-after-free
- `xenstored` is single-threaded (poll loop in `core.c`); there are no mutexes, spinlocks, or RCU read sections.
- Checked domain/connection/transaction lifetime and teardown interactions across `1447-2506`:
  - `get_implicit_path` (`1568-1573`): `domain->path` is talloc'd on `domain` in `new_domain()` (`938`) before `domain->conn` is created and persists until `domain` destruction.
  - `domain_alloc_permrefs` (`1774-1800`): dereferences `conn->domain->features` (`1784`) when `domid == DOMID_ANY` without checking `conn->domain != NULL` (NULL deref on dom0 Unix socket connections). Also allocates unintroduced `struct domain` entries in `domhash` (`1794`) before permission checks, which persist if `do_set_perms` fails and break `read_state_domain` (`2354-2356`) on dom0 live update.
  - `domain_adjust_node_perms` (`1806-1836`) and `chk_domain_generation` (`1757-1764`): talloc copies `node->perms` (`1824`) before mutation, keeping old buffer alive for `node->data`/`node->children`. However, domain teardown (`domain_tree_remove_sub`, `domain.c:598-615`) writes modified global permissions without bumping `node->hdr.generation`, and `finalize_transaction()` (`transaction.c:406-409`) commits stale transaction node copies with a new `++generation` without calling `domain_adjust_node_perms()`, defeating stale-permission invalidation across domain destruction and domid reuse.
  - `domain_acc_add` (`1874-1931`): when a peer domain owning a node cached in an open transaction is destroyed, `find_domain_struct(domid)` returns `NULL` during subsequent `delnode_sub` -> `domain_nbentry_dec` (`no_dom_alloc = true`), invoking `corrupt()` (`1888`).
  - `domain_outstanding_dec` (`2115-2118`): verified `destroy_conn` (`core.c:425-426`) clears `req->on_ref_list` before domain teardown, preventing lookup of destroyed domains from `free_buffered_data`.
  - `read_state_connection` (`2190-2238`): noted dom0-only live-update ordering hazard at `2216-2223` if a stubdom record precedes its target record (`tdomain->conn == NULL`).
- Leads: `X44-0253-01`, `X44-0253-02`, `X44-0253-03`, `X44-0253-04`.

## e. Reference counts, leaks, and underflows on error paths
- Checked talloc allocations, handles, and accounting counters across `1447-2506`:
  - `do_get_quota` (`1467-1508`): allocates `resp` under request `ctx` (freed by `process_message` at `core.c:2103`).
  - `close_xgt_handle` (`1559-1563`), `domain_early_init` (`1695-1721`), `domain_init` (`1723-1738`), `domain_deinit` (`1740-1746`): startup/shutdown handle lifecycle properly paired via talloc destructor and `domain_deinit`.
  - `init_domains` (`1597-1676`): frees `domids` (`1672`) after loop (barfs on realloc failure).
  - `domain_alloc_permrefs` (`1774-1800`): `alloc_domain(NULL, domid, unique_id)` (`1794`) attaches new unintroduced `struct domain` to `domhash` with parent `NULL`; freed later by `do_check_domain` (`705-706`) when the domain disappears from Xen, but stays in `domhash` with no connection/nodes after rejected `XS_SET_PERMS`.
  - `acc_drop` (`1933-1941`) and `acc_commit` (`1943-1966`): unlink and `talloc_free` every `changed_domain` node.
  - `domain_{watch,outstanding,transaction}_{inc,dec}` (`2100-2128`): balanced with `add_watch`/`do_unwatch`/`conn_delete_all_watches`, `send_reply`/`free_buffered_data`, `do_transaction_start`/`destroy_transaction`, and underflow-clamped to `0` in `domain_acc_add_valid` (`1856-1865`).
  - `dump_state_domain` (`2332`) and `dump_state_glb_quota` (`2395`): free `record` before returning on both success and `fwrite` failure.
  - `domain_check_acc_init_sub` (`2435-2437`) and `domain_check_acc_init` (`2452-2455`): free `dom` and destroy `domains` hashtable on error.
- Leads: `X44-0253-01`.

## f. Error paths that leave state half-updated
- Checked every error path in `1447-2506`:
  - `domain_alloc_permrefs` (`1789-1796`): allocates `struct domain` entries in `domhash` before `do_set_perms` checks `XS_PERM_IGNORE` (`core.c:1846`), `get_node()` (`core.c:1850`), or unprivileged owner change (`core.c:1856`).
  - `domain_adjust_node_perms` (`1823-1830`): returns `ENOMEM` without modifying `node->perms` if `talloc_memdup` fails.
  - `domain_acc_add` (`1884-1890`): returning `-1` after `corrupt()` causes `delnode_sub` (`core.c:1704-1705`) to stop before `db_delete()` (`core.c:1708`), leaving the transaction node in place and transaction unfailed so `XS_RM` can repeat `corrupt()` indefinitely. On transaction `acc_add_changed_dom` failure (`1919-1922`), calls `fail_transaction(conn->transaction)` to prevent partial commit.
  - `domain_memory_add` (`2076-2097`): returns `-ret` (`1` = `EPERM`) instead of `errno` (`ENOENT`) at `2078` when `domain_acc_add` returns `-1`; and at `2084-2085`, `domain_chk_quota()` mutates `conn->domain->hard_quota_reported` and `mem_last_msg` and emits `syslog(LOG_ERR)` before rejecting the allocation with `ENOMEM` (even when `domid != conn->id` or `ret + mem < 0`).
  - `acc_commit` (`1943-1966`): restores `conn->in` (`1965`) on exit.
- Leads: `X44-0253-01`, `X44-0253-04`, `X44-0253-06`.

## g. Hypercall continuations, preemption, and unbounded work
- Not hypervisor code (no hypercall continuations); checked for unbounded work or unthrottled hypercalls in single-threaded `xenstored`:
  - `domain_alloc_permrefs` (`1789-1796`): invokes `xenmanage_get_domain_info()` (`XEN_DOMCTL_get_domain_state` hypercall) for every non-cached domid in `perms` (up to `ACC_NPERM` per request) before `get_node`/`EPERM` checks and before `write_node()`, so failing requests incur zero WRL debit and non-existent domids are never cached.
  - `domain_acc_add` (`1884-1890`): triggers `corrupt()` -> `check_store()` (full O(N) walk of the entire Xenstore tree, all transactions, and `domain_check_acc()`) from inside `delnode_sub()`, followed by a second `corrupt()` in `rm_node()` (`core.c:1744`), with zero WRL debit on repeated `XS_RM` calls inside an open transaction.
  - `domain_reset_global_acc` (`1979-1988`), `dump_state_*` (`2130-2401`), `init_domains` (`1597-1676`): dom0/startup-only O(domains) iterations.
- Leads: `X44-0253-01`, `X44-0253-04`.

## h. `assert()`-only checks and guest-reachable `barf()` / crash paths
- Checked all `assert()` and `barf()`/`barf_perror()` calls in `1447-2506`:
  - `assert(what < ARRAY_SIZE(...))` in `domain_acc_valid_max` (`1841-1842`) and `domain_acc_add_valid` (`1854`): all callers pass compile-time `enum accitem` constants `< ACC_N`.
  - `barf`/`barf_perror` in `init_domain` (`1582`), `init_domains` (`1614, 1642, 1675`), `domain_early_init` (`1700, 1704, 1708, 1712`), `domain_init` (`1733, 1736`), `read_state_connection` (`2203, 2220`): boot or dom0 live-update restore paths.
  - `barf("referenced domain not found")` in `read_state_domain` (`2356`): dom0 live-update restore only, but triggered if an unintroduced `struct domain` with no connection or nodes exists in `domhash` (which an unprivileged guest can insert via `domain_alloc_permrefs` at `1794` when probing an existing unintroduced domain).
  - Unchecked NULL dereference `conn->domain->features` in `domain_alloc_permrefs` (`1784`) crashes `xenstored` on dom0 Unix-socket `XS_SET_PERMS` with `DOMID_ANY`.
- Leads: `X44-0253-01`, `X44-0253-02`.

## i. Uninitialized data copied to a guest
- Checked all guest-visible outputs in `1447-2506`:
  - `do_get_quota` (`1467-1510`): builds NUL-terminated string via `talloc_strdup`/`talloc_asprintf` (dom0-only anyway).
  - `do_set_quota` (`1554`): `send_ack` writes static `"OK\0"` (dom0-only).
  - `dump_state_domain` (`2314`) and `dump_state_glb_quota` (`2378`): allocate with `talloc_size()` (not `talloc_zero_size()`) and round `rec_len` up to 8 bytes (`2312, 2376`), leaving 0–7 bytes of uninitialized heap tail padding written to the dom0 live-update state stream (never copied to any guest).
- Leads: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Userspace 64-bit dom0 `xenstored` serves PV64 stubdomains, HVM qubes, and PVH qubes identically over the shared `xenstore_domain_interface` ring; there is no 32-bit hypercall compat translation or vCPU-state logic in `1447-2506`.
- Checked domain-type-specific paths:
  - `stubdom_init` (`1678-1683`): `#ifdef __MINIOS__` compiles to an empty function on Linux dom0 `xenstored`.
  - Stub domains (`conn->target != NULL`) gain `XS_PERM_OWNER` on target HVM qube nodes (`core.c:889`), causing stubdom writes to hit `domain_memory_add()` (`2071-2098`) with `domid == target_domid != conn->id`, reaching the cross-domain `domain_chk_quota()` mismatch.
- Leads: `X44-0253-06`.

## k. XSM / privilege checks for stub domains and driver domains
- Checked all wire-message and control entry points in `1447-2506`:
  - `do_get_quota` (`1448`) and `do_set_quota` (`1515`): marked `XS_FLAG_PRIV` in `wire_funcs[]` (`core.c:2047, 2049`), enforced via `domain_is_unprivileged(conn)` (`conn->id != priv_domid`, `core.c:2080-2084`). Stub domains (`conn->target`) and driver domains (`sys-net`, `sys-usb`) have `conn->id != priv_domid` and receive `EACCES`.
  - `domain_reset_global_acc` (`1979`) and `dump_state_*` (`2130, 2337, 2364`): reachable only via `XS_CONTROL`, marked `XS_FLAG_PRIV` (`core.c:2014`) and double-checked at `control.c:343`.
  - `domain_alloc_permrefs` (`1774-1800`): called from unprivileged `XS_SET_PERMS` (`core.c:1844`) without privilege or node-ownership checks beforehand, exposing a cross-domain domid existence oracle equivalent to privileged `XS_IS_DOMAIN_INTRODUCED` (`XS_FLAG_PRIV`, `core.c:2036`).
- Leads: `X44-0253-01`.

## l. Chunk's own XSA history (`tools/xenstored/domain.c`)
Checked all 11 historical XSAs listed in `xsa-history.tsv` for `tools/xenstored/domain.c`:
- **XSA-115** (`fa2307be61`, privilege check for `XS_IS_DOMAIN_INTRODUCED`): `XS_IS_DOMAIN_INTRODUCED`, `XS_GET_QUOTA`, `XS_SET_QUOTA` all carry `XS_FLAG_PRIV`. However, `domain_alloc_permrefs()` (`1789-1796`) called before `get_node()`/`EPERM` in `do_set_perms()` reintroduces an unprivileged domid-existence oracle (`X44-0253-01`).
- **XSA-206** (`083996c46b`, write transaction rate limit WRL): failing `XS_SET_PERMS` in `domain_alloc_permrefs` (`1791`) and failing transactional `XS_RM` in `domain_acc_add` (`1888`) both exit before `write_node()`/`wrl_apply_debit_*`, bypassing WRL throttling (`X44-0253-01`, `X44-0253-04`).
- **XSA-233** (`562a1c0f7e`, double unlink of target connection): verified `read_state_connection` (`2221`) uses `talloc_reference` on `tdomain->conn` (and noted NULL hazard if target record comes later).
- **XSA-322 / XSA-418 / XSA-419 / XSA-440** (`496306324d`, `755d3f9deb`, revoke access rights for removed domains / generation checks / node removal): checked `chk_domain_generation` (`1757-1764`) and `domain_adjust_node_perms` (`1806-1836`). Found that `domain_tree_remove_sub` (`609`) does not bump `node->hdr.generation` and `finalize_transaction` (`transaction.c:406-409`) commits stale transaction copies with a fresh `++generation` without calling `domain_adjust_node_perms()`, bypassing the XSA-322/418/440 permission-revocation invariant across domid reuse (`X44-0253-03`).
- **XSA-325** (`d2fa370d3e`, preserve bad client until destroyed): checked `domain_chk_quota` (`2027`) respects `conn->is_ignored` and `read_state_connection` (`2213-2214`) marks unmapped domains ignored.
- **XSA-326** (`9c484bef83`, per-domain quotas and accounting): checked all quota/accounting functions (`1448-1557`, `1838-2128`, `2241-2496`). Found three quota/accounting defects: missing-domain `corrupt()` DoS in `domain_acc_add` (`X44-0253-04`), the r44 multi-level `ACC_NODES` quota bypass regression in `domain_nbentry_inc`/`create_node` (`X44-0253-05`), and cross-domain `ACC_MEM` quota misattribution + negative-sum wrap in `domain_memory_add`/`domain_chk_quota` (`X44-0253-06`).
- **XSA-416** (`2a587de219`, temp talloc ctx not `conn->in`): checked `do_get_quota` (`1467, 1505`) uses `ctx`; `domain_acc_add` (`1910`) intentionally attaches per-request `changed_domain` entries to `conn->in` and frees them in `acc_drop`/`acc_commit`.
- **XSA-417** (`ab12821822`, node permission check fix): checked `domain_alloc_permrefs` (`1774-1800`) and `domain_adjust_node_perms` (`1806-1836`); found `DOMID_ANY` NULL dereference on dom0 socket (`X44-0253-02`, known duplicate) and ordering oracle (`X44-0253-01`).
- Leads: `X44-0253-01`, `X44-0253-02`, `X44-0253-03`, `X44-0253-04`, `X44-0253-05`, `X44-0253-06`.
