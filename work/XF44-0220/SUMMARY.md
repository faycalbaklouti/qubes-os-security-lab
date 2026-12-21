# Summary — XF44-0220 (`X44-0220`, `tools/libs/light/libxl_disk.c:1443-1967`, tree `r44`)

## Counts
- Functions audited: 15 (all 15 in `chunks/X44-0220.tsv`, `ledger_check.py`: `OK X44-0220 rows=15`)
- `clean`: 7 (`cdrom_insert_addfd_cb`, `cdrom_insert_inserted`, `LIBXL_DEFINE_DEVICES_ADD` [macro block covering `libxl_device_disk_add`, `libxl__add_disks`, `libxl_device_disk_remove`, `libxl_device_disk_destroy`, `libxl_device_disk_safe_remove`, `libxl_device_disk_compare`], `libxl_device_disk_merge`, `libxl_device_disk_dm_needed`, `libxl_device_disk_list`, `libxl_device_disk_list_free`)
- `lead`: 3 ledger rows covering 2 distinct leads (`cdrom_insert_timout` + `cdrom_insert_done` -> `X44-0220-01`; `libxl__device_disk_find_local_path` -> `X44-0220-02`)
- `unreachable`: 5 (`libxl__alloc_vdev`, `libxl__device_disk_local_initiate_attach`, `local_device_attach_cb`, `libxl__device_disk_local_initiate_detach`, `local_device_detach_cb` — all reachable only via `libxl__bootloader_run` when `info->bootloader` is configured, which Qubes OS never sets)
- `not-built`: 0

## Leads by confidence
1. **LEAD X44-0220-01 (NEW)** — `tools/libs/light/libxl_disk.c:1611` (`cdrom_insert_done`, `cdrom_insert_timout`)
   - Defect: **high** | Trigger under Qubes defaults: **unknown** (Qubes 4.4 / `r44` only; not in `r43` / Xen 4.19.6)
   - Summary: Commit `a18b50614d` ("libxl: Enable stubdom cdrom changing") added embedded `cis->aodev` PV disk remove/add stages inside `libxl_cdrom_insert()`, but left both the 40 s `cis->time` timer (`cdrom_insert_timout`) and the connected `cis->qmp` `POLLIN` watch (`ev->callback` still pointing to `cdrom_insert_stubdom_ejected` / `cdrom_insert_stubdom_parse_fdset_rm`) active during `cis->aodev`. If a compromised stubdomain closes/errors the QMP socket or stalls across the 40 s timeout while `cis->aodev` is active, `cdrom_insert_done()` calls `libxl__ao_complete()` and frees `cis` and `ao` while `CTX->etimes`, `CTX->watch_slots`, `CTX->children`, libvirt osevent hooks, and `ao->abortables` retain live pointers into freed `cis->aodev` (heap UAF and `assert(ao->magic == LIBXL__AO_MAGIC)` crash in dom0 `libxl`). Compare `libxl_pci.c:2075-2077`, which explicitly disposes `qmp`, `timeout`, and `retry_timer` before starting `stubdom_aodev`. Reachability via standard Qubes workflows vs manual `virsh change-media` / `xl cd-insert` depends on whether `libvirt` 10.5.0 calls `libxl_cdrom_insert()` from `attachDevice` on an existing CD-ROM (unverified locally).
2. **LEAD X44-0220-02 (duplicate of `EXP-U29/finding-04`)** — `tools/libs/light/libxl_disk.c:1669` (`libxl__device_disk_find_local_path`)
   - Defect: **medium** | Trigger under Qubes defaults: **low** (present in both `r44` and `r43`)
   - Summary: Checks `disk->backend_domname != NULL` instead of `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, allowing a driver-domain backend's `physical-device-path` xenstore node to be returned to dom0 QEMU `-drive` args when dom0 QEMU is used with numeric `backend_domid`. Unreachable under Qubes defaults (HVM QEMU runs in Linux stubdomains and libvirt sets `backend_domname`). Already recorded in `EXP-U29/finding-04`.

## Additional non-security / unreachable code bugs noted
Three clear dom0-only error-path bugs were noted in the unreachable bootloader local-disk functions (`libxl_bootloader.c:478` only runs when `info->bootloader != NULL`, never set in Qubes OS):
- `libxl__device_disk_local_initiate_attach:1790-1791`: on `libxl__device_disk_setdefault` failure, `out:` calls `libxl__device_disk_local_initiate_detach` (which synchronously invokes `local_device_detach_cb` -> `dls->callback` because `dls->diskpath == NULL`) and then calls `dls->callback` a second time.
- `libxl__device_disk_local_initiate_detach:1851` -> `local_device_detach_cb:1874`: if `libxl__device_from_disk` fails, `aodev->dev` is still `NULL` when `local_device_detach_cb` logs `aodev->dev->domid` (NULL dereference).
- `local_device_attach_cb:1809-1815,1827`: failing before `dls->diskpath` is assigned causes `libxl__device_disk_local_initiate_detach:1845` to skip detaching the locally attached VBD.

## Check of `scope.tsv` reachability note
`scope.tsv` classifies `tools/libs/light/libxl_disk.c` as class `G` with note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.
Against chunk X44-0220 (`1443-1967`):
- **Correct** for `cdrom_insert_*` (`1444-1624`), which processes stubdomain QMP replies/errors/timing and writes to driver-domain-owned backend paths, and conditionally for `libxl__device_disk_find_local_path` (`1661-1739`, reads driver-domain `physical-device-path` when `backend_domname == NULL` and dom0 QEMU is used).
- **Overbroad** for the rest of X44-0220: the 5 local-attach/detach functions (`1628-1657`, `1743-1890`) are unreachable under Qubes defaults (bootloader-only), and the macro/devtype helpers (`1899-1959`) read only dom0-owned `/libxl` paths and dom0 JSON configs.

## Model record (from session transcript)
- Full source audit, ledger generation, bug-class pass, r43/upstream comparison, variant search, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from `$PI_SESSION_FILE`, no fallback model switches).
