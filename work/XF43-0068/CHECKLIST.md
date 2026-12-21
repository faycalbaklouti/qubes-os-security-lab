# Bug-Class Checklist: X43-0068 (`tools/libs/light/libxl_disk.c:1496-1633`, tree `r43`)

Scope covered: all 7 chunk entries (`libxl__device_disk_local_initiate_detach`, `local_device_detach_cb`, `LIBXL_DEFINE_DEVICES_ADD` [covering lines 1565-1574: `libxl_device_disk_add`, `libxl__add_disks`, `libxl_device_disk_remove`, `libxl_device_disk_destroy`, `libxl_device_disk_safe_remove`, `libxl_device_disk_compare`], `libxl_device_disk_merge`, `libxl_device_disk_dm_needed`, `libxl_device_disk_list`, `libxl_device_disk_list_free`) plus inter-function lines `1496-1500`, `1557-1565`, `1575-1587`, and `1616-1633` (`DEFINE_DEVICE_TYPE_STRUCT(disk, ...)`).

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `libxl__add_disks` (`libxl_disk.c:1566`, macro `libxl_internal.h:3782-3794`): loop `for (i = 0; i < d_config->num_disks; i++)` iterates over dom0-provided `d_config->num_disks` (`int`); no guest-controlled count reaches this loop.
- Checked `libxl_device_disk_list` (`libxl_disk.c:1615`, `libxl_internal.h:3906-3916`) and `libxl__device_list` (`libxl_device.c:2158-2185`): `ndevs` is derived from `libxl__xs_directory` on `/libxl/<domid>/device/{vbd,virtio-disk}` (created with `XS_PERM_NONE` for non-dom0 at `libxl_create.c:878-901`); `libxl_device_disk_list_free` (`libxl_disk.c:1615`, `libxl_device.c:2200-2209`) loops `0 <= i < num` over the matching dom0-owned array.
- Checked `libxl_device_disk_dm_needed` (`libxl_disk.c:1607-1613`): compares `uint32_t elem->backend_domid` with `unsigned domid` (both 32-bit unsigned on x86_64) from dom0 `d_config` and `libxl__get_domid`.
- Checked `libxl_device_disk_compare` (`libxl_disk.c:1570-1574`) and `libxl_device_disk_merge` (`libxl_disk.c:1588-1605`): no integer arithmetic, sizes, or array indices.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 7 functions in `libxl_disk.c:1496-1633` and their expanded macros in `libxl_internal.h:3764-3922`. This is userspace dom0 `libxl` code (not hypervisor kernel code) and contains no guest-controlled array indexing (`d_config->disks[i]` in `libxl__add_disks` is indexed by dom0's `num_disks`).
- Leads produced: none.

### c. Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Checked all 7 functions in `libxl_disk.c:1496-1633` and their macro bodies (`libxl_internal.h:3764-3922`). None map or copy guest memory directly; hypervisor guest handles do not apply in `libxl`.
- Checked XenStore reads triggered from this chunk: `libxl_device_disk_list` (`libxl_disk.c:1615` -> `libxl__device_disk_get_path:724-758`, `libxl__disk_from_xenstore:545-722`) and `libxl_device_disk_merge` (`libxl_disk.c:1588-1605`, input `src` from `libxl__device_list`) read exclusively from dom0-only `/libxl/<domid>/...` (`XS_PERM_NONE`). `libxl__device_disk_local_initiate_detach` (`1523`) and `libxl_device_disk_{remove,destroy,safe_remove}` (`1567-1568`) delegate backend XenStore state reads to `libxl__initiate_device_generic_remove` (`libxl_device.c:1034`, outside this chunk).
- Leads produced: none.

### d. Locking, ordering, RCU, races with domain teardown, use-after-free
- Checked `libxl_device_disk_add` (`1565`, `libxl_internal.h:3764-3780`) and `libxl_device_disk_{remove,destroy,safe_remove}` (`1567-1568`, `libxl_internal.h:3796-3821`): acquire CTX lock via `AO_CREATE(ctx, domid, ao_how)` and release via `AO_INPROGRESS` / `AO_CREATE_FAIL`.
- Checked `libxl_device_disk_compare` (`1570-1574`) and `libxl_device_disk_merge` (`1588-1605`): invoked from `device_add_domain_config` (`libxl_device.c:1947`, called under `libxl__lock_domain_userdata` at `libxl_disk.c:332`) and `libxl_retrieve_domain_configuration` (`libxl_domain.c:2658,2664`, called under `libxl__lock_domain_userdata` and `rdcs->devlock` at `libxl_domain.c:2692-2693`).
- Checked `libxl__device_disk_local_initiate_detach` (`1501-1531`) and `local_device_detach_cb` (`1533-1556`): execute within the bootloader AO (`STATE_AO_GC`). Checked interaction with caller `libxl__device_disk_local_initiate_attach:1456-1457` (outside this chunk): on `libxl__device_disk_setdefault` failure, `1456` calls `libxl__device_disk_local_initiate_detach` which synchronously invokes `local_device_detach_cb` -> `dls->callback` (`1554`) because `dls->diskpath == NULL`, and then `1457` invokes `dls->callback` a second time (bootloader-only path; caller line is outside chunk `X43-0068`).
- Checked `libxl_device_disk_list` / `libxl_device_disk_list_free` (`1615`): `GC_INIT`/`GC_FREE` balanced; `libxl_device_disk_merge` (`1590`) calls `GC_INIT(ctx)` without `GC_FREE` solely to enable `NOGC` (`&CTX->nogc_gc`), performing zero `gc` allocations (`LIBXL_INIT_GC` at `libxl_internal.h:830-834` initializes stack fields only) and freeing `dst->pdev_path` before replacing it with `libxl__strdup(NOGC, "")` (`1597-1598`).
- Leads produced: none inside chunk (noted caller-side double-callback at `libxl_disk.c:1456-1457`).

### e. Reference counts and resource leaks on error paths
- Checked `libxl__device_disk_local_initiate_detach` (`libxl_disk.c:1501-1531`): line `1511` (`if (!dls->diskpath) goto out;`) executes before line `1513` (`if (disk->vdev != NULL)`). When `local_device_attach_cb` (`1460-1495`) fails at lines `1470`, `1476`, or `1480` (`libxl__wait_for_backend`) after `device_disk_add` has allocated `disk->vdev` (`354`) and committed XenStore nodes (`512-518`), `dls->diskpath` is still `NULL` (assigned only at `1483`), so line `1511` skips `libxl__initiate_device_generic_remove` (`1523`) and leaks the dom0 local VBD attachment.
- Checked `local_device_detach_cb` (`libxl_disk.c:1533-1556`): does not reset `dls->diskpath` or `dls->disk.vdev` to `NULL` before invoking `dls->callback`, contrary to the Idle postcondition in `libxl_internal.h:3119-3125` (interacts with `bootloader_callback:352` calling `libxl__device_disk_local_initiate_detach` a second time after `local_device_attach_cb` error).
- Checked `libxl_device_disk_merge` (`1597-1599`): frees prior `dst->pdev_path` before `NOGC` `strdup`.
- Checked `libxl_device_disk_list` / `libxl_device_disk_list_free` (`1615`): `libxl__device_list` (`libxl_device.c:2192-2195`) frees partial allocations on error; `libxl_device_disk_list_free` disposes each element and frees the array.
- Checked `LIBXL_DEFINE_DEVICE_REMOVE_EXT` (`libxl_internal.h:3819`): `AO_CREATE_FAIL(rc)` releases AO/GC resources if `libxl__device_from_disk` fails.
- Leads produced: `X43-0068-01`.

### f. Error paths that leave state half-updated
- Checked `libxl__device_disk_local_initiate_detach` (`libxl_disk.c:1501-1531`):
  - Line `1511` (`if (!dls->diskpath) goto out;`) skips detaching `disk->vdev` when `local_device_attach_cb` fails before line `1483`, leaving dom0 XenStore frontend/backend VBD nodes half-attached (`LEAD X43-0068-01`).
  - Line `1517` (`if (rc != 0) goto out;` after `libxl__device_from_disk` at `1515`) jumps past `aodev->action = LIBXL__DEVICE_ACTION_REMOVE` (`1519`) and `aodev->dev = device` (`1520`) while `aodev->dev` is `NULL` (from `libxl__prepare_ao_device` at `1509` / `libxl_device.c:737`), then calls `local_device_detach_cb` (`1529`) with `aodev->rc != 0` and `aodev->dev == NULL` (`LEAD X43-0068-02`).
- Checked `local_device_detach_cb` (`libxl_disk.c:1533-1556`):
  - Lines `1539-1544` dereference `aodev->dev->domid`, `aodev->dev->kind`, and `aodev->dev->devid` without checking `aodev->dev != NULL` (`LEAD X43-0068-02`).
  - Lines `1547-1555` never clear `dls->diskpath` or `dls->disk.vdev` before returning to the caller callback.
- Checked `libxl_device_disk_add`, `libxl__add_disks`, `libxl_device_disk_{remove,destroy,safe_remove}` (`1565-1568`), `libxl_device_disk_merge` (`1588-1605`), `libxl_device_disk_dm_needed` (`1607-1613`), `libxl_device_disk_list` / `libxl_device_disk_list_free` (`1615`): no half-updated error paths in the chunk code.
- Leads produced: `X43-0068-01`, `X43-0068-02`.

### g. Hypercall continuations and preemption
- Not applicable to hypercall continuations (dom0 userspace `libxl`). Checked loops in the chunk for unbounded guest-driven work: `libxl__add_disks` (`1566`, `libxl_internal.h:3789`) loops over dom0 `d_config->num_disks`; `libxl_device_disk_list` / `libxl_device_disk_list_free` (`1615`, `libxl_device.c:2169,2205`) loop over dom0 `/libxl/<domid>/device/{vbd,virtio-disk}` entries. No guest-controlled loop bounds exist in this chunk.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()` / `BUG_ON()` / crash paths reachable by a guest
- Checked all lines `1496-1633` and expanded macros (`libxl_internal.h:3764-3922`): no `assert()` statements in lines `1496-1633`.
- Checked NULL-dereference crash paths:
  - `local_device_detach_cb` (`libxl_disk.c:1540-1543`) dereferences `aodev->dev` without NULL check when `aodev->rc != 0` (`LEAD X43-0068-02`).
  - `libxl_device_disk_compare` (`libxl_disk.c:1573`, `COMPARE_DISK` at `libxl_internal.h:4767`) passes `d1->vdev` and `d2->vdev` to `strcmp` without NULL checks; `libxl__disk_from_xenstore` (`libxl_disk.c:683`) enforces `disk->vdev != NULL` on the XenStore side, and dom0 JSON configs only store previously validated disks (dom0 API misuse of `libxl_device_disk_add` with `disk->vdev == NULL` is outside guest control).
- Leads produced: `X43-0068-02`.

### i. Uninitialised data copied to a guest (padding, partial structures)
- Checked all 7 functions in `libxl_disk.c:1496-1633`: none copy C structs or raw buffers to guests. `GCNEW(device)` and `GCNEW(aodev)` zero-allocate structs via `libxl__zalloc`.
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH path differences; state of other vCPUs
- Checked domain-type branching affecting this chunk:
  - `libxl__bootloader_run` (`libxl_bootloader.c:409-423`) skips `libxl__device_disk_local_initiate_attach` for all `LIBXL_DOMAIN_TYPE_HVM` domains and for PV/PVH domains with `info->bootloader == NULL`, going straight to `bootloader_callback` -> `libxl__device_disk_local_initiate_detach` (`1511` early exit). Under Qubes OS defaults (`qubes-core-admin/templates/libvirt/xen.xml`), PVH and PV qubes set `<kernel>`/`<initrd>` and never `<bootloader>`, while HVM qubes use `hvmloader`/`OVMF.fd`.
  - `libxl__add_disks` (`1566`) is called for both guest domains (`libxl_create.c:1762`) and PV64 Linux stub domains (`libxl_dm.c:2466`).
  - `libxl_device_disk_dm_needed` (`1607-1613`) applies when checking whether PV/PVH or stubdom configs require a dom0 QEMU instance (`libxl__need_xenpv_qemu` at `libxl_dm.c:3790`).
  - No 32-bit compat translation or vCPU-state access exists in this chunk.
- Leads produced: none.

### k. XSM and XenStore privilege boundaries (stub domain / driver domain)
- Not hypervisor XSM code; checked XenStore access controls for paths touched by this chunk:
  - `/libxl/<domid>` and `/libxl/<domid>/device` are created with `noperm` (`id = 0, XS_PERM_NONE`) in `libxl_create.c:878-901`, so neither a guest, nor a stub domain, nor a driver domain (`sys-net`, `sys-usb`) can read or write `/libxl/<domid>/device/{vbd,virtio-disk}` used by `libxl_device_disk_list`, `libxl_device_disk_compare`, `libxl_device_disk_merge`, and `libxl__live_device_backend_path`.
  - In `libxl__device_disk_local_initiate_detach` (`1523`) and `libxl_device_disk_{remove,destroy,safe_remove}` (`1567-1568`), a driver-domain disk backend controls its own `/local/domain/<be_domid>/backend/vbd/.../state` node observed by `libxl__wait_for_backend` (`1479`) and `libxl__initiate_device_generic_remove` (`libxl_device.c:1101`); under a non-default PV/PVH bootloader config backed by a driver domain, refusing to transition to `XenbusStateConnected` triggers `X43-0068-01`.
- Leads produced: `X43-0068-01`.

### l. Chunk XSA history (`XSA-403`, commit `54d8f27d0477`) and Qubes patches (`1002`)
- Checked `XSA-403` (`54d8f27d0477`, "tools/libxl: report trusted backend status to frontends"): added `libxl_defbool_setdefault(&disk->trusted, true)` in `libxl__device_disk_setdefault` and `front/trusted` write in `device_disk_add` (`libxl_disk.c:487-488`); Qubes `qubes-core-libvirt` patch `0014-libxl-set-net-disk-trusted-parameter-based-on-backen.patch` sets `x_disk->trusted = (l_disk->domain_name == NULL)`.
  - Checked every function in lines `1496-1633` for handling of `disk->trusted`:
    - `libxl_device_disk_add` (`1565`) and `libxl__add_disks` (`1566`) pass `disk` unchanged to `libxl__device_disk_add` -> `device_disk_add`, preserving `disk->trusted`.
    - `libxl_device_disk_merge` (`1588-1605`) modifies only `dst->pdev_path` and `dst->format` on empty removable media, preserving `dst->trusted` from dom0 JSON.
    - `libxl_device_disk_list` (`1615` -> `libxl__disk_from_xenstore:545-722`) does not read `front/trusted` (leaves `disk->trusted` at `LIBXL_DEFBOOL_DEFAULT`), which is only used for listing (`xl block-list`) and `libxl_retrieve_domain_configuration` (where `libxl_device_disk_merge` preserves `dst->trusted` from JSON).
    - `libxl__device_disk_local_initiate_detach` (`1501-1531`) only removes a dom0 local attachment.
- Checked Qubes patch `1002-libxl-do-not-start-dom0-qemu-when-not-needed.patch` (`meta/r43/patch-lines.json`: modifies lines `59`, `64`, `65` of `libxl_disk.c`, outside this chunk): checked `libxl_device_disk_dm_needed` (`1607-1613`) for consistency — it returns true only when `elem->backend == LIBXL_DISK_BACKEND_QDISK && elem->backend_domid == domid`, so Qubes `phy` disks do not trigger a dom0 QEMU process.
- Leads produced: none.
