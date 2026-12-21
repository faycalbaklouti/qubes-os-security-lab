# Bug-Class Checklist for X44-0243 (`tools/libs/light/libxl_qmp.c:1500-1988`)

Scope check (`scope.tsv`): `tools/libs/light/libxl_qmp.c` is listed as class `G` with reachability note "QMP client and JSON parser for replies from QEMU in the stub domain". Code inspection confirms this for HVM qubes with Linux stub domains (`qubes-core-admin/templates/libvirt/xen.xml:195-197`, `libxl_dm.c:2393-2450`): dom0 spawns `vchan-socket-proxy` bridging the stub domain's `qmp-vchan` to `/var/run/xen/qmp-libxl-<domid>`, which `libxl__ev_qmp` connects to (`libxl_qmp.c:1375-1385`) during PCI attach/detach (`libxl_pci.c:1149,1184,1930,1969`), CDROM operations (`libxl_disk.c:1069-1503`), domain config retrieval (`libxl_domain.c:2413`), vCPU online (`libxl_domain.c:1949`), USB passthrough on HVM (`libxl_usb.c:382-433`), S3 wakeup (`libxl_domain.c:2192`), and monitor commands (`libxl_qmp.c:981`). PVH qubes have no device model and do not reach this file.

## a. Sizes, counts, and indices from a guest
- Checked `qmp_ev_callback_writable` (`1516, 1526, 1546-1559`): `ev->tx_buf` is dom0-prepared JSON (`qmp_prepare_cmd`), `ev->tx_buf_off <= ev->tx_buf_len` is preserved, `max_write = ev->tx_buf_len - ev->tx_buf_off` cannot underflow or overflow `ssize_t`, and `(int)ev->tx_buf_len` at `1526` is debug-only (`DEBUG_QMP_CLIENT` off).
- Checked `qmp_ev_callback_readable` (`1609-1623, 1638-1642`): `ev->rx_buf_used <= ev->rx_buf_size` is maintained, so `ev->rx_buf_size - ev->rx_buf_used` cannot underflow; `newsize = ev->rx_buf_size * 2 + QMP_RECEIVE_BUFFER_SIZE` grows `0 -> 4096 -> 12288 -> ... -> 1044480 -> 2093056 > QMP_MAX_SIZE_RX_BUF (1048576)` and returns `ERROR_BUFFERFULL` without `size_t` overflow; `(int)r` fits within `int` (`<= 1 MiB`).
- Checked `qmp_ev_callback_readable` (`1590-1643`): no upper bound exists on the number of messages parsed, bytes consumed, or loop iterations per callback invocation.
- Checked `qmp_ev_get_next_msg` (`1665-1686`): `memmem(ev->rx_buf, ev->rx_buf_used, "\r\n", 2)` guarantees `2 <= len <= ev->rx_buf_used`, so `ev->rx_buf[len - 2] = '\0'` (`1677`), `ev->rx_buf_used -= len` (`1685`), and `memmove(ev->rx_buf, ev->rx_buf + len, ev->rx_buf_used)` (`1686`) stay strictly within `ev->rx_buf[0..ev->rx_buf_size)`. However, `memmove` shifts the entire remaining buffer per message (O(N^2) work on a buffer filled with small messages), and there is no bound on JSON nodes allocated onto `ev->ao->gc` (`1678`).
- Checked `qmp_ev_handle_message` (`1745-1750, 1800`): `libxl__json_object_get_integer()` returns `long long` narrowed to `int` for `ev->qemu_version.{major,minor,micro}` and `id`; an attacker controlling the JSON integer can already supply any 32-bit `int` directly. `ev->next_id++` (`1759, 1951`) starts at `0x786c7100` (`libxl__ev_qmp_init:1906`) and increments once per command sent by dom0.
- Leads produced: `X44-0243-02`, `X44-0243-03`.

## b. Guest-controlled array indices without nospec barriers
- Checked all indexing operations across `1500-1988`: `ev->tx_buf[ev->tx_buf_off]` (`1536`, `tx_buf_off == 0`), `ev->tx_buf + ev->tx_buf_off` (`1548`), `ev->rx_buf + ev->rx_buf_used` (`1622, 1639`), `ev->rx_buf[len - eoml]` (`1677`), and `ev->rx_buf + len` (`1686`).
- This file is userspace dom0 library code (`libxenlight.so`), not Xen hypervisor code; `array_index_nospec()` / `evaluate_nospec()` are not used in `tools/libs/light/`.
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked all I/O paths (`1536, 1548, 1622`): this code runs in dom0 userspace and performs `read()`, `write()`, and `sendmsg()` on a Unix domain socket connected to `vchan-socket-proxy`. Data is read once from the kernel socket buffer into the private heap buffer `ev->rx_buf` before parsing (`1622, 1678`). No hypervisor guest handles (`copy_from_guest`, `guest_handle_okay`) exist here.
- Leads produced: none.

## d. Locking, races, teardown, and use after free
- Checked lock ownership on entry to `qmp_ev_fd_callback` -> `qmp_ev_callback_readable` (`1569-1646`): `libxl_osevent_occurred_fd` (`libxl_event.c:1509`) acquires the global `CTX_LOCK` mutex before calling `fd_occurs()` -> `qmp_ev_fd_callback()` -> `qmp_ev_callback_readable()`, and releases `CTX_LOCK` only after the callback returns (`libxl_event.c:1519`). The unbounded `while (1)` loop (`1590-1643`), O(N^2) `memmove` (`1686`), and O(M^2) `libxl__ptr_add` scan (`1678` -> `libxl_internal.c:56-61`) all run while holding `CTX_LOCK`.
- Checked post-callback `ev` use (`1601-1605, 1828-1830`): after `ev->callback(egc, ev, response, rc)` at `1829`, `qmp_ev_handle_message` returns `1`, `qmp_ev_callback_readable` immediately returns `1` at `1605`, and `qmp_ev_fd_callback` immediately returns at `1482` without touching `ev`.
- Checked state-machine invariants across `qmp_ev_callback_writable` (`1512-1524`), `qmp_ev_handle_message` (`1758-1834`), and `libxl__ev_qmp_send` (`1939-1961`): `qmp_ev_handle_message` transitions `capability_negotiation -> waiting_reply` and `waiting_reply -> connected` without checking `!ev->tx_buf` or `!ev->msg` and without clearing stale `ev->id`, and `libxl__ev_qmp_send` transitions `connected -> waiting_reply` while leaving `ev->id` at the previous command's ID until `qmp_ev_callback_writable` runs.
- Checked `libxl__ev_qmp_dispose` (`1970-1980`) against `qmp_ev_lock_aquired` (`1409-1411`) and `lock_error_callback` (`1414-1427`): `libxl__ev_qmp_dispose` deregisters `efd`, closes `cfd`, and disposes `lock`, but cannot cancel an `ev->ei` already queued on `egc->ev_immediates` and resets `ev->rc = 0` via `libxl__ev_qmp_init` (`1979 -> 1925`), so `egc_run_callbacks` later invokes `lock_error_callback` -> `ev->callback(egc, ev, NULL, 0)` on an already-disposed `ev`.
- Leads produced: `X44-0243-01`, `X44-0243-02`, `X44-0243-03`, `X44-0243-04`.

## e. Reference counts, fd ownership, and memory leaks on error paths
- Checked `ev->cfd` (`libxl__carefd`), `ev->efd`, and `ev->lock`: all are cleaned up by `libxl__ev_qmp_dispose` (`1975-1977`), which is called on error in `libxl__ev_qmp_send` (`1966`), `qmp_ev_fd_callback` (`1495`), and `lock_error_callback` (`1423`). `libxl__carefd_close(NULL)` returns 0 cleanly (`libxl_fork.c:189`).
- Checked `ev->payload_fd` (`1532-1544`): caller-owned (callers in `libxl_disk.c:1459-1463,1620` and `libxl_qmp.c:1079-1082,1095-1096` close it). `qmp_ev_callback_writable` sends it only when `ev->state == qmp_state_waiting_reply && ev->payload_fd >= 0 && ev->tx_buf_off == 0`, so it is not sent twice on `EWOULDBLOCK` after byte 0 or during `capability_negotiation`.
- Checked `ao->gc` memory lifetime in `qmp_ev_get_next_msg` (`1658, 1678`), `qmp_ev_callback_readable` (`1586, 1619`), and `libxl__ev_qmp_dispose` (`1970-1980`): `qmp_ev_get_next_msg` ignores its `egc` parameter and uses `STATE_AO_GC(ev->ao)` to parse every incoming JSON message via `libxl__json_parse(gc, ev->rx_buf)`. Discarded messages (`LIBXL__QMP_MESSAGE_TYPE_EVENT` at `1837-1839`) are never freed until the entire `libxl__ao` finishes, and every `libxl__zalloc` inside `libxl__json_parse` appends to `ao->gc->alloc_ptrs` via `libxl__ptr_add` (`libxl_internal.c:56-66`). Likewise, callers that dispose and retry `libxl__ev_qmp` within one `ao` (e.g., `pci_remove_qmp_query_cb` at `libxl_pci.c:1994`) leak each prior `ev->rx_buf` on `ao->gc` until `ao` completes.
- Leads produced: `X44-0243-03`.

## f. Error paths that leave state half-updated
- Checked `qmp_ev_callback_writable` (`1512-1544`): moving `ev->msg` to `ev->tx_buf` and setting `ev->id = ev->msg_id` happens before `libxl__sendmsg_fds` (`1536`); if `libxl__sendmsg_fds` returns `ERROR_NOT_READY` (`1539`) or `write()` returns `EWOULDBLOCK` (`1552`), `ev->id` is already set while `ev->tx_buf` is still unsent, exposing the early-reply window in `qmp_ev_handle_message`.
- Checked `qmp_ev_handle_message` (`1810-1834`): `capability_negotiation -> waiting_reply` (`1817`) leaves `ev->tx_buf` set and `ev->id` equal to the capabilities ID; `waiting_reply -> connected` (`1828`) leaves `ev->tx_buf`/`ev->msg` set if accepted prematurely and leaves `ev->id` at the completed command's ID. On a malformed `error` reply with matching `id`, `qmp_ev_parse_error_messages` returns `ERROR_PROTOCOL_ERROR_QMP`, and `1828` still transitions to `qmp_state_connected` (whereas `libxl_internal.h:478-480` documents Idle for non-`ERROR_QMP_*` errors); checked callers dispose `ev` on any non-zero `rc`.
- Checked `qmp_ev_handle_message` (`1724, 1821`): `qmp_response_type()` matches `"return"` case-insensitively (`libxl__enum_from_string` uses `strcasecmp`, `libxl_utils.c:1021`), whereas `libxl__json_map_get("return", resp, JSON_ANY)` uses `strcmp` (`libxl_json.c:879`), so `{"RETURN":{},"id":...}` invokes `ev->callback(egc, ev, NULL, 0)` despite `rc == 0`; checked all `libxl__ev_qmp_callback` implementations and confirmed they access `response` through NULL-safe `libxl__json_*` helpers.
- Checked `libxl__ev_qmp_send` (`1944-1967`) and `libxl__ev_qmp_dispose` (`1970-1980`): if `qmp_ev_connect` synchronously runs `qmp_ev_lock_aquired` and fails, `ev->ei` is queued on `egc->ev_immediates` while `qmp_ev_connect` returns `0`; if `qmp_prepare_cmd` then fails (`1953`) or the caller disposes `ev` in the same `egc`, `libxl__ev_qmp_dispose` resets `ev` (`ev->rc = 0`) while leaving `ev->ei` queued.
- Leads produced: `X44-0243-01`, `X44-0243-04`.

## g. Continuations, preemption, and unbounded work
- Checked event-loop yielding across `1500-1988`: `qmp_ev_callback_writable` (`1546-1559`) writes only bounded dom0-generated `ev->tx_buf` and yields on `EWOULDBLOCK`.
- Checked `qmp_ev_callback_readable` (`1590-1643`) and `qmp_ev_get_next_msg` (`1669-1686`): `qmp_ev_callback_readable` has an unbounded `while (1)` read/parse loop that does not yield until `EWOULDBLOCK`, an error, or a matching reply; an event stream (`LIBXL__QMP_MESSAGE_TYPE_EVENT`, ignored at `1837-1839`) prevents yielding indefinitely while holding `CTX_LOCK` (blocking all `libxl__ev_time` timeouts and all other `libxl` operations). Inside that loop, `qmp_ev_get_next_msg` performs O(N^2) `memmove` (`1686`) on `ev->rx_buf` and O(M^2) linear scans inside `libxl__ptr_add` (`1678` -> `libxl_internal.c:56-61`).
- Leads produced: `X44-0243-02`, `X44-0243-03`.

## h. Assertions, `abort()`, and crash paths reachable by an attacker
- Verified build flags in `qubes-vmm-xen/xen.spec.in` (`418-491`): `NDEBUG` is not defined for `tools/libs/light`, so `assert()` calls `abort()` in shipped dom0 `libxenlight.so`.
- Checked every `assert()` / `abort()` in `1500-1988`:
  - `1514` `assert(!ev->tx_buf)`: reachable deterministically from a stub domain via premature reply during `capability_negotiation` or partial-write `waiting_reply` (`X44-0243-01`).
  - `1524` `assert(ev->tx_buf)`: guarded by `qmp_ev_ensure_reading_writing` (`1239-1244`) registering `POLLOUT` only when `ev->tx_buf || (waiting_reply && ev->msg)`.
  - `1557` `assert(r > 0 && r <= max_write)`: holds for non-empty `write()` on a Unix stream socket.
  - `1642` `assert(ev->rx_buf_used <= ev->rx_buf_size)`: holds because `read()` requests `ev->rx_buf_size - ev->rx_buf_used`.
  - `1758` `assert(!ev->tx_buf)`: only reached when `ev->state == qmp_state_connecting` (`1730`), where `tx_buf` is NULL.
  - `1847` `default: abort()`: unreachable because `qmp_response_type()` returns only the 5 handled `libxl__qmp_message_type` enum values.
  - `1939` `assert(ev->state == qmp_state_disconnected || ev->state == qmp_state_connected)` and `1941` `assert(cmd)`: internal caller preconditions only.
- Checked indirect abort paths called from `1500-1988`: `libxl__realloc` (`1619`) and `libxl__json_parse` (`1678`) call `libxl__alloc_failed()` -> `abort()` (`libxl_internal.c:39`) on OOM, and `libxl__ptr_add` calls `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`), reachable via `X44-0243-03`.
- Checked `write()` (`1548`) and `libxl__sendmsg_fds` -> `sendmsg(..., 0)` (`1536`, `libxl_utils.c:1091`): neither uses `MSG_NOSIGNAL`. `libvirtd`/`virtxend` ignores `SIGPIPE` so Qubes daemon processes are unaffected; `xl` only ignores `SIGPIPE` in `xl_migrate.c:66,332`, so a peer disconnect during `write()` can deliver `SIGPIPE` to an interactive `xl` process.
- Leads produced: `X44-0243-01`, `X44-0243-03`.

## i. Uninitialized data copied to a guest
- Checked `qmp_ev_callback_writable` (`1536, 1548`): only null-terminated JSON strings formatted by `qmp_prepare_cmd` (`libxl_qmp.c:484-576`) of length `strlen(ev->msg)` / `strlen(buf)` are written to the QMP socket. In `libxl__sendmsg_fds` (`libxl_utils.c:1061-1110`), `msg` is zero-initialized and `msg.msg_controllen` is set to `cmsg->cmsg_len` (`1088`), sending only the initialized `cmsghdr` and `fds[0]`.
- Leads produced: none.

## j. 32-bit compat translation, PV vs HVM vs PVH differences, and other vCPUs
- Checked domain-type applicability across `1500-1988` and callers: dom0 `libxl` is 64-bit userspace (no 32-bit hypercall compat translation). PVH AppVMs have no QEMU device model and do not use QMP. HVM qubes (`sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs, defaulting to `linux-stubdom=True` in `qubes-core-admin/templates/libvirt/xen.xml:195-197`) expose the stub domain's `qmp-vchan` to dom0 `libxl` via `vchan-socket-proxy` (`libxl_dm.c:2393-2450`).
- Leads produced: `X44-0243-01`, `X44-0243-02`, `X44-0243-03`, `X44-0243-04` (all apply to HVM stub-domain paths; `X44-0243-04`'s `libxl_dm.c:2766/3016` trigger path is local-DM only).

## k. XSM checks
- Checked all functions in `1500-1988`: userspace dom0 toolstack code; no Xen hypervisor `xsm_*` hooks apply to the dom0 `libxl` <-> `vchan-socket-proxy` <-> stub domain QMP channel.
- Leads produced: none.

## l. Chunk XSA history (`XSA-131`, `XSA-258`)
- Inspected `XSA-131` (`015a373351e5`, PCI passthrough `permissive` QMP argument plumbing in legacy `libxl_qmp.c`, later moved to `libxl_pci.c:1140-1141`) and `XSA-258` (`d8f65e68a7c1`, passing explicit `arg` disk format in `libxl__qmp_insert_cdrom`, later moved to `libxl_disk.c:1501-1502`).
- Checked `tools/libs/light/libxl_qmp.c:1500-1988` for missing QMP command arguments or format-guessing defaults: the functions in this chunk are the generic transport/state-machine layer (`libxl__ev_qmp_*`) and do not construct PCI or disk QMP command arguments themselves.
- Leads produced: none.
