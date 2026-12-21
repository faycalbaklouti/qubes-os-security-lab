# Findings — Chunk X43-0072 (`tools/libs/light/libxl_dom_suspend.c:1-830`, `r43`)

## LEAD X43-0072-01 | tools/libs/light/libxl_dom_suspend.c:706 | `libxl__dm_resume` reads `libxl__domain_resume`-private `dmrs->suspend_cancel` (0 on `libxl__domain_unpause`) and invokes slow PV64 `xc_domain_resume_any` with unchecked `p2m` indexing on a self-suspended stubdomain

- **Path from the attacker to the line:**
  1. Attacker runs inside a compromised PV64 Linux stubdomain (`dm_domid`, created as `LIBXL_DOMAIN_TYPE_PV` at `tools/libs/light/libxl_dm.c:2314`) serving an HVM qube (`guest_domid`, e.g., `sys-net`, `sys-usb`, or any HVM qube).
  2. Stubdomain kernel populates a stubdomain-owned page (at MFN `M`) with attacker-chosen 64-bit `store_mfn` and `console.domU.mfn` values, sets vCPU 0 register `rdx` (`user_regs.edx`) to `M`, and invokes the Xen hypercall `SCHEDOP_shutdown(SHUTDOWN_suspend)`. Xen marks `dm_domid` with `XEN_DOMINF_shutdown` and shutdown reason `SHUTDOWN_suspend`.
  3. Dom0 invokes `libxl_domain_unpause(ctx, guest_domid, NULL)`:
     - On `qvm-unpause` (`qubes-core-admin/qubes/vm/qubesvm.py:2245` -> `self.libvirt_domain.resume()` -> `libxlDomainResume` in `qubes-core-libvirt/0006-libxl-pause-also-stubdomain-if-any-while-pausing-a-d.patch` -> `libxlDomainUnpauseWrapper(cfg->ctx, vm->def->id)` -> `libxl_domain_unpause` at `tools/libs/light/libxl_domain.c:698`), or
     - On `qvm-start` (`qubesvm.py:1641` `createWithFlags(VIR_DOMAIN_START_PAUSED)` boots and unpauses the stubdomain while keeping the HVM guest paused, then `qubesvm.py:1710` calls `self.libvirt_domain.resume()` -> `libxl_domain_unpause`), or
     - Directly via `libxl_domain_resume(ctx, guest_domid, 0, NULL)` (`tools/libs/light/libxl_domain.c:181` -> `tools/libs/light/libxl_dom_suspend.c:780` -> `:803`) whenever `suspend_cancel == 0`.
  4. `libxl_domain_unpause` (`tools/libs/light/libxl_domain.c:704`) allocates `GCNEW(dmrs)`, leaving `dmrs->suspend_cancel == false (0)`, and calls `libxl__domain_unpause` (`tools/libs/light/libxl_domain.c:646` -> `:663`) -> `libxl__dm_resume` (`tools/libs/light/libxl_dom_suspend.c:616`).
  5. `libxl__dm_resume` (`tools/libs/light/libxl_dom_suspend.c:659-708`, added by Qubes patch `0612-libxl-Properly-suspend-stubdomains.patch`) sees `dm_domid != 0` and `dm_info.flags & XEN_DOMINF_shutdown` with `shutdown_reason == SHUTDOWN_suspend`, and calls `domain_resume_raw(gc, dm_domid, dmrs->suspend_cancel)` at `tools/libs/light/libxl_dom_suspend.c:706` with `suspend_cancel == 0`.
  6. `domain_resume_raw` (`tools/libs/light/libxl_dom_suspend.c:556`) -> `xc_domain_resume(CTX->xch, dm_domid, 0)` (`tools/libs/guest/xg_resume.c:260-264`) -> `xc_domain_resume_any(CTX->xch, dm_domid)` (`tools/libs/guest/xg_resume.c:133-240`).

- **What the attacker controls and what goes wrong:**
  `tools/libs/light/libxl_internal.h:1470-1471` documents `dmrs->suspend_cancel` as private to `libxl__domain_resume`:
  ```c
      /* private to libxl__domain_resume */
      bool suspend_cancel;
  ```
  However, `libxl__dm_resume` (`tools/libs/light/libxl_dom_suspend.c:694-708`) reads `dmrs->suspend_cancel` unconditionally even when called from `libxl__domain_unpause` (where `dmrs->suspend_cancel` is always `false` / `0`), and triggers a slow domain resume whenever the stubdomain is in `SHUTDOWN_suspend`:
  ```c
          if ((dm_info.flags & XEN_DOMINF_shutdown)) {
              int shutdown_reason =
                  (dm_info.flags >> XEN_DOMINF_shutdownshift)
                  & XEN_DOMINF_shutdownmask;
              if (shutdown_reason != SHUTDOWN_suspend) {
                  LOGD(ERROR, domid, "stubdomain %d being resumed shut down"
                       " with unexpected reason code %d",
                       dm_domid, shutdown_reason);
                  rc = ERROR_FAIL;
                  goto out;
              }

              rc = domain_resume_raw(gc, dm_domid, dmrs->suspend_cancel);
          }
  ```
  Because Qubes Linux stubdomains are PV64 (`!(info.flags & XEN_DOMINF_hvm_guest)`, `dinfo->guest_width == 8`), `xc_domain_resume_any` (`tools/libs/guest/xg_resume.c:190-215`) maps the stubdomain's `p2m` via `xc_core_arch_map_p2m`, maps the stubdomain-chosen `start_info` page at `mfn = ctxt.user_regs.edx`, and indexes `((uint64_t *)p2m)[store_mfn]` and `((uint64_t *)p2m)[console_mfn]` without checking `dinfo->p2m_size`:
  ```c
      mfn = GET_FIELD(&ctxt, user_regs.edx, dinfo->guest_width);

      start_info = xc_map_foreign_range(xch, domid, PAGE_SIZE,
                                        PROT_READ | PROT_WRITE, mfn);
      ...
      store_mfn = GET_FIELD(start_info, store_mfn, dinfo->guest_width);
      console_mfn = GET_FIELD(start_info, console.domU.mfn, dinfo->guest_width);
      if ( dinfo->guest_width == 4 )
      {
          store_mfn = ((uint32_t *)p2m)[store_mfn];
          console_mfn = ((uint32_t *)p2m)[console_mfn];
      }
      else
      {
          store_mfn = ((uint64_t *)p2m)[store_mfn];
          console_mfn = ((uint64_t *)p2m)[console_mfn];
      }
      SET_FIELD(start_info, store_mfn, store_mfn, dinfo->guest_width);
      SET_FIELD(start_info, console.domU.mfn, console_mfn, dinfo->guest_width);
  ```
  Consequences:
  1. **Out-of-bounds read of dom0 `libvirtd` process memory written into stubdomain RAM (`shown`):** `store_mfn` and `console_mfn` are arbitrary 64-bit guest-supplied values with no bounds check against `dinfo->p2m_size`. `((uint64_t *)p2m)[index]` reads `*(uint64_t *)((char *)p2m + index * 8)` outside the mapped `p2m` (including negative wraparound offsets across `libvirtd`'s 64-bit virtual address space), writes both 64-bit values back into the stubdomain's `start_info` page (`xg_resume.c:212-213`), and calls `XEN_DOMCTL_resumedomain` (`xg_resume.c:229`) so the stubdomain resumes and can inspect them.
  2. **`SIGSEGV` crash of dom0 `libvirtd` (`shown`):** If either `store_mfn` or `console_mfn` indexes an unmapped virtual address in `libvirtd`, `((uint64_t *)p2m)[...]` dereferences unmapped memory and immediately terminates `libvirtd` in dom0.
  3. **Uninitialized read / API contract violation (`inferred`):** Any direct caller of `libxl__dm_resume` that does not zero-initialize `dmrs->suspend_cancel` (documented as private to `libxl__domain_resume` in `libxl_internal.h:1470`) passes an indeterminate `suspend_cancel` boolean to `domain_resume_raw`.

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: HVM qube with PV64 Linux stubdomain (Qubes default for `sys-net`, `sys-usb`, and all HVM qubes). XSM is off (dummy policy).
  - Attacker needs kernel-level execution inside the PV64 stubdomain (to execute `SCHEDOP_shutdown(SHUTDOWN_suspend)` with controlled `rdx` and page contents).
  - Dom0 must invoke `libxl_domain_unpause` on the HVM qube (e.g., `qvm-unpause` after `qvm-pause`, or `qvm-start` if stubdomain control is achieved before guest unpause) or `libxl_domain_resume(..., 0, ...)`.
  - Unknown: Whether upstream libvirt's `libxlDomainPMWakeup` (called on host S3 wake via `qubesvm.py:2209` `pMWakeup()`) passes `suspend_cancel=1` or `0` could not be verified because full upstream libvirt source was not present in `/srv/qubes-lab/repos/` (only Qubes patches were present). Independently of `pMWakeup`, `qvm-unpause` and `qvm-start` are confirmed to call `libxl_domain_unpause` with `dmrs->suspend_cancel == 0`. Also not established: whether QEMU inside the Qubes Linux stubdomain has root/kernel-module or `/dev/xen` access sufficient to escalate from compromised stubdom QEMU userspace to stubdom kernel `SCHEDOP_shutdown`.

- **Decisive observation for a lab test:**
  Put an HVM qube's PV64 stubdomain into `SHUTDOWN_suspend` with `rdx` pointing to a stubdomain page whose `store_mfn` field is set to an out-of-bounds offset (for crash testing: an unmapped offset such as `0x100000000ULL`; for readback testing: an offset targeting a known mapped page adjacent to `p2m`), then run `qvm-pause` / `qvm-unpause` (or `libxl_domain_unpause`) on the HVM qube. Observe either `libvirtd` crashing with `SIGSEGV` inside `xc_domain_resume_any` (`xg_resume.c:209`) or the stubdomain resuming with `start_info->store_mfn` overwritten by the 64-bit word read out-of-bounds from `libvirtd`'s address space.

- **Duplicate search:**
  - `git log -L 660,715:tools/libs/light/libxl_dom_suspend.c` and `git log -L :xc_domain_resume_any:tools/libs/guest/xg_resume.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): not fixed; latest touching commits are `a53937a10e` (*libxl: Properly suspend stubdomains*) / `2982c33819` (*libxl: Add additional domain suspend/resume logs*) and `b24a0f3c5e` (*tools: Remove all DECLARE_* op macros in xc*).
  - `xsa-history.tsv`: lists only `XSA-368` for `libxl_dom_suspend.c` (soft reset state init/dispose), unrelated to `libxl__dm_resume` or `xg_resume.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **not found**. `XF44-0226` (the `r44` chunk for `libxl_dom_suspend.c`) reported 5 leads (`X44-0226-01..05`) and did not report this issue; `tools/libs/guest/xg_resume.c` was excluded from `xenwave` (`tools-selection.tsv:67,296`).

- **Comparison with `r44`:**
  **Present identically in `r44`** at `tools/libs/light/libxl_dom_suspend.c:662` (`libxl__dm_resume`, Qubes patch `0610-libxl-Properly-suspend-stubdomains.patch`) and `tools/libs/guest/xg_resume.c:200-213` (byte-identical to `r43`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:libxl__dm_resume -k 10` and `xenidx.py query --tree r43 "resume stubdomain or PV domain using suspend_cancel without checking state" -k 10`:
    - `libxl_domain.c:libxl__domain_unpause` (`646-669`) and `libxl_domain_unpause` (`698-710`): confirmed caller passing zeroed `dmrs->suspend_cancel == 0` into `libxl__dm_resume`.
    - `libxl_dom_suspend.c:libxl__domain_resume` (`780-808`) and `domain_resume_done` (`810-822`): passes caller-supplied `suspend_cancel`; under Qubes defaults `domid` is HVM or PVH (`XEN_DOMINF_hvm_guest` set), which takes `xc_domain_resume_hvm` in `xg_resume.c:159-160`, whereas HVM stubdomain `dm_domid` in `libxl__dm_resume` is PV64.
    - `libxl_dom_suspend.c:libxl__domain_resume_deprecated` (`569-590`): Remus/COLO only (unreachable under Qubes defaults).
    - `tools/libs/guest/xg_sr_restore_x86_pv.c:175,196`: PV restore path (not reached in Qubes; Qubes does not restore saved domain images).

- **Optional features / modes / Qubes defaults:**
  - `virt_mode=hvm`: Qubes default for any qube with assigned PCI devices (`sys-net`, `sys-usb`) per `qubes-core-admin/qubes/vm/qubesvm.py:261-263`; guest cannot change.
  - `linux-stubdom=True` (`device_model_stubdomain=true`, `device_model_version=LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN`, stubdomain type `LIBXL_DOMAIN_TYPE_PV`): Qubes default per `qubes-core-admin/templates/libvirt/xen.xml:195-200` and `tools/libs/light/libxl_dm.c:2314`; guest cannot change.
  - `libxlDomainPMWakeup` `suspend_cancel` argument: `unknown` (upstream libvirt source not in `/srv/qubes-lab/repos/`); `libxl_domain_unpause` (`qvm-unpause`, `qvm-start`) is confirmed `dmrs->suspend_cancel == 0`.

- **Ratings:**
  - `defect: high` — `libxl__dm_resume` violates `dmrs->suspend_cancel`'s API contract and calls slow `xc_domain_resume(..., 0)` on a PV64 stubdomain during unpause, directly reaching an unchecked 64-bit out-of-bounds read/writeback (`p2m[store_mfn]` / `p2m[console_mfn]`) in `xg_resume.c:209-213` inside dom0 `libvirtd`.
  - `trigger under Qubes defaults: medium` — HVM qubes with PV64 Linux stubdomains (`sys-net`, `sys-usb`) and `libxl_domain_unpause` (`qvm-unpause`, `qvm-start`) are standard Qubes defaults, requiring compromised stubdomain kernel execution plus a dom0 unpause/start (or slow resume) event.

---

## LEAD X43-0072-02 | tools/libs/light/libxl_dom_suspend.c:313 | `domain_suspend_common_wait_guest_evtchn` immediately re-arms and unmasks `guest_evtchn` inside `evtchn_fd_callback`'s unbounded loop under `CTX_LOCK`

- **Path from the attacker to the line:**
  1. Untrusted PVH/HVM qube, driver domain (`sys-net`/`sys-usb`), or PV64 stubdomain allocates an unbound event channel (`EVTCHNOP_alloc_unbound` to dom0) and writes its port number to its own writable XenStore node `/local/domain/<domid>/device/suspend/event-channel` (`rwperm` set in `tools/libs/light/libxl_create.c:920`).
  2. Dom0 initiates suspend (e.g., host S3 sleep `qubes/api/internal.py:371` -> `qubesvm.py:2173` `pMSuspendForDuration` -> `libxl_domain_suspend_only` at `tools/libs/light/libxl_domain.c:549` -> `libxl__domain_suspend_init` -> `libxl__domain_suspend` -> `domain_suspend_callback_common` at `tools/libs/light/libxl_dom_suspend.c:254-273`).
  3. `domain_suspend_callback_common` binds `dsps->guest_evtchn.callback = domain_suspend_common_wait_guest_evtchn` (`:264`), calls `libxl__ev_evtchn_wait` (`:265`), and registers a 60s timeout (`:268`).
  4. The untrusted guest/stubdomain repeatedly calls `EVTCHNOP_send` on its suspend event channel port without suspending.
  5. Dom0 `libvirtd`/`xl` event loop invokes `libxl_osevent_occurred_fd` (`tools/libs/light/libxl_event.c:1505`) -> `CTX_LOCK` (`:1509`) -> `fd_occurs` (`:1516`) -> `evtchn_fd_callback` (`libxl_event.c:893`) -> `for (;;)` loop (`libxl_event.c:904-941`) -> `evev->callback(egc, evev)` (`libxl_event.c:940`) -> `domain_suspend_common_wait_guest_evtchn` (`tools/libs/light/libxl_dom_suspend.c:304`).

- **What the attacker controls and what goes wrong:**
  The untrusted domain controls the timing and rate of `EVTCHNOP_send` notifications on `dsps->guest_evtchn.port` and whether it enters `SHUTDOWN_suspend`. In `domain_suspend_common_wait_guest_evtchn` (`tools/libs/light/libxl_dom_suspend.c:304-315`):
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
  `libxl__ev_evtchn_wait` (`tools/libs/light/libxl_event.c:997-1005`) immediately calls `xenevtchn_unmask(CTX->xce, evev->port)` and re-inserts `evev` into `CTX->evtchns_waiting`. Control then returns to `evtchn_fd_callback`'s unbounded `for (;;)` loop (`tools/libs/light/libxl_event.c:904-941`), which immediately re-polls `CTX->xce` via `libxl__fd_poll_recheck(egc, fd, POLLIN)` (`:910`) while still holding `CTX_LOCK`.
  Consequences:
  1. **Permanent `libvirtd`/`xl` event-loop hang and `CTX_LOCK` starvation (`shown`):** If the guest/stubdomain sends another `EVTCHNOP_send` as soon as dom0 unmasks the port at line `313` (without suspending), `suspend_common_wait_guest_check` returns `false`, `POLLIN` remains immediately true on the next `for (;;)` iteration, and `evtchn_fd_callback` never returns to the outer event loop. `CTX_LOCK` remains held indefinitely, blocking all other libvirt/libxl operations in dom0.
  2. **60-second suspend timeout permanently starved (`shown`):** `dsps->guest_timeout` (`libxl_dom_suspend.c:268`) can only fire via `libxl_osevent_occurred_timeout` (`libxl_event.c:1522`) after `libxl_osevent_occurred_fd` returns and releases `CTX_LOCK`; because `evtchn_fd_callback` never exits, the timeout never runs and host S3 suspend (`suspend_pre`) hangs indefinitely.
  3. **Unchecked `libxl__ev_evtchn_wait` error return (`shown`):** Line `313` discards the return value of `libxl__ev_evtchn_wait(gc, &dsps->guest_evtchn)`; if unmasking fails, the evtchn waiter silently stops being registered without logging or failing cleanly (falling back only to the 60s timeout).

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any PVH qube, HVM qube, driver domain (`sys-net`/`sys-usb`), or PV64 Linux stubdomain (all can write their own `/local/domain/<domid>/device/suspend/event-channel` and invoke `EVTCHNOP_alloc_unbound` + `EVTCHNOP_send`). XSM is off.
  - Trigger requires dom0 to initiate a domain suspend (e.g., laptop lid close / `qvm-suspend` / host S3 sleep calling `libxl_domain_suspend_only`).
  - Guest must have a vCPU scheduled on another pCPU (or fast enough wake) so `EVTCHNOP_send` re-queues `port` in `/dev/xen/evtchn` before `libxl__fd_poll_recheck` runs; on single-pCPU contention, whether the guest wins every poll cycle was not tested in a lab.

- **Decisive observation for a lab test:**
  Inside a test qube, bind an unbound event channel to dom0, publish it in `/local/domain/<domid>/device/suspend/event-channel`, and continuously call `EVTCHNOP_send` on that port without suspending when `qvm-suspend` is invoked from dom0. Observe `libvirtd` (or `xl`) spinning at 100% CPU inside `evtchn_fd_callback` -> `domain_suspend_common_wait_guest_evtchn`, failing to time out past 60 seconds, and blocking concurrent `virsh`/`qvm-ls` libxl calls waiting on `CTX_LOCK`.

- **Duplicate search:**
  - `git log -L 298,315:tools/libs/light/libxl_dom_suspend.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): not fixed (unchanged since `d5c693d9bb` / `f1fe54e5bf`).
  - `xsa-history.tsv`: only `XSA-368` listed for `libxl_dom_suspend.c` (unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): **present in `work/XF44-0226/FINDINGS.md` as `LEAD X44-0226-02`** (the `r44` chunk for the same file, lines 297-308 in `r44`); not yet published in `advisories/`.

- **Comparison with `r44`:**
  **Present identically in `r44`** at `tools/libs/light/libxl_dom_suspend.c:297-308` (re-arm call at line `306`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:domain_suspend_common_wait_guest_evtchn -k 10` and `xenidx.py query --tree r43 "event channel callback re-arms wait or unmask inside polling loop" -k 10`, plus `grep -rn libxl__ev_evtchn_wait`:
    - `libxl_dom_suspend.c:265` and `:313` are the **only** two callers of `libxl__ev_evtchn_wait` in all of `libxl`.
    - `libxl_event.c:libxl__ev_evtchn_wait` (`978-1011`) and `evtchn_fd_callback` (`893-942`): shared `libxl` event loop machinery enabling the unbounded drain loop.
    - `libxl_event.c:watchfd_callback` (`681-745`): analogous unbounded `for (;;)` loop over `xs_check_watch(CTX->xsh)` under `CTX_LOCK` (outside this chunk).

- **Optional features / modes / Qubes defaults:**
  - `device/suspend/event-channel` XenStore node: created with `rwperm` for every guest and stubdomain by default (`tools/libs/light/libxl_create.c:915-922`, `xend_suspend_evtchn_compat` defaults false); guest writes and controls it directly.
  - `libxl_domain_suspend_only`: called by default on `qvm-suspend` and host S3 sleep (`qubes-core-admin/qubes/api/internal.py:371` -> `qubesvm.py:2173` -> `qubes-core-libvirt/0013`).

- **Ratings:**
  - `defect: high` — Re-enabling and unmasking a guest-triggerable event channel inside an unbounded `for (;;)` handler under `CTX_LOCK` directly bypasses the 60s timeout and deadlocks the dom0 toolstack.
  - `trigger under Qubes defaults: high` — Any default PVH qube, HVM qube, driver domain, or stubdomain can write its own `device/suspend/event-channel` and spam `EVTCHNOP_send` during any host S3 suspend or `qvm-suspend`.

---

## LEAD X43-0072-03 | tools/libs/light/libxl_dom_suspend.c:356 | `domain_suspend_common_pvcontrol_suspending` overwrites `rc` with `0` on timeout cancel commit and reports suspend success while the domain stays running

- **Path from the attacker to the line:**
  1. Untrusted PVH/HVM qube, driver domain (`sys-net`/`sys-usb`), or PV64 stubdomain removes or writes `"-1"` to `/local/domain/<domid>/device/suspend/event-channel` (guest-writable `rwperm` per `libxl_create.c:920`) so `libxl__domain_suspend_init_inner` skips the event-channel path (`port < 0`), ensures `control/feature-suspend` is `"1"` (and for HVM keeps `HVM_PARAM_CALLBACK_IRQ != 0`, `HVM_PARAM_ACPI_S_STATE == 0`), and leaves `/local/domain/<domid>/control/shutdown` unchanged (`"suspend"`) when dom0 writes `"suspend"` to it.
  2. Dom0 initiates suspend (`qubes/api/internal.py:371` -> `qubesvm.py:2173` -> `libxl_domain_suspend_only` -> `domain_suspend_callback_common` at `tools/libs/light/libxl_dom_suspend.c:295` -> `libxl__domain_pvcontrol` setting `pvcontrol.timeout_ms = 60 * 1000` at `libxl_domain.c:824`).
  3. After 60 seconds without guest acknowledgement, `xswait_timeout_callback` (`tools/libs/light/libxl_aoutils.c:82-98`) invokes `domain_suspend_common_pvcontrol_suspending(egc, xswa, ERROR_TIMEDOUT, NULL)` (`tools/libs/light/libxl_dom_suspend.c:317`).

- **What the attacker controls and what goes wrong:**
  The untrusted domain forces the PV-control suspend path and refuses to acknowledge `/local/domain/<domid>/control/shutdown = "suspend"`. At timeout (`rc == ERROR_TIMEDOUT`), `domain_suspend_common_pvcontrol_suspending` (`tools/libs/light/libxl_dom_suspend.c:332-380`) overwrites `rc` with the transaction helper return codes and jumps to `err:` with `rc == 0`:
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
      }
      ...
   err:
      libxl__xs_transaction_abort(gc, &t);
      domain_suspend_common_done(egc, dsps, rc);
      return;
  ```
  `libxl__xs_transaction_commit` (`tools/libs/light/libxl_xshelp.c:259-274`) returns `0` on commit success. Line `357` enters `if (!rc)`, logs an error, and executes `goto err;` without setting `rc = ERROR_TIMEDOUT` (or `ERROR_GUEST_TIMEDOUT` / `ERROR_FAIL`), so line `379` invokes `domain_suspend_common_done(egc, dsps, 0)`.
  Consequences:
  1. **`libxl_domain_suspend_only` reports success (`0`) while guest or stubdomain remains running (`shown`):** `domain_suspend_empty_cb` (`tools/libs/light/libxl_domain.c:542-547`) completes the AO with `rc = 0`; `libxlDomainPMSuspendForDuration` (`qubes-core-libvirt/0013`) checks `if (ret < 0)` and returns success (`0`) to `qubesd`, which records the VM as suspended and proceeds with host S3 sleep while the guest or PCI driver domain (`sys-net`/`sys-usb`) never suspended.
  2. **Stubdomain suspend reports false success (`shown`):** When suspending a Linux stubdomain (`dm_dsps`), `domain_suspend_device_model_domain_callback` (`libxl_dom_suspend.c:147-154`) sees `rc == 0`, logs `"Successfully suspended stubdomain"`, and forwards `0` to the parent HVM suspend while the stubdomain keeps running.
  3. **`libxl__domain_save` receives `ok = 1` for a still-running guest (`shown`):** `domain_suspend_callback_common_done` (`libxl_dom_suspend.c:515-521`) passes `!rc` (`1`) to `libxl__xc_domain_saverestore_async_callback_done`, telling `libxc` the guest is suspended when it is still executing.

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any PVH qube, HVM qube, driver domain (`sys-net`/`sys-usb`), or PV64 stubdomain under Qubes OS defaults. XSM is off.
  - Guest/stubdomain simply deletes or writes `"-1"` to its writable `device/suspend/event-channel`, keeps `control/feature-suspend = "1"`, and ignores `control/shutdown = "suspend"`.
  - No unknowns in the code path; `qubes-core-admin/qubes/api/internal.py:371-382` and `qubes-core-libvirt/0013` confirm `libxl_domain_suspend_only` return `0` is treated as full suspend success.

- **Decisive observation for a lab test:**
  In a test qube (or stubdomain), remove `/local/domain/<domid>/device/suspend/event-channel`, ensure `control/feature-suspend` is `"1"`, and prevent the guest from clearing `control/shutdown` when `"suspend"` is written. Run `qvm-suspend <vm>` from dom0. After 60 seconds, observe the libxl log printing `"guest didn't acknowledge suspend, cancelling request"`, `qvm-suspend` exiting with status `0` (success), and `xl list` showing the qube still running (`-b----`/`r-----`, not `---s--`).

- **Duplicate search:**
  - `git log -L 335,365:tools/libs/light/libxl_dom_suspend.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): not fixed (present since `f1fe54e5bf` / `3271442ed1`).
  - `xsa-history.tsv`: only `XSA-368` listed for `libxl_dom_suspend.c` (unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): **present in `work/XF44-0226/FINDINGS.md` as `LEAD X44-0226-01`** (line 350 in `r44`); not yet published in `advisories/`.

- **Comparison with `r44`:**
  **Present identically in `r44`** at `tools/libs/light/libxl_dom_suspend.c:349-354`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:domain_suspend_common_pvcontrol_suspending -k 10` and `xenidx.py query --tree r43 "xenstore transaction commit overwrites error code rc with zero on timeout" -k 10`:
    - `libxl_domain.c:pvcontrol_cb` (`874-888`, for `poweroff`/`reboot`): does not run a cancel transaction on timeout and forwards `rc` directly to `libxl__ao_complete` — not affected.
    - `libxl_device.c:device_qemu_timeout` (`1156-1204`): breaks on `!rc` and proceeds to `device_hotplug`, not returning error `rc` — different pattern (note: passes `XBT_NULL` instead of `t` inside transaction, outside this chunk).
    - `libxl_xshelp.c:libxl__xs_transaction_commit` (`259-274`): returns `0` on commit, `+1` on `EAGAIN`, `< 0` on error (clean helper).

- **Optional features / modes / Qubes defaults:**
  - `device/suspend/event-channel` and `control/feature-suspend`: guest-writable by default (`libxl_create.c:920`, `libxl_domain.c:774`); guest controls both directly.
  - `qvm-suspend` / host S3 sleep: enabled by default in `qubes-core-admin/qubes/api/internal.py:371` (`qubesvm.py:2173`).

- **Ratings:**
  - `defect: high` — Unambiguous error-code clobber bug (`rc` overwritten with `0` by `libxl__xs_transaction_commit` right before `goto err;`), inverting a logged timeout failure into reported success.
  - `trigger under Qubes defaults: high` — Any default PVH/HVM qube, driver domain, or stubdomain can trigger this deterministically during `qvm-suspend` or host S3 sleep without special configuration.

---

## LEAD X43-0072-04 | tools/libs/light/libxl_dom_suspend.c:342 | Unbounded XenStore transaction `EAGAIN` retry loop on guest-writable `control/shutdown` under `CTX_LOCK` with monotonic `ao->gc` allocation

- **Path from the attacker to the line:**
  1. Untrusted PVH/HVM qube, driver domain, or PV64 stubdomain triggers the PV-control suspend timeout path exactly as in `X43-0072-03` (`libxl_domain_suspend_only` -> `domain_suspend_callback_common:295` -> `libxl__domain_pvcontrol` -> 60s expiry -> `xswait_timeout_callback` -> `domain_suspend_common_pvcontrol_suspending` at `tools/libs/light/libxl_dom_suspend.c:317` with `rc == ERROR_TIMEDOUT`).
  2. `libxl_osevent_occurred_timeout` (`tools/libs/light/libxl_event.c:1522-1538`) holds `CTX_LOCK` (`:1525`) while invoking `xswait_timeout_callback` -> `domain_suspend_common_pvcontrol_suspending`.
  3. While dom0 executes lines `342-363`, the guest/stubdomain continuously writes `"suspend"` to its own writable `/local/domain/<domid>/control/shutdown` node (owned by `domid` via `xs_set_permissions` at `tools/libs/light/libxl_domain.c:774,810`).

- **What the attacker controls and what goes wrong:**
  The untrusted domain can modify `xswa->path` (`/local/domain/<domid>/control/shutdown`) concurrently with dom0's transaction in `domain_suspend_common_pvcontrol_suspending` (`tools/libs/light/libxl_dom_suspend.c:342-363`):
  ```c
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
  ```
  Whenever the guest writes `"suspend"` to `control/shutdown` between dom0's `libxl__xs_read_checked` (`:346`) and `libxl__xs_transaction_commit` (`:356`), `xenstored` aborts the commit with `EAGAIN`, `libxl__xs_transaction_commit` returns `+1` (`libxl_xshelp.c:265-266`), and the `for (;;)` loop retries immediately with no iteration cap or backoff. Because the guest writes `"suspend"`, `domain_suspend_pvcontrol_acked(state)` remains `false` on the next iteration.
  Consequences:
  1. **Prolonged or indefinite `CTX_LOCK` blocking and `libvirtd`/`xl` stall (`shown`):** Each `EAGAIN` retry executes synchronously inside `libxl_osevent_occurred_timeout` while holding `CTX_LOCK`, starving all other libxl operations and timers in `libvirtd` for as long as the guest wins the XenStore transaction race.
  2. **Monotonic `ao->gc` heap growth (`shown`):** `gc` is `ao->gc` (`STATE_AO_GC(dsps->ao)` at line `321`). Every retry allocates a fresh copy of `state` (`"suspend"`) plus a tracking slot in `gc->alloc_ptrs` via `libxl__xs_read_checked(gc, t, xswa->path, &state)` (`:346`), which is never freed until the AO completes (or triggers `libxl__alloc_failed` / `abort()` on OOM).

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any PVH/HVM qube, driver domain, or PV64 stubdomain under Qubes OS defaults. XSM is off.
  - Requires dom0 to trigger `libxl_domain_suspend_only` (host S3 sleep / `qvm-suspend`).
  - Note: XenStore rate-limiting (WRL in `xenstored`) or scheduling jitter between dom0 and the guest may allow a dom0 transaction to occasionally succeed if dom0 completes start+read+write+commit between guest writes, so whether the stall is permanent vs. prolonged/repeated depends on guest-vs-dom0 XenStore scheduling in a live lab test (not measured here).

- **Decisive observation for a lab test:**
  Force PV-control suspend timeout on a test qube while a tight loop in the qube continuously writes `"suspend"` to `control/shutdown` around the 60s timeout mark. Observe repeated `EAGAIN` retries on `libxl__xs_transaction_commit` inside `domain_suspend_common_pvcontrol_suspending`, prolonged `CTX_LOCK` hold time in `libvirtd`, and growing `ao->gc` allocations proportional to retry count.

- **Duplicate search:**
  - `git log -L 335,365:tools/libs/light/libxl_dom_suspend.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): not fixed.
  - `xsa-history.tsv`: only `XSA-368` listed for `libxl_dom_suspend.c` (unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): **present in `work/XF44-0226/FINDINGS.md` as `LEAD X44-0226-03`** (line 335 in `r44`); not yet published in `advisories/`.

- **Comparison with `r44`:**
  **Present identically in `r44`** at `tools/libs/light/libxl_dom_suspend.c:335-356`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:domain_suspend_common_pvcontrol_suspending -k 10` and `xenidx.py query --tree r43 "infinite xenstore transaction retry loop EAGAIN on guest writable path" -k 10`:
    - `libxl_domain.c:libxl__domain_pvcontrol` (`790-820`): **same pattern** (`retry_transaction:` loops unboundedly on `EAGAIN` while reading guest-writable `control/feature-suspend` and writing `control/shutdown`, outside this chunk).
    - `libxl_xshelp.c:libxl__xs_writev_atonce` (`83-106`): generic unbounded `EAGAIN` retry helper (reachability depends on caller path ownership).
    - `libxl_device.c:device_qemu_timeout` (`1171-1195`): unbounded `for (;;)` loop around `libxl__xs_transaction_commit` (passes `XBT_NULL` to read/write inside transaction, outside this chunk).

- **Optional features / modes / Qubes defaults:**
  - `control/shutdown` XenStore permissions: set writable by `domid` in `tools/libs/light/libxl_domain.c:773-775,810` for every domain; guest cannot disable permissions but controls writes to the node.
  - `qvm-suspend` / host S3 sleep: enabled by default (`qubes-core-admin/qubes/api/internal.py:371`).

- **Ratings:**
  - `defect: medium` — Unbounded synchronous transaction retry loop under `CTX_LOCK` operating on a guest-writable path and allocating into long-lived `ao->gc`.
  - `trigger under Qubes defaults: medium` — Reachable by any default qube or stubdomain during `qvm-suspend` / host S3 sleep, subject to XenStore transaction race timing / `xenstored` WRL throttling.

---

## LEAD X43-0072-05 | tools/libs/light/libxl_dom_suspend.c:118 | `libxl__domain_suspend_dispose` omits `xc_suspend_evtchn_release`, leaking `guest_evtchn_lockfd` and bound `CTX->xce` event channel ports (incomplete XSA-368 fix)

- **Path from the attacker to the line:**
  1. Untrusted PVH/HVM qube, driver domain, or PV64 stubdomain populates `/local/domain/<domid>/device/suspend/event-channel` with a valid unbound event channel port (`EVTCHNOP_alloc_unbound` to dom0; Linux guests do this automatically on boot and resume).
  2. Dom0 invokes any of four paths that call `libxl__domain_suspend_init` (`tools/libs/light/libxl_dom_suspend.c:75`) -> `libxl__domain_suspend_init_inner` (`:22-69`), which calls `xc_suspend_evtchn_init_exclusive(CTX->xch, CTX->xce, domid, port, &dsps->guest_evtchn_lockfd)` (`:55`):
     - Path A: `libxl_domain_suspend_only` (`tools/libs/light/libxl_domain.c:567`, used by `qvm-suspend` and host S3 sleep) -> `domain_suspend_common_done` (`libxl_dom_suspend.c:500`) -> `libxl__domain_suspend_dispose` (`:118`).
     - Path B: `libxl__domain_suspend_init` error path (`libxl_dom_suspend.c:107-108`) when guest `init_inner` succeeded and the stubdomain forces `dm_dsps` `init_inner` to fail (e.g., stubdom writes `"0"` to its own `device/suspend/event-channel`) -> `libxl__domain_suspend_dispose(gc, dsps)`.
     - Path C: Guest-triggered `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` -> `do_domain_soft_reset` (`tools/libs/light/libxl_create.c:2379`) -> `soft_reset_dm_suspended` (`libxl_create.c:2400`) -> `libxl__domain_suspend_dispose`.
     - Path D: `libxl__domain_save` (`tools/libs/light/libxl_dom_save.c:408`) -> `domain_save_done` (`libxl_dom_save.c:464-466`), which calls `xc_suspend_evtchn_release` only for `dsps`, never for `dsps->dm_dsps`.

- **What the attacker controls and what goes wrong:**
  `libxl__domain_suspend_init_inner` (`tools/libs/light/libxl_dom_suspend.c:48-63`) acquires two OS/Xen resources per domain (for both `dsps` and `dm_dsps`): a bound interdomain event channel on `CTX->xce` (`dsps->guest_evtchn.port`) and an open file descriptor holding an exclusive `F_WRLCK` lock on `/run/xen/suspend-evtchn-<domid>.lock` (`dsps->guest_evtchn_lockfd`, opened in `tools/libs/guest/xg_suspend.c:58-93`). However, `libxl__domain_suspend_dispose` (`tools/libs/light/libxl_dom_suspend.c:118-134`, introduced by XSA-368 commit `dae3c3e8b2` and extended for `dm_dsps` by Qubes patch `0612`) only removes the libxl event waiter and never calls `xc_suspend_evtchn_release`:
  ```c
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
  `libxl__ev_evtchn_cancel` (`tools/libs/light/libxl_event.c:1013-1024`) only unlinks `evev` from `CTX->evtchns_waiting`; it does not call `xenevtchn_unbind` or close/unlink `guest_evtchn_lockfd`.
  Consequences:
  1. **Permanent FD and Xen event-channel leak in long-lived `libvirtd` (`shown`):** Every `libxl_domain_suspend_only` (host S3 sleep / `qvm-suspend`) for every qube and stubdomain with a suspend event channel leaks one open FD (`guest_evtchn_lockfd`), leaves `/run/xen/suspend-evtchn-<domid>.lock` permanently locked and unremoved, and leaks one bound dom0 event channel port in `CTX->xce`.
  2. **Cross-process suspend lockout (`shown`):** Because `libvirtd` retains the open `F_WRLCK` FD on `/run/xen/suspend-evtchn-<domid>.lock` indefinitely, any other dom0 tool (such as `xl`) attempting `xc_suspend_evtchn_init_exclusive` on that `domid` fails `fcntl(F_SETLK)` (`xg_suspend.c:70-72`) until `libvirtd` restarts.
  3. **Stubdomain-amplified leak on failed suspend (`shown`):** On Path B (`libxl__domain_suspend_init:108`), a compromised stubdomain writing `"0"` to its own `device/suspend/event-channel` forces `libxl_domain_suspend_only` to fail immediately while leaking the parent HVM guest's `guest_evtchn_lockfd` and bound `CTX->xce` port.
  4. **Incomplete XSA-368 fix on guest-driven soft reset (`shown`):** On Path C (`do_domain_soft_reset`, `libxl_create.c:2379-2400`), each guest-initiated soft reset leaks one lock FD and one bound `CTX->xce` port in the toolstack process (`libvirtd`/`xl`), eventually exhausting `RLIMIT_NOFILE` or Xen event channels (`inferred` for Qubes defaults since `<on_soft_reset>` handling in libvirt is not verified).

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any PVH/HVM qube, driver domain, or PV64 stubdomain publishing `/local/domain/<domid>/device/suspend/event-channel` (standard Linux PV/PVH/PVHVM kernel behavior). XSM is off.
  - Path A triggers automatically on every Qubes host S3 sleep / `qvm-suspend`; Path B triggers whenever a stubdomain invalidates its own `device/suspend/event-channel` before suspend.
  - Unknown: Whether libvirt under Qubes OS defaults (`qubes-core-admin/templates/libvirt/xen.xml:113-115` sets `<on_poweroff>`, `<on_reboot>`, `<on_crash>`, with no `<on_soft_reset>`) invokes `libxl_domain_soft_reset` on guest `SHUTDOWN_soft_reset` (Path C) could not be established without upstream libvirt source.

- **Decisive observation for a lab test:**
  Check `/proc/$(pidof libvirtd)/fd` and `/run/xen/suspend-evtchn-*.lock` before and after running `qvm-suspend` + `qvm-start` (or `virsh dompmsuspend` + `virsh dompmwakeup`) on a running qube with a valid `device/suspend/event-channel`. Observe a leaked open FD pointing to `/run/xen/suspend-evtchn-<domid>.lock` remaining in `libvirtd` after suspend completes and incrementing on each suspend/resume cycle, plus an un-released interdomain event channel bound to dom0.

- **Duplicate search:**
  - `git log -L 118,134:tools/libs/light/libxl_dom_suspend.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): not fixed (last modified by Qubes commit `a53937a10e`).
  - `xsa-history.tsv`: `XSA-368` (`dae3c3e8b2`) introduced `libxl__domain_suspend_dispose` without releasing `guest_evtchn` or `guest_evtchn_lockfd`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **present in `work/XF44-0226/FINDINGS.md` as `LEAD X44-0226-04`** (line 118 in `r44`); not yet published in `advisories/`.

- **Comparison with `r44`:**
  **Present identically in `r44`** at `tools/libs/light/libxl_dom_suspend.c:118-134`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:libxl__domain_suspend_dispose -k 10` and `xenidx.py query --tree r43 "dispose suspend state cancels event channel without unbinding or releasing lock fd" -k 10`, plus `grep -rn xc_suspend_evtchn_release`:
    - `tools/libs/light/libxl_dom_save.c:domain_save_done` (`462-466`): calls `xc_suspend_evtchn_release` for `dsps` only, missing `dsps->dm_dsps` (variant of this leak).
    - `tools/misc/xen-hptool.c:143,241`: properly calls `xc_suspend_evtchn_release`.
    - `tools/libs/light/libxl_dom_suspend.c:dm_resume_dispose` (`599-605`): does not allocate a suspend event channel or lock FD — clean.

- **Optional features / modes / Qubes defaults:**
  - `libxl_domain_suspend_only`: used by default for `qvm-suspend` and host S3 sleep (`qubes-core-admin/qubes/api/internal.py:371`, `qubesvm.py:2173`, `qubes-core-libvirt/0013`).
  - `device/suspend/event-channel`: guest-writable by default (`libxl_create.c:920`); Linux guests populate it automatically.
  - `on_soft_reset` in libvirt: `unknown` (omitted in `templates/libvirt/xen.xml:113-115`; upstream libvirt default handler not in local repos).

- **Ratings:**
  - `defect: high` — Resource leak on every `libxl_domain_suspend_only`, `do_domain_soft_reset`, and stubdom-init failure, directly leaving the XSA-368 fix in `libxl__domain_suspend_dispose` incomplete.
  - `trigger under Qubes defaults: high` — Triggers automatically on default Qubes OS host S3 sleep / `qvm-suspend` for any qube or stubdomain with a suspend event channel (and can be amplified by a stubdomain failing init or guest soft reset if enabled).

---

## LEAD X43-0072-06 | tools/libs/light/libxl_dom_suspend.c:48 | `libxl__domain_suspend_init_inner` fails hard on unvalidated guest `device/suspend/event-channel` (`atoi`) and synchronously drains shared `CTX->xce` via `xc_await_suspend`

- **Path from the attacker to the line:**
  1. Untrusted PVH/HVM qube, driver domain, or PV64 stubdomain writes an arbitrary string (invalid port such as `"0"`, `"abc"`, `"99999"`, or a valid unbound port) to its own writable XenStore node `/local/domain/<domid>/device/suspend/event-channel` (`rwperm` set in `tools/libs/light/libxl_create.c:920`).
  2. Dom0 initiates suspend on that domain (or on another domain concurrently in `libvirtd`, as happens during Qubes host S3 sleep in `qubes-core-admin/qubes/api/internal.py:371` which suspends all running VMs concurrently via `asyncio.create_task(vm.suspend())`).
  3. `libxl_domain_suspend_only` (`tools/libs/light/libxl_domain.c:567`) -> `libxl__domain_suspend_init` (`tools/libs/light/libxl_dom_suspend.c:81,101`) -> `libxl__domain_suspend_init_inner` (`:22-69`).

- **What the attacker controls and what goes wrong:**
  In `libxl__domain_suspend_init_inner` (`tools/libs/light/libxl_dom_suspend.c:48-63`):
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
  `xs_suspend_evtchn_port` (`tools/libs/store/xs.c:1399-1412`) reads guest-writable `/local/domain/<domid>/device/suspend/event-channel` and parses it with `port = atoi(portstr);` without syntax or range validation. `xc_suspend_evtchn_init_exclusive` (`tools/libs/guest/xg_suspend.c:189-202`) binds `port` on the `libxl_ctx`-shared non-blocking `CTX->xce` handle (`libxl_event.c:944-965`) and then calls `xc_await_suspend(CTX->xch, CTX->xce, suspend_evtchn)` (`xg_suspend.c:129-146`), which loops `rc = xenevtchn_pending(xce)` until `rc == suspend_evtchn` (or `rc < 0` on `EAGAIN`) and ignores `xc_await_suspend`'s return value.
  Consequences:
  1. **Cross-domain loss of pending suspend events on shared `CTX->xce` (`shown`):** During concurrent domain suspends on a shared `libxl_ctx` (such as `libvirtd` during Qubes `suspend_pre`, `qubes/api/internal.py:371`), `xc_await_suspend`'s `do { rc = xenevtchn_pending(CTX->xce); } while (rc != suspend_evtchn);` loop synchronously reads and **discards** any already-queued pending event-channel notifications belonging to other domains in `CTX->evtchns_waiting` without dispatching their callbacks or unmasking their ports, leaving those domains' suspend waits stuck until their 60s timeout.
  2. **Spurious early wakeup when `O_NONBLOCK` returns `EAGAIN` (`shown`):** Because `CTX->xce` is opened `O_NONBLOCK` (`libxl_event.c:961`), if the initial bind notification is not yet readable, `xc_await_suspend` returns `-1` (`EAGAIN`) and `xc_suspend_evtchn_init_exclusive` ignores the failure (`xg_suspend.c:199`), leaving the initial event unconsumed and the port un-unmasked.
  3. **Guest/stubdom-forced hard `ERROR_FAIL` abort of suspend init without PV-control fallback (`shown`):** Any guest or stubdomain writing `"0"`, `"99999"`, non-numeric text (`atoi` -> `0`), or a closed port into `device/suspend/event-channel` causes `xenevtchn_bind_interdomain` to fail and `libxl__domain_suspend_init_inner` to return `ERROR_FAIL` (aborting `libxl_domain_suspend_only` immediately instead of ignoring the untrusted evtchn node and falling back to PV control — and when triggered by a stubdomain at `libxl__domain_suspend_init:101,108`, also triggering the parent `dsps` FD/evtchn leak of `X43-0072-05`). Additionally, `atoi` on out-of-range decimal strings has undefined behavior in C.

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: Any PVH/HVM qube, driver domain, or PV64 stubdomain under Qubes OS defaults. XSM is off.
  - Cross-domain event loss requires concurrent domain suspension on the same `libxl_ctx` (which happens by default in Qubes host S3 sleep: `qubes/api/internal.py:371` launches `asyncio.create_task(vm.suspend())` for all running VMs concurrently into `libvirtd`'s shared `cfg->ctx`).
  - Hard-fail abort requires only a single qube or stubdomain writing an invalid string to its own `device/suspend/event-channel`.

- **Decisive observation for a lab test:**
  1. Write `"0"` or `"bad"` to `/local/domain/<domid>/device/suspend/event-channel` inside a test qube or stubdomain and run `qvm-suspend <vm>`; observe `libxl__domain_suspend_init_inner` logging `"Suspend event channel initialization failed"` and aborting immediately with `ERROR_FAIL` instead of falling back to PV control.
  2. Suspend two qubes concurrently through `libvirtd` while domain A's suspend event channel becomes pending just as domain B runs `libxl__domain_suspend_init_inner`; observe `xc_await_suspend` consuming domain A's pending port from `CTX->xce` without dispatching `domain_suspend_common_wait_guest_evtchn` for domain A.

- **Duplicate search:**
  - `git log -L 45,65:tools/libs/light/libxl_dom_suspend.c` in newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): not fixed (unchanged since `3271442ed1` / `a53937a10e`).
  - `xsa-history.tsv`: only `XSA-368` listed for `libxl_dom_suspend.c` (unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): **present in `work/XF44-0226/FINDINGS.md` as `LEAD X44-0226-05`** (line 48 in `r44`); not yet published in `advisories/`.

- **Comparison with `r44`:**
  **Present identically in `r44`** at `tools/libs/light/libxl_dom_suspend.c:48-63`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:libxl__domain_suspend_init_inner -k 10` and `xenidx.py query --tree r43 "read suspend event channel port from xenstore with atoi and bind interdomain" -k 10`:
    - `tools/misc/xen-hptool.c:113-125`: calls `xs_suspend_evtchn_port` + `xc_suspend_evtchn_init_exclusive`, but on a dedicated single-domain CLI `xce` handle (not shared `CTX->xce`, and `xen-hptool` is not used in Qubes).
    - `tools/libs/light/libxl_console.c:libxl__device_channel_from_xenstore` (`496-528`): reads dom0-private `libxl_path`, not guest-writable XenStore.

- **Optional features / modes / Qubes defaults:**
  - `device/suspend/event-channel`: guest-writable by default (`libxl_create.c:920`); guest controls contents directly.
  - Concurrent VM suspension in `libvirtd`: Qubes default on host S3 sleep (`qubes-core-admin/qubes/api/internal.py:371`).

- **Ratings:**
  - `defect: medium` — Synchronous drain of `CTX->xce` via `xc_await_suspend` breaks event multiplexing across concurrent domains on a shared `libxl_ctx`, and unvalidated `atoi` + hard failure lets untrusted XenStore data bypass PV-control fallback.
  - `trigger under Qubes defaults: high` — Hard-fail abort is trivially triggered by any default qube or stubdomain; concurrent `suspend_pre` triggers shared-`CTX->xce` multiplexing on every host S3 sleep with multiple running VMs.
