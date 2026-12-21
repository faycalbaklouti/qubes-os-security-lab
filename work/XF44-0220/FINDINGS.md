# Findings — X44-0220 (`tools/libs/light/libxl_disk.c:1443-1967`, tree `r44`)

## LEAD X44-0220-01 | tools/libs/light/libxl_disk.c:1611 | cdrom_insert_done completes ao and frees cis while stubdom aodev is active

### Path from attacker to the faulty line
Entry point: dom0 toolstack calls `libxl_cdrom_insert()` (`tools/libs/light/libxl_disk.c:958`) on an HVM domain that has a Linux stubdomain (`libxl_get_stubdom_id(CTX, domid) != 0`), via `libvirt` (`libxl_cdrom_insert` is linked in `libvirt_driver_libxl.so`), `xl cd-insert` (`tools/xl/xl_cdrom.c:54`), or `xl`'s disk-eject handler (`tools/xl/xl_vmcontrol.c:1169`).

1. `libxl_cdrom_insert()` (`libxl_disk.c:968,1040`) allocates `libxl__cdrom_insert_state *cis` on `ao->gc` via `GCNEW(cis)` (which embeds `libxl__ao_device aodev` at `libxl_disk.c:906`) and acquires `cis->qmp_lock`.
2. `cdrom_insert_lock_acquired()` (`libxl_disk.c:1054-1069`) arms the 40-second timeout `cis->time` (`LIBXL_HOTPLUG_TIMEOUT * 1000`, `libxl_internal.h:96`) with callback `cdrom_insert_timout` (`libxl_disk.c:1601`) and connects `cis->qmp` to the stubdomain QMP socket (`query-version`).
3. `cdrom_insert_qmp_connected()` (`libxl_disk.c:1101-1106`) -> `cdrom_insert_stubdom_query_fdset_rm()` (`1125-1127`) -> `cdrom_insert_stubdom_parse_fdset_rm()` (`1164-1174`) exchange QMP messages with the stubdomain (`eject`, `query-fdsets`, optional `remove-fd`) and enter `cdrom_insert_stubdom_ejected()` (`1181`).
4. `cdrom_insert_stubdom_ejected()` (`libxl_disk.c:1197-1202`) starts an asynchronous PV disk removal on the stubdomain using embedded `&cis->aodev`:
   - `libxl__initiate_device_generic_remove(egc, &cis->aodev)` (`libxl_device.c:1135`) registers `&cis->aodev.backend_ds` (`libxl__ev_devstate_wait` -> `libxl__xswait_start`, `libxl_aoutils.c:45-56`), which links `&cis->aodev.backend_ds.w.time_ev` into `CTX->etimes` (`libxl_event.c:489`), `ao->abortables`, and any host osevent timeout hook (`libvirt`), and registers `&cis->aodev.backend_ds.w.watch_ev` in `CTX->watch_slots`.
   - When backend reaches closed (or in driver-domain/hotplug stages), `device_hotplug()` (`libxl_device.c:1280,1345`) also registers `&cis->aodev.xswait` or spawns a hotplug child via `&cis->aodev.aes` (`CTX->children` and `CTX->etimes`).
   - Next, `cdrom_insert_stubdom_disk_remove_cb()` (`libxl_disk.c:1223-1226`) starts `libxl__device_disk_add(egc, stubdomid, cis->disk, &cis->aodev)` -> `libxl__wait_device_connection(egc, &cis->aodev)` (`libxl_disk.c:524`), again registering `&cis->aodev.backend_ds` / `&cis->aodev.aes` on `CTX`.
5. Throughout both `aodev` phases, **two** independent event sources on `cis` remain live:
   - **Trigger A (immediate, stubdomain QMP disconnect or protocol error):** `cis->qmp` remains in `qmp_state_connected` with `POLLIN` permanently enabled on `cis->qmp.efd` (`libxl_qmp.c:1229-1244`). When the stubdomain closes the QMP socket or sends an unsolicited/malformed JSON message, `qmp_ev_fd_callback()` (`libxl_qmp.c:1442-1498`) disposes `ev` and calls `ev->callback(egc, ev, NULL, ERROR_PROTOCOL_ERROR_QMP)`. `ev->callback` is still `cdrom_insert_stubdom_ejected` (`libxl_disk.c:1164`) or `cdrom_insert_stubdom_parse_fdset_rm` (`libxl_disk.c:1125`), both of which jump on `if (rc) goto out;` directly to `cdrom_insert_done(egc, cis, rc)`.
   - **Trigger B (40 s timer via `cdrom_insert_timout`):** If the stubdomain delays QMP replies until near `LIBXL_HOTPLUG_TIMEOUT` (40 s) and then lets execution enter `cis->aodev` (or stalls PV disk teardown/add across the 40 s boundary), `cdrom_insert_timout()` (`libxl_disk.c:1601-1609`) fires and unconditionally calls `cdrom_insert_done(egc, cis, ERROR_TIMEDOUT)`.
6. `cdrom_insert_done()` (`libxl_disk.c:1611-1624`) calls `libxl__ao_complete(egc, cis->ao, rc)` without stopping or waiting for `cis->aodev`.

### What the attacker controls and what goes wrong
A compromised stubdomain controls the QMP socket (replies, timing, EOF, unsolicited JSON) and the PV block frontend inside the stubdomain (whether and when the old VBD closes). Neither `cdrom_insert_timout()` nor `cdrom_insert_done()` cancels or awaits `cis->aodev`, and `libxl__ao_complete()` / `libxl__ao__destroy()` (`libxl_event.c:2032-2123`) does not check `CTX->etimes`, `CTX->watch_slots`, `CTX->children`, or `ao->abortables`.

Quoted code (`tools/libs/light/libxl_disk.c:1601-1624`):
```c
static void cdrom_insert_timout(libxl__egc *egc, libxl__ev_time *ev,
                                const struct timeval *requested_abs,
                                int rc)
{
    EGC_GC;
    libxl__cdrom_insert_state *cis = CONTAINER_OF(ev, *cis, time);
    LOGD(ERROR, cis->domid, "cdrom insertion timed out");
    cdrom_insert_done(egc, cis, rc);
}

static void cdrom_insert_done(libxl__egc *egc,
                              libxl__cdrom_insert_state *cis,
                              int rc)
{
    EGC_GC;

    libxl__ev_time_deregister(gc, &cis->time);
    libxl__ev_time_deregister(gc, &cis->retry_timer);
    libxl__ev_qmp_dispose(gc, &cis->qmp);
    if (cis->qmp.payload_fd >= 0) close(cis->qmp.payload_fd);
    libxl__ev_slowlock_unlock(gc, &cis->qmp_lock);
    libxl_device_disk_dispose(&cis->disk_saved);
    libxl__ao_complete(egc, cis->ao, rc);
}
```

And `libxl_event.c:2032-2041`:
```c
void libxl__ao__destroy(libxl_ctx *ctx, libxl__ao *ao)
{
    AO_GC;
    if (!ao) return;
    LOG(DEBUG,"ao %p: destroy",ao);
    libxl__poller_put(ctx, ao->poller);
    ao->magic = LIBXL__AO_MAGIC_DESTROYED;
    libxl__free_all(&ao->gc);
    free(ao);
}
```

Consequences:
- **shown**: When `libxl_cdrom_insert()` completes synchronously (`ao_how == NULL`, as used by `xl` and synchronous `libvirt` calls) or asynchronously, `libxl__ao__destroy()` frees `cis` (via `libxl__free_all(&ao->gc)`) and `ao` while `&cis->aodev.backend_ds.w.{time_ev,watch_ev}` (and/or `&cis->aodev.{xswait,aes}`) remain linked in `CTX->etimes`, `CTX->watch_slots`, `CTX->children`, and any osevent timeout nexus, and `time_ev.abrt` retains a back-pointer into freed `ao->abortables`.
- **shown**: In a persistent `libxl_ctx` daemon (such as dom0 `libvirtd` / `virtxend`), subsequent event-loop polls (`libxl__ctx_poll`, `watchfd_callback`, `libxl_osevent_occurred_timeout`) read and write freed `cis->aodev` heap memory (including linked-list pointers and callback function pointers) and unlink `time_ev.abrt` from freed `ao->abortables` (heap use-after-free).
- **shown**: When the stale `backend_ds` / `xswait` / `aes` callback runs (`device_backend_callback`, `libxl_device.c:1209`), `STATE_AO_GC(aodev->ao)` calls `libxl__ao_inprogress_gc(ao)` (`libxl_event.c:2059`) on freed `ao` (`ao->magic == LIBXL__AO_MAGIC_DESTROYED`), aborting the dom0 toolstack process via `assert(ao->magic == LIBXL__AO_MAGIC)` (`SIGABRT`) if the chunk has not been overwritten, or corrupting a reallocated object if reused.
- **inferred**: If the freed `cis` or `ao` heap slot is reallocated by another dom0 libxl operation before the dangling timer/watch fires, the stale event callback can corrupt live `libxl_ctx` event lists or invoke a corrupted callback pointer inside dom0 `libvirtd`.

### Preconditions under Qubes defaults and unestablished points
- Domain type: HVM qube with a Linux stubdomain (`virt_mode=hvm` and `linux-stubdom` feature default `True` in `qubes-core-admin/templates/libvirt/xen.xml:196`) that has an emulated CD-ROM device attached.
- Xen version: Present in `r44` (Xen 4.22.0, Qubes 4.4) and upstream `dev-qubes` (4.23-unstable). Not present in `r43` (Xen 4.19.6, Qubes 4.3), which lacks stubdomain CD-ROM changing (`a18b50614d`).
- XSM: Not applicable (userspace `libxl`; QMP socket and PV disk frontend are normal interfaces exposed to the stubdomain).
- Trigger operation: Dom0 toolstack must invoke `libxl_cdrom_insert()` on that running HVM qube.
- Unestablished: `qubes-core-admin/qubes/ext/block.py:508` uses `vm.libvirt_domain.attachDevice(...)` / `detachDevice(...)` and does not call `updateDeviceFlags` or `xl cd-insert`. `libvirt_driver_libxl.so` (10.5.0) contains one call site to `libxl_cdrom_insert`, but full upstream libvirt source was not present in `/srv/qubes-lab/repos/qubes-core-libvirt` (which holds only Qubes patches), so whether `libvirt` 10.5.0 invokes `libxl_cdrom_insert()` only from `virDomainUpdateDeviceFlags` (manual `virsh update-device` / `virsh change-media`) or also from `attachDevice` on an existing CD-ROM slot is `unknown`.

### Decisive observation for a lab test
Run an HVM guest with a Linux stubdomain and a CD-ROM under an ASan-instrumented `libxenlight` caller that keeps `libxl_ctx` alive across calls (or `libvirtd` / `virtxend` on Qubes 4.4 / Xen 4.22). Trigger `libxl_cdrom_insert()` while the stubdomain either (a) closes the QMP connection immediately after replying `{"return": []}` to `query-fdsets` while holding the PV CD-ROM open, or (b) stalls QMP responses for ~38 seconds before replying so `cdrom_insert_timout` fires while `libxl__initiate_device_generic_remove` is waiting on `backend_ds`. Observe an ASan `heap-use-after-free` in `libxl_event.c` (`afterpoll` / `watchfd_callback` / `time_deregister`) referencing `cis` allocated at `libxl_disk.c:968`, or a `SIGABRT` on `assert(ao->magic == LIBXL__AO_MAGIC)` in `libxl__ao_inprogress_gc` (`libxl_event.c:2059`) after `libxl_cdrom_insert()` has already returned `ERROR_PROTOCOL_ERROR_QMP` or `ERROR_TIMEDOUT`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, QubesOS/xen `dev-qubes` 4.23-unstable): `cdrom_insert_timout` (`1601-1609`) and `cdrom_insert_done` (`1611-1624`) are **identical** to `r44` and remain unfixed. `git log` shows stubdomain CD-ROM changing was introduced by commit `a18b50614d97` ("libxl: Enable stubdom cdrom changing", 2024-07-29); `cdrom_insert_timout` was added in `a9ba60d062`, `cdrom_insert_done` in `875538465a`.
- `xsa-history.tsv`: lists only `XSA-403` (`54d8f27d0477`, frontend `trusted` flag) for `libxl_disk.c`; unrelated.
- Tracker grep (`/srv/qubes-lab/tracker`): `cdrom_insert_done` and `cdrom_insert_timout` appear only in wave setup metadata (`XEN-WAVE-SETUP-20261219`); no prior finding or advisory covers this defect.

### Comparison with `r43`
Not present in `r43` (`Xen 4.19.6`). `r43/tools/libs/light/libxl_disk.c:1268-1290` does not contain commit `a18b50614d` (no `cis->aodev`, no `cis->retry_timer`, no `cdrom_insert_stubdom_*`), so `r43` `cdrom_insert_done` cannot leave an active `aodev` behind.

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:tools/libs/light/libxl_disk.c:cdrom_insert_done` and `similar r44:tools/libs/light/libxl_disk.c:cdrom_insert_timout` and `query --tree r44 "timeout callback calls ao_complete while libxl__ao_device aodev is still active without cancelling it"`:
  - `tools/libs/light/libxl_pci.c:1292` (`pci_add_timeout`) / `1310` (`pci_add_dm_done`): disposes `pas->qmp` (`1331`), runs synchronous sysfs/xc work, then deregisters `pas->timeout` and `pas->timeout_retries` (`1462-1463`) before callback; does not spawn an async `aodev` while `pas->timeout` or `pas->qmp` is live.
  - `tools/libs/light/libxl_pci.c:2037` (`pci_remove_timeout`) / `2056` (`pci_remove_detached`) / `2190` (`stubdom_aodev`): explicitly disposes `prs->qmp`, `prs->timeout`, and `prs->retry_timer` at `libxl_pci.c:2075-2077` ("Cleaning QMP states ASAP") **before** starting `prs->stubdom_aodev` at `2190`. Clean; demonstrates the exact discipline missing in `libxl_disk.c`.
  - `tools/libs/light/libxl_dom_suspend.c:687` (`dm_resume_timeout`) / `696` (`dm_resume_done`): `dm_resume_dispose` (`581-583`) cleans up `qmp`, `time`, and `watch`, and no `aodev` is started. Clean.
  - `tools/libs/light/libxl_pci.c:1821` (`add_pcis_done`), `libxl_device.c:1156` (`device_qemu_timeout`), `libxl_device.c:1500` (`device_addrm_aocomplete`): no competing timer/QMP completion while a nested `aodev` is active. Clean.

### Optional features / modes / Qubes defaults
- `virt_mode=hvm`: non-default for AppVMs (default is `pvh`), default for StandaloneVM Windows/ISO installs and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:38,187`). Guest cannot change.
- `linux-stubdom` (`device_model_stubdomain=true`): **enabled by default** for HVM qubes in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196`: `vm.features.check_with_template('linux-stubdom', True)`). Guest cannot change.
- CD-ROM medium change calling `libxl_cdrom_insert()`: requires dom0 user/toolstack to invoke CD-ROM media change on a running HVM qube (`virsh change-media` / `virsh update-device`, `xl cd-insert`, or unknown whether `qvm-block attach --option devtype=cdrom` via `libvirt` `attachDevice` can invoke `libxl_cdrom_insert` when targeting an existing CD-ROM slot: `unknown`). Guest cannot directly invoke `libxl_cdrom_insert` under libvirt (since libvirt does not register `libxl_evenable_disk_eject`).

### Ratings
- **defect: high** — Clear heap use-after-free and dangling event-list corruption (`CTX->etimes`, `CTX->watch_slots`, `CTX->children`, `ao->abortables`) plus deterministic `assert(ao->magic == LIBXL__AO_MAGIC)` crash in dom0 `libxl`, introduced directly by commit `a18b50614d` and present on Xen 4.22 (`r44`) and 4.23-unstable.
- **trigger under Qubes defaults: unknown** (low-to-medium on Qubes 4.4 / `r44`, not applicable on Qubes 4.3 / `r43`) — HVM+Linux-stubdom is the Qubes default for HVM qubes, but `qubes-core-admin` uses `libvirt` `attachDevice`/`detachDevice` rather than `updateDeviceFlags` or `xl`, and whether `libvirt` 10.5.0 calls `libxl_cdrom_insert()` during any standard Qubes workflow (vs manual `virsh change-media` / `xl cd-insert`) could not be verified without the unpacked libvirt source.

---

## LEAD X44-0220-02 | tools/libs/light/libxl_disk.c:1669 | libxl__device_disk_find_local_path checks backend_domname instead of backend_domid

### Path from attacker to the faulty line
Entry point: dom0 toolstack starts an HVM domain with a **dom0** QEMU device model (`device_model_stubdomain == false`) and a disk whose backend is a driver domain (`disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, e.g. `sys-usb` or storage VM) specified by numeric `backend_domid` with `disk->backend_domname == NULL` (e.g., direct `libxl` API caller or a `libxl_device_disk` populated by `libxl__disk_from_xenstore()`).

1. `libxl__build_device_model_args_new()` (`tools/libs/light/libxl_dm.c:1646-1666`) takes the non-stubdomain `else` branch and calls `libxl__device_disk_find_local_path(gc, guest_domid, &disks[i], true)`.
2. `libxl__device_disk_find_local_path()` (`tools/libs/light/libxl_disk.c:1669`) checks only `if (disk->backend_domname != NULL)` to reject non-local (driver-domain) backends.
3. Because `disk->backend_domname == NULL`, execution proceeds to `libxl_disk.c:1678` (returning `disk->pdev_path` as a local dom0 path if `RAW && !script`) or `libxl_disk.c:1699-1728` (if `disk->script != NULL && guest_domid != INVALID_DOMID` or `disk->backend == LIBXL_DISK_BACKEND_TAP`), where line `1715-1718` reads `/local/domain/<backend_domid>/backend/vbd/<guest_domid>/<devid>/physical-device-path` from the driver domain's writable backend xenstore tree and returns it directly to `libxl_dm.c:1665`.
4. `libxl_dm.c:1690-1691` (CD-ROM) or `libxl_dm.c:1750+` interpolates `target_path` directly into dom0 QEMU's `-drive ...,file=%s,format=%s` argument without escaping commas.

### What the attacker controls and what goes wrong
The driver domain owns `/local/domain/<backend_domid>/backend/vbd/<guest_domid>/<devid>/` in xenstore and can write an arbitrary string to `physical-device-path`.

Quoted code (`tools/libs/light/libxl_disk.c:1661-1672,1699-1728`):
```c
char *libxl__device_disk_find_local_path(libxl__gc *gc,
                                          libxl_domid guest_domid,
                                          const libxl_device_disk *disk,
                                          bool qdisk_direct)
{
    char *path = NULL;

    /* No local paths for driver domains */
    if (disk->backend_domname != NULL) {
        LOG(DEBUG, "Non-local backend, can't access locally.\n");
        goto out;
    }
...
    if ((disk->script && guest_domid != INVALID_DOMID) ||
        disk->backend == LIBXL_DISK_BACKEND_TAP) {
        ...
        rc = libxl__device_from_disk(gc, guest_domid, disk, &device);
        if (rc < 0)
            goto out;

        be_path = libxl__device_backend_path(gc, &device);

        pdpath = libxl__sprintf(gc, "%s/physical-device-path", be_path);

        LOGD(DEBUG, guest_domid, "Attempting to read node %s", pdpath);
        path = libxl__xs_read(gc, XBT_NULL, pdpath);
```

Consequences:
- **shown**: When `disk->backend_domid != LIBXL_TOOLSTACK_DOMID` and `disk->backend_domname == NULL`, `libxl__device_disk_find_local_path()` fails its stated invariant ("No local paths for driver domains"), reads `physical-device-path` from the driver domain's xenstore tree, and returns that untrusted string to `libxl_dm.c:1665`.
- **shown**: `libxl_dm.c:1690` passes the returned string directly into dom0 QEMU's `-drive file=%s,...` command-line option, allowing the driver domain to choose a dom0 local path or inject QEMU `-drive` sub-options separated by commas.
- **shown** (logic inverse): Conversely, if a caller sets `disk->backend_domname = "Domain-0"` with `disk->backend_domid == 0`, line `1669` mistakenly treats the local dom0 disk as non-local and returns `NULL`.

### Preconditions under Qubes defaults and unestablished points
- Requires BOTH (1) an HVM guest running QEMU in dom0 (`device_model_stubdomain == false`) — Qubes OS defaults to Linux stubdomains (`qubes-core-admin/templates/libvirt/xen.xml:196`), which hit `libxl_dm.c:1646` and never call `libxl__device_disk_find_local_path()`; AND (2) a caller setting numeric `backend_domid != 0` while leaving `backend_domname == NULL` — Qubes `templates/libvirt/devices/block.xml:17` emits `<backenddomain name="..."/>`, so `libvirt`'s `libxlMakeDisk()` populates `disk->backend_domname` (confirmed in `EXP-U29/finding-04/report.md`).
- Therefore unreachable under Qubes OS defaults.

### Decisive observation for a lab test
Call `libxl__device_disk_find_local_path()` with `disk->backend_domid = <driver_domid>`, `disk->backend_domname = NULL`, `disk->script = "/etc/xen/scripts/qubes-block"`, and a sentinel value written to `/local/domain/<driver_domid>/backend/vbd/<guest>/<devid>/physical-device-path`. Observe that `libxl__device_disk_find_local_path()` returns the driver-domain sentinel string instead of `NULL`. (Already demonstrated in `EXP-U29/finding-04`.)

### Duplicate search
- **Duplicate of prior audit finding `EXP-U29/finding-04`** (tracker: `/srv/qubes-lab/tracker/proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers/README.md`, `/srv/qubes-lab/tracker/work/EXP-U29/finding-04/report.md`, marked `bug:low`, tracker-only).
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47a2`): unchanged since `da73cb9996` / `d7c4d59b51`; still unfixed upstream.
- `xsa-history.tsv`: lists only `XSA-403` (`54d8f27d0477`) for `libxl_disk.c`; not fixed by an XSA.

### Comparison with `r43`
Identical code in `r43` (`r43/tools/libs/light/libxl_disk.c:1327-1405`, check at line `1335`).

### Variants checked (`xenidx.py` and grep)
- `xenidx.py similar r44:tools/libs/light/libxl_disk.c:libxl__device_disk_find_local_path`, `xenidx.py query --tree r44 "check backend_domname instead of backend_domid for driver domain disk path"`, and `grep -rn 'backend_domname' tools/libs/light/`:
  - Checked every other reference to `backend_domname` in `tools/libs/light/`: `libxl_nic.c:92`, `libxl_usb.c:126`, `libxl_console.c:448,699`, `libxl_9pfs.c:41`, `libxl_disk.c:167`, `libxl_vtpm.c:27`, `libxl_pvcalls.c:24`, `libxl_vdispl.c:23`, `libxl_vkb.c:26`, `libxl_virtio.c:28`, `libxl_vsnd.c:23`. All of them resolve `backend_domname` into `backend_domid` via `libxl__resolve_domid()` (or `libxl_domain_qualifier_to_domid()`).
  - Checked `libxl_device.c:352,396` (`disk_try_backend`) and `libxl_disk.c:189,214`: all check `backend_domid != LIBXL_TOOLSTACK_DOMID` (or `== LIBXL_TOOLSTACK_DOMID`) properly.
  - `libxl__device_disk_find_local_path` is the sole site in `tools/libs/light/` that uses `backend_domname != NULL` as a proxy for "is a driver domain".

### Optional features / modes / Qubes defaults
- `device_model_stubdomain` (`linux-stubdom`): Qubes OS defaults to `True` for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change. `libxl_dm.c:1646` skips `libxl__device_disk_find_local_path()` whenever `device_model_stubdomain` is true.
- Driver-domain disk specification (`<backenddomain name="..."/>`): Qubes OS `templates/libvirt/devices/block.xml:17` always passes backend domain by name, so `libvirt` sets `disk->backend_domname != NULL`; guest cannot change.

### Ratings
- **defect: medium** — Unambiguously wrong check (`backend_domname != NULL` instead of `backend_domid != LIBXL_TOOLSTACK_DOMID`), bypassing driver-domain isolation for callers passing numeric `backend_domid` with dom0 QEMU.
- **trigger under Qubes defaults: low** — Unreachable under default Qubes OS configuration (HVM QEMU runs in Linux stubdomains and libvirt populates `backend_domname`), and already tracked as `EXP-U29/finding-04` (`tracker-only`).
