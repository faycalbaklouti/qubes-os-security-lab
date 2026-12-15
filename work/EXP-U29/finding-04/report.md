# Finding 04: `libxl__device_disk_find_local_path()` Checks `backend_domname` Instead of `backend_domid`

## Summary
`libxl__device_disk_find_local_path()` (`tools/libs/light/libxl_disk.c:1327-1405` in 4.19.6; `1660-1738` in `staging`) intends to refuse local path lookup for driver-domain disks (`/* No local paths for driver domains */`), but checks only `if (disk->backend_domname != NULL)` (`line 1335` / `staging:1668`) and does not check `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`.

If a caller populates `disk->backend_domid` for a driver domain while leaving `disk->backend_domname == NULL` (for example, any `libxl_device_disk` reconstructed from XenStore by `libxl__disk_from_xenstore()`, or a direct `libxl` API caller), `libxl__device_disk_find_local_path()` treats the disk as local. When `disk->script != NULL && guest_domid != INVALID_DOMID` (or `TAP`), it reads `/local/domain/<backend_domid>/backend/vbd/<guest>/<devid>/physical-device-path` from the driver domain's writable backend XenStore directory and returns that untrusted string to `libxl_dm.c:1912`, which interpolates it directly into dom0 QEMU's `-drive file=%s,format=%s` argument (`libxl_dm.c:1937`).

- Component / Version: Xen `libxl` (`tools/libs/light/libxl_disk.c:1335` / `staging:1668`); present in `xen-libs-4.19.6-7.fc41` and `xen.git` `staging` `fd1959f8f6f5`.
- Affected Configuration: Not reachable in default Qubes OS 4.3.2 because Qubes runs HVM QEMU inside Linux stubdomains (`libxl_dm.c:1893` takes the stubdomain branch and never calls `libxl__device_disk_find_local_path()`), and `libvirt`'s `libxlMakeDisk()` sets `x_disk->backend_domname = g_strdup(l_disk->domain_name)`. Affects upstream Xen or custom `libxl` callers running dom0 QEMU with numeric `backend_domid`.
- Severity: Low (upstream Xen defense-in-depth hardening; unreachable in default Qubes OS).
- Evidence Tier: Real ASan/UBSan harness against `libxenlight.a` (`poc/asan-find-local-path.log`).

## Verbatim Harness Proof (`poc/asan-find-local-path.log`)
With `/local/domain/10/backend/vbd/12/51840/physical-device-path = "/etc/shadow,format=raw"`:
- `find_local_path(backend_domid=10, backend_domname=NULL, script=qubes-block) => /etc/shadow,format=raw`
- `find_local_path(backend_domid=10, backend_domname=sys-usb, script=qubes-block) => (null)`

## Patch & Disposition
Minimal 2-line patch in `patch/0001-libxl-check-backend_domid-in-libxl__device_disk_find.patch` (adds `|| disk->backend_domid != LIBXL_TOOLSTACK_DOMID`; verified `git apply --check --whitespace=error-all` on `xen-staging` `fd1959f8f6f5`). Marked `tracker-only`.
