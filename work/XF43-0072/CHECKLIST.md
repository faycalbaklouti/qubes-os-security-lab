# Bug-Class Checklist — Chunk X43-0072 (`tools/libs/light/libxl_dom_suspend.c:1-830`, `r43`)

## Scope and Reachability Verification (`scope.tsv`)

- `scope.tsv` lists `tools/libs/light/libxl_dom_suspend.c` as class `G` with reachability note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.
- Verification against `r43` source:
  - Class `G` is accurate: HVM qubes, PVH qubes, driver domains (`sys-net`, `sys-usb` as HVM qubes), and PV64 Linux stubdomains all reach this file during suspend (`libxl_domain_suspend_only` via `qubesvm.py:suspend()` -> `pMSuspendForDuration`), unpause/start (`libxl_domain_unpause` via `qubesvm.py:start()`/`unpause()` -> `libvirt_domain.resume()`), resume (`libxl_domain_resume` via `qubesvm.py:resume()` -> `pMWakeup()`), and domain soft reset (`do_domain_soft_reset`).
  - Refinements to `scope.tsv`:
    1. Untrusted domains also reach this file via **event channels** (`EVTCHNOP_send` on the suspend port bound from `/local/domain/<id>/device/suspend/event-channel` -> `domain_suspend_common_wait_guest_evtchn`), **hypervisor shutdown state and PV64 vCPU/start_info memory** (`SCHEDOP_shutdown(SHUTDOWN_suspend)` -> `libxl__dm_resume:706` -> `domain_resume_raw:556` -> `xc_domain_resume_any`), and **HVM parameters** (`HVM_PARAM_CALLBACK_IRQ`, `HVM_PARAM_ACPI_S_STATE` in `domain_suspend_callback_common:250-251`).
    2. Under Qubes OS 4.3 defaults (HVM qubes with PV64 Linux stubdomains using `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN`), `device-model/<id>/state` is only accessed on the deprecated `QEMU_XEN_TRADITIONAL` branches (`lines 170-175, 530-541, 638-658, 722-741`), and QMP (`libxl__qmp_suspend_save`, `libxl__ev_qmp_send("cont")`) is only used when `dm_domid == 0` (dom0 QEMU, non-default) or on Remus/COLO deprecated helpers (`lines 525-551, 569-590`).
    3. Driver domains (`sys-net`, `sys-usb`) reach this file as HVM guests and via their PV64 stubdomains, not via XenStore backend directories.

## Per-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked `libxl__domain_suspend_init_inner:48-62`: `xs_suspend_evtchn_port(domid)` (`tools/libs/store/xs.c:1387-1413`) reads guest/stubdom-writable `/local/domain/<domid>/device/suspend/event-channel` (`rwperm` set in `libxl_create.c:920`) and parses it with `atoi(portstr)` with no syntax check, signed-overflow guard, or upper bound before passing `(evtchn_port_t)port` to `xc_suspend_evtchn_init_exclusive`.
- Checked `libxl__dm_resume:694-707` -> `domain_resume_raw:556` -> `xc_domain_resume(CTX->xch, dm_domid, 0)` -> `xc_domain_resume_any` (`tools/libs/guest/xg_resume.c:190-215`): when `dmrs->suspend_cancel == 0` (always true from `libxl__domain_unpause` and when `libxl_domain_resume` is called with `suspend_cancel=0`), the PV64 stubdomain's attacker-controlled `start_info->store_mfn` and `start_info->console.domU.mfn` (64-bit unsigned values) are used as unchecked indices into `((uint64_t *)p2m)[store_mfn]` and `((uint64_t *)p2m)[console_mfn]` with no comparison against `dinfo->p2m_size`.
- Checked `libxl__domain_suspend_init:90` and `libxl__dm_resume:621`: `uint32_t dm_domid = libxl_get_stubdom_id(CTX, domid)` converts `int` to `uint32_t`, but `/local/domain/<domid>/image/device-model-domid` inherits `roperm` (`libxl_create.c:893`), writable only by dom0.
- Checked `suspend_common_wait_guest_check:440-441` and `libxl__dm_resume:695-697`: bit shifts/masks operate on `uint32_t info.flags` returned by Xen `XEN_DOMCTL_getdomaininfo`.
- Checked timer durations (`60*1000` at lines `270`, `398`; `LIBXL_DEVICE_MODEL_START_TIMEOUT * 1000` at line `634`): compile-time constants, no overflow.
- Leads produced: `X43-0072-01`, `X43-0072-06`.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `tools/libs/light/libxl_dom_suspend.c:1-830`: this file runs in dom0 userspace (`libxenlight`), not in the Xen hypervisor where `array_index_nospec()`/`evaluate_nospec()` exist. No guest-controlled value indexes an array directly inside `libxl_dom_suspend.c`.
- Checked downstream callee `xc_domain_resume_any` (`xg_resume.c:204-211`) reached from `libxl__dm_resume:706`: `((uint64_t *)p2m)[store_mfn]` and `((uint64_t *)p2m)[console_mfn]` lack architectural bounds checks altogether (captured under class (a)).
- Leads produced: none (architectural OOB indexing tracked under `X43-0072-01`).

### (c) Double fetch / use after check without private copy / guest handle copies
- Checked all reads of guest/stubdom-writable data in `libxl_dom_suspend.c:1-830`:
  - `libxl__domain_suspend_init_inner:48`: `xs_suspend_evtchn_port(domid)` performs one `xs_read` into a private heap copy.
  - `domain_suspend_pvcontrol_acked:232-236` and `domain_suspend_common_pvcontrol_suspending:324-369`: reads guest-writable `/local/domain/<domid>/control/shutdown` first in `xswait_xswatch_callback` (`libxl_aoutils.c:75`) and re-reads inside a XenStore transaction `t` at timeout (`lines 343-356`) to handle late guest acks atomically; concurrent guest writes do not cause inconsistent state, but do force unbounded `EAGAIN` transaction retries (`X43-0072-04`).
  - `libxl__dm_resume:643-655` and `dm_resume_xswatch_cb:732-736`: reads `device-model/<domid>/state` on deprecated `QEMU_XEN_TRADITIONAL` only; `libxl__ev_xswatch_register` delivers an initial event avoiding missed transitions.
  - Downstream `xc_domain_resume_any` (`xg_resume.c:192-215`): maps stubdomain's `start_info` RW while the domain is shut down (`XEN_DOMINF_shutdown`, vCPUs halted), reads `store_mfn` and `console_mfn` once each without bounds checking (`X43-0072-01`).
- Hypervisor `copy_from_guest`/`copy_to_guest`/`guest_handle_okay` primitives do not apply to userspace `libxl`.
- Leads produced: none directly (related concurrency/bounds defects tracked under `X43-0072-01`, `X43-0072-04`).

### (d) Locking, RCU, teardown races, and use-after-free
- Checked `CTX_LOCK` usage across all entry points and callbacks in `libxl_dom_suspend.c:1-830`:
  - `domain_suspend_common_wait_guest_evtchn:304-315` runs inside `evtchn_fd_callback`'s unbounded `for (;;)` loop (`libxl_event.c:904-941`) while `libxl_osevent_occurred_fd` holds `CTX_LOCK` (`libxl_event.c:1509`); line `313` immediately re-arms and unmasks `dsps->guest_evtchn`, allowing a guest/stubdom spamming `EVTCHNOP_send` to keep `CTX_LOCK` held indefinitely and starve timers and all other libxl callers (`X43-0072-02`).
  - `domain_suspend_common_pvcontrol_suspending:342-363` runs an unbounded synchronous XenStore transaction `for (;;)` loop while holding `CTX_LOCK` inside `libxl_osevent_occurred_timeout` (`libxl_event.c:1525`), allowing a guest/stubdom spamming writes of `"suspend"` to `control/shutdown` to hold `CTX_LOCK` indefinitely (`X43-0072-04`).
- Checked file locking on `/run/xen/suspend-evtchn-<domid>.lock`: `libxl__domain_suspend_init_inner:55` acquires `F_WRLCK` into `dsps->guest_evtchn_lockfd`, and `libxl__domain_suspend_dispose:118-134` never unlocks/closes/unlinks it (`X43-0072-05`).
- Checked shared `CTX->xce` event ring synchronization: `libxl__domain_suspend_init_inner:55` calls `xc_suspend_evtchn_init_exclusive(CTX->xch, CTX->xce, ...)` -> `xc_await_suspend`, synchronously reading and discarding pending event-channel ports belonging to other domains registered in `CTX->evtchns_waiting` (`X43-0072-06`).
- Checked domain/stubdom teardown races and callback lifetimes:
  - `suspend_common_wait_guest_check:428-432` and `libxl__dm_resume:675-679` handle destroyed domains (`xc_domain_getinfo_single < 0`).
  - `suspend_common_wait_guest_timeout:466-467` checks `suspend_common_wait_guest_check` first and returns early if a callback already ran, preventing duplicate callbacks.
  - `domain_suspend_common_guest_suspended:482-484` cancels evtchn/watch/timeout before suspending the device model; `domain_suspend_common_done:500` calls `libxl__domain_suspend_dispose`; `dm_resume_done:772` calls `dm_resume_dispose` before `dm_resumed_callback`. All `dsps`/`dm_dsps`/`dmrs` objects live on `ao->gc` for the full AO lifetime. No UAF found.
- Leads produced: `X43-0072-02`, `X43-0072-04`, `X43-0072-05`, `X43-0072-06`.

### (e) Reference counts and resource leaks on normal and error paths
- Checked `libxl__domain_suspend_init_inner:54-62`, `libxl__domain_suspend_init:101-108`, and `libxl__domain_suspend_dispose:118-134`: `libxl__domain_suspend_dispose` calls `libxl__ev_evtchn_cancel` (which only unlinks the waiter from `CTX->evtchns_waiting`) and never calls `xc_suspend_evtchn_release`, leaking both `guest_evtchn_lockfd` and the bound interdomain event channel on `CTX->xce` for `dsps` and `dm_dsps` across `libxl_domain_suspend_only`, `do_domain_soft_reset`, `libxl__domain_suspend_init:108`, and `dm_dsps` in `libxl__domain_save` (`X43-0072-05`).
- Checked `ao->gc` allocations in callbacks: `domain_suspend_common_pvcontrol_suspending:321,346` uses `STATE_AO_GC(dsps->ao)` (`ao->gc`) and calls `libxl__xs_read_checked(gc, t, xswa->path, &state)` inside the unbounded `for (;;)` transaction retry loop, causing monotonic `ao->gc` memory growth under guest write contention (`X43-0072-04`). Verified `suspend_common_wait_guest_check` and `domain_suspend_common_wait_guest_evtchn` do not allocate on `ao->gc`, and `suspend_common_wait_guest_watch`, `domain_suspend_common_done`, `dm_resume_xswatch_cb`, `dm_resume_done`, and `domain_resume_done` use `EGC_GC`.
- Checked XenStore transaction cleanup in `domain_suspend_common_pvcontrol_suspending:342-380`: `t` starts at `0`, is cleared to `0` by `libxl__xs_transaction_commit` on every outcome, and is aborted at lines `372` and `378` on both break and error exits.
- Checked `dm_resume_init`/`dm_resume_dispose` (`lines 592-605, 772`): all three handles (`qmp`, `time`, `watch`) are disposed on all exit paths of `libxl__dm_resume`.
- Leads produced: `X43-0072-04`, `X43-0072-05`.

### (f) Error paths leaving state half-updated or misreporting status
- Checked `domain_suspend_common_pvcontrol_suspending:332-380`: on `rc == ERROR_TIMEDOUT`, lines `343-356` overwrite `rc` with the XenStore transaction start/read/write/commit results; when commit succeeds (`rc == 0`), line `360` executes `goto err;` without restoring `rc = ERROR_TIMEDOUT` (or `ERROR_FAIL`), so line `379` invokes `domain_suspend_common_done(egc, dsps, 0)` and reports suspend success while the guest or stubdomain never suspended (`X43-0072-03`).
- Checked `libxl__domain_suspend_init_inner:58-62`: if the guest/stubdom writes an invalid port to `device/suspend/event-channel`, `xc_suspend_evtchn_init_exclusive` fails and `libxl__domain_suspend_init_inner` returns `ERROR_FAIL` instead of ignoring the guest-supplied evtchn and falling back to PV control (`X43-0072-06`).
- Checked `libxl__domain_suspend_init:107-108`: calls `libxl__domain_suspend_dispose(gc, dsps)` when stubdom init fails, which fails to release `dsps`'s already-bound evtchn and lock FD (`X43-0072-05`).
- Checked `domain_suspend_common_wait_guest_evtchn:313`: return value of `libxl__ev_evtchn_wait(gc, &dsps->guest_evtchn)` is unchecked (secondary note in `X43-0072-02`).
- Checked `libxl__domain_suspend_device_model:172-173` and `libxl__domain_resume_device_model_deprecated:536-538`: ignore return values of `libxl__qemu_traditional_cmd` and `libxl__wait_for_device_model_deprecated` (only on deprecated `QEMU_XEN_TRADITIONAL`, unused in Qubes OS 4.3 and removed in `r44`).
- Checked `libxl__dm_resume:675-692`: raw `-1` (`ERROR_NONSPECIFIC`) from `xc_domain_getinfo_single`/`xc_domain_unpause` is passed directly as `rc` (still negative); unpausing before checking `XEN_DOMINF_shutdown` reason at line `698` is benign because a shut-down domain cannot execute vCPUs.
- Checked `domain_resume_raw:556-564`: `xs_resume_domain` failure after `xc_domain_resume` leaves Xen domain resumed while returning `ERROR_FAIL` (only reachable on dom0 xenstored failure, not guest-controlled).
- Leads produced: `X43-0072-03`, `X43-0072-05`, `X43-0072-06` (and unchecked wait return noted in `X43-0072-02`).

### (g) Hypercall continuations, preemption, and unbounded work
- Checked all loops and event callbacks in `tools/libs/light/libxl_dom_suspend.c:1-830` (userspace `libxl` has no hypercall continuations, so checked synchronous loops and event-loop re-arming):
  - `libxl__domain_suspend_dispose:121-133`: `for (;;)` runs at most 2 iterations (`dsps` -> `dm_dsps`, asserted `dm_dsps->dm_dsps == NULL`). Bounded.
  - `domain_suspend_common_wait_guest_evtchn:304-315`: re-arms `dsps->guest_evtchn` inside `evtchn_fd_callback`'s unbounded `for (;;)` loop (`libxl_event.c:904`), allowing unbounded work without yielding to the event loop or firing the 60s timeout (`X43-0072-02`).
  - `domain_suspend_common_pvcontrol_suspending:342-363`: unbounded synchronous `for (;;)` XenStore transaction retry loop on `EAGAIN` against guest-writable `control/shutdown` (`X43-0072-04`).
- Leads produced: `X43-0072-02`, `X43-0072-04`.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked every `assert()` in `libxl_dom_suspend.c` (active in release builds since `libxl` is built without `-DNDEBUG`):
  - `libxl__domain_suspend_dispose:129-132`: pointer linkage invariants guaranteed by `libxl__domain_suspend_init:38,111-112`.
  - `domain_suspend_device_model_domain_callback:144-146`: pointer linkage invariants guaranteed by `libxl__domain_suspend_init:110-112`.
  - `libxl__domain_suspend_device_model:178-179`: `dm_dsps->type` checked at `libxl__domain_suspend_init:99-100`.
  - `domain_suspend_common_pvcontrol_suspending:369`: `domain_suspend_pvcontrol_acked(state)` guaranteed by lines `324`, `349`, and `366`.
  - `domain_suspend_common_done:499`: `!libxl__xswait_inuse(&dsps->pvcontrol)` verified across all 7 callers (`lines 301, 379, 404, 456, 474, 487, 491`).
- No `assert()` is guest-triggerable; however, `libxl__dm_resume:706` -> `xc_domain_resume_any` provides a direct `SIGSEGV` crash path in dom0 `libvirtd` (`X43-0072-01`).
- Leads produced: `X43-0072-01` (process crash via OOB dereference; no triggerable `assert()`).

### (i) Uninitialised data or unintended dom0 memory copied to a guest
- Checked all outbound writes from `libxl_dom_suspend.c:1-830`: XenStore writes send fixed string literals (`""`, `"suspend"`, `"save"`, `"continue"`).
- Checked downstream foreign memory writes from `libxl__dm_resume:706` -> `domain_resume_raw:556` -> `xc_domain_resume_any` (`xg_resume.c:200-213`): reads two attacker-indexed out-of-bounds 64-bit words from dom0 `libvirtd`'s virtual address space (`((uint64_t *)p2m)[store_mfn]` and `((uint64_t *)p2m)[console_mfn]`) and writes both directly into the PV64 stubdomain's `start_info` page before resuming the stubdomain (`X43-0072-01`).
- Leads produced: `X43-0072-01`.

### (j) 32-bit compat translation; PV / HVM / PVH path differences; other vCPUs
- Checked PV vs HVM vs PVH differences across suspend and resume:
  - `libxl__dm_resume:694-707` invokes `domain_resume_raw(gc, dm_domid, dmrs->suspend_cancel)` on the **PV64** Linux stubdomain (`!(info.flags & XEN_DOMINF_hvm_guest)`), whereas HVM and PVH user qubes take `xc_domain_resume_hvm()` in `xg_resume.c:159-160`. When `dmrs->suspend_cancel == 0` (always true from `libxl__domain_unpause`!), only the PV64 stubdomain reaches `xc_domain_resume_any`'s unchecked `p2m` indexing (`xg_resume.c:209-213`) and secondary-vCPU reset loop (`xg_resume.c:219-224`) (`X43-0072-01`).
  - `domain_suspend_callback_common:249-288`: checked PV (skips `xc_hvm_param_get`), PVH (queries HVM params, skips HVM-only `xc_domain_shutdown` at line `276`, uses evtchn or `pvcontrol`), and HVM (uses evtchn, direct `xc_domain_shutdown` when `!hvm_pvdrv || hvm_s_state`, or `pvcontrol`, then suspends stubdom/DM in `domain_suspend_common_guest_suspended:486`).
  - `libxl__domain_suspend_init:99-100`: restricts stubdomains to PV or PVH.
  - `libxl__domain_resume:797`: skips `libxl__dm_resume` for PV/PVH and invokes it only for HVM.
- Leads produced: `X43-0072-01`.

### (k) XSM checks for stub domains and driver domains
- `tools/libs/light/libxl_dom_suspend.c` runs in dom0 (`libvirtd`/`xl`), which holds full toolstack privileges; XSM hooks reside in the Xen hypervisor, not in `libxl`.
- Checked all privileged `xc_*`/`xs_*` operations triggered on behalf of guests, driver domains, or stubdomains (`xc_suspend_evtchn_init_exclusive`, `xc_domain_shutdown`, `xc_domain_unpause`, `xc_domain_resume`, `xs_resume_domain`): target `domid` and `dm_domid` come from dom0 arguments and dom0-owned `roperm` `/local/domain/<domid>/image/device-model-domid`, so no attacker can redirect privileged operations to an unrelated domain.
- Leads produced: none.

### (l) Chunk XSA history (`XSA-368`)
- `xsa-history.tsv` lists `XSA-368` (`b0d7739f10dc(+2)`; upstream commit `dae3c3e8b2` *"libxl: Fix domain soft reset state handling"*) touching `libxl_create.c`, `libxl_dom_suspend.c`, and `libxl_internal.h`.
- Checked the XSA-368 fix site in `libxl__domain_suspend_dispose:118-134` and its caller `soft_reset_dm_suspended` (`libxl_create.c:2400`): XSA-368 added `libxl__domain_suspend_init()` and `libxl__domain_suspend_dispose()` to fix an `abort()` on uninitialized `dsps.qmp` and undisposed `qmp` state during guest-initiated `SHUTDOWN_soft_reset`, but `libxl__domain_suspend_dispose()` **only** cancels the `guest_evtchn` waiter and never calls `xc_suspend_evtchn_release()`. Qubes patch 612 later added the `dm_dsps` loop in `libxl__domain_suspend_dispose()` without adding `xc_suspend_evtchn_release()` either. Consequently, the XSA-368 fix is incomplete and leaves the lock-FD and bound-evtchn leak on every `do_domain_soft_reset`, `libxl_domain_suspend_only`, stubdom init error, and `dm_dsps` save (`X43-0072-05`).
- Leads produced: `X43-0072-05`.
