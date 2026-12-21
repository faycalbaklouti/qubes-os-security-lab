# Bug-Class Checklist: X44-0248 (`tools/xenstored/core.c:1-1500`, tree `r44`)

## a. Sizes, counts and indices from a guest
- Checked `trace` (`core.c:72-100`): `vsnprintf(sbuf, 1024, ...)` followed by `if (ret <= 1024)` (`core.c:84-89`) has an off-by-one when `ret == 1024` (writes 1023 bytes plus a trailing NUL byte within `sbuf[1024]` instead of falling back to `talloc_vasprintf`) and omits a `ret < 0` check; `tracefd` is `-1` under Qubes defaults and internal format strings do not produce `ret < 0`.
- Checked `free_buffered_data` (`core.c:214-215`): `-out->hdr.msg.len - sizeof(out->hdr)` truncates cleanly to `-(int)len - 16` because `len <= XENSTORE_PAYLOAD_MAX` (4096).
- Checked `check_event_timeout` (`core.c:253-285`): `delta = conn->timeout_msec - msecs` is guarded by `conn->timeout_msec <= msecs`, and `delta <= timeout_watch_event_msec` (20000) fits in `int *ptimeout`.
- Checked `write_messages` (`core.c:309-334`): `out->used` is bounded by `sizeof(out->hdr)` and `out->hdr.msg.len`; `writechn` clamps returned bytes to `avail <= len`.
- Checked `set_fd` (`core.c:462-484`): `ROUNDUP(nr_fds + 1, 1U << 8)` applies only to dom0 listening/socket/evtchn/signal descriptors; domain connections do not call `set_fd`.
- Checked `calc_node_acc_size` (`core.c:536-540`): 64-bit `size_t` arithmetic sums `sizeof(*hdr)` (16), `uint16_t num_perms * sizeof(struct xs_permissions)` (max 524,280), `uint16_t datalen` (max 65,535), and `uint32_t childlen`.
- Checked `write_node_raw` (`core.c:827-841`): checks `domain_max_chk(conn, ACC_NODESZ, size)` (hard limit 2048 for unprivileged domains) and `BUILD_BUG_ON(XENSTORE_PAYLOAD_MAX >= (typeof(hdr->datalen))(-1))`.
- Checked `get_string` (`core.c:1023-1035`) and `get_strings` (`core.c:1043-1056`): `offset >= data->used` checked before `memchr(..., data->used - offset)`, and `i < num` guards all `vec[i]` writes.
- Checked `send_reply` (`core.c:1086-1117`): rejects `len > XENSTORE_PAYLOAD_MAX` with `E2BIG`.
- Checked `send_event` (`core.c:1137-1154`): `len = strlen(path) + 1 + strlen(token) + 1` bounded by `XENSTORE_PAYLOAD_MAX`.
- Checked `node_perms_to_strings` (`core.c:1222-1236`): `buffer[MAX_STRLEN(unsigned int) + 1]` is 12 bytes, matching `xenstore_perm_to_string`.
- Checked `canonicalize` (`core.c:1265-1276`): `sscanf(name, "/local/domain/%5u/%n", &domid, &local_off)` keeps `0 <= local_off <= strlen(name)`, and `ACC_PATHLEN` (`XENSTORE_REL_PATH_MAX` = 2048) bounds `strlen(name) - local_off`.
- Checked `send_directory_part` (`core.c:1340-1385`): `atoi()` converted to `unsigned int off` is bounded by `off >= node->hdr.childlen`; `gen[24]` holds max 20-digit `uint64_t` plus two NUL bytes (22 <= 24); `maxlen = XENSTORE_PAYLOAD_MAX - genlen - 1` keeps `genlen + len <= XENSTORE_PAYLOAD_MAX`.
- Checked `add_child` (`core.c:1416-1425`): `parent->hdr.childlen + baselen` is bounded by `ACC_NODESZ` and `ACC_MEM` before DB write.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array indexing in `core.c:1-1500`: `poll_fds[nr_fds]` (`core.c:480-481`, dom0 fd count), `perms->p[i]` (`core.c:906-909`, `core.c:1224-1225`, bounded by `perms->num` / `hdr.num_perms`), `xsd_errors[i]` (`core.c:1062-1068`, internal errno table), `vec[i]` (`core.c:1050-1051`, guarded by `i < num`), `gen[genlen]` (`core.c:1358`, `genlen <= 21 < 24`), `names[levels]` (`core.c:1451,1467,1475`, path depth). `xenstored` is a userspace dom0 daemon and does not use hypervisor `array_index_nospec()`.
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked all data reads in `core.c:1-1500`: guest xenstore ring shared memory is read/written exclusively in `tools/xenstored/domain.c` (`readchn`/`writechn`, outside this chunk, which single-fetch indices with `xen_mb()`). Within `core.c:1-1500`, `write_messages` (`core.c:298-350`) writes from private dom0 buffers via `conn->funcs->write`, and `get_string`/`get_strings`/`onearg`/`canonicalize`/`send_directory_part` read only from the private copy `in->buffer` in dom0 heap.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- `xenstored` runs single-threaded; checked cross-object lifetimes and teardown order across `free_buffered_data` (`core.c:192-242`), `check_event_timeout` (`core.c:244-286`), `conn_free_buffered_data` (`core.c:288-296`), `call_delayed` (`core.c:362-368`), `delay_request` (`core.c:370-403`), and `destroy_conn` (`core.c:405-433`).
- Verified `free_buffered_data` steals requests with `event_cnt > 0` to `NULL` before adding to `conn->ref_list`, and `destroy_conn` clears `req->on_ref_list = false` (`core.c:425-426`) before freeing `conn` and its child `domain` (`domain.c:1143`).
- Verified `destroy_conn` unlinks `conn->target` (`core.c:428-429`) paired with `talloc_reference` (`domain.c:1236`).
- Verified `check_event_timeout` uses `list_for_each_entry_safe`, and `free_buffered_data` does not free any `req` still on `out_list` (`!req->on_out_list`).
- Verified `call_delayed` (`core.c:362-368`) does not suffer UAF on `req` because `send_reply` (`core.c:1076-1124`) moves `req->in` to `conn->out_list` rather than freeing it.
- Leads produced: none.

## e. Reference counts and accounting balances
- Checked `pend.ref.event_cnt` in `send_event` (`core.c:1184-1186`) and `free_buffered_data` (`core.c:217-238`): increment occurs only after all failure checks; decrement and cleanup are balanced across `out_list` and `ref_list`.
- Checked `delayed_requests` in `delay_request` (`core.c:389,395`), `undelay_request` (`core.c:352-360`), and `call_delayed` (`core.c:364-367`): destructor cleared immediately after explicit call to prevent double decrement.
- Checked `domain_outstanding_inc` (`core.c:1123`) vs `domain_outstanding_dec` (`core.c:223,238`).
- Checked `domain_memory_add` / `domain_memory_add_nochk` across `free_buffered_data` (`core.c:214`), `db_write` (`core.c:618-645`), `db_delete` (`core.c:676-680`), `send_reply` (`core.c:1101,1106`), and `send_event` (`core.c:1172`). Confirmed `db_write` rolls back `old_acc.memory` on both error paths (`core.c:625-627,643-645`) and `data` in `write_node_raw` is parented to temporary `node` (`core.c:835`).
- Leads produced: none.

## f. Error paths leaving state half-updated or mispropagating errors
- Checked every error path in `core.c:1-1500` and callers that inspect `errno` on failure (`core.c:621-629, 638-648, 697-729, 758-777, 786-800, 824-858, 870-883, 941-958, 976-984, 997-1005, 1084-1111, 1139-1175, 1225-1233, 1252-1285, 1325-1327, 1346-1348, 1395-1397, 1437-1500`).
- Found `db_write()` (`core.c:621-629`) returns `ret` (`ENOMEM` from `domain_memory_add()`) without setting `errno = ret` (unlike `core.c:646`), and `write_node_raw()` (`core.c:854-856`) returns `EIO` without setting `errno` (unlike `core.c:831,837`). Callers `do_set_perms()` (`core.c:1867-1868`, immediately after `acc_add_changed_dom()` sets `errno = 0` at `domain.c:1057`) and `do_write()` (`core.c:1621-1622`) return `errno` (`0`) without calling `send_ack()`/`send_reply()`, leaving `conn->in != NULL` (and `conn->acc_list` uncommitted) and hitting `assert(conn->in == NULL)` in `consider_message()` (`core.c:2158`).
- Checked `write_node_raw:824-825` (`domain_adjust_node_perms` returns `ENOMEM` without setting `errno`, relying on `talloc_memdup`/`malloc` setting `errno = ENOMEM`).
- Checked minor C UB sites without security impact: `construct_node:1487-1490` leaves `node->acc.domid` uninitialized when `node->acc.memory = 0` (passed to `get_acc_domid` at `core.c:611` but unused when `old_acc.memory == 0`), and `add_child:1421` calls `memcpy(children, NULL, 0)` on newly constructed parents with `childlen == 0`.
- Leads produced: `X44-0248-01`.

## g. Hypercall continuations, preemption, and unbounded work
- Not hypercall code; checked per-request work bounds in the single-threaded event loop across `check_event_timeout` (`core.c:256`), `free_buffered_data` (`core.c:206`), `ask_parents` (`core.c:940-949`), `get_strings` (`core.c:1049`), `send_event` (`core.c:1160`), `send_directory_part` (`core.c:1367`), and `construct_node` (`core.c:1441-1493`). All loops are bounded by `XENSTORE_PAYLOAD_MAX`, `ACC_PATHLEN`, `ACC_TRANSNODES`, `ACC_MEM`, `ACC_OUTST`, and WRL throttling.
- Leads produced: none.

## h. `ASSERT()` / `assert()` / `BUG()` / `barf()` / `corrupt()` paths
- Confirmed `tools/xenstored` is compiled without `-DNDEBUG` in Qubes builds (`meta/r44/tools/` and `tools/xenstored/Makefile*`), so `assert()` terminates `xenstored` with `SIGABRT`.
- Checked in-chunk sites: `get_now_msec:176` (`barf_perror` on `clock_gettime(CLOCK_MONOTONIC)` failure), `write_node_raw:841` (`BUILD_BUG_ON`), `ask_parents:953` (`corrupt` if `/` missing), `send_reply:1081` (`assert(type != XS_WATCH_EVENT)`). None of those four are guest-triggerable.
- Found guest-triggerable downstream `assert(conn->in == NULL)` at `consider_message()` (`core.c:2158`) caused directly by `db_write:628` and `write_node_raw:856` returning error without setting `errno`.
- Leads produced: `X44-0248-01`.

## i. Uninitialized data copied to a guest
- Checked `new_buffer` (`core.c:1012`, `talloc_zero`), `send_reply` (`core.c:1115-1117`), `send_event` (`core.c:1151-1154`), `node_perms_to_strings` (`core.c:1224-1235`), `send_directory` (`core.c:1329`), `send_directory_part` (`core.c:1374-1385`), and `do_read` (`core.c:1399`). `struct xsd_sockmsg` has 4 x `uint32_t` with no padding, and every reply/event byte sent to a guest is explicitly written or zero-initialized.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Xenstore wire format (`struct xsd_sockmsg` and NUL-separated payloads) and shared ring transport (`domain_funcs`) are identical across PVH AppVMs, HVM qubes, PV64 Linux stub domains, and driver domains.
- Leads produced: none.

## k. XSM / privilege checks for stub domains and driver domains
- `xenstored` uses `domain_is_unprivileged(conn)` (`conn->id != priv_domid`) and per-node ACLs rather than XSM.
- Checked `perm_allows_conn` (`core.c:886-893`), `perm_for_conn` (`core.c:895-912`), `get_node_chk_perm` (`core.c:990-1006`), `errno_from_parents` (`core.c:970-984`), `construct_node` (`core.c:1483-1484`), and `XS_FLAG_PRIV` gating in `process_message` (`core.c:2080-2084`). Stub domains intentionally inherit target access via `conn->target` set by dom0 (`XS_SET_TARGET`), and nodes created by unprivileged domains (including stubdoms) take `node->perms[0].id = conn->id`.
- Checked `scope.tsv` reachability note: accurate that Qubes runs C `xenstored` and parses every qube's xenbus ring messages; specifically in lines 1-1500, `absolute_filename`, `close_log`, and `reopen_log` are dom0-only (`unreachable` by guests), while the other 56 functions are guest-reachable.
- Leads produced: none.

## l. Chunk XSA history (`xsa-history.tsv` for `tools/xenstored/core.c`)
- Reviewed all 16 historical XSAs touching `tools/xenstored/core.c` (`XSA-72`, `XSA-115`, `XSA-206`, `XSA-322`, `XSA-324`, `XSA-325`, `XSA-326`, `XSA-414`, `XSA-415`, `XSA-416`, `XSA-417`, `XSA-418`, `XSA-419`, `XSA-421`, `XSA-425`, `XSA-481`).
- Verified `XSA-481` (`4c61822b04`, CVE-2026-23555) fixed `canonicalize()` (`core.c:1284`) returning `NULL` with `errno == 0` -> `assert(conn->in == NULL)` in `consider_message()`.
- Found that `XSA-326` (`00e9e32d02`), which added memory accounting to `do_tdb_write()` (now `db_write()`), introduced the same `XSA-481` bug class on the quota error path (`core.c:628` and `core.c:856`), which remains unfixed in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`).
- Leads produced: `X44-0248-01`.
