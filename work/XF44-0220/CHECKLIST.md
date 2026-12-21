# Bug-Class Checklist — X44-0220 (`tools/libs/light/libxl_disk.c:1443-1967`, tree `r44`)

## a. Sizes, counts, and indices from a guest
- Checked `cdrom_insert_addfd_cb` (`libxl_disk.c:1468-1479`): `fdset` comes from `libxl__json_object_get_integer(o)` (64-bit `long long` truncated to `int`, no `< 0` check in the non-stubdom `add-fd` branch at 1474) or from `cis->stubdom_fdset` (already checked `< 0` in `cdrom_insert_stubdom_parse_fdset:1302`). Both `fdset` and `devid` (from `libxl__device_disk_dev_number` on a `vdev` already matched against `/libxl` at `1013`) are only formatted via `QMP_PARAMETERS_SPRINTF` (`"/dev/fdset/%d"`, `"ide-%i"`) and sent back to QEMU; neither indexes memory.
- Checked `libxl__alloc_vdev` (`libxl_disk.c:1634-1655`): `blkdev_start` is dom0 config; line 1634 does not check the return value of `libxl__device_disk_dev_number`, so an invalid `blkdev_start` leaves `disk = 0, part = 0`; the `do { ... disk++; } while (1)` loop terminates when `libxl__device_disk_dev_number("d%dp0", ...)` returns `< 0` at `1643`.
- Checked `LIBXL_DEFINE_DEVICES_ADD` (`libxl_disk.c:1900`, macro `libxl_internal.h:3738`): loop count `d_config->num_disks` comes from dom0 domain configuration.
- Checked `libxl_device_disk_list` / `libxl_device_disk_list_free` (`libxl_disk.c:1949`, `libxl_device.c:2139-2190`): `ndevs` comes from enumerating dom0-owned `/libxl/<domid>/device/{vbd,virtio-disk}`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all functions in `libxl_disk.c:1443-1967`: this file is dom0 userspace `libxl`, not hypervisor kernel code, and contains no array indexing driven by guest-controlled values.
- Leads: none.

## c. Guest memory double-fetch, check-then-use without private copy, unchecked guest handles
- Userspace `libxl` does not use hypervisor `copy_from_guest` / `guest_handle_okay` helpers. Checked xenstore reads and TOCTOU patterns across the chunk instead:
  - `cdrom_insert_inserted` (`libxl_disk.c:1563-1590`): checks `/libxl/<disk_domid>/device/vbd/<devid>/frontend` (dom0-owned) and writes `be_path` and `libxl_path` inside a xenstore transaction. When the CD-ROM backend is in a driver domain, that driver domain owns `be_path` and can race `libxl__xs_transaction_commit` (`EAGAIN` retry loop).
  - `libxl__device_disk_find_local_path` (`libxl_disk.c:1669,1715-1728`): checks `disk->backend_domname != NULL` instead of `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, so when `backend_domid != 0` and `backend_domname == NULL` it reads `physical-device-path` from the driver-domain-writable backend directory and returns it to `libxl_dm.c:1665`.
  - `libxl__alloc_vdev` (`1645`), `libxl_device_disk_list` (`1949`), `libxl_device_disk_merge` (`1922`), and `libxl_device_disk_compare` (`1904`): read only dom0-owned `/libxl/` xenstore nodes or dom0 JSON domain configs.
- Leads: `X44-0220-02`.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `cdrom_insert_timout` (`libxl_disk.c:1601-1609`) and `cdrom_insert_done` (`libxl_disk.c:1611-1624`) against the stubdomain CD-ROM state machine (`libxl_disk.c:1181-1252`), `libxl_qmp.c:1229-1245,1431-1499`, `libxl_device.c:1135,1280,1345`, and `libxl_event.c:2024-2123`:
  - `cis` (containing embedded `libxl__ao_device aodev`) is allocated on `ao->gc` (`libxl_disk.c:968`).
  - While `cis->aodev` is active (`libxl__initiate_device_generic_remove` at `1202` or `libxl__device_disk_add` at `1226`), both `cis->time` (`cdrom_insert_timout`, 40 s) and `cis->qmp` (`efd` registered with `POLLIN` in `libxl_qmp.c:1233-1244`, callback left as `cdrom_insert_stubdom_ejected` or `cdrom_insert_stubdom_parse_fdset_rm`) remain active.
  - If either `cis->time` expires (`cdrom_insert_timout:1608`) or the stubdomain closes/errors the QMP socket (`libxl_qmp.c:1442-1498`), `cdrom_insert_done` (`1611-1624`) calls `libxl__ao_complete(egc, cis->ao, rc)` without cancelling or awaiting `cis->aodev`. `ao__check_destroy` -> `libxl__ao__destroy` -> `libxl__free_all(&ao->gc)` frees `cis` and `ao` while `CTX->etimes`, `CTX->watch_slots`, `CTX->children`, libvirt osevent `nexus->ev`, and `ao->abortables` retain pointers into freed `cis->aodev`.
- Checked lock ordering in `cdrom_insert_inserted` (`1538,1597`) and `cdrom_insert_done` (`1621`): `cis->qmp_lock` (`libxl__ev_devlock`) is acquired before `data_lock` (`libxl__lock_domain_userdata`), and `data_lock` is released before `cdrom_insert_done` unlocks `qmp_lock`. `qmp_lock.child` is never active when `cdrom_insert_done` runs because `cis->time` and `cis->qmp` are not started until `cdrom_insert_lock_acquired`.
- Checked `libxl__device_disk_local_initiate_attach` (`1787-1792`) -> `libxl__device_disk_local_initiate_detach` (`1845,1863`) -> `local_device_detach_cb` (`1888`): on `libxl__device_disk_setdefault` failure, `out:` invokes `libxl__device_disk_local_initiate_detach` (which synchronously invokes `dls->callback` because `dls->diskpath == NULL`) and then calls `dls->callback` a second time at `1791`. Only called from `libxl__bootloader_run` (`libxl_bootloader.c:478`), which exits early when `info->bootloader == NULL` (always NULL in Qubes OS).
- Leads: `X44-0220-01`.

## e. Reference counts and resource leaks on error paths
- No hypervisor page, domain, or grant reference counts exist in this userspace file. Checked fds, locks, xenstore transactions, and allocations:
  - `cdrom_insert_addfd_cb` (`1459-1463`) closes `qmp->payload_fd` and resets it to `-1`; `cdrom_insert_done` (`1619-1620`) calls `libxl__ev_qmp_dispose` (verified `libxl__ev_qmp_init` at `libxl_qmp.c:1901-1926` does not clear `payload_fd`) and closes `cis->qmp.payload_fd` if `>= 0`.
  - `cdrom_insert_inserted` (`1594-1598`) always aborts `t`, disposes `d_config`, and unlocks `data_lock`.
  - `cdrom_insert_done` (`1622`) always disposes `cis->disk_saved`.
  - `libxl_device_disk_merge` (`1924,1931-1932`): uses `GC_INIT(ctx)` without `GC_FREE`, but allocates only with `NOGC` and frees the old `dst->pdev_path` first.
  - `libxl__device_disk_local_initiate_attach` (`1770`) allocates `disk->pdev_path` on `gc` while `libxl__device_disk_setdefault` (`223`) calls `free(disk->pdev_path)` for an empty `PHY` CD-ROM (potential double-free on `gc` cleanup in the bootloader-only path).
  - `local_device_attach_cb` (`1809-1815,1827`): failing before `dls->diskpath` is assigned causes `libxl__device_disk_local_initiate_detach` (`1845`) to return without removing the locally attached VBD (bootloader-only path).
- Leads: none beyond `X44-0220-01` (tracked in class d).

## f. Error paths leaving state half-updated
- `cdrom_insert_done` (`1611-1624`) completes `cis->ao` while `cis->aodev` is still running (`X44-0220-01`).
- `cdrom_insert_inserted` (`1563-1590`) writes domain JSON (`libxl__set_domain_configuration` at `1576`) inside the xenstore transaction loop before `libxl__xs_writev` (`1581,1584`) and `libxl__xs_transaction_commit` (`1587`), matching the pattern in `libxl_usb.c:278` and `libxl_pci.c:207`.
- `libxl__device_disk_local_initiate_detach` (`1851`) jumps to `out:` -> `local_device_detach_cb` (`1863`) with `aodev->rc != 0` and `aodev->dev == NULL`, causing `local_device_detach_cb` (`1874-1877`) to dereference `aodev->dev->domid` (bootloader-only path).
- `libxl__device_disk_local_initiate_attach` (`1790-1791`) double-invokes `dls->callback` on `setdefault` error, and `local_device_attach_cb` (`1827`) skips detaching on error before `dls->diskpath` is set (bootloader-only paths).
- Leads: `X44-0220-01`.

## g. Hypercall continuations and preemption
- No hypercall continuations in userspace `libxl`. Checked loops for unbounded work:
  - `cdrom_insert_inserted` (`1563-1590`): unbounded `for (;;)` xenstore transaction retry loop (`EAGAIN`); if a driver domain owns `be_path`, concurrent modifications can force repeated retries and repeated `libxl__set_domain_configuration` writes and `egc` allocations.
  - `libxl__alloc_vdev` (`1640-1655`): bounded by `libxl__device_disk_dev_number` returning `< 0`; bootloader-only path.
- Leads: none.

## h. `ASSERT()` / `assert()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Userspace `libxl` compiles C `assert()` in standard builds (`SIGABRT` in dom0 toolstack daemon):
  - `cdrom_insert_done` (`1623`) freeing `cis->ao` while `cis->aodev` is active causes subsequent `aodev` callbacks (`device_backend_callback`, `cdrom_insert_stubdom_disk_{remove,add}_cb`) to hit `assert(ao->magic == LIBXL__AO_MAGIC)` in `libxl__ao_inprogress_gc` (`libxl_event.c:2059`) or `assert(!ao->complete)` in `libxl__ao_complete` (`libxl_event.c:2069`) (`X44-0220-01`).
  - `cdrom_insert_addfd_cb` (`1487`) calls `libxl__qmp_ev_qemu_compare_version` which runs `assert(ev->state == qmp_state_connected)` (`libxl_qmp.c:298`). Verified all callers reaching `1487` have `qmp->state == qmp_state_connected` (a non-QEMU_XEN stubdom path has `cis->stubdom_fdset == -1` and `response == NULL`, exiting at `1470-1473` before `1487`).
  - `libxl__device_disk_local_initiate_attach` (`1752,1788`) and `local_device_attach_cb` (`1825`) contain `assert()` checks on bootloader-only paths.
- Leads: `X44-0220-01`.

## i. Uninitialised data copied to a guest
- Checked `cdrom_insert_addfd_cb` (`1488-1503`), `cdrom_insert_inserted` (`1550-1585`), and macro wrappers (`1899-1959`): only formatted strings and JSON maps built from initialized fields are written to QMP or xenstore; no raw structs or padding are copied to guests.
- Leads: none.

## j. 32-bit compat, PV vs HVM vs PVH differences, other vCPUs
- `libxl_cdrom_insert` is HVM-only (`libxl_disk.c:990`). The stubdomain vs dom0-QEMU split introduces `cis->aodev` only in stubdomain mode (`libxl_disk.c:1181-1252`), which exposes the premature-completion UAF in `cdrom_insert_timout` / `cdrom_insert_done` (`X44-0220-01`) specifically on HVM+stubdom guests (the Qubes OS default for HVM qubes).
- In `cdrom_insert_addfd_cb` (`1487-1504`), if a stubdomain advertises QEMU version `< 2.8.0`, the `else` branch passes `libxl__qemu_disk_format_string(disk->format)` instead of `"host_device"`; because stubdom CD-ROM uses `LIBXL_DISK_BACKEND_PHY` and `disk_try_backend` (`libxl_device.c:349`) enforces `LIBXL_DISK_FORMAT_RAW` for non-empty `PHY` disks, the format string is `"raw"` (non-NULL) and is only sent back to the stubdomain.
- `libxl__device_disk_find_local_path` (`1661-1739`) is invoked for non-stubdom HVM QEMU (`libxl_dm.c:1665`, bypassed for stubdomains at `libxl_dm.c:1646`) and for PV/PVH bootloaders (`libxl_disk.c:1761`) (`X44-0220-02`).
- Leads: `X44-0220-01`, `X44-0220-02`.

## k. XSM / privilege checks for stub domains and driver domains
- Userspace `libxl` has no `xsm_*` checks; privilege isolation relies on xenstore directory ownership and QMP trust boundaries.
- Verified `/libxl/<domid>/...` paths used in `cdrom_insert_inserted` (`1567`), `libxl__alloc_vdev` (`1645`), and `libxl_device_disk_list` (`1949`) are dom0-only.
- Verified `/local/domain/<backend_domid>/backend/vbd/.../physical-device-path` read in `libxl__device_disk_find_local_path` (`1715-1718`) is writable by a driver domain when `backend_domid != LIBXL_TOOLSTACK_DOMID` (`X44-0220-02`).
- Leads: `X44-0220-02`.

## l. Chunk XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` records `XSA-403` (`54d8f27d0477`, "tools/libxl: report trusted backend status to frontends"), which added 3 lines to `libxl_disk.c` (`libxl__device_disk_setdefault:165` and `device_disk_add:487-488`, both in chunk X44-0219).
- Checked all functions in X44-0220 for handling of `disk->trusted` and backend-domain trust boundaries:
  - `libxl__device_disk_local_initiate_attach:1769` copies the whole `libxl_device_disk` struct (`memcpy`), preserving `trusted`; `libxl_device_disk_merge:1922-1939` modifies only `pdev_path` and `format`.
  - `libxl__device_disk_find_local_path:1669` fails to check `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, trusting a driver-domain backend's `physical-device-path` node when `backend_domname == NULL` (`X44-0220-02`).
- Leads: `X44-0220-02`.
