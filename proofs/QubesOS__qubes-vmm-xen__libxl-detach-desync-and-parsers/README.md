# Independent Verification: `libxl` Detach Desync and Upstream Parser Hardening (Tracker-Only)

## Summary

This proof records independent verification of three non-security bugs in `libxl` and `libvirt`:

1. NetVM detach desync (`bug:mid`, tracker-only): When a NetVM stops `xl devd` and holds its VIF backend in `state=4` across `qvm-prefs <app> netvm ''`, a retry hits `libxl`'s 20 s `LIBXL__FORCE_ON` escalation (`tools/libs/light/libxl_device.c:1184-1191, 1414-1419`), which wipes all three XenStore VIF trees yet still returns `ERROR_TIMEDOUT`. `libvirt`'s `libxlDomainDetachNetDevice()` (`src/libxl/libxl_driver.c:3895-3919`) keeps the deleted NIC in `vm->def->nets`, causing every later `qvm-prefs <app> netvm ...` call to fail immediately in `libxl_mac_to_device_nic()` (`libvirtError: An error occurred, but the cause is unknown`) until the AppVM shuts down. On the data plane, the AppVM loses `eth0` (`Network is unreachable`), so isolation holds and the impact is control-plane availability only. Zero open user reports match this on `QubesOS/qubes-issues`.
2. Virtual disk name parser OOB read and shift UB (`bug:low`, tracker-only): On upstream Xen `staging` (`fd1959f8f6f5`), `device_virtdisk_matches()` (`tools/libs/light/libxl_device.c:567`) calls `memcmp(virtpath, devtype, tl)` on strings shorter than `devtype`, triggering a 3-byte ASan heap-buffer-overflow read on `""`. Passing `"xvd"` or `"sd"` leaves `*index_r == -1` and causes `(-1) << 4` signed left-shift UB in `libxl__device_disk_dev_number()` (`libxl_device.c:624, 650`), while `"hd"` silently maps to `hdb`. Unlike the initial audit claim, `xl` cannot chain this from `libxl_evenable_disk_eject()` because `libxl_cdrom_insert()` checks `!strcmp(disk->vdev, disks[i].vdev)` against `/libxl` disks first.
3. Missing `backend_domid` check in `libxl__device_disk_find_local_path()` (`bug:low`, tracker-only): On upstream Xen `staging` (`fd1959f8f6f5`), `libxl_disk.c:1668` checks only `disk->backend_domname != NULL` instead of `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, allowing a direct `libxl` API caller with numeric `backend_domid` and `backend_domname == NULL` (and dom0 QEMU) to read `physical-device-path` from a driver domain's writable backend directory. Unreachable in default Qubes OS 4.3.2 (HVM QEMU runs in Linux stubdomains, hitting `libxl_dm.c:1652` before `find_local_path()`, and `libvirt`'s `libxlMakeDisk()` sets `backend_domname`), and unreachable from `xl` config files (`libxlu_disk` populates `backend_domname` even for numeric `backend=10`).

## Environment and Versions

- Live Qubes OS 4.3.2 verification: fresh private nested Qubes OS 4.3.2 lab (KSM on at L0), `xen-libs-4.19.6-7.fc41.x86_64`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`.
- Upstream `xen.git` `staging` verification: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`, compiled with GCC `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`.

## Verification Results

| Item | Test run | Observed result |
|---|---|---|
| NetVM detach desync (live Qubes 4.3.2) | Fresh `e2e-u29ver-app` (`domid 8`) + `e2e-u29ver-net` (`domid 7`); ping before detach `0%` loss; stop `xl devd` + hold `state=4`; attempt 1 (`10.22s`, XenStore intact), restart `xl devd`, attempt 2 (`20.13s`, `FORCE_ON` wipes FE/`/libxl`/BE XenStore), attempt 3 (`0.13s`) | `xl network-list` empty and all three XenStore VIF dirs absent; `virsh domiflist` still shows `vif8.0`; attempt 3 fails with `libvirt.libvirtError: An error occurred, but the cause is unknown`; inside AppVM `eth0` is gone (`ping: connect: Network is unreachable`); `qvm-shutdown --wait --force` exits `0`, `virtxend` PID `2480` intact, post-shutdown `qvm-prefs netvm ''` succeeds |
| `device_virtdisk_matches` OOB/UB (`staging` `fd1959f`) | Standalone ASan/UBSan test extracted directly from `libxl_device.c:558-653` | Baseline: ASan `heap-buffer-overflow READ of size 3` on `""` (exit 1) and UBSan `left shift of negative value -1` on `"xvd"` (exit 1). Patched (`strncmp` + `if (*index_r < 0) return 0;`): exit 0, `"xvd"`/`"sd"`/`"hd"` return `-1`, valid names match |
| `libxl__device_disk_find_local_path` (`staging` `fd1959f`) | Standalone ASan/UBSan test extracted directly from `libxl_disk.c:1660-1738` | Baseline: `domid=10, domname=NULL` returns `/etc/shadow,format=raw`; `domname=sys-usb` returns `(null)`. Patched (`|| disk->backend_domid != LIBXL_TOOLSTACK_DOMID`): both return `(null)`, dom0 local disk unaffected |

## Untested Scope

None of these three items were sent upstream (all are non-security bugs without open user reports). For the NetVM detach desync, no `libvirt`/`libxl` patch was deployed on dom0. The two upstream parser/hardening bugs were verified with standalone ASan/UBSan tests compiled from exact upstream `staging` functions rather than a full Xen daemon run.

## Artifacts

- `f2-qubes-432-live.log`: Verbatim live Qubes OS 4.3.2 verification of the NetVM detach desync and non-reachability of libxl_evenable_disk_eject in `libvirt_driver_libxl.so` / `qubesd`
- `f3-f4-p2-asan.log`: Verbatim ASan/UBSan runs for device_virtdisk_matches, libxl__device_disk_find_local_path, and the disk_eject_xswatch_callback `sscanf` check on `staging` `fd1959f8f6f5`
