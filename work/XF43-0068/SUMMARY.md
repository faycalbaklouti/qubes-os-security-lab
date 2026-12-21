# Summary: XF43-0068 (Chunk X43-0068)

- **Chunk:** `X43-0068` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | class `G` | `tools/libs/light/libxl_disk.c:1496-1633` (138 lines)
- **Model used (from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF43-0068--/2026-12-21T06-07-03-139Z_01a29735-ebe2-71fd-b32e-a4dedcd3521f.jsonl`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) for all steps (source reading, caller/input tracing, ledger recording, bug-class checklist, duplicate/variant analysis, and deliverable writing).

## Ledger Counts
- **Functions:** 7
- **`clean`:** 5 (`LIBXL_DEFINE_DEVICES_ADD` [lines 1565-1574 covering `libxl_device_disk_add`, `libxl__add_disks`, `libxl_device_disk_remove`, `libxl_device_disk_destroy`, `libxl_device_disk_safe_remove`, `libxl_device_disk_compare`], `libxl_device_disk_merge`, `libxl_device_disk_dm_needed`, `libxl_device_disk_list`, `libxl_device_disk_list_free`)
- **`lead`:** 2 (`libxl__device_disk_local_initiate_detach`, `local_device_detach_cb`)
- **`unreachable`:** 0
- **`not-built`:** 0
- **Gate check:** `ledger_check.py X43-0068 LEDGER.tsv` -> `OK X43-0068 rows=7`

## Leads by Confidence

### High trigger under Qubes defaults
- None.

### Medium trigger under Qubes defaults
- None.

### Low trigger under Qubes defaults (clear code defects, non-security under Qubes OS defaults)
1. **`X43-0068-01` (`tools/libs/light/libxl_disk.c:1511`)** — `defect: medium`, `trigger under Qubes defaults: low`: `libxl__device_disk_local_initiate_detach` checks `if (!dls->diskpath) goto out;` before `if (disk->vdev != NULL)`, skipping `libxl__initiate_device_generic_remove` when `local_device_attach_cb` fails before assigning `dls->diskpath` at line `1483` (e.g., driver-domain backend fails to connect at `libxl__wait_for_backend`, line `1479`), leaking the dom0 local VBD attachment. Also notes that `local_device_detach_cb` omits resetting `dls->diskpath`/`dls->disk.vdev` before calling `dls->callback`. Unreached under Qubes OS defaults because `templates/libvirt/xen.xml` never sets `<bootloader>` (`info->bootloader == NULL`). Previously noted on `r44` in `work/XF44-0220/`.
2. **`X43-0068-02` (`tools/libs/light/libxl_disk.c:1540`)** — `defect: medium`, `trigger under Qubes defaults: low`: `local_device_detach_cb` dereferences `aodev->dev->domid`, `aodev->dev->kind`, and `aodev->dev->devid` without checking `if (aodev->dev)` when `aodev->rc != 0`, crashing with a NULL pointer dereference if `libxl__device_from_disk` fails at `libxl_disk.c:1515` (before `aodev->dev = device;` at `1520`, while `libxl__prepare_ao_device` set `aodev->dev = NULL`). Unreached under Qubes defaults (`info->bootloader == NULL`) and dom0-only (`disk->vdev`/`disk->backend` are toolstack-controlled). Previously noted on `r44` in `work/XF44-0220/`.

## Notes on `scope.tsv` Reachability and Out-of-Chunk Observations
- **`scope.tsv` reachability check:** `scope.tsv` marks `tools/libs/light/libxl_disk.c` as class `G` because other parts of the file read guest/stubdom/driver-domain XenStore nodes or QMP replies. Within chunk `X43-0068` (`1496-1633`), none of the 7 functions read guest-writable `/local/domain/<id>/`, stubdom `device-model/<id>/`, or QMP replies directly: `libxl_device_disk_list`, `libxl_device_disk_list_free`, `libxl_device_disk_compare`, and `libxl_device_disk_merge` operate exclusively on dom0-only `/libxl/<domid>/device/{vbd,virtio-disk}` (`XS_PERM_NONE` for non-dom0, `libxl_create.c:878-901`) and dom0 JSON userdata; `libxl_device_disk_dm_needed` is a pure predicate over dom0 `d_config`; the macro wrappers in `1565-1568` delegate asynchronous XenStore interaction to helpers outside this chunk; and `libxl__device_disk_local_initiate_detach` / `local_device_detach_cb` execute on every Qubes domain create (`libxl_create.c:1465` -> `libxl__bootloader_run` -> `bootloader_callback`), but exit immediately at line `1511` (`!dls->diskpath`) with `aodev->rc == 0` because Qubes never sets `info->bootloader`.
- **Out-of-chunk caller observation (`tools/libs/light/libxl_disk.c:1456-1457`):** While tracing callers of `libxl__device_disk_local_initiate_detach`, confirmed that `libxl__device_disk_local_initiate_attach`'s `out:` error path calls `libxl__device_disk_local_initiate_detach(egc, dls)` (which synchronously invokes `local_device_detach_cb` -> `dls->callback` because `dls->diskpath == NULL`) and then calls `dls->callback(egc, dls, rc)` a second time on line `1457` (also bootloader-only and already noted in `work/XF44-0220/SUMMARY.md:20`).
- **Comparison with `r44` and newest upstream (`HEAD` `119f9b8f47`):** Lines `1496-1633` of `r43` are byte-identical to `r44:1830-1967` and upstream `HEAD:1830-1967`. Qubes patch `1002` touches only lines `59, 64, 65` of `libxl_disk.c`, outside this chunk.
- **No public submissions queued:** Both leads are non-security defects under Qubes defaults (bootloader unset) and are already recorded in the tracker (`work/XF44-0220/`).
