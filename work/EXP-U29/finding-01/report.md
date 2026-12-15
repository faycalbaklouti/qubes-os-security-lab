# Finding 01: XSA-175/XSA-178 Regression in `libxl_evenable_disk_eject()` (Guest-Controlled Backend Path, NULL `vdev` Crash, and Uninitialized Stack Read)

## Summary
Since Xen 4.11, `libxl_evenable_disk_eject()` reads both the backend pointer (`evg->be_ptr_path`) and the configured device name (`evg->vdev`) from the guest-writable frontend directory (`/local/domain/<domid>/device/vbd/<devid>`) instead of the toolstack-owned `/libxl/<domid>/device/vbd/<devid>` directory. This directly reverts the XSA-175 fix (`e4dccc73a36f`) and XSA-178 fix (`c69871a2fb26` / `62b4d4769ca3`).

Additionally, `disk_eject_xswatch_callback()` leaves `char backend_type[BACKEND_STRING_SIZE+1]` uninitialized on the stack and ignores the return value of `sscanf()`.

- Component / Version: Xen `libxl` (`tools/libs/light/libxl_disk.c:21-134`, `861-941`); present in shipped Qubes OS 4.3.2 `xen-libs-4.19.6-7.fc41.x86_64` (`qubes-vmm-xen` `9a0e6ec386ae`) and upstream `xen.git` `staging` `fd1959f8f6f5`.
- Root Cause Commit: `43a858403e9d0ce8c8282e3baade4b8e29c03b54` (2018-01-24, "libxl: use libxl__device_kind to get device XS entry") replaced `GCSPRINTF("%s/device/vbd/%d", libxl__xs_libxl_path(gc, domid), devid)` with `libxl__domain_device_frontend_path(gc, domid, devid, LIBXL__DEVICE_KIND_VBD)` instead of `libxl__domain_device_libxl_path()`.
- Attacker / Boundary: Unprivileged guest (or HVM stubdomain) -> dom0 toolstack (`xl` or any `libxl` consumer calling `libxl_evenable_disk_eject()`).
- Affected Configuration:
  - Upstream Xen (`xl`): Default for any HVM guest with a CD-ROM (`tools/xl/xl_vmcontrol.c:1027,1115`).
  - Qubes OS 4.3.2: Present in the shipped `libxenlight.so.4.19.0` binary, but not reachable through default Qubes `virtxend` (`libvirt-10.5.0-3`) or `qubesd`, because neither calls `libxl_evenable_disk_eject()`. This is an upstream Xen security regression (HIGH in upstream Xen `xl`), not a default-Qubes QSB.
- Evidence Tier: Live nested Qubes OS 4.3.2 dom0 (`xen-libs-4.19.6-7.fc41`, KSM on at L0) before/after proof + ASan/UBSan `libxl_cdrom_insert()` NULL-dereference SIGSEGV proof + Valgrind 3.25.1 uninitialized-stack-read proof (before/after).

## Mechanism
1. In `libxl_evenable_disk_eject()` (`libxl_disk.c:108-117` in 4.19.6; `107-116` in `staging`):
   - `libxl_path` resolves to `/local/domain/<domid>/device/vbd/<devid>`, whose ACL is `(n<domid>, r<backend_domid>)` (owned by the guest, verified in `raw-u29/xs-dump-2.txt`).
   - `evg->be_ptr_path` becomes `<frontend>/backend`, which the guest can overwrite before writing `<frontend>/eject = "eject"`.
   - `configured_vdev` is read from `<frontend>/dev`, which normally does not exist in the frontend directory. `libxl__xs_read_checked()` returns `0` with `configured_vdev == NULL`, and `libxl__strdup(NOGC, NULL)` sets `evg->vdev = NULL` (or a guest-supplied string if the guest creates `<frontend>/dev`).
2. When the guest writes `"eject"` to `<frontend>/eject`, `disk_eject_xswatch_callback()` (`libxl_disk.c:21-79`):
   - Reads `backend` from `<frontend>/backend` and parses `backend_domid` and `backend_type` with unchecked `sscanf()`.
   - If the guest wrote `/local/domain/7/backend/qdisk/12/51840`, the delivered `LIBXL_EVENT_TYPE_DISK_EJECT` carries spoofed `backend_domid=7` and `backend=qdisk`.
   - If the guest wrote a non-matching string (`"NOT_MATCHING"`), `sscanf()` leaves `backend_type[6]` uninitialized on the stack and `strcmp(backend_type, ...)` reads uninitialized stack bytes.
   - Copies `evg->vdev` (`NULL`) into `ev->u.disk_eject.disk.vdev`.
3. In `tools/xl/xl_vmcontrol.c:1113-1115`, `xl` passes `&event->u.disk_eject.disk` directly to `libxl_cdrom_insert()`. For an HVM domain with a CD-ROM, `libxl_cdrom_insert()` reaches `libxl_disk.c:911`:
   `if (disks[i].is_cdrom && !strcmp(disk->vdev, disks[i].vdev))`
   and crashes immediately with `SIGSEGV` (`strcmp(NULL, ...)`).

## Proof of Reproduction
1. Live Qubes OS 4.3.2 (`xen-libs-4.19.6-7.fc41`, `poc/eject-demo.log`):
   - `e2e-u29-app` (domid 12) has `xvdi` (`devid=51840`) attached from `sys-usb` (domid 10). Root inside `e2e-u29-app` writes `/local/domain/12/device/vbd/51840/backend = /local/domain/7/backend/qdisk/12/51840` and `eject = eject`.
   - BEFORE (shipped `/usr/lib64/libxenlight.so.4.19.0`, sha256 `f381f71a...`):
     `RESULT: DISK_EJECT for domid 12: backend_domid=7 backend=qdisk vdev=(null) is_cdrom=1`
   - AFTER (same 4.19.6 + Qubes tree with 1-line fix, sha256 `d8f3f96b...`):
     `RESULT: DISK_EJECT for domid 12: backend_domid=10 backend=phy vdev=xvdi is_cdrom=1`
2. ASan/UBSan HVM `libxl_cdrom_insert()` crash (`poc/asan-and-valgrind-stock.log`, `poc/asan-fix2-verify.log`):
   - BEFORE (stock ASan/UBSan): `EVENT: domid=12 backend_domid=7 backend=qdisk vdev=(null)` -> `libxl_disk.c:911:35: runtime error: null pointer passed as argument 1` -> `AddressSanitizer: SEGV on unknown address 0x000000000000 in strcmp` (exit 1).
   - AFTER (patched ASan/UBSan): `EVENT: domid=12 backend_domid=10 backend=phy vdev=hdc` -> passes line 911 cleanly, `libxl_cdrom_insert returned cleanly rc=-15 (NO CRASH)` (exit 0).
3. Valgrind 3.25.1 uninitialized stack read (`poc/asan-and-valgrind-stock.log`, `poc/valgrind-fix2-verify.log`):
   - BEFORE: `Conditional jump or move depends on uninitialised value(s)` in `strcmp` / `disk_eject_xswatch_callback`, `ERROR SUMMARY: 6 errors from 6 contexts` (exit 42).
   - AFTER: `ERROR SUMMARY: 0 errors from 0 contexts` (exit 0).

## Patch & Disposition
- Two-patch anonymous `[RFC PATCH]` series on `xen.git` `staging` `fd1959f8f6f5` (verified `git apply --check --whitespace=error-all`):
  - `patch/0001-libxl-read-disk-eject-backend-pointer-and-vdev-from-.patch` (restores `libxl__domain_device_libxl_path()`, `Fixes: 43a858403e9d`).
  - `patch/0002-libxl-validate-sscanf-and-configured-vdev-in-disk-ej.patch` (zero-initializes `backend_type`, checks `sscanf(...) != 2`, rejects missing `configured_vdev` with `ERROR_INVAL`).
- Mail kit staged in `finding-01/kit/` with judge-queue manifest `JUDGE-QUEUE/items/EXP-U29-xen-libxl-disk-eject.json`.
