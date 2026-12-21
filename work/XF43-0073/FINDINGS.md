# Findings — X43-0073 (`tools/libs/light/libxl_domain.c:1-1459`, tree `r43`)

## LEAD X43-0073-01 | tools/libs/light/libxl_domain.c:790 | Unbounded XenStore `EAGAIN` retry loop over guest-writable `control/*` nodes in `libxl__domain_pvcontrol` while holding `CTX_LOCK`

- **Path from the attacker to the line:**
  1. During domain creation, `libxl__domain_make()` (`tools/libs/light/libxl_create.c:886-887, 937-948`) creates `/local/domain/<domid>/control/shutdown`, `/local/domain/<domid>/control/feature-poweroff`, `/local/domain/<domid>/control/feature-reboot`, and `/local/domain/<domid>/control/feature-suspend` with `rwperm` (`{ .id = domid, .perms = XS_PERM_NONE }`), making them writable by the untrusted guest (and, for an HVM qube with a stub domain, also writable by the stub domain via `xs_set_target(ctx->xsh, dm_domid, guest_domid)` at `tools/libs/light/libxl_dm.c:2448`).
  2. Dom0 initiates shutdown, reboot, or suspend for the guest:
     - **Shutdown (Qubes default):** `qubesd` runs `xl shutdown -F <vm>` (`qubes-core-admin/qubes/vm/qubesvm.py:2061-2062`) -> `tools/xl/xl_vmcontrol.c:139` -> `libxl_domain_shutdown()` (`tools/libs/light/libxl_domain.c:844-857`) -> `AO_CREATE` acquires `CTX_LOCK` (`tools/libs/light/libxl_internal.h:2510-2516`) -> `libxl__domain_pvcontrol(egc, pvcontrol, domid, "poweroff")` (`libxl_domain.c:854`).
     - **Suspend (Qubes default host S3 / VM suspend):** `qubesd` calls `libvirt_domain.pMSuspendForDuration(...)` (`qubes-core-admin/qubes/vm/qubesvm.py:2172-2177`) -> `libvirtd` `libxlDomainPMSuspendForDuration()` (`qubes-core-libvirt/0013-libxl-fail-with-distinct-error-on-unsupported-PM-sus.patch:24`) -> `libxl_domain_suspend_only(cfg->ctx, ...)` (`libxl_domain.c:549-575`) -> `AO_CREATE` acquires `CTX_LOCK` -> `libxl__domain_suspend()` (`libxl_domain.c:570`) -> `domain_suspend_callback_common()` (`tools/libs/light/libxl_dom_suspend.c:295`) -> `libxl__domain_pvcontrol(egc, &dsps->pvcontrol, domid, "suspend")` (also reached for Linux stubdoms during HVM suspend via `libxl_dom_suspend.c:85-101`, and via `libxl_domain_suspend()` at `libxl_domain.c:535`).
     - **Reboot:** `xl reboot` (`tools/xl/xl_vmcontrol.c:106`) or `libvirtd` -> `libxl_domain_reboot()` (`libxl_domain.c:859-872`) -> `AO_CREATE` acquires `CTX_LOCK` -> `libxl__domain_pvcontrol(..., "reboot")` (`libxl_domain.c:869`).
  3. `libxl__domain_pvcontrol()` (`tools/libs/light/libxl_domain.c:766-830`) calls `libxl__domain_pvcontrol_available()` (returns `1` unconditionally for PV/PVH, or `!!HVM_PARAM_CALLBACK_IRQ` for HVM at lines 732-740), then enters `retry_transaction:` at line 790.

- **What the attacker controls and what goes wrong:**
  Quoted code (`tools/libs/light/libxl_domain.c:790-827`, introduced by Qubes patches `0615-libxl-workaround-for-Windows-PV-drivers-removing-con.patch` and `0616-libxl-check-control-feature-before-issuing-pvcontrol.patch`):
  ```c
   retry_transaction:
      t = xs_transaction_start(ctx->xsh);
      if (!t)
          return ERROR_FAIL;

      feature = libxl__xs_read(gc, t, GCSPRINTF("%s/control/feature-%s",
                                                libxl__xs_get_dompath(gc, domid),
                                                cmd));
      if (!feature || strcmp(feature, "1")) {
          LOGD(ERROR, domid, "PV control '%s' not supported by this domain", cmd);
          xs_transaction_end(ctx->xsh, t, 1);
          return ERROR_NOPARAVIRT;
      }

      rc = libxl__xs_printf(gc, t, shutdown_path, "%s", cmd);
      if (rc) {
          xs_transaction_end(ctx->xsh, t, 1);
          return rc;
      }

      if (!xs_set_permissions(ctx->xsh, t, shutdown_path, perms, ARRAY_SIZE(perms))) {
          xs_transaction_end(ctx->xsh, t, 1);
          return ERROR_FAIL;
      }

      if (!xs_transaction_end(ctx->xsh, t, 0)) {
          if (errno == EAGAIN)
              goto retry_transaction;
          else
              return ERROR_FAIL;
      }

      pvcontrol->path = shutdown_path;
      pvcontrol->what = GCSPRINTF("guest acknowledgement of %s request", cmd);
      pvcontrol->timeout_ms = 60 * 1000;
      rc = libxl__xswait_start(gc, pvcontrol);
  ```
  The untrusted guest (or stub domain) controls the contents and write timing of both `/local/domain/<domid>/control/feature-<cmd>` (kept equal to `"1"` so line 798 does not exit early) and `/local/domain/<domid>/control/shutdown`. In `tools/xenstored/transaction.c:77-109, 364-374`, any external write to a node read or modified within an active transaction increments that node's generation and causes `xs_transaction_end(ctx->xsh, t, 0)` to fail with `EAGAIN`.
  Consequences:
  1. `[shown]` **Unbounded transaction retry loop while holding `CTX_LOCK`:** `retry_transaction:` has no retry cap, no backoff, and no timeout, and runs before `pvcontrol->timeout_ms = 60 * 1000` (`libxl_domain.c:824`) is registered. Because `AO_CREATE` (`libxl_internal.h:2511`) holds `CTX_LOCK` until `AO_INPROGRESS` / `AO_CREATE_FAIL`, every `EAGAIN` retry keeps `CTX_LOCK` held in the calling dom0 process (`libvirtd` on `cfg->ctx` for `libxl_domain_suspend_only`/`libxl_domain_reboot`, or `xl` for `xl shutdown -F`).
  2. `[shown]` **Unbounded `ao->gc` heap growth, O(N^2) linear scan in `libxl__ptr_add()`, and `abort()` / `assert()` on exhaustion:** Each retry calls four `ao->gc`-allocating functions that are not freed until the AO finishes: `libxl__xs_get_dompath(gc, domid)` (`libxl_xshelp.c:157`), `GCSPRINTF(...)` (`libxl_domain.c:795`), `libxl__xs_read(gc, t, ...)` (`libxl_xshelp.c:145`), and `libxl__xs_printf(gc, t, ...)` -> `libxl__vsprintf(gc, ...)` (`libxl_xshelp.c:115`). `libxl__ptr_add()` (`tools/libs/light/libxl_internal.c:56-66`) linearly scans `gc->alloc_ptrs[0..alloc_maxsize-1]` on every allocation (O(N^2) CPU across retries) and calls `libxl__alloc_failed()` (which terminates the process) or hits `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`) if memory or array limits are reached.
  3. `[shown]` **Minor unchecked `NULL` on `libxl__xs_get_dompath`:** Unlike `libxl__domain_pvcontrol_xspath()` (`libxl_domain.c:747-749`), line 796 does not check for `NULL` before passing the return value to `GCSPRINTF("%s/control/feature-%s", ...)`.
  4. `[inferred]` **Constraint from default C `xenstored` Write Rate Limiting (WRL):** Qubes builds C `xenstored` (`qubes-vmm-xen/xen.spec.in:4` `%define build_ocaml 0`, line `706` enables `xenstored.service`), which applies WRL (`tools/xenstored/domain.c:171-184, 358-382, 482-484`). While `wrl_ntransactions > 0`, unprivileged guest writes debit `wrl_credit`; a domain has a burst of `WRL_DBURST = 10` writes plus shared global reserve up to `WRL_GBURST = 1000` before `domain->wrl_credit < 0` pauses `domain_can_read()` and throttles writes to `WRL_RATE / wrl_ndomains` (`200 / ndomains` writes/sec). Thus a single guest can readily force a burst of retries (up to ~1010 writes) and hold `CTX_LOCK` / leak `ao->gc` entries during that burst, whereas sustaining an indefinite hang/OOM after WRL engages requires dom0 transaction round-trips to lose the race against the throttled write rate (or WRL to be relaxed/disabled, or dom0/xenstored load to stall dom0's transaction).

- **Preconditions under Qubes defaults (and unknowns):**
  - Domain type: Any default PVH AppVM (`libxl__domain_pvcontrol_available()` returns `1` at line 733), any HVM qube with PV drivers (`HVM_PARAM_CALLBACK_IRQ != 0`, including `sys-net`/`sys-usb` or standalone HVMs where the guest itself can set `HVM_PARAM_CALLBACK_IRQ` via `HVMOP_set_param`), or a Linux stub domain during HVM suspend.
  - Config / XSM: XSM is disabled under Qubes defaults; Qubes patches `0615` and `0616` (`r43`) / `0613` and `0614` (`r44`) are applied unconditionally.
  - Trigger event: Dom0 invokes shutdown (`qvm-shutdown` -> `xl shutdown -F`), VM/host suspend (`libvirtd` `libxl_domain_suspend_only`), or reboot (`libxl_domain_reboot`).
  - Could not establish without a live test: How many consecutive `EAGAIN` retries a guest achieves under default C `xenstored` WRL before dom0's 5-message Unix-socket transaction slips through between throttled guest writes, and whether a multi-vCPU guest or coordinated guest+stubdom pair can sustain retries past WRL depletion on a loaded dom0.

- **Decisive observation for a lab test:**
  Have a PVH qube keep `/local/domain/<domid>/control/feature-poweroff` (or `feature-suspend`) set to `"1"` while continuously updating `control/feature-<cmd>` or `control/shutdown` in a tight loop, then invoke `xl shutdown -F <vm>` or `virsh dompmsuspend <vm> mem` from dom0. Observe: (1) the count of `EAGAIN` retries inside `libxl__domain_pvcontrol()`, (2) how long `CTX_LOCK` remains held (whether concurrent `virsh list` / `libvirtd` operations on `cfg->ctx` block), and (3) `gc->alloc_maxsize` / RSS growth in `libvirtd` or `xl` before either the transaction commits under WRL throttling or the process stalls/aborts.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, `dev-qubes` branch): `git log -L 768,832:tools/libs/light/libxl_domain.c` shows commits `603f65d7afe1` ("libxl: workaround for Windows PV drivers removing control/shutdown node", 2022-10-27) and `498696c3f846` ("libxl: check control/feature-* before issuing pvcontrol command", 2022-10-27) introduced lines 790–820; unchanged at HEAD. (Upstream Xen without the Qubes patches uses a single non-transactional `libxl__xs_printf(gc, XBT_NULL, ...)`.)
  - `xsa-history.tsv`: No XSAs listed for `tools/libs/light/libxl_domain.c`.
  - Tracker (`/srv/qubes-lab/tracker`): Found in the `r44` counterpart lane `work/XF44-0227/FINDINGS.md` (`LEAD X44-0227-01`) and noted as a variant in `work/XF44-0226/FINDINGS.md:241`. Earlier patch review `work/EXP-U16/covered-clean.md:46-47` marked patches `0615`/`0616` clean without spotting the unbounded transaction loop. No public submission in `docs/submissions.md` or `advisories/`.

- **Comparison with `r44`:**
  Identical code in `r44` (`tools/libs/light/libxl_domain.c:768-832`, applied by Qubes `main` patches `0613` and `0614`, which `EXP-U16/evidence/main-vs-r43.txt` confirms are identical to `r43` patches `0615` and `0616`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_domain.c:libxl__domain_pvcontrol -k 15`:
    - `tools/libs/light/libxl_dom_suspend.c:317-381` (`domain_suspend_common_pvcontrol_suspending`): **Same bug pattern** — on `ERROR_TIMEDOUT`, lines 342–360 enter `for (;;)` calling `libxl__xs_transaction_start`, `libxl__xs_read_checked` on guest-writable `control/shutdown`, `libxl__xs_write_checked`, and `libxl__xs_transaction_commit` with unbounded `EAGAIN` retries while allocating on `ao->gc` (outside this chunk; already covered by `XF44-0226`).
    - `tools/libs/light/libxl_domain.c:832-888` (`pvcontrol_acked`, `libxl_domain_shutdown`, `libxl_domain_reboot`, `pvcontrol_cb`): no transaction loop.
  - `xenidx.py query --tree r43 "xenstore transaction retry loop on EAGAIN reading guest writable node" -k 15` plus grep for `EAGAIN` across `r43/tools/libs/light/`:
    - `tools/libs/light/libxl_domain.c:52-155` (`libxl__domain_rename`), `251-269` (`libxl_domain_preserve`), `1783-1807` (`libxl__set_vcpuonline_xenstore`): touch only dom0-owned `roperm` paths (`name`, `/vm/<uuid>`, `cpu/*/availability`), not guest-writable.
    - `tools/libs/light/libxl_mem.c:145-177` (`libxl__fill_dom0_memory_info`) and `326-346` (`libxl_set_memory_target`): touch only dom0-owned `roperm` `/memory` and `/vm/<uuid>/memory` paths.
    - `tools/libs/light/libxl_xshelp.c:83-106` (`libxl__xs_writev_atonce`): generic unbounded `EAGAIN` retry helper; safety depends on caller path permissions.
    - `tools/libs/light/libxl_device.c:303-310` (`libxl__device_generic_add`): unbounded `EAGAIN` retry over frontend/backend creation; when a backend is a driver domain (`sys-net`/`sys-usb`), backend paths are driver-domain-writable (outside this chunk).

- **Optional features / modes / parameters:**
  - **Qubes patches `0615` and `0616` (`r43`) / `0613` and `0614` (`r44`):** Enabled by default in `qubes-vmm-xen/xen.spec.in`; guest cannot disable them.
  - **PVH vs HVM `HVM_PARAM_CALLBACK_IRQ`:** Default AppVMs are PVH (always passes `libxl__domain_pvcontrol_available()`). HVM qubes with PV drivers have `HVM_PARAM_CALLBACK_IRQ != 0` by default, and an HVM guest can also set it via `HVMOP_set_param`.
  - **C `xenstored` Write Rate Limiting (WRL):** Enabled by default (`qubes-vmm-xen/xen.spec.in:4, 706`, `tools/xenstored/domain.c:171-184`, `WRL_DBURST=10`, `WRL_GBURST=1000`, `WRL_RATE=200`); guest cannot change WRL parameters.

- **Ratings:**
  - `defect: medium` — Placing an unbounded `EAGAIN` XenStore transaction retry loop over guest-writable nodes while holding `CTX_LOCK` and leaking 4 `ao->gc` allocations per iteration is a clear defect introduced by Qubes patches `0615`/`0616` (upstream `libxl__domain_pvcontrol` used a single non-transactional write).
  - `trigger under Qubes defaults: medium` — Any default PVH AppVM or HVM qube reaches the loop during normal shutdown (`xl shutdown -F`) or suspend (`libvirtd` `libxl_domain_suspend_only`) and can trigger a burst of retries, though C `xenstored` WRL likely bounds sustained livelock unless dom0 transaction latency exceeds the throttled guest write interval.

---

## LEAD X43-0073-02 | tools/libs/light/libxl_domain.c:851 | `libxl_domain_shutdown` and `libxl_domain_reboot` omit `libxl__xswait_init(pvcontrol)`, causing `xs_unwatch(NULL)` crash and `watch_slots[0]` corruption on `libxl__xswait_start` error

- **Path from the attacker to the line:**
  1. Dom0 calls `libxl_domain_shutdown(ctx, domid, ao_how)` (`tools/libs/light/libxl_domain.c:844-857`, reached via `qubes-core-admin/qubes/vm/qubesvm.py:2062` `xl shutdown -F` -> `tools/xl/xl_vmcontrol.c:139`) or `libxl_domain_reboot(ctx, domid, ao_how)` (`libxl_domain.c:859-872`, reached via `tools/xl/xl_vmcontrol.c:106` or `libvirt`).
  2. Both functions allocate `libxl__xswait_state *pvcontrol` with `GCNEW(pvcontrol)` (`libxl_domain.c:851` and `libxl_domain.c:866`), which zero-initializes the struct, and call `libxl__domain_pvcontrol(egc, pvcontrol, domid, ...)` (`libxl_domain.c:854, 869`) **without calling `libxl__xswait_init(pvcontrol)`**.
  3. `libxl__domain_pvcontrol()` calls `libxl__xswait_start(gc, pvcontrol)` (`libxl_domain.c:825` -> `tools/libs/light/libxl_aoutils.c:45-62`).
  4. If either `libxl__ev_time_register_rel()` (`libxl_aoutils.c:49-51`) or `libxl__ev_xswatch_register()` (`libxl_aoutils.c:53-55`, failing at `libxl_event.c:784, 795, 806, 818` before `w->slotnum` is assigned at `libxl_event.c:821`) returns non-zero, `libxl__xswait_start()` jumps to `err:` (`libxl_aoutils.c:59-60`) and calls `libxl__xswait_stop(gc, xswa)` (`libxl_aoutils.c:31-35`) -> `libxl__ev_xswatch_deregister(gc, &xswa->watch_ev)` (`libxl_event.c:841-870`).

- **What the attacker controls and what goes wrong:**
  Quoted code (`tools/libs/light/libxl_domain.c:844-872`):
  ```c
  int libxl_domain_shutdown(libxl_ctx *ctx, uint32_t domid,
                            const libxl_asyncop_how *ao_how)
  {
      AO_CREATE(ctx, domid, ao_how);
      libxl__xswait_state *pvcontrol;
      int rc;

      GCNEW(pvcontrol);
      pvcontrol->ao = ao;
      pvcontrol->callback = pvcontrol_cb;
      rc = libxl__domain_pvcontrol(egc, pvcontrol, domid, "poweroff");

      return rc ? AO_CREATE_FAIL(rc) : AO_INPROGRESS;
  }

  int libxl_domain_reboot(libxl_ctx *ctx, uint32_t domid,
                          const libxl_asyncop_how *ao_how)
  {
      AO_CREATE(ctx, domid, ao_how);
      libxl__xswait_state *pvcontrol;
      int rc;

      GCNEW(pvcontrol);
      pvcontrol->ao = ao;
      pvcontrol->callback = pvcontrol_cb;
      rc = libxl__domain_pvcontrol(egc, pvcontrol, domid, "reboot");

      return rc ? AO_CREATE_FAIL(rc) : AO_INPROGRESS;
  }
  ```
  And `tools/libs/light/libxl_internal.h:1195-1198` + `tools/libs/light/libxl_event.c:846-861`:
  ```c
  static inline void libxl__ev_xswatch_init(libxl__ev_xswatch *xswatch_out)
                  { xswatch_out->slotnum = -1; }
  ...
      if (w->slotnum >= 0) {
          const char *token = watch_token(gc, w->slotnum, w->counterval);
          ...
          if (!xs_unwatch(CTX->xsh, w->path, token))
              LOGEV(ERROR, errno, "remove watch for path %s", w->path);

          libxl__ev_watch_slot *slot = &CTX->watch_slots[w->slotnum];
          XEN_SLIST_INSERT_HEAD(&CTX->watch_freeslots, slot, empty);
          w->slotnum = -1;
          CTX->nwatches--;
  ```
  Because `libxl__xswait_init(pvcontrol)` is never called, `pvcontrol->watch_ev.slotnum` is `0` (not `-1`) and `pvcontrol->watch_ev.path` is `NULL`.
  Consequences when `libxl__xswait_start()` takes its `err:` cleanup path:
  1. `[shown]` **Immediate NULL pointer dereference (SIGSEGV) in dom0 (`xl` / `libvirtd`):** `w->slotnum >= 0` evaluates true for `0 >= 0`, so `libxl__ev_xswatch_deregister()` calls `xs_unwatch(CTX->xsh, NULL, token)` (`libxl_event.c:852`), which executes `strlen(path)` on `NULL` at `tools/libs/store/xs.c:1185`.
  2. `[shown]` **`CTX->watch_slots[0]` corruption / NULL dereference and `CTX->nwatches` underflow:** Even if `xs_unwatch()` did not crash, lines 857–861 dereference `&CTX->watch_slots[0]` (which is `NULL` if no watches were ever allocated, or an active watch slot such as `@releaseDomain` if already in use), push it onto `CTX->watch_freeslots` (causing slot aliasing / use-after-free on subsequent watch registrations), and decrement `CTX->nwatches`.
  3. `[inferred]` **Attacker control is minimal:** Under Qubes defaults, dom0 is exempt from XenStore watch quotas, so an unprivileged guest cannot directly make `xs_watch()` or `libxl__ev_time_register_rel()` fail; reaching the error path requires a dom0-side fault (such as dom0 memory pressure, a broken xenstored connection, or a libvirt timer-registration error).

- **Preconditions under Qubes defaults (and unknowns):**
  - Domain type: Any domain on which dom0 invokes `libxl_domain_shutdown()` or `libxl_domain_reboot()` and passes `libxl__domain_pvcontrol()`'s `feature-<cmd> == "1"` check (`libxl_domain.c:798`).
  - Fault condition: `libxl__ev_time_register_rel()` or `libxl__ev_xswatch_register()` must fail during `libxl__xswait_start()`.
  - Could not establish: Whether an untrusted guest can indirectly force `xs_watch()` or `libxl__ev_time_register_rel()` failure in dom0 under default quotas (expected not directly possible because dom0 bypasses xenstored quotas).

- **Decisive observation for a lab test:**
  Inject a failure in `libxl__ev_time_register_rel()` or `xs_watch()` during a call to `libxl_domain_shutdown()` or `libxl_domain_reboot()` (with `control/feature-poweroff = "1"`). Observe an immediate `SIGSEGV` inside `xs_unwatch()` (`strlen(NULL)` at `tools/libs/store/xs.c:1185`) triggered from `libxl__ev_xswatch_deregister()` with `w->slotnum == 0` and `w->path == NULL`, whereas adding `libxl__xswait_init(pvcontrol)` returns `ERROR_FAIL` cleanly without crashing.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, `dev-qubes` branch): `git log -L :libxl_domain_shutdown:tools/libs/light/libxl_domain.c` shows commit `b183e180bce9` ("libxl: wait for the ack when issuing power control requests", 2019-10-01) introduced both functions without `libxl__xswait_init(pvcontrol)`; unchanged at HEAD (`tools/libs/light/libxl_domain.c:846-874`).
  - `xsa-history.tsv`: No XSAs listed for `tools/libs/light/libxl_domain.c`.
  - Tracker (`/srv/qubes-lab/tracker`): Not filed as a lead in `work/XF44-0227/FINDINGS.md`, `advisories/`, or `docs/submissions.md`; only mentioned in a one-line parenthetical out-of-chunk note in `work/XF44-0213/CHECKLIST.md:39`.

- **Comparison with `r44`:**
  Identical code in `r44` (`tools/libs/light/libxl_domain.c:846-874`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_domain.c:libxl_domain_shutdown -k 15` and `xenidx.py query --tree r43 "allocate libxl__xswait_state with GCNEW and call libxl__xswait_start without libxl__xswait_init" -k 15`, plus exhaustive grep of all 10 `libxl__xswait_start` call sites and all `GCNEW` sites in `libxl_domain.c:1-1459`:
    - `libxl_device.c:1280` (inited at `:745`), `libxl_exec.c:292` (inited at `:274`), `libxl_dm.c:2839` (inited at `:2307`), `libxl_create.c:2076` (inited at `:2224, :2325`), `libxl_event.c:1081` (inited at `:1071`), `libxl_pci.c:1168, 2039` (inited at `:1147, :2402`), and `libxl_dom_suspend.c:295` (`libxl__domain_pvcontrol` caller, inited at `libxl_dom_suspend.c:33` and `libxl_colo_restore.c:182`): all clean — every other caller of `libxl__xswait_start` calls `libxl__xswait_init`.
    - Other `GCNEW` sites in `libxl_domain.c:1-1459` (`libxl_domain_resume:187`, `libxl_domain_unpause:704`, `libxl_domain_suspend_only:562`, `libxl_domain_destroy:1080`): all initialize their embedded event structs (`dm_resume_init` at `libxl_dom_suspend.c:629`, `libxl__domain_suspend_init`, `libxl__ev_child_init` at `libxl_domain.c:1231`).

- **Optional features / modes / parameters:**
  - None beyond standard domain shutdown/reboot (`xl shutdown -F`, `qubes-core-admin/qubes/vm/qubesvm.py:2062`) and a dom0 error during `libxl__xswait_start()`. Guest cannot directly control the dom0 watch/timer error condition (only `control/feature-poweroff` / `control/feature-reboot` to reach `libxl__xswait_start()`).

- **Ratings:**
  - `defect: high` — Unambiguous missing-initialization bug (`watch_ev.slotnum == 0` instead of `-1`) causing deterministic `strlen(NULL)` SIGSEGV in `xs_unwatch()` and watch-slot corruption on any `libxl__xswait_start()` error path; every other `libxl__xswait_state` user in `libxl` calls `libxl__xswait_init()`.
  - `trigger under Qubes defaults: low` — Not directly triggerable by an unprivileged guest under default XenStore quotas because triggering requires a dom0 timer or `xs_watch()` failure.

---

## LEAD X43-0073-03 | tools/libs/light/libxl_domain.c:1330 | `dm_destroy_cb` sends root `SIGHUP` to detached `qmp-proxy` PID from XenStore without process-identity or UID verification (PID-reuse hazard)

- **Path from the attacker to the line:**
  1. For an HVM qube with a Linux stub domain (Qubes default for `sys-net`, `sys-usb`, and HVM qubes), dom0 spawns `STUBDOM_QMP_PROXY_PATH` (`vchan-socket-proxy`) as root via `libxl__spawn_spawn()` (`tools/libs/light/libxl_dm.c:2653-2695`) with `--reconnect-marker=1` (Qubes patch `0608`), records its PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid` (`libxl_dm.c:2655, 2659`), and detaches the process (`qmp_proxy_detached`, `libxl_dm.c:2731-2736`).
  2. The detached `vchan-socket-proxy` connects as a vchan client to the untrusted Linux stub domain's vchan server at `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` (`libxl_dm.c:2670`).
  3. While the HVM qube continues running, a compromised Linux stub domain forces `vchan-socket-proxy` in dom0 to exit cleanly or with error: e.g. on any dom0 QMP connection, leaving the vchan ring unable to accept the 1-byte reconnect marker or closing vchan so `libxenvchan_write()` returns `!= 1` (`tools/vchan/vchan-socket-proxy.c:552-559`, breaking out of the `for (;;)` loop and returning `0`), or causing `libxenvchan_read() < 0` (`vchan-socket-proxy.c:371-374`, calling `exit(1)`). Because `vchan-socket-proxy` was detached, nothing removes or invalidates `/local/domain/<dm_domid>/image/qmp-proxy-pid`.
  4. Later, when dom0 destroys the HVM qube, `libxl_domain_destroy()` (`libxl_domain.c:1074-1087`) -> `libxl__domain_destroy()` (`libxl_domain.c:1142-1147`) -> `libxl__destroy_domid()` (`libxl_domain.c:1225-1247`) -> `destroy_domid_pci_done()` (`libxl_domain.c:1254-1305`) -> `dm_destroy_cb()` (`libxl_domain.c:1314-1340`) runs for the stub domain `domid`.

- **What the attacker controls and what goes wrong:**
  Quoted code (`tools/libs/light/libxl_domain.c:1326-1333`):
  ```c
      if (libxl_is_stubdom(CTX, domid, &target_domid) &&
          libxl__stubdomain_is_linux_running(gc, target_domid)) {
          char *path = GCSPRINTF("/local/domain/%d/image/qmp-proxy-pid", domid);

          libxl__kill_xs_path(gc, path, "QMP Proxy");
          /* qmp-proxy for stubdom registers target_domid's QMP sockets. */
          libxl__qmp_cleanup(gc, target_domid);
      }
  ```
  And `libxl__kill_xs_path()` (`tools/libs/light/libxl_aoutils.c:630-658`):
  ```c
      ret = libxl__xs_read_checked(gc, XBT_NULL, xs_path_pid, &xs_pid);
      ...
      pid = atoi(xs_pid);

      ret = kill(pid, SIGHUP);
  ```
  Although the stub domain cannot overwrite `/local/domain/<dm_domid>/image/qmp-proxy-pid` directly (`roperm` from `libxl_create.c:881-893`), it controls the vchan server endpoint that `vchan-socket-proxy` talks to and can force `vchan-socket-proxy` to exit early while the HVM qube stays alive (`vchan-socket-proxy.c:371-374, 552-559`). Unlike `libxl__destroy_device_model()` (`tools/libs/light/libxl_dm.c:3567-3602`, which uses a dedicated `device-model-kill-uid` specifically to avoid killing a reused PID if an untrusted DM exits maliciously), `dm_destroy_cb()` always signals the raw XenStore PID as root with no UID isolation, no `/proc/<pid>` identity/starttime check, and no `pidfd`.
  Consequences:
  1. `[shown]` **Root `SIGHUP` sent to an unverified PID on stubdom teardown:** `libxl__kill_xs_path()` passes `atoi(xs_pid)` directly to `kill(pid, SIGHUP)` as root without checking whether the process is still the original `vchan-socket-proxy` instance.
  2. `[inferred]` **Termination or reload of an unrelated dom0 process on PID wraparound:** If the HVM qube remains running until dom0 PIDs wrap around (`kernel.pid_max`, 32768 on legacy or 4194304 on modern Fedora/Qubes kernels) and another dom0 process reuses the exited `vchan-socket-proxy`'s PID, destroying the HVM qube sends `SIGHUP` as root to that unrelated dom0 process (terminating processes with default `SIGHUP` disposition or triggering reload/disconnect in daemons).

- **Preconditions under Qubes defaults (and unknowns):**
  - Domain type: Any HVM qube using a Linux stub domain (`sys-net`, `sys-usb`, or user HVM qubes — Qubes default for HVM).
  - Attacker position: Compromised QEMU / root inside the Linux stub domain.
  - Timing / PID reuse: Requires `vchan-socket-proxy` to exit early (triggerable on any QMP connect via `vchan-socket-proxy.c:555-558` or `373-374`) AND dom0 PID allocation to wrap around and reuse that exact PID before the HVM qube is destroyed.
  - Could not establish: Exact `kernel.pid_max` value on default Qubes OS 4.3.2 dom0 (modern Linux x86_64 typically defaults to `4194304`, making natural PID wraparound rare unless dom0 is long-lived or subject to high PID churn) and whether `sys-net`/`sys-usb` can trigger dom0 QMP connections repeatedly on demand.

- **Decisive observation for a lab test:**
  On an HVM qube with a Linux stub domain, record the PID stored in `/local/domain/<dm_domid>/image/qmp-proxy-pid`. Have the stubdom close/fail its QMP vchan server during a QMP query so `vchan-socket-proxy` exits while the HVM qube stays up. Confirm `/local/domain/<dm_domid>/image/qmp-proxy-pid` remains unchanged, spawn an unrelated target process in dom0 that acquires that PID (e.g., via `ns_last_pid` in a test harness), then destroy the HVM qube and observe `dm_destroy_cb()` -> `libxl__kill_xs_path()` delivering `SIGHUP` as root to the unrelated dom0 process.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, `dev-qubes` branch): `git log -L 1300,1325:tools/libs/light/libxl_domain.c` shows commit `83c845033dc8` ("libxl: use vchan for QMP access with Linux stubdomain", 2020-05-18) introduced `libxl__kill_xs_path(gc, path, "QMP Proxy")`; unchanged at HEAD.
  - `xsa-history.tsv`: No XSAs listed for `tools/libs/light/libxl_domain.c`.
  - Tracker (`/srv/qubes-lab/tracker`): Found in the `r44` counterpart lane `work/XF44-0227/FINDINGS.md` (`LEAD X44-0227-02`). No public submission in `docs/submissions.md` or `advisories/`.

- **Comparison with `r44`:**
  Identical code in `r44` (`tools/libs/light/libxl_domain.c:1316-1342`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_domain.c:dm_destroy_cb -k 15` and `xenidx.py query --tree r43 "read pid from xenstore and send kill signal without process identity check" -k 15`, plus grep for all callers of `libxl__kill_xs_path`:
    - `tools/libs/light/libxl_dm.c:3496-3499` (`kill_device_model`) -> called from `libxl__destroy_device_model()` (`libxl_dm.c:3623`, fallback only when `device-model-kill-uid` is absent; Qubes uses Linux stubdom rather than dom0 QEMU for HVM) and `libxl__destroy_qemu_xenpv_backend()` (`libxl_dm.c:3509`, reads `libxl/<domid>/qdisk-backend-pid` for dom0 qdisk backend, outside this chunk).

- **Optional features / modes / parameters:**
  - **Linux stub domain (`device_model_stubdomain=true`, `device_model_version=qemu-xen`):** Qubes default for HVM qubes (`qubes-core-libvirt` patch `0008-libxl-add-linux-stubdom-support.patch`). Guest cannot change this.
  - **`--reconnect-marker=1` on `vchan-socket-proxy`:** Qubes default (`qubes-vmm-xen` patches `0607` and `0608`, `libxl_dm.c:2668`). Guest/stubdom cannot change the flag, though the stubdom controls the vchan server peer.
  - **Dom0 `kernel.pid_max`:** `unknown` exact default in Qubes 4.3.2 dom0 (likely Linux default `4194304`); guest/stubdom cannot change it.

- **Ratings:**
  - `defect: medium` — Killing a detached dom0 helper by raw XenStore PID as root without UID isolation or process-identity verification contradicts libxl's own PID-reuse protection comment in `libxl_dm.c:3595-3600`.
  - `trigger under Qubes defaults: low` — Although a compromised Linux stubdom can force `vchan-socket-proxy` to exit early, exploiting the stale PID requires dom0 PID wraparound to land on an unrelated target process before the HVM qube is destroyed (high `pid_max` on modern Linux dom0 makes accidental or targeted PID reuse impractical without extreme dom0 PID churn).
