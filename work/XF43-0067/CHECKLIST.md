# Bug-Class Checklist — Chunk X43-0067

Chunk: `X43-0067` | Tree: `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9, Qubes patch `1002`) | File: `tools/libs/light/libxl_disk.c:1-1495` (24 functions)

## Scope Note Audit (`scope.tsv`)

`scope.tsv` lists `tools/libs/light/libxl_disk.c` as class `G` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.

Checked against `r43/tools/libs/light/libxl_disk.c:1-1495`:
- Guest `/local/domain/<id>/` tree: `libxl_evenable_disk_eject` (`103-117`) and `disk_eject_xswatch_callback` (`30-68`) read `/local/domain/<domid>/device/vbd/<devid>/{eject,backend,dev}` (owned by guest or stubdom), and `libxl_device_disk_getinfo` (`815-820`) reads guest-writable `<fe_path>/{state,event-channel,ring-ref}`. Under Qubes 4.3 defaults, neither `virtxend` nor `qubesd` calls `libxl_evenable_disk_eject`.
- Stub domain `device-model/<id>/` tree: inaccurate for `r43` lines `1-1495`. Nothing in this chunk reads `/local/domain/<dm>/device-model/<id>/` (for stubdom HVM, `libxl_evenable_disk_eject` reads the stubdom's `device/vbd/<devid>/` frontend tree).
- Driver-domain backend tree: `libxl__device_disk_find_local_path` (`1381-1384`) reads `<be_path>/physical-device-path` if the `backend_domname != NULL` guard at line `1335` is bypassed via `backend_domid != 0` with `backend_domname == NULL`; `local_device_attach_cb` (`1479`) polls `<be_path>/state` via `libxl__wait_for_backend` during dom0 bootloader local attach.
- QMP replies: `cdrom_insert_qmp_connected` (`978`), `cdrom_insert_ejected` (`1006`), `cdrom_insert_addfd_cb` (`1124`), and `cdrom_insert_inserted` (`1177`) receive QMP replies, but `libxl_cdrom_insert` (`890, 896`) rejects PVH and stubdom domains in `r43`, restricting QMP here to non-stubdom HVM domains (dom0 QEMU).

---

## Class-by-Class Audit

### a. Sizes, counts, and indices from a guest
- Checked `disk_eject_xswatch_callback` (`27, 55-68`): fixed 6-byte stack buffer `backend_type[BACKEND_STRING_SIZE+1]` populated by unchecked `sscanf(backend, "/local/domain/%d/backend/%5[a-z]/%*d/%*d", &disk->backend_domid, backend_type)`; `%5[a-z]` stops before digits so `"vbd3"` truncates to `"vbd"`, and failed `sscanf` leaves `backend_type` uninitialized and `backend_domid` unscanned or attacker-chosen.
- Checked `libxl_evenable_disk_eject` (`101`): `devid = libxl__device_disk_dev_number(vdev, NULL, NULL)` is not checked for `< 0`.
- Checked `libxl__device_from_disk` (`247-252`): validates `devid == -1` and `disk->backend` switch default; caller-supplied `disk->vdev`.
- Checked `libxl__disk_from_xenstore` (`599, 662, 670, 678, 694`): `atoi`/`strtoul` read exclusively from dom0-only `/libxl/<domid>/device/<kind>/<devid>`.
- Checked `libxl_device_disk_getinfo` (`815-820`): guest-writable `fe_path/{state,event-channel,ring-ref}` parsed via `strtoul(val, NULL, 10)` into diagnostic `int` fields (no out-of-bounds access or buffer write).
- Checked `libxl_cdrom_insert` (`909-922`): loop `for (i = 0; i < num; i++)` bounded by `num` returned from dom0 `/libxl` list (`libxl__device_list`).
- Checked `cdrom_insert_addfd_cb` (`1144-1171`): `fdset` extracted from QMP `JSON_INTEGER` and formatted via `%d` into `"/dev/fdset/%d"`.
- Checked `libxl__alloc_vdev` (`1300-1321`): loop increments `disk` until `libxl__device_disk_dev_number("d%dp0")` returns `-1` at `disk == (1<<20)`.
- Leads produced: `X43-0067-01`, `X43-0067-02`.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Userspace dom0 library (`libxenlight`); hypervisor Spectre-v1 `array_index_nospec()` / `evaluate_nospec()` helpers are not used in `tools/libs/light/`.
- Checked all array indexing in `libxl_disk.c:1-1495`: `disks[i]` in `libxl_cdrom_insert` (`911, 914`) is bounded by `num` from dom0 `/libxl`. No guest-controlled array index exists in the chunk (`backend_type` is accessed only via `sscanf`/`strcmp`).
- Leads produced: none.

### c. Guest memory double-fetch / trusting guest-writable state without private copy
- Userspace libxl does not map guest RAM (`copy_from_guest` / `guest_handle_okay` do not apply); checked XenStore trust boundaries and multi-read consistency instead.
- Checked `libxl_evenable_disk_eject` (`103-117`) and `disk_eject_xswatch_callback` (`30-68`): `libxl_path` is constructed via `libxl__domain_device_frontend_path()` (`/local/domain/<domid>/device/vbd/<devid>`, owned by guest or stubdom) instead of `libxl__domain_device_libxl_path()` (`/libxl/...`). Both `dev` (`113-117`) and `backend` (`44-58`) are read directly from guest/stubdom-writable XenStore nodes without validation.
- Checked `libxl__device_disk_find_local_path` (`1335, 1365-1395`): checks only `disk->backend_domname != NULL` instead of `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, allowing a driver-domain disk configured by numeric `backend_domid` to read unsanitized driver-domain-owned `<be_path>/physical-device-path` (`1384`) or resolve driver-domain `pdev_path` on dom0 (`1346, 1356`).
- Checked `device_disk_add` (`348-520`), `libxl__disk_from_xenstore` (`555-713`), `libxl__device_disk_get_path` (`732-746`), `libxl_vdev_to_device_disk` (`773-778`), `libxl_device_disk_getinfo` (`803-823`), `cdrom_insert_ejected` (`1046-1070`), `cdrom_insert_inserted` (`1230-1257`), and `libxl__alloc_vdev` (`1311-1319`): authoritative paths are read from dom0-only `/libxl/...` (and transactional checks re-verify `/libxl/.../frontend` before writes in `cdrom_insert_ejected` / `cdrom_insert_inserted`).
- Leads produced: `X43-0067-01`, `X43-0067-05`.

### d. Locking, RCU, races with teardown, and use-after-free
- Checked `CTX_LOCK` / `CTX_UNLOCK` in `libxl_evenable_disk_eject` (`85, 124, 131`) and `libxl__evdisable_disk_eject` (`137, 148`): `CTX->lock` is initialized with `PTHREAD_MUTEX_RECURSIVE` (`libxl_internal.c:365`), so nested locking from `libxl_evenable_disk_eject:130` -> `libxl__evdisable_disk_eject:137` does not deadlock, and xswatch callbacks execute under `CTX_LOCK`.
- Checked `libxl_evenable_disk_eject` (`90-94, 128-130`) and `libxl__evdisable_disk_eject` (`141-142`): `memset(evg, 0, sizeof(*evg))` leaves `evg->watch.slotnum == 0` instead of calling `libxl__ev_xswatch_init(&evg->watch)` (`slotnum = -1`). On any error before `libxl__ev_xswatch_register` succeeds, `libxl__evdisable_disk_eject` treats slot 0 as registered (`0 >= 0`) and invokes `libxl__ev_xswatch_deregister`, dereferencing `w->path == NULL` in `xs_unwatch()` (`tools/libs/store/xs.c:1185`) and putting `CTX->watch_slots[0]` onto `CTX->watch_freeslots` while decrementing `CTX->nwatches`.
- Checked `device_disk_add` (`332, 530`), `cdrom_insert_ejected` (`1035, 1115`), and `cdrom_insert_inserted` (`1205, 1264`): domain userdata flock (`libxl__lock_domain_userdata`) is acquired and unlocked synchronously within each callback before returning to the event loop; `qmp_lock` is held across the async `cdrom_insert` state machine and unlocked in `cdrom_insert_done` (`1287`).
- Checked `cdrom_insert_timout` (`1268-1276`) vs QMP callbacks: all run serialized on `egc` under `CTX_LOCK`; `cdrom_insert_done` deregisters `cis->time` (`1284`) and disposes `cis->qmp` (`1285`), preventing double completion or UAF.
- Checked `libxl__ev_qmp_dispose` (`libxl_qmp.c:1917-1927`) vs `cdrom_insert_done` (`1285-1286`): `libxl__ev_qmp_init` does not overwrite `payload_fd`, so `if (cis->qmp.payload_fd >= 0) close(cis->qmp.payload_fd)` closes the fd exactly once on timeout/error without double-close.
- Leads produced: `X43-0067-04`.

### e. Reference counts and resource leaks on error paths
- Checked `disk_eject_xswatch_callback` (`41-53`): `NEW_EVENT(egc, DISK_EJECT, ...)` allocates `ev` via `libxl__zalloc(NOGC, sizeof(*ev))` before reading `evg->be_ptr_path`. On `rc != 0` (`45-49`) or `!backend` (`50-53`), the function returns without calling `libxl_event_free(CTX, ev)`, leaking heap memory on every guest/stubdom `"eject"` write while `<fe>/backend` is absent.
- Checked `libxl__disk_from_xenstore` (`593-599`): `tmp = xs_read(..., "%s/colo-port", &len)` is converted with `atoi(tmp)` and never freed (dom0-only path, COLO only).
- Checked `libxl_vdev_to_device_disk` (`768-776`): early returns at lines `769` and `775` omit `GC_FREE` (dom0-only path).
- Checked `libxl_device_disk_getinfo` (`828-830`): `out:` error path frees `diskinfo->backend` without nulling it and omits `GC_FREE` (dom0-only `/libxl` path).
- Checked `libxl__device_disk_local_initiate_attach` (`1435-1443`): `disk->pdev_path` is duplicated onto `gc` at line `1436`; if `libxl__device_disk_setdefault` hits the empty PHY CDROM branch (`211-235`), line `223` calls `free(disk->pdev_path)` on a `gc`-tracked pointer (dom0-only config path; bootloaders do not boot from empty CDROMs).
- Checked `cdrom_insert_*` (`861-1290`): `disks`, `d_config`, `cis->disk_saved`, `payload_fd`, `time`, `qmp`, and `qmp_lock` are all cleaned up in `out:` / `cdrom_insert_done`.
- Leads produced: `X43-0067-03`.

### f. Error paths leaving state half-updated
- Checked `libxl_evenable_disk_eject` (`90-94, 128-130`): missing `libxl__ev_xswatch_init(&evg->watch)` leaves `evg` half-initialized (`slotnum == 0`, `path == NULL`) when error cleanup calls `libxl__evdisable_disk_eject`.
- Checked `device_disk_add` (`512-519`): return value of `libxl__device_generic_add(gc, t, device, ...)` is not checked before calling `libxl__xs_transaction_commit(gc, &t)`, which can commit a partial XenStore device on a mid-transaction write failure (dom0-only error trigger).
- Checked `cdrom_insert_ejected` (`1061-1068`) vs `cdrom_insert_inserted` (`1243-1256`): XenStore `type`/`params` are updated after eject and before QMP `add-fd`/`blockdev-change-medium`; on QMP failure XenStore reflects the intermediate state while JSON `d_config` is unchanged (dom0-only / non-stubdom HVM).
- Checked `libxl__device_disk_local_initiate_attach` (`1453-1458`): on `setdefault` failure (`1443`), `out:` calls both `libxl__device_disk_local_initiate_detach(egc, dls)` (`1456`, with `disk->vdev == NULL`) and `dls->callback(egc, dls, rc)` (`1457`); only reachable on dom0-supplied invalid bootloader disk config.
- Leads produced: `X43-0067-04`.

### g. Hypercall continuations, preemption, and unbounded work
- Userspace libxl (no hypercall continuations); checked all loops and watch-triggered callbacks for guest-triggerable unbounded work or memory growth.
- Checked `disk_eject_xswatch_callback` (`21-79`): invoked on every guest/stubdom write of `"eject"` to `<fe>/eject` with no rate limit; combined with missing `<fe>/backend`, leaks `NOGC` memory per write (`X43-0067-03`).
- Checked `device_disk_add` (`348-520`): unbounded `for (;;)` XenStore transaction retry loop allocating `front`/`back`/`device` on `ao->gc` and calling `libxl__set_domain_configuration` inside the loop (`508`). Checked `libxl_create.c:915-927`: `/local/domain/<domid>/device` is `roperm` under default `xend_suspend_evtchn_compat=false`, so a guest cannot create/modify a newly attached `<devid>` directory during `device_disk_add` to induce `EAGAIN`.
- Checked `cdrom_insert_ejected` (`1046-1070`) and `cdrom_insert_inserted` (`1230-1257`): `for (;;)` transaction retry writes `be_path` and `libxl_path`; gated to non-stubdom HVM (`896`) where QMP CDROM backend is dom0.
- Checked `libxl__alloc_vdev` (`1306-1321`): bounded by `disk < (1<<20)` on dom0-only `/libxl/0/...`.
- Checked `local_device_attach_cb` (`1479`): `libxl__wait_for_backend` (`libxl_device.c:1492-1516`) uses a bounded watchdog (`100 * 100ms = 10s`), preventing an infinite hang even if a driver domain stalls backend state.
- Leads produced: `X43-0067-03`.

### h. `ASSERT()`-only checks and guest-reachable `BUG()` / `abort()` / crash paths
- Checked every `assert()` in `libxl_disk.c:1-1495`: lines `353`, `395`, `403`, `415`, `434`, `1089`, `1418`, `1454`, `1491`. All check internal toolstack invariants not directly controllable by a guest.
- Checked guest-reachable crash / `SIGSEGV` / `abort()` paths:
  - `libxl_evenable_disk_eject` (`108-117`) -> `disk_eject_xswatch_callback` (`73`) -> `xl_vmcontrol.c:1115` -> `libxl_cdrom_insert` (`911`): `strcmp(disk->vdev, disks[i].vdev)` dereferences `NULL` when `<fe>/dev` is absent (the default).
  - `disk_eject_xswatch_callback` (`27, 55-68`): uninitialized stack buffer `backend_type[6]` passed to `strcmp()` on malformed guest-controlled `be_ptr_path`.
  - `disk_eject_xswatch_callback` (`41-53`): repeated `NEW_EVENT` `NOGC` allocation leak reaches `libxl__alloc_failed` `abort()` on OOM.
  - `libxl_evenable_disk_eject` (`91, 130`) -> `libxl__evdisable_disk_eject` (`142`) -> `libxl__ev_xswatch_deregister` -> `xs_unwatch` (`tools/libs/store/xs.c:1185`): `strlen(NULL)` `SIGSEGV` on any error before watch registration.
  - `disk_eject_xswatch_callback` (`70`): `strdup("")` unchecked for `NULL` (OOM only).
- Leads produced: `X43-0067-01`, `X43-0067-02`, `X43-0067-03`, `X43-0067-04`.

### i. Uninitialised data copied to a guest
- `libxl_disk.c:1-1495` writes only formatted ASCII strings to XenStore (`device_disk_add`, `cdrom_insert_ejected`, `cdrom_insert_inserted`, `disk_eject_xswatch_callback`); no C structures with padding are copied to guest memory.
- Checked uninitialized stack memory used internally in dom0: `char backend_type[BACKEND_STRING_SIZE+1]` in `disk_eject_xswatch_callback` (`27, 55-68`) is uninitialized when `sscanf()` fails to match the second specifier.
- Leads produced: `X43-0067-02`.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Userspace 64-bit dom0 library (`libxenlight`); no 32-bit hypercall compat translation or vCPU state handling.
- Checked PV vs HVM vs PVH paths across the chunk:
  - `libxl_evenable_disk_eject` (`96-99`): selects `stubdom_id` when present (Qubes HVM default -> stubdom owns `<fe_path>`), else `guest_domid` (PVH or non-stubdom HVM -> guest owns `<fe_path>`).
  - `libxl__device_disk_setdefault` (`198-209`): enforces `QDISK` or `PHY` for HVM CDROMs only.
  - `device_disk_add` (`498-505`): writes `protocol` to `front` for PV only.
  - `libxl_cdrom_insert` (`890-900`): rejects non-HVM (PV/PVH) and rejects stubdom HVM (`libxl_get_stubdom_id != 0`), so `cdrom_insert_*` QMP callbacks are only reached for non-stubdom HVM domains in `r43`.
  - `libxl__device_disk_find_local_path` (`1327-1405`): called from `libxl_dm.c:1912` only for non-stubdom HVM domains (`libxl_dm.c:1893` uses `/dev/xvd<c>` for stubdom HVM), and from `libxl_disk.c:1427` for PV/PVH dom0 bootloaders.
- Leads produced: `X43-0067-01`, `X43-0067-05`.

### k. XSM checks for stub domain or driver domain
- Userspace dom0 library; Xen XSM hooks are hypervisor-side and not called in `libxl_disk.c`.
- Checked XenStore permission boundaries (`libxl_device.c:188-269`, `libxl_create.c:881-993`): `/libxl/<domid>/...` and `/local/domain/<domid>/{,image,target,device}` (when `xend_suspend_evtchn_compat=false`) are dom0-owned (`roperm`), whereas `/local/domain/<domid>/device/vbd/<devid>` is owned by `domid` (`frontend_perms`) and `/local/domain/<backend_domid>/backend/.../<devid>` is owned by `backend_domid` (`backend_perms`). `libxl_evenable_disk_eject` (`108`) and `libxl__device_disk_find_local_path` (`1335, 1384`) cross those XenStore ownership boundaries.
- Leads produced: `X43-0067-01`, `X43-0067-05`.

### l. Chunk XSA history (`XSA-403` and regressed `XSA-175`/`XSA-178`)
- Checked `xsa-history.tsv`: lists `XSA-403` (`54d8f27d0477`, *"tools/libxl: report trusted backend status to frontends"*), which added `libxl_defbool_setdefault(&disk->trusted, true)` (`165`) and `front` `"trusted"` (`487-488`).
  - Checked fix completeness in `r43`: `front/trusted` is written to the frontend directory (readable by the frontend guest, which uses it to decide whether to harden `blkfront` against an untrusted backend; the backend driver domain only has `XS_PERM_READ` on `frontend_path` per `libxl_device.c:190-191`, so the backend cannot tamper with `trusted`). `libxl__device_disk_setdefault` (`165`) defaults `trusted` to `true` even when `backend_domid != 0`, matching upstream XSA-403 policy; under Qubes OS defaults, `qubes-core-libvirt` `0014-libxl-set-net-disk-trusted-parameter-based-on-backen.patch` explicitly sets `libxl_defbool_set(&x_disk->trusted, l_disk->domain_name == NULL)` so driver-domain disks get `trusted=0`.
- Checked historical disk-eject XSAs (`XSA-175` `e4dccc73a36f` / `XSA-178` `c69871a2fb26`, `62b4d4769ca3`) at `libxl_evenable_disk_eject` (`108-117`) and `disk_eject_xswatch_callback` (`21-79`): upstream commit `43a858403e9d` (Xen 4.11) replaced `libxl__xs_libxl_path()` with `libxl__domain_device_frontend_path()`, completely regressing those fixes in `r43`, `r44`, and current `staging`. Also checked Qubes patch `1002` (`ebffa1e232`, lines `59, 64-65`): moving `"vbd"` to `LIBXL_DISK_BACKEND_PHY` exposed the `%5[a-z]` truncation bug on `"vbd3"` (`X43-0067-02`).
- Leads produced: `X43-0067-01`, `X43-0067-02`, `X43-0067-03`.
