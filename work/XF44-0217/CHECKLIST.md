# Bug-Class Checklist: X44-0217 (`tools/libs/light/libxl_device.c:1-1497`, tree `r44`)

## a. Sizes, counts, and indices from a guest
- Checked `libxl__parse_backend_path` (`libxl_device.c:124-140`): `char strkind[16]` bounded with `%15[^/]`, checks `sscanf` return `== 4` and validates via `libxl__device_kind_from_string`. Minor `%d` into `uint32_t backend_domid` and trailing-suffix tolerance only see dom0 `/libxl` or own backend paths.
- Checked `libxl__backendpath_parse_domid` (`libxl_device.c:440-453`): uses `%u%c` and checks `r == 2 && delim_sc == '/'` on dom0 `/libxl` paths.
- Checked `device_virtdisk_matches` (`libxl_device.c:577-623`) and `libxl__device_disk_dev_number` (`libxl_device.c:625-672`): all callers pass dom0 disk configuration or dom0-owned `/libxl` strings. Noted dom0-only parser flaws: `memcmp(virtpath, devtype, tl)` can read past NUL when `strlen(virtpath) < tl` (`586`); bare prefixes `"xvd"`, `"sd"`, `"hd"` leave `*index_r == -1` and return `1` (`591-612`), leading to signed negative shift `(-1) << 4` (`643,669`); `long pl = strtoul(...)` does not reject `pl < 0` (`617-618`); `d%ip%i` does not check `disk >= 0 && partition >= 0` (`634-635`); empty string `""` returns `0` (`649-654`).
- Checked `encode_disk_name` (`libxl_device.c:674-680`) and `libxl__devid_to_vdev` (`libxl_device.c:682-729`): `unsigned int` base-26 recursion writes at most 7 bytes after `"xvd"` into a 32-byte `libxl__zalloc` buffer, followed by bounded `snprintf(ptr, ret + 32 - ptr, "%d", ...)` (`721`).
- Checked `libxl__multidev_prepare_with_aodev` (`libxl_device.c:779-792`): `multidev->used * 2 + 5` array growth is bounded by dom0 `/libxl/<domid>/device` entries or dom0 domain config.
- Checked `atoi()` calls on xenstore data: `devs[j]` at `934` comes from dom0-only `/libxl/<domid>/device`; `state` at `1122` and `1187` (and `libxl_event.c:1049`) comes from backend-writable `<be_path>/state` and is compared only against `XenbusStateClosed` (`6`), never used as a size, count, or array index.
- Checked all `GCSPRINTF` path formatters (`21-104`): dynamically allocated via `libxl__vsprintf`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited all array indexing in `libxl_device.c:1-1497` (`frontend_perms[2]`, `ro_frontend_perms[2]`, `backend_perms[2]` at `188-196`; `multidev->array[i]` at `791,813,816`; `kinds[i]` and `devs[j]` at `918-934`; `args[x]` and `env[x]` at `1313-1330`).
- This file is userspace dom0 `libxenlight` code (hypervisor speculative array-index helpers do not apply), and no array in lines 1-1497 is indexed by a guest-, stubdom-, or driver-domain-controlled value.
- Leads produced: none.

## c. Guest memory read twice (double fetch) / unchecked copies / xenstore TOCTOU
- No hypervisor `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in userspace `libxl_device.c`.
- Audited all xenstore reads in lines 1-1497 for TOCTOU against concurrent guest/stubdom/driver-domain modification:
  - `libxl__live_device_backend_path` (`84`), `libxl__device_exists` (`114`), `libxl__devices_destroy` (`910,923,929`): read exclusively from dom0-only `/libxl/<domid>` (`noperm`).
  - `libxl__nic_type` (`148`) and `device_hotplug_child_death_cb` (`1378`): only reached after `device_hotplug` (`1265`) verifies `aodev->dev->backend_domid == domid`, so dom0 only reads its own `/local/domain/0/backend/...` subtree.
  - `libxl__initiate_device_generic_remove` (`1090-1133`): reads `state_path` and writes `online_path`/`state_path` inside transaction `t`.
  - `device_qemu_timeout` (`1171-1195`): starts transaction `t` (`1172`) but passes `XBT_NULL` instead of `t` to both `libxl__xs_read_checked` (`1184`) and `libxl__xs_write_checked` (`1188`), leaving a non-atomic TOCTOU window where a concurrent stubdom/driver-domain removal of `be_path` causes dom0 to recreate `<be_path>/state = "6"` owned by dom0. Effect is at most the same 10 s `device_destroy_be_watch_cb` timeout a malicious stubdom can already trigger directly without racing, followed by `libxl__device_destroy` cleanup on forced teardown.
  - `libxl__wait_for_backend` (`1473-1497`): polls `<be_path>/state` up to 100 times comparing via `strcmp` with NULL check (`1484`).
- Leads produced: none.

## d. Locking, event-loop reentrancy, teardown races, and use-after-free
- Audited all async device callbacks (`libxl__multidev_one_callback` `804`, `device_qemu_timeout` `1156`, `device_backend_callback` `1206`, `device_hotplug` `1246`, `device_hotplug_child_death_cb` `1366`, `device_destroy_be_watch_cb` `1410`, `device_hotplug_done` `1436`, `devices_remove_callback` `1463`), all serialized under libxl's `CTX_LOCK` event dispatch.
- Verified `libxl__multidev_begin` (`757-777`) and `libxl__multidev_prepared` (`824-829`) sentinel design prevents premature completion when a device finishes synchronously.
- Traced every transition in the `aodev` state machine (`998-1461`) for double-callback or use-after-free: `devstate_callback` cancels `backend_ds` before invoking `device_backend_callback` (`libxl_event.c:1060`); `device_backend_callback` escalates `LIBXL__FORCE_AUTO` to `LIBXL__FORCE_ON` at most once (`1214-1221`); `device_qemu_timeout` deregisters `aodev->timeout` before continuing (`1169`); `device_hotplug_clean` stops `timeout` and `xswait` (`1458-1459`).
- Audited `libxl__initiate_device_generic_remove` (`1034-1154`, Qubes patch 605): `if (rc) goto out;` at `1055` jumps to `libxl_dominfo_dispose(&info)` at `1150` before `libxl_dominfo_init(&info)` at `1058`, passing uninitialized stack memory (`info.ssid_label`) to `free()`. Also `be_path` from `libxl__live_device_backend_path` (`1039`) is not checked for `NULL` before `GCSPRINTF` (`1040-1041`) and `libxl__backendpath_parse_domid` (`1053`, `sscanf(NULL, ...)`). In dom0, `/libxl` is owned exclusively by dom0 (`noperm`), so neither path is reachable by an untrusted guest, stubdom, or driver domain.
- Checked `xswait_xswatch_callback` (`libxl_aoutils.c:64-80`): uses `EGC_GC` rather than `AO_GC`, so a malicious driver domain flooding writes to `be_path` during `device_destroy_be_watch_cb` (`1410-1434`) cannot accumulate AO memory.
- Leads produced: none.

## e. Reference counts, file descriptors, and transaction/resource cleanup
- No hypervisor page/domain/grant refcounts exist in `libxl_device.c`.
- Audited transaction handles: `libxl__device_generic_add` (`199-316`), `libxl__device_destroy` (`851-885`), `libxl__initiate_device_generic_remove` (`1090-1152`), `device_qemu_timeout` (`1171-1203`) all initialize `t = 0` and call `libxl__xs_transaction_abort(gc, &t)` on error paths (in `libxl__device_generic_add`, only when `create_transaction` is true).
- Audited `nullfd` in `device_hotplug` (`1333-1361`): opened at `1333`, closed on success at `1354` before returning at `1357`, and closed on `out:` at `1360` if `>= 0` (no leak or double close).
- Audited `info` lifecycle in `libxl__initiate_device_generic_remove` (`1043,1055,1058,1145,1150`): uninitialized dispose on line `1055 -> 1150` error path (Qubes patch 605, dom0-only).
- Leads produced: none.

## f. Error paths that leave state half-updated
- Audited `libxl__device_generic_add` (`167-317`): checks every xenstore operation and aborts `t` on error when it owns the transaction; returns non-zero `rc` (`316`) when caller owns `t`. (Out-of-chunk callers `libxl_device.c:2036`, `libxl_disk.c:512`, `libxl_usb.c:282` ignore its return value.)
- Audited `libxl__devices_destroy` (`910-917`): if `libxl__xs_directory("/libxl/<domid>/device")` fails with `errno != ENOENT`, `goto out;` at `914` leaves `rc == 0`, reporting success without destroying devices (dom0-only xenstore error).
- Audited `device_backend_callback` (`1214-1221`) + `device_hotplug_done` (`1444-1449`): during `LIBXL__FORCE_AUTO` removal (`libxl_device_*_remove`), timeout escalates `force.flag` to `LIBXL__FORCE_ON` (`1218`); if the second wait also times out (`aodev->rc = ERROR_TIMEDOUT`), `device_hotplug_done` still executes `libxl__device_destroy` (`1445-1446`), removing `fe_path`, `be_path`, and `/libxl` while returning `ERROR_TIMEDOUT` to the caller (e.g., `libvirt`, which keeps the device in live XML while XenStore has removed it). Already verified live in tracker as non-security functional bug (`proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers/`): isolation holds.
- Audited `device_hotplug_child_death_cb` (`1385-1402`) + `device_hotplug` (`1296-1299,1361`): on `REMOVE` hotplug script failure, `aodev->rc` is saved (`1387`), then `device_hotplug` is called with `num_exec++` (`1401`); when `hotplug == 0` (`1296`), `out:` executes `aodev->rc = rc` (`1361`, where `rc == 0`), clobbering the error code (dom0-only).
- Audited `device_qemu_timeout` (`1184,1188`): `XBT_NULL` read/write inside transaction loop can recreate `<be_path>/state` after concurrent deletion.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- No hypercall continuations (userspace `libxenlight`).
- Audited all waits and loops for guest/driver-domain-induced hangs:
  - `libxl__wait_device_connection` (`1017-1020`): bounded by `LIBXL_INIT_TIMEOUT * 1000` (10 s).
  - `libxl__initiate_device_generic_remove` (`1135-1138`) + `device_backend_callback` (`1214-1221`): bounded to at most two `LIBXL_DESTROY_TIMEOUT` (10 s) waits (`FORCE_AUTO` -> `FORCE_ON`).
  - `device_hotplug` (`1278,1345`): driver-domain removal watch bounded by `LIBXL_DESTROY_TIMEOUT` (10 s); hotplug script bounded by `LIBXL_HOTPLUG_TIMEOUT` (40 s).
  - `libxl__wait_for_backend` (`1476-1493`): bounded to `watchdog = 100` iterations of `usleep(100000)` (10 s).
  - Xenstore `EAGAIN` transaction retry loops (`198-305`, `851-881`, `1090-1133`, `1171-1195`): unprivileged guest/driver-domain writes are rate-limited by `xenstored` WRL (`tools/xenstored/domain.c:188-344`), while dom0 is unthrottled.
- Leads produced: none.

## h. `ASSERT()` / `assert()` / `abort()` / `BUG()` paths reachable by a guest
- Audited every `assert()` and `abort()` in lines 1-1497:
  - `libxl__device_generic_add` (`181`): `assert(!fents && !ro_fents)` when `libxl_only` — dom0 caller contract only.
  - `disk_try_backend` (`414`): `abort(); /* notreached */` — unreachable because every `switch` arm returns or jumps to a label returning `0`.
  - `device_hotplug` (`1312`): `assert(args != NULL)` — only after `libxl__get_hotplug_script_info` returns `1` for `backend_domid == my_domid`.
  - `device_hotplug` (`1355`): `assert(libxl__async_exec_inuse(&aodev->aes))` — immediately after `libxl__async_exec_start` returns `0`.
  - `device_hotplug_child_death_cb` (`1406`): `assert(aodev->rc)` — only reached via `goto error` when `rc != 0` and `aodev->rc` was ensured non-zero (`1386-1387`).
  - `device_hotplug_clean` (`1460`): `assert(!libxl__async_exec_inuse(&aodev->aes))` — verified every call path to `device_hotplug_clean` / `device_hotplug_done` either never started `aes`, failed `libxl__async_exec_start`, or entered from `device_hotplug_child_death_cb` after `async_exec` cleared `aes`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Audited all writes to guest-readable xenstore nodes in `libxl__device_generic_add` (`222-271`), `libxl__initiate_device_generic_remove` (`1114,1123`), and `device_qemu_timeout` (`1188`). All written values are NUL-terminated formatted strings from explicit dom0 config fields or static literals (`"0"`, `"5"`, `"6"`). No binary structures or uninitialized stack bytes are written to xenstore or shared rings.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH / stubdom path differences
- Userspace 64-bit dom0 toolstack code; no 32-bit hypercall compat layer.
- Audited domain-type and backend-type branches:
  - `QEMU_BACKEND(aodev->dev)` (`1005,1072`) skips `XenbusStateInitWait` on add and uses `device_qemu_timeout` on remove for paused/dying/shutdown domains (applies to HVM/stubdom or PV QEMU backends).
  - `CONSOLE` devid `0` and `VUART` (ARM-only) get `ro_frontend_perms` on `frontend_path` (`232-236`); Linux stubdomains in Qubes only create `num_console = 1` (`libxl_dm.c:2312-2313`).
  - `libxl__wait_for_backend` (`1473-1497`) is called for PV PCI passthrough (`libxl_pci.c:166,251,282`) and dom0 local disk attach (`libxl_disk.c:1813`), not HVM PCI passthrough.
- Leads produced: none.

## k. XSM / permission checks
- Userspace toolstack (no hypervisor `xsm_*` calls); audited XenStore ACL enforcement instead.
- `libxl__device_generic_add` (`188-196,232-271`):
  - `/libxl/<domid>/device/...` inherits `noperm` (`owner = 0, XS_PERM_NONE`, created in `libxl_create.c:877-879`).
  - `backend_path` gets `backend_perms` (`owner = backend_domid`, `domid = XS_PERM_READ`), preventing frontend tampering with backend nodes.
  - `frontend_path` gets `ro_frontend_perms` (`owner = backend_domid`, `domid = XS_PERM_READ`) for console 0 and vuart, and `frontend_perms` (`owner = domid`, `backend_domid = XS_PERM_READ`) otherwise, with `ro_fents` set to `ro_frontend_perms`.
  - Checked `xenstored` (`do_rm` -> `rm_node` -> `delnode_sub`, `tools/xenstored/core.c:1691-1797`) and `oxenstored` (`path_rm`, `tools/ocaml/xenstored/store.ml:291-298`): removing a guest-owned `frontend_path` deletes its `ro_fents` children too. Under Qubes defaults (`xend_suspend_evtchn_compat == false`), parent `/local/domain/<domid>/device` is `roperm` (`owner = 0`), so the guest cannot recreate `frontend_path` to spoof top-level `ro_fents`. Nested `ro_fents` paths (containing `/`) only exist in `libxl_vdispl.c:75-78` (`<N>/resolution`, `<N>/unique-id`), where `libxl__xs_writev_perms` leaves intermediate `<frontend_path>/<N>` guest-owned; `vdispl` is not used in Qubes OS and those nodes are consumed by the frontend guest itself.
- `device_hotplug` (`1265`): checks `aodev->dev->backend_domid != domid` before invoking `libxl__get_hotplug_script_info`, preventing dom0 from reading `<be_path>/script` or `<be_path>/type` from driver-domain-writable xenstore subtrees.
- `libxl__device_destroy` (`855-876`) + `libxl__xs_path_cleanup` (`libxl_xshelp.c:287-326`): upward empty-directory removal stops at dom0-owned `/local/domain/<domid>` because guests/driver domains cannot delete dom0-owned sibling nodes (`domid`, `vm`, `name`, `control`).
- Leads produced: none.

## l. Chunk XSA history (XSA-57, XSA-175, XSA-178, XSA-258)
- **XSA-57 (`28d386fc4341`)**: Audited `libxl__device_generic_add` (`188-196,222-255`). Primary console (`devid == 0`) and `vuart` keep `ro_frontend_perms` on `frontend_path`; secondary consoles put `tty`/`output`/`type`/`limit`/`name` in `ro_fents`, and `/local/domain/<domid>/device` is `roperm` under default `xend_suspend_evtchn_compat=false` (`libxl_create.c:893-896`). Also checked `531d3bea5e` (2024 error-handling fix for `libxl__device_generic_add`), present in `r44`.
- **XSA-175 (`e3d851340c55`, `811b188add`, `481dddb63b`)**: Audited `libxl__devices_destroy` (`909-954`), `libxl__device_generic_add` (`209-220`), `libxl__backendpath_parse_domid` (`440-453`), and Qubes patch 605 `libxl__live_device_backend_path` (`78-95`). All enumerate/read backend pointers from dom0-only `/libxl/<domid>/device/...`, never from guest-writable frontend paths.
- **XSA-178 (`deffd3cc8a`, `696a1c5e8e`)**: Audited `libxl__device_generic_add` (`296`), `libxl__device_exists` (`107-122`), `libxl__nic_type` (`142-165`), `device_hotplug` (`1265`), and `device_hotplug_child_death_cb` (`1378`). Backend config duplication to `/libxl` and `backend_domid == domid` gating in `device_hotplug` remain intact; dom0 reads only live state/existence from non-dom0 backends.
- **XSA-258 (`d8f65e68a7c1`)**: Audited `libxl__qemu_disk_format_string` (`552-563`). Explicitly maps all formats and returns `NULL` for `EMPTY` and unknown values.
- Leads produced: none.
