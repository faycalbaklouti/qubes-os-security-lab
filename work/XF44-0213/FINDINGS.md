# Findings: X44-0213 (`tools/libs/light/libxl_aoutils.c`, tree `r44`)

## LEAD X44-0213-01 | tools/libs/light/libxl_aoutils.c:75 | xswait_xswatch_callback allocates xenstore reads on EGC_GC with synchronous xs_read inside unbounded watchfd_callback loop

- **Path from attacker to line:**
  1. An untrusted domain writes continuously to a xenstore node (or any child node created under it) that dom0 `libxl` is waiting on via `libxl__xswait_start`:
     - Any PVH or HVM qube: `/local/domain/<domid>/control/shutdown` (created with `rwperm` for `<domid>` at `tools/libs/light/libxl_create.c:864-865,915-917` and `libxl_domain.c:775-777,812`) when dom0 runs `xl shutdown -F <vm>` (`qubes-core-admin/qubes/vm/qubesvm.py:2061-2062` -> `libxl_domain_shutdown` at `libxl_domain.c:846-859` -> `libxl__domain_pvcontrol` at `libxl_domain.c:827` -> `libxl__xswait_start` at `libxl_aoutils.c:45-62`).
     - A PV64 Linux stub domain (every HVM qube, including `sys-net` and `sys-usb`): `/local/domain/<dm_domid>/device-model/<guest_domid>/state` (owned by `dm_domid` at `libxl_dm.c:2207-2216`) during domain startup (`libvirtd` -> `stubdom_pvqemu_unpaused` at `libxl_dm.c:2589-2596` -> `libxl__xswait_start`).
     - A driver domain (`sys-net`, `sys-usb`): `/local/domain/<be_domid>/backend/<kind>/<domid>/<devid>/state` or `be_path` (owned by `<be_domid>`) during device attach/detach (`libvirtd` -> `libxl__ev_devstate_wait` at `libxl_event.c:1075-1081` or `device_hotplug` at `libxl_device.c:1275-1280` -> `libxl__xswait_start`).
  2. `xenstored` delivers `XS_WATCH_EVENT` packets to dom0 `libxl`'s `libxenstore` connection, where `libxenstore`'s background reader thread (`USE_PTHREAD`) appends them to `h->watch_list` (`tools/libs/store/xs.c:1154-1188`).
  3. Dom0 `libvirtd` (`libxl_osevent_occurred_fd` at `libxl_event.c:1505-1520`) or `xl` (`afterpoll_internal` at `libxl_event.c:1390`) initializes a single `egc`, acquires `CTX_LOCK`, and invokes `watchfd_callback` (`libxl_event.c:681-757`).
  4. `watchfd_callback` loops `for (;;)` (`libxl_event.c:689`) calling `xs_check_watch(CTX->xsh)` until `EAGAIN`, and for each event calls `w->callback(egc, w, w->path, epath)` (`libxl_event.c:752`), which is `xswait_xswatch_callback` (`libxl_aoutils.c:64-80`).
  5. `xswait_xswatch_callback` uses `EGC_GC` (`libxl_aoutils.c:67`) and calls `libxl__xs_read_checked(gc, XBT_NULL, xswa->path, &data)` (`libxl_aoutils.c:75`) -> `libxl__xs_read` (`libxl_xshelp.c:139-147`) -> `xs_read` + `libxl__ptr_add(&egc->gc, ptr)` (`libxl_internal.c:48-74`).

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_aoutils.c:64-80
  void xswait_xswatch_callback(libxl__egc *egc, libxl__ev_xswatch *xsw,
                               const char *watch_path, const char *event_path)
  {
      EGC_GC;
      libxl__xswait_state *xswa = CONTAINER_OF(xsw, *xswa, watch_ev);
      int rc;
      const char *data;

      if (xswa->path[0] == '@') {
          data = 0;
      } else {
          rc = libxl__xs_read_checked(gc, XBT_NULL, xswa->path, &data);
          if (rc) { xswait_report_error(egc, xswa, rc); return; }
      }

      xswa->callback(egc, xswa, 0, data);
  }
  ```
  The attacker controls: (1) the write rate to `xswa->path` or any child path `xswa->path/<child>` (since `xswait_xswatch_callback` ignores `event_path` and never checks `strcmp(watch_path, event_path)`), and (2) the value stored in `xswa->path` (up to xenstore's per-entry size quota, keeping it a non-terminal value such as a non-empty string for `control/shutdown`, non-`"running"` for stubdom `state`, or non-target state for driver-domain backend `state` so `xswa->callback` returns without calling `libxl__xswait_stop`).

  Consequences:
  - **Unbounded `egc->gc` memory accumulation per `watchfd_callback` invocation (`shown`):** `xswait_xswatch_callback:67,75` allocates each `xs_read` result on `EGC_GC` (`&egc->gc`), which is only freed after `watchfd_callback` exits its `for (;;)` loop (`CTX_UNLOCK_EGC_FREE` at `libxl_event.c:1519`). Nothing frees `data` when `xswa->callback` decides to keep waiting.
  - **Quadratic $O(k^2)$ CPU amplification in `libxl__ptr_add` (`shown`):** `libxl__ptr_add` (`libxl_internal.c:56-61`) scans `gc->alloc_ptrs[0..alloc_maxsize-1]` linearly from index 0 on every allocation. After $k$ watch events in one `watchfd_callback` loop, each callback both performs a synchronous `xs_read` IPC round-trip and scans $O(k)$ non-NULL entries.
  - **Event-loop livelock, `CTX_LOCK` starvation, `xswait` timeout bypass, and dom0 toolstack hang/OOM (`inferred`):** Because `xswait_xswatch_callback`'s synchronous `xs_read` plus growing $O(k)$ `libxl__ptr_add` scan takes progressively longer while `libxenstore`'s background reader thread (`tools/libs/store/xs.c:1154-1188`) continuously appends incoming `XS_WATCH_EVENT`s from `xenstored` to `h->watch_list`, `xs_check_watch` can remain continuously non-empty (`EAGAIN` never returned). `watchfd_callback` then never returns to `libxl_osevent_occurred_fd` / `afterpoll_internal`, so `CTX_LOCK` is held indefinitely, `xswait_timeout_callback` never fires (timeout bypassed), and `egc->gc` grows until `libxl__alloc_failed` terminates the dom0 process (`libvirtd` or `xl`) or hits `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` at `libxl_internal.c:63`. (Root cause spans both `xswait_xswatch_callback` in `libxl_aoutils.c:64-80` and the unbounded `for (;;)` watch drain in `libxl_event.c:689-756`.)

- **Preconditions under Qubes defaults and unknowns:**
  - Applies under Qubes OS defaults on standard PVH AppVMs (during `qvm-shutdown` -> `xl shutdown -F`), PV64 Linux stubdoms (during every HVM qube startup in `libvirtd`), and driver domains `sys-net`/`sys-usb` (during device attach/detach in `libvirtd`). XSM is off (dummy policy); Qubes enables C `xenstored` by default (`qubes-vmm-xen/xen.spec.in:710`).
  - Could not establish statically (needs a lab timing check): the exact threshold write rate in Qubes's `xenstored` configuration needed for a guest/stubdom/driver domain to keep `libxenstore`'s `h->watch_list` non-empty across `xs_read` from the first few iterations (before $O(k)$ `libxl__ptr_add` slowdown kicks in), and whether `xenstored`'s per-domain watch/request scheduling slows a single guest below `xs_read` latency on idle CPUs.

- **Decisive observation for a lab test:**
  During an active `xswait` (e.g., `libvirtd` starting an HVM stubdom watching `device-model/<id>/state` or `xl shutdown -F` watching `/local/domain/<id>/control/shutdown`), have the target domain continuously write non-terminal ~2 KB values to the watched node (or child node) and observe: (1) whether `xl` or `libvirtd` exceeds the configured `xswait` timeout (`60s` for `pvcontrol` / `LIBXL_STUBDOM_START_TIMEOUT`) without timing out, (2) whether `libvirtd`/`xl` RSS grows monotonically during the wait (and hits `libxl__alloc_failed` or OOM), and (3) whether concurrent `virsh`/`qubesd` operations against `libvirtd` stall waiting on `CTX_LOCK`.

- **Duplicate search:**
  - Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD): `git log -L 64,80:tools/libs/light/libxl_aoutils.c` shows only two commits (`eeb157e96d`, `ffb46d64c3`); `xswait_xswatch_callback` is byte-identical on `HEAD` (unfixed).
  - `/srv/lanes/xenwave/xsa-history.tsv`: `-` (no XSAs on `libxl_aoutils.c`).
  - `/srv/qubes-lab/tracker`: zero hits in `advisories/` or `docs/` for `xswait_xswatch_callback`, `libxl_aoutils`, `watchfd_callback`, or `libxl__ptr_add`. `/srv/qubes-lab/tracker/work/ENTRY-XEN-20261217/INVENTORY.md:106` listed `libxl_aoutils.c:53-85` as `newly reviewed: clean (R25)` without noting the `EGC_GC` / `watchfd_callback` loop interaction.

- **Comparison with `r43`:**
  `diff -u trees/r43/tools/libs/light/libxl_aoutils.c trees/r44/tools/libs/light/libxl_aoutils.c` is empty; `r43` has the exact same code.

- **Variants checked (`xenidx.py similar` and `query`):**
  - `tools/libs/light/libxl_event.c:681-757` (`watchfd_callback`, `similar` rank 2 / `query` rank 2): the enclosing unbounded `for (;;)` loop over `xs_check_watch` under `CTX_LOCK` and one `egc`; directly co-responsible (in chunk `X44-0229`).
  - `tools/libs/light/libxl_disk.c:21-79` (`disk_eject_xswatch_callback`, `similar` rank 5): same `EGC_GC` + synchronous `libxl__xs_read` pattern on a guest-writable `eject` node (applies only when removable CD-ROM media is attached).
  - `tools/libs/light/libxl_event.c:1132-1151` (`domaindeathcheck_callback`, `query` rank 4): same `EGC_GC` + synchronous `libxl__xs_read` on `dom_path` (watching `/local/domain/<id>` where guest owns subtrees like `data/`), but `domaindeathcheck` is only used by `libxl_bootloader.c` (unused under Qubes defaults).
  - `tools/libs/light/libxl_device.c:1762-1848` (`backend_watch_callback`, `query` rank 1): creates a per-event `nested_ao` and filters `event_path` for `/state` or `/online`, avoiding `EGC_GC` accumulation.
  - `tools/libs/light/libxl_dom_suspend.c:400-408` (`suspend_common_wait_guest_watch`, `similar` rank 12): watches `@releaseDomain` (not guest-writable).

- **Optional features/modes/parameters and Qubes defaults:**
  - `xl shutdown -F <vm>` for PVH/HVM shutdown: enabled by default in `qubes-core-admin/qubes/vm/qubesvm.py:2061-2062` (guest cannot disable dom0 invoking it; guest controls `control/feature-poweroff` and `control/shutdown`).
  - PV64 Linux stubdom for HVM qubes: enabled by default (`linux-stubdom` defaults `True` in `qubes-core-admin/templates/libvirt/xen.xml:196`; guest cannot change it).
  - Driver domains (`sys-net`, `sys-usb`) for VIF/USB backends: enabled by default in Qubes OS (`qubes-core-admin`; guest cannot change backend domid).
  - Xenstore daemon (`xenstored` vs `oxenstored`): C `xenstored` enabled by default in `qubes-vmm-xen/xen.spec.in:710` (guest cannot change it); exact per-domain write-vs-read throughput ratio in C `xenstored`: `unknown` until measured in lab.

- **Ratings:**
  - `defect: medium` — `xswait_xswatch_callback` allocates on the long-lived `EGC_GC` without per-callback cleanup, ignores `event_path` (triggering synchronous `xs_read` even on descendant writes), and interacts directly with `watchfd_callback`'s unbounded `for (;;)` drain and `libxl__ptr_add`'s $O(N)$ scan; impact is dom0 toolstack (`libvirtd`/`xl`) DoS/hang/OOM rather than memory corruption or guest escape.
  - `trigger under Qubes defaults: medium` — all three watch paths (`control/shutdown`, stubdom `device-model/<id>/state`, and driver-domain backend `state`/`be_path`) are active under Qubes defaults and writable by untrusted domains in the threat model, though sustaining `h->watch_list` non-empty across `xs_read` under C `xenstored` scheduling needs live timing confirmation.

## LEAD X44-0213-02 | tools/libs/light/libxl_aoutils.c:597 | libxl__async_exec_start leaves timeout registered on fork failure causing assert abort or dangling-timer UAF

- **Path from attacker to line:**
  1. Dom0 toolstack attaches or detaches a dom0-backed device (e.g., dom0 `qubes-block` VBD script in `qubes-core-admin/templates/libvirt/xen.xml:159`): `libvirtd` -> `libxl_device.c:device_hotplug:1350` -> `libxl__async_exec_start` (`libxl_aoutils.c:573-612`).
  2. `libxl__async_exec_start` registers `&aes->time` via `libxl__ev_time_register_rel` (`libxl_aoutils.c:586-591`).
  3. `libxl__ev_child_fork` (`libxl_aoutils.c:596`) fails and returns `-1` (e.g., dom0 `fork()` fails with `EAGAIN`/`ENOMEM`).
  4. Control jumps to `out: return ERROR_FAIL;` (`libxl_aoutils.c:599,610-611`) without deregistering `&aes->time`.
  5. `device_hotplug` jumps to `out:` (`libxl_device.c:1351-1362`) -> `device_hotplug_done` (`libxl_device.c:1441`) -> `device_hotplug_clean` (`libxl_device.c:1460`), which executes `assert(!libxl__async_exec_inuse(&aodev->aes))`.
  6. `libxl__async_exec_inuse` (`libxl_aoutils.c:614-620`) reads `time_inuse == true` and `child_inuse == false`, failing `assert(time_inuse == child_inuse)` at `libxl_aoutils.c:618`.

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_aoutils.c:585-612
      /* Set execution timeout */
      if (libxl__ev_time_register_rel(ao, &aes->time,
                                      async_exec_timeout,
                                      aes->timeout_ms)) {
          LOG(ERROR, "unable to register timeout for executing: %s", aes->what);
          goto out;
      }

      LOG(DEBUG, "forking to execute: %s ", aes->what);

      /* Fork and exec */
      pid = libxl__ev_child_fork(gc, child, async_exec_done);
      if (pid == -1) {
          LOG(ERROR, "unable to fork");
          goto out;
      }

      if (!pid) {
          /* child */
          libxl__exec(gc, aes->stdfds[0], aes->stdfds[1],
                      aes->stdfds[2], args[0], args, aes->env);
      }

      return 0;

  out:
      return ERROR_FAIL;
  ```
  An untrusted domain does **not** directly control `fork()` failure in dom0; this is a dom0-only error-path defect (noted per audit instructions as a clear bug).

  Consequences when `libxl__ev_child_fork` returns `-1`:
  - **Immediate `assert()` abort in `libvirtd` (`shown`):** `device_hotplug` (`libxl_device.c:1350-1362`) -> `device_hotplug_done` (`libxl_device.c:1441`) -> `device_hotplug_clean` (`libxl_device.c:1460`) calls `libxl__async_exec_inuse(&aodev->aes)` (`libxl_aoutils.c:616-618`), where `time_inuse` is `true` and `child_inuse` is `false`, tripping `assert(time_inuse == child_inuse)` and aborting the dom0 daemon.
  - **Dangling timer UAF and `assert()` abort on callers that do not call `libxl__async_exec_inuse` (`shown`):** `&aes->time` remains linked in `CTX->etimes` after `libxl__async_exec_start` returns `ERROR_FAIL`; once the caller completes/frees the AO containing `aes`, later timer expiration or AO abort invokes `async_exec_timeout` (`libxl_aoutils.c:525-547`) on freed memory and hits `assert(libxl__ev_child_inuse(&aes->child))` at `:538`.

- **Preconditions under Qubes defaults and unknowns:**
  - `device_hotplug` runs `libxl__async_exec_start` in dom0 whenever dom0 attaches/detaches a dom0-backed VBD device (`backend_domid == 0`, `/etc/xen/scripts/qubes-block` in `qubes-core-admin/templates/libvirt/xen.xml:159`).
  - Requires `libxl__ev_child_fork` (`fork()`) to fail in dom0 (PID limit / memory exhaustion). Not directly triggerable by an unprivileged guest, stub domain, or driver domain on its own.

- **Decisive observation for a lab test:**
  Inject a `fork()` failure (e.g., via fault injection or `RLIMIT_NPROC` in a test harness calling `libxl__async_exec_start` / `device_hotplug`) and observe `libxl__ev_time_isregistered(&aes->time) == true` after `libxl__async_exec_start` returns `ERROR_FAIL`, followed by `SIGABRT` at `libxl_aoutils.c:618` (`assert(time_inuse == child_inuse)`).

- **Duplicate search:**
  - Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD): `git log -L 573,612:tools/libs/light/libxl_aoutils.c` shows commits `0716682851`, `f5f8400fd0`, `e3935054e7`, `2dd7eaf2e6`; `out:` still omits `libxl__ev_time_deregister(gc, &aes->time)` on `HEAD` (unfixed).
  - `/srv/lanes/xenwave/xsa-history.tsv`: `-` (no XSAs on `libxl_aoutils.c`).
  - `/srv/qubes-lab/tracker`: zero hits for `libxl__async_exec_start` or `async_exec_inuse` in `advisories/` or `docs/`.

- **Comparison with `r43`:**
  `diff -u trees/r43/tools/libs/light/libxl_aoutils.c trees/r44/tools/libs/light/libxl_aoutils.c` is empty; `r43` has the exact same code.

- **Variants checked (`xenidx.py similar` and `query`):**
  - `tools/libs/light/libxl_exec.c:202-269` (`libxl__spawn_spawn`, `similar` rank 6): calls `libxl__xswait_start` before `libxl__ev_child_fork`, and on `middle == -1` jumps to `out_err: spawn_cleanup(gc, ss)` which properly calls `libxl__xswait_stop` (clean).
  - `tools/libs/light/libxl_aoutils.c:45-62` (`libxl__xswait_start`, `similar` rank 13): calls `libxl__ev_time_register_rel` before `libxl__ev_xswatch_register`, and on error jumps to `err: libxl__xswait_stop` (clean).
  - `tools/libs/light/libxl_event.c:568-602` (`libxl__ev_time_register_rel`, `query` rank 15): rolls back `time_deregister` on error (clean).

- **Optional features/modes/parameters and Qubes defaults:**
  - Dom0 block hotplug script (`/etc/xen/scripts/qubes-block`): used by default for dom0-backed VM disks in `qubes-core-admin/templates/libvirt/xen.xml:159` (guest cannot change it).
  - `fork()` failure condition in dom0: requires dom0 memory/PID exhaustion (not guest-configurable).

- **Ratings:**
  - `defect: high` — clear, unconditional error-path bug in `libxl__async_exec_start`: forgetting `libxl__ev_time_deregister(gc, &aes->time)` on `fork() == -1` guarantees an `assert()` crash in `device_hotplug_clean` (or dangling-timer UAF in callers without `inuse`).
  - `trigger under Qubes defaults: low` — dom0-only fault condition (`fork()` failure in dom0); not directly triggerable by an untrusted guest, stub domain, or driver domain without an independent dom0 resource exhaustion.
