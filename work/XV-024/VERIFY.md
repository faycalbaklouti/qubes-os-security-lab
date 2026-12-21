# XV-024: second review of the leads in X44-0225 to X44-0234

VERDICT X44-0226-01: code-note
VERDICT X44-0226-02: needs-lab
VERDICT X44-0226-03: refuted
VERDICT X44-0226-04: needs-lab
VERDICT X44-0226-05: code-note
VERDICT X44-0227-01: refuted
VERDICT X44-0227-02: code-note
VERDICT X44-0228-01: code-note
VERDICT X44-0229-01: needs-lab
VERDICT X44-0229-02: duplicate X44-0226-02
VERDICT X44-0229-03: code-note
VERDICT X44-0229-04: code-note
VERDICT X44-0230-01: duplicate X44-0229-03
VERDICT X44-0230-02: code-note
VERDICT X44-0230-03: code-note
VERDICT X44-0231-01: needs-lab
VERDICT X44-0231-02: code-note

Reviewer: Claude Opus 5.5 (anthropic/claude-opus-5-5), another model family than the Gemini 4 Neon reviewer lanes XF44-0225 to XF44-0234. XF44-0225, 0232, 0233 and 0234 noted no leads. Line numbers refer to the r44 tree in /srv/lanes/xenwave/trees/r44 unless a line says r43, dev-qubes or libvirt. "dev-qubes" is QubesOS/xen `119f9b8f47` (22 Nov 2026) in /srv/qubes-lab/repos/xen on the lab host. In dev-qubes, libxl_dom_suspend.c, libxl_event.c, libxl_internal.c, libxl_qmp.c, libxl_aoutils.c and tools/libs/guest/xg_suspend.c are byte-identical to r44. libxl_domain.c and libxl_create.c differ only by r44's XenGT (vgt) helpers. The upstream staging history (GitHub mirror commit feeds, read 21 Dec) shows no later change to any lead line. The only newer commit near them is noted at X44-0227-02. r43 has the same code at every lead; its line numbers are given where they differ. I ran no tests and wrote no test code.

## Qubes facts used for reach

- **Suspend.** On host sleep, qubesd's internal.SuspendPre suspends every running qube (qubes-core-admin main `fb2b66d8`, qubes/api/internal.py:362-383). QubesVM.suspend() calls libvirt pMSuspendForDuration (qubes/vm/qubesvm.py:2172-2177), a blocking call from qubesd's single event-loop thread, so libvirt receives the suspends one at a time and qubesd waits for each. libvirt's libxlDomainPMSuspendForDuration calls `libxl_domain_suspend_only(cfg->ctx, domid, NULL)` (libvirt 10.5.0 with the Qubes patches, src/libxl/libxl_driver.c:1491). `cfg->ctx` is the one libxl context libvirtd uses for every domain. ERROR_NOPARAVIRT becomes VIR_ERR_OPERATION_UNSUPPORTED and qubesd pauses the qube instead; any other error makes SuspendPre fail with "Failed to suspend some qubes".
- **libvirt and libxl.** libvirtd registers libxl's osevent hooks (libxl_driver.c:714) and event callbacks with LIBXL_EVENTMASK_ALL (579, 720). All its libxl calls pass a NULL ao_how, so they are synchronous. It never calls libxl_ao_abort or libxl_event_wait (tracker work/EXP-U29/step4/libvirt-10.5.0-libxl-calls.txt).
- **Soft reset.** When a guest shuts down with SHUTDOWN_soft_reset, libvirt calls libxl_retrieve_domain_configuration and then libxl_domain_soft_reset on the shared context, with no configuration switch (libvirt src/libxl/libxl_domain.c:497-521; libvirt master the same at 566-582).
- **Shutdown.** On R4.4, qubesd shuts a qube down with `xl shutdown -F <name>` (qubesvm.py:2059-2062, commit bc93a9b3, May 2026), a separate process with its own context. The R4.3 branch uses libvirt shutdown, that is libxl_domain_shutdown in libvirtd's context.
- **Guest-writable nodes.** libxl__domain_make creates device/suspend/event-channel, control/shutdown and control/feature-* with read-write permission for the guest (libxl_create.c:893-926). Qubes' libxl__domain_pvcontrol then makes the guest the owner of control/shutdown (libxl_domain.c:775-777, 812).
- **xenstored.** Qubes builds C xenstored (qubes-vmm-xen xen.spec.in:4, `build_ocaml 0`). Its write rate limit debits an unprivileged domain's direct writes only while some transaction is open (tools/xenstored/domain.c:369-384): a burst of 10 writes, then 200 writes per second shared by all domains (182-185). A domain with negative credit is not read from (526-533).

## X44-0226-01 | libxl_dom_suspend.c:350

- **Code.** When the 60 s xswait for the guest's acknowledgement times out, `domain_suspend_common_pvcontrol_suspending()` clears control/shutdown inside a transaction (335-356). A successful commit returns 0 (libxl__xs_transaction_commit, libxl_xshelp.c:259-274). The `if (!rc)` branch at 350 then logs "guest didn't acknowledge suspend, cancelling request" and jumps to `err:` with rc still 0, so `domain_suspend_common_done(egc, dsps, 0)` (372) reports success. The evtchn path sets ERROR_GUEST_TIMEDOUT in the same situation (461-463); this path sets no error.
- **Reach.** Any PVH or HVM qube that has control/feature-suspend = "1" and no suspend event channel takes this path when dom0 suspends it. That is every Linux qube at each host sleep. The qube only has to leave control/shutdown at "suspend" for 60 s. A Linux stub domain reaches it too (dm_dsps, 170-176), and so does the save path (505).
- **Effect.** libxl_domain_suspend_only returns 0, libvirt marks the domain PMSUSPENDED (libxl_driver.c:1504) and qubesd records it as suspended while it keeps running. At wake-up, libvirt's libxl_domain_resume(…, 1) on a running domain is harmless. If a stub domain declines, its HVM qube's suspend also reports success (domain_suspend_device_model_domain_callback, 147-154). On the save path, xc_domain_save re-checks the shutdown code and fails the save (tools/libs/guest/xg_sr_save.c:346-352). Only the domain that declined to suspend is misreported, and Xen pauses every domain during host S3 anyway (freeze_domains, called at xen/arch/x86/acpi/power.c:191 and defined at xen/common/domain.c:2524-2537). No other domain is affected, so no test is needed for this verdict.
- **Newer code and r43.** Unchanged in dev-qubes and upstream staging. r43 has the same code at 342-379.
- **Earlier reports.** None. ENTRY-XEN-20261217/INVENTORY.md:106 marked libxl_dom_suspend.c:232-375 clean in round R25.

## X44-0226-02 | libxl_dom_suspend.c:306 (with libxl_event.c:904, X44-0229-02)

- **Code.** On the event-channel suspend path (247-266), libxl binds the port the guest published in device/suspend/event-channel, notifies it, and waits with `libxl__ev_evtchn_wait()` plus a 60 s timer. Each notification runs `domain_suspend_common_wait_guest_evtchn()`. It first re-arms the wait: line 306 calls libxl__ev_evtchn_wait, which unmasks the port (libxl_event.c:997) and relinks the waiter (1005). It then asks Xen whether the domain has shut down (410-431), and returns false while the domain still runs. Its caller `evtchn_fd_callback()` loops `for (;;)` while `libxl__fd_poll_recheck()` reports the evtchn fd readable (libxl_event.c:904-941), and returns only when nothing is pending. The loop runs under CTX_LOCK. The 60 s timer can only run after fd callbacks return (afterpoll_internal, 1430-1468) or from libxl_osevent_occurred_timeout, which first takes CTX_LOCK (1525).
- **Reach.** Any PVH or HVM qube can allocate an unbound event channel for dom0 and write its number into its own device/suspend/event-channel (read-write, libxl_create.c:897-900). libxl then uses this path when dom0 suspends the qube, so at every host sleep. The qube sends EVTCHNOP_send on its end in a loop; that needs no privilege under the dummy XSM policy. A Linux stub domain reaches the same code as dm_dsps.
- **Effect.** One loop iteration costs a poll, a read, a write and a domctl. If the qube makes the port pending again in every iteration, the libvirtd thread never leaves evtchn_fd_callback and the 60 s timeout never fires. libvirtd has one context for all domains, so all its libxl work stops, including libvirt's event-loop thread as soon as it calls libxl_osevent_occurred_*. qubesd waits inside pMSuspendForDuration, so host suspend and qube management hang for as long as the qube keeps sending.
- **What a lab test should observe.** Suspend a test qube that published a suspend event channel and sends on it in a tight loop, through qubesd or `virsh dompmsuspend`. Expected: a libvirtd thread at 100 % CPU in evtchn_fd_callback well past 60 s, no "guest did not suspend, timed out" line in the libxl log, and `virsh list` and qvm-ls blocking until the qube stops sending. After that, the suspend completes or times out normally.
- **Newer code and r43.** Identical in dev-qubes and upstream staging. libxl_event.c was last changed upstream in 2022. r43: libxl_dom_suspend.c:313, and libxl_event.c is identical.
- **Earlier reports.** None in the tracker. ENTRY-XEN INVENTORY.md:107 marked libxl_dom_suspend.c:48-60 clean.

## X44-0226-03 | libxl_dom_suspend.c:335

- **Code.** After the timeout, the transaction loop (335-356) retries whenever the commit returns +1 (EAGAIN). The lead says a guest can keep it retrying by rewriting control/shutdown.
- **Why refuted.** The commit fails only if a node the transaction read or wrote changed while it was open (tools/xenstored/transaction.c:358-432). While dom0's transaction is open, xenstored debits every direct write of an unprivileged domain and stops reading a domain whose credit is negative. After a burst of 10 writes, the guest gets at most its share of 200 writes per second. dom0's transaction is four short requests on a local socket, so few attempts can collide and the loop ends after a few rounds. The allocations per round on the AO gc are bounded by the same count. Retry-on-EAGAIN is libxl's normal transaction pattern, and xenstored's write rate limit is what makes it terminate.
- **The other half of the lead.** Watch events on control/shutdown before the timeout (317-321) are the X44-0229-01 defect and are judged there.
- **Newer code and r43.** Unchanged everywhere. r43 has the same code at 342-363.

## X44-0226-04 | libxl_dom_suspend.c:118

- **Code.** `libxl__domain_suspend_init_inner()` sets up the guest-published port with `xc_suspend_evtchn_init_exclusive()` (55-56). That call:
  - opens and fcntl-locks /var/run/xen/suspend-evtchn-<domid>.lock, keeping the fd in guest_evtchn_lockfd;
  - binds an interdomain port on the shared CTX->xce;
  - subscribes the domain for suspend (xg_suspend.c:43-101, 159-187).

  Only `xc_suspend_evtchn_release()` undoes this (xg_suspend.c:150-157). libxl calls it only in domain_save_done (libxl_dom_save.c:324-326), and there only for the guest's binding. `libxl__domain_suspend_dispose()` (118-134) cancels the libxl wait, which only unlinks the waiter (libxl_event.c:1013-1024), and leaves the port bound and the lock fd open. So each of these leaks one open fd and one bound dom0 port whenever the guest published a usable port: `libxl_domain_suspend_only()` (libxl_domain.c:551-577), and `do_domain_soft_reset()` (libxl_create.c:2357-2361, then soft_reset_dm_suspended at 2378). When the stub domain's state fails to initialise at 101-108 after the guest's succeeded, the guest's binding leaks the same way.
- **Reach.** Any PVH or HVM qube can publish a port, since the node is read-write for it. Host sleep calls suspend_only once per suspend. A qube can also request SHUTDOWN_soft_reset as often as it likes: libvirt answers every request with libxl_domain_soft_reset on its shared context, and do_domain_soft_reset binds the published port again each time.
- **Effect.** Each cycle leaves one more open fd and one more bound port in libvirtd. Running libvirtd out of fds would break libvirt for every qube, and running dom0 out of event channels would break new backends and domain starts. The code doesn't show how fast libvirt completes soft resets, or whether soft reset works end to end for Qubes' PVH and HVM qubes, so the rate needs a test.
- **What a lab test should observe.** Count libvirtd's open fds that point at /run/xen/suspend-evtchn-<domid>.lock (`ls -l /proc/<pid>/fd`) and dom0's bound event channels (for example `xl debug-keys e`) in two cases:
  - before and after host suspends of a qube that published a suspend event channel;
  - across repeated guest-initiated soft resets, each with a fresh unbound port in device/suspend/event-channel.

  Expected: one leaked fd and one leaked port per cycle, plus the soft-reset cycle rate a qube achieves.
- **Related history.** The XSA-368 fix (dev-qubes `dae3c3e8b2`, "libxl: Fix domain soft reset state handling", Feb 2021) added libxl__domain_suspend_dispose for the soft-reset path but no release. Qubes patch 0610 ("Properly suspend stubdomains") added dm_dsps, also without one. Variant V-024-02 covers the save path, which releases the guest's binding but not the stub domain's.
- **Newer code and r43.** Identical in dev-qubes, upstream staging and r43 (118-134).
- **Earlier reports.** None.

## X44-0226-05 | libxl_dom_suspend.c:48

- **Code.** Two points:
  - `xs_suspend_evtchn_port()` returns atoi() of the guest's string (tools/libs/store/xs.c:1447-1473). "foo" gives 0, and any value of 0 or more sends libxl down the event-channel path. A port that doesn't bind makes libxl_domain_suspend_only return ERROR_FAIL, with no fallback to control/shutdown.
  - Right after the bind, `xc_await_suspend()` reads pending ports from the shared non-blocking CTX->xce (libxl_event.c:944-970) until it sees its own, and drops the others (xg_suspend.c:129-146).
- **Reach and effect.** The first point only fails the suspend of the qube that wrote the value. A qube can already do that by not acknowledging, and the Qubes outcome is the same: libvirt reports VIR_ERR_INTERNAL_ERROR and SuspendPre fails. The second point drops another domain's pending suspend notification only when two suspends run in one context at once. qubesd issues them one after another, and the other suspend would still finish at its 60 s timeout check (453-468). No effect on another domain is under a guest's control. The stub-domain failure at 101-108 leaks the guest's binding, which is covered by X44-0226-04.
- **Newer code and r43.** Unchanged everywhere. r43 line 48.

## X44-0227-01 | libxl_domain.c:792

- **Code.** Qubes patch 0614 ("libxl: check control/feature-* before issuing pvcontrol command", 0616 in r43) wraps the feature check, the write of control/shutdown and the permission change in a transaction. The transaction retries on EAGAIN with no bound (792-822).
- **Why refuted.** Same reason as X44-0226-03. The loop keeps going only if every attempt collides with a guest write. While dom0's transaction is open, the guest's writes are rate-limited and xenstored stops reading the guest once its credit runs out, so the loop ends after a few attempts. The AO-gc allocations per attempt (797-806) are bounded by the attempt count.
- **Newer code and r43.** Same Qubes patch in dev-qubes. r43 line 790.

## X44-0227-02 | libxl_domain.c:1332

- **Code.** When a Linux stub domain is destroyed, `dm_destroy_cb()` sends SIGHUP to the pid in /local/domain/<stubdom>/image/qmp-proxy-pid (1328-1335, then libxl__kill_xs_path at libxl_aoutils.c:630-659). It doesn't check that the pid still belongs to the vchan-socket-proxy it started.
- **Reach.** dom0 writes the pid (libxl__spawn_record_pid, libxl_exec.c:140-158) into the stub domain's dom0-owned image subtree, which the stub domain can read but not write. After startup libxl detaches the proxy (qmp_proxy_confirm, then libxl__spawn_initiate_detach, libxl_dm.c:2466-2478), so the pid is freed as soon as the proxy exits. A compromised stub domain can make the proxy exit early by breaking its vchan. It can't choose the pid or make dom0 reuse it.
- **Effect, wrong-process signal.** A SIGHUP reaches an unrelated dom0 process only if dom0's pid counter wraps between the proxy's exit and the destroy. Fedora's systemd default sets pid_max to 4194304, and the attacker doesn't choose which process gets that pid.
- **Effect, skipped cleanup.** `libxl__stubdomain_is_linux_running(gc, target_domid)` (1329) reads the guest's /libxl/<domid>/dm-version. The guest's and the stub domain's destroys run in parallel (1139-1159). If the guest's devices_destroy_cb (1601) removes that path first, libxl__device_model_version_running returns -1 (libxl_internal.c:391-394; QEMU_XEN_TRADITIONAL in r43, 389-392). The proxy is then not signalled and its QMP sockets are not cleaned up, leaving one dom0 process behind per such destroy.
- **Why code-note.** Both effects are slips in dom0's own process handling, with no value a guest chooses.
- **Newer code and r43.** Unchanged in dev-qubes. Upstream staging `d06b56bc8f` (16 Nov 2026, "libxl: wait for QEMU exit before restarting a domain") makes libxl__kill_xs_path return the pid, but passes NULL for the QMP proxy, so this call behaves as before. r43 line 1328. Variant V-024-03 lists the other pid-based kills.
- **Earlier reports.** None in the tracker. In the neighbouring group verified by XV-023 (still running), lead X44-0223-01 (libxl_dm.c:2412) describes the same stale qmp-proxy-pid from the spawn side.

## X44-0228-01 | libxl_domain.c:2192

- **Code.** `domain_s3_resume()` sends QMP system_wakeup (2192) without the timer the other QMP senders in this file register (1944-1946, 2406-2408). libxl__ev_qmp has no timeout of its own, so a QMP server that never answers keeps the operation pending and holds the per-domain QMP lock.
- **Reach.** Only libxl_send_trigger(…, LIBXL_TRIGGER_S3RESUME) reaches it (2251-2253): `xl trigger <domain> s3resume` or another dom0 caller. libvirt calls libxl_send_trigger only with LIBXL_TRIGGER_POWER (libxl_driver.c:1324) and wakes domains with libxl_domain_resume (1549). A compromised stub domain can stall the call only after dom0 chose to run that command.
- **Effect.** The dom0 command hangs, and other QMP commands for the same domain wait for the lock. Only dom0 can trigger it.
- **Newer code and r43.** Unchanged. r43 has the same code plus a qemu-traditional branch (2175-2214). Variants V-024-04 and V-024-05 list two more QMP senders without a timer.

## X44-0229-01 | libxl_event.c:689

- **Code.** `watchfd_callback()` (681-757) takes watch events with xs_check_watch() in a `for (;;)` loop until the queue is empty, and calls each watch's callback inside the loop, under CTX_LOCK. For xswait watches, the callback reads the node again with a blocking xenstore read (xswait_xswatch_callback, libxl_aoutils.c:64-80) and keeps the value in the egc's gc until watchfd_callback returns. Each allocation also scans the gc's pointer table from index 0 (libxl__ptr_add, libxl_internal.c:56-61), so each iteration costs more than the last.
- **Reach.** Any domain that owns a node libvirtd is watching. Under Qubes defaults this includes:
  - a qube's control/shutdown while libvirtd waits for its suspend acknowledgement (60 s xswait);
  - the same node on R4.3 during a libvirt shutdown;
  - a network backend domain such as sys-firewall or sys-net, which owns /local/domain/<backend>/backend/vif/<domid>/<n>/state, the node libxl waits on when another qube's network device is attached or removed.

  While no transaction is open, xenstored doesn't rate-limit a guest's direct writes, so the domain can rewrite the node as fast as xenstored serves it. Each write queues one event for dom0.
- **Effect.** If events arrive at least as fast as the callback handles them, the libvirtd thread never leaves watchfd_callback and keeps CTX_LOCK. The xswait timeout never fires, all libxl work in libvirtd stops, and its memory grows with the number of events. Whether a guest can keep the queue full depends on how xenstored schedules its connections, which only a test shows.
- **What a lab test should observe.** Have a test qube rewrite its own control/shutdown to "suspend" in a tight loop while libvirt suspends it. Expected: libvirtd stays in watchfd_callback past the 60 s xswait limit with no "xswait timeout" debug line, other virsh and qubesd calls block, and libvirtd's RSS grows. Repeat with a backend domain rewriting a vif backend state node during a vif attach of another qube.
- **Newer code and r43.** Identical in dev-qubes, upstream staging and r43.
- **Earlier reports.** None in the tracker. In the neighbouring group verified by XV-023 (still running), lead X44-0213-01 (libxl_aoutils.c:75) describes the same defect from the callback side: the xenstore read and allocation per event in xswait_xswatch_callback. One lab item can cover both.

## X44-0229-02 | libxl_event.c:904

Duplicate of X44-0226-02. It is the same defect, seen from the loop side: evtchn_fd_callback loops while the fd is readable, and the suspend callback re-arms the port before checking the guest.

## X44-0229-03 | libxl_event.c:622 (with libxl_event.c:1536, X44-0230-01)

- **Code.** A finite timer is registered in two places: as an abortable on the root AO's list (time_register_abortable, 532-537, then libxl__ao_abortable_register, 2347-2364), and with the application's timeout hook.
  - When libxl's own poll loop fires the timer, afterpoll_internal calls time_deregister (1465), which unlinks the abortable (498).
  - When the application's hook fires it, libxl_osevent_occurred_timeout (1522-1542) removes the timer from CTX->etimes (1536) and calls time_occurs without unlinking the abortable. time_occurs clears func (631), so a later libxl__ev_time_deregister does nothing (610).

  The abortable stays linked with registered=1. If the callback then re-registers the same timer, as the retry timers of PCI removal and CD-ROM insert do, libxl__ao_abortable_register inserts an element that is already in the list, which can turn the list into a cycle.
- **Reach.** libvirtd registers the hooks, so this path runs whenever libvirt's event-loop thread handles an expiring timer before the synchronous caller's poll loop does. A guest, stub domain or backend domain can make an operation run into its timeout.
- **Effect.** Only ao__abort walks the abortable list (2243-2296). Only libxl_ao_abort calls ao__abort, and the only caller of that is the test program tools/libs/light/test_fdderegrace.c; libvirt and xl never call it. Every element is embedded in state allocated from the same AO's gc. Nested AOs, whose memory is freed early, exist only in xl devd's device handler (libxl_device.c:1767-1845), which registers no hooks. The stale entries are freed with the list head when the AO ends, so nothing in Qubes sees the inconsistency.
- **Newer code and r43.** Identical everywhere.

## X44-0229-04 | libxl_event.c:522

- **Code.** `time_aborted()` deregisters the timer and calls ev->func without clearing it (527-529), unlike time_occurs (630-632). A callback that then calls libxl__ev_time_deregister removes the timer from CTX->etimes a second time.
- **Reach.** Only through ao__abort, that is through libxl_ao_abort, which no Qubes component calls (see X44-0229-03). This is a dom0 API defect only.
- **Newer code and r43.** Identical.

## X44-0230-01 | libxl_event.c:1536

Duplicate of X44-0229-03. It is the same missing deregistration of the abortable, at the hook-driven timeout entry point.

## X44-0230-02 | libxl_event.c:1589

- **Code.** egc_run_callbacks drains occurred_for_callback (1589-1594) before aops_for_callback (1596-1606). Finishing the last progress report calls libxl__ao_complete_check_progress_reports (1604). For an AO that reports its completion by event, that call queues OPERATION_COMPLETE on occurred_for_callback (2112-2119, then 1644-1651) after that queue was already drained. The event is never delivered and its memory leaks.
- **Reach.** Only an application that registers event hooks with OPERATION_COMPLETE in the mask and runs event-reported asynchronous operations with progress callbacks. libvirt's operations are synchronous, so their completion goes through the poller (2104-2108). xl registers no event hooks. This is a dom0 API defect only.
- **Newer code and r43.** Identical.

## X44-0230-03 | libxl_event.c:1925

- **Code.** libxl__event_occurred wakes the pollers on CTX->pollers_event (1655-1656), but nothing ever adds a poller to that list: it is only initialised (libxl.c:49) and asserted empty (libxl.c:177). libxl_event_wait (1915-1952) takes a poller without adding it, although the comment in libxl_internal.h:602-620 says a waiting thread does. A thread blocked in libxl_event_wait is not woken when another thread queues an event for it.
- **Reach.** Only multi-threaded dom0 applications that call libxl_event_wait. libvirt doesn't call it, and xl calls it single-threaded (xl_vmcontrol.c:210, 337). This is a dom0 API defect only.
- **Newer code and r43.** Identical.

## X44-0231-01 | libxl_internal.c:56

- **Code.** `libxl__ptr_add()` puts each allocation of a gc into the first free slot of alloc_ptrs, scanning from index 0 every time (56-61). Slots are only freed when the whole gc is freed, so n allocations in one gc cost about n²/2 slot checks. The QMP path feeds it as follows:
  - QMP replies and events are parsed into the AO's gc (qmp_ev_get_next_msg, libxl_qmp.c:1658, 1678).
  - Each JSON value costs one to three allocations (libxl__json_object_alloc and flexarray_make, libxl_json.c:724-742; strings and keys at 1139, 1159, 1183).
  - Events are accepted in every state and dropped (1837-1839) without freeing what was parsed.
  - qmp_ev_callback_readable keeps reading and parsing while the socket has data (1590-1643, variant V-024-01).
  - One message can be up to 1 MiB (QMP_MAX_SIZE_RX_BUF, 93).
- **Reach.** The QMP peer is QEMU in the HVM qube's Linux stub domain, reached through dom0's vchan-socket-proxy (libxl_dm.c:2393-2464). libvirtd opens a QMP connection for PCI attach and removal. It also opens one when a qube requests a soft reset, for libxl_retrieve_domain_configuration's query-cpus-fast (libxl_domain.c:2399-2413). So a qube whose stub domain is compromised can make dom0 connect whenever it wants.
- **Effect.** A stream of small JSON values makes the libvirtd thread spend time quadratic in their number under CTX_LOCK. A MiB holds about 5·10^5 small values, which is on the order of 10^11 slot checks for the first MiB, and the command's 10 s timer can't fire meanwhile. Memory grows with the stream, and all libxl work in libvirtd stops while the stub domain keeps sending. How long the stall lasts needs measuring.
- **What a lab test should observe.** Use a stand-in QMP server or a modified stub domain that answers one libvirtd QMP command (a PCI removal, or the query-cpus-fast of a guest soft reset) with many small event messages before the reply. Measure:
  - how long libvirtd holds CTX_LOCK per MiB, and how that grows;
  - whether `virsh list` blocks;
  - libvirtd's RSS growth;
  - all of it against the 10 s LIBXL_QMP_CMD_TIMEOUT.
- **Newer code and r43.** Identical in dev-qubes, upstream staging (the only 2026 change to libxl_internal.c is a glibc 2.43 constify) and r43 (45-74).
- **Earlier reports.** None.

## X44-0231-02 | libxl_internal.c:231

- **Code.** When vasprintf fails, `goto x` (231) skips `fileline[0] = 0` and `domain[0] = 0` (233, 237). Both uninitialised 256-byte stack arrays are then passed to xtl_log as %s (241-244), giving garbage in the log line or a read past the arrays.
- **Reach.** vasprintf fails only when memory runs out; these format strings can't exceed INT_MAX. This is the path libxl__alloc_failed uses, and it aborts right after (21-39). No guest value selects it.
- **Newer code and r43.** Identical in dev-qubes, upstream staging and r43 (231).
