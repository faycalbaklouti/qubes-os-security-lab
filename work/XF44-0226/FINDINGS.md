# Findings — Chunk X44-0226 (`tools/libs/light/libxl_dom_suspend.c`, r44)

## LEAD X44-0226-01 | tools/libs/light/libxl_dom_suspend.c:350 | PV-control suspend timeout overwrites rc with 0 and reports suspend success while domain stays running

- **Path from attacker to line:**
  1. Guest or stubdomain writes `""` to its own XenStore node `/local/domain/<domid>/device/suspend/event-channel` (guest-writable `rwperm`, created in `tools/libs/light/libxl_create.c:897-900`) and keeps `/local/domain/<domid>/control/feature-suspend` set to `"1"` (guest-writable `rwperm`, `tools/libs/light/libxl_create.c:924-926`; set by default by Linux guests and Linux stubdomains).
  2. Dom0 initiates suspend: under Qubes OS defaults, host sleep invokes `qubes-suspend.service` -> `/usr/lib64/pm-utils/sleep.d/52qubes-pause-vms` -> `qubesd` `internal.SuspendPre` (`qubes-core-admin/qubes/api/internal.py:363-373`) -> `QubesVM.suspend()` (`qubes-core-admin/qubes/vm/qubesvm.py:2172-2177`) -> `libvirt_domain.pMSuspendForDuration(VIR_NODE_SUSPEND_TARGET_MEM, 0, 0)` -> `libxlDomainPMSuspendForDuration` (`qubes-core-libvirt/0013-libxl-fail-with-distinct-error-on-unsupported-PM-sus.patch:24`) -> `libxl_domain_suspend_only()` (`tools/libs/light/libxl_domain.c:551-573`). Also reached for HVM stubdomains via `libxl__domain_suspend_device_model()` (`tools/libs/light/libxl_dom_suspend.c:176`) and for domain save via `libxl__domain_suspend_callback()` (`tools/libs/light/libxl_dom_suspend.c:505`).
  3. `libxl__domain_suspend_init_inner()` (`libxl_dom_suspend.c:48-50`) reads `xs_suspend_evtchn_port(domid)` = `-1`, leaving `dsps->guest_evtchn.port = -1`.
  4. `domain_suspend_callback_common()` (`libxl_dom_suspend.c:247, 269, 286-288`) skips the evtchn and non-PV-driver HVM paths and calls `libxl__domain_pvcontrol(egc, &dsps->pvcontrol, domid, "suspend")` (`libxl_domain.c:768-831`), which writes `"suspend"` to `/local/domain/<domid>/control/shutdown` and starts a 60-second `libxl__xswait_start()` (`libxl_aoutils.c:45-62`) with callback `domain_suspend_common_pvcontrol_suspending`.
  5. Guest or stubdomain leaves `/local/domain/<domid>/control/shutdown` equal to `"suspend"` for 60 seconds without acknowledging.
  6. `xswait_timeout_callback()` (`libxl_aoutils.c:82-98`) invokes `domain_suspend_common_pvcontrol_suspending()` (`libxl_dom_suspend.c:310`) with `rc = ERROR_TIMEDOUT`.

- **What the attacker controls and what goes wrong:**
  The attacker controls `/local/domain/<domid>/device/suspend/event-channel`, `/local/domain/<domid>/control/feature-suspend`, and `/local/domain/<domid>/control/shutdown`. On timeout (`rc == ERROR_TIMEDOUT`), `domain_suspend_common_pvcontrol_suspending` cancels `"suspend"` inside a XenStore transaction while reusing the `rc` variable and never restores an error code before jumping to `err:` (`tools/libs/light/libxl_dom_suspend.c:325-373`):
  ```c
    if (rc == ERROR_TIMEDOUT) {
        for (;;) {
            rc = libxl__xs_transaction_start(gc, &t);
            if (rc) goto err;

            rc = libxl__xs_read_checked(gc, t, xswa->path, &state);
            if (rc) goto err;

            if (domain_suspend_pvcontrol_acked(state))
                /* last minute ack */
                break;

            rc = libxl__xs_write_checked(gc, t, xswa->path, "");
            if (rc) goto err;

            rc = libxl__xs_transaction_commit(gc, &t);
            if (!rc) {
                LOGD(ERROR, dsps->domid,
                     "guest didn't acknowledge suspend, cancelling request");
                goto err;
            }
            if (rc<0) goto err;
        }
    } else if (rc) {
        /* some error in xswait's read of xenstore, already logged */
        goto err;
    }
    ...
   err:
    libxl__xs_transaction_abort(gc, &t);
    domain_suspend_common_done(egc, dsps, rc);
    return;
  ```
  When `libxl__xs_transaction_commit(gc, &t)` commits the cancellation, it returns `0` (`tools/libs/light/libxl_xshelp.c:273`). Line 350 sees `!rc`, logs `"guest didn't acknowledge suspend, cancelling request"`, and executes `goto err;` with `rc == 0`. Line 372 then calls `domain_suspend_common_done(egc, dsps, 0)`.

  Consequences:
  - `shown`: `libxl_domain_suspend_only()` completes its AO with `rc == 0` (`libxl_domain.c:544-549`) even though the guest never suspended (`XEN_DOMINF_shutdown` is unset and its vCPUs keep executing).
  - `shown`: When triggered by a compromised HVM Linux stubdomain (`dm_dsps`), `domain_suspend_device_model_domain_callback()` (`libxl_dom_suspend.c:147-154`) sees `rc == 0`, logs `"Successfully suspended stubdomain"`, and completes parent HVM suspend with `rc == 0` while the stubdomain keeps running.
  - `shown`: When triggered during `libxl__domain_save()`, `domain_suspend_callback_common_done()` (`libxl_dom_suspend.c:513`) calls `libxl__xc_domain_saverestore_async_callback_done(egc, &dss->sws.shs, !rc)` with `!0 == 1`, signaling to `xc_domain_save` that the domain suspended while it is still executing.
  - `inferred`: During Qubes OS host S3 suspend (`internal.SuspendPre` -> `QubesVM.suspend()`), `pMSuspendForDuration` succeeds instead of raising an error (assuming `libvirt`'s `libxlDomainPMSuspendForDuration` trusts `libxl_domain_suspend_only == 0` without re-checking hypervisor state), allowing host S3 sleep to proceed while an untrusted qube, a driver domain with live PCI passthrough (`sys-net`/`sys-usb`), or a compromised stubdomain remains unsuspended and executing.

- **Preconditions under Qubes defaults:**
  - Any running PVH qube (AppVM default), HVM qube with PV drivers (`HVM_PARAM_CALLBACK_IRQ != 0`, e.g. `sys-net`, `sys-usb`), or PV64 Linux stubdomain (`<emulator type="stubdom-linux">`).
  - Dom0 initiates VM suspend (host S3 sleep or `qvm-suspend`).
  - XSM is off (dummy policy; only guest-owned XenStore nodes are needed).
  - Could not establish from the repos on `aws`: whether upstream `libvirt`'s `libxlDomainPMSuspendForDuration()` performs any additional hypervisor state check after `libxl_domain_suspend_only()` returns `0` before setting `VIR_DOMAIN_PMSUSPENDED` (upstream `libvirt` source tree is not unpacked under `/srv/qubes-lab/repos/qubes-core-libvirt/`, which holds only Qubes patches).

- **Decisive observation for a lab test:**
  On a live Qubes OS dom0, with a test PVH qube (or HVM stubdomain) that clears its own `device/suspend/event-channel`, keeps `control/feature-suspend = "1"`, and does not clear `control/shutdown = "suspend"`, trigger `libxl_domain_suspend_only` (or `qvm-suspend` / `virsh dompmsuspend`). After 60 seconds, observe the `libxl` log line `"guest didn't acknowledge suspend, cancelling request"` immediately followed by `libxl_domain_suspend_only` returning `0` while `xl list` / `xc_domain_getinfo_single` still shows the domain running (not in `SHUTDOWN_suspend`).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -L 335,360:tools/libs/light/libxl_dom_suspend.c` shows the last commit touching lines 335-360 was `3271442ed1` (Dec 2016, `LOG` -> `LOGD`), originating from `f1fe54e5bf` (Jul 2015). `diff -u` against r44 is empty; unfixed upstream.
  - `xsa-history.tsv`: lists only `XSA-368` (unrelated soft-reset init/dispose).
  - Tracker grep (`/srv/qubes-lab/tracker`): no mentions of `domain_suspend_common_pvcontrol_suspending` or this timeout `rc = 0` bug (`ENTRY-XEN-20261217/INVENTORY.md:107` briefly marked `libxl_dom_suspend.c:232-375` clean in R25 without noticing it).

- **Other tree (`r43`):**
  Identical bug present in `/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_dom_suspend.c:356-361` (and line 379 `domain_suspend_common_done(egc, dsps, rc)`).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_dom_suspend.c:domain_suspend_common_pvcontrol_suspending -k 10`: checked top external hit `tools/libs/light/libxl_domain.c:876-890` (`pvcontrol_cb`, used by `libxl_domain_shutdown`/`libxl_domain_reboot`) — clean, does not run a cancel transaction and forwards `rc` directly to `libxl__ao_complete`.
  - `xenidx.py query --tree r44 "xenstore transaction commit overwrites error code rc with zero on timeout" -k 10` plus grep of all `libxl__xs_transaction_commit` callers in `tools/libs/light/`: checked `tools/libs/light/libxl_device.c:1156-1204` (`device_qemu_timeout`) and every other `libxl__xs_transaction_commit` caller (`libxl_usb.c:287,322,1318`, `libxl_device.c:878,1130,1192,2041`, `libxl_disk.c:517,1378,1587`, `libxl_xshelp.c:96`, `libxl_dm.c:1964`, `libxl_pci.c:217`). Every other caller uses `if (!rc) break;` to continue on commit success; `libxl_dom_suspend.c:350-353` is the sole site that jumps to `err:` with `rc == 0`. (Note while checking `libxl_device.c:1171-1195` `device_qemu_timeout`: it calls `libxl__xs_read_checked` and `libxl__xs_write_checked` with `XBT_NULL` instead of `t` inside the transaction loop — outside this chunk.)

- **Optional features/modes/parameters:**
  - `virt_mode`: Qubes default is `pvh` for AppVMs and `hvm` with `<emulator type="stubdom-linux">` for HVM/PCI qubes (`qubes-core-admin/templates/libvirt/xen.xml`); guest cannot change `virt_mode`, and both modes reach this path.
  - `xend_suspend_evtchn_compat`: defaults to `false` in `libxl_create.c:893`, which explicitly gives guest `rwperm` on `device/suspend/event-channel` (`libxl_create.c:897-900`); guest cannot change the option, and the default grants guest write access.
  - `device/suspend/event-channel` and `control/feature-suspend`: guest-writable XenStore nodes (`libxl_create.c:898, 925`); guest and stubdomain can change both at runtime.
  - `HVM_PARAM_CALLBACK_IRQ`: required non-zero for HVM guests to enter the PV-control path (`libxl_dom_suspend.c:269`); set by Linux PV-on-HVM drivers by default and modifiable by HVM guests via `HVMOP_set_param`.

- **Ratings:**
  - `defect: high` — unambiguous control-flow bug that logs an error and then reports `rc = 0` (success) while the target guest or stubdomain has not suspended.
  - `trigger under Qubes defaults: high` — any default PVH qube, HVM qube with PV drivers, or HVM Linux stubdomain can trigger it using only its own writable XenStore nodes whenever Qubes suspends VMs (host S3 sleep or `qvm-suspend`).

---

## LEAD X44-0226-02 | tools/libs/light/libxl_dom_suspend.c:306 | Suspend evtchn callback re-unmasks inside unbounded polling loop under CTX_LOCK

- **Path from attacker to line:**
  1. Guest or stubdomain exposes a valid unbound interdomain event channel port (remote domain 0) in `/local/domain/<domid>/device/suspend/event-channel` (guest-writable `rwperm`, `libxl_create.c:898`; configured automatically by Linux guests and Linux stubdomains).
  2. Dom0 initiates suspend (`qubes-suspend.service` -> `internal.SuspendPre` -> `QubesVM.suspend()` -> `libvirt` -> `libxl_domain_suspend_only()` -> `libxl__domain_suspend_init()` -> `libxl__domain_suspend_init_inner()` at `libxl_dom_suspend.c:48-63`, binding `dsps->guest_evtchn.port` on `CTX->xce`; also reached via `libxl__domain_save()` and stubdomain suspend at line 176).
  3. `domain_suspend_callback_common()` (`libxl_dom_suspend.c:247-266`) calls `xenevtchn_notify(CTX->xce, dsps->guest_evtchn.port)`, registers `dsps->guest_evtchn.callback = domain_suspend_common_wait_guest_evtchn`, calls `libxl__ev_evtchn_wait(gc, &dsps->guest_evtchn)` (`libxl_event.c:978-1011`), and arms a 60-second timer `dsps->guest_timeout`.
  4. Instead of suspending, the guest or stubdomain continuously invokes `EVTCHNOP_send` on its suspend event channel port.
  5. In dom0 (`libvirtd` or `xl`), `afterpoll_internal()` (`libxl_event.c:1452`, called under `CTX_LOCK` from `libxl_osevent_afterpoll:1481` or `eventloop_iteration:1894`) or `libxl_osevent_occurred_fd()` (`libxl_event.c:1509`, under `CTX_LOCK`) calls `evtchn_fd_callback()` (`libxl_event.c:893-942`), which dispatches `domain_suspend_common_wait_guest_evtchn()` (`libxl_dom_suspend.c:297-308`).

- **What the attacker controls and what goes wrong:**
  The attacker controls both the timing/frequency of `EVTCHNOP_send` on its suspend interdomain event channel and whether the domain enters `SHUTDOWN_suspend`. In `tools/libs/light/libxl_dom_suspend.c:297-308`:
  ```c
  static void domain_suspend_common_wait_guest_evtchn(libxl__egc *egc,
          libxl__ev_evtchn *evev)
  {
      libxl__domain_suspend_state *dsps = CONTAINER_OF(evev, *dsps, guest_evtchn);
      STATE_AO_GC(dsps->ao);
      /* If we should be done waiting, suspend_common_wait_guest_check
       * will end up calling domain_suspend_common_guest_suspended or
       * domain_suspend_common_done, both of which cancel the evtchn
       * wait as needed.  So re-enable it now. */
      libxl__ev_evtchn_wait(gc, &dsps->guest_evtchn);
      suspend_common_wait_guest_check(egc, dsps);
  }
  ```
  And its caller `evtchn_fd_callback()` in `tools/libs/light/libxl_event.c:904-941`:
  ```c
      for (;;) {
          revents = libxl__fd_poll_recheck(egc,fd,POLLIN);
          if (!revents)
              break;
          ...
          port = xenevtchn_pending(CTX->xce);
          ...
          XEN_LIST_FOREACH(evev, &CTX->evtchns_waiting, entry)
              if (port == evev->port)
                  goto found;
          ...
      found:
          evev->waiting = 0;
          XEN_LIST_REMOVE(evev, entry);
          evev->callback(egc, evev);
      }
  ```
  Because line 306 immediately calls `libxl__ev_evtchn_wait()`, which invokes `xenevtchn_unmask(CTX->xce, evev->port)` (`libxl_event.c:997`) and re-inserts `evev` onto `CTX->evtchns_waiting` before `suspend_common_wait_guest_check()` sees the domain is still running (`return false;` at line 430), returning from `domain_suspend_common_wait_guest_evtchn()` re-enters `evtchn_fd_callback()`'s unbounded `for (;;)` loop. As long as the guest keeps signaling the port via `EVTCHNOP_send`, `/dev/xen/evtchn` immediately re-queues the unmasked port so `libxl__fd_poll_recheck(egc, fd, POLLIN)` remains true on every iteration.

  Consequences:
  - `shown`: `evtchn_fd_callback()` never returns to `afterpoll_internal()` (`libxl_event.c:1455-1468`) or `libvirt`'s osevent loop, so the 60-second `dsps->guest_timeout` timer (`suspend_common_wait_guest_timeout`) never executes.
  - `shown`: `CTX_LOCK` remains held indefinitely by the spinning thread, burning 100% of a dom0 CPU core and blocking every other `libxl` call on `libvirtd`'s shared `cfg->ctx` (wedging `libvirtd`, blocking all concurrent and subsequent VM operations and host suspend indefinitely).
  - `shown` (secondary): Line 306 ignores the return value of `libxl__ev_evtchn_wait()`; if `xenevtchn_unmask()` fails, no error is reported and the wait silently stalls until timeout.

- **Preconditions under Qubes defaults:**
  - Any running PVH qube, HVM qube, or HVM Linux stubdomain (`dm_dsps`).
  - Dom0 initiates suspend (host S3 sleep or `qvm-suspend`).
  - XSM is off (dummy policy; `EVTCHNOP_send` on a guest's own bound interdomain channel is an unprivileged guest hypercall).
  - No missing preconditions; all code paths (`libxl_dom_suspend.c`, `libxl_event.c`, `tools/libs/evtchn/linux.c`) are directly verified.

- **Decisive observation for a lab test:**
  During a `libxl_domain_suspend_only` / `qvm-suspend` call on a test qube whose suspend event channel is configured, have the guest repeatedly invoke `EVTCHNOP_send` on its suspend event channel port without calling `SCHEDOP_shutdown(SHUTDOWN_suspend)`. Observe that the dom0 `libvirtd` / `xl` thread spins at 100% CPU well past the 60-second `guest_timeout` without logging `"guest did not suspend, timed out"`, and concurrent `virsh` / `qvm-*` requests block waiting on `CTX_LOCK`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -L 297,308:tools/libs/light/libxl_dom_suspend.c` shows the last commit touching this function was `d5c693d9bb` (Jul 2015). Unfixed upstream.
  - `xsa-history.tsv`: lists only `XSA-368` (unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): no mentions of `domain_suspend_common_wait_guest_evtchn` or this evtchn spin bug.

- **Other tree (`r43`):**
  Identical code in `/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_dom_suspend.c:304-315` (and identical `evtchn_fd_callback` in `r43` `libxl_event.c`).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_dom_suspend.c:domain_suspend_common_wait_guest_evtchn -k 10`: all other top hits in `libxl_dom_suspend.c` use `@releaseDomain` watches (hypervisor-driven) or timers; no other `libxl__ev_evtchn` callback exists in `tools/libs/light/` (grep for `libxl__ev_evtchn_wait` shows `libxl_dom_suspend.c:258, 306` are the only call sites in all of `libxl`).
  - `xenidx.py query --tree r44 "event channel callback re-registers wait inside polling loop without bound" -k 10`: returned `libxl_event.c:evtchn_fd_callback` (root unbounded `for (;;)` loop) and `libxl_event.c:afterpoll_internal` (runs `fd_occurs` before checking `CTX->etimes`, confirming timers cannot fire while `evtchn_fd_callback` spins). The analogous `watchfd_callback` (`libxl_event.c:689-756`) unbounded drain loop is tracked under `LEAD X44-0226-03`.

- **Optional features/modes/parameters:**
  - `device/suspend/event-channel`: guest-writable by default (`xend_suspend_evtchn_compat` defaults to `false` in `libxl_create.c:893`); populated by default in Linux PVH/HVM guests and Linux stubdomains, and freely configurable by any guest.
  - `HVM_PARAM_ACPI_S_STATE`: must be `0` to enter line 247 (normal running state; guest-controlled on HVM).

- **Ratings:**
  - `defect: high` — unbounded guest-driven spin loop holding `CTX_LOCK` and permanently starving `guest_timeout`.
  - `trigger under Qubes defaults: high` — reachable by any default PVH/HVM qube or Linux stubdomain on any Qubes host S3 suspend or `qvm-suspend`.

---

## LEAD X44-0226-03 | tools/libs/light/libxl_dom_suspend.c:335 | Unbounded XenStore transaction retry loop and watch drain on guest-writable control/shutdown under CTX_LOCK

- **Path from attacker to line:**
  1. Guest or stubdomain clears `/local/domain/<domid>/device/suspend/event-channel` and keeps `/local/domain/<domid>/control/feature-suspend` = `"1"` (both guest-writable `rwperm`, `libxl_create.c:898, 925`).
  2. Dom0 initiates suspend (`qubes-suspend.service` -> `internal.SuspendPre` -> `QubesVM.suspend()` -> `libvirt` -> `libxl_domain_suspend_only()`, or `libxl__domain_save()`, or stubdomain suspend at line 176), entering `domain_suspend_callback_common()` -> `libxl__domain_pvcontrol(..., "suspend")` (`libxl_dom_suspend.c:288`).
  3. While `xswait` is active, guest writes `"suspend"` to its own `/local/domain/<domid>/control/shutdown` (`rwperm`, `libxl_create.c:916` and `libxl_domain.c:776, 812`), triggering `watchfd_callback()` (`libxl_event.c:689-756`) -> `xswait_xswatch_callback()` (`libxl_aoutils.c:64-80`) -> `domain_suspend_common_pvcontrol_suspending()` (`libxl_dom_suspend.c:317-321`).
  4. When the 60-second `xswait` timeout fires (`rc == ERROR_TIMEDOUT`), `domain_suspend_common_pvcontrol_suspending()` enters the `for (;;)` transaction loop at lines 335-356 under `CTX_LOCK`.

- **What the attacker controls and what goes wrong:**
  The attacker owns and can continuously write `"suspend"` to `/local/domain/<domid>/control/shutdown`. In `tools/libs/light/libxl_dom_suspend.c:317-356`:
  ```c
    if (!rc && !domain_suspend_pvcontrol_acked(state)) {
        /* keep waiting */
        LOGD(DEBUG, dsps->domid, "PV control callback without ack");
        return;
    }

    libxl__xswait_stop(gc, &dsps->pvcontrol);

    if (rc == ERROR_TIMEDOUT) {
        for (;;) {
            rc = libxl__xs_transaction_start(gc, &t);
            if (rc) goto err;

            rc = libxl__xs_read_checked(gc, t, xswa->path, &state);
            if (rc) goto err;

            if (domain_suspend_pvcontrol_acked(state))
                /* last minute ack */
                break;

            rc = libxl__xs_write_checked(gc, t, xswa->path, "");
            if (rc) goto err;

            rc = libxl__xs_transaction_commit(gc, &t);
            if (!rc) {
                LOGD(ERROR, dsps->domid,
                     "guest didn't acknowledge suspend, cancelling request");
                goto err;
            }
            if (rc<0) goto err;
        }
    }
  ```
  - In lines 335-356, each iteration performs four synchronous XenStore RPCs (`start`, `read`, `write`, `commit`) on guest-writable `xswa->path` (`control/shutdown`). Any concurrent guest write of `"suspend"` to `control/shutdown` during that window causes xenstored to abort the transaction with `EAGAIN`, making `libxl__xs_transaction_commit()` return `+1` (`libxl_xshelp.c:265-266`). Because the loop has no retry bound and runs synchronously under `CTX_LOCK`, repeated conflicts stall the `libxl` event loop thread indefinitely.
  - Before timeout, lines 317-321 leave the watch armed whenever `state` is `"suspend"`, and `watchfd_callback()` (`libxl_event.c:689-756`) drains `xs_check_watch(CTX->xsh)` in an unbounded `for (;;)` loop under `CTX_LOCK` until `EAGAIN`, allowing sustained guest writes of `"suspend"` to spin the watch dispatcher and delay or prevent `afterpoll_internal()` from reaching the timer loop (`libxl_event.c:1455-1468`).

  Consequences:
  - `shown`: Lines 335-356 have no retry limit on `EAGAIN` (`rc == +1`) against a guest-writable node while `CTX_LOCK` is held, and lines 317-321 keep the watch active inside `watchfd_callback`'s unbounded drain loop under `CTX_LOCK`.
  - `inferred`: Sustained guest writes of `"suspend"` to `control/shutdown` stall dom0 `libvirtd`/`xl` under `CTX_LOCK` during VM/host suspend. How long the stall lasts in practice depends on `xenstored`'s per-domain write-rate-limiting (WRL) credit/throttling (`tools/xenstored/transaction.c:237, 551`) in Qubes dom0 (when WRL throttles the guest, dom0's transaction or `xs_check_watch` drain can complete).

- **Preconditions under Qubes defaults:**
  - Any running PVH qube, HVM qube with PV drivers, or HVM Linux stubdomain.
  - Dom0 initiates suspend (host S3 sleep or `qvm-suspend`).
  - XSM is off (dummy policy; `control/shutdown` is guest-owned `rwperm`).
  - Could not establish from static source alone: exact dom0 `xenstored` WRL burst/sustained throttle parameters on live Qubes OS 4.3/4.4 and whether WRL throttling triggers before or after dom0 loses enough `EAGAIN` retries to cause a prolonged `libvirtd` stall.

- **Decisive observation for a lab test:**
  Have a test qube clear `device/suspend/event-channel`, leave `control/feature-suspend = "1"`, and continuously write `"suspend"` to its own `control/shutdown` node while dom0 calls `libxl_domain_suspend_only`. Measure how long `watchfd_callback` and the post-timeout transaction loop at `libxl_dom_suspend.c:335-356` hold `CTX_LOCK` (counting `EAGAIN` retries and wall-clock delay past 60s) under default Qubes `xenstored` WRL settings.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -L 335,360:tools/libs/light/libxl_dom_suspend.c` confirms lines 335-356 are unchanged since 2016 (`3271442ed1`). Unfixed upstream.
  - `xsa-history.tsv`: lists only `XSA-368` (unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): no mentions of `domain_suspend_common_pvcontrol_suspending` or this transaction retry loop.

- **Other tree (`r43`):**
  Identical code in `/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_dom_suspend.c:324-363`.

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_dom_suspend.c:domain_suspend_common_pvcontrol_suspending -k 10`: `libxl_domain.c:768-832` (`libxl__domain_pvcontrol`, called by line 288) also has an unbounded `retry_transaction:` loop on `EAGAIN` (`libxl_domain.c:792-822`) touching guest-writable `control/feature-<cmd>` and `control/shutdown` (outside this chunk), and `libxl_domain.c:876-890` (`pvcontrol_cb`) keeps watching `control/shutdown` on non-empty writes inside `watchfd_callback` (outside this chunk).
  - `xenidx.py query --tree r44 "xenstore transaction commit overwrites error code rc with zero on timeout" -k 10`: checked `libxl_device.c:1156-1204` (`device_qemu_timeout`, unbounded `for (;;)` transaction on driver-domain-writable backend `state`, outside this chunk).

- **Optional features/modes/parameters:**
  - `device/suspend/event-channel`, `control/feature-suspend`, `control/shutdown`: guest-writable by default (`libxl_create.c:898, 916, 925`), changeable by the guest/stubdomain.
  - `xenstored` WRL settings: Qubes dom0 runtime configuration (`unknown` from static repo tree).

- **Ratings:**
  - `defect: medium` — unbounded synchronous transaction retry and watch-drain interaction on a guest-writable XenStore key under `CTX_LOCK`.
  - `trigger under Qubes defaults: medium` — easily reached by any default qube or stubdomain during suspend, with maximum stall duration bounded in practice by `xenstored` WRL throttling (needs lab measurement).

---

## LEAD X44-0226-04 | tools/libs/light/libxl_dom_suspend.c:118 | Missing xc_suspend_evtchn_release leaks dom0 lock FDs and Xen event channel ports across suspend, soft reset, and stubdomains

- **Path from attacker to line:**
  1. Guest or stubdomain populates `/local/domain/<domid>/device/suspend/event-channel` with a valid unbound interdomain event channel port (default in Linux guests and Linux stubdomains; guest-writable `rwperm`, `libxl_create.c:898`).
  2. Dom0 invokes suspend, save, or soft reset via any of three callers of `libxl__domain_suspend_init()` (`libxl_dom_suspend.c:75-116`):
     - `libxl_domain_suspend_only()` (`libxl_domain.c:569`, Qubes default `qubes-suspend.service` -> `internal.SuspendPre` -> `QubesVM.suspend()` -> `libvirt` `libxlDomainPMSuspendForDuration`).
     - `do_domain_soft_reset()` (`libxl_create.c:2357`, via `libxl_domain_create_restore` when handling `SHUTDOWN_soft_reset`).
     - `libxl__domain_save()` (`libxl_dom_save.c:268`).
  3. `libxl__domain_suspend_init_inner()` (`libxl_dom_suspend.c:54-56`) calls `xc_suspend_evtchn_init_exclusive(CTX->xch, CTX->xce, domid, port, &dsps->guest_evtchn_lockfd)` for `dsps` (line 81) and, for HVM domains with a Linux stubdomain (Qubes patch `0610`), again for `dm_dsps` (line 101).
  4. `xc_suspend_evtchn_init_exclusive()` (`tools/libs/guest/xg_suspend.c:159-201`) opens and places an `fcntl(F_SETLK, F_WRLCK)` lock on `/var/run/xen/suspend-evtchn-<domid>.lock` (storing the FD in `guest_evtchn_lockfd`) and binds a dom0 Xen interdomain event channel port on `CTX->xce` (storing the port in `guest_evtchn.port`).
  5. Cleanup calls `libxl__domain_suspend_dispose()` (`libxl_dom_suspend.c:118-134`) from `libxl__domain_suspend_init:108` (when `dm_dsps` init fails), `domain_suspend_common_done:493`, or `soft_reset_dm_suspended` (`libxl_create.c:2378`).

- **What the attacker controls and what goes wrong:**
  The guest and stubdomain control their own `/local/domain/<domid>/device/suspend/event-channel` nodes (both to populate a valid port that allocates dom0 lock FDs and Xen evtchn ports, and in a compromised stubdomain to write an invalid port such as `"0"` to force `dm_dsps` init failure at line 101 after parent `dsps` init succeeded at line 81).

  In `tools/libs/light/libxl_dom_suspend.c:98-134`:
  ```c
        dm_dsps->type = libxl__domain_type(gc, dm_domid);
        if (dm_dsps->type == LIBXL_DOMAIN_TYPE_PV ||
            dm_dsps->type == LIBXL_DOMAIN_TYPE_PVH) {
            rc = libxl__domain_suspend_init_inner(egc, dm_dsps, dm_dsps->type);
        } else {
            ...
            rc = ERROR_FAIL;
        }
        if (rc)
            libxl__domain_suspend_dispose(gc, dsps);
        else {
            dm_dsps->callback_common_done = domain_suspend_device_model_domain_callback;
            dsps->dm_dsps = dm_dsps;
            dm_dsps->parent_dsps = dsps;
        }
  ...
  void libxl__domain_suspend_dispose(libxl__gc *gc,
                                     libxl__domain_suspend_state  *dsps)
  {
      for (;;) {
          libxl__xswait_stop(gc, &dsps->pvcontrol);
          libxl__ev_evtchn_cancel(gc, &dsps->guest_evtchn);
          libxl__ev_xswatch_deregister(gc, &dsps->guest_watch);
          libxl__ev_time_deregister(gc, &dsps->guest_timeout);
          libxl__ev_qmp_dispose(gc, &dsps->qmp);
          if (dsps->dm_dsps == NULL)
              break;
          assert(dsps->parent_dsps == NULL);
          assert(dsps->dm_dsps->parent_dsps == dsps);
          dsps = dsps->dm_dsps;
          assert(dsps->dm_dsps == NULL);
      }
  }
  ```
  `libxl__ev_evtchn_cancel()` (`libxl_event.c:1013-1024`) only removes `evev` from `CTX->evtchns_waiting`; it does NOT unbind the Xen event channel (`xenevtchn_unbind`) and does NOT close/unlink `guest_evtchn_lockfd`. Across the entire `libxl` codebase, `xc_suspend_evtchn_release()` is called ONLY in `domain_save_done()` (`libxl_dom_save.c:324-326`), and only for `dsps` — never for `dsps->dm_dsps`, never in `libxl__domain_suspend_dispose()`, never in `libxl_domain_suspend_only()` (`libxl_domain.c:544-577`), and never in `do_domain_soft_reset()` (`libxl_create.c:2357-2393`).

  Consequences:
  - `shown`: Every `libxl_domain_suspend_only()` call (Qubes host S3 sleep / `qvm-suspend`) on a VM or Linux stubdomain with `device/suspend/event-channel` permanently leaks an open file descriptor (`/var/run/xen/suspend-evtchn-<domid>.lock`, holding `F_WRLCK`) and a bound dom0 Xen event channel port on `CTX->xce` in `libvirtd`'s long-lived `cfg->ctx` (two FDs and two evtchn ports per HVM+stubdom qube per suspend).
  - `shown`: On the `libxl__domain_suspend_init:101-108` error path (Qubes patch `0610`), a compromised stubdomain writing an invalid value (e.g. `"0"`) to its own `device/suspend/event-channel` causes `libxl__domain_suspend_init_inner(egc, dm_dsps, ...)` to fail after parent `dsps` already bound its evtchn and acquired `guest_evtchn_lockfd`, leaking `dsps`'s FD and evtchn port in `libxl_domain_suspend_only()` and `do_domain_soft_reset()`.
  - `shown`: Because `libvirtd` keeps `F_WRLCK` open on `/var/run/xen/suspend-evtchn-<domid>.lock`, any separate dom0 process (such as `xl`) attempting to suspend/save that domain fails `fcntl(F_SETLK)` in `lock_suspend_event()` (`xg_suspend.c:70-72`).
  - `shown`: On `libxl__domain_save()`, `domain_save_done()` (`libxl_dom_save.c:324-326`) leaks `dm_dsps->guest_evtchn.port` and `dm_dsps->guest_evtchn_lockfd`.
  - `inferred`: If a guest or stubdomain does not reallocate a fresh unbound `device/suspend/event-channel` port on resume (for example after a fast `suspend_cancel=1` resume, or deliberately in an untrusted guest/stubdom), the remote port remains bound to `libvirtd`'s leaked dom0 evtchn port (`ECS_INTERDOMAIN`), causing the next `libxl_domain_suspend_only()` (`xenevtchn_bind_interdomain`) to fail with `EINVAL`/`ERROR_FAIL`. If a guest can repeatedly trigger `do_domain_soft_reset()` via `SHUTDOWN_soft_reset`, it can also monotonically exhaust `libvirtd`'s FD limit and dom0 Xen event channel ports.

- **Preconditions under Qubes defaults:**
  - Any default PVH qube, HVM qube, or HVM Linux stubdomain with `/local/domain/<domid>/device/suspend/event-channel` populated (Linux default).
  - Long-lived dom0 `libvirtd` holding a persistent `libxl_ctx` across `libxl_domain_suspend_only()` calls (Qubes default on host S3 sleep and `qvm-suspend`).
  - XSM is off.
  - Could not establish from the repos on `aws`: (1) whether `libvirt`'s `libxlDomainPMWakeup()` calls `libxl_domain_resume()` with `suspend_cancel=1` or `0` (upstream `libvirt` source not present under `/srv/qubes-lab/repos/qubes-core-libvirt/`); (2) whether `libvirt` / `qubesd` invokes `do_domain_soft_reset()` on guest `SHUTDOWN_soft_reset` (`qubes-core-admin/templates/libvirt/xen.xml` sets `on_poweroff`, `on_reboot`, `on_crash`, not `on_soft_reset`).

- **Decisive observation for a lab test:**
  Before and after calling `qvm-suspend` / `qvm-resume` (or `virsh dompmsuspend` / `dompmwakeup`) on a running PVH or HVM qube in live Qubes dom0, inspect `/proc/$(pidof libvirtd)/fd` (or `virtxend`) and `/var/run/xen/suspend-evtchn-*.lock`. Observe leaked open FDs pointing to `/var/run/xen/suspend-evtchn-<domid>.lock` (and `<dm_domid>.lock` for HVM) remaining open after suspend/resume completes, accumulating with each cycle, and causing a concurrent `xl` suspend or a second suspend with the same guest port to fail `lock_suspend_event` / `xenevtchn_bind_interdomain`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -L 118,134:tools/libs/light/libxl_dom_suspend.c` shows `libxl__domain_suspend_dispose()` was introduced by XSA-368 (`dae3c3e8b2`, Feb 2021) and extended for `dm_dsps` by Qubes patch `0610` (`a53937a10e`, Sep 2022), without ever adding `xc_suspend_evtchn_release()`. Unfixed upstream.
  - `xsa-history.tsv`: lists `XSA-368` (`b0d7739f10dc(+2)` / `dae3c3e8b2`) — this lead is an incomplete-fix gap in XSA-368's `libxl__domain_suspend_dispose()` and its Qubes `0610` extension.
  - Tracker grep (`/srv/qubes-lab/tracker`): no mentions of `libxl__domain_suspend_dispose` or `xc_suspend_evtchn_release` leak.

- **Other tree (`r43`):**
  Identical code in `/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_dom_suspend.c:75-134`.

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_dom_suspend.c:libxl__domain_suspend_dispose -k 10` and `similar ...:libxl__domain_suspend_init -k 10`: checked `libxl_domain.c:544-577` (`domain_suspend_empty_cb` and `libxl_domain_suspend_only` — confirmed neither calls `xc_suspend_evtchn_release`), `libxl_create.c:2354-2393` (`do_domain_soft_reset` / `soft_reset_dm_suspended` — confirmed neither calls `xc_suspend_evtchn_release`), and `libxl_dom_save.c:313-343` (`domain_save_done` — confirmed it calls `xc_suspend_evtchn_release` for `dsps` only, omitting `dsps->dm_dsps`).
  - `xenidx.py query --tree r44 "suspend dispose cancels event channel wait without releasing lock file or unbinding" -k 10`: returned `libxl_dom_suspend.c:libxl__domain_suspend_dispose` at rank 1 and `libxl_event.c:libxl__ev_evtchn_cancel` at rank 5 (confirming `libxl__ev_evtchn_cancel` never unbinds ports).

- **Optional features/modes/parameters:**
  - `device/suspend/event-channel`: guest-writable by default (`libxl_create.c:898`), populated by default by Linux PVH/HVM guests and Linux stubdomains.
  - `linux-stubdom`: defaults to `True` in `qubes-core-admin/templates/libvirt/xen.xml`, enabling `dm_dsps` in Qubes patch `0610` (`libxl_dom_suspend.c:84-114`); guest cannot change it.
  - `on_soft_reset`: not set in `qubes-core-admin/templates/libvirt/xen.xml` (`unknown` whether libvirt defaults to `destroy` or `soft_reset`).

- **Ratings:**
  - `defect: high` — clear FD, file-lock, and Xen event channel leak on every `libxl_domain_suspend_only`, `do_domain_soft_reset`, and stubdomain suspend/save, plus stubdom-triggerable `dsps` leak on `libxl__domain_suspend_init:108`.
  - `trigger under Qubes defaults: high` — triggers automatically on every Qubes host suspend / `qvm-suspend` of default Linux PVH/HVM qubes and stubdomains (though exhausting FDs requires many suspend cycles unless `do_domain_soft_reset` is guest-reachable).

---

## LEAD X44-0226-05 | tools/libs/light/libxl_dom_suspend.c:48 | Suspend evtchn init parses guest XenStore port with atoi without fallback and drains shared CTX->xce synchronously

- **Path from attacker to line:**
  1. Guest or stubdomain writes to its own `/local/domain/<domid>/device/suspend/event-channel` (`rwperm`, `libxl_create.c:898`).
  2. Dom0 initiates suspend (e.g. Qubes host S3 sleep via `internal.SuspendPre` at `qubes-core-admin/qubes/api/internal.py:363-373`, which concurrently invokes `vm.suspend()` -> `libvirt` `libxl_domain_suspend_only()` for all running qubes on `libvirtd`'s shared `cfg->ctx`) -> `libxl__domain_suspend_init()` (`libxl_dom_suspend.c:81, 101`) -> `libxl__domain_suspend_init_inner()` (`libxl_dom_suspend.c:48-63`).

- **What the attacker controls and what goes wrong:**
  In `tools/libs/light/libxl_dom_suspend.c:48-63`:
  ```c
    port = xs_suspend_evtchn_port(domid);

    if (port >= 0) {
        rc = libxl__ctx_evtchn_init(gc);
        if (rc) goto out;

        dsps->guest_evtchn.port =
            xc_suspend_evtchn_init_exclusive(CTX->xch, CTX->xce,
                                    domid, port, &dsps->guest_evtchn_lockfd);

        if (dsps->guest_evtchn.port < 0) {
            LOGD(WARN, domid, "Suspend event channel initialization failed");
            rc = ERROR_FAIL;
            goto out;
        }
    }
  ```
  Two issues interact at lines 48-62:
  1. `xs_suspend_evtchn_port(domid)` (`tools/libs/store/xs.c:1447-1473`) parses the guest-writable string with `atoi(portstr)` without validating digits or bounds: any non-numeric string (e.g. `"foo"`) parses as `0 >= 0`, and any invalid port (e.g. `"0"`, `"999999"`) enters `if (port >= 0)`, fails `xenevtchn_bind_interdomain`, and returns `ERROR_FAIL` instead of falling back to PV control (`control/shutdown`) or HVM shutdown.
  2. `libxl__ctx_evtchn_init(gc)` (`libxl_event.c:944-970`) opens a single process-wide `CTX->xce` with `O_NONBLOCK` (`libxl_event.c:961`). `xc_suspend_evtchn_init_exclusive()` (`tools/libs/guest/xg_suspend.c:189-201`) calls `xc_await_suspend(xch, xce, suspend_evtchn)` (`xg_suspend.c:129-146`), which synchronously loops `rc = xenevtchn_pending(xce)` until `rc == suspend_evtchn` (or `rc < 0` on `EAGAIN`) and ignores `xc_await_suspend()`'s return value.

  Consequences:
  - `shown`: When `libvirtd` suspends multiple domains concurrently on its shared `CTX->xce` (as Qubes `internal.SuspendPre` does at `qubes/api/internal.py:363-373`), or when `libxl__domain_suspend_init` initializes `dm_dsps` at line 101 after binding `dsps` at line 81, `xc_await_suspend()` reads and silently discards pending event notifications belonging to other domains' bound `guest_evtchn` ports on `CTX->xce`. Because `domain_suspend_callback_common:247-266` does not register `@releaseDomain` on the evtchn path, a domain whose suspend-completion event was discarded stalls for the full 60-second timeout until `suspend_common_wait_guest_timeout` rechecks `xc_domain_getinfo_single`.
  - `shown`: On `O_NONBLOCK` `CTX->xce`, if `xenevtchn_pending` returns `-1` (`EAGAIN`) before `suspend_evtchn` is read, `xc_await_suspend` returns `-1` and `xc_suspend_evtchn_init_exclusive` ignores the failure, leaving the initial pending event unconsumed/masked.
  - `shown`: An untrusted guest or stubdomain writing `"0"` or non-numeric text into its own `device/suspend/event-channel` immediately fails `libxl_domain_suspend_only()` with `ERROR_FAIL` (`VIR_ERR_INTERNAL_ERROR` in `qubes-core-libvirt/0013`, bypassing Qubes's `VIR_ERR_OPERATION_UNSUPPORTED` -> `pause()` fallback at `qubesvm.py:2179-2184`), aborting `internal.SuspendPre` (`qubes/api/internal.py:380-383`) — and when triggered by a stubdomain at line 101, also leaking parent `dsps`'s evtchn/lockfd (`LEAD X44-0226-04`). (Note: an uncooperative guest can already fail `internal.SuspendPre` after 60s by ignoring suspend requests, so the security impact of the `atoi` hard-fail alone is low compared to the cross-domain event loss on `CTX->xce` and the stubdom-triggered `dsps` leak.)

- **Preconditions under Qubes defaults:**
  - Any running PVH/HVM qube or Linux stubdomain during concurrent Qubes host S3 suspend (`internal.SuspendPre` suspends all running qubes in parallel via `asyncio.wait`) or single-VM suspend.
  - XSM is off.
  - Could not establish from static code alone: how `libvirt`'s `libxlDomainPMSuspendForDuration` serializes vs parallelizes concurrent `libxl_domain_suspend_only` calls across different `virDomainObj` locks (each VM has its own `virDomainObj` lock, and `libxl_domain_suspend_only` drops `CTX_LOCK` while waiting for events after `libxl__domain_suspend_init`, so Domain B's `init_inner` runs while Domain A is waiting on `CTX->xce`).

- **Decisive observation for a lab test:**
  1. Write `"invalid"` or `"0"` to `/local/domain/<domid>/device/suspend/event-channel` inside a test qube (or stubdom) and run `qvm-suspend`: observe immediate `LOGD(WARN, ..., "Suspend event channel initialization failed")` and `ERROR_FAIL` without fallback to `control/shutdown` (and for stubdom, leaked parent `suspend-evtchn-<domid>.lock`).
  2. Concurrently invoke `libxl_domain_suspend_only` on two domains sharing one `libxl_ctx` while Domain A signals its suspend evtchn as Domain B enters `xc_suspend_evtchn_init_exclusive`: observe Domain A's suspend completion event consumed inside Domain B's `xc_await_suspend`, delaying Domain A's suspend completion by 60 seconds until `suspend_common_wait_guest_timeout` runs.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -L 45,65:tools/libs/light/libxl_dom_suspend.c` shows lines 48-63 have been unchanged since `3271442ed1` (Dec 2016) / `d5c693d9bb` (Jul 2015). Unfixed upstream.
  - `xsa-history.tsv`: lists only `XSA-368` (unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): no mentions of `xs_suspend_evtchn_port` or `xc_await_suspend` draining `CTX->xce` (`ENTRY-XEN-20261217/INVENTORY.md:107` marked `libxl_dom_suspend.c:48-60` clean in R25).

- **Other tree (`r43`):**
  Identical code in `/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_dom_suspend.c:48-63`.

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_dom_suspend.c:libxl__domain_suspend_init_inner -k 10`: only `libxl__domain_suspend_init` calls `libxl__domain_suspend_init_inner`, and grep confirms `libxl_dom_suspend.c:48, 55` are the sole callers of `xs_suspend_evtchn_port` and `xc_suspend_evtchn_init_exclusive` in all of `libxl`.
  - `xenidx.py query --tree r44 "read guest xenstore suspend event channel port with atoi and drain shared evtchn" -k 10`: checked `tools/xenstored/posix.c:get_xenbus_evtchn` and `get_domain_evtchn` (dom0 startup procfs/sysctl reads, not guest-controlled).

- **Optional features/modes/parameters:**
  - `device/suspend/event-channel`: guest-writable by default (`xend_suspend_evtchn_compat` defaults to `false` at `libxl_create.c:893`); changeable by any guest/stubdomain.
  - Concurrent VM suspend on host sleep: enabled by default in `qubes-core-admin/qubes/api/internal.py:363-373` (`asyncio.wait` over all running `LocalVM`s).

- **Ratings:**
  - `defect: medium` — unsafe `atoi()` parsing without fallback plus synchronous `xc_await_suspend()` draining a shared non-blocking `CTX->xce` fd.
  - `trigger under Qubes defaults: high` — `device/suspend/event-channel` is writable by every default qube and stubdomain, and Qubes `internal.SuspendPre` suspends all running qubes concurrently through `libvirtd`'s shared `libxl_ctx`.
