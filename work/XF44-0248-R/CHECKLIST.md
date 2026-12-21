# Bug-Class Checklist — X44-0248 (`tools/xenstored/core.c:1-1500`)

Scope note verification (`scope.tsv`): Class `G` and the reachability note ("C xenstored (what Qubes runs, OCaml tools are off): parses every qube's xenbus ring messages and keeps the per-domain nodes, watches, transactions and quotas") match the code and `qubes-vmm-xen/xen.spec.in` (lines 621-623, 706, 710, 900, 1015). Within lines 1-1500, 55 of 59 functions are guest-reachable and 4 (`absolute_filename`, `close_log`, `reopen_log`, `set_fd`) are dom0/daemon-startup only.

## a. Sizes, counts, and indices from a guest
- Checked `trace()` (`core.c:72-100`): `vsnprintf(sbuf, 1024, ...)` followed by `if (ret <= 1024)` (`core.c:87`) has an off-by-one at exact length 1024 (writes NUL at `sbuf[1023]` instead of dynamically allocating) and omits a `ret < 0` check; `tracefd < 0` by default in Qubes (`sysconfig.xencommons.in`), and `sbuf` is never read out of bounds.
- Checked `trace_io()` (`core.c:102-124`): iterates `i < data->hdr.msg.len`; `handle_input()` bounds `len <= XENSTORE_PAYLOAD_MAX` (4096) and allocates `buffer` to `len` (`core.c:2200-2214`).
- Checked `free_buffered_data()` (`core.c:214-215`): `-out->hdr.msg.len - sizeof(out->hdr)` computes exact negative `int` in two's complement for `len <= XENSTORE_PAYLOAD_MAX`.
- Checked `calc_node_acc_size()` (`core.c:536-540`): 64-bit `size_t` arithmetic on `uint16_t num_perms`, `uint16_t datalen`, `uint32_t childlen`; no overflow possible.
- Checked `get_acc_data()` (`core.c:576`): truncates `size_t size` to `int acc->memory`; guest nodes are capped by `ACC_NODESZ` (2048) and `ACC_MEM` (2.5 MB).
- Checked `get_string()` (`core.c:1023-1035`) and `get_strings()` (`core.c:1043-1056`): `offset >= data->used` guard, `memchr` bounded to `data->used - offset`, and `i < num` guard on `vec[i]`.
- Checked `send_reply()` (`core.c:1086-1118`): rejects `len > XENSTORE_PAYLOAD_MAX` with `E2BIG`.
- Checked `send_event()` (`core.c:1137-1140`): `len = strlen(path) + 1 + strlen(token) + 1` bounded by `XENSTORE_PAYLOAD_MAX`; `len + sizeof(bdata->hdr)` accounts only payload+header (~24 B minimum) while allocating `struct buffered_data` + `talloc_array` (~300 B real heap), contributing to Leads `X44-0248R-02` and `X44-0248R-03`.
- Checked `node_perms_to_strings()` (`core.c:1222`): `buffer[MAX_STRLEN(unsigned int) + 1]` is 12 bytes, matching 1 perm char + 10 digits + NUL.
- Checked `canonicalize()` (`core.c:1265-1276`): `sscanf` `%5u/%n` keeps `local_off <= strlen(name)`; `ACC_PATHLEN` checked on `strlen(name) - local_off`.
- Checked `send_directory_part()` (`core.c:1351-1385`): guest-controlled `off = atoi(...)` cast to `unsigned int` and checked against `off >= node->hdr.childlen` (`core.c:1357`); `gen[24]` fits max 20-digit `uint64_t` + two NULs (`genlen <= 21`); loop stops at `maxlen = XENSTORE_PAYLOAD_MAX - genlen - 1` or `off + len == node->hdr.childlen`.
- Checked `add_child()` (`core.c:1410-1427`): `parent->hdr.childlen + baselen` bounded by `ACC_NODESZ` (2048) for guests; `memcpy(children, parent->children, parent->hdr.childlen)` and `write_node_raw()` (`core.c:850,852`) may pass `NULL` with length `0` to `memcpy` (harmless on glibc, UBSan note only).
- Leads produced: `X44-0248R-02`, `X44-0248R-03`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `core.c:1-1500`: `poll_fds[nr_fds]` (`core.c:481`, dom0 fds only), `perms->p[i]` (`core.c:906-911`, bounded by stored `perms->num`), `xsd_errors[i]` (`core.c:1062-1067`, internal errno table), `vec[i]` (`core.c:1050-1051`, bounded by caller `num`), `data->buffer[i]` (`core.c:121-122`, debug tracing only).
- Userspace `xenstored` does not use hypervisor `array_index_nospec()` / `evaluate_nospec()`; no guest-indexed secret-bearing table lookups exist in lines 1-1500.
- Leads produced: none.

## c. Guest memory read twice (double fetch) and guest buffer copying
- Checked `write_messages()` (`core.c:298-350`) and its interface callback `writechn()` (`domain.c:458-487`): `writechn()` snapshots `rsp_cons`/`rsp_prod` once into locals with `xen_mb()` and validates `check_indexes(cons, prod)`.
- Checked `get_string()`, `get_strings()`, `onearg()`, `send_directory_part()`, `do_read()`, `canonicalize()`: all operate on `in->buffer`, a private talloc copy already copied from the shared xenbus ring by `handle_input()` (`core.c:2219-2228`).
- Leads produced: none.

## d. Locking, RCU, races with teardown, and use after free
- `xenstored` is single-threaded with a `poll()` event loop, so no concurrent lock-ordering races exist inside `core.c`.
- Checked object lifetime across `free_buffered_data()` (`core.c:192-242`), `conn_free_buffered_data()` (`core.c:288-296`), `destroy_conn()` (`core.c:405-433`), `send_reply()` (`core.c:1076-1124`), and `send_event()` (`core.c:1131-1191`): `destroy_conn()` drains `out_list` before clearing `req->on_ref_list = false` on `conn->ref_list` (`core.c:423-426`), preventing UAF when another domain's watch event later frees `req`.
- Checked `call_delayed()` (`core.c:362-368`) and `delay_request()` (`core.c:370-403`): `req` is a talloc child of `in`; `process_delayed_message()` moves `req->in` to `conn->out_list` via `send_reply()` rather than freeing it synchronously, so `undelay_request(req)` and `talloc_set_destructor(req, NULL)` run on live memory.
- Checked `perm_allows_conn()` (`core.c:886-893`): dereferences `conn->target->id`; `destroy_conn()` unlinks `conn->target` (`core.c:428-429`), while the stale-`conn->target` UAF when a target domain is destroyed originates in `domain.c:724` (already tracked in `H1-e2e`).
- Checked `read_node_const()` (`core.c:780-801`) and `domain_adjust_node_perms()` (`domain.c:1806-1836`): copies `perms` onto `node` before setting `XS_PERM_IGNORE`, never mutating shared DB memory.
- Leads produced: none.

## e. Reference counts and resource/accounting leaks or underflows
- Checked watch-event reference counting `req->pend.ref.event_cnt` across `send_event()` (`core.c:1184-1186`) and `free_buffered_data()` (`core.c:217-239`): increments only after all early returns in `send_event()`, decrements once per freed `XS_WATCH_EVENT`, and decrements `ACC_OUTST` once per request when both `event_cnt == 0` and `!on_out_list`.
- Checked `ACC_MEM` accounting across `db_write()` (`core.c:618-648`), `db_delete()` (`core.c:676-680`), `send_reply()` (`core.c:1101-1107`), `send_event()` (`core.c:1172-1175`), and `free_buffered_data()` (`core.c:214-215`):
  - `db_write()` properly rolls back `old_domid` and `new_domid` memory on both `domain_memory_add` and hashtable errors.
  - `send_event()` (`core.c:1172`) bills watch-event memory to `conn->id` (the watcher) instead of the triggering domain (`req->pend.ref.domid`), enabling cross-domain `ACC_MEM` exhaustion and silent watch-event drops; and `send_event()` skips quota and timeout for privileged watchers (`core.c:1172,1177`).
- Checked `delayed_requests` counter across `delay_request()` (`core.c:395`), `undelay_request()` (`core.c:357`), and `call_delayed()` (`core.c:365-366`): destructor is cleared after explicit `undelay_request()`, avoiding double decrement.
- Leads produced: `X44-0248R-03`.

## f. Error paths that leave state half-updated or propagate broken errors
- Checked `db_write()` (`core.c:621-629`): on `domain_memory_add()` failure (e.g., `ACC_MEM` hard quota exceeded), rolls back `old_acc.memory` and returns `ret` (`ENOMEM`) WITHOUT setting `errno = ret` (unlike the hashtable error path at `core.c:646`, which sets `errno = ret`). Also does not call `talloc_free(data)` at line 628 (safe in `write_node_raw()` because `data` is talloc'd off `node`/request `ctx`, unlike `finalize_transaction()` where `no_quota_check = true`).
- Checked `write_node_raw()` (`core.c:815-859`): sets `errno` on `ACC_NODESZ` (`core.c:831`) and `talloc_size` OOM (`core.c:837`), then at `core.c:854-856` checks `if (db_write(...)) return EIO;` WITHOUT setting `errno = EIO`. Callers `do_set_perms()` (`core.c:1867-1868`, immediately after `domain_nbentry_dec`/`domain_nbentry_inc` -> `acc_add_changed_dom` resets `errno = 0` at `domain.c:1057`) and `do_write()` (`core.c:1621-1622`) execute `if (write_node(...)) return errno;`, returning `0` to `process_message()` without calling `send_ack()` or `send_error()`. This leaves `conn->in != NULL` and trips `assert(conn->in == NULL)` (`core.c:2158`), aborting `xenstored` with `SIGABRT`.
- Checked `write_node_raw()` (`core.c:824-825`): `if (domain_adjust_node_perms(node)) return errno;` relies on glibc `malloc` setting `errno` rather than capturing the returned `ENOMEM`.
- Checked `write_node()` (`core.c:874-880`): fails the active transaction on `write_node_raw()` error so partial transaction DB state cannot commit.
- Checked `read_node_alloc()`, `read_node()`, `read_node_const()`, `construct_node()`, `send_reply()`, `send_event()`: all clean up talloc allocations on error paths.
- Leads produced: `X44-0248R-01`.

## g. Continuations, preemption, and unbounded work
- `xenstored` is single-threaded with no preemption inside a request handler (`process_message()` runs to completion before returning to `poll()`).
- Checked `send_event()` (`core.c:1160-1175`): for every watch event with `path[0] != '@'`, linearly scans the entire `conn->out_list` (`list_for_each_entry(bd, &conn->out_list, list)`) BEFORE checking `domain_memory_add_chk()` (`core.c:1172`). Under default quotas (`ACC_NODES=1000`, `ACC_TRANSNODES=1024`, `ACC_WATCH=128`, `ACC_MEM=2.5MB`), a single `XS_TRANSACTION_END` triggers up to ~128,000 `send_event()` calls on up to ~109,000 queued entries, performing ~7.9 billion linked-list pointer hops in one unpreemptible handler and hanging `xenstored` host-wide; after >20s `check_event_timeout()` flushes all events, allowing immediate repetition.
- Checked `check_event_timeout()` (`core.c:256-277`) and `free_buffered_data()` (`core.c:206-211`): `free_buffered_data()` stops at the first `req->timeout_msec != 0` (`O(1)` for watch queues); `check_event_timeout()` runs once per timeout expiry (`O(N)` per batch, not `O(N^2)`).
- Checked `ask_parents()` (`core.c:940-949`) and `construct_node()` (`core.c:1442-1493`): loop iterations bounded by path depth (`<= ACC_PATHLEN / 2` = 1024).
- Checked `send_directory_part()` (`core.c:1367-1372`): loop bounded by `XENSTORE_PAYLOAD_MAX` (4096 bytes).
- Leads produced: `X44-0248R-02`.

## h. `ASSERT()` / `assert()`, `BUG()`, `domain_crash()`, or `panic()` / `barf()` reachable by a guest
- Verified `tools/xenstored` is built WITHOUT `-DNDEBUG` in `tools/xenstored/Makefile*` and `qubes-vmm-xen/xen.spec.in`, so libc `assert()` aborts `xenstored` in Qubes release builds.
- Checked `assert(type != XS_WATCH_EVENT)` in `send_reply()` (`core.c:1081`): no `wire_funcs` handler calls `send_reply()` with `XS_WATCH_EVENT` (`wire_funcs[XS_WATCH_EVENT].func == NULL` at `core.c:2033`).
- Checked `assert(conn->in == NULL)` in `consider_message()` (`core.c:2158`): **reachable by any unprivileged guest** via `do_set_perms()` (`core.c:1867-1868`) or `do_write()` (`core.c:1621-1622`) -> `write_node()` -> `write_node_raw()` (`core.c:854-856`) -> `db_write()` (`core.c:623-628`) when `ACC_MEM` hard quota is exceeded.
- Checked `barf_perror()` in `get_now_msec()` (`core.c:176`): only if `clock_gettime(CLOCK_MONOTONIC)` fails, not guest-triggerable.
- Checked `corrupt()` in `ask_parents()` (`core.c:953`): only if root node `"/"` is missing from DB; `do_rm` rejects `"/"` (`core.c:1787`).
- Leads produced: `X44-0248R-01`.

## i. Uninitialized data copied to a guest
- Checked `new_buffer()` (`core.c:1012`): uses `talloc_zero()`, zeroing `hdr.msg` (`req_id`, `tx_id`, `type`, `len`), flags, and `default_buffer`.
- Checked `send_reply()` (`core.c:1098-1118`): writes exact `len` bytes from `data` into `bdata->buffer` and sends exact `sizeof(hdr) + len` bytes; `bdata->hdr.msg` keeps request's `req_id` and `tx_id` and overwrites `type` and `len`.
- Checked `send_event()` (`core.c:1142-1154`): `new_buffer()` zero-initializes `hdr`; `strcpy` writes exact `strlen(path) + 1 + strlen(token) + 1 == len` bytes into `bdata->buffer`.
- Checked `send_directory_part()` (`core.c:1374-1385`): initializes every byte in `[0, genlen + len)` via `memcpy` and explicit NUL assignment.
- Checked `write_node_raw()` (`core.c:843-852`): `*hdr = node->hdr` copies struct `node_hdr` (no padding: `uint64_t` + `uint16_t` + `uint16_t` + `uint32_t` = 16 packed bytes), followed by exact `perms`, `data`, and `children`.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state
- `xenstored` runs as a 64-bit dom0 Linux daemon communicating over the architecture-neutral xenstore ring wire protocol (`struct xsd_sockmsg`: fixed-width `uint32_t` fields); no 32-bit compat translation or vCPU-specific paths exist in `core.c:1-1500`.
- PVH, HVM, PV stubdom, and driver domains all share the same `domain_funcs` xenbus ring path into `core.c:1-1500`. Stub domains have `conn->target != NULL`, checked in `perm_allows_conn()` (`core.c:889`).
- Leads produced: none.

## k. XSM / privilege checks for stub domains and driver domains
- Checked `perm_allows_conn()` (`core.c:886-893`) and `perm_for_conn()` (`core.c:895-912`): unprivileged domains (`domid != priv_domid`) only receive permissions explicitly granted to `conn->id`, `conn->target->id` (for stubdoms), `DOMID_ANY`, or the node's default `perms[0].perms`.
- Checked `construct_node()` (`core.c:1483-1484`): unprivileged creators always become `perms[0].id` (owner) of newly created nodes so they cannot charge another domain's node quota.
- Checked `absolute_filename()`, `close_log()`, `reopen_log()`: reachable only via `XS_CONTROL` (`XS_FLAG_PRIV` enforced at `core.c:2014,2080-2084`), daemon startup, or dom0 SIGHUP.
- Checked `send_event()` (`core.c:1172,1177`): privilege check `domain_is_unprivileged(conn)` checks the watcher rather than the sender; covered by Lead `X44-0248R-03`.
- Leads produced: `X44-0248R-03`.

## l. Chunk's own XSA history (`xsa-history.tsv`)
Checked all 16 XSAs recorded for `tools/xenstored/core.c`:
- `XSA-72` (`8b2c441a1b53`): `send_reply()` `E2BIG` check at `core.c:1086-1089` — complete.
- `XSA-115` (`705c7d89565f`): `no_quota_check` pass-through in `write_node_raw()` / `db_write()` for node removal — complete.
- `XSA-206` (`083996c46b2d`): WRL checks in `initialize_fds()` (`core.c:515`) and `conn_can_read()` — intact, but does not prevent single-commit `O(N^2)` stall in `send_event()` (`X44-0248R-02`).
- `XSA-322` (`496306324d8d`): `domain_adjust_node_perms()` in `read_node_helper()` / `write_node_raw()` and `XS_PERM_IGNORE` check in `perm_for_conn()` (`core.c:907`) — complete.
- `XSA-324` (`5a3f7a05a368`): `len > XENSTORE_PAYLOAD_MAX` guard in `send_event()` (`core.c:1139`) — complete.
- `XSA-325` (`d2fa370d3ef9`): `conn->is_ignored` guards in `conn_can_read()` / `conn_can_write()` (`core.c:437,455`) — complete.
- `XSA-326` (`00e9e32d022b` and companion commits `b5c0bdb96d`, `f6d0013364`, `d0740236fd`, `36de433a27`, `5285dcb1a5`): **incomplete / introduced regressions** —
  1. `db_write()` (`core.c:623-628`) returned `ret` from `domain_memory_add()` without setting `errno`, and `write_node_raw()` (`core.c:854-856`) returned `EIO` without setting `errno`, breaking `do_set_perms()` / `do_write()` (`X44-0248R-01`).
  2. `send_event()` added an `O(N)` duplicate scan over `conn->out_list` (`core.c:1160-1170`) before `domain_memory_add_chk()` (`core.c:1172`), creating an `O(N^2)` single-request CPU DoS (`X44-0248R-02`).
  3. `send_event()` billed watch-event memory to watcher `conn->id` (`core.c:1172`) and exempted privileged watchers from quota and timeout (`core.c:1172,1177`), allowing cross-domain quota exhaustion and silent event drops (`X44-0248R-03`).
- `XSA-414` (`1cd3cc7ea27c`): `construct_node()` avoids DB writes prior to `create_node()` — complete.
- `XSA-415` (`5d71766bd1a4`): `write_node()` calls `fail_transaction()` on error (`core.c:874-880`) — complete.
- `XSA-416` (`2a587de219cc`): temporary allocations moved to request `ctx` — complete.
- `XSA-417` (`ab128218225d`): permission checks in `perm_for_conn()` and `get_node_chk_perm()` — complete.
- `XSA-418` (`297ac246a5d8`): memory accounting hardening — shares XSA-326 gaps (`X44-0248R-01`, `X44-0248R-02`, `X44-0248R-03`).
- `XSA-419` (`d174fefa9048`): in-memory hashtable DB (`db_fetch`, `db_write`, `db_delete`) — kept `db_write:628` missing `errno` (`X44-0248R-01`).
- `XSA-421` (`2dd823ca7237`): transaction finalization interacts cleanly with `db_fetch`/`db_write`/`db_delete`.
- `XSA-425` (`10ced96ce9d4`): `initialize_fds()` I/O loop — complete.
- `XSA-481` (`4c61822b04aa`): `canonicalize()` error handling (`core.c:1252-1285`) — complete.
- Leads produced: `X44-0248R-01`, `X44-0248R-02`, `X44-0248R-03`.
