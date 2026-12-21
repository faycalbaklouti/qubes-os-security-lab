# XV-034: second review of the leads in X43-0067 to X43-0076

VERDICT X43-0067-01: duplicate tracker work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path (kit XEN-KITS-libxl-eject, mailed to security@xenproject.org 2026-12-16, ops/completion-2026-12-12/ACTIONS.md:861; r44 twin X44-0219-01 in XV-023)
VERDICT X43-0067-02: duplicate tracker work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path (its patch 0002; r44 twin X44-0219-02 in XV-023)
VERDICT X43-0067-03: duplicate tracker work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path (its patch 0002 moves NEW_EVENT after the reads; r44 twin X44-0219-02 in XV-023)
VERDICT X43-0067-04: duplicate X44-0219-04 (XV-023 code-note; same code in r43; my reading: code-note)
VERDICT X43-0067-05: duplicate tracker work/EXP-U29/finding-04 (tracker-only, bug:low; proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers; r44 twin X44-0220-02 in XV-023)
VERDICT X43-0068-01: code-note
VERDICT X43-0068-02: refuted
VERDICT X43-0070-01: duplicate tracker work/EXP-U29/finding-04 (the dom0-QEMU caller of the backend_domname test in X43-0067-05)
VERDICT X43-0071-01: duplicate X44-0223-01 (XV-023 code-note; same code in r43; my reading: code-note)
VERDICT X43-0071-02: code-note
VERDICT X43-0071-03: code-note
VERDICT X43-0072-01: needs-lab
VERDICT X43-0072-02: duplicate X44-0226-02 (XV-024 needs-lab; same code in r43, libxl_event.c identical; my reading: needs-lab, and the lab run should include an r43 host)
VERDICT X43-0072-03: duplicate X44-0226-01 (XV-024 code-note; same code in r43; my reading: code-note)
VERDICT X43-0072-04: refuted (same code and reason as X44-0226-03 in XV-024)
VERDICT X43-0072-05: duplicate X44-0226-04 (XV-024 needs-lab; same code in r43; my reading: needs-lab, and the lab run should include an r43 host)
VERDICT X43-0072-06: duplicate X44-0226-05 (XV-024 code-note; same code in r43; my reading: code-note)
VERDICT X43-0073-01: refuted (same code and reason as X44-0227-01 in XV-024)
VERDICT X43-0073-02: code-note
VERDICT X43-0073-03: duplicate X44-0227-02 (XV-024 code-note; the teardown side of X43-0071-01; my reading: code-note)
VERDICT X43-0074-01: duplicate X44-0228-01 (XV-024 code-note; same code in r43 plus a qemu-traditional branch; my reading: code-note)

Reviewer: Claude Opus 5.5 (anthropic/claude-opus-5-5), another model family than the reviewer lanes, which all ran on Gemini 4 Neon (see SUMMARY.md). XF43-0069, XF43-0075 and XF43-0076 noted no leads. Line numbers are for the r43 tree (/srv/lanes/xenwave/trees/r43, Xen 4.19.6 with the release4.3 queue) unless a line says r44, dev-qubes or another repository. dev-qubes is QubesOS/xen `119f9b8f47` in /srv/qubes-lab/repos/xen on the lab host.

Fourteen of the 21 leads have an r44 twin that XV-023 or XV-024 already verified. Through the function index I diffed every lead function between r43 and r44. All of them are identical except three. disk_eject_xswatch_callback differs only in a macro name (TOSTRING against STR at libxl_disk.c:56). libxl__dm_resume and domain_s3_resume have an extra qemu-traditional case in r43. For each twin I read the r43 code again and checked whether R4.3 reaches it differently from R4.4. Seven leads have no twin, and I verified them from the code alone.

## Qubes R4.3 facts used for reach

- **HVM qubes.** They use the Linux stub domain by default (qubes-core-admin release4.3 `d092db8b`, templates/libvirt/xen.xml, emulator type `stubdom-linux`). libxl builds that stub domain as a PV domain (libxl_dm.c:2314, 2326). With a Linux stub domain, libxl starts no QEMU in dom0 (need_pvqemu is 0, XV-023), so nothing that only runs for a dom0 QEMU is reached.
- **PV and PVH qubes.** They always get a `<kernel>` element (the same template, os block). So libvirt never configures a bootloader, and libxl__bootloader_run returns before attaching any disk (libxl_bootloader.c:409-422). HVM domains return at 409-412.
- **Toolstack.** R4.3 drives libxl through libvirt's libxl daemon (virtxend, libvirt-daemon-driver-libxl 10.5.0, per the EXP-U29-ver proof README). It never enables disk-eject events.
- **Host sleep.** QubesVM.suspend() (release4.3 qubes/vm/qubesvm.py) calls pMSuspendForDuration for every running qube. When libvirt answers VIR_ERR_OPERATION_UNSUPPORTED, it pauses the qube instead. resume() calls pMWakeup for a qube in the Suspended state and unpause() for any other, and unpause() calls libvirt resume. qvm-pause and qvm-unpause use the same pause and unpause calls.
- **Stub domain pause.** Qubes libvirt patch 0006 (qubes-core-libvirt, "pause also stubdomain") pauses the stub domain together with the HVM domain. On resume it unpauses the stub domain first, if it's paused, and then the HVM domain.
- **Guest-writable nodes.** libxl__domain_make gives the guest write access to device/ (and device/suspend/event-channel), control/shutdown, control/feature-*, control/sysrq, data, error, drivers, feature and attr (libxl_create.c:899-976). The rest of /local/domain/<domid>, including serial/, console/ and image/, is read-only for the guest.

## X43-0067-01 (duplicate)

libxl_evenable_disk_eject builds `be_ptr_path` from the frontend path and reads `dev` from the frontend directory (libxl_disk.c:108-117), which the guest or its stub domain can write. The function is identical in r44 (X44-0219-01) and dev-qubes. This is the regression that the EXP-U29-ver kit reported to security@xenproject.org on 2026-12-16 as a bug report without a patch. R4.3 doesn't reach it: virtxend never calls libxl_evenable_disk_eject (EXP-U29-ver README).

## X43-0067-02 and X43-0067-03 (duplicate)

disk_eject_xswatch_callback creates the event with NEW_EVENT (41) before it reads the backend pointer. Both early returns after that, on a read error (44-49) and on a missing backend (50-53), leak the NOGC event. The sscanf at 55-58 isn't checked. When the string doesn't match, `backend_type` (27) stays uninitialised, and `%5[a-z]` stops before the digit of "vbd3". Patch 0002 of the same kit covers both. The callback only runs after libxl_evenable_disk_eject, which R4.3 never calls.

## X43-0067-04 (duplicate X44-0219-04)

`evg` comes from malloc and memset (90-91) and never goes through libxl__ev_xswatch_init. Its watch's slotnum is therefore 0 and its path NULL. A `goto out` at 115 or 121 calls libxl__evdisable_disk_eject (130). That function sees slot 0 as registered (141) and deregisters it. xs_unwatch then gets a NULL path, and slot 0 of another watch goes on the free list. The list removal at 139 is safe, because the insert at 94 comes before every `goto out`. Only dom0's own xenstore errors reach this, and nothing calls the function under Qubes, so it's a code-note. XV-023's follow-up about the kit's patch 0002 applies to r43 as well: that patch adds `goto out` exits without the init.

## X43-0067-05 (duplicate)

libxl__device_disk_find_local_path tests `backend_domname` where it means "the backend isn't dom0" (1335). A caller that sets only a numeric backend_domid therefore gets a driver domain's backend treated as local, and 1381 reads physical-device-path from that domain's backend directory. This is tracker finding EXP-U29-04, tracker-only at bug:low. R4.3 doesn't reach it: HVM qubes take the stub domain branch of the device model arguments (libxl_dm.c:1893-1902), no bootloader runs, and libvirt sets backend_domname. The code is the same in r44 (1669) and dev-qubes (1669).

## X43-0068-01 (code-note)

- **Code.** libxl__device_disk_local_initiate_attach (1409-1458) adds a VBD with dom0 as the frontend through device_disk_add (1447), which assigns `disk->vdev` through libxl__alloc_vdev. local_device_attach_cb sets `dls->diskpath` only on success (1483). If the add fails (1470), or if libxl__device_from_disk (1476) or libxl__wait_for_backend (1479) fails after it, the callback calls libxl__device_disk_local_initiate_detach (1493). That function returns at 1511 when diskpath is NULL, before the `disk->vdev != NULL` branch that removes the VBD (1513-1524). The dom0 frontend, the backend nodes and the attached backend device stay behind.
- **Reach.** The only user is the bootloader (libxl_bootloader.c:478, and 352 for detach), which runs only for a PV or PVH domain with a bootloader configured. R4.3 never runs it (facts above). In other setups, a driver-domain backend could make 1479 fail. A disk with a dom0 backend fails only on dom0's own errors.
- **Effect.** One leaked dom0 VBD per failed bootloader run. It stays within dom0's own device state.
- **Newer code.** Identical in r44 (1835-1865) and dev-qubes. No earlier report in the tracker or the lane records.
- **Related.** V-034-01 in VARIANTS.md: the setdefault failure path of the same attach function runs the completion callback twice.

## X43-0068-02 (refuted)

local_device_detach_cb dereferences `aodev->dev` when `aodev->rc` is non-zero (1539-1543). libxl__prepare_ao_device leaves `aodev->dev` NULL (1509), and only 1520 sets it. So the dereference needs libxl__device_from_disk to fail at 1515. That function depends only on `disk->vdev`, `disk->backend` and `disk->backend_domid` (241-282). 1515 runs only when diskpath and vdev are both set. diskpath is set at 1483, after the same function succeeded at 1475 on the same `dls->disk`, and nothing changes `dls->disk` in between. When find_local_path supplies diskpath (1427), vdev stays NULL (1420) and 1513 is skipped. No input reaches the NULL dereference. A NULL check there would still be cheap hardening. The code is the same in r44 and dev-qubes.

## X43-0070-01 (duplicate)

For a dom0 QEMU, libxl__build_device_model_args_new takes the disk path from libxl__device_disk_find_local_path (1912-1913) and puts it into `-drive file=%s` without doubling commas. The reviewer adds the comma point to the backend_domname test. The only string in that position that dom0 doesn't choose is the physical-device-path read behind the backend_domname test, which is X43-0067-05 and tracker EXP-U29-04. Paths from dom0's own configuration are trusted input. Stub-domain qubes take the branch at 1893-1902, which passes `/dev/xvdX`. The code is the same in r44 and dev-qubes (1662). The reviewer also named EXP-U29-04 as the duplicate, and I agree.

## X43-0071-01 (duplicate X44-0223-01)

spawn_qmp_proxy stores the dom0 proxy's pid at /local/domain/<stubdom>/image/qmp-proxy-pid (2655). The stub domain can read that node but not write it. After startup, libxl detaches the proxy (qmp_proxy_confirm, 2709-2721). If the stub domain breaks the vchan, the proxy exits, and the stored pid stays until dm_destroy_cb signals it (X43-0073-03). Reaching another process needs dom0 to reuse that pid, which the stub domain doesn't control. code-note. Identical in r44 (2393-2464).

## X43-0071-02 (code-note)

- **Code.** device_model_postconfig_chardev (3222-3300) walks the reply to QMP query-chardev. It parses `serial<N>` labels with strtol (3258-3264); a sign or a huge number only gives an odd node name. It then writes whatever follows "pty:" in `filename` to <dompath>/serial/<N>/tty (3279-3281) without checking that it's a /dev/pts path. When someone later runs `xl console`, xenconsole in dom0 opens that path.
- **Reach.** Only a QEMU that libxl started in dom0 gives this reply. device_model_spawn_outcome (3174-3220) sends the query after libxl__spawn_local_dm, for QEMU_XEN. R4.3 starts no dom0 QEMU for HVM qubes (facts above). A dom0 QEMU is trusted unless dm_restrict is on, and Qubes doesn't use dm_restrict. The guest can't write serial/ itself.
- **Effect.** With a deprivileged dom0 QEMU, a later `xl console` in dom0 would open a path that QEMU chose. That needs a dom0 setup Qubes doesn't use and a dom0 user's action.
- **Newer code.** Same in r44 (3178-3256) and dev-qubes (3233). No earlier report.

## X43-0071-03 (code-note)

device_model_postconfig_vnc (3302-3364) writes the `host` and `service` strings of QMP query-vnc to <dompath>/console/vnc-listen and vnc-port. The guest can only read console/ (libxl_device.c:227-236). libxl_vncviewer_exec (libxl_console.c:198-264) execs vncviewer with `<vnc-listen>:<port>` as argv[1] and no `--`, so a value that starts with `-` would be read as an option. Reach is the same as X43-0071-02: a dom0 QEMU with VNC enabled, plus a dom0 user running `xl vncviewer`. Qubes uses its own GUI protocol and no dom0 QEMU for HVM qubes. code-note. Same in r44 (3258-3320) and dev-qubes (3290). No earlier report.

## X43-0072-01 (needs-lab)

- **Code.**
  - libxl__dm_resume (libxl_dom_suspend.c:616-720) is shared by libxl__domain_resume (780-808) and libxl__domain_unpause (libxl_domain.c:646-669). For a QEMU_XEN domain with a stub domain, it reads the stub domain's state (675) and unpauses it if paused (681-692). If Xen reports the stub domain shut down with SHUTDOWN_suspend, it calls `domain_resume_raw(gc, dm_domid, dmrs->suspend_cancel)` (694-706).
  - Only libxl__domain_resume sets `suspend_cancel` (795). libxl_domain_unpause allocates `dmrs` with GCNEW (libxl_domain.c:704), so on the unpause path the field is 0. domain_resume_raw then calls `xc_domain_resume(CTX->xch, dm_domid, 0)` (556).
  - With fast = 0, xc_domain_resume runs xc_domain_resume_any (tools/libs/guest/xg_resume.c:133-264). The stub domain is PV, so that function maps the stub domain's p2m, sized by xc_domain_nr_gpfns (xg_core_x86.c:328). It maps the page whose frame number is in vcpu0's edx (190-198). It indexes the p2m array with that page's store_mfn and console.domU.mfn fields (200-210) without comparing them with `dinfo->p2m_size`, and writes the results back into the page.
  - The stub-domain branch comes from Qubes patch 0612 "libxl: Properly suspend stubdomains" (dev-qubes `a53937a10e`, 2022-09-16). Upstream's libxl__dm_resume only sends QMP `cont` for QEMU_XEN.
- **Reach.**
  - The stub domain chooses every input. It can shut itself down with SHUTDOWN_suspend without any privilege, and it owns vcpu0's registers and the page it names there. Qubes runs the stub domain to keep the HVM qube's device emulation out of dom0, so its values count as guest-supplied.
  - dom0 runs this code whenever it unpauses that HVM qube through libvirt. That happens on qvm-unpause, and at host wake-up for a qube that qubesd paused because PV suspend was unsupported (facts above). Patch 0006 unpauses the stub domain first, and then libxl_domain_unpause runs libxl__dm_resume for the HVM domain.
  - The PV-suspend path, pMSuspendForDuration and then pMWakeup (libxl_domain_resume with suspend_cancel 1), takes the cooperative resume and doesn't reach the p2m code.
- **Effect.** An out-of-bounds read in dom0's libvirt libxl daemon at an index the stub domain picks, anywhere in the 64-bit range, relative to the p2m mapping. Each value read goes into the stub domain's own page, which it can read once the resume completes. Depending on the index, the daemon crashes, which stops qube management through libvirt until the daemon restarts, or eight bytes of its memory per field reach the stub domain. Which of these happens, and whether a real stub domain gets the qube unpaused in that state, needs a test.
- **What a test should observe.** A Qubes 4.3.2 host with an HVM qube on the Linux stub domain. A test stub domain writes a store_mfn value at or above its p2m size into its start_info page, then shuts itself down with SHUTDOWN_suspend. The qube is then paused and unpaused with qvm-pause and qvm-unpause. The libvirt daemon runs under valgrind, or with core dumps on.
  - Expected: the libxl log line "Resuming modern stubdomain: ID <n>", then an invalid read at xg_resume.c:204-210 or a SIGSEGV of the daemon there.
  - Control 1: a store_mfn value inside the p2m shows the field rewritten to that p2m entry after the unpause, which proves the non-cooperative resume ran.
  - Control 2: the same stub domain state under host suspend through pMSuspendForDuration and pMWakeup shows neither.
- **What a fix has to do.** The stub-domain branch should resume a suspended stub domain cooperatively, or resume it only when libxl suspended it. xc_domain_resume_any should check both fields against `dinfo->p2m_size` before using them.
- **Newer code and the other tree.** r44 has the same branch (libxl_dom_suspend.c:662; only the qemu-traditional case is gone), and so does dev-qubes (662). xg_resume.c and xg_core_x86.c are identical in r43 and r44, and xg_resume.c was last changed in dev-qubes in `b24a0f3c5e` (Nov 2023). xsa-history.tsv has no entry for either function.
- **Earlier reports.** None in the tracker or the lane records. I searched both for xc_domain_resume_any, "Resuming modern stubdomain" and dmrs->suspend_cancel. The only hits were this reviewer's synced lane copy and the patch files. The r44 reviewer XF44-0226 marked libxl__dm_resume clean, so the r44 copy at 662 has no lead of its own.

## X43-0072-02 (duplicate X44-0226-02)

domain_suspend_common_wait_guest_evtchn first re-arms the wait (313; libxl__ev_evtchn_wait unmasks the port) and only then checks whether the guest has suspended. evtchn_fd_callback keeps looping while the fd stays readable (libxl_event.c, identical in r43 and r44). R4.3 reaches it the way R4.4 does: at host sleep, qubesd calls pMSuspendForDuration for every running qube, which runs libxl_domain_suspend_only in the libvirt daemon, and any PVH or HVM qube can publish a port in device/suspend/event-channel. My reading: needs-lab with XV-024's test description. The lab run should include an r43 host.

## X43-0072-03 (duplicate X44-0226-01)

When the 60 s wait for the guest's acknowledgement runs out, the cancel transaction commits successfully. That leaves rc at 0 in the `if (!rc)` branch after the commit (356-361), so the suspend is reported as successful while the qube keeps running. Only the qube that ignored the request is misreported. code-note.

## X43-0072-04 (refuted)

The cancel transaction retries on EAGAIN (342-363). The reason is the same as for X44-0226-03: while dom0's transaction is open, C xenstored rate-limits the guest's writes. The guest can make the commit fail only a few times, so the loop ends.

## X43-0072-05 (duplicate X44-0226-04)

libxl__domain_suspend_dispose (118-134) doesn't undo what xc_suspend_evtchn_init_exclusive set up in init_inner: the lock file fd and the port bound on the shared CTX->xce. My reading: needs-lab with XV-024's test description, counting fds and ports per host suspend and per soft reset the guest requests. The lab run should include an r43 host.

## X43-0072-06 (duplicate X44-0226-05)

An unparsable value in the guest's device/suspend/event-channel (atoi through xs_suspend_evtchn_port, 48) only fails that qube's own suspend. xc_await_suspend drops other ports' pending events from the shared handle only when two suspends run in one context at once, and qubesd issues them one after another. code-note.

## X43-0073-01 (refuted)

Qubes patch 0616 wraps the feature check and the control/shutdown write in a transaction that retries on EAGAIN (790-820). It's refuted for the same reason as X44-0227-01: xenstored's write rate limit bounds the guest's collisions.

## X43-0073-02 (code-note)

- **Code.** libxl_domain_shutdown and libxl_domain_reboot (844-872) allocate the xswait state with GCNEW and never call libxl__xswait_init. The zeroed memory leaves `watch_ev.slotnum` at 0, which libxl__ev_xswatch_isregistered counts as registered (libxl_internal.h:1197-1198). If libxl__xswait_start fails (libxl_aoutils.c:45-62), libxl__xswait_stop deregisters that watch. The failure is either the timer registration or the xs_watch registration failing before slotnum is set. xs_unwatch then gets a NULL path, and slot 0 of the context's watch table goes on the free list while another watch may hold it.
- **Other users.** Every other libxl__xswait_start user initialises its state first: libxl_create.c:2224 and 2325, libxl_device.c:745, libxl_dm.c:2307, libxl_dom_suspend.c:33, libxl_event.c:1071, libxl_exec.c:274, and libxl_pci.c:1147 and 2402.
- **Reach.** dom0's watch registration fails only on dom0-side errors, such as a lost xenstored connection or no memory. The path is fixed, and xenstored's watch quota doesn't apply to dom0 (domain_watch returns 0 for a privileged connection, tools/xenstored/domain.c:1672-1677). In R4.3 these calls run in the libvirt daemon (libvirt shutdown, XV-024), so that daemon is the process that would crash, and only after such a dom0 failure.
- **Newer code.** Neither function initialises the state in r44 or dev-qubes. No earlier report.

## X43-0073-03 (duplicate X44-0227-02)

When the stub domain is destroyed, dm_destroy_cb sends SIGHUP to the pid in image/qmp-proxy-pid (1326-1333, through libxl__kill_xs_path). It doesn't check that the pid still belongs to the proxy. The pid goes stale as in X43-0071-01. Cleanup is also skipped when the guest's dm-version node is removed first. Both are slips in dom0's own process handling, with no value a guest chooses. code-note.

## X43-0074-01 (duplicate X44-0228-01)

domain_s3_resume sends QMP system_wakeup without a timer (2201), so a QMP server that never answers holds the operation and the QMP lock. r43 also has a qemu-traditional branch that sets HVM_PARAM_ACPI_S_STATE. Only libxl_send_trigger with S3RESUME reaches the function, for example `xl trigger`. libvirt doesn't call it that way. code-note.
