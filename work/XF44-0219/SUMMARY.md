# Summary — XF44-0219 (`tools/libs/light/libxl_disk.c:1-1442`, tree r44)

## Counts
- **Functions audited:** 24 / 24 (`ledger_check.py` exit 0: `OK X44-0219 rows=24`)
- **clean:** 20
- **lead:** 4 (`disk_eject_xswatch_callback`, `libxl_evenable_disk_eject`, `cdrom_insert_stubdom_ejected`, `cdrom_insert_stubdom_disk_remove_cb`)
- **unreachable:** 0
- **not-built:** 0
- **Distinct leads in `FINDINGS.md`:** 4 (`X44-0219-01` through `X44-0219-04`)

## Leads by Confidence (defect / trigger under Qubes defaults)

1. **X44-0219-03** (`tools/libs/light/libxl_disk.c:1197`) — **NEW FINDING** (`defect: high`, `trigger under Qubes defaults: medium`)
   - *Summary:* Stubdom CD-ROM change (`cdrom_insert_stubdom_ejected` / `cdrom_insert_stubdom_disk_remove_cb`, introduced in Xen 4.20+ commit `a18b50614d`) starts async `cis->aodev` PV disk remove and add operations while the overall 40 s `cis->time` timer stays armed, and `cdrom_insert_done()` completes and destroys `ao` (freeing `cis` and `cis->aodev`) without canceling or waiting for `cis->aodev`. A compromised Linux stubdom delaying QMP replies until near the 40 s deadline and then stalling PV blkfront disconnect forces `cis->time` to free `cis` while `cis->aodev.backend_ds` watch/timer (and any hotplug child `aes`) remain registered on `CTX->etimes` / `CTX->watch_slots[]`, causing heap use-after-free and crash/corruption in dom0 `libxl` (including long-lived `virtxend` via `libvirt_driver_libxl.so`, which imports `libxl_cdrom_insert`).
   - *Upstream / r43:* Unfixed in newest upstream Xen `119f9b8f47`; absent in `r43` (Xen 4.19.6 rejected stubdom `cdrom-insert`).

2. **X44-0219-01** (`tools/libs/light/libxl_disk.c:108`) — **DUPLICATE of `EXP-U29-01` / `XEN-KITS-libxl-eject`** (`defect: high`, `trigger under Qubes defaults: low`)
   - *Summary:* `libxl_evenable_disk_eject()` uses `libxl__domain_device_frontend_path()` instead of `libxl__domain_device_libxl_path()` for `evg->be_ptr_path` and `dev`, regressing XSA-175 and XSA-178; guest/stubdom writes to `<frontend>/eject` produce NULL `vdev` (`SIGSEGV` in `xl` -> `libxl_cdrom_insert`) or attacker-chosen `backend_domid`.
   - *Upstream / r43:* Unfixed in newest upstream Xen `119f9b8f47`; identical in `r43`. Not called by Qubes default `virtxend`/`qubesd`.

3. **X44-0219-02** (`tools/libs/light/libxl_disk.c:55`) — **DUPLICATE of `EXP-U29-ver` Patch 2** (`defect: high`, `trigger under Qubes defaults: low`)
   - *Summary:* `disk_eject_xswatch_callback()` ignores `sscanf()` return value into uninitialized stack `backend_type` (UB/OOB read in `strcmp`), leaks `NOGC` `libxl_event` on `!backend` / read error, and uses `[a-z]` which truncates `"vbd3"` to `"vbd"` (misclassified as `PHY` under Qubes patch 1002).
   - *Upstream / r43:* Unfixed in newest upstream Xen `119f9b8f47`; identical in `r43`. Not called by Qubes default `virtxend`/`qubesd`.

4. **X44-0219-04** (`tools/libs/light/libxl_disk.c:91`) — **NEW FINDING** (`defect: high`, `trigger under Qubes defaults: low`)
   - *Summary:* `libxl_evenable_disk_eject()` zeroes `evg` with `memset(evg, 0, sizeof(*evg))` without calling `libxl__ev_xswatch_init(&evg->watch)` (which sets `slotnum = -1`). Because `libxl__ev_xswatch_isregistered()` tests `slotnum >= 0`, any `goto out` error before watch registration calls `libxl__evdisable_disk_eject()` -> `libxl__ev_xswatch_deregister()` on `slotnum == 0` with `w->path == NULL`, immediately crashing in `xs_unwatch()` (`tools/libs/store/xs.c:1249`: `strlen(NULL)`) and corrupting `CTX->watch_slots[0]`. Note: `EXP-U29-ver`'s Patch 2 added `devid < 0` and `!configured_vdev` `goto out` paths without fixing this missing init.
   - *Upstream / r43:* Unfixed in newest upstream Xen `119f9b8f47`; identical in `r43`. Not called by Qubes default `virtxend`/`qubesd`.

## Minor Non-Security Notes (dom0-only paths)
- `device_disk_add` (`libxl_disk.c:512`): return value of `libxl__device_generic_add()` is unchecked.
- `libxl__disk_from_xenstore` (`libxl_disk.c:593-599`): `tmp = xs_read(..., "colo-port", &len)` is not `free()`d after `atoi(tmp)`.
- `libxl_vdev_to_device_disk` (`libxl_disk.c:768-775`): early returns on `devid < 0` and `libxl__device_disk_get_path` error omit `GC_FREE`.
- `libxl_device_disk_getinfo` (`libxl_disk.c:828-830`): `out:` error path omits `GC_FREE` and leaves freed `diskinfo->backend` non-NULL.
- `cdrom_insert_stubdom_disk_add_cb` (`libxl_disk.c:1241`): logs `aodev->dev->domid` on `aodev->rc != 0`, where `aodev->dev` can be `NULL` if `device_disk_add` failed before line 522.

## Model Record
- All steps in this lane (sequential source audit, ledger classification, bug-class sweep, upstream/r43/tracker duplicate checks, variant search, and report writing): `ai-gateway/gemini/gemini-4-neon` (thinking xhigh; verified from `/srv/lanes/XF44-0219/out.jsonl`).
- No fix code or public submissions were written in this lane (source review only).
