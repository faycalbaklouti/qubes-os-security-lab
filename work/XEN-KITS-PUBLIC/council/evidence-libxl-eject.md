# Evidence for the libxl eject report (XEN-KITS-libxl-eject)

## Run on staging fd1959f8f6f5 tools (tracker commit 6ff890d, proofs/xenproject__xen__libxl-disk-eject-libxl-path/arm1-live.log)
11:--- [2] XenStore permissions on frontend vs /libxl ---
18:/libxl/3/device/vbd/5632/frontend = "/local/domain/3/device/vbd/5632"   (n0)
19:/libxl/3/device/vbd/5632/backend = "/local/domain/0/backend/qdisk/3/5632"   (n0)
21:/libxl/3/device/vbd/5632/frontend-id = "3"   (n0)
26:/libxl/3/device/vbd/5632/dev = "hdc"   (n0)
29:/libxl/3/device/vbd/5632/device-type = "cdrom"   (n0)
33:--- [3] Unprivileged HVM guest overwrites its own frontend/backend and writes eject ---
34:crw-------    1 0        0          10, 259 Dec 13 15:41 /dev/xen/xenbus\n/usr/bin/xenstore-write\n/usr/bin/xenstore-read\nGUEST_WROTE_BACKEND=/local/domain/99/backend/qdisk/3/5632\nGUEST_WROTE_EJECT=1\nEXIT_RC=0
36:XL_MONITOR_STATUS=DEAD_CRASHED (was pid=1970)
37:dmesg segfault lines:
38:[  305.729406] xl[1970]: segfault at 0 ip 000078a1ea19b436 sp 00007ffc696a5b18 error 4 in libc.so.6[78a1ea028000+189000] likely on CPU 2 (core 0, socket 0)
42:/local/domain/99 check (must not exist): xenstore-ls: xs_directory (/local/domain/99): No such file or directory

arm2-live-final.log (same folder): with the /libxl path restored, "XL_MONITOR_STATUS=ALIVE", and the regression list (xl cd-insert, xl cd-eject, a benign guest eject, xl destroy, empty and phy: CD-ROMs) passed. arm3-live.log: the fix reverted, segfault again.
That run was done by another lane (finding and verification by Gemini 4 Neon). This report's writer re-read the code at staging 3ddf525d3708 but didn't re-run it.

## Source at staging 3ddf525d3708
tools/libs/light/libxl_disk.c:80-133 libxl_evenable_disk_eject(): `libxl_path = libxl__domain_device_frontend_path(...)` (lines 107-108), `evg->be_ptr_path = "<libxl_path>/backend"` (109), `"%s/dev"` read from libxl_path (112-113), `evg->vdev = libxl__strdup(NOGC, configured_vdev)` (116).
tools/libs/light/libxl_disk.c:21-78 disk_eject_xswatch_callback(): reads evg->be_ptr_path, sscanf "/local/domain/%d/backend/%[a-z]/..." into disk->backend_domid and the backend type, `disk->vdev = libxl__strdup(NOGC, evg->vdev)`.
tools/libs/light/libxl_disk.c:1010-1013 libxl_cdrom_insert(): `!strcmp(disk->vdev, disks[i].vdev)` for each CD-ROM.
tools/xl/xl_vmcontrol.c:1029-1030 libxl_domain_unpause() before 1063-1068 libxl_evenable_disk_eject(); 1167-1170 DISK_EJECT -> libxl_cdrom_insert(ctx, domid, &event->u.disk_eject.disk, NULL). Function create_domain() starts at line 690.
XSA-175 fix e4dccc73a36f: added be_ptr_path under libxl__xs_libxl_path() for the eject watch. 43a858403e9d (2018, "libxl: use libxl__device_kind to get device XS entry", first in RELEASE-4.11.0) replaced it with libxl__domain_device_frontend_path(). stable-4.19 to 4.22 have the same code.
libvirt's libxl driver doesn't call libxl_evenable_disk_eject() (nm -D of libvirt_driver_libxl.so in the earlier run).
