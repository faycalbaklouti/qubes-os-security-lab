# Checklist — X44-0217 (`tools/libs/light/libxl_device.c:1-1497`, tree `r44`)

## Scope Note Check (`scope.tsv`)

`scope.tsv` describes `tools/libs/light/libxl_device.c` (class `G`) as: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.

Checked against lines 1-1497:
- **Omitted execution context:** `libxl__live_device_backend_path`, `libxl__initiate_device_generic_remove`, `libxl__device_destroy`, `libxl__wait_device_connection`, `device_backend_callback`, `device_hotplug`, `device_hotplug_child_death_cb`, `device_hotplug_done`, `libxl__parse_backend_path`, and `libxl__nic_type` do not run only in dom0; they also run inside unprivileged Qubes driver domains (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`) under `xendriverdomain.service` (`xl devd`, enabled by default in `qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112`), where `/libxl/<domid>/...` returns `EACCES`.
- **Inaccurate reach details for lines 1-1497:** Lines 1-1497 do not read `device-model/<id>/` or parse QMP replies (`libxl__prepare_ao_device:752` only initializes `aodev->qmp`), and dom0 does not read guest-writable `/local/domain/<id>/device/` nodes for device enumeration (XSA-175 moved enumeration to `/libxl/<id>/device`). In lines 1-1497, dom0 writes/removes guest-owned `<fe_path>` (`libxl__device_generic_add:223-254`, `libxl__device_destroy:861`, `libxl__initiate_device_generic_remove:1098`) and reads/writes/watches driver-domain- and stubdom-owned `<be_path>` (`libxl__wait_device_connection:1017`, `libxl__initiate_device_generic_remove:1101-1138`, `device_qemu_timeout:1184-1188`, `device_hotplug:1275-1280`, `device_destroy_be_watch_cb:1410-1434`, `libxl__wait_for_backend:1481`).

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `libxl__parse_backend_path` (`124-140`): `sscanf` uses `%15[^/]` into `char strkind[16]` (longest `libxl__device_kind` string in `libxl_types_internal.idl:18-40` is `"virtio_disk"`, 11 bytes), validates `rc == 4`, and validates `strkind` via `libxl__device_kind_from_string`. `%d` accepts negative integers into `uint32_t` `backend_domid`/`devid`, but callers read dom0-private `/libxl`, dom0-constructed paths, or `xl devd`'s own backend watch paths.
- Checked `libxl__backendpath_parse_domid` (`440-453`): parses `/local/domain/%u%c` into scalar `domid_sc` and `delim_sc`, requiring `r == 2 && delim_sc == '/'`.
- Checked `device_virtdisk_matches` (`577-623`) and `libxl__device_disk_dev_number` (`625-672`): all callers pass dom0 disk configuration or dom0 API `vdev` strings. Noted dom0-only parser edge cases: `memcmp(virtpath, devtype, tl)` at `586` without prior length check (1-2 byte read past NUL on short strings), bare `"xvd"` returning `*index_r = -1`, `long pl = strtoul(...)` at `617` accepting negative partition strings, and `sscanf("d%ip%i%n")` at `634` accepting negative `disk`/`partition`.
- Checked `encode_disk_name` (`674-680`) and `libxl__devid_to_vdev` (`682-729`): `minor / nr_parts <= UINT_MAX / 16` guarantees non-negative `offset` and recursion depth <= 7 (<= 7 letters written into `ret + 3` of 32-byte `libxl__zalloc` buffer), followed by bounded `snprintf(ptr, ret + 32 - ptr, ...)`.
- Checked `libxl__multidev_prepare_with_aodev` (`787-791`): `used * 2 + 5` with `GCREALLOC_ARRAY` over dom0 device list.
- Checked `libxl__devices_destroy` (`918-954`): `num_kinds` and `num_dev_xsentries` come from dom0-private `/libxl/<domid>/device`.
- Checked `libxl__initiate_device_generic_remove` (`1122`) and `device_qemu_timeout` (`1187`): `atoi(state)` / `atoi(xs_state)` on backend-writable `state` strings is compared only for `!= XenbusStateClosed` (`6`), never used as a size or index.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in lines 1-1497: `frontend_perms`/`ro_frontend_perms`/`backend_perms` (`188-196`), `multidev->array[i]` (`791, 812-817`), `kinds[i]`/`devs[j]` (`918-953`), `args[x]`/`env[x]` (`1313-1330`), and `aes->stdfds[0..2]` (`1346-1348`). None are indexed by guest-controlled values (and this is userspace `libxl`, not hypervisor code).
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / unchecked guest handles
- Userspace `libxl` uses XenStore IPC rather than `copy_from_guest`/`guest_handle_okay`. Checked XenStore check-then-act / TOCTOU reads across all functions in lines 1-1497:
  - `device_qemu_timeout` (`1171-1195`): starts XenStore transaction `t` (`1172`) and commits it (`1192`), but passes `XBT_NULL` instead of `t` to both `libxl__xs_read_checked` (`1184`) and `libxl__xs_write_checked` (`1188`), creating a non-atomic TOCTOU window against concurrent stubdom/driver-domain backend removal.
  - `libxl__initiate_device_generic_remove` (`1090-1133`) and `libxl__device_destroy` (`851-881`): perform reads and writes inside transaction `t` (atomic, but see class (g) for unbounded `EAGAIN` retries).
  - `libxl__device_exists` (`107-122`): uses caller transaction `t` on dom0-private `/libxl`.
- Leads produced: `X44-0217R-04`.

### (d) Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked `libxl__live_device_backend_path` (`78-95`) and `libxl__initiate_device_generic_remove` (`1034-1154`) in driver domains (`xl devd`, `remove_device:1739` -> `libxl__initiate_device_generic_remove`): `EACCES` on dom0-only `/libxl` makes `libxl__live_device_backend_path` return `NULL`; unchecked `be_path` produces `state_path = "(null)/state"`, causing `EINVAL` at `1101` and synchronous `goto out;` -> `device_hotplug_done` -> `device_complete` -> `libxl__nested_ao_free(ao)` (`1553`) before `remove_device` returns, leading to heap use-after-free of `nested_ao->gc` at `remove_device:1753` and `backend_watch_callback:1836`.
- Checked `libxl__initiate_device_generic_remove` (`1090-1133`) and `libxl__device_destroy` (`851-881`): execute unbounded synchronous `EAGAIN` XenStore transaction retry loops while holding libxl `CTX_LOCK` against nodes owned by running driver domains, stubdoms, or unpaused guests.
- Checked async callback teardown in `device_qemu_timeout` (`1156-1204`), `device_backend_callback` (`1206-1238`), `device_backend_cleanup` (`1240-1244`), `device_hotplug` (`1246-1364`), `device_hotplug_child_death_cb` (`1366-1408`), `device_destroy_be_watch_cb` (`1410-1434`), `device_hotplug_done` (`1436-1453`), and `device_hotplug_clean` (`1455-1461`): `backend_ds`, `timeout`, and `xswait` handles are initialized in `libxl__prepare_ao_device` (`733-753`) and cancelled before completion callbacks, avoiding double-completion UAF under `CTX_LOCK`.
- Leads produced: `X44-0217R-01`, `X44-0217R-03`.

### (e) Reference counts, resource leaks, and underflows on every error path
- No Xen hypervisor refcounts in this file. Checked local resources (`xs_transaction_t t`, `nullfd`, `libxl_dominfo info`, `ao->gc` heap allocations, `libxl__ev_*` handles):
  - `libxl__initiate_device_generic_remove` (`1043, 1053-1058, 1150`): `if (rc) goto out;` at `1055` runs before `libxl_dominfo_init(&info)` at `1058`, so `out:` (`1150`) invokes `libxl_dominfo_dispose(&info)` -> `free(info.ssid_label)` on an uninitialized stack pointer.
  - `libxl__initiate_device_generic_remove` (`1090-1133`) and `libxl__device_destroy` (`851-881`): every `EAGAIN` retry allocates strings onto `ao->gc` (`STATE_AO_GC`) without freeing until the entire `ao` finishes, allowing monotonic memory growth under sustained transaction conflicts.
  - `libxl__device_generic_add` (`167-317`): aborts local transaction `t` at `314-315` when `create_transaction` is set; leaves caller transaction intact otherwise.
  - `device_hotplug` (`1333-1363`): closes `nullfd` on both success (`1354`) and error (`1360`).
- Leads produced: `X44-0217R-02`, `X44-0217R-03`.

### (f) Error paths that leave state half-updated
- `libxl__live_device_backend_path` (`78-95`) and `libxl__initiate_device_generic_remove` (`1039-1056`): `libxl__live_device_backend_path` returns `NULL` on non-ENOENT errors (`EACCES` in driver domains, XenStore error in dom0), and `libxl__initiate_device_generic_remove` never checks `be_path == NULL`. With `backend_domid == 0`, line `1053` passes `NULL` to `sscanf` (`libxl__backendpath_parse_domid:446`); in driver domains (`backend_domid != 0`), line `1101` fails on `"(null)/state"`, aborting removal without running hotplug removal scripts or `libxl__device_destroy`.
- `libxl__initiate_device_generic_remove` (`1055` -> `1150`): disposes uninitialized `libxl_dominfo info` on parse failure.
- `device_qemu_timeout` (`1171-1195`): non-atomic `XBT_NULL` write at `1188` can recreate a removed stubdom/driver-domain `<be_path>/state` node as dom0-owned.
- Noted two minor dom0-only error-propagation quirks (no guest trigger): `libxl__devices_destroy` (`911-915`) jumps to `out:` with `rc == 0` when `libxl__xs_directory` fails with `errno != ENOENT`; `device_hotplug` (`1361`) sets `aodev->rc = rc` unconditionally, clobbering a prior non-zero `aodev->rc` recorded by `device_hotplug_child_death_cb` (`1387`) if a subsequent `REMOVE` iteration returns `hotplug == 0`.
- Leads produced: `X44-0217R-01`, `X44-0217R-02`, `X44-0217R-04`.

### (g) Hypercall continuations, preemption, and unbounded work without preemption
- No hypercalls in this file. Checked all loops and wait paths:
  - `libxl__initiate_device_generic_remove` (`1090-1133`) and `libxl__device_destroy` (`851-881`): unbounded synchronous `for (;;)` XenStore transaction retry loops on `EAGAIN` touching untrusted backend-owned (`be_path`) and guest-owned (`fe_path`) nodes under `CTX_LOCK` with no retry cap, backoff, or timeout. (`libxl__device_generic_add:198-310` has the same `goto retry_transaction` pattern when `t == XBT_NULL`.)
  - `libxl__wait_for_backend` (`1473-1497`): bounded by `watchdog = 100` with `usleep(100000)` (10 s max).
  - `libxl__wait_device_connection` (`1017-1020`), `libxl__initiate_device_generic_remove` (`1135-1138`), `device_hotplug` (`1278, 1345`): bounded async timeouts (`LIBXL_INIT_TIMEOUT`, `LIBXL_DESTROY_TIMEOUT`, `LIBXL_HOTPLUG_TIMEOUT`).
  - `device_hotplug_child_death_cb` (`1400-1401`) -> `device_hotplug`: bounded by `num_exec` checks in `libxl__get_hotplug_script_info` (at most 1 exec for disk, 2 for nic).
- Leads produced: `X44-0217R-03`.

### (h) `ASSERT()`-only checks and guest-reachable `BUG()`/`abort()`/`assert()` paths
- Audited every `assert()` and `abort()` in lines 1-1497:
  - `libxl__device_generic_add:181`: `assert(!fents && !ro_fents)` — invariant on dom0 caller arguments when `libxl_only` is true.
  - `disk_try_backend:414`: `abort()` — unreachable after `default: return 0;` at `409-411`.
  - `device_hotplug:1312`: `assert(args != NULL)` — only when `libxl__get_hotplug_script_info` returned `1` (local backend only).
  - `device_hotplug:1355`: `assert(libxl__async_exec_inuse(&aodev->aes))` — directly after `libxl__async_exec_start(aes)` returned `0`.
  - `device_hotplug_child_death_cb:1406`: `assert(aodev->rc)` — only reached after `if (rc) { if (!aodev->rc) aodev->rc = rc; ... goto error; }`.
  - `device_hotplug_clean:1460`: `assert(!libxl__async_exec_inuse(&aodev->aes))` — only called when `aes` is idle or inside `device_hotplug_child_death_cb`.
- Leads produced: none.

### (i) Uninitialised data copied to a guest
- Checked all XenStore writes in lines 1-1497 (`libxl__device_generic_add:213-296`, `libxl__initiate_device_generic_remove:1114-1123`, `device_qemu_timeout:1188`): all values written to guest- or backend-readable paths are NUL-terminated formatted strings (`GCSPRINTF`, `"0"`, `"5"`, `"6"`, `frontend_path`, `backend_path`, `fents`/`ro_fents`/`bents`), with no raw struct padding exposed.
- Leads produced: none.

### (j) 32-bit compat translation; PV, HVM, and PVH path differences; other vCPU state
- 64-bit userspace toolstack library; no 32-bit hypercall compat layer or direct vCPU state manipulation.
- Checked HVM vs PV/PVH differences: `QEMU_BACKEND(aodev->dev)` branches in `libxl__wait_device_connection` (`1005-1015`) and `libxl__initiate_device_generic_remove` (`1072-1087`) apply to HVM guests with QEMU backends (Linux stubdoms by default in Qubes), dispatching `device_qemu_timeout` when `info.paused || info.dying || info.shutdown`.
- Leads produced: `X44-0217R-04`.

### (k) XSM / privilege checks and XenStore ACL boundaries for stub domains and driver domains
- Checked XenStore ACL setup in `libxl__device_generic_add` (`188-196, 232-241, 263-265`): `frontend_perms` gives `device->domid` ownership and `backend_domid` read-only; `ro_frontend_perms` and `backend_perms` give `backend_domid` ownership and `device->domid` read-only; `/libxl/<domid>/device` inherits dom0-only `noperm` (`libxl_create.c:877-879`).
- Checked `device_hotplug` (`1260-1288`): verifies `aodev->dev->backend_domid != domid` before running local hotplug scripts, preventing dom0 from reading script/env strings from a driver-domain-owned backend tree.
- Checked `libxl__live_device_backend_path` (`78-95`): reads dom0-only `/libxl/<domid>/device/<kind>/<devid>/backend` without checking `my_domid == LIBXL_TOOLSTACK_DOMID` or handling `EACCES`, failing in every unprivileged driver domain (`xl devd`).
- Leads produced: `X44-0217R-01`.

### (l) Chunk's own XSA history (`XSA-57`, `XSA-175`, `XSA-178`, `XSA-258`)
- **`XSA-57` (`28d386fc4341`):** Checked `libxl__device_generic_add` (`227-255`): console 0 and vuart frontend dirs still get `ro_frontend_perms`, and `ro_fents` is written via `libxl__xs_writev_perms(..., ro_frontend_perms, ...)`. (Intermediate directory permission handling in `libxl__xs_writev_perms` resides in `libxl_xshelp.c`, outside this chunk.)
- **`XSA-175` (`e3d851340c55`):** Checked `libxl__devices_destroy` (`909-954`): enumerates devices and reads `backend` exclusively from dom0-private `/libxl/<domid>/device`, never from guest-writable `/local/domain/<domid>/device`.
- **`XSA-178` (`deffd3cc8add`):** Checked `libxl__device_generic_add` (`209-220, 296`) and `libxl__device_exists` (`107-122`): backend metadata is duplicated into dom0-private `/libxl`, and existence checks query `/libxl`. However, Qubes patch 605 (`libxl__live_device_backend_path:78-95`, called at `1039`) relies on reading `/libxl/.../backend` even when invoked from driver domains (`xl devd`), where `/libxl` is intentionally unreadable (`EACCES`), introducing `X44-0217R-01` and `X44-0217R-02`.
- **`XSA-258` (`d8f65e68a7c1`):** Checked `libxl__qemu_disk_format_string` (`552-563`): maps every supported `libxl_disk_format` explicitly to its QEMU format string and returns `NULL` for `EMPTY` or unknown formats.
- Leads produced: `X44-0217R-01`, `X44-0217R-02`.
