# Findings — X44-0229 (`tools/libs/light/libxl_event.c:1-1484`)

## LEAD X44-0229-01 | tools/libs/light/libxl_event.c:689 | Unbounded xenstore watch drain loop in watchfd_callback starves CTX_LOCK, bypasses timeouts, and grows egc->gc unboundedly

- **Path from attacker to line:**
  1. Guest writes to a watched xenstore node it owns:
     - PVH/HVM guest: `/local/domain/<domid>/control/shutdown` (owned by `domid` via `libxl_domain.c:775-815`, watched via `libxl__domain_pvcontrol` -> `libxl__xswait_start` at `libxl_domain.c:827`, invoked by `qubes-core-admin` `xl shutdown -F` at `qubes/vm/qubesvm.py:2062` or `libvirtd` `pMSuspendForDuration` -> `libxl_domain_suspend_only` at `libxl_domain.c:551` -> `libxl_dom_suspend.c:288`).
     - PV64 Linux stubdom: `/local/domain/<dm_domid>/device-model/<domid>/state` (`libxl_dm.c:2592-2596`).
     - Driver domain (`sys-net`/`sys-usb`): `/local/domain/<backend_domid>/backend/...` (`libxl_device.c:1017,1135,1277-1280` -> `libxl_event.c:1081`).
  2. `xenstored` emits `XS_WATCH_EVENT` packets to dom0's `libxenstore` connection; the background `libxenstore` reader thread (`tools/libs/store/xs.c`, `USE_PTHREAD`) continuously appends them to `h->watch_list` without needing `CTX_LOCK`.
  3. Dom0 `libvirtd` (`libxl_osevent_occurred_fd` at `libxl_event.c:1505`) or `xl` (`afterpoll_internal` at `libxl_event.c:1452`) acquires `CTX_LOCK`, allocates one `egc`, and calls `fd_occurs` (`libxl_event.c:1378`) -> `watchfd_callback` (`libxl_event.c:681`).
  4. `watchfd_callback` loops at `libxl_event.c:689-756` until `xs_check_watch` returns `NULL`/`EAGAIN`, invoking `w->callback(egc, w, w->path, epath)` (`libxl_event.c:752`) -> `xswait_xswatch_callback` (`libxl_aoutils.c:64-80`) -> `libxl__xs_read_checked(gc, ...)` (`libxl_aoutils.c:75`) on every event.

- **Attacker control and defect:**
  The attacker controls the write rate and value (up to xenstore max entry size, 2000 bytes default) of the watched node, keeping `h->watch_list` non-empty while each callback iteration performs a synchronous `xs_read` IPC round-trip and allocates the returned string on `egc->gc`.
  ```c
  // tools/libs/light/libxl_event.c:689-756
  for (;;) {
      char **event = xs_check_watch(CTX->xsh);
      if (!event) {
          if (errno == EAGAIN) break;
          if (errno == EINTR) continue;
          LIBXL__EVENT_DISASTER(gc, "cannot check/read watches", errno, 0);
          return;
      }
      ...
      w->callback(egc, w, w->path, epath);
  ignore:
      free(event);
  }
  ```
  Consequences:
  - `shown`: `watchfd_callback` has no iteration cap or time budget and holds `CTX_LOCK` throughout `for (;;)`, starving all other `libxl` threads in `libvirtd` and blocking timeout delivery (`libxl_osevent_occurred_timeout` waits on `CTX_LOCK` at `libxl_event.c:1525`), bypassing the 60-second `xswait` timeout.
  - `shown`: Every `w->callback` call shares the single `egc->gc`, which is only freed after `watchfd_callback` returns (`CTX_UNLOCK_EGC_FREE` at `libxl_event.c:1519` / `eventloop_iteration`); repeated `libxl__xs_read_checked(gc, ...)` allocations grow heap usage without bound until `libxl__alloc_failed` calls `abort()`.
  - `inferred`: Under continuous guest/stubdom/driver-domain writes outpacing or matching `xs_read` round-trips, `libvirtd` (or `xl`) hangs indefinitely on `CTX_LOCK` and eventually crashes via OOM/`abort()`, disrupting dom0 VM management.

- **Preconditions under Qubes defaults:**
  - Any PVH/HVM AppVM during `qvm-suspend` / host suspend (when guest omits `device/suspend/event-channel` and keeps `control/feature-suspend=1`, triggering `libvirtd` `libxl_domain_suspend_only` -> `pvcontrol`) or `qvm-shutdown` (`xl shutdown -F`); or a compromised PV64 stubdom during HVM boot (`libxl_dm.c:2596`); or a compromised driver domain (`sys-net`/`sys-usb`) during device attach/detach/destroy (`libxl_device.c:1017,1135,1280`).
  - XSM is off under Qubes defaults; xenstore permissions explicitly grant write access to the owning domain on each path above.
  - Could not establish without a lab test: exact `xenstored` scheduling ratio between guest `XS_WRITE` and dom0 `XS_READ` under Qubes's `xenstored` build (whether 1:1 alternation sustains non-empty `h->watch_list` indefinitely on a single vCPU or requires pipelined ring writes).

- **Decisive lab observation:**
  While dom0 runs a watched `xswait` operation (such as `libxl_domain_suspend_only` with `pvcontrol` in `libvirtd`, or `xl shutdown -F`, or driver-domain device detach), observe `watchfd_callback` remaining inside its `for (;;)` loop past the 60-second `xswait` timeout, concurrent `virsh`/libvirt calls blocking on `CTX_LOCK`, and steady RSS growth of `libvirtd`/`xl` proportional to watch-event count until `abort()`/OOM.

- **Duplicate search:**
  - Newest upstream `xen` (`/srv/qubes-lab/repos/xen`): `git log -L :watchfd_callback:tools/libs/light/libxl_event.c` last touched in `8898caeb95` ("libxl: event: Make LIBXL__EVENT_DISASTER take a gc, not an egc"); `for (;;)` loop unchanged in HEAD (`7fbebfa540`).
  - `xsa-history.tsv`: `-` for `tools/libs/light/libxl_event.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `watchfd_callback` returned zero hits.

- **r43 comparison:**
  `diff -u trees/r43/tools/libs/light/libxl_event.c trees/r44/tools/libs/light/libxl_event.c` is empty; r43 has identical code.

- **Variants (`xenidx.py`):**
  - `similar r44:tools/libs/light/libxl_event.c:watchfd_callback`:
    - `libxl_event.c:evtchn_fd_callback` (0.8010): **same bug class**, logged as `LEAD X44-0229-02`.
    - `libxl_aoutils.c:xswait_xswatch_callback` (0.8447): single-event callback invoked by `watchfd_callback`; allocates `libxl__xs_read_checked` on `egc->gc` (part of this chain).
    - `libxl_device.c:backend_watch_callback` (0.7722): single-event `xl devd` callback invoked by `watchfd_callback`.
    - `libxl_event.c:afterpoll_internal` (0.7746): checked; fd loop bounded by `INT_MAX` slot invalidation.
    - `libxl_exec.c:spawn_watch_event` (0.7496): single-event `xswait` callback.
  - `query "unbounded loop reading xenstore watch or event channel events while holding ctx lock"`: returned `watchfd_callback` (#1), `libxl__ev_evtchn_wait` (#2), `libxl_event_wait` (#3, releases `CTX_LOCK` around `poll`), `xswait_xswatch_callback` (#4), `libxl_device_events_handler` (#6). No other unbounded watch-drain loops found in chunk.

- **Optional features / parameters:**
  - `USE_PTHREAD` in `libxenstore` (`xs.c:1154`): enabled by default in Qubes `qubes-vmm-xen` Linux build; guest cannot change it.
  - `control/feature-suspend` and absence of `device/suspend/event-channel` (for PVH/HVM `libvirtd` suspend path): set in guest's own `/local/domain/<domid>/` xenstore tree; guest can freely set/unset both.
  - `qubes-core-admin` shutdown path (`qubes/vm/qubesvm.py:2061-2062`): defaults to `xl shutdown -F` on Xen; guest cannot change it.
  - Driver-domain backends (`sys-net`, `sys-usb`) and PV64 Linux stubdom for HVM: enabled by Qubes OS defaults (`qubes-core-libvirt` patch `0008-libxl-add-linux-stubdom-support.patch`, `qubes-core-admin`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Unbounded loop under global `CTX_LOCK` with per-iteration unfreed `egc->gc` allocations directly violates lock/timeout liveness and bounds guarantees.
  - `trigger under Qubes defaults: high` — Reachable by any PVH/HVM qube on `qvm-shutdown`/`qvm-suspend`, any stubdom on HVM boot, and `sys-net`/`sys-usb` on every device attach/detach/destroy.

---

## LEAD X44-0229-02 | tools/libs/light/libxl_event.c:904 | Unbounded evtchn drain loop in evtchn_fd_callback starves CTX_LOCK and 60s suspend timeout when guest rapidly signals suspend event channel

- **Path from attacker to line:**
  1. Host suspend / `qvm-suspend` in `qubes-core-admin` (`qubes/vm/qubesvm.py:2173`) calls `self.libvirt_domain.pMSuspendForDuration(VIR_NODE_SUSPEND_TARGET_MEM, 0, 0)`.
  2. `libvirtd` (`src/libxl`, confirmed in `libvirt-10.5.0-libxl-calls.txt`) invokes `libxl_domain_suspend_only` (`libxl_domain.c:551`) -> `libxl__domain_suspend_init` (`libxl_dom_suspend.c:48-63`, reads guest's `device/suspend/event-channel` via `xs_suspend_evtchn_port` and binds interdomain port) -> `domain_suspend_callback_common` (`libxl_dom_suspend.c:258`) -> `libxl__ev_evtchn_wait(gc, &dsps->guest_evtchn)` (`libxl_event.c:978-989`), registering `evtchn_fd_callback` on `CTX->evtchn_efd` and a 60s `guest_timeout` (`libxl_dom_suspend.c:261`).
  3. Untrusted PVH/HVM guest (or stubdom, suspended via `libxl_dom_suspend.c:88-101`) sends continuous `EVTCHNOP_send` notifications on its suspend event channel without actually suspending.
  4. `libvirtd` calls `libxl_osevent_occurred_fd` (`libxl_event.c:1505`) under `CTX_LOCK` -> `fd_occurs` (`libxl_event.c:1378`) -> `evtchn_fd_callback` (`libxl_event.c:893`).
  5. `evtchn_fd_callback` loops at `libxl_event.c:904-941` calling `evev->callback` = `domain_suspend_common_wait_guest_evtchn` (`libxl_dom_suspend.c:297-308`), which immediately calls `libxl__ev_evtchn_wait(gc, &dsps->guest_evtchn)` (`:306`) -> `xenevtchn_unmask` (`libxl_event.c:997`), then `suspend_common_wait_guest_check` (`libxl_dom_suspend.c:410`, runs `xc_domain_getinfo_single`, sees guest not shut down, returns `false`).

- **Attacker control and defect:**
  The guest controls when and how fast it signals its suspend event channel (and controls whether it advertises `device/suspend/event-channel` in xenstore). Because the callback unmasks the port before performing `xc_domain_getinfo_single` and returning to `evtchn_fd_callback`'s unbounded `for (;;)` loop, the guest can re-signal the port before the next `libxl__fd_poll_recheck` (`:910`).
  ```c
  // tools/libs/light/libxl_event.c:904-941
  for (;;) {
      revents = libxl__fd_poll_recheck(egc,fd,POLLIN);
      if (!revents)
          break;
      rc = evtchn_revents_check(egc, revents);
      if (rc) return;
      port = xenevtchn_pending(CTX->xce);
      ...
      evev->waiting = 0;
      XEN_LIST_REMOVE(evev, entry);
      evev->callback(egc, evev);
  }
  ```
  Consequences:
  - `shown`: No iteration cap or time limit in `evtchn_fd_callback`; synchronous unmask in `domain_suspend_common_wait_guest_evtchn` (`libxl_dom_suspend.c:306`) lets a rapidly signaling guest keep `POLLIN` asserted on every iteration, holding `CTX_LOCK` in `libvirtd` indefinitely.
  - `shown`: Because `CTX_LOCK` is never released and the event loop never regains control, the 60-second `dsps->guest_timeout` (`libxl_dom_suspend.c:261`) cannot fire (`libxl_osevent_occurred_timeout` blocks on `CTX_LOCK` at `libxl_event.c:1525`).
  - `inferred`: Blocks all `libvirtd` operations across all qubes in dom0 and hangs host suspend indefinitely until `libvirtd` is killed or the guest stops signaling.

- **Preconditions under Qubes defaults:**
  - Any PVH or HVM AppVM (with Linux Xen PV drivers exposing `device/suspend/event-channel`, or manually creating that xenstore node and binding a port) when dom0 suspends the qube via `qvm-suspend` or host S3/S0ix sleep (`qubesvm.py:2173`), or a compromised PV64 stubdom when its parent HVM is suspended (`libxl_dom_suspend.c:88-101`).
  - XSM is off under Qubes defaults; `EVTCHNOP_send` on an already-bound interdomain channel requires no extra privilege.
  - Could not establish without a lab test: exact `EVTCHNOP_send` rate needed vs `xc_domain_getinfo_single` + `poll()` latency on Qubes hardware (an `EVTCHNOP_send` hypercall takes ~1 us, far faster than a domctl + `poll` round-trip, so single-vCPU tight-loop signaling should easily sustain `POLLIN`).

- **Decisive lab observation:**
  During `virsh dompmsuspend` / `qvm-suspend` of a test qube whose suspend event channel is continuously signaled without entering `SHUTDOWN_suspend`, observe `libvirtd` staying inside `evtchn_fd_callback` past 60 seconds with 100% single-core CPU and all concurrent `virsh list`/domain operations blocked on `CTX_LOCK`.

- **Duplicate search:**
  - Newest upstream `xen` (`/srv/qubes-lab/repos/xen`): `git log -L :evtchn_fd_callback:tools/libs/light/libxl_event.c` last touched in `9096f0e01e` (`_xen_list.h` rename); `for (;;)` loop unchanged in HEAD (`7fbebfa540`).
  - `xsa-history.tsv`: `-` for `tools/libs/light/libxl_event.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `evtchn_fd_callback` returned zero hits.

- **r43 comparison:**
  Identical code in r43 (`diff -u` on `libxl_event.c` is empty).

- **Variants (`xenidx.py`):**
  - `similar r44:tools/libs/light/libxl_event.c:evtchn_fd_callback`:
    - `libxl_event.c:watchfd_callback` (0.8010): **same bug class**, logged as `LEAD X44-0229-01`.
    - `libxl_qmp.c:qmp_ev_fd_callback` (0.7925): checked; handles one `POLLOUT`/`POLLIN` dispatch per call (calls `qmp_ev_callback_readable`, not an unbounded outer loop in `libxl_event.c`).
    - `libxl_aoutils.c:datacopier_readable` (checked via `ev_fd` callers): has `for (;;)` draining `read(ev->fd, ...)` until `EWOULDBLOCK` (used for subprocess pipes/ptys in dom0, outside this chunk).
    - `libxl_event.c:fd_occurs` (0.8535), `evtchn_revents_check` (0.8299), `afterpoll_internal` (0.7890): checked, clean.
  - `query "unbounded loop reading xenstore watch or event channel events while holding ctx lock"`: returned `watchfd_callback` (#1) and `libxl__ev_evtchn_wait` (#2); no other evtchn loops exist in `libxl`.

- **Optional features / parameters:**
  - Suspend event channel (`device/suspend/event-channel` in xenstore): created by default by Linux Xen PV suspend driver in PVH/HVM qubes; guest controls its presence and port value.
  - Host suspend / `qvm-suspend` (`qubes-core-admin/qubes/vm/qubesvm.py:2173`): enabled by default in Qubes OS whenever suspending a VM or the host (`qubes.SuspendPre` + `pMSuspendForDuration`).
  - `HVM_PARAM_CALLBACK_IRQ` (for HVM): set by guest PV drivers; guest can set it.

- **Ratings:**
  - `defect: high` — Unbounded loop holding global `CTX_LOCK` with immediate synchronous unmask of a guest-signaled event channel directly defeats the 60s timeout and freezes `libvirtd`.
  - `trigger under Qubes defaults: high` — Triggered on routine `qvm-suspend` or laptop/host suspend by any running PVH/HVM qube or stubdom.

---

## LEAD X44-0229-03 | tools/libs/light/libxl_event.c:622 | time_occurs does not deregister etime->abrt, leaving expired osevent-hook timers on root->abortables and corrupting the list on retry timers

- **Path from attacker to line:**
  1. `libvirtd` initializes its `libxl_ctx` with `libxl_osevent_register_hooks` (`libvirt-10.5.0-libxl-calls.txt`), so expired timeouts are delivered via `libxl_osevent_occurred_timeout` (`libxl_event.c:1522`).
  2. During PCI detach from an HVM qube (`qubes-core-admin/qubes/ext/pci.py:521` -> `detachDevice` -> `libxl_device_pci_remove` -> `libxl_pci.c:1922,2025`) or CDROM insert (`libxl_cdrom_insert` -> `libxl_disk.c:1054,1297`), `libxl` registers `prs->timeout` and then, when the compromised PV64 stubdom QEMU replies to QMP `query-pci` / `query-fdsets` that the device is still present (or fdset not ready), registers `prs->retry_timer` (1000 ms) or `cis->retry_timer` (200 ms) via `libxl__ev_time_register_rel` (`libxl_event.c:568`).
  3. `libxl__ev_time_register_rel` calls `time_register_abortable` (`libxl_event.c:532`) -> `libxl__ao_abortable_register` (`libxl_event.c:2360`), inserting `&ev->abrt` onto `root->abortables` with `abrt->registered = 1`.
  4. When the retry timer expires via `libvirtd`'s event loop, `libxl_osevent_occurred_timeout` (`libxl_event.c:1522-1538`) removes `ev` from `CTX->etimes` and calls `time_occurs(egc, ev, ERROR_TIMEDOUT)` (`libxl_event.c:622`) without calling `time_deregister` or `libxl__ao_abortable_deregister(&ev->abrt)`.
  5. `time_occurs` clears `etime->func = 0` (`libxl_event.c:631`) and invokes the callback (`pci_remove_qmp_retry_timer_cb` / `cdrom_insert_stubdom_query_fdset`). Because `etime->func == 0`, any later `libxl__ev_time_deregister` skips `time_deregister` (`libxl_event.c:610`).
  6. Stubdom QEMU again reports the device still present; the callback calls `libxl__ev_time_register_rel` on the same `retry_timer`, calling `XEN_LIST_INSERT_HEAD(&root->abortables, &ev->abrt, entry)` (`libxl_event.c:2360`) on a node already at the head of `root->abortables`.

- **Attacker control and defect:**
  A compromised stubdom QEMU controls QMP `query-pci` / `query-fdsets` responses, forcing arbitrary repeated expirations and re-registrations of `prs->retry_timer` / `cis->retry_timer` (and any guest/driver domain can force any `libxl__ev_time` to expire via `libxl_osevent_occurred_timeout`).
  ```c
  // tools/libs/light/libxl_event.c:622-633 (vs afterpoll_internal:1465-1467 and libxl_osevent_occurred_timeout:1536-1538)
  static void time_occurs(libxl__egc *egc, libxl__ev_time *etime, int rc)
  {
      EGC_GC;
      ...
      libxl__ev_time_callback *func = etime->func;
      etime->func = 0;
      func(egc, etime, &etime->abs, rc);
  }
  ```
  (Contrast `afterpoll_internal:1465-1467`, which calls `time_deregister(gc, etime)` -> `libxl__ao_abortable_deregister(&ev->abrt)` before `time_occurs`, with `libxl_osevent_occurred_timeout:1536-1538`, which calls only `XEN_TAILQ_REMOVE` then `time_occurs`.)
  Consequences:
  - `shown`: `etime->abrt` remains linked on `root->abortables` (`registered == 1`) after every timeout fired via `libxl_osevent_occurred_timeout`.
  - `shown`: On the second registration of `prs->retry_timer` or `cis->retry_timer`, `XEN_LIST_INSERT_HEAD` sets `retry_timer.abrt.entry.le_next = &retry_timer.abrt` (a self-loop on `root->abortables`) and orphans the previously linked abortable (`prs->timeout.abrt` / `cis->time.abrt`) while leaving its `le_prev` pointing into `retry_timer.abrt`.
  - `shown`: In any application calling `libxl_ao_abort` after a `libxl_osevent_occurred_timeout` expiry, `ao__abort` pops the stale `ev->abrt` and calls `time_aborted`, which double-removes `ev` from `CTX->etimes`, invokes `timeout_modify` on a released/reused `ev->nexus`, and calls `ev->func` (`NULL` -> SIGSEGV), or enters an infinite loop on a self-looped `retry_timer.abrt`.
  - `inferred`: In `libvirtd` (which does not call `libxl_ao_abort`), `prs`/`cis` are `ao->gc`-allocated so the corrupted `root->abortables` list is discarded on `libxl__ao__destroy` unless a sibling abortable is removed after a sub-struct is freed or reused; thus immediate crash impact under `libvirtd` alone is limited unless `libxl_ao_abort` is used.

- **Preconditions under Qubes defaults:**
  - `libvirtd` registers `libxl_osevent_register_hooks` (verified in `libvirt-10.5.0-libxl-calls.txt`). For synchronous `libxl` calls (`ao_how == NULL`), `libvirtd`'s event loop thread (`libxl_osevent_occurred_timeout`) races with the worker thread's `afterpoll_internal` to acquire `CTX_LOCK` when a timer expires; for async calls (`ao_how != NULL`), `libxl_osevent_occurred_timeout` is the sole timeout delivery path.
  - PCI detach (`qubes/ext/pci.py:521` -> `libxl_device_pci_remove`) or CDROM insert (`libxl_cdrom_insert`) on an HVM qube with PV64 Linux stubdom (e.g. `sys-net`, `sys-usb`).
  - `libvirt-10.5.0` does not call `libxl_ao_abort` (0 occurrences in `libvirt-10.5.0-libxl-calls.txt`), which limits impact in `libvirtd` to silent `root->abortables` list corruption rather than immediate SIGSEGV/infinite loop.

- **Decisive lab observation:**
  In a `libxl` test harness using `libxl_osevent_register_hooks`, register an AO timer, let it expire via `libxl_osevent_occurred_timeout` (with a retry re-registration or subsequent `libxl_ao_abort`), and inspect `root->abortables`: observe `ev->abrt.registered == 1` post-expiry, self-loop `abrt.entry.le_next == &abrt` after one retry, and NULL `ev->func` crash / infinite loop if `libxl_ao_abort` is called.

- **Duplicate search:**
  - Newest upstream `xen` (`/srv/qubes-lab/repos/xen`): `git log -L :time_occurs:tools/libs/light/libxl_event.c` last touched in `cdf8b63941` ("libxl_event: Fix DEBUG prints"); `libxl_osevent_occurred_timeout` and `time_occurs` unchanged in HEAD (`7fbebfa540`).
  - `xsa-history.tsv`: `-` for `tools/libs/light/libxl_event.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `time_occurs` and `libxl_osevent_occurred_timeout` returned no prior finding (only `EXP-U29` call-count inventory).

- **r43 comparison:**
  Identical code in r43 (`diff -u` on `libxl_event.c` is empty).

- **Variants (`xenidx.py`):**
  - `similar r44:tools/libs/light/libxl_event.c:time_occurs`:
    - `libxl_event.c:libxl_osevent_occurred_timeout` (0.7868): the paired caller missing `libxl__ao_abortable_deregister` (in chunk X44-0230).
    - `libxl_event.c:time_aborted` (0.7613): **related bug**, fails to clear `ev->func = 0`, logged as `LEAD X44-0229-04`.
    - `libxl_event.c:libxl__ev_time_register_abs` (0.7571): uncalled (`unreachable`) function with inverse bug at line 561 (unconditionally deregisters `ev->abrt` on success).
    - `libxl_event.c:time_deregister` (0.7325): properly calls `libxl__ao_abortable_deregister`.
  - `query "timeout callback or abort handler forgetting to deregister ao_abortable or clear callback function pointer"`: returned `time_register_abortable` (#1), `libxl_ao_abort` (#2), `time_aborted` (#3), `libxl__ao_abortable_register` (#6, lacks `assert(!abrt->registered)`), `datacopier_abort` (#10, checked `libxl_aoutils.c:205-212`: calls `datacopier_callback` -> `libxl__datacopier_kill` -> `libxl__ao_abortable_deregister`, clean).

- **Optional features / parameters:**
  - `libxl_osevent_register_hooks`: enabled by default in `libvirtd`'s `libxl` driver (`libvirt-10.5.0-libxl-calls.txt`); guest cannot change it.
  - `device_model_stubdomain`: enabled by default in Qubes OS for HVM qubes (`qubes-core-libvirt` patch `0008`); guest cannot change it.
  - `libxl_ao_abort`: not called by `libvirt-10.5.0` (0 call sites); guest cannot invoke it.

- **Ratings:**
  - `defect: high` — Clear invariant violation causing `root->abortables` self-loop corruption on retry timers and UAF/NULL-call on `libxl_ao_abort`.
  - `trigger under Qubes defaults: medium` — Stubdom QMP retry reliably corrupts `root->abortables` when `libvirtd`'s hook wins the timer race, but full crash/UAF requires `libxl_ao_abort`, which `libvirt-10.5.0` does not call.

---

## LEAD X44-0229-04 | tools/libs/light/libxl_event.c:522 | time_aborted invokes ev->func without clearing ev->func, causing double time_deregister and CTX->etimes removal on AO abort

- **Path from attacker to line:**
  1. Dom0 application calls `libxl_ao_abort(ctx, &how)` (`libxl_event.c:2298`) on an in-progress AO that has an active `libxl__ev_time` (e.g., an `xswait` or device/QMP timeout stalled by a guest, stubdom, or driver domain).
  2. `libxl_ao_abort` calls `ao__abort` (`libxl_event.c:2243`), which pops `abrt` from `parent->abortables` and invokes `abrt->callback(&egc, abrt, ERROR_ABORTED)` (`libxl_event.c:2279`) -> `time_aborted` (`libxl_event.c:522`).
  3. `time_aborted` calls `time_deregister(gc, ev)` (`:527`) and then `ev->func(egc, ev, &ev->abs, rc)` (`:529`) without clearing `ev->func = 0`.
  4. Standard `libxl` timeout callbacks (e.g., `xswait_timeout_callback` at `libxl_aoutils.c:82` -> `xswait_report_error` `:96` -> `libxl__xswait_stop` `:33` -> `libxl__ev_time_deregister` `libxl_event.c:604`) check `libxl__ev_time_isregistered(ev)` (`!!ev->func`, `libxl_internal.h:1188`), see it is still true, and call `time_deregister(gc, ev)` a second time (`libxl_event.c:613`).

- **Attacker control and defect:**
  Only dom0 can call `libxl_ao_abort`; a guest/stubdom/driver domain can at most stall an AO so dom0 chooses to abort it. This is a clear toolstack bug in `time_aborted`.
  ```c
  // tools/libs/light/libxl_event.c:522-530
  static void time_aborted(libxl__egc *egc, libxl__ao_abortable *abrt, int rc)
  {
      libxl__ev_time *ev = CONTAINER_OF(abrt, *ev, abrt);
      EGC_GC;

      time_deregister(gc, ev);
      DBG("ev_time=%p aborted", ev);
      ev->func(egc, ev, &ev->abs, rc);
  }
  ```
  Consequences:
  - `shown`: `ev->func` remains non-NULL when `ev->func(...)` runs, contradicting `time_occurs` (`:631`) and `libxl__ev_time_deregister` (`:614`).
  - `shown`: Any callback calling `libxl__ev_time_deregister` (e.g. `libxl__xswait_stop`, `async_exec_timeout`, `device_qemu_timeout`, `cdrom_insert_done`) invokes `time_deregister(gc, ev)` a second time, executing `XEN_TAILQ_REMOVE(&CTX->etimes, ev, entry)` twice and calling `OSEVENT_HOOK_VOID(timeout, modify, ...)` twice.
  - `shown`: Any callback that does not call `libxl__ev_time_deregister` leaves `libxl__ev_time_isregistered(ev)` permanently true after `time_aborted` returns, causing later cleanup (`libxl__ev_time_deregister`) to `XEN_TAILQ_REMOVE` with stale `tqe_prev`/`tqe_next` pointers (corrupting `CTX->etimes` or writing to freed timer memory) or tripping `assert(time_inuse == watch_inuse)` in `libxl__xswait_inuse` (`libxl_aoutils.c:41`) / `libxl__async_exec_inuse` (`libxl_aoutils.c:618`).

- **Preconditions under Qubes defaults:**
  - Requires a dom0 toolstack caller to invoke `libxl_ao_abort()`.
  - Checked `libvirt-10.5.0-libxl-calls.txt`: `libvirtd` has 0 call sites to `libxl_ao_abort()`. In Xen `r44`, only `test_fdderegrace.c:22` calls `libxl_ao_abort()`. Not reached under Qubes OS defaults (dom0-only bug).

- **Decisive lab observation:**
  Call `libxl_ao_abort()` on an AO waiting in `libxl__xswait_start` (or any finite `libxl__ev_time`) while another finite timer is concurrently added/removed in `CTX->etimes` (or with `osevent_hooks` registered): observe `time_deregister` and `timeout_modify` invoked twice for the same `ev`, or `CTX->etimes` corruption / `assert` failure if the callback does not immediately deregister `ev`.

- **Duplicate search:**
  - Newest upstream `xen` (`/srv/qubes-lab/repos/xen`): `git log -L :time_aborted:tools/libs/light/libxl_event.c` shows only its introducing commit `6c7ea64ee8` ("libxl: ao abort: Make timeouts abortable"); unchanged in HEAD (`7fbebfa540`).
  - `xsa-history.tsv`: `-` for `tools/libs/light/libxl_event.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `time_aborted` returned zero prior findings (only `xenidx` sanity output).

- **r43 comparison:**
  Identical code in r43 (`diff -u` on `libxl_event.c` is empty).

- **Variants (`xenidx.py`):**
  - `similar r44:tools/libs/light/libxl_event.c:time_aborted`:
    - `libxl_event.c:domaindeathcheck_abort` (0.7404): checked (`:1153-1162`); calls `libxl__domaindeathcheck_stop` which clears `dc->watch.slotnum = -1` and `dc->abrt.registered = 0` cleanly.
    - `libxl_event.c:time_occurs` (0.7613): clears `etime->func = 0` cleanly, but misses `libxl__ao_abortable_deregister` (`LEAD X44-0229-03`).
    - `libxl_event.c:libxl__ev_time_register_abs` (0.7743): uncalled function with inverse bug (`:561` unconditionally deregisters `ev->abrt`).
  - `query "timeout callback or abort handler forgetting to deregister ao_abortable or clear callback function pointer"`: checked `datacopier_abort` (`libxl_aoutils.c:205-212`, clean via `datacopier_callback` -> `libxl__datacopier_kill`).

- **Optional features / parameters:**
  - `libxl_ao_abort`: public libxl API; not called by `libvirt-10.5.0` (`libvirt-10.5.0-libxl-calls.txt`) or `xl` in `r44`; guest cannot invoke it.

- **Ratings:**
  - `defect: medium` — Clear double-deregister / stale-isregistered bug on AO abort; should call `time_occurs(egc, ev, rc)` or clear `ev->func = 0` before invoking the saved callback.
  - `trigger under Qubes defaults: low` — Requires dom0 to call `libxl_ao_abort`, which Qubes's `libvirtd` and `xl` do not call.
