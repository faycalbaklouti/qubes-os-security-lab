VERDICT X43-0057-01: duplicate XEN-KITS-stime2tsc (patchless report mailed to security@xenproject.org on 2026-12-16, tracker ops/completion-2026-12-12/ACTIONS.md:859; proof proofs/xenproject__xen__stime2tsc-overflow)
VERDICT X43-0058-01: duplicate V-011-02 (same function text in r44; R/XV-011/VARIANTS.md judged it code-note, and I agree)
VERDICT X43-0062-01: duplicate tracker work/EXP-U16/SUMMARY.md:16 (C1 controls such as `c2 9b` pass the patch 1009 filter, shown live on perf2bm; XV-022 judged the r44 copy X44-0211-01 the same way)
VERDICT X43-0062-02: duplicate tracker C-04 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:35 and :191; XV-022 judged the r44 copy X44-0211-02 the same way)
VERDICT X43-0064-01: duplicate X44-0216-01 (same code in r44; R/XV-023/VERIFY.md judged it needs-lab, and I agree)
VERDICT X43-0064-02: duplicate X44-0216-02 (same code in r44; R/XV-023/VERIFY.md judged it code-note, and I agree)
VERDICT X43-0064-03: duplicate X44-0216-03 (same code in r44; R/XV-023/VERIFY.md judged it confirmed-source, and I agree)
VERDICT X43-0064-04: duplicate X44-0216-04 (same code in r44; R/XV-023/VERIFY.md judged it code-note, and I agree)
VERDICT X43-0064-05: duplicate X44-0226-04 (same code in r44; R/XV-024/VERIFY.md judged it needs-lab and its reach covers repeated soft resets, and I agree)
VERDICT X43-0065-01: duplicate V-023-01 (R/XV-023/VARIANTS.md, needs-lab, the driver-domain case) and tracker C-05 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md, the dom0 case)
VERDICT X43-0065-02: duplicate V-023-03 (R/XV-023/VARIANTS.md; tracker fix dbebc8f "libxl: initialise dominfo before the first exit of device removal")
VERDICT X43-0065-03: code-note
VERDICT X43-0066-01: duplicate X44-0218-01 (same code in r44; R/XV-023/VERIFY.md judged it needs-lab, and I agree)
VERDICT X43-0066-02: duplicate X44-0218-02 (same code in r44; R/XV-023/VERIFY.md judged it needs-lab, and I agree)
VERDICT X43-0066-03: duplicate X44-0218-03 (same code in r44; R/XV-023/VERIFY.md judged it code-note, and I agree)
VERDICT X43-0066-04: duplicate X44-0218-04 (same code in r44; R/XV-023/VERIFY.md judged it code-note, and I agree)
VERDICT X43-0066-05: duplicate X44-0218-05 (same code in r44; R/XV-023/VERIFY.md judged it code-note, and I agree)
VERDICT X43-0066-06: duplicate X44-0218-06 (same code in r44; R/XV-023/VERIFY.md judged it code-note, and I agree)

# XV-033: second review of the leads of XF43-0057 to XF43-0066

The finders ran on Gemini 4 Neon. This review ran on Claude Opus 5.5. I read every lead in the r43 tree (`/srv/lanes/xenwave/trees/r43`) and compared it with r44 and with QubesOS/xen dev-qubes at `119f9b8f47` (lab host clone, 22 Nov). Paths are r43 unless another tree is named. R is `/srv/qubes-lab/runs/completion-20261212`.

There are 18 leads. Seventeen repeat items that were already judged: tracker items, the stime2tsc report mailed on 16 Dec, or r44 copies of the same code that XV-011, XV-022, XV-023 and XV-024 judged. One lead is new, and it is a code-note (X43-0065-03). Five of the duplicates point to items already marked needs-lab (X44-0216-01, X44-0226-04, V-023-01, X44-0218-01 and X44-0218-02). The r43 code is the same, so those lab tests cover Qubes OS 4.3 as well.

To check "same code", I hashed each function's text, from its definition line to the closing brace, in all three trees. Eleven libxl functions sit behind these leads: backend_watch_callback, add_device, remove_device, libxl_device_events_handler, libxl__initiate_device_generic_remove, device_qemu_timeout, libxl__live_device_backend_path, libxl__device_add_async, do_domain_soft_reset, soft_reset_dm_suspended and domain_soft_reset_cb. Each hashes the same in r43, r44 and dev-qubes. `__update_vcpu_system_time()` hashes the same in r43 and r44.

## X43-0057-01 | xen/arch/x86/time.c:1153 | stime2tsc() wraps for far deadlines

**Code.** stime2tsc() (time.c:1153-1167) subtracts the CPU's time stamp from the deadline (1162). It passes the whole difference to scale_delta() (1166), which shifts it left without a check (141) and keeps 64 bits of the product. A deadline far enough ahead, about 2^62 ns at a 2 to 3.5 GHz TSC, comes back as a much smaller TSC value.

**Reach.** VCPUOP_set_singleshot_timer copies a 64-bit absolute timeout from the guest and rejects only one in the past (common/domain.c:1961). It then passes the timeout to set_timer() (1973). do_set_timer_op() replaces any timeout more than 2^50 ns ahead (sched/core.c:2021), but this path has no such limit. When that timer is the nearest one on a CPU, timer_softirq_action() (common/timer.c:527-536) hands it to reprogram_timer(). That function writes stime2tsc() of the deadline to MSR_IA32_TSC_DEADLINE (apic.c:1309). PVH and HVM qubes can make the call.

**Effect.** A deadline in the past fires at once while the timer is still not due, so the same deadline is programmed again. The earlier report shows the host CPU stalling.

**Newer code.** r44 and dev-qubes (time.c:1179) skip the conversion for negative deltas, but they still call the same scale_delta(). No XSA in xsa-history.tsv touches time.c.

**Earlier reports.** XEN-KITS-stime2tsc was mailed to security@xenproject.org on 16 Dec (ACTIONS.md:859), with the tracker proof proofs/xenproject__xen__stime2tsc-overflow (R/XEN-KITS-PUBLIC/VERDICTS.md:82-102). The r44 lead X44-0199-01 covers the same path. VARIANTS.md V-033-01 is a separate r43 defect in the other branch of the same reprogram_timer().

## X43-0058-01 | xen/arch/x86/time.c:1634 | the time update writes through the shared dummy vcpu_info

**Code.** vcpu_info_reset() points every vCPU with an id of 32 or more at the one global dummy_vcpu_info until the guest registers its own (common/domain.c:126-134). __update_vcpu_system_time() (time.c:1629-1658) returns early only for a NULL map (1634). For such a vCPU it reads and bumps the version field of the shared dummy (1647), then copies that version into the vCPU's secondary time area through update_secondary_system_time() (1655, 1675). Other CPUs update the same dummy at the same time. Its version can therefore repeat, and one vCPU's secondary area can carry the same even version on two different records.

**Reach.** Only a guest that brings up vCPUs numbered 32 or higher without VCPUOP_register_vcpu_info, but registers a secondary time area for them. The guest chooses this itself. Linux registers a vcpu_info for every vCPU it brings up.

**Effect.** That guest can read a torn record from its own secondary time area. The writes stay in the dummy, which is Xen's memory and no guest can map, and in the guest's own area. No other domain's data is read or written, so this is a code-note.

**Newer code.** Same text in r44 (hashes match). dev-qubes has the same early return at 1634.

**Earlier reports.** V-011-02 (R/XV-011/VARIANTS.md, r44 time.c:1765) is this function, judged code-note. X44-0004-01 and X44-0101-01 are other writers of the same dummy.

## X43-0062-01 | tools/console/client/main.c:254 | the console filter replaces only ESC

**Code.** With replace_escape set, the default since Qubes patch 1009, console_loop() replaces only 0x1b with `.` (main.c:254-259) before it writes the qube's console bytes to stdout. UTF-8 encoded C1 controls (`c2 9b` is CSI), raw 8-bit C1 bytes and the other C0 controls pass unchanged.

**Reach.** A qube writes these bytes to its console, and they reach the terminal of a dom0 user who runs `xl console`. Qubes' own console service (qubes-core-admin `qubes-rpc/admin.vm.Console`) connects to the pty with socat and doesn't use this client.

**Effect.** It depends on the terminal. EXP-U16 showed `c2 9b` passing the filter live.

**Newer code.** Same in r44 and in dev-qubes (commit 98b3ff7d31).

**Earlier reports.** Tracker work/EXP-U16/SUMMARY.md:16 and advisory 08-LOW (commit aca3554). XV-022 judged the r44 copy X44-0211-01 a duplicate of the same item, and its V-022-01 covers the same ESC-only filter in xenconsoled's log writer.

## X43-0062-02 | tools/console/client/main.c:394 | `case 'e'` falls through into `case 'r'`

**Code.** Qubes patch 1009 put `case 'r': replace_escape = 0;` between the end of `case 'e'` and its `break` (main.c:394-405). It did the same in xl (xl_console.c:50-53), which then exports XEN_CONSOLE_REPLACE_ESCAPE=0 (57). libxl passes `--escape` only when xl was given `-e`. So `xl console -e <char>` turns the filter off, and plain `xl console` keeps it on.

**Reach.** Only a dom0 user's own command line. The class of the defect is code-note.

**Earlier reports.** Tracker C-04 (audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:35 and :191), shown live in EXP-U16 (`-e ^]` passes `1b 5b 33 31 6d`). XV-022 judged the r44 copy, X44-0211-02, a duplicate of C-04 too.

## X43-0064-01 | tools/libs/light/libxl_create.c:2286 | a failed soft reset closes descriptor 0

**Code.** do_domain_soft_reset() allocates its state zero-filled (GCNEW at 2310) and never calls libxl__domain_build_state_init() on it. The only call is in initiate_domain_create (1401). So build_state.dm_monitor_fd is 0, not -1. Every failure in domain_soft_reset_cb() calls domcreate_complete() (2286) before initiate_domain_create runs: a failed destroy (2259), a failed toolstack record restore, or a failed rename of the device model save file (2277). domcreate_complete() calls libxl__domain_build_state_dispose() (2124), and that function closes dm_monitor_fd whenever it is 0 or more (1039-1047).

**Reach.** libvirt 12.8.0 answers every SHUTDOWN_soft_reset with a synchronous `libxl_domain_soft_reset(ctx, &d_config, id, NULL, NULL)` (src/libxl/libxl_domain.c:566-591, read from the v12.8.0 source, the version in qubes-core-libvirt). For an HVM qube with a running Linux stubdomain, libxl__domain_suspend_device_model() takes the `dm_dsps` branch. It suspends the stubdomain and does not save QEMU state with libxl__qmp_suspend_save(), so no save file exists and the rename at 2277 always fails. I checked that branch myself because XV-023's verdict rests on it.

**Effect and test.** As XV-023 describes them: the libvirt daemon closes fd 0. That is /dev/null the first time, and whatever took number 0 on later soft resets.

**Newer code.** Byte-identical in r44 and dev-qubes.

## X43-0064-02 | tools/libs/light/libxl_create.c:2391 | soft_reset_dm_suspended() ignores its rc

soft_reset_dm_suspended() (2391-2415) never reads its `rc` argument. It disposes the suspend state (2400), releases the domain from xenstored (2408) and destroys it in soft-reset mode whether the device model suspend worked or not. The qube asked for its own reset, and a failed reset ends with libvirt destroying that qube. Nothing outside it changes, so this is a code-note, as XV-023 judged X44-0216-02.

## X43-0064-03 | tools/libs/light/libxl_create.c:2319 | early errors leak the saved config copy

libxl_domain_config_copy() (2319) allocates the copy outside the gc. The early exits before the device model suspend all jump to `out` and return AO_CREATE_FAIL (2388) without libxl_domain_config_dispose(). Those exits are the domain path, the store and console ring-refs, console/tty, the toolstack record and the suspend init (2379). Each failed soft reset leaks one copy in the libvirt daemon. libvirt then destroys the qube, so the leak repeats only when dom0 starts it again. Defect, reach and bound are all in the code: confirmed-source, low impact, as XV-023 judged X44-0216-03.

## X43-0064-04 | tools/libs/light/libxl_create.c:2328 | the async state keeps the address of a local

`cdcs->domid_out = &domid_out` (2328) stores the address of a local variable (2307), and domain_create_cb() writes through it (2425). With a callback in ao_how, the initiator returns AO_INPROGRESS at once and the write lands in a dead stack frame. libvirt (above) and xl (xl_vmcontrol.c:943, ao_how 0) both call synchronously. For them, libxl__ao_inprogress() runs the event loop inside this frame until the operation completes. Only an asynchronous API user can hit it, and that is a dom0 program's choice: code-note.

## X43-0064-05 | tools/libs/light/libxl_create.c:2400 | soft reset never releases the suspend event channel

libxl__domain_suspend_init_inner() (libxl_dom_suspend.c:22-66) binds the port the guest published, using xc_suspend_evtchn_init_exclusive() (55). That call also opens and locks a lock file. Only xc_suspend_evtchn_release() undoes it, and libxl calls that only on the save path (libxl_dom_save.c:465). The soft-reset path calls libxl__domain_suspend_dispose() (2400, 118), which only cancels the wait. The node device/suspend/event-channel is writable by the guest (libxl_create.c:919-921, `rwperm`), and every soft reset that libvirt runs binds the port again. That is one open fd and one dom0 event channel per soft reset in the libvirt daemon. XV-024 judged the same missing release, X44-0226-04, needs-lab, and its reach names this loop.

## X43-0065-01 | tools/libs/light/libxl_device.c:87 | the live backend path can be NULL

**Code.** libxl__live_device_backend_path() (78-95, Qubes patch 605, numbered 0606 on release4.3) returns NULL for any xenstore read error other than ENOENT (89). libxl__initiate_device_generic_remove() uses the result at once (1039): it builds state_path and online_path from it and, when backend_domid is 0, passes it to libxl__backendpath_parse_domid() (1053).

**Reach.** In dom0 the node is dom0's own, so a read error needs xenstored itself to fail. That is tracker C-05, and only dom0 is involved. A driver domain is different. /libxl/<domid> is created with `noperm` (libxl_create.c:899), and C xenstored answers EACCES for a node the caller may not read (tools/xenstored/core.c:963-977, 983-991). So in every Qubes qube that runs xl devd and backs devices, the helper returns NULL on every removal. qubes-core-agent-linux ships xendriverdomain.service and enables it in its preset. xenstored then refuses the name "(null)/state" (valid_chars, core.c:1192), and the removal ends at once. In a driver domain backend_domid is not 0, because libxl__parse_backend_path() fills it in, so the sscanf of NULL is not reached there.

**Effect.** V-023-01 lists the effects in the driver domain: no "offline" hotplug call, the backend directory left behind, and a timeout in dom0. The early exit is also what triggers X43-0066-02 on every removal.

## X43-0065-02 | tools/libs/light/libxl_device.c:1055 | dominfo is disposed before it is initialised

When backend_domid is 0 and the backend path doesn't parse, the `goto out` at 1055 runs before libxl_dominfo_init() (1058), and `out` disposes the uninitialised struct (1150). backend_domid is 0 only in a toolstack-side call, where the path comes from dom0's own /libxl tree, so only dom0 reaches this. It duplicates V-023-03, and the tracker already carries the fix (dbebc8f).

## X43-0065-03 | tools/libs/light/libxl_device.c:1184 | device_qemu_timeout() reads and writes outside its transaction

VERDICT X43-0065-03: code-note

**Code.** device_qemu_timeout() (1156-1204) starts a xenstore transaction `t` in its retry loop (1172), then passes XBT_NULL instead of `t` to the read of the backend `state` (1184) and to the write of Closed (1188). The transaction holds no operation, so its commit always succeeds and the check before the write is not atomic. If the backend changes or removes `state` between the read and the write, libxl still writes 6. That re-creates the node in a directory the backend has just cleaned up, or overwrites a newer value. The comment above the read says the check exists for exactly that case, a QEMU backend in a driver domain that has already cleaned up. The fix is to pass `t` to both calls.

**Reach.** The timer is registered only by libxl__initiate_device_generic_remove() in the toolstack domain (1072-1080). It covers only QEMU-backed devices (QEMU_BACKEND: qdisk, vfb, qusb, 9pfs and vkbd, libxl_internal.h:752-757) of a domain that is paused, dying or shut down. Qubes creates none of these devices for its qubes. It uses blkback, not qdisk, and has no vfb or 9pfs. vkbd is off by default (Qubes patch "libxl: disable vkb by default", and qubes-core-libvirt patch 0017). The other side of the race would be the QEMU backend, in a stubdomain or driver domain, of a device that is being removed anyway.

**Effect.** At most a leftover or overwritten `state` node for a device that libxl is tearing down after its 10 s timeout. device_hotplug() runs next either way. Nothing reaches Xen or another domain.

**Newer code.** Same text in r44 and dev-qubes.

**Earlier reports.** None as a lead or a tracker item. The r44 ledger row of XF44-0217 names the XBT_NULL use in its reason but keeps the verdict `clean`.

## X43-0066-01 to -06 | tools/libs/light/libxl_device.c | xl devd (r43 lines; XV-023 judged the r44 copies)

- **X43-0066-01** (code at 1786-1866). backend_watch_callback() allocates a nested ao with malloc on every watch event (1786, libxl_event.c:2438). Take a device already in the list whose `state` or `online` changes without being both Closed and offline (the else-if at 1851). No branch frees that ao (1858). A client qube makes netback in its netvm rewrite the backend `state` each time the client cycles its frontend state, so the client sets the rate. needs-lab (XV-023, X44-0218-01).
- **X43-0066-02** (1758, 1771, 1855). remove_device() calls libxl__initiate_device_generic_remove() (1758). When that returns through its `out` label, device_hotplug_done() (1436-1452) calls device_complete(). device_complete() frees the nested ao, struct included (1572, libxl_event.c:2450-2458). remove_device() then allocates on the freed ao's gc in the LOGD at 1771, and backend_watch_callback() hands the same gc to check_and_maybe_remove_guest() (1855). In a Qubes driver domain that early exit happens on every removal (X43-0065-01). needs-lab (XV-023, X44-0218-02).
- **X43-0066-03** (1706). add_device() returns 0 when a second qdisk or 9pfs device only raises pvqemu_refcnt. Nothing is dispatched, and the caller doesn't free the nested ao. dom0 sets the backend kind, and Qubes uses neither kind: code-note.
- **X43-0066-04** (1738). remove_device() lowers pvqemu_refcnt before libxl__destroy_qemu_xenpv_backend(), which can fail. The device then stays in the list, and the next attempt lowers the count below zero. qdisk and 9pfs only: code-note.
- **X43-0066-05** (1876, 1899, 1930). libxl_device_events_handler() keeps `ddomain` on its stack and registers its watch before AO_INPROGRESS. xl devd calls it with ao_how 0 (xl_misc.c:204), so the event loop runs inside this frame for the daemon's whole life: code-note.
- **X43-0066-06** (2035, 2055, 2117). libxl__device_add_async() ignores the result of set_xenstore_config() (2035) and of libxl__device_generic_add() (2055) before committing its transaction. The synchronous libxl__device_add() ignores only set_xenstore_config() (2117) and checks libxl__device_generic_add() (2119-2123). Both are dom0's own xenstore writes: code-note.
