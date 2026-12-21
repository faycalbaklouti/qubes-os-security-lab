# XV-024: variants of the leads in X44-0225 to X44-0234

For each of the 15 leads not refuted in VERIFY.md (the two duplicates included), I ran one `xenidx.py similar` on the lead's function and two `xenidx.py query --tree r44` runs describing the pattern, all with `-k 10`. That makes 15 similar runs and 30 queries; raw output is in `variants/V01.txt` to `variants/V15.txt`, next to this file, and `xenidx-runs.txt` lists the commands. I read the top hits in the code, plus the callers of the lead functions. Line numbers are r44. The new locations follow, then a table of the searches that found nothing new.

## LEAD V-024-01 | tools/libs/light/libxl_qmp.c:1590 | qmp_ev_callback_readable reads and parses the QMP socket in an unbounded loop and keeps every parsed event in the operation's gc
VERDICT V-024-01: needs-lab

The outer `while (1)` (1590-1643) parses every complete message in the buffer (1591-1606), then reads again; it returns only when read() reports EWOULDBLOCK (1622-1628). EVENT messages are accepted in every state and dropped (1837-1839), but their parsed JSON stays in the AO's gc (1658, 1678) until the operation ends. A stub domain that keeps the socket readable keeps libvirtd's thread in this loop under CTX_LOCK, with memory growing per message. With X44-0231-01, the cost of each message also grows. Reach is the same as X44-0231-01, and the same lab run observes it: the loop doesn't return while the stream continues, and the command's 10 s timer doesn't fire. This is the drain pattern of X44-0229-01 and X44-0226-02 on the QMP fd. Found by `similar` on evtchn_fd_callback (V08, qmp_ev_fd_callback at rank 7) and on the X44-0231-01 call chain.

## LEAD V-024-02 | tools/libs/light/libxl_dom_save.c:324 | domain_save_done releases the guest's suspend event channel but never the stub domain's
VERDICT V-024-02: code-note

domain_save_done cancels the wait and calls xc_suspend_evtchn_release for dss->dsps only (322-326). dss->dsps.dm_dsps, which libxl__domain_suspend_init sets up for an HVM domain with a Linux stub domain (libxl_dom_suspend.c:84-114), keeps its bound port and its lock fd. It is reached only by libxl_domain_suspend, that is save and migration, which dom0 starts and Qubes doesn't use. Found while checking the callers of X44-0226-04 (V03 query 2, libxl_domain_suspend at rank 6).

## LEAD V-024-03 | tools/libs/light/libxl_dm.c:3464 | qdisk backend and device-model fallback kill a pid read back from xenstore
VERDICT V-024-03: code-note

libxl__destroy_qemu_xenpv_backend sends SIGHUP to the pid in libxl/<domid>/qdisk-backend-pid (3457-3474). libxl__destroy_device_model falls back to the pid in image/device-model-pid when no kill uid is set (3500-3594); its own comment at 3485-3488 names the stale-pid risk. This is the same pattern as X44-0227-02. Under Qubes defaults no QEMU runs in dom0 for a qube: HVM qubes use a Linux stub domain and disks use blkback. So neither path is reached. Found by V05 query 1 (libxl__kill_xs_path at rank 1, libxl__destroy_qemu_xenpv_backend at rank 8).

## LEAD V-024-04 | tools/libs/light/libxl_qmp.c:981 | libxl_qemu_monitor_command sends human-monitor-command without a timer
VERDICT V-024-04: code-note

As in X44-0228-01, the operation completes only when QEMU answers (959-985), and a server that never answers holds the per-domain QMP lock. It is reached only by `xl qemu-monitor-command` or another dom0 caller; libvirt's libxl call list doesn't include it. Found by V06 query 1 (rank 8).

## LEAD V-024-05 | tools/libs/light/libxl_qmp.c:1036 | libxl__qmp_suspend_save sends stop and the save commands without a timer
VERDICT V-024-05: code-note

It is used for HVM domains whose QEMU runs in dom0 (libxl_dom_suspend.c:177-181). A QEMU that never answers keeps the save, soft reset or suspend pending. Qubes' HVM qubes have a Linux stub domain, which takes the dm_dsps branch (170-176), so this isn't reached under Qubes defaults. Reviewer XF44-0228 noted it among its variants, and V06 confirmed it.

## LEAD V-024-06 | tools/libs/light/libxl_event.c:561 | libxl__ev_time_register_abs unlinks its abort registration even when registration succeeded
VERDICT V-024-06: refuted

The `out:` path calls libxl__ao_abortable_deregister unconditionally (560-561), unlike libxl__ev_time_register_rel (596-598), so an absolute timer could never be aborted. There is no caller in r44, r43 or dev-qubes, only the declaration in libxl_internal.h:1177, so nothing reaches it. It is worth fixing if a caller is ever added. Found by V09 `similar` (rank 5).

## LEAD V-024-07 | tools/libs/light/libxl_device.c:1184 | device_qemu_timeout reads and writes the backend state outside the transaction it opens
VERDICT V-024-07: code-note

The loop starts a transaction (1172) but reads and writes state_path with XBT_NULL (1184, 1188). The commit (1192) therefore protects nothing, and the check against a driver domain that already removed the backend path (comment at 1178-1183) isn't atomic: the write can recreate a state node under a removed backend path. The timer is armed only for QEMU-backed devices of a paused, dying or shut-down domain (1072-1080). Qubes uses blkback and netback, so this isn't reached under Qubes defaults. This is a different defect from X44-0226-01, found while checking a top hit (V01 query 2, rank 1); reviewer XF44-0226 had mentioned it in passing.

## Searches that found nothing new

| Run | Lead | Hits checked | Result |
|---|---|---|---|
| V01 | X44-0226-01 | pvcontrol_cb, the transaction helpers, pci_remove_timeout, pci_add_timeout, async_exec_timeout, set_vcpuonline_timeout, dm_resume_timeout | Every other timeout path passes its own rc on; device_qemu_timeout gave V-024-07 |
| V02 | X44-0226-02 | libxl__ev_evtchn_wait, libxl__ev_evtchn_cancel, the hypervisor's evtchn_unmask and evtchn_send | libxl_dom_suspend.c:258 and 306 are the only libxl waiters on an event channel |
| V03 | X44-0226-04 | dm_resume_dispose, libxl_evdisable_domain_death, libxl__ev_slowlock_unlock | V-024-02 only |
| V04 | X44-0226-05 | libxl__device_channel_from_xenstore, xenstored's get_xenbus_evtchn, a grep for xenevtchn_bind_interdomain and xs_suspend_evtchn_port in tools/libs/light | libxl reads and binds a guest-published port only at libxl_dom_suspend.c:48-56 |
| V05 | X44-0227-02 | kill_device_model_uid_cb, libxl__destroy_device_model, the destroy callbacks | V-024-03 only |
| V06 | X44-0228-01 | libxl__dm_resume (has a timer), pci_remove_qmp_device_del (prs->timeout), device_model_qmp_cb (spawn timeout) | V-024-04 and V-024-05 |
| V07 | X44-0229-01 | xswait_xswatch_callback, backend_watch_callback, spawn_watch_event, libxl_device_events_handler | watchfd_callback is the only drain loop for watch events; the others handle one event each |
| V08 | X44-0229-02 | fd_occurs, evtchn_revents_check, libxl__self_pipe_eatall, vchan io and vchan-socket-proxy | V-024-01; the vchan code runs in the per-stub-domain proxy process, outside libxl |
| V09, V11 | X44-0229-03, X44-0230-01 | time_deregister, libxl__ev_time_register_rel, libxl_osevent_occurred_fd, the list helpers | V-024-06; every other abortable user unlinks on every completion path |
| V10 | X44-0229-04 | domaindeathcheck_abort, datacopier abort, libxl__ao_aborting | Only time_aborted calls its callback while still marked registered |
| V12 | X44-0230-02 | lock_error_callback (ev_immediates are drained first), libxl__ao_progress_report | None |
| V13 | X44-0230-03 | libxl__poller_get, libxl__poller_put, libxl__egc_ao_cleanup_1_baton, baton_wake | None; pollers_active and ao->poller wake-ups are correct |
| V14 | X44-0231-01 | libxl__realloc (linear search only when a block moves: O(n log n) for growing arrays), libxl__free_all, the hypervisor allocators | None beyond V-024-01 |
| V15 | X44-0231-02 | libxl__vsprintf, libxl__xs_vprintf, xenstored barf, talloc_vasprintf | None; all of these check the vasprintf result before use |
