# Nested Xen Three-Arm Proof: `libxl_evenable_disk_eject()` XSA-175/XSA-178 Regression

## Summary

Since Xen 4.11, `libxl_evenable_disk_eject()` in `tools/libs/light/libxl_disk.c` reads both the backend pointer (`evg->be_ptr_path`) and the configured device name (`evg->vdev`) from the guest-writable frontend directory (`/local/domain/<domid>/device/vbd/<devid>`) instead of the toolstack-owned `/libxl/<domid>/device/vbd/<devid>` directory. Commit `43a858403e9d` ("libxl: use libxl__device_kind to get device XS entry") called `libxl__domain_device_frontend_path()` instead of `libxl__domain_device_libxl_path()`, directly reverting XSA-175 (`e4dccc73a36f`) and XSA-178 (`c69871a2fb26` and `62b4d4769ca3`).

In a default upstream `xl` setup for an HVM guest with a CD-ROM, the unprivileged guest owns `/local/domain/<domid>/device/vbd/<devid>` (`n<domid>,r0`), including the `backend` node, and the frontend directory has no `dev` node, leaving `evg->vdev == NULL`. When the guest writes `"eject"` to `device/vbd/<devid>/eject`, `xl` passes the event to `libxl_cdrom_insert()`, which dereferences `NULL` in `strcmp(disk->vdev, disks[i].vdev)` (`libxl_disk.c:1012` on `staging`, `911` on `4.19.6`) and crashes the dom0 `xl` monitor process with `SIGSEGV`. If the guest writes `frontend/dev` before `libxl_evenable_disk_eject()` runs (`xl_vmcontrol.c` calls `libxl_domain_unpause()` at line 1030 before `libxl_evenable_disk_eject()` at line 1065), the guest also controls `disk->backend_domid` used by `cdrom_insert_ejected()` and `cdrom_insert_inserted()` for dom0 XenStore writes.

In default Qubes OS 4.3.2, the regression is present in the shipped `xen-libs-4.19.6-7.fc41` binary (`libxenlight.so.4.19.0`), but it is not reachable through `virtxend` (`libvirt-daemon-driver-libxl-10.5.0-3.fc41`) or `qubesd`, neither of which calls `libxl_evenable_disk_eject()`.

The two-patch series restores `libxl__domain_device_libxl_path()` in patch 1, and in patch 2 moves `NEW_EVENT()` after backend validation (fixing a leak on read errors or removed devices), parses `backend` into a local `uint32_t` and zero-initialized buffer with `[a-z0-9]` (fixing `"vbd3"` matching) and `%n` end-of-string checking, logs an error and returns without emitting an event on parse failure, and rejects `devid < 0` or missing `configured_vdev` with `ERROR_INVAL`.

## Environment and Versions

- Upstream `xen.git` `staging`: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`), compiled with `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0` (`-Werror`).
- Live test VM: nested KVM QEMU (`-machine q35,accel=kvm,kernel-irqchip=split -cpu host,+vmx -smp 4 -m 4096`), Ubuntu 24.04.5 LTS dom0 (`Linux 6.8.0-147-generic`), KSM on at L0.
- Shipped Qubes OS 4.3.2 reachability check: nested Qubes OS 4.3.2 dom0 (KSM on at L0), `xen-libs-4.19.6-7.fc41.x86_64`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`.
- Public XSA check (2026-12-13): published advisories up to XSA-551 do not cover this regression; XSAs 533, 534, and 536-541 are opaque preleased embargoed placeholders releasing 2026-12-15 12:00 UTC, so upstream mailing waits until after 2026-12-15 13:00 UTC.

## Three-Arm Live Results (`staging` `fd1959f8f6f5`)

| Arm | `libxenlight.so.4.23.0` sha256 | Guest spoofed `backend` + `eject` against live `xl` | Live `libxl_evenable_disk_eject` API check (`eject_check`) |
|---|---|---|---|
| Arm 1: Baseline (`fd1959f8f6f5`) | `283d2a72...24c8d` | `xl[1970]: segfault at 0 ... in libc.so.6` (`XL_MONITOR_STATUS=DEAD_CRASHED`) | `invalid_vdev` rc=0; missing `hdd` rc=0; spoofed event `backend_domid=99 backend=qdisk vdev=(null)` |
| Arm 2: Patched (`fd1959f8f6f5` + 2 patches) | `31bbd66f...d2dc7` | `XL_MONITOR_STATUS=ALIVE (pid=4404)`, 0 segfaults, `/libxl` and backend `params` cleanly emptied, `/local/domain/99` untouched | `invalid_vdev` rejected (`ERROR_INVAL`); missing `hdd` rejected (`ERROR_INVAL`); spoofed event ignored (`backend_domid=0 backend=qdisk vdev=hdc`); malformed `NOT_MATCHING` logged and dropped; `vbd3` parsed as `backend=tap` |
| Arm 3: Reverted (`git revert` of both patches) | `283d2a72...24c8d` (bit-for-bit identical to Arm 1) | `xl[3400]: segfault at 0 ... in libc.so.6` (`XL_MONITOR_STATUS=DEAD_CRASHED`) | `invalid_vdev` rc=0; missing `hdd` rc=0; spoofed event `backend_domid=99 backend=qdisk vdev=(null)` |

## Must-Keep-Working Regression List (Checked Live on Arm 2)

| Behaviour | Check run on Arm 2 (`31bbd66f...`) | Result |
|---|---|---|
| Normal `xl cd-insert` on a running HVM guest | `xl cd-insert hvm-cd-test hdc /tmp/cd2.iso` | `CD_INSERT_RC=0`, `libxl=aio:/tmp/cd2.iso be=aio:/tmp/cd2.iso` |
| Normal `xl cd-eject` on a running HVM guest | `xl cd-eject hvm-cd-test hdc` | `CD_EJECT_RC=0`, `libxl=[] be=[]` |
| Benign guest-initiated CD-ROM eject | Guest writes `eject` with unmodified `frontend/backend` | `XL_MONITOR_AFTER_BENIGN_EJECT=ALIVE`, `libxl=[] be=[]` |
| Clean `xl` monitor exit on domain teardown | `xl destroy hvm-cd-test` | `XL_MONITOR_AFTER_DESTROY=EXITED_CLEANLY` |
| HVM guest created with an empty CD-ROM | `disk = [ ",raw,hdc:cdrom,r" ]` -> `xl create` + `xl cd-insert` | `EMPTY_CD_CREATE_RC=0`, `dev=hdc`, `EMPTY_CD_XL_MONITOR=ALIVE`, `EMPTY_CD_INSERT_RC=0` |
| HVM guest created with a `phy:` loopback CD-ROM | `disk = [ "phy:/dev/loop0,hdc:cdrom,r" ]` -> `xl create` + `xl cd-eject` | `PHY_CD_CREATE_RC=0`, `PHY_CD_XL_MONITOR=ALIVE`, `PHY_CD_EJECT_RC=0` |

## Untested Scope

Defensive verification only. No cross-domain exploit chain was built, no bare-metal Xen host was booted with `staging`, and HVM stubdomain CD-ROM changing (`a18b50614d`) was inspected in source rather than run in a stubdomain guest. Default Qubes OS 4.3.2 non-reachability was verified via `nm -D /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` and `qubesd` source inspection.

## Artifacts

- `0001-libxl-read-disk-eject-backend-pointer-and-vdev-from-.patch`: Patch 1 restoring `libxl__domain_device_libxl_path()`
- `0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch`: Patch 2 fixing `sscanf`, `"vbd3"`, `NEW_EVENT` leak, `devid < 0`, and missing `configured_vdev`
- `arm1-live.log`: Arm 1 baseline live HVM guest run (`xl` `segfault at 0`)
- `arm2-live-final.log`: Arm 2 patched live HVM guest run plus all 6 must-keep-working regression checks
- `arm3-live.log`: Arm 3 reverted (`git revert`) live HVM guest run (`xl` `segfault at 0` returns)
- `three-arm-api-check.log`: 3-arm live `libxl_evenable_disk_eject` API and Patch 2 malformed/`vbd3` checks (`xl create -e -p`)
- `test-in-dom0.sh`, `eject_check.c`: Minimal defensive test scripts
