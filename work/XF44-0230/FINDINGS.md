# Findings — X44-0230 (`tools/libs/light/libxl_event.c:1485-2468`)

## LEAD X44-0230-01 | tools/libs/light/libxl_event.c:1536 | `libxl_osevent_occurred_timeout` omits `libxl__ao_abortable_deregister(&ev->abrt)`

- **Path from attacker:**
  1. Dom0 (`libvirtd` libxl driver) registers `osevent_hooks` via `libxl_osevent_register_hooks` (`libxl_event.c:1490`) and starts an AO that waits on a guest, stubdom, or driver domain using `libxl__ev_time_register_rel` (`libxl_event.c:568`), e.g. PCI detach `libxl_device_pci_remove` -> `libxl_pci.c:1922,2025` (`prs->timeout`, `prs->retry_timer`), CD-ROM insert `libxl_cdrom_insert` -> `libxl_disk.c:1054,1297` (`cis->time`, `cis->retry_timer`), device hotplug `libxl_device.c:1078` (`aodev->timeout`), or suspend `libxl_dom_suspend.c:261,389`.
  2. `libxl__ev_time_register_rel` calls `time_register_abortable` (`libxl_event.c:580` -> `536` -> `2347`), linking `&ev->abrt` onto `root->abortables` with `abrt->registered = 1`, and registers the timeout with the app via `time_register_finite` (`libxl_event.c:589` -> `483`).
  3. The untrusted guest, compromised HVM stubdom, or driver domain stalls the xenstore/QMP operation (or keeps the device present in QMP `query-pci` / `query-fdsets`) until the timeout expires.
  4. The dom0 event loop (`libvirtd`) calls `libxl_osevent_occurred_timeout` (`libxl_event.c:1522`).

- **What the attacker controls and what goes wrong:**
  Unlike `afterpoll_internal` (`libxl_event.c:1465`, which calls `time_deregister` -> `libxl__ao_abortable_deregister(&ev->abrt)` at line 498), `libxl_osevent_occurred_timeout` removes `ev` from `CTX->etimes` directly and calls `time_occurs` without deregistering `&ev->abrt`:
  ```c
  // tools/libs/light/libxl_event.c:1536-1538
  XEN_TAILQ_REMOVE(&CTX->etimes, ev, entry);

  time_occurs(egc, ev, ERROR_TIMEDOUT);
  ```
  `time_occurs` (`libxl_event.c:631`) sets `etime->func = 0`, making `libxl__ev_time_isregistered(ev)` false, so any later `libxl__ev_time_deregister` (`libxl_event.c:610`) returns early and never unlinks `&ev->abrt` from `root->abortables`.
  Consequences:
  - `shown`: **Stale abortable & list corruption on timer re-registration.** When a timeout callback re-registers the same `libxl__ev_time` (e.g. `prs->retry_timer` at `libxl_pci.c:2025` or `cis->retry_timer` at `libxl_disk.c:1297`), `libxl__ao_abortable_register` (`libxl_event.c:2360`) has no `!abrt->registered` guard and runs `XEN_LIST_INSERT_HEAD(&root->abortables, abrt, entry)` on a node already in `root->abortables`, forming a self-loop (`le_next == abrt`) or multi-node cycle and orphaning earlier entries.
  - `shown`: **Crash, infinite loop, or recycled-nexus corruption on `libxl_ao_abort`.** If `libxl_ao_abort` runs on the AO after a timeout fired through `libxl_osevent_occurred_timeout`, `ao__abort` (`libxl_event.c:2268-2279`) pops the stale `ev->abrt` and calls `time_aborted` (`libxl_event.c:522-529`), which calls `time_deregister` (double-removing `ev` from `CTX->etimes` and writing `ev->nexus->ev = 0` to a nexus released at line 1531 and potentially reused by another active timeout) and then calls `ev->func(...)` (`NULL` function pointer dereference), or hits `assert(!parent->complete)` at line 2269, or loops infinitely if `root->abortables` has a self-loop.
  - `inferred`: **Heap UAF write if the timed-out `libxl__ev_time` is freed while `root` remains active.** If a sub-object or nested AO containing `ev` is freed while `root->abortables` still references `&ev->abrt`, the next `XEN_LIST_INSERT_HEAD` writes through freed `lh_first->entry.le_prev`.

- **Preconditions under Qubes defaults:**
  Dom0 `libvirtd` (`10.5.0-3` in Qubes 4.3, `EXP-U29/step4/libvirt-10.5.0-libxl-calls.txt`) registers `libxl_osevent_register_hooks`, invokes `libxl_osevent_occurred_timeout`, and calls `libxl_device_pci_remove` (`qubes/ext/pci.py:511`) and `libxl_cdrom_insert`. For synchronous calls (`ao_how == NULL`), `libvirtd`'s event-loop thread must acquire `CTX_LOCK` ahead of `eventloop_iteration` when the timer expires. `libvirtd` 10.5.0 does not call `libxl_ao_abort`, and `xl devd` in driver domains does not use `osevent_hooks`, so reaching a crash/UAF rather than list corruption in dom0 requires either `libxl_ao_abort`, freeing an `ev_time` container before root AO destruction, or an application using `osevent_hooks` with async/nested AOs (exact `ao_how` usage across every Qubes libvirt call site was not fully established).

- **Decisive observation for a lab test:**
  Register `libxl_osevent_register_hooks` on a `libxl_ctx`, start an AO that registers a short `libxl__ev_time_register_rel` timer and lets it expire through `libxl_osevent_occurred_timeout`, then inspect `ao->abortables` (still non-empty with `ev->abrt.registered == 1`). Re-registering the same `ev` produces `ev->abrt.entry.le_next == &ev->abrt`; calling `libxl_ao_abort` before AO completion triggers a `NULL` call in `time_aborted` (`ev->func == NULL`) or an infinite loop.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` 4.23-unstable): `git log -L :libxl_osevent_occurred_timeout:tools/libs/light/libxl_event.c` shows commit `31c836f4da` ("libxl: events: Permit timeouts to signal ao abort") added `ERROR_TIMEDOUT` here but omitted `libxl__ao_abortable_deregister(&ev->abrt)`; unchanged through HEAD (`9096f0e01e`).
  - `xsa-history.tsv`: no XSAs on `tools/libs/light/libxl_event.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior finding for `libxl_osevent_occurred_timeout`.

- **Other tree (r43):**
  Identical (`diff -u` of `r43` and `r44` `tools/libs/light/libxl_event.c` is empty).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_event.c:libxl_osevent_occurred_timeout` and `xenidx.py query --tree r44 "event callback removes timer or watch without deregistering ao_abortable"`:
    - `libxl_event.c:1465` (`afterpoll_internal`): calls `time_deregister(gc, etime)` before `time_occurs` (deregisters `abrt` properly).
    - `libxl_event.c:539-565` (`libxl__ev_time_register_abs`, outside this chunk): inverse bug at line 561 — calls `libxl__ao_abortable_deregister(&ev->abrt)` unconditionally in `out:`, even on success (missing the `if (!libxl__ev_time_isregistered(ev))` guard present in `libxl__ev_time_register_rel:597`).
    - All other `libxl__ao_abortable` users checked (`libxl_event.c:1128` `libxl__domaindeathcheck_stop`, `libxl_aoutils.c:117` `libxl__datacopier_kill`, `libxl_save_callout.c:360`, `libxl_convert_callout.c:114,170`): all deregister `abrt` on every completion and error path.

- **Optional features/modes/parameters:**
  - `osevent_hooks` (`libxl_osevent_register_hooks`): enabled by default in Qubes dom0 `libvirtd` (`EXP-U29/step4/libvirt-10.5.0-libxl-calls.txt`); not controllable by guests.
  - PCI passthrough detach (`libxl_device_pci_remove` -> `prs->retry_timer` on HVM/stubdom): used by `qubes-core-admin` (`qubes/ext/pci.py:511`) for PCI-assigned qubes (`sys-net`/`sys-usb`); compromised stubdom/guest controls QMP/device detach delay.
  - `libxl_ao_abort`: not called by Qubes `libvirtd` 10.5.0 (`EXP-U29/step4/libvirt-10.5.0-libxl-calls.txt`); `unknown` whether any external tool invokes it.

- **Ratings:**
  - `defect: high` — clear, unconditional omission of `libxl__ao_abortable_deregister(&ev->abrt)` on timeout expiry via `osevent_hooks`, causing list cycle corruption on timer re-registration and crash/UAF on abort or container reuse.
  - `trigger under Qubes defaults: medium` — Qubes `libvirtd` invokes `libxl_osevent_occurred_timeout` and `libxl_device_pci_remove` where a compromised stubdom can force timer expiry and re-registration, though `libvirtd` 10.5.0 does not call `libxl_ao_abort` so immediate crash escalation under stock dom0 defaults is limited.

---

## LEAD X44-0230-02 | tools/libs/light/libxl_event.c:1589 | `egc_run_callbacks` drops `OPERATION_COMPLETE` events queued during `aops_for_callback`

- **Path from attacker:**
  1. A dom0 toolstack registers `event_hooks` with `LIBXL_EVENT_TYPE_OPERATION_COMPLETE` set in `event_occurs_mask` (`libxl_event_register_callbacks`, `libxl_event.c:1633`), starts an event-notified AO (`ao_how` with `callback == NULL`, e.g. `libxl_domain_create_new`) with a callback-based progress report (`aop_console_how->callback != NULL`).
  2. Within the same `egc` (or across concurrent progress callback execution), `libxl__ao_progress_report` (`libxl_event.c:2412`) queues an `aop` on `egc->aops_for_callback` and `libxl__ao_complete` (`libxl_event.c:2072`) marks `ao->complete = 1` (e.g. domain creation completes or fails due to guest/stubdom startup failure).
  3. On `CTX_UNLOCK_EGC_FREE`, `libxl__egc_cleanup_2_ul_cb_gc` calls `egc_run_callbacks(egc)` (`libxl_event.c:1624`).

- **What the attacker controls and what goes wrong:**
  `egc_run_callbacks` drains `egc->occurred_for_callback` before `egc->aops_for_callback`:
  ```c
  // tools/libs/light/libxl_event.c:1589-1606
  XEN_TAILQ_FOREACH_SAFE(ev, &egc->occurred_for_callback, link, ev_tmp) {
      XEN_TAILQ_REMOVE(&egc->occurred_for_callback, ev, link);
      ...
      CTX->event_hooks->event_occurs(CTX->event_hooks_user, ev);
  }

  XEN_TAILQ_FOREACH_SAFE(aop, &egc->aops_for_callback, entry, aop_tmp) {
      ...
      CTX_LOCK;
      assert(aop->ao->magic == LIBXL__AO_MAGIC);
      aop->ao->progress_reports_outstanding--;
      libxl__ao_complete_check_progress_reports(egc, aop->ao);
      CTX_UNLOCK;
  }
  ```
  When `aop->ao->progress_reports_outstanding` drops to 0 on a completed event-notified AO, `libxl__ao_complete_check_progress_reports` (`libxl_event.c:2114-2119`) creates `OPERATION_COMPLETE`, calls `libxl__event_occurred(egc, ev)` (which appends `ev` to `egc->occurred_for_callback` at line 1650 when `event_occurs_mask` includes `OPERATION_COMPLETE`), sets `ao->notified = 1`, and destroys `ao`.
  Consequences:
  - `shown`: **Dropped completion event and memory leak.** `egc->occurred_for_callback` is never drained again before `egc_run_callbacks` returns and `egc` goes out of scope, so `ev` is leaked and the `event_occurs` callback never receives `OPERATION_COMPLETE`, leaving the caller hung waiting for AO completion.

- **Preconditions under Qubes defaults:**
  Requires a dom0 libxl client using `event_occurs_mask` with `LIBXL_EVENT_TYPE_OPERATION_COMPLETE`, event-based `ao_how` (`callback == NULL`), and callback-based `aop_console_how`. Under Qubes defaults, `libvirtd` only handles `DOMAIN_SHUTDOWN` and `DOMAIN_DEATH` in `libxlDomainEventHandler` (`EXP-U29/step4/qubes-xl-and-devd.md`).

- **Decisive observation for a lab test:**
  Register `event_hooks` with `event_occurs_mask = LIBXL_EVENTMASK_ALL`, run `libxl_domain_create_new` with `ao_how = { .callback = NULL, .u.for_event = ... }` and a non-NULL `aop_console_how.callback` where the AO completes before the progress callback decrements `progress_reports_outstanding`; observe `event_occurs` is never invoked for `OPERATION_COMPLETE` while `ao` is destroyed (`ao->notified == 1`).

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` 4.23-unstable): `git log -L :egc_run_callbacks:tools/libs/light/libxl_event.c` shows loop order unchanged through HEAD (`9096f0e01e`).
  - `xsa-history.tsv`: no XSAs on `tools/libs/light/libxl_event.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior finding for `egc_run_callbacks`.

- **Other tree (r43):**
  Identical (`r43` and `r44` `libxl_event.c` are identical).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_event.c:egc_run_callbacks` and `xenidx.py query --tree r44 "draining callback queue before invoking handler that enqueues more callbacks"`:
    - `egc_run_callbacks:1579-1587` (`ev_immediates`): runs before all other loops, so items queued by `lock_error_callback` (`libxl_qmp.c:1414`) do get drained; `aos_for_callback` runs after `aops_for_callback` (correct for callback-based AOs). No other `egc` callback drainer exists in `r44`.

- **Optional features/modes/parameters:**
  - `event_occurs_mask` including `LIBXL_EVENT_TYPE_OPERATION_COMPLETE` + `aop_console_how.callback != NULL`: not enabled in Qubes `libvirtd` (`EXP-U29/step4/qubes-xl-and-devd.md`); not controllable by guests.

- **Ratings:**
  - `defect: medium` — clear queue-drain ordering bug that drops and leaks `OPERATION_COMPLETE` events for a valid libxl API combination.
  - `trigger under Qubes defaults: low` — Qubes dom0 (`libvirtd` / `xl`) does not use this combination of `event_occurs_mask` and progress callbacks.

---

## LEAD X44-0230-03 | tools/libs/light/libxl_event.c:1925 | `libxl_event_wait` never links its poller onto `CTX->pollers_event`

- **Path from attacker:**
  1. Thread A in a multi-threaded dom0 toolstack calls `libxl_event_wait` (`libxl_event.c:1915`) and blocks in `poll()` inside `eventloop_iteration` (`libxl_event.c:1893`).
  2. Thread B handles a guest/backend event (e.g. shutdown or disk eject) that calls `libxl__event_occurred` (`libxl_event.c:1640`) and appends the event to `CTX->occurred` (`libxl_event.c:1654`).

- **What the attacker controls and what goes wrong:**
  `libxl__event_occurred` (`libxl_event.c:1655-1656`) wakes threads waiting for events by walking `CTX->pollers_event`:
  ```c
  // tools/libs/light/libxl_event.c:1654-1656
  XEN_TAILQ_INSERT_TAIL(&CTX->occurred, event, link);
  XEN_LIST_FOREACH(poller, &CTX->pollers_event, entry)
      libxl__poller_wakeup(gc, poller);
  ```
  However, `libxl_event_wait` (`libxl_event.c:1915-1952`) never inserts `poller` into `CTX->pollers_event` (no file in `r44` ever calls `XEN_LIST_INSERT_*` on `pollers_event`, contradicting `libxl_internal.h:607-610`).
  Consequences:
  - `shown`: **Missed wakeup / indefinite block in multi-threaded `libxl_event_wait`.** Thread B never writes to Thread A's `wakeup_pipe`, leaving Thread A asleep in `poll()` until an unrelated fd event or timeout occurs.

- **Preconditions under Qubes defaults:**
  Requires a multi-threaded dom0 caller using `libxl_event_wait`. Under Qubes defaults, `libvirtd` uses `libxl_event_register_callbacks` and `osevent_hooks` (never calls `libxl_event_wait`, `EXP-U29/step4/libvirt-10.5.0-libxl-calls.txt`), and `xl` is single-threaded.

- **Decisive observation for a lab test:**
  Have Thread A block in `libxl_event_wait` (with no active timeouts) while Thread B generates an event on the same `libxl_ctx` via `libxl__event_occurred` (onto `CTX->occurred`); observe Thread A fails to wake despite the queued event.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` 4.23-unstable): `git log -L :libxl_event_wait:tools/libs/light/libxl_event.c` shows `pollers_event` insertion has never been implemented through HEAD (`5a533d0ba5`).
  - `xsa-history.tsv`: no XSAs on `tools/libs/light/libxl_event.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior finding for `libxl_event_wait` / `pollers_event`.

- **Other tree (r43):**
  Identical (`r43` and `r44` `libxl_event.c` are identical).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_event.c:libxl_event_wait` and `xenidx.py query --tree r44 "wait loop polling for events without registering poller on wakeup list"`:
    - `libxl__ao_inprogress:2185-2228`: stores `ao->poller` directly on `ao` and `libxl__ao_complete_check_progress_reports:2108` wakes `ao->poller` directly (not affected).
    - `libxl__egc_ao_cleanup_1_baton:192`: walks `CTX->pollers_active` (populated by `libxl__poller_get:1838`; not affected).

- **Optional features/modes/parameters:**
  - Multi-threaded `libxl_event_wait`: not used by Qubes `libvirtd` or `xl` (`EXP-U29/step4/libvirt-10.5.0-libxl-calls.txt`); not controllable by guests.

- **Ratings:**
  - `defect: medium` — `CTX->pollers_event` is walked for wakeups but never populated anywhere, breaking multi-threaded `libxl_event_wait`.
  - `trigger under Qubes defaults: low` — Qubes dom0 does not use multi-threaded `libxl_event_wait`.
