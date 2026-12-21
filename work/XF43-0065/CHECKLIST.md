# Bug-Class Checklist — X43-0065 (`tools/libs/light/libxl_device.c:1-1490`, tree `r43`)

Scope-note check against `scope.tsv`: `libxl_device.c:1-1490` makes no QMP calls (only initializes `aodev->qmp` at line 752) and does not read guest-writable `/local/domain/<id>/` nodes (device lookups and enumeration use dom0-only `/libxl/<domid>/...` at lines 84, 114, 909-930). It reads/watches stubdom `device-model/<id>/state` only in `libxl__wait_for_device_model_deprecated` (1473-1490, gated on `QEMU_XEN_TRADITIONAL` and unused under Qubes defaults). Driver-domain and stubdom backend nodes (`/local/domain/<backend_domid>/backend/...`) are read/watched in `libxl__wait_device_connection` (1017), `libxl__initiate_device_generic_remove` (1101, 1135), `device_qemu_timeout` (1184), and `device_hotplug` / `device_destroy_be_watch_cb` (1277, 1410).

## a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked `libxl__parse_backend_path` (124-140): `strkind[16]` bounded by `%15[^/]` (longest `libxl__device_kind` string is `"virtio_disk"`, 11 bytes); `%d` parses into `uint32_t backend_domid` without trailing-text check, on dom0 `/libxl` or self-owned backend paths.
- Checked `libxl__backendpath_parse_domid` (440-453): checks `sscanf` `r == 2 && delim_sc == '/'` on dom0 `/libxl` paths.
- Checked `device_virtdisk_matches` (577-623) and `libxl__device_disk_dev_number` (625-672): dom0-supplied `virtpath` only; contains previously tracked dom0-only parser defects (`memcmp` OOB read at 586, `*index_r == -1` left-shift UB at 643/669, signed `long pl` from `strtoul` at 617, negative `d%ip%i` at 634; tracked in `EXP-U29-03`).
- Checked `encode_disk_name` (674-680) and `libxl__devid_to_vdev` (682-729): unsigned `minor`, `offset <= 0xefffff`, 32-byte `libxl__zalloc`, bounded `snprintf(ptr, ret + 32 - ptr, ...)`.
- Checked `libxl__multidev_prepare_with_aodev` (779-792): `used * 2 + 5` realloc growth on dom0 device arrays.
- Leads: none.

## b. Guest-controlled array indices without speculation barriers (`array_index_nospec` / `evaluate_nospec`)
- Userspace dom0/driver-domain library (`libxenlight`); no guest-indexed arrays in lines 1-1490 (`multidev->array[i]` at 812-818, `kinds[i]`/`devs[j]` at 918-934 come from dom0 `/libxl` or internal config).
- Leads: none.

## c. Guest memory double fetch / TOCTOU / guest handle copies
- Userspace `libxenlight` performs no hypervisor `copy_from_guest` / `copy_to_guest` calls.
- Checked XenStore read-modify-write sequences for TOCTOU:
  - `libxl__device_generic_add` (198-310) and `libxl__initiate_device_generic_remove` (1090-1133) execute reads and writes inside transaction `t`.
  - `device_qemu_timeout` (1171-1195) starts and commits transaction `t` (1172, 1192) but passes `XBT_NULL` to `libxl__xs_read_checked` (1184) and `libxl__xs_write_checked` (1188), leaving a TOCTOU race against concurrent backend removal by a QEMU stubdom or driver domain.
- Leads: `X43-0065-03`.

## d. Locking, races with domain teardown, and use-after-free
- Checked async state machine and callback chains across `libxl__multidev_*` (757-829), `libxl__wait_device_connection` (998-1032), `libxl__initiate_device_generic_remove` (1034-1154), `device_qemu_timeout` (1156-1204), `device_backend_callback` (1206-1238), `device_hotplug` (1246-1364), `device_hotplug_child_death_cb` (1366-1408), `device_destroy_be_watch_cb` (1410-1434), `device_hotplug_done` (1436-1453), and `device_hotplug_clean` (1455-1461).
- Checked interaction between `libxl__live_device_backend_path` (78-95), `libxl__initiate_device_generic_remove` (1039-1112), and driver-domain `remove_device` (1758): in a driver domain (`xl devd`), `libxl__live_device_backend_path` fails with `EACCES` on `/libxl/...`, returns `NULL`, formats `"(null)/state"`, and unconditionally takes the synchronous `if (!state) goto out;` path (1109-1112) -> `device_hotplug_done` -> `device_complete` -> `libxl__nested_ao_free(ao)` while `remove_device` (1771-1772) and `backend_watch_callback` (1855) still use `nested_ao->gc` (cross-chunk interaction with `X44-0218-02`).
- Checked XenStore transaction retry loops (`libxl__device_generic_add` 198-310, `libxl__device_destroy` 851-881, `libxl__initiate_device_generic_remove` 1090-1133) that allocate on `gc` per `EAGAIN`: infinite conflict starvation by unprivileged domains is rate-limited by C `xenstored` WRL (`tools/xenstored/domain.c:322-382`) and `oxenstored` conflict credit.
- Leads: `X43-0065-01`.

## e. Reference counts and resource lifecycle
- No hypervisor page, domain, or grant reference counts in `libxl_device.c:1-1490`.
- Checked `multidev` active tracking (`libxl__multidev_begin` 757-777, `libxl__multidev_prepare_with_aodev` 779-792, `libxl__multidev_one_callback` 804-822, `libxl__multidev_prepared` 824-829): balanced sentinel and entry active flags.
- Checked `nullfd` in `device_hotplug` (1333-1360): closed on both success (1354) and `out:` error path (1360).
- Checked `libxl_dominfo info` lifecycle in `libxl__initiate_device_generic_remove` (1043-1058, 1145, 1150): `if (rc) goto out;` at line 1055 runs before `libxl_dominfo_init(&info)` at line 1058, reaching `libxl_dominfo_dispose(&info)` (`free(info.ssid_label)`) on uninitialized stack memory.
- Leads: `X43-0065-02`.

## f. Error paths leaving state half-updated
- Checked `libxl__device_generic_add` (167-317): aborts self-created transaction on every `goto out;` (313-316).
- Checked `libxl__live_device_backend_path` (78-95) and `libxl__initiate_device_generic_remove` (1034-1154): `be_path == NULL` on `EACCES` or read failure is unchecked (1039-1056), causing driver-domain `xl devd` to skip `device_hotplug()` teardown scripts and dom0 to dereference `NULL` in `libxl__backendpath_parse_domid` (1053); parse failure at 1055 jumps to `out:` before `libxl_dominfo_init(&info)` (1058).
- Checked `libxl__devices_destroy` (911-915): non-`ENOENT` directory read error on `/libxl/<domid>/device` jumps to `out:` with `rc == 0` (dom0-only silent error).
- Checked `device_backend_callback` (1214-1237), `device_destroy_be_watch_cb` (1410-1434), and `device_hotplug_done` (1436-1453): `FORCE_AUTO` timeout escalates to `FORCE_ON` and wipes XenStore while returning `ERROR_TIMEDOUT` (already tracked in `EXP-U29-02`); `device_destroy_be_watch_cb` timeout does not escalate `FORCE_AUTO` (also observed in `EXP-U29-02`).
- Checked `device_hotplug_child_death_cb` (1385-1401) and `device_hotplug` (1361): on remove, `aodev->rc` saved from a failed hotplug script is overwritten with `0` when the subsequent `device_hotplug` call sees `hotplug == 0`.
- Leads: `X43-0065-01`, `X43-0065-02`.

## g. Hypercall continuations, preemption, and unbounded work
- No hypercall continuations in userspace `libxl`.
- Checked all waits and loops: `libxl__wait_device_connection` uses `LIBXL_INIT_TIMEOUT` (10s), `libxl__initiate_device_generic_remove` and `device_hotplug` use `LIBXL_DESTROY_TIMEOUT` (10s), `device_qemu_timeout` uses `LIBXL_QEMU_BODGE_TIMEOUT` (2s), hotplug child exec uses `LIBXL_HOTPLUG_TIMEOUT` (40s).
- `device_backend_callback` -> `libxl__initiate_device_generic_remove` retry (1214-1220) transitions `FORCE_AUTO` -> `FORCE_ON` once; `device_hotplug` <-> `device_hotplug_child_death_cb` loop bounded by `num_exec` (`<= 2`).
- XenStore `EAGAIN` retry loops (198-310, 851-881, 1090-1133) bounded against unprivileged starvation by `xenstored` WRL.
- Leads: none.

## h. Assertions (`assert`), `BUG`/`BUG_ON`, and crash paths
- Release tools build compiles without `-DNDEBUG`, so `assert()` calls remain active.
- Checked all five `assert()` statements in lines 1-1490: line 181 (`!fents && !ro_fents` when `libxl_only`), line 1312 (`args != NULL` when `hotplug == 1`), line 1355 (`libxl__async_exec_inuse` after start), line 1406 (`aodev->rc` inside `if (rc)`), line 1460 (`!libxl__async_exec_inuse`, reachable only via `libxl_aoutils.c:libxl__async_exec_start` failure already tracked as `X44-0213-02`).
- Non-assert crash paths: `sscanf(NULL, ...)` via `libxl__backendpath_parse_domid` at line 1053 when `be_path == NULL`, and `free()` of uninitialized `info.ssid_label` via line 1055 -> 1150.
- Leads: `X43-0065-01`, `X43-0065-02`.

## i. Uninitialized data copied to a guest
- Checked all XenStore writes in `libxl__device_generic_add` (212-298), `libxl__initiate_device_generic_remove` (1114-1128), and `device_qemu_timeout` (1188): only explicit strings or formatted integers are written; no raw structs or uninitialized padding bytes.
- Leads: none.

## j. 32-bit compat, PV/HVM/PVH path differences, and multi-vCPU state
- Userspace 64-bit `libxl`; no 32-bit hypercall compat or vCPU state handling.
- Checked HVM vs PVH paths: `QEMU_BACKEND` (`QDISK`/`VFB`/`VKBD`/`QUSB`/`9PFS`) triggers `device_qemu_timeout` (1072-1086, 1156-1204) for paused/dying/shutdown domains (primarily HVM + stubdom devices); PVH AppVMs use PV backends (`VBD`/`VIF`/`VUSB`). `libxl__wait_for_device_model_deprecated` (1473-1490) applies only to `QEMU_XEN_TRADITIONAL` (unused under Qubes defaults and removed in `r44`).
- Leads: `X43-0065-03`.

## k. XSM and privilege boundaries
- Userspace `libxl` performs no `xsm_*` calls; XenStore ACLs enforce isolation.
- Checked `frontend_perms`, `ro_frontend_perms`, `backend_perms` in `libxl__device_generic_add` (188-196, 232-270) and `/libxl` `noperm` (`libxl_create.c:878-901`): guest owns `frontend_path` (except console 0 and vuart which use `ro_frontend_perms`), backend owns `backend_path` and `ro_fents`, dom0 owns `/libxl` and `/local/domain/<domid>/device`.
- Checked `device_hotplug` (1260-1288): gates hotplug script execution (and `libxl__nic_type` at 142-165) on `aodev->dev->backend_domid == domid`, preventing dom0 from running scripts or trusting backend nodes of driver domains.
- Leads: none.

## l. Chunk XSA history (`XSA-57`, `XSA-175`, `XSA-178`, `XSA-258`)
- `XSA-57` (`28d386fc4341`): checked `ro_frontend_perms` on console 0 / vuart and `ro_fents` in `libxl__device_generic_add` (193-196, 232-254) and `console_domid == 0` under Qubes defaults (`libxl_dom.c:368`); fix intact.
- `XSA-175` (`e3d851340c55`): checked `libxl__devices_destroy` (909-934) enumerates `/libxl/<domid>/device` and reads `/libxl/.../backend` rather than guest-writable frontend nodes; fix intact.
- `XSA-178` (`deffd3cc8add`): checked `libxl__device_generic_add` (212-219, 296-297) duplicates `bents` into `/libxl`, and `libxl__device_exists` (114) / `libxl__live_device_backend_path` (84) read `/libxl`; reading `/libxl` unconditionally inside driver domains causes `EACCES` -> `NULL` in `libxl__live_device_backend_path`.
- `XSA-258` (`d8f65e68a7c1`): checked `libxl__qemu_disk_format_string` (552-563) explicitly maps all supported formats and returns `NULL` for `EMPTY`/unknown; fix intact.
- Leads: `X43-0065-01`.
