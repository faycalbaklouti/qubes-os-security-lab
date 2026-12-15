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

## Rerun on 15 December (this report's writer, Claude Opus 5.5; logs/w5/libxl_stockn-* in the new folder)
Xen staging e1b61f9f54f7 release build; dom0 image with xl and libxl built from staging fd1959f8f6f5
(libxenlight.so.4.23.0 sha256 3cd3c5b3...). `xl create -p` of an HVM guest with `disk = [ "file:/tmp/cd1.iso,hdc:cdrom,r" ]`;
the frontend nodes were written from dom0 (the guest owns them, `n1,r0`).
domid=1 xl_monitor_pid=1041
/local/domain/1/device/vbd/5632/backend = "/local/domain/0/backend/qdisk/1/5632"   (n1,r0)
/libxl/1/device/vbd/5632/backend = "/local/domain/0/backend/qdisk/1/5632"   (n0)
/libxl/1/device/vbd/5632/dev = "hdc"   (n0)
--- write device/vbd/5632/eject = eject ---
XL_MONITOR=DEAD
[   29.760553] xl[1041]: segfault at 0 ip 000070ade5b9b436 sp 00007ffd61a207c8 error 4 in libc.so.6[70ade5a28000+189000] likely on CPU 2 (core 0, socket 0)
/local/domain/99: xenstore-ls: xs_directory (/local/domain/99): No such file or directory
domid=2 xl_monitor_pid=1093
/local/domain/2/device/vbd/5632/backend = "/local/domain/0/backend/qdisk/2/5632"   (n2,r0)
/libxl/2/device/vbd/5632/backend = "/local/domain/0/backend/qdisk/2/5632"   (n0)
/libxl/2/device/vbd/5632/dev = "hdc"   (n0)
--- write device/vbd/5632/backend (owned by domain 2) ---
--- write device/vbd/5632/eject = eject ---
XL_MONITOR=DEAD
[   38.239607] xl[1093]: segfault at 0 ip 000074d21e59b436 sp 00007ffceb888508 error 4 in libc.so.6[74d21e428000+189000] likely on CPU 3 (core 0, socket 0)
/local/domain/99: xenstore-ls: xs_directory (/local/domain/99): No such file or directory


## Added for round 3 (checked 15 Dec 2026 at staging 217b999d4264 and xenbits stable heads)

Source comparison on 15 December (function bodies hashed and compared with staging 217b999d4264; heads stable-4.17
8c9ebf3f31, stable-4.18 f1e71090c5, stable-4.19 43da705865, stable-4.20 539665a2a2, stable-4.21 2e40b1f2c8,
stable-4.22 1d52afd7ca; stable-4.17 SUPPORT.md: "Security-Support-Until: 2027-12-12"; stable-4.18: 2028-11-16):
libxl_evenable_disk_eject(): identical on stable-4.17 to stable-4.22 (disk_eject_xswatch_callback() differs between branches outside the lines involved).
The same table is in the proof README, section "Same code on the stable branches".
First publication in the tracker (README section "When each bug was first published"): 13 December 2026, commit 6ff890d5daf6.

XSA history: e4dccc73a36f ("libxl: Do not trust frontend for disk eject event", XSA-175); c69871a2fb26 ("libxl: Do not
trust backend for disk eject vdev", XSA-178) and 62b4d4769ca3 ("libxl: Fix NULL pointer due to XSA-178 fix wrong XS
nodename"); 43a858403e9d ("libxl: use libxl__device_kind to get device XS entry", 2018, Xen 4.11) switched both reads
to libxl__domain_device_frontend_path().
Path not run, from the code at 217b999d4264:
- disk_eject_xswatch_callback() (libxl_disk.c:44-77) reads the backend pointer at be_ptr_path, sscanf()s the backend
  domid and type from it (55-58), and copies evg->vdev into the event (72).
- libxl_cdrom_insert() (962-1030) copies the event disk into cis->disk_saved (972), then looks for a CD-ROM whose vdev
  equals disk->vdev (1010-1023, "Virtual device not found" otherwise) and replaces disk->backend with the configured
  backend type (1015). disk->backend_domid stays as parsed: libxl__device_disk_setdefault() (166) calls
  libxl__resolve_domid(), which returns at once for a NULL name (libxl_domain.c:1654-1655).
- For an eject event the medium is empty (pdev_path "", LIBXL_DISK_FORMAT_EMPTY, lines 69-70), so
  cdrom_insert_ejected() (1316-1441) skips add-fd and calls cdrom_insert_inserted() (1438).
- Both build the device with libxl__device_from_disk() (device->backend_domid = disk->backend_domid, line 253) and
  write `type` and `params` with libxl__xs_writev() as dom0 to the backend path of that domid (1371, 1580) after a
  check that /libxl/<domid>/device/vbd/<devid>/frontend exists (1360, 1566). cdrom_insert_inserted() stores
  cis->disk_saved, with the parsed domid and type, in the saved domain configuration (1546-1547, 1575).
- So a guest would need a "dev" node equal to the name of its CD-ROM drive (hdc in the test) in its frontend
  directory before xl enables the event (xl unpauses at xl_vmcontrol.c:1030 and enables at 1065).
This path was not run. What a guest could achieve with those writes was not established.
The tested fixed build of 13 December also added checks: event-fields.log shows it rejecting an invalid vdev and a
missing /libxl dev node, and logging an error without an event for a malformed /libxl backend path.

## Added for round 4 (checked 15 Dec 2026)

Commit identifiers checked in xen.git (git log -1 on 15 Dec 2026):
- 00a70f44a68c762a "[HVM] Update VPIC device model for new interrupt delivery code. ..." (2006-11-26)
- fd1291a826e17108 "X86: Prefer TSC-deadline timer in Xen" (2010-10-29)
- 6e387461ed6d8952 "x86/hvm/ioreq: add a new mappable resource type..." (2018-04-03)
- f6b6ae78679b363f "x86/hvm/ioreq: fix page referencing" (2018-11-20, "This is part of XSA-276")
- fefe9682f9c3b72b "ioreq: avoid insufficiently set up servers" (2026-12-10)
- 60e544a8c58fdc72 "x86: introduce GADDR based secondary time area registration alternative" (2023-10-05)
- c2e285ea0e6dea9c "x86: update GADDR based secondary time area" (2023-10-05)
- e4dccc73a36f06f2 "libxl: Do not trust frontend for disk eject event" (2016-06-02, XSA-175)
- c69871a2fb26de79 "libxl: Do not trust backend for disk eject vdev" (2016-06-02, XSA-178)
- 62b4d4769ca3 "libxl: Fix NULL pointer due to XSA-178 fix wrong XS nodename" (2016-06-08)
- 43a858403e9d0ce8 "libxl: use libxl__device_kind to get device XS entry" (2018-01-25)
Hypercall tables (xen/include/hypercall-defs.c:234 and 264 at 217b999d4264): vcpu_op is in the tables of pv32
(compat), pv64 (do), hvm32 (compat) and hvm64 (do) guests. PVH guests are HVM domains and use the HVM tables.

Stub-domain case (libxl_disk.c:95-98): libxl_evenable_disk_eject() takes the domid of the stub domain when the guest
has one, so it watches the frontend directory of the stub domain instead of the guest's. Not run.
Node permissions in logs/w5/libxl_stockn-dom0.log: "(n1,r0)" for domain 1 and "(n2,r0)" for domain 2, so each
guest owns its own frontend nodes.

Added for round 4, 15 Dec 21:30 UTC: staging moved to 63ff34b475b8 (19:24 UTC, XSA-552). libxl_disk.c and xl_vmcontrol.c are the same there as at fd1959f8f6f5, so the cited lines hold at 63ff34b475b8 (checked with git show and git diff --stat).

Added for round 5, 15 Dec 21:40 UTC (answers to the round-4 blocking points):
- Read timing, at staging 63ff34b475b8 (git show): libxl_evenable_disk_eject() picks domid = libxl_get_stubdom_id(ctx, guest_domid), falling back to the guest's domid (libxl_disk.c:95-98). It builds the eject watch path from that domid's frontend directory (102-104), sets evg->be_ptr_path to "<frontend>/backend" (107-109) and reads "<frontend>/dev" once at setup (111-116). disk_eject_xswatch_callback() reads evg->be_ptr_path each time the watch fires (line 44). So "dev" is read when xl enables the event, and the backend pointer at each eject.
- libvirt: git clone --depth 1 --sparse https://gitlab.com/libvirt/libvirt.git, master f7f2bbab75b9f8f6faa2865d8fda1d11e4ed4c90 (2026-12-14T13:26:16+01:00, "libvirt-domain: virDomainDelThrottleGroup: Add missing read-only check"). git grep -n libxl_evenable -- src/libxl finds only libxl_evenable_domain_death() (libxl_domain.c:589 and 1402, libxl_driver.c:431 and 1519); git grep -i disk_eject -- src/libxl finds nothing. The proof README says this in its libxl section. The mail no longer mentions qubesd: qubesd manages Xen through libvirt and doesn't call libxl itself, and no qubesd check is recorded.
- 13 Dec event check (logs/2026-12-13/libxl/event-fields.log): a test program in dom0 created a paused HVM guest (domid 10, frontend nodes n10,r0), enabled the event, rewrote the guest-owned backend node and wrote eject; the unmodified build delivered "backend_domid=99 backend=qdisk vdev=(null)", the fixed build "backend_domid=0 ... vdev=hdc".
- Helper for the fix text: libxl__domain_device_libxl_path() is defined at libxl_device.c:78 and already used in libxl_disk.c at lines 802 and 1645.

Added for round 6, 15 Dec 22:00 UTC (the round-5 arbiter point): at 63ff34b475b8, disk_eject_xswatch_callback() reads the eject node (libxl_disk.c:30), returns unless it holds "eject" (32-33), writes "" to acknowledge it and returns if that write fails (35-39), and only then reads the backend pointer through evg->be_ptr_path (44). So the backend node is read once per acknowledged eject request, not on every watch event. Xen's AGENTS.md section 5.4 at 63ff34b475b8 ("What the report contains", lines 427-446) lists the affected code with file, function and line before "how far it was verified", which is why the source list stays before the reproduction.
