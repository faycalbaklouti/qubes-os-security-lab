# Bug-Class Checklist for X44-0242 (`tools/libs/light/libxl_qmp.c:1-1499`, tree `r44`)

Scope and reachability audit note (`scope.tsv` check):
`scope.tsv` classifies `tools/libs/light/libxl_qmp.c` as class `G` with reachability note `"QMP client and JSON parser for replies from QEMU in the stub domain"`. Checking callers across `r44` shows the file contains two distinct QMP clients:
1. Active event-driven client (`libxl__ev_qmp`, plus shared helpers `qmp_response_type`, `libxl__qmp_ev_qemu_compare_version`, `qmp_prepare_cmd`, `qmp_parameters_common_add`, `libxl__qmp_param_add_*`, `libxl__qmp_cleanup`, `libxl_qemu_monitor_command`, `qemu_monitor_command_done`, `libxl__qmp_suspend_save`, `dm_*`, `qmp_ev_*` in lines 171-183, 295-312, 484-576, 674-726, 773-790, 959-1154, 1229-1499): reached under Qubes OS defaults for every HVM qube running QEMU in a PV64 Linux stub domain via `qmp-proxy` (`libxl_dm.c:2380-2445`, `/var/run/xen/qmp-libxl-<domid>`). PVH AppVMs have no QEMU device model and do not reach this file.
2. Legacy synchronous client (`libxl__qmp_handler` in lines 149-165, 185-287, 318-482, 578-669, 732-771, 792-947): `libxl__qmp_initialize` is called only by `qmp_run_command`, whose callers are exclusively COLO (`libxl_colo_restore.c`, `libxl_colo_save.c`, `libxl_colo_qdisk.c`) and Remus (`libxl_remus.c` via `libxl__domain_resume_deprecated` -> `libxl__domain_resume_device_model_deprecated` -> `libxl__qmp_resume`). Qubes OS does not use COLO or Remus; `scope.tsv` does not separate the COLO/Remus-only legacy client from the active `libxl__ev_qmp` client.

## a. Sizes, counts, and indices from a guest
- Checked `qmp_response_type` (`libxl_qmp.c:171-183`): iterates `o->u.map` via `libxl__json_map_node_get(o, i)` which checks `i >= array->count`; also checked `libxl__qmp_message_type_from_string` (`libxl_utils.c:1021` `strcasecmp`) vs case-sensitive `libxl__json_map_get("return", ...)` (`libxl_json.c:879` `strcmp`). A case-variant `"RETURN"` yields `response == NULL` with `rc == 0` in `qmp_ev_handle_message:1821` (contract violation against `libxl_internal.h:476`), checked all `ev->callback` implementations in `libxl_dm.c`, `libxl_disk.c`, `libxl_domain.c`, `libxl_pci.c`, `libxl_usb.c`, and `libxl_qmp.c` and confirmed every one uses NULL-tolerant `libxl__json_*` helpers.
- Checked `qmp_get_callback_from_id` (`libxl_qmp.c:185-203`), `qmp_handle_response` (`libxl_qmp.c:246-251`), and `dm_state_fd_ready` (`libxl_qmp.c:1106`): `long long` from `libxl__json_object_get_integer` narrows to `int`; values are only compared against existing callback IDs, logged (`qmp->version.*` is never used outside debug logging), or formatted into `"/dev/fdset/%d"` for QEMU.
- Checked `qmp_next` (`libxl_qmp.c:396-482`):
  - `FD_SET(qmp->qmp_fd, &rfds)` (`libxl_qmp.c:415`) has no `qmp->qmp_fd < FD_SETSIZE` bound check.
  - `incomplete = libxl__strndup(gc, qmp->buffer, rd)` (`libxl_qmp.c:449`) stops at an embedded `'\0'` byte while `incomplete_size = rd` (`libxl_qmp.c:450`) records the full byte count; subsequent `libxl__realloc(gc, incomplete, incomplete_size + rd + 1)` (`libxl_qmp.c:442`) + `strncat(incomplete + incomplete_size, qmp->buffer, rd)` (`libxl_qmp.c:444`) reads uninitialized heap memory at `incomplete + incomplete_size` and writes up to `rd + 1` bytes past the allocation.
  - `incomplete_size + rd + 1` (`libxl_qmp.c:442-446`) has no upper bound (`QMP_MAX_SIZE_RX_BUF` at line 93 is never checked in `qmp_next`), and already-parsed bytes at the front of `incomplete` are never compacted.
- Checked `qmp_prepare_cmd` (`libxl_qmp.c:484-576`): `r44` builds with `HAVE_LIBYAJL` (`meta/r44/tools/dwarf-functions.tsv:2759`); `(int)len` cast at line 565 serializes outgoing dom0 commands (bounded well below `INT_MAX`).
- Checked `qmp_send_prepare` (`libxl_qmp.c:586`): `++qmp->last_id_used` is signed `int` increment without bound when driven by repeated greetings in `qmp_handle_response:255`.
- Checked `qmp_error_class_to_libxl_error_code` (`libxl_qmp.c:1284-1316`): casts `*s` and `*se` to `unsigned char` before `tolower()` at line 1306; `eclass` is checked non-NULL at `qmp_ev_parse_error_messages:1877` and bounded by `QMP_MAX_SIZE_RX_BUF`.
- Leads produced: `X44-0242-03`, `X44-0242-04`, `X44-0242-05`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all indexing operations in `libxl_qmp.c:1-1499` and searched `tools/libs/light/` for `nospec`. This is dom0 userspace (`libxenlight.so`), where Xen's hypervisor `array_index_nospec()` / `evaluate_nospec()` macros are not used anywhere in `tools/libs/light/`. Map/array traversal uses `flexarray_get` (`libxl__json_map_node_get`) and character comparison uses `tolower((unsigned char)*s)` at line 1306.
- Leads produced: none.

## c. Guest memory read twice (double fetch) and guest copy helpers
- Checked all I/O paths (`qmp_next:428`, `qmp_ev_fd_callback:1476` -> `qmp_ev_callback_readable:1622`). This is dom0 userspace reading stream data from `/var/run/xen/qmp-libxl-<domid>` (bridged from the Linux stub domain over vchan by `qmp-proxy`) into private dom0 buffers via `read(2)`. No shared guest memory, `copy_from_guest`, `copy_to_guest`, or `guest_handle_okay` paths exist here.
- Leads produced: none.

## d. Locking, races with teardown, and use after free
- Checked `qmp_ev_ensure_reading_writing` (`libxl_qmp.c:1229-1245`), `qmp_ev_set_state` (`libxl_qmp.c:1247-1275`), and `qmp_ev_fd_callback` (`libxl_qmp.c:1431-1499`):
  - When a command completes, `qmp_ev_handle_message:1828` sets `ev->state = qmp_state_connected`, and `qmp_ev_ensure_reading_writing:1233` keeps `ev->efd` registered for `POLLIN`.
  - If the socket closes (`POLLHUP`/EOF) or receives invalid/unexpected JSON while `ev->state == qmp_state_connected` (idle between commands), `qmp_ev_fd_callback:1488-1498` jumps to `error:`, disposes `ev`, and calls `ev->callback(egc, ev, NULL, rc)` a second time without checking `ev->state != qmp_state_connected`.
  - Checked all `libxl__ev_qmp` callers that leave `ev` in `Connected` state across async operations: `libxl_pci.c:1157-1190` (`pci_add_qmp_device_add_cb`, stubdom retry path) double-registers `&pas->timeout_retries` into `root->abortables` and `CTX->etimes` (creating self-cycles and leaking/orphaning `osevent` nexus -> UAF in `libxl_osevent_occurred_timeout:1522-1542`); `libxl_disk.c:1181-1207` (`cdrom_insert_stubdom_ejected`) completes and frees `cis->ao`/`cis`/`&cis->aodev` while `&cis->aodev`'s PV disk remove/add watches and timers remain active in `CTX` (heap UAF).
- Checked `qmp_ev_connect` (`libxl_qmp.c:1324-1360`), `qmp_ev_lock_aquired` (`libxl_qmp.c:1362-1412`), `lock_error_callback` (`libxl_qmp.c:1414-1427`), and `libxl__ev_qmp_dispose` (`libxl_qmp.c:1970-1980`):
  - On `connect()` or lock/fd-register failure, `qmp_ev_lock_aquired:1409-1411` registers `&ev->ei` (`lock_error_callback`) onto `egc->ev_immediates`. `libxl__ev_immediate` has no deregister API (`libxl_event.c:1095-1098`), and `libxl__ev_qmp_dispose` neither cancels `&ev->ei` nor guards against it (and `libxl__ev_qmp_init:1925` resets `ev->rc = 0`).
  - If `ev` is disposed before `egc_run_callbacks` runs (e.g., sibling timeout in the same `afterpoll_internal` pass at `libxl_event.c:1430-1468`, or an error between `qmp_ev_connect` and `EGC_FREE` in `libxl__ev_qmp_send:1953` or `libxl_dm.c:2766,3016`), `egc_run_callbacks:1579-1586` invokes `lock_error_callback` on disposed/freed `ev`.
- Checked `qmp_close` (`libxl_qmp.c:383-394`): trailing `tmp` pointer frees `callback_list` without UAF.
- Checked `qmp_send` (`libxl_qmp.c:619-628`) + `qmp_synchronous_send` (`libxl_qmp.c:643-648`): write failure leaves `elm` (holding stack pointer `&context`) in `qmp->callback_list`, though the sole caller `qmp_run_command:805` immediately calls `libxl__qmp_close(qmp)` without further reads.
- Leads produced: `X44-0242-01`, `X44-0242-02`.

## e. Reference counts and resource leaks on error paths
- Checked `qmp_open` (`libxl_qmp.c:359-377`): if `libxl__prepare_sockaddr_un` returns `ERROR_INVAL` (`!= -1`), line 377 `if (ret == -1 && qmp->qmp_fd > -1)` skips `close(qmp->qmp_fd)` (dom0-only path, COLO/Remus only).
- Checked `qmp_send_prepare` (`libxl_qmp.c:593-607`): if `malloc(sizeof(callback_id_pair))` returns NULL, `goto out` still returns non-NULL `buf` without adding `elm` to `callback_list` (OOM-only, COLO/Remus only).
- Checked `qmp_synchronous_send` (`libxl_qmp.c:646-648`): returns `ERROR_FAIL` without `GC_FREE` when `qmp_send` fails, leaking `gc` allocations (COLO/Remus only).
- Checked `qmp_handle_response` (`libxl_qmp.c:241-256`): repeated QMP greeting messages call `enable_qmp_capabilities` -> `qmp_send` -> `qmp_send_prepare` without bound, allocating `callback_id_pair` nodes via `malloc` until `qmp_close` or OOM (COLO/Remus only).
- Checked `libxl__qmp_initialize` (`libxl_qmp.c:751-755`) and `qmp_synchronous_send` (`libxl_qmp.c:651-655`): repeated `qmp_next(gc, qmp)` calls on the same `gc` accumulate `incomplete` buffers and parsed `libxl__json_object` trees in `gc` until the loop exits or OOM (COLO/Remus only).
- Checked `dm_stopped` (`libxl_qmp.c:1063-1085`) and `dm_state_fd_ready` (`libxl_qmp.c:1095-1114`): `ev->payload_fd` is closed on both error and callback paths; noted that `libxl__domain_suspend_dispose` (`libxl_dom_suspend.c:126`) does not close `dsps->qmp.payload_fd` if suspend is aborted mid-`add-fd` (non-stubdom only, skipped at line 1057 when `dm_domid != 0`).
- Checked `qmp_ev_connect` (`libxl_qmp.c:1337-1360`): `ev->cfd` is closed by `libxl__ev_qmp_send:1966` (`libxl__ev_qmp_dispose`) on any error.
- Leads produced: `X44-0242-04`, `X44-0242-05`.

## f. Error paths that leave state half-updated
- Checked `qmp_next` (`libxl_qmp.c:468`): if a single `read()` buffer contains an error response followed by an event (`{"error":...}\r\n{"event":...}\r\n`), the second iteration overwrites `rc = -1` with `rc = 0` (COLO/Remus only).
- Checked `qmp_ev_lock_aquired` (`libxl_qmp.c:1402-1412`) + `libxl__ev_qmp_dispose` (`libxl_qmp.c:1970-1980`): disposing `ev` while `&ev->ei` is queued resets `ev->rc = 0` (`libxl__ev_qmp_init:1925`) while leaving `&ev->ei` linked on `egc->ev_immediates`.
- Checked `qmp_ev_fd_callback` (`libxl_qmp.c:1442-1499`): `POLLHUP|POLLERR` is checked before `POLLIN` (can drop unread trailing bytes on fast close); on `error:`, `libxl__ev_qmp_dispose` runs before `ev->callback`, leaving `ev` cleanly disconnected when `ev` was `Active`, but improperly firing `ev->callback` when `ev` was `Connected`.
- Checked `dm_stopped`, `dm_state_fd_ready`, `dm_state_save_to_fdset`, `dm_state_saved` (`libxl_qmp.c:1046-1154`): all error branches clean up `payload_fd` and `dm_savefile` (where applicable) and invoke `dsps->callback_device_model_done`.
- Leads produced: `X44-0242-01`, `X44-0242-02`.

## g. Hypercall continuations, preemption, and unbounded work
- Not hypervisor code (no hypercall continuations); checked blocking/event-loop starvation and unbounded loops in dom0 toolstack:
  - `qmp_next` (`libxl_qmp.c:406-479`): resets `struct timeval timeout = { .tv_sec = qmp->timeout }` on every loop iteration, allowing trickle data without `\r\n` to hang `qmp_next` indefinitely while growing `incomplete` without bound.
  - `qmp_synchronous_send` (`libxl_qmp.c:635-664`): ignores its `ask_timeout` parameter and loops `while (qmp->wait_for_id == id)` calling `qmp_next` without any total deadline or message cap (an event stream hangs and OOMs it).
  - `libxl__qmp_initialize` (`libxl_qmp.c:751-755`): loops `while (!qmp->connected)` calling `qmp_next` without any total deadline or message cap.
  - Cross-boundary note (outside chunk 1-1499): `qmp_ev_fd_callback:1476` calls `qmp_ev_callback_readable` (`libxl_qmp.c:1569-1646`), whose `while (1)` loop reads until `EWOULDBLOCK` without a per-callback message limit.
- Leads produced: `X44-0242-04`.

## h. `ASSERT()`, `BUG()`, `assert()`, and `abort()` paths reachable by a guest
- Checked every `assert()` in lines 1-1499:
  - `libxl__qmp_ev_qemu_compare_version:298` (`assert(ev->state == qmp_state_connected)`): verified all 3 callers (`libxl_disk.c:1096`, `libxl_disk.c:1487`, `libxl_qmp.c:1128`) invoke it only in `qmp_state_connected`.
  - `dm_state_fd_ready:1111`, `dm_state_save_to_fdset:1138`, `qmp_ev_fd_callback:1489` (`assert(rc)`): always reached only with non-zero `rc`.
  - `qmp_ev_set_state:1255,1258,1261,1264,1268` and `qmp_ev_connect:1335`: verified all 6 callers guard state transitions.
- Checked indirect `assert()` triggers caused by defects in this chunk:
  - `qmp_ev_fd_callback:1498` (`X44-0242-01`) triggers double `libxl__ao_complete` (`assert(!ao->complete)` at `libxl_event.c:2069`) after UAF in `libxl_disk.c:1181-1207`.
  - `qmp_ev_lock_aquired:1411` + `lock_error_callback:1426` (`X44-0242-02`) can trigger `assert(!ao->complete)` at `libxl_event.c:2069` on an already-completed AO.
- Leads produced: `X44-0242-01`, `X44-0242-02`.

## i. Uninitialized data copied to a guest
- Checked all outbound serialization paths (`qmp_prepare_cmd:484-576`, `qmp_send:610-633`, `libxl__qmp_param_add_*`:693-726). All values written to QEMU are initialized JSON strings, booleans, and integers. No uninitialized struct padding or stack bytes are sent to QEMU or guests.
- Leads produced: none.

## j. 32-bit compat translation and PV/HVM/PVH differences
- Dom0 runs 64-bit x86_64 userspace; no 32-bit compat layer applies here.
- PVH AppVMs (Qubes default for ordinary qubes) do not run QEMU and do not reach `libxl_qmp.c`.
- HVM qubes with PV64 Linux stub domains (Qubes default for `sys-net`, `sys-usb`, and any HVM qube per `qubes-core-admin/templates/libvirt/xen.xml:196-197`) reach `libxl__ev_qmp` via `qmp-proxy`. Notably, both high-impact caller consequences of `X44-0242-01` (`libxl_pci.c:1167` retry timer and `libxl_disk.c:1181` stubdom PV disk eject/insert) execute specifically when `libxl_get_stubdom_id != 0` (the Qubes HVM default).
- Leads produced: `X44-0242-01`.

## k. XSM checks
- Userspace dom0 toolstack (`libxenlight`), not Xen hypervisor; no `xsm_*` checks exist or apply here. Isolation relies on `/var/run/xen/qmp-libxl-<domid>` being accessible only in dom0 and bridged exclusively from the target domain's stub domain via `qmp-proxy`.
- Leads produced: none.

## l. Chunk XSA history (`XSA-131`, `XSA-258`)
- Checked `xsa-history.tsv` and git commits in `/srv/qubes-lab/repos/xen`:
  - `XSA-131` (`015a373351e5`): added `"permissive"` QMP option for PCI passthrough in `libxl_qmp.c` (code later moved to `libxl_pci.c:1141`). Checked `libxl_qmp.c:1-1499` for any PCI/device property defaults sent to QEMU: none remain in this file.
  - `XSA-258` (`d8f65e68a7c1`): explicitly specified disk `"format"` in QMP CD-ROM insert so QEMU does not guess image format (code later moved to `libxl_disk.c:1491-1502`). Checked `libxl_qmp.c:1-1499` for any file/disk commands sent to QEMU without format: `dm_state_save_to_fdset:1130` sends raw device state via `/dev/fdset/%d` (`xen-save-devices-state`) and COLO `libxl__qmp_restore:813` sends `xen-load-devices-state`; neither invokes QEMU block-driver format probing.
- Leads produced: none.
