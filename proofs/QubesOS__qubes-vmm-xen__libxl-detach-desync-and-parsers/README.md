# libxl and libvirt: a net qube detach that leaves libvirt out of step, and two parser bugs (tracker only)

Sometimes the network backend in a net qube stops answering while you change the net qube of an AppVM. libvirt then keeps a network card that libxl has already removed. Every later attempt to set the net qube of that AppVM then fails at once, until the AppVM shuts down. The AppVM has no network meanwhile, so isolation holds: the impact is only that the setting can't be changed. This was checked live on Qubes OS 4.3.2 on 13 December 2026 ([f2-qubes-432-live.log](f2-qubes-432-live.log)).

The page also covers two smaller bugs in upstream Xen: the virtual disk name parser of libxl reads out of bounds, and a disk path lookup misses a check. Neither is reachable in a default Qubes OS 4.3.2. Both were checked with standalone sanitizer tests ([f3-f4-p2-asan.log](f3-f4-p2-asan.log)).

None of the three is a security bug, and none was sent upstream, because no user has reported them.

## 1. The net qube detach leaves libvirt out of step (`bug:mid`, tracker only)

The net qube stops `xl devd` and holds its VIF backend in `state=4` across `qvm-prefs <app> netvm ''`. A retry then hits the 20 s `LIBXL__FORCE_ON` escalation of libxl (`tools/libs/light/libxl_device.c:1184-1191, 1414-1419`). It wipes all three XenStore VIF trees, yet still returns `ERROR_TIMEDOUT`.

`libxlDomainDetachNetDevice()` in libvirt (`src/libxl/libxl_driver.c:3895-3919`) keeps the deleted NIC in `vm->def->nets`. So every later `qvm-prefs <app> netvm ...` call fails at once in `libxl_mac_to_device_nic()`, with `libvirtError: An error occurred, but the cause is unknown`, until the AppVM shuts down. The AppVM loses `eth0` (`Network is unreachable`), so isolation holds. No open user report on `QubesOS/qubes-issues` matches this.

The live run used a fresh AppVM (`domid 8`) and its own net qube (`domid 7`). In the log their names end in `-app` and `-net`, after a lab prefix.


| Step | Result |
|---|---|
| ping before the detach | `0%` loss |
| `xl devd` stopped in the net qube, backend held at `state=4`, attempt 1 | `10.22s`, XenStore intact |
| `xl devd` restarted, attempt 2 | `20.13s`, and `FORCE_ON` wipes the frontend, `/libxl` and backend XenStore trees |
| attempt 3 | `0.13s`, fails with `libvirt.libvirtError: An error occurred, but the cause is unknown` |

After the attempts, `xl network-list` is empty and all three XenStore VIF directories are gone, but `virsh domiflist` still shows `vif8.0`. Inside the AppVM, `eth0` is gone (`ping: connect: Network is unreachable`). `qvm-shutdown --wait --force` exits `0`, the `virtxend` PID `2480` is intact, and after the shutdown `qvm-prefs netvm ''` succeeds.

## 2. The virtual disk name parser reads out of bounds (`bug:low`, tracker only)

On upstream Xen `staging` (`fd1959f8f6f5`), `device_virtdisk_matches()` (`tools/libs/light/libxl_device.c:567`) calls `memcmp(virtpath, devtype, tl)` on strings shorter than `devtype`. On `""` that is a 3-byte heap-buffer-overflow read under ASan. `"xvd"` or `"sd"` leaves `*index_r == -1` and causes the undefined signed left shift `(-1) << 4` in `libxl__device_disk_dev_number()` (`libxl_device.c:624, 650`), while `"hd"` silently maps to `hdb`.

Unlike the first claim of the audit, `xl` can't chain this from `libxl_evenable_disk_eject()`, because `libxl_cdrom_insert()` first checks `!strcmp(disk->vdev, disks[i].vdev)` against the `/libxl` disks.

The test is standalone, with ASan and UBSan, built from `libxl_device.c:558-653`. With the upstream code, ASan reports `heap-buffer-overflow READ of size 3` on `""` (exit 1), and UBSan reports `left shift of negative value -1` on `"xvd"` (exit 1). Patched with `strncmp` and `if (*index_r < 0) return 0;`, it exits 0: `"xvd"`, `"sd"` and `"hd"` return `-1`, and valid names match.

## 3. `libxl__device_disk_find_local_path()` misses a `backend_domid` check (`bug:low`, tracker only)

On upstream Xen `staging` (`fd1959f8f6f5`), `libxl_disk.c:1668` checks only `disk->backend_domname != NULL`, not `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`. So a direct caller of the libxl API with a numeric `backend_domid` and `backend_domname == NULL`, and dom0 QEMU, can read `physical-device-path` from the writable backend directory of a driver domain.

This is unreachable in a default Qubes OS 4.3.2. HVM QEMU runs in Linux stubdomains and hits `libxl_dm.c:1652` before `find_local_path()`, and `libxlMakeDisk()` in libvirt sets `backend_domname`. It is also unreachable from `xl` config files, because `libxlu_disk` fills in `backend_domname` even for a numeric `backend=10`.

The test is standalone, with ASan and UBSan, built from `libxl_disk.c:1660-1738`. With the upstream code, `domid=10, domname=NULL` returns `/etc/shadow,format=raw`, and `domname=sys-usb` returns `(null)`. Patched with `|| disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, both return `(null)`, and a local disk of dom0 is unaffected.

## Environment and versions

- The live check ran on a fresh, private Qubes OS 4.3.2 test system in KVM, with KSM on in the host. It doesn't depend on timing or memory. Packages: `xen-libs-4.19.6-7.fc41.x86_64`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64` and `qubes-core-dom0-4.3.53-1.fc41.noarch`.
- The upstream checks used `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`, built with GCC `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`.

## Not covered

No patch for the net qube detach was deployed in dom0, in libvirt or libxl. The two upstream bugs were checked with standalone ASan and UBSan tests built from the exact functions of upstream `staging`, not in a full Xen daemon run.

## Files

| File | What it holds |
|---|---|
| [f2-qubes-432-live.log](f2-qubes-432-live.log) | the live check of the net qube detach on Qubes OS 4.3.2, and a check that libvirt and qubesd don't reach the disk eject code of libxl |
| [f3-f4-p2-asan.log](f3-f4-p2-asan.log) | the ASan and UBSan runs of bugs 2 and 3, and of one more check, on `staging` `fd1959f8f6f5` |

The first log checks that `libxl_evenable_disk_eject` isn't reached in `libvirt_driver_libxl.so` or `qubesd`. The second log also checks `sscanf` in `disk_eject_xswatch_callback`. Its runs of bugs 2 and 3 test `device_virtdisk_matches` and `libxl__device_disk_find_local_path`.

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
