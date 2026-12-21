# Findings: X43-0068 (`tools/libs/light/libxl_disk.c:1496-1633`, tree `r43`)

## LEAD X43-0068-01 | tools/libs/light/libxl_disk.c:1511 | libxl__device_disk_local_initiate_detach skips VBD removal when local_device_attach_cb fails before setting diskpath

### Path from attacker to line
- Entry point: dom0 domain creation (`libxl_create.c:1465` -> `libxl__bootloader_run` at `libxl_bootloader.c:399`) for a PV or PVH domain with `info->bootloader != NULL` and a boot disk whose backend does not yield a direct local path (`libxl__device_disk_find_local_path` returns `NULL`, e.g., disk backed by a storage driver domain or non-raw/script backend).
- Call chain:
  1. `libxl_create.c:1465`: `libxl__bootloader_run(egc, &dcs->bl)`
  2. `libxl_bootloader.c:478`: `libxl__device_disk_local_initiate_attach(egc, &bl->dls)`
  3. `libxl_disk.c:1447`: `device_disk_add(egc, LIBXL_TOOLSTACK_DOMID, disk, &dls->aodev, libxl__alloc_vdev, (void *) blkdev_start)`
  4. `libxl_disk.c:354,512-524`: allocates `disk->vdev` via `libxl__alloc_vdev`, writes XenStore frontend (`/local/domain/0/device/vbd/<devid>`) and backend (`/local/domain/<be_domid>/backend/vbd/0/<devid>`) nodes, commits transaction, and waits for connection.
  5. `libxl_disk.c:1460`: `local_device_attach_cb(egc, aodev)` runs with `disk->vdev != NULL` and `dls->diskpath == NULL`.
  6. `libxl_disk.c:1470` (`aodev->rc != 0`), `1476` (`libxl__device_from_disk < 0`), or `1479-1481` (`libxl__wait_for_backend(gc, be_path, GCSPRINTF("%d", XenbusStateConnected)) < 0`) jumps to `out:` at `1490` BEFORE `dls->diskpath` is assigned at `1483`.
  7. `libxl_disk.c:1493`: `libxl__device_disk_local_initiate_detach(egc, dls)`
  8. `libxl_disk.c:1511`: `if (!dls->diskpath) goto out;`

### What the attacker controls and what goes wrong
When a boot disk is backed by a driver domain (`disk->backend_domid != 0`) under a PV/PVH bootloader configuration, the driver domain controls its backend XenStore `/local/domain/<be_domid>/backend/vbd/0/<devid>/state` node watched by `libxl__wait_device_connection` (`libxl_disk.c:524`) and `libxl__wait_for_backend` (`libxl_disk.c:1479`). If the backend fails to reach `XenbusStateConnected` (e.g., sets `XenbusStateClosing`/`XenbusStateClosed` or stalls until timeout), `local_device_attach_cb` jumps to `out:` before `dls->diskpath` is set:

```c
// tools/libs/light/libxl_disk.c:1479-1495
    rc = libxl__wait_for_backend(gc, be_path, GCSPRINTF("%d", XenbusStateConnected));
    if (rc < 0)
        goto out;

    dls->diskpath = GCSPRINTF("/dev/%s",
                              libxl__devid_to_localdev(gc, device.devid));
    LOG(DEBUG, "locally attached disk %s", dls->diskpath);

    dls->callback(egc, dls, 0);
    return;

 out:
    assert(rc);
    dls->rc = rc;
    libxl__device_disk_local_initiate_detach(egc, dls);
    return;
```

`libxl__device_disk_local_initiate_detach` then checks `!dls->diskpath` BEFORE checking `disk->vdev != NULL`:

```c
// tools/libs/light/libxl_disk.c:1501-1531
void libxl__device_disk_local_initiate_detach(libxl__egc *egc,
                                     libxl__disk_local_state *dls)
{
    STATE_AO_GC(dls->ao);
    int rc = 0;
    libxl_device_disk *disk = &dls->disk;
    libxl__device *device;
    libxl__ao_device *aodev = &dls->aodev;
    libxl__prepare_ao_device(ao, aodev);

    if (!dls->diskpath) goto out;

    if (disk->vdev != NULL) {
        GCNEW(device);
        rc = libxl__device_from_disk(gc, LIBXL_TOOLSTACK_DOMID,
                                     disk, device);
        if (rc != 0) goto out;

        aodev->action = LIBXL__DEVICE_ACTION_REMOVE;
        aodev->dev = device;
        aodev->callback = local_device_detach_cb;
        aodev->force.flag = LIBXL__FORCE_AUTO;
        libxl__initiate_device_generic_remove(egc, aodev);
        return;
    }

out:
    aodev->rc = rc;
    local_device_detach_cb(egc, aodev);
    return;
}
```

Consequences:
- **shown**: Because `dls->diskpath` is `NULL`, line `1511` jumps directly to `out:` and bypasses lines `1513-1525` (`libxl__initiate_device_generic_remove`), leaving the already-created dom0 VBD frontend/backend XenStore nodes (and any dom0 blkfront local attachment for `disk->vdev`) undetached on domain-creation failure.
- **shown** (related state-reset omission in `local_device_detach_cb:1547-1555`): `local_device_detach_cb` also never clears `dls->diskpath` or `dls->disk.vdev` before invoking `dls->callback`, contrary to the Idle postcondition documented in `libxl_internal.h:3119-3125`. Because `bootloader_disk_attached_cb` (`libxl_bootloader.c:497-501,546`) invokes `bootloader_callback` (`libxl_bootloader.c:352`), which calls `libxl__device_disk_local_initiate_detach` a second time, simply removing the `!dls->diskpath` guard without also clearing `disk->vdev` in `local_device_detach_cb` would trigger a duplicate detach.
- **inferred**: Repeated failed bootloader starts with a misbehaving or malicious storage driver domain accumulate leaked VBD slots (`xvd*` allocated by `libxl__alloc_vdev`) and XenStore entries in dom0 until manual cleanup or `blkdev_start` exhaustion.

### Preconditions under Qubes defaults
- Requires a PV or PVH domain (`info->type != LIBXL_DOMAIN_TYPE_HVM`, `libxl_bootloader.c:409`) AND `info->bootloader != NULL` (`libxl_bootloader.c:415`), AND a boot disk that cannot be accessed directly without local attach (`libxl__device_disk_find_local_path` returns `NULL`, e.g., backend in a driver domain).
- Under Qubes OS 4.3 defaults, `qubes-core-admin/templates/libvirt/xen.xml` never emits a `<bootloader>` element; PVH and PV qubes always boot via `<kernel>` and `<initrd>` (even `pvgrub2-pvh` is configured as `<kernel>`), and HVM qubes use `hvmloader`/`OVMF.fd`. Thus `info->bootloader` is always `NULL` under Qubes defaults, and `libxl__device_disk_local_initiate_attach` / `local_device_attach_cb` are never reached.
- XSM is disabled under Qubes defaults (`dummy` policy); XenStore permissions on `/local/domain/<be_domid>/backend/vbd/0/<devid>` are writable by `<be_domid>`.
- What could not be established: whether any out-of-tree user-configured custom libvirt XML override in Qubes sets `<bootloader>` with a driver-domain boot disk.

### Decisive observation for a lab test
Configure a non-default PV/PVH test domain with `bootloader` set and a boot disk backed by a non-dom0 driver domain that transitions the backend `state` node away from `XenbusStateConnected` (or stalls) after `device_disk_add` commits XenStore nodes. Observe `libxl__wait_for_backend` failing in `local_device_attach_cb`, domain creation returning an error, and the dom0 XenStore entries `/local/domain/0/device/vbd/<devid>` and `/libxl/0/device/vbd/<devid>` (plus `/local/domain/<be>/backend/vbd/0/<devid>`) remaining present after domain creation aborts instead of being removed.

### Duplicate search
- Newest upstream tree (`ssh aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47` / `4.23-dev-636-g119f9b8f47`): `git log -L :libxl__device_disk_local_initiate_detach:tools/libs/light/libxl_disk.c` shows only `da73cb9996` (carved out of `libxl.c`) and `6df07f9fbe` (`aodev->force.flag = LIBXL__FORCE_AUTO`); `HEAD:tools/libs/light/libxl_disk.c:1835-1865` is byte-identical and still unfixed.
- `xsa-history.tsv`: lists only `XSA-403` (`54d8f27d0477`, `trusted` backend status), unrelated to local detach.
- Tracker grep (`/srv/qubes-lab/tracker`): already noted as a non-Qubes-default / bootloader-only bug in `work/XF44-0220/SUMMARY.md:22` and `work/XF44-0220/CHECKLIST.md:37` (where `r44` lines `1809-1815,1827,1845` were marked `unreachable` in `work/XF44-0220/LEDGER.tsv:10`). No upstream PR or advisory exists in the tracker.

### Comparison with r44
`trees/r44/tools/libs/light/libxl_disk.c:1835-1865` is byte-identical to `trees/r43/tools/libs/light/libxl_disk.c:1501-1531` (and `local_device_attach_cb` at `r44:1794-1829` is byte-identical to `r43:1460-1495`).

### Variants checked
- `xenidx.py similar r43:tools/libs/light/libxl_disk.c:libxl__device_disk_local_initiate_detach -k 10`:
  - `local_device_detach_cb` (`libxl_disk.c:1533-1556`): checked — has `LEAD X43-0068-02` and missing `dls->diskpath`/`disk.vdev` reset.
  - `libxl__device_disk_local_initiate_attach` (`libxl_disk.c:1409-1458`, outside chunk): checked — on `libxl__device_disk_setdefault` failure (`1443`), `out:` (`1456-1457`) calls `libxl__device_disk_local_initiate_detach` (which synchronously invokes `dls->callback`) and then calls `dls->callback` a second time (also noted in `work/XF44-0220/SUMMARY.md:20`).
  - `local_device_attach_cb` (`libxl_disk.c:1460-1495`, outside chunk): checked — directly triggers `X43-0068-01` at `1470/1476/1480 -> 1493`.
  - `remove_device` (`libxl_device.c:1726-1779`): checked — always allocates `aodev->dev` and initiates removal directly without a premature path guard.
  - `libxl__device_destroy` (`libxl_device.c:833-886`): checked — unconditional XenStore cleanup.
- `xenidx.py query --tree r43 "detach skips device remove when path is NULL after partial attach failure" -k 10`:
  - Top hits `libxl__device_disk_local_initiate_detach` (rank 1), `local_device_detach_cb` (rank 2), `remove_device` (rank 6), `local_device_attach_cb` (rank 8) already checked above; `pci_remove_detached` / `do_pci_remove` / `device_model_detached` are unrelated device-model / PCI paths without this `diskpath` guard pattern.

### Optional features, modes, and parameters
- `b_info.bootloader` (libvirt `<bootloader>`): Qubes default is unset (`NULL`), coming from `qubes-core-admin/templates/libvirt/xen.xml` (lines `35-72` emit `<loader>` for HVM and `<kernel>`/`<initrd>` for PVH/PV, never `<bootloader>`). Guest cannot change it.
- Domain type PV/PVH (`info->type != LIBXL_DOMAIN_TYPE_HVM`): Qubes default for AppVMs is PVH (`templates/libvirt/xen.xml:51-52`), for `sys-net`/`sys-usb` HVM. Guest cannot change it.
- Non-dom0 disk backend (`disk->backend_domid != 0`): supported in Qubes for block devices attached from a driver domain (`<backenddomain>` in `xen.xml:157-159`), though boot disks (`root`, `private`, `volatile`, `kernel`) default to dom0 storage pools (`device.domain` unset) unless a custom storage domain is configured. Guest cannot change `backend_domid`.

### Ratings
- `defect: medium` — Clear error-path resource leak: checking `if (!dls->diskpath)` before `if (disk->vdev != NULL)` unconditionally defeats the error cleanup call from `local_device_attach_cb:1493` because `dls->diskpath` is only assigned after `libxl__wait_for_backend` succeeds.
- `trigger under Qubes defaults: low` — Qubes OS never configures `info->bootloader`, so `libxl__bootloader_run` returns early at `libxl_bootloader.c:409` or `415` without ever calling `libxl__device_disk_local_initiate_attach`; under Qubes defaults no untrusted domain reaches this path.

---

## LEAD X43-0068-02 | tools/libs/light/libxl_disk.c:1540 | local_device_detach_cb dereferences NULL aodev->dev when libxl__device_from_disk fails

### Path from attacker to line
- Entry point: dom0 domain creation (`libxl_create.c:1465` -> `libxl__bootloader_run`) with `info->bootloader != NULL`, or any caller invoking `libxl__device_disk_local_initiate_detach(egc, dls)` when `dls->diskpath != NULL`, `dls->disk.vdev != NULL`, and `libxl__device_from_disk` returns an error (`ERROR_INVAL` if `disk->vdev` is unparseable or `disk->backend` is unrecognized).
- Call chain:
  1. `libxl_bootloader.c:352` (or `libxl_disk.c:1456,1493`): `libxl__device_disk_local_initiate_detach(egc, dls)`
  2. `libxl_disk.c:1509`: `libxl__prepare_ao_device(ao, aodev)` sets `aodev->dev = NULL;` (`libxl_device.c:737`).
  3. `libxl_disk.c:1515-1517`: `rc = libxl__device_from_disk(gc, LIBXL_TOOLSTACK_DOMID, disk, device); if (rc != 0) goto out;` — skips `aodev->action = LIBXL__DEVICE_ACTION_REMOVE` (`1519`) and `aodev->dev = device` (`1520`).
  4. `libxl_disk.c:1528-1529`: `aodev->rc = rc; local_device_detach_cb(egc, aodev);`
  5. `libxl_disk.c:1539-1543`: `if (aodev->rc)` logs `aodev->dev->domid`, `aodev->dev->kind`, `aodev->dev->devid`.

### What the attacker controls and what goes wrong
No untrusted guest, stub domain, or driver domain controls `dls->disk.vdev` or `dls->disk.backend` (both are toolstack-assigned in dom0). However, the error path in `libxl__device_disk_local_initiate_detach` + `local_device_detach_cb` has a definite NULL pointer dereference:

```c
// tools/libs/light/libxl_disk.c:1508-1530
    libxl__ao_device *aodev = &dls->aodev;
    libxl__prepare_ao_device(ao, aodev);

    if (!dls->diskpath) goto out;

    if (disk->vdev != NULL) {
        GCNEW(device);
        rc = libxl__device_from_disk(gc, LIBXL_TOOLSTACK_DOMID,
                                     disk, device);
        if (rc != 0) goto out;

        aodev->action = LIBXL__DEVICE_ACTION_REMOVE;
        aodev->dev = device;
        aodev->callback = local_device_detach_cb;
        aodev->force.flag = LIBXL__FORCE_AUTO;
        libxl__initiate_device_generic_remove(egc, aodev);
        return;
    }

out:
    aodev->rc = rc;
    local_device_detach_cb(egc, aodev);
    return;
```

```c
// tools/libs/light/libxl_disk.c:1533-1545
static void local_device_detach_cb(libxl__egc *egc, libxl__ao_device *aodev)
{
    STATE_AO_GC(aodev->ao);
    libxl__disk_local_state *dls = CONTAINER_OF(aodev, *dls, aodev);
    int rc;

    if (aodev->rc) {
        LOGED(ERROR, aodev->dev->domid, "Unable to %s %s with id %u",
                     libxl__device_action_to_string(aodev->action),
                     libxl__device_kind_to_string(aodev->dev->kind),
                     aodev->dev->devid);
        goto out;
    }
```

By contrast, `device_addrm_aocomplete` (`libxl_device.c:1523-1532`) explicitly guards `if (aodev->dev)` before logging `aodev->dev->domid`, `kind`, and `devid`.

Consequences:
- **shown**: When `libxl__device_from_disk` returns non-zero at `libxl_disk.c:1515`, `aodev->dev` is `NULL` (set at `libxl_device.c:737`) and `aodev->rc` is non-zero (`1528`), so `local_device_detach_cb` immediately dereferences `NULL` at lines `1540`, `1542`, and `1543`, crashing the dom0 libxl process (e.g., `libvirtd` or `xl`). Note also that `aodev->action` was not updated to `LIBXL__DEVICE_ACTION_REMOVE` before jumping to `out:` (retaining whatever value remained in `dls->aodev.action` from the prior attach).
- **shown**: When `libxl__device_disk_local_initiate_detach` succeeds via `libxl__initiate_device_generic_remove`, `aodev->dev` is non-NULL (`1520`), so a driver-domain detach failure alone does NOT trigger the NULL dereference; reaching line `1517` requires `disk->vdev` or `disk->backend` to be invalid when `dls->diskpath != NULL` (which normally cannot occur after a successful `device_disk_add` at `libxl_disk.c:368` unless `dls->disk` is modified or a caller calls `libxl__device_disk_local_initiate_detach` directly).

### Preconditions under Qubes defaults
- Requires `info->bootloader != NULL` (never set under Qubes OS defaults) AND `dls->diskpath != NULL` AND `dls->disk.vdev != NULL` AND `libxl__device_from_disk` failing at `libxl_disk.c:1515`.
- Because `disk->vdev` and `disk->backend` are dom0-controlled and already passed `libxl__device_from_disk` during `device_disk_add:368` before `dls->diskpath` was set at `1483`, no untrusted guest, stub domain, or driver domain can trigger this path.
- What could not be established: none; all callers of `libxl__device_disk_local_initiate_detach` are internal (`_hidden`) and fully enumerated.

### Decisive observation for a lab test
In a unit harness calling `libxl__device_disk_local_initiate_detach` with `dls->diskpath != NULL` and an invalid `dls->disk.vdev` (or invalid `dls->disk.backend`), observe SIGSEGV at `libxl_disk.c:1540` dereferencing `aodev->dev == NULL`.

### Duplicate search
- Newest upstream tree (`ssh aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47` / `4.23-dev-636-g119f9b8f47`): `git log -L 1867,1890:tools/libs/light/libxl_disk.c` shows only `da73cb9996` (initial carve-out from `libxl.c`); `HEAD:tools/libs/light/libxl_disk.c:1867-1890` is byte-identical and unfixed.
- `xsa-history.tsv`: lists only `XSA-403`, unrelated.
- Tracker grep (`/srv/qubes-lab/tracker`): already noted as a bootloader-only defect in `work/XF44-0220/SUMMARY.md:21`, `work/XF44-0220/CHECKLIST.md:43`, and `work/XF44-0220/LEDGER.tsv:10-11` (marked `unreachable` on `r44`). No upstream PR or advisory exists in the tracker.

### Comparison with r44
`trees/r44/tools/libs/light/libxl_disk.c:1867-1890` is byte-identical to `trees/r43/tools/libs/light/libxl_disk.c:1533-1556`.

### Variants checked
- `xenidx.py similar r43:tools/libs/light/libxl_disk.c:local_device_detach_cb -k 10`:
  - `device_hotplug_done` (`libxl_device.c:1436-1453`), `device_backend_callback` (`1206-1238`), `devices_remove_callback` (`1463-1471`), `device_hotplug_child_death_cb` (`1366-1408`): checked — only reached once `aodev->dev` is populated before entering the hotplug/remove state machine.
  - `device_complete` (`libxl_device.c:1563-1573`): checked — registered by `remove_device:1757` and `add_device` only after `GCNEW(aodev->dev)` succeeds.
  - `device_addrm_aocomplete` (`libxl_device.c:1519-1539`): checked — explicitly guards `if (aodev->dev)` at line `1524` before logging `aodev->dev->domid`/`kind`/`devid`, confirming the missing guard in `local_device_detach_cb:1540`.
- `xenidx.py query --tree r43 "device callback dereferences aodev->dev domid or kind on error without NULL check" -k 10` plus `grep -rn 'aodev->dev->' tools/libs/light/`:
  - Checked all 34 occurrences of `aodev->dev->` in `libxl_device.c`, `libxl_usb.c`, and `libxl_disk.c`: `local_device_detach_cb` (`libxl_disk.c:1540-1543`) is the only callback invoked on a pre-assignment error path where `aodev->dev` is still `NULL`.

### Optional features, modes, and parameters
- `b_info.bootloader` (libvirt `<bootloader>`): Qubes default is unset (`NULL`), from `qubes-core-admin/templates/libvirt/xen.xml`. Guest cannot change it.
- `dls->disk.vdev` and `dls->disk.backend`: dom0-only toolstack fields; guest cannot change them.

### Ratings
- `defect: medium` — Guaranteed NULL pointer dereference on the `libxl__device_from_disk` error path at `libxl_disk.c:1515-1517 -> 1529 -> 1540-1543`, where `device_addrm_aocomplete` explicitly checks `if (aodev->dev)`.
- `trigger under Qubes defaults: low` — Bootloader path is unused under Qubes defaults (`info->bootloader == NULL`), and even with a bootloader, `disk->vdev`/`disk->backend` are dom0-controlled and already validated in `device_disk_add:368`; not a security vulnerability under the Qubes OS threat model.
