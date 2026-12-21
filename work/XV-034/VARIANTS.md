# XV-034 variants

For each of the 18 leads I didn't refute, I ran `xenidx.py similar` on the lead function and two `query --tree r43` runs that describe its code pattern, 10 hits each. The specification and the raw output are in variants/ (spec.tsv and one file per lead). Below are the new locations, then what the top hits showed for each lead.

## LEAD V-034-01 | tools/libs/light/libxl_disk.c:1457 | libxl__device_disk_local_initiate_attach runs the completion callback twice when libxl__device_disk_setdefault fails
VERDICT V-034-01: code-note

Found while checking X43-0068-01. When libxl__device_disk_setdefault fails (1441-1443), the `out:` path (1453-1457) first calls libxl__device_disk_local_initiate_detach. With diskpath NULL, that ends in local_device_detach_cb, which calls `dls->callback` with the error (1553-1554). Then 1457 calls `dls->callback` a second time.

For the bootloader, the first call is bootloader_disk_attached_cb (libxl_bootloader.c:477). Its error exit (544-546) goes through bootloader_callback, which switches `dls->callback` to bootloader_local_detached_cb (351) and detaches again (352). That runs `bl->callback` once. The second call at 1457 then lands in bootloader_local_detached_cb and runs `bl->callback` again (369). The bootloader's completion, and with it domain creation's next step, runs twice on one failure. That is a double completion in the dom0 toolstack process.

Only dom0's disk configuration makes setdefault fail, and R4.3 never runs the libxl bootloader. code-note. The code is the same in r44 (1787-1791) and dev-qubes (1787-1791). No earlier report.

## LEAD V-034-02 | tools/libs/light/libxl_qmp.c:928 | libxl_qemu_monitor_command sends human-monitor-command without a timer
VERDICT V-034-02: duplicate V-024-04 (same code in r43 at libxl_qmp.c:906-932; XV-024 code-note)

This came up in the X43-0074-01 query for QMP sends without a timer. The r43 copy of the r44 variant has the same shape: libxl__ev_qmp_send is called with no libxl__ev_time registered for the operation. Only a dom0 caller such as `xl qemu-monitor-command` reaches it.

## LEAD V-034-03 | tools/libs/light/libxl_dm.c:3509 | libxl__destroy_qemu_xenpv_backend kills a pid read back from /libxl/<domid>/qdisk-backend-pid
VERDICT V-034-03: duplicate V-024-03 (same code in r43 at libxl_dm.c:3502-3516; XV-024 code-note)

This came up in the X43-0071-01 and X43-0073-03 queries for pids kept in xenstore and signalled later. The pid is in dom0's /libxl tree, which no guest can write, so like the qmp-proxy pid it can only go stale.

## What the top hits showed, per lead

- **X43-0067-01, -02, -03, -04.** The similar runs return the eject functions themselves and the CD-ROM insert chain. The queries return libxl's backend-path helpers, which all read dom0's /libxl tree or the backend directory, and xenstored's own watch and string code, which is a different component. Every user of libxl__ev_xswatch_register initialises its watch before registering, or registers a fresh stack structure and returns on failure without deregistering (libxl_device.c:1899-1901), except the eject generator. No new location.
- **X43-0067-05 and X43-0070-01.** The hits are the device path helpers and the dom0 config parsers (libxl__disk_from_xenstore and libxl__nic_from_xenstore read the /libxl copy). libxl__build_device_model_args_old doesn't call find_local_path. The only driver-domain string that ends up in dom0 QEMU arguments is the physical-device-path read already covered. No new location.
- **X43-0068-01.** The hits are the generic device removal paths (remove_device, libxl__initiate_device_generic_remove, the PCI removal chain). Their cleanup doesn't depend on a field set only on success. The same attach and detach pair gave V-034-01.
- **X43-0071-01 and X43-0073-03.** The hits are libxl__kill_xs_path, libxl__spawn_record_pid, spawn_detach and the device-model kills. Two of the sites are V-024-03's, recorded here as V-034-03 for r43. All the pids sit in dom0-owned nodes.
- **X43-0071-02 and X43-0071-03.** The hits are the postconfig chain itself, device_model_qmp_cb (exact string compare), qemu_pci_add_xenstore and libxl_console_add_xenstore (dom0 config), libxl__device_channel_from_xenstore (/libxl copy) and the console exec helpers (dom0 arguments only). The QMP CPU parsers next to them use libxl_bitmap_set, which rejects negative and out-of-range indexes (libxl_utils.c:694-699). No new location.
- **X43-0072-01.** The hits are the resume family. domain_resume_done uses `suspend_cancel` only on the libxl__domain_resume path, which sets it. libxl__domain_resume_deprecated with suspend_cancel 0 is called only by COLO restore (libxl_colo_restore.c:127), for the guest itself, on dom0's request. Neither repeats the stub domain case. The query hits in xen/arch/x86/xstate.c are unrelated. No new location. The unchecked p2m index itself is in tools/libs/guest/xg_resume.c, outside the wave scope, and is described in the lead.
- **X43-0072-02, -05, -06.** The hits are the other suspend helpers and the event-channel code in libxl_event.c and in the hypervisor. They show no second loop or binding without a release beyond those XV-024 recorded for r44 (V-024-01 and V-024-02), which my runs didn't return. No new location.
- **X43-0072-03.** The hits are other timeout handlers: device_qemu_timeout, pci_add_timeout, pci_remove_timeout, xswait_timeout_callback, dm_resume_timeout and suspend_common_wait_guest_timeout. None of them turns a timeout into success by overwriting rc with a commit result. device_qemu_timeout reports success after a forced close on purpose, and its transaction issue is V-024-07. No new location.
- **X43-0073-02.** Every other libxl__xswait_start user calls libxl__xswait_init first (listed in VERIFY.md). No new location.
- **X43-0074-01.** The hits are the QMP send paths. The synchronous qmp_synchronous_send takes a timeout. libxl_qemu_monitor_command is V-034-02. No other new location.
