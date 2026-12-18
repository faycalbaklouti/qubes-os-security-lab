# libxl: a guest's CD-ROM eject crashes the `xl` monitor in dom0, a regression of XSA-175 and XSA-178

An unprivileged HVM guest with an emulated CD-ROM drive, managed by upstream xl, can crash the xl process in dom0 that monitors it. The guest writes `"eject"` for its CD-ROM, and `xl` dereferences `NULL`. The guest also chooses the backend domid and type that the eject event carries (`backend_domid=99` in the API check below). This was shown live on Xen `staging` `fd1959f8f6f5`: the two patches fix it, and a `git revert` of the patches brings the crash back.

In default Qubes OS 4.3.2 the regression is present in the shipped `xen-libs-4.19.6-7.fc41` binary (`libxenlight.so.4.19.0`), but it is not reachable through `virtxend` (`libvirt-daemon-driver-libxl-10.5.0-3.fc41`) or `qubesd`, neither of which calls `libxl_evenable_disk_eject()`.

On 16 Dec 2026 the bug went to the Xen security team as a report without the patch series on this page, as the Xen Project asks when a contributor can't sign off a patch ([Stefano Stabellini on xen-devel](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html)). The report cites a new run on a later `staging`, in [the record of 15 Dec](../xenproject__xen__kits-2026-12-15/README.md). The team acknowledged it privately that day. No advisory or fix is public yet ([upstream status, 18 Dec](../../advisories/UPSTREAM-STATUS.md)).

## How the hardening was lost

Since Xen 4.11, `libxl_evenable_disk_eject()` in `tools/libs/light/libxl_disk.c` reads both the backend pointer (`evg->be_ptr_path`) and the configured device name (`evg->vdev`) from the guest-writable frontend directory (`/local/domain/<domid>/device/vbd/<devid>`), instead of the toolstack-owned `/libxl/<domid>/device/vbd/<devid>` directory. Commit `43a858403e9d` ("libxl: use libxl__device_kind to get device XS entry") called `libxl__domain_device_frontend_path()` instead of `libxl__domain_device_libxl_path()`. That directly reverted XSA-175 (`e4dccc73a36f`) and XSA-178 (`c69871a2fb26` and `62b4d4769ca3`).

In a default upstream `xl` setup for an HVM guest with a CD-ROM, the unprivileged guest owns `/local/domain/<domid>/device/vbd/<devid>` (`n<domid>,r0`), including the `backend` node. The frontend directory has no `dev` node, which leaves `evg->vdev == NULL`. When the guest writes `"eject"` to `device/vbd/<devid>/eject`, `xl` passes the event to `libxl_cdrom_insert()`. That function dereferences `NULL` in `strcmp(disk->vdev, disks[i].vdev)` (`libxl_disk.c:1012` on `staging`, `911` on `4.19.6`) and crashes the dom0 `xl` monitor process with `SIGSEGV`.

`xl_vmcontrol.c` calls `libxl_domain_unpause()` at line 1030, before `libxl_evenable_disk_eject()` at line 1065. If the guest writes `frontend/dev` in between, it also controls `disk->backend_domid`, which `cdrom_insert_ejected()` and `cdrom_insert_inserted()` use for dom0 XenStore writes.

## The patches

Patch 1 restores `libxl__domain_device_libxl_path()`. Patch 2 hardens the event further:

- It moves `NEW_EVENT()` after backend validation, which fixes a leak on read errors or removed devices.
- It parses `backend` into a local `uint32_t` and a zero-initialized buffer with `[a-z0-9]` (which fixes `"vbd3"` matching) and `%n` end-of-string checking.
- On a parse failure it logs an error and returns without emitting an event.
- It rejects `devid < 0` or a missing `configured_vdev` with `ERROR_INVAL`.

## Live results on `staging` `fd1959f8f6f5`

Arm 1 is the baseline, arm 2 has both patches, and arm 3 is a `git revert` of both patches.

A guest spoofs `backend` and writes `eject`, against a live `xl`:

| Arm | Result |
|---|---|
| 1, baseline | `xl[1970]: segfault at 0 ... in libc.so.6`, monitor dead |
| 2, patched | monitor alive, 0 segfaults, `/libxl` and backend `params` cleanly emptied, `/local/domain/99` untouched |
| 3, reverted | `xl[3400]: segfault at 0 ... in libc.so.6`, monitor dead |

Arms 1 and 3 print `XL_MONITOR_STATUS=DEAD_CRASHED`, and arm 2 prints `XL_MONITOR_STATUS=ALIVE (pid=4404)`.

The live `libxl_evenable_disk_eject` API check (`eject_check`):

| Arm | Result |
|---|---|
| 1, baseline | `invalid_vdev` rc=0; missing `hdd` rc=0; spoofed event `backend_domid=99 backend=qdisk vdev=(null)` |
| 2, patched | `invalid_vdev` rejected (`ERROR_INVAL`); missing `hdd` rejected (`ERROR_INVAL`); spoofed event ignored (`backend_domid=0 backend=qdisk vdev=hdc`); malformed `NOT_MATCHING` logged and dropped; `vbd3` parsed as `backend=tap` |
| 3, reverted | `invalid_vdev` rc=0; missing `hdd` rc=0; spoofed event `backend_domid=99 backend=qdisk vdev=(null)` |

sha256 of `libxenlight.so.4.23.0`:

- arm 1: `283d2a72...24c8d`
- arm 2: `31bbd66f...d2dc7`
- arm 3: `283d2a72...24c8d`, bit-for-bit identical to arm 1

## Must keep working, checked live on arm 2 (`31bbd66f...`)

- A normal `xl cd-insert` on a running HVM guest: `xl cd-insert hvm-cd-test hdc /tmp/cd2.iso` gave `CD_INSERT_RC=0`, `libxl=aio:/tmp/cd2.iso be=aio:/tmp/cd2.iso`.
- A normal `xl cd-eject` on a running HVM guest: `xl cd-eject hvm-cd-test hdc` gave `CD_EJECT_RC=0`, `libxl=[] be=[]`.
- A benign guest-initiated CD-ROM eject, where the guest writes `eject` with unmodified `frontend/backend`: `XL_MONITOR_AFTER_BENIGN_EJECT=ALIVE`, `libxl=[] be=[]`.
- A clean `xl` monitor exit on domain teardown, `xl destroy hvm-cd-test`: `XL_MONITOR_AFTER_DESTROY=EXITED_CLEANLY`.
- An HVM guest created with an empty CD-ROM, `disk = [ ",raw,hdc:cdrom,r" ]` -> `xl create` + `xl cd-insert`: `EMPTY_CD_CREATE_RC=0`, `dev=hdc`, `EMPTY_CD_XL_MONITOR=ALIVE`, `EMPTY_CD_INSERT_RC=0`.
- An HVM guest created with a `phy:` loopback CD-ROM, `disk = [ "phy:/dev/loop0,hdc:cdrom,r" ]` -> `xl create` + `xl cd-eject`: `PHY_CD_CREATE_RC=0`, `PHY_CD_XL_MONITOR=ALIVE`, `PHY_CD_EJECT_RC=0`.

## Environment and versions

- Upstream `xen.git` `staging`: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`), compiled with `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0` (`-Werror`).
- Live test VM: nested KVM QEMU (`-machine q35,accel=kvm,kernel-irqchip=split -cpu host,+vmx -smp 4 -m 4096`), Ubuntu 24.04.5 LTS dom0 (`Linux 6.8.0-147-generic`).
- Shipped Qubes OS 4.3.2 reachability check: a nested Qubes OS 4.3.2 dom0 with `xen-libs-4.19.6-7.fc41.x86_64`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64` and `qubes-core-dom0-4.3.53-1.fc41.noarch`.
- KSM was on at L0 under both test VMs. No result here depends on timing or memory.
- Public XSA check (2026-12-13): published advisories up to XSA-551 did not cover this regression. XSAs 533, 534, and 536-541 were opaque preleased embargoed placeholders releasing 2026-12-15 12:00 UTC, so upstream mailing was to wait until after 2026-12-15 13:00 UTC.

## What was not covered

No cross-domain exploit chain was built, no bare-metal Xen host was booted with `staging`, and HVM stubdomain CD-ROM changing (`a18b50614d`) was inspected in source rather than run in a stubdomain guest. The default Qubes OS 4.3.2 reachability check used `nm -D /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` and the `qubesd` source.

## Files

- `0001-libxl-read-disk-eject-backend-pointer-and-vdev-from-.patch`: patch 1, which restores `libxl__domain_device_libxl_path()`.
- `0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch`: patch 2, which fixes `sscanf`, `"vbd3"`, the `NEW_EVENT` leak, `devid < 0` and a missing `configured_vdev`.
- `arm1-live.log`: the arm 1 baseline live HVM guest run (`xl` `segfault at 0`).
- `arm2-live-final.log`: the arm 2 patched live HVM guest run, plus all 6 must-keep-working checks.
- `arm3-live.log`: the arm 3 reverted (`git revert`) live HVM guest run (`xl` `segfault at 0` returns).
- `*-api-check.log`, the only file of that name here: the live `libxl_evenable_disk_eject` API check on all three arms, and the patch 2 checks of malformed input and `vbd3` (`xl create -e -p`).
- `test-in-dom0.sh`, `eject_check.c`: the minimal defensive test scripts.

Models used: finding by a model the records don't name, patches by Gemini 4 Neon after Claude Opus 5.5 declined, verification and live tests by Gemini 4 Neon after Claude Fable 5.2 declined, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
