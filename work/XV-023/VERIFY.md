# XV-023: second review of the leads of XF44-0215 to XF44-0224

VERDICT X44-0216-01: needs-lab
VERDICT X44-0216-02: code-note
VERDICT X44-0216-03: confirmed-source
VERDICT X44-0216-04: code-note
VERDICT X44-0216-05: code-note
VERDICT X44-0218-01: needs-lab
VERDICT X44-0218-02: needs-lab
VERDICT X44-0218-03: code-note
VERDICT X44-0218-04: code-note
VERDICT X44-0218-05: code-note
VERDICT X44-0218-06: code-note
VERDICT X44-0219-01: duplicate tracker work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path (kit XEN-KITS-libxl-eject, mailed to security@xenproject.org 2026-12-16, ops/completion-2026-12-12/ACTIONS.md:861)
VERDICT X44-0219-02: duplicate tracker work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path (its patch 0002)
VERDICT X44-0219-03: needs-lab
VERDICT X44-0219-04: code-note
VERDICT X44-0220-01: duplicate X44-0219-03
VERDICT X44-0220-02: duplicate tracker work/EXP-U29/finding-04 (tracker-only, bug:low)
VERDICT X44-0223-01: code-note
VERDICT X44-0223-02: code-note

Reviewer of these leads: Claude Opus 5.5 (anthropic/claude-opus-5-5). The finder lanes ran on Gemini 4 Neon.

skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T04:33Z. This lane writes no patch, commit message, submitted text, tracker note or proof README, so the SKILL.md files of the code and description skills were not needed.

All paths are under tools/libs/light/ in tree r44 unless another file is named. "dev-qubes" is /srv/qubes-lab/repos/xen on the lab host at 119f9b8f47 (2026-11-22), which carries the Qubes patch queue. For each lead I checked the code in r44, in r43 and in dev-qubes (presence script in scratch, output in SUMMARY.md). Callers outside Xen were read from libvirt 12.8.0 (the qubes-core-libvirt `version`, upstream tag v12.8.0, src/libxl/), qubes-core-admin fb2b66d8 and qubes-core-agent-linux 573c5c05 on the lab host.

Reach under Qubes defaults: libxl runs in dom0 inside the libvirt libxl driver (virtxend on Qubes 4.3, as the tracker advisory 26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf records) and, as `xl devd`, inside every qube that backs devices (qubes-core-agent-linux vm-systemd/xendriverdomain.service runs `/usr/sbin/xl devd`, enabled for all qubes in 75-qubes-vm.preset:112). Guest-supplied values reach it through xenstore nodes a guest, its stubdomain or a driver domain may write, through QMP replies from the stubdomain, and through the shutdown reason a guest gives Xen.

---

## X44-0216-01: soft reset closes fd 0 of the libvirt daemon (needs-lab)

Code. do_domain_soft_reset allocates its state with `GCNEW(srs)` (libxl_create.c:2288), which zero-fills it, and never calls libxl__domain_build_state_init on `srs->cdcs.dcs.build_state`. So `build_state.dm_monitor_fd` is 0, not the -1 that the init function sets (1014). The only init call on this state is in initiate_domain_create (1379). Every failure in domain_soft_reset_cb (domain destroy failed, 2237; toolstack record restore failed; rename of the device model save file failed, 2253) calls domcreate_complete (2264) before initiate_domain_create runs. domcreate_complete calls libxl__domain_build_state_dispose (2102), which closes `dm_monitor_fd` when it is >= 0 (1021-1022). The kernel and ramdisk references in the same state are zero, so libxl__file_reference_unmap returns early (libxl_internal.c:299) and nothing stops the close. Result: `close(0)`.

Reach. Any HVM qube with the default Linux stubdomain. The guest asks Xen for SCHEDOP_shutdown with SHUTDOWN_soft_reset. libvirt's shutdown thread then calls `libxl_domain_soft_reset(ctx, &d_config, id, NULL, NULL)` (libvirt 12.8.0 src/libxl/libxl_domain.c:566-582). With a running Linux stubdomain, libxl__domain_suspend_init (libxl_dom_suspend.c:85) sets up a suspend of the stubdomain, and libxl__domain_suspend_device_model suspends the stubdomain (176) instead of saving QEMU state over QMP. So no qemu-save.<domid> file exists, and the rename at libxl_create.c:2253 fails with ENOENT. The earlier tracker advisory 26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf describes this same stop at the rename for sys-net and sys-usb on Qubes OS 4.3.2, and the H1-e2e stock run (xl, upstream staging, Qubes stubdomain) stopped at "failed to rename dm save file". So the close runs on every soft reset of a Qubes HVM qube.

Effect. The daemon that hosts the libvirt libxl driver closes descriptor 0. Under systemd that is /dev/null, so the first close is harmless by itself. The next descriptor the daemon opens gets number 0 (a client connection, a per-domain log file, a lock file). The next soft reset by any HVM qube closes that descriptor while another part of the daemon still uses it: writes fail, or go to whichever file takes number 0 next. What breaks depends on what holds fd 0 at that moment, so only a test can show the effect.

What a test should observe. On a Qubes 4.3 or 4.4 host, trace the libxl driver daemon (`strace -f -e trace=close,openat,accept4 -p <pid of virtxend>`) and note `readlink /proc/<pid>/fd/0`. Make an HVM qube with the Linux stubdomain request SHUTDOWN_soft_reset (kexec in the guest, or a minimal test guest). Expected: "failed to rename dm save file" in the libxl log and `close(0) = 0` in the trace. Then start another qube, note which file becomes fd 0, repeat the soft reset, and check whether that descriptor is closed and which operation fails afterwards.

Newer code: same in dev-qubes (GCNEW without init, same error paths) and in r43 (domain_soft_reset_cb to libxl_domain_soft_reset is byte-identical to r44). No XSA in xsa-history.tsv touches it. Earlier reports: the failed soft reset is documented (advisory 26, H1-e2e), the uninitialised build state and the close(0) are not.

Side note, no separate defect: when the destroy fails (2237), guest_domid is still 0, so domcreate_complete does not destroy the domain (2130-2137); libvirt destroys it after the failed call.

## X44-0216-02: soft_reset_dm_suspended drops the suspend result (code-note)

soft_reset_dm_suspended (libxl_create.c:2369-2393) gets `rc` from the device model suspend and never reads it. It disposes the suspend state, releases the domain from xenstored (2386) and destroys it with soft_reset set (2392) whether the suspend worked or not. That is a real missing error check. Under Qubes it changes nothing outside the qube: the reset of a stubdomain HVM qube fails at the rename (2253) either way (see 0216-01), and libvirt then destroys the qube. The guest asked for its own reset, and its stubdomain can only make its own reset fail. Upstream with QEMU in dom0, a stale qemu-save.<domid> left by an earlier aborted save could be restored after a failed suspend, but Qubes doesn't run QEMU in dom0 for HVM qubes. Same in dev-qubes and r43.

## X44-0216-03: do_domain_soft_reset leaks the saved config copy on early errors (confirmed-source)

do_domain_soft_reset copies the config into `srs->cdcs.dcs.guest_config_saved` (libxl_create.c:2296-2298). The generated copy functions allocate outside the gc (gentypes.py:128, `libxl__calloc(NOGC, ...)`, strings through the ctx), and only libxl_domain_config_dispose frees them (domcreate_complete, 2128). The error exits before the asynchronous part (domain path, store/ring-ref, console/ring-ref, console/tty, toolstack record at 2347-2352, suspend init at 2357) jump to `out` and return `AO_CREATE_FAIL(rc)` (2366) without disposing it. AO_CREATE_FAIL frees the gc, so `srs` goes, but the copy's members leak.

Reach: a compromised stubdomain can force the exit at 2347-2352. libxl__save_emulator_xenstore_data fails (libxl_dom_save.c:218) when any physmap/<entry> under /local/domain/<dm_domid>/device-model/<domid>/ lacks start_addr, size or name, and the stubdomain owns that directory (libxl_dm.c, perms set in libxl__spawn_stub_dm). The guest then asks for the soft reset. The guest alone cannot use console/tty for this: libxl writes tty as a read-only frontend entry (libxl_console.c, ro_front).

Effect and why no test is needed: each failed soft reset leaks one copy of the domain config (strings and device arrays, a few KiB) in the libvirt daemon. libvirt destroys the qube after a failed soft reset (libvirt 12.8.0 libxl_domain.c:582-587), so every further leak needs dom0 to start the qube again. The missing dispose, the allocator and the bound are all visible in the code. Low-impact reliability bug, not a security issue. Same in dev-qubes and r43. The same leak in do_domain_create is V-023-02.

## X44-0216-04: soft reset stores the address of a local in the async state (code-note)

do_domain_soft_reset stores `&domid_out`, a local (libxl_create.c:2285), in `cdcs->domid_out` (2306), and domain_create_cb writes through it when the ao completes (2403). With a non-NULL `ao_how`, the initiator returns at AO_INPROGRESS before completion, so that write lands in a dead stack frame. That is a real defect in the public API. No Qubes caller uses the asynchronous form: libvirt 12.8.0 (libxl_domain.c:582) and xl pass `ao_how = NULL`, which keeps the frame alive until completion. No guest value selects the mode. Same in dev-qubes and r43.

## X44-0216-05: domcreate_launch_dm completes creation while the device model spawn runs (code-note)

domcreate_launch_dm starts the stubdomain or local device model spawn (libxl_create.c:1877/1879) and only then calls libxl__grant_vga_iomem_permission (1885). If that fails, `error_out` calls domcreate_complete (1938) while the spawn's callbacks are still registered. That breaks libxl's one-outstanding-callback rule, so the later spawn callback runs on completed or freed state. It is a real defect, but only dom0 reaches it: the grant does anything only with gfx_passthru set (dom0 configuration; Qubes patch 603 sets it when the IGD is assigned), and it fails only when dom0's own xc calls fail, before the guest or its stubdomain have run. Same in dev-qubes and r43.

## X44-0218-01: xl devd leaks a nested ao for each state change of an existing device (needs-lab)

Code. backend_watch_callback creates a nested ao for every watch event (libxl_device.c:1767) and starts with `free_ao = false` (1775). The nested ao is freed on the skip path (1845), when add_device or remove_device return > 0, or later by the completion of work they dispatched (device_complete at 1553, qemu_xenpv_spawn_outcome). For a device already in the list whose `state` or `online` node changes without the device being both Closed and offline (1832), none of these happens, so the ao and everything allocated on its gc in the callback leak: the path copies, the two reads, the GCNEW'd libxl__device. libxl__nested_ao_create allocates from the no-gc context (libxl_event.c:2438) and counts `nested_progeny` (2441-2442).

Reach. xl devd runs in every qube that backs devices: sys-net, sys-firewall, sys-usb, and any qube that exports a block device. Each write to the `state` or `online` node of an existing backend reaches this branch. A client qube owns its frontend `state` node. Netback in the driver domain answers each frontend state change by writing its backend `state` (Closing, Closed, InitWait, Connected) while `online` stays 1, so a client that loops through its frontend states makes the driver domain write backend state nodes in a loop. Ordinary device lifecycles also leak a few per device.

Effect. xl devd's memory in the driver domain grows for as long as a client loops (the INT_MAX assert at libxl_event.c:2441 would come long after memory runs out). That could take xl devd or the driver domain down for every qube behind it; only a test can size the rate.

What a test should observe. In sys-firewall, record VmRSS of `xl devd`. Have a client AppVM loop its device/vif/0/state through 5, 6, 1, 4 (or 5, 4) some thousand times. Check with xenstore-watch that the backend state node is rewritten each round and online stays 1. Then check that xl devd's RSS rises roughly linearly and doesn't fall after the client stops or shuts down.

Newer code: same in dev-qubes and r43. No XSA.

## X44-0218-02: remove_device and backend_watch_callback use a freed gc (needs-lab)

Code. For vif and vbd, remove_device prepares an ao_device on the nested ao's gc and calls libxl__initiate_device_generic_remove (libxl_device.c:1739). If that call completes synchronously, device_hotplug_done calls device_complete, which frees the nested ao and its gc (libxl__nested_ao_free at 1553, libxl__free_all at libxl_event.c:2039). remove_device then allocates on the freed gc again: the arguments of the LOGD at 1752-1753 call libxl__device_backend_path(gc, dev). backend_watch_callback then passes the same gc to check_and_maybe_remove_guest (1836), which allocates on it again when the guest's last device has just gone (1640-1643). The skip path also frees before the call (1845-1846), but there `dguest` is NULL or still has devices, so the gc is not used.

Reach. More than the finder saw. It looked for a race with dom0 removing the backend directory. In Qubes, the synchronous completion is the normal case in every driver domain, because of Qubes patch 605 (see V-023-01): libxl__initiate_device_generic_remove takes `be_path` from libxl__live_device_backend_path (1039), which reads under /libxl/<guest>/ (libxl_xshelp.c:195). A driver domain may not read that dom0-only tree, so the read fails with EACCES (libxl__xs_read_checked treats anything but ENOENT as failure, libxl_xshelp.c:217) and the helper returns NULL. `state_path` becomes "(null)/state", xenstored refuses that name (tools/xenstored/core.c:1253, `valid_chars`, EINVAL), and the function leaves through device_hotplug_done at once. So every removal of a vif or vbd that xl devd handles takes this path: each shutdown of a client qube, each netvm change of a running qube, each block detach from sys-usb.

Effect. On every such removal, xl devd writes into freed heap memory (libxl__ptr_add on the freed gc). Depending on allocator state that is silent, a leak, heap corruption or a crash of xl devd in the driver domain. Needs a test.

What a test should observe. Run xl devd under valgrind (or an ASan build of libxenlight) in sys-firewall or a test driver domain. Shut down a client qube. Expect an invalid write in libxl__ptr_add called from remove_device (libxl_device.c:1752) on a block freed in libxl__nested_ao_free (1553), and a second one from check_and_maybe_remove_guest. Without instrumentation, watch xl devd for crashes over many client start and stop cycles.

Newer code: same in dev-qubes (which carries patch 605) and r43. No XSA. Earlier reports: the patch 605 behaviour is in the tracker (V-023-01); its use as a trigger of this use-after-free is not.

## X44-0218-03: add_device leaks the nested ao for a second qdisk or 9pfs device (code-note)

For QDISK and 9PFS, when `pvqemu_refcnt` is already non-zero (libxl_device.c:1679), add_device dispatches nothing but still returns 0, so backend_watch_callback never frees the nested ao (1830). That is a real leak per extra device. It needs dom0 to configure qdisk or 9pfs backends in a driver domain. The backend kind is part of the backend path dom0 creates, and Qubes uses phy (blkback) only, so no guest value reaches it. Same in dev-qubes and r43.

## X44-0218-04: remove_device drops pvqemu_refcnt before a destroy that can fail (code-note)

remove_device decrements `pvqemu_refcnt` (libxl_device.c:1719) before libxl__destroy_qemu_xenpv_backend (1720). On failure it returns the error with the device still listed and the count at 0, so a later removal of the same device takes the count to -1, and after that a new qdisk or 9pfs device never starts QEMU (the test at 1679 is `== 0`). The negative return also leaks the nested ao. Same reach as 0218-03 (qdisk or 9pfs in a driver domain, dom0 configuration), plus a failure to signal the pv QEMU. dom0-only.

## X44-0218-05: libxl_device_events_handler keeps the watched state on the stack (code-note)

libxl_device_events_handler keeps `ddomain` on the stack (libxl_device.c:1857), registers `&ddomain.watch` (1880) and returns AO_INPROGRESS (1911). With a non-NULL `ao_how` the frame is gone while the watch slot still points into it. The only caller, xl devd (tools/xl/xl_misc.c main_devd), passes `ao_how = NULL`, which keeps the frame alive inside libxl__ao_inprogress for the life of the process. No guest value selects the mode. Latent API defect.

## X44-0218-06: libxl__device_add_async ignores libxl__device_generic_add (code-note)

libxl__device_add_async calls libxl__device_generic_add inside its transaction without checking the result (libxl_device.c:2036-2039), then commits (2041). A failed write or permission change in it therefore commits a partly created device. The result of `dt->set_xenstore_config` is ignored as well (2016). libxl__device_add checks the same call (2100-2104). These are dom0's own xenstore requests: dom0 has no quota, and a conflicting transaction comes back as EAGAIN at commit, so a guest cannot make them fail. The finder's other claim, that the userdata lock is held across the wait, is not right. libxl__wait_device_connection only starts the wait (2048) and the lock is released at 2054; the lock is held across a callback only when the wait fails at once. dom0-only.

## X44-0219-01: disk eject reads its pointers from the frontend directory (duplicate)

libxl_evenable_disk_eject builds `be_ptr_path` and reads `dev` from the frontend directory (libxl_disk.c:108-117), which the guest or its stubdomain owns. This is the finding in tracker work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path (kit XEN-KITS-libxl-eject), sent to security@xenproject.org on 2026-12-16 as a bug report without a patch. Unchanged in dev-qubes and r43. Not reached under Qubes defaults: libvirt 12.8.0 src/libxl has no call to libxl_evenable_disk_eject.

## X44-0219-02: disk_eject_xswatch_callback parsing and leak (duplicate)

`backend_type` stays uninitialised when sscanf doesn't match (libxl_disk.c:27, 55-58), the event from NEW_EVENT leaks on the two early returns (41, 44-53), and "%5[a-z]" stops before the digit of "vbd3" (57), which r44 then maps to PHY through the "vbd" branch that Qubes patch 1002 adds. All of this is covered by the EXP-U29 record above and its patch 0002. The callback only runs after libxl_evenable_disk_eject, which nothing calls under Qubes.

## X44-0219-03: stubdomain CD-ROM change completes the ao while cis->aodev runs (needs-lab)

Code. libxl_cdrom_insert allocates `cis` on the ao's gc (libxl_disk.c:968) with the ao_device `cis->aodev` inside it. cdrom_insert_lock_acquired arms `cis->time` for LIBXL_HOTPLUG_TIMEOUT, 40 s (1054). For a guest with a stubdomain, after the QMP eject steps, cdrom_insert_stubdom_ejected starts a PV disk removal on `cis->aodev` (1202), and cdrom_insert_stubdom_disk_remove_cb then a PV disk add (1226). Each registers a devstate watch and timer and may start a hotplug child. Neither `cis->time` nor `cis->qmp` is stopped during these phases. cdrom_insert_done (1611-1624) stops `cis->time`, the retry timer, `cis->qmp` and the lock, then completes the ao (1623), and does nothing about `cis->aodev`. libxl__ao_complete does not check for registrations left behind. When the ao is destroyed (libxl__free_all at libxl_event.c:2039), `cis` is freed while CTX->etimes and a watch slot still point into `cis->aodev`. The later timer, watch event or child exit uses freed memory, and the stale callback calls cdrom_insert_done again on the freed ao.

Two ways reach cdrom_insert_done during a PV disk phase, both chosen by the stubdomain:
(a) `cis->time` fires. The stubdomain answers its QMP commands just before 40 s, then keeps its PV frontend open, so the removal waits up to LIBXL_DESTROY_TIMEOUT.
(b) No timing needed. After the remove-fd reply, the QMP connection stays registered for input in the connected state. If the stubdomain closes its QMP channel or sends malformed data, qmp_ev_fd_callback disposes the connection (libxl_qmp.c:1495) and calls the last callback, cdrom_insert_stubdom_ejected (set at libxl_disk.c:1164) or cdrom_insert_stubdom_parse_fdset_rm, and both go to cdrom_insert_done with the error. X44-0220-01 described this second way; I checked it in the code.

Reach. dom0 has to change the medium of a CD-ROM drive of a running HVM qube that uses a stubdomain. In Qubes, libvirt's libxlDomainChangeEjectableMedia calls libxl_cdrom_insert (libvirt 12.8.0 libxl_driver.c:2940-2974). It runs for virDomainUpdateDeviceFlags (4089) and for attachDevice of a cdrom disk whose target matches an existing CD-ROM drive (3004). qubesd accepts an explicit frontend-dev that is already in use (qubes-core-admin qubes/ext/block.py, pre_attachment_internal), so `qvm-block attach --option devtype=cdrom --option frontend-dev=xvdd` on an HVM qube started with `--cdrom` reaches it, and so does `virsh change-media`. Qubes 4.4 only: r43 refuses cdrom-insert for stub domains ("cdrom-insert doesn't work for stub domains").

Effect: use-after-free in the libvirt daemon in dom0 (heap corruption or an abort), triggered by the stubdomain while dom0 changes the medium.

What a test should observe. On Xen 4.22 (Qubes 4.4 or an r44 build), use an HVM qube with the Linux stubdomain and an ISO drive. Use a test stubdomain whose QMP side closes the channel right after it answers remove-fd, and which keeps its PV disk open. Change the medium with `virsh change-media` or the qvm-block command above, with virtxend under ASan or valgrind. Expected: "Error happened with the QMP connection to QEMU", libxl_cdrom_insert returning an error, then a use-after-free report when the 10 s PV disk timer or the watch fires (or an abort on `ao->magic` in libxl__ao_inprogress_gc). Then repeat with the 40 s timer variant.

Newer code: the same functions in dev-qubes (stubdomain CD-ROM support came from upstream, a18b50614d per the finder); absent in r43.

## X44-0219-04: disk eject watch is never initialised (code-note)

libxl_evenable_disk_eject allocates `evg` with malloc and memset (libxl_disk.c:90-91) and never calls libxl__ev_xswatch_init, so `evg->watch.slotnum` is 0 and `path` is NULL. Any `goto out` before the watch is registered (a read error at 115, a failed registration at 121) calls libxl__evdisable_disk_eject. That treats slot 0 as registered (141) and calls libxl__ev_xswatch_deregister, where xs_unwatch(xsh, NULL, token) takes strlen(NULL) (tools/libs/store/xs.c), and slot 0 of another watch goes onto the free list. Those errors are dom0's own xenstore failures, and nothing calls the function under Qubes, so code-note.

Follow-up for our own tracker: the EXP-U29 patch 0002 adds two more `goto out` exits here (devid < 0, missing configured vdev) without adding libxl__ev_xswatch_init. By this code those exits crash instead of returning ERROR_INVAL as its README and commit text say. The kit went out as a bug report without a patch, but the tracker copy of the patch should init the watch right after the memset.

## X44-0220-01: cdrom_insert_done completes the ao while the stubdomain disk operation runs (duplicate X44-0219-03)

Same defect as X44-0219-03. Its second trigger, the QMP disconnect, is checked above and included in 0219-03's test description.

## X44-0220-02: libxl__device_disk_find_local_path tests backend_domname (duplicate)

libxl__device_disk_find_local_path tests `backend_domname` (libxl_disk.c:1669) where it means "backend is not dom0". That is tracker work/EXP-U29/finding-04 (tracker-only, bug:low; proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers). It isn't reached in Qubes: HVM qubes use a stubdomain, whose branch doesn't call it, and libvirt fills `backend_domname`. Same in dev-qubes and r43.

## X44-0223-01: stale qmp-proxy pid gets SIGHUP at teardown (code-note)

spawn_qmp_proxy records the dom0 proxy's pid at /local/domain/<dm_domid>/image/qmp-proxy-pid (libxl_dm.c:2412). Only dom0 can write there: `image` isn't in the list of directories libxl__domain_make makes writable for the domain. When the stubdomain is destroyed, dm_destroy_cb sends SIGHUP to whatever pid is stored (libxl_domain.c:1330-1332, libxl_aoutils.c:644). The stubdomain can make the proxy exit early: tools/vchan/vchan-socket-proxy.c exits when connect_vchan fails for a new local client (548) or a vchan read fails (373). The stored pid then stays until teardown. An effect outside the stubdomain needs dom0 to have reused that pid by then (pid_max 4194304 by default on Fedora). The stubdomain neither controls that nor can aim it at a chosen process, and the signal is SIGHUP. libxl accepts the same kill-by-pid risk for device-model-pid when no kill uid is set (libxl__destroy_device_model, libxl_dm.c:3500-3594). Real, but negligible.

## X44-0223-02: qmp-proxy-state is left in dom0's xenstore after the stubdomain goes (code-note)

The proxy writes /local/domain/0/device-model/<dm_domid>/qmp-proxy-state = "running" (path set at libxl_dm.c:2413-2414). Only libxl__destroy_device_model removes /local/domain/0/device-model/<domid> (3512), and destroy_domid_pci_done calls it only when libxl__dm_active is true (libxl_domain.c:1289). For a Linux stubdomain without a dom0 QEMU, `need_pvqemu` is 0 (2504, Qubes patches 616 and 1003), so device-model-pid is never written and the node stays after the stubdomain is gone. devices_destroy_cb doesn't remove it either. A later stubdomain with the same domid would read "running" at once, and qmp_proxy_confirm would detach before the new proxy listens. This is a dom0 lifecycle bug with no guest control, and it leaves a few nodes per stubdomain domid, bounded by the number of distinct domids.
