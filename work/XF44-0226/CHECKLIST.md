# Bug-Class Checklist — Chunk X44-0226 (`tools/libs/light/libxl_dom_suspend.c:1-765`, r44)

Scope context: `tools/libs/light/libxl_dom_suspend.c` is dom0 userspace `libxl` code (29 functions, all built in r44; Qubes patches 0609-0612 applied; XSA-368 in history).

## `scope.tsv` reachability note check

`scope.tsv` assigns class `G` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.

Checking that note against r44 `tools/libs/light/libxl_dom_suspend.c`:
- Class `G` matches the code: untrusted PVH/HVM guests and Linux stubdomains reach this file via their own writable `/local/domain/<id>/device/suspend/event-channel`, `/local/domain/<id>/control/shutdown`, and `/local/domain/<id>/control/feature-suspend` XenStore nodes, via `EVTCHNOP_send` on their suspend interdomain event channel, via HVM params (`HVM_PARAM_CALLBACK_IRQ`, `HVM_PARAM_ACPI_S_STATE`), and via `SCHEDOP_shutdown`.
- Three details in `scope.tsv`'s reachability note are outdated or inaccurate for r44:
  1. `device-model/<id>/` is no longer read in r44: `qemu-traditional` support and its `DEVICE_MODEL_XS_PATH(..., "/state")` reads/watches were removed in upstream commit `19ab8356ab` (only unused `dmrs->watch` init/dispose remains at lines 575 and 583).
  2. Driver-domain backend XenStore nodes (`backend/*`) are not read anywhere in `libxl_dom_suspend.c`; driver domains (`sys-net`, `sys-usb`) reach this file only as ordinary guests via their own `/local/domain/<id>/` nodes and suspend event channel.
  3. Stubdomain QMP replies are not read under Qubes OS defaults: Qubes patch `0610` (`libxl_dom_suspend.c:170-182, 618-665`) suspends and resumes Linux stubdomains (`dm_domid != 0`) as Xen domains (`domain_suspend_callback_common(egc, dm_dsps)` and `domain_resume_raw`), bypassing QMP. QMP (`libxl__qmp_suspend_save`, `libxl__ev_qmp_send("cont")`) runs only when `dm_domid == 0` (dom0 QEMU), and `dm_resume_qmp_done` (lines 678-685) ignores `response`.

## Per-class review

### a. Sizes, counts, and indices from a guest
- Checked `libxl__domain_suspend_init_inner:48` calling `xs_suspend_evtchn_port(domid)` (`tools/libs/store/xs.c:1447-1473`), which reads guest/stubdomain-writable `/local/domain/<domid>/device/suspend/event-channel` (`rwperm` in `libxl_create.c:898`) and parses it with `atoi(portstr)`. Non-numeric strings parse as `0` (`>= 0`), overflow has undefined behavior, negative strings bypass evtchn setup, and invalid non-negative integers enter `port >= 0` and abort suspend initialization in `xc_suspend_evtchn_init_exclusive` instead of falling back.
- Checked `libxl_get_stubdom_id(CTX, domid)` at lines 90 and 598 (`libxl_utils.c:197-212`): returns `int` assigned to `uint32_t dm_domid`, reading `/local/domain/<domid>/image/device-model-domid`, which inherits `roperm` (`libxl_create.c:871`, dom0-writable only).
- Checked `shutdown_reason` bitfield shifts/masks at lines 433-434 (`suspend_common_wait_guest_check`) and 651-653 (`libxl__dm_resume`): `(info.flags >> XEN_DOMINF_shutdownshift) & XEN_DOMINF_shutdownmask` on hypervisor-returned `xc_domaininfo_t.flags`.
- Checked `libxl__dm_resume:631-644`: `xc_domain_getinfo_single` and `xc_domain_unpause` return `-1` on failure and assign directly into `int rc` without translating to `ERROR_FAIL` (propagates `ERROR_NONSPECIFIC` = `-1`).
- Checked format specifiers at lines 149, 152, 655 (`%d` for `uint32_t dm_domid`; Xen domids are `< 0x7ff0`) and constant timeout multiplications `60*1000` (lines 263, 391) and `LIBXL_DEVICE_MODEL_START_TIMEOUT * 1000` (line 611). No guest-controlled allocation sizes or buffer indices exist in this file.
- Leads produced: `X44-0226-05`.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all 29 functions (lines 1-765). As dom0 userspace `libxl` code, this file performs no guest-indexed array lookups.
- Leads produced: none.

### c. Guest memory read twice (double fetch) or unchecked guest handle copies
- Checked all untrusted input ingestion sites across lines 1-765 (userspace `libxl` uses XenStore RPCs and domctl/hvmop hypercalls rather than `copy_from_guest`/`copy_to_guest` handles):
  - `libxl__domain_suspend_init_inner:48` reads `/local/domain/<domid>/device/suspend/event-channel` once via `xs_suspend_evtchn_port` into local `int port`.
  - `domain_suspend_callback_common:243-244` copies `HVM_PARAM_CALLBACK_IRQ` and `HVM_PARAM_ACPI_S_STATE` into local `uint64_t` values.
  - `domain_suspend_pvcontrol_acked:225-229` and `domain_suspend_common_pvcontrol_suspending:317, 339` inspect NUL-terminated XenStore strings from `/local/domain/<domid>/control/shutdown`. Lines 335-356 use a XenStore transaction to avoid a read/write race on timeout cancellation, but clobber `rc` (`X44-0226-01`) and loop unboundedly on concurrent guest-induced `EAGAIN` (`X44-0226-03`).
  - `suspend_common_wait_guest_check:421` and `libxl__dm_resume:631` copy `xc_domaininfo_t` by value via `xc_domain_getinfo_single`.
- Leads produced: `X44-0226-01`, `X44-0226-03`.

### d. Locking, event-loop re-entrancy, teardown races, and use-after-free
- Checked `CTX_LOCK` discipline across all callbacks registered in `libxl_dom_suspend.c`:
  - `domain_suspend_common_wait_guest_evtchn:297-308` runs inside `evtchn_fd_callback`'s unbounded `for (;;)` loop (`libxl_event.c:904-941`) under `CTX_LOCK` (`libxl_event.c:1481, 1509, 1894`). Line 306 unconditionally calls `libxl__ev_evtchn_wait(gc, &dsps->guest_evtchn)`, which calls `xenevtchn_unmask(CTX->xce, evev->port)` (`libxl_event.c:997`) and re-inserts `evev` onto `CTX->evtchns_waiting` before calling `suspend_common_wait_guest_check`. Repeated `EVTCHNOP_send` from a guest/stubdomain keeps `POLLIN` asserted, trapping `evtchn_fd_callback` indefinitely under `CTX_LOCK` so timers never fire.
  - `domain_suspend_common_pvcontrol_suspending:317-321` leaves the XenStore watch armed when `control/shutdown` remains `"suspend"` while `watchfd_callback` (`libxl_event.c:689-756`) drains `xs_check_watch` in an unbounded `for (;;)` loop under `CTX_LOCK`; on timeout, lines 335-356 also loop synchronously in `for (;;)` under `CTX_LOCK` on `EAGAIN`.
  - `libxl__domain_suspend_init_inner:55` calls `xc_suspend_evtchn_init_exclusive` -> `xc_await_suspend` (`xg_suspend.c:129-146`), which reads from the shared `CTX->xce` fd synchronously and discards pending events for other ports (other concurrently suspending domains in `libvirtd`).
- Checked file locking: `xc_suspend_evtchn_init_exclusive` acquires an `fcntl(F_SETLK, F_WRLCK)` lock on `/var/run/xen/suspend-evtchn-<domid>.lock` (`xg_suspend.c:58-94`) for `dsps` (line 55) and `dm_dsps` (line 101), which is never unlocked by `libxl__domain_suspend_dispose` or `libxl__domain_suspend_init:108`.
- Checked teardown/UAF races:
  - `suspend_common_wait_guest_timeout:459-460` returns early when `suspend_common_wait_guest_check` returns `true`, avoiding double completion.
  - `domain_suspend_common_guest_suspended:475-477` cancels/deregisters `guest_evtchn`, `guest_watch`, and `guest_timeout` before invoking `libxl__domain_suspend_device_model` or `domain_suspend_common_done`.
  - `dm_dsps` is allocated on `ao->gc` (`GCNEW(dm_dsps)` at line 94) and remains valid until the parent AO completes.
  - `dm_resume_done:707` calls `dm_resume_dispose` before `dmrs->dm_resumed_callback`, preventing concurrent `dm_resume_qmp_done`/`dm_resume_timeout` re-entry.
- Leads produced: `X44-0226-02`, `X44-0226-03`, `X44-0226-04`, `X44-0226-05`.

### e. Reference counts and resource leaks on normal and error paths
- Checked `guest_evtchn.port` (dom0 Xen event channel bound on `CTX->xce`) and `guest_evtchn_lockfd` (open FD holding `F_WRLCK` on `/var/run/xen/suspend-evtchn-<domid>.lock`) across `libxl__domain_suspend_init_inner:54-63`, `libxl__domain_suspend_init:81-114`, `libxl__domain_suspend_dispose:118-134`, and all callers (`libxl_domain.c:551-577`, `libxl_create.c:2357-2393`, `libxl_dom_save.c:268-327`):
  - `libxl__domain_suspend_dispose` calls `libxl__ev_evtchn_cancel` only and never calls `xc_suspend_evtchn_release` for `dsps` or `dsps->dm_dsps`.
  - `libxl__domain_suspend_init:107-108` calls `libxl__domain_suspend_dispose(gc, dsps)` when `dm_dsps` initialization fails, leaving `dsps->guest_evtchn.port` bound and `dsps->guest_evtchn_lockfd` open/locked.
  - `libxl_domain_suspend_only` and `do_domain_soft_reset` never call `xc_suspend_evtchn_release` for `dsps` or `dm_dsps`.
  - `domain_save_done` (`libxl_dom_save.c:324-326`) calls `xc_suspend_evtchn_release` for `dsps` only, leaving `dsps->dm_dsps` leaked.
- Checked `libxl__domain_suspend_init_inner:54-62`: on internal failure of `xc_suspend_evtchn_init_exclusive`, `xc_suspend_evtchn_init_sane` (`xg_suspend.c:184`) calls `xc_suspend_evtchn_release` before returning `-1`.
- Checked `xs_suspend_evtchn_port` (`xs.c:1455-1472`) and `dm_resume_dispose` (lines 578-584): handles and memory freed on all paths.
- Leads produced: `X44-0226-04`.

### f. Error paths that leave state half-updated
- Checked `domain_suspend_common_pvcontrol_suspending:325-373`: on `rc == ERROR_TIMEDOUT`, lines 336-349 overwrite `rc` with `0` from `libxl__xs_transaction_*`; on commit success (`!rc` at line 350), line 353 jumps to `err:` with `rc == 0`, calling `domain_suspend_common_done(egc, dsps, 0)` and reporting suspend success while the guest or stubdomain is still running.
- Checked `libxl__domain_suspend_init:101-108`: failure of `dm_dsps` initialization leaves parent `dsps` evtchn/lockfd bound and locked.
- Checked `libxl__domain_suspend_init_inner:58-62`: invalid guest-written `device/suspend/event-channel` aborts suspend initialization with `ERROR_FAIL` instead of falling back to PV control or HVM shutdown.
- Checked `domain_suspend_common_wait_guest_evtchn:306`: ignores non-zero error return from `libxl__ev_evtchn_wait`.
- Checked `domain_suspend_callback_common:243-244`: ignores return values of `xc_hvm_param_get` (locals initialized to `0`).
- Checked `libxl__dm_resume:637-663`: unpauses a paused stubdomain at line 638 before checking `shutdown_reason == SHUTDOWN_suspend` at line 654 (if both flags were set with a non-suspend reason, the stubdomain remains shut down).
- Checked `domain_resume_raw:535-543`: if `xc_domain_resume` succeeds and `xs_resume_domain` fails, domain resumes in Xen without XenStore resume notification (dom0/xenstored failure path).
- Leads produced: `X44-0226-01`, `X44-0226-02`, `X44-0226-04`, `X44-0226-05`.

### g. Hypercall continuations, preemption, and unbounded work
- No hypercall continuations (dom0 userspace `libxl`).
- Checked all explicit loops and callback-driven loops:
  - `libxl__domain_suspend_dispose:121-133`: `for (;;)` executes at most 2 iterations (`dsps` then `dm_dsps`, enforced by `assert(dsps->dm_dsps == NULL)` at line 132).
  - `domain_suspend_common_wait_guest_evtchn:306` re-unmasks `dsps->guest_evtchn` inside `evtchn_fd_callback`'s unbounded `for (;;)` loop (`libxl_event.c:904-941`), enabling unbounded guest-driven CPU spin without yielding to timers.
  - `domain_suspend_common_pvcontrol_suspending:335-356`: unbounded `for (;;)` XenStore transaction retry loop on `EAGAIN` against guest-writable `control/shutdown`, plus `watchfd_callback`'s unbounded drain loop (`libxl_event.c:689-756`) when lines 317-321 keep watching `control/shutdown`.
  - `libxl__domain_suspend_init_inner:55` -> `xc_await_suspend` (`xg_suspend.c:133-139`): loops over `xenevtchn_pending` on shared `CTX->xce`.
- Leads produced: `X44-0226-02`, `X44-0226-03`, `X44-0226-05`.

### h. `ASSERT()` / `assert()`, `BUG()`, `domain_crash()`, or `panic()` paths reachable by a guest
- Checked all 9 `assert()` statements in `libxl_dom_suspend.c`:
  - Lines 129, 130, 132 (`libxl__domain_suspend_dispose`) and 144, 145, 146 (`domain_suspend_device_model_domain_callback`): check internal `dsps`/`dm_dsps`/`parent_dsps` links populated exclusively in `libxl__domain_suspend_init:38, 111-112`.
  - Lines 171-172 (`libxl__domain_suspend_device_model`): checks `dm_dsps->type` is PV or PVH, already gated by `libxl__domain_suspend_init:99-100`.
  - Line 362 (`domain_suspend_common_pvcontrol_suspending`): `assert(domain_suspend_pvcontrol_acked(state))` is reached only if `rc == 0` passed line 317 (`acked == true`) or `rc == ERROR_TIMEDOUT` broke out at line 342 (`acked == true`); all other `rc != 0` exit via line 359.
  - Line 492 (`domain_suspend_common_done`): `assert(!libxl__xswait_inuse(&dsps->pvcontrol))` holds on all 7 call sites (`294`, `372`, `397`, `449`, `467`, `480`, `484`).
- Checked callee `assert(!*t)` in `libxl__xs_transaction_start` (`libxl_xshelp.c:250`) from line 336: `libxl__xs_transaction_commit` clears `*t = 0` (`libxl_xshelp.c:264`) before returning `+1`.
- Leads produced: none.

### i. Uninitialized data copied to a guest
- Checked all data written toward guests/stubdomains: only literal strings `"suspend"` (`libxl_domain.c:806`) and `""` (`libxl_dom_suspend.c:346`) are written to `control/shutdown`. No structs or uninitialized memory are exposed to guests.
- Leads produced: none.

### j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- No 32-bit compat translation in userspace `libxl_dom_suspend.c`.
- Checked PV, PVH, and HVM paths in `libxl__domain_suspend_init:84-106`, `domain_suspend_callback_common:242-291`, `domain_suspend_common_guest_suspended:479-484`, `libxl__dm_resume:614-670`, and `libxl__domain_resume:721-739`:
  - PVH (`LIBXL_DOMAIN_TYPE_PVH`) queries `HVM_PARAM_CALLBACK_IRQ` and `HVM_PARAM_ACPI_S_STATE` (line 242), skips HVM-only forced `xc_domain_shutdown` (line 269), uses evtchn (line 247) or PV control (line 288), and skips DM suspend/resume (lines 84, 479, 732).
  - HVM (`LIBXL_DOMAIN_TYPE_HVM`) with Linux stubdomain (`dm_domid != 0`) creates a nested PV/PVH `dm_dsps` (lines 91-114), suspends the HVM guest then the stubdomain via `domain_suspend_callback_common(egc, dm_dsps)` (line 176), and resumes the stubdomain in `libxl__dm_resume:629-664` before the HVM guest in `domain_resume_done:754`.
  - Both PVH guests and HVM guests (as well as HVM PV64 Linux stubdomains) reach leads `X44-0226-01` through `X44-0226-05`.
- Leads produced: `X44-0226-01`, `X44-0226-02`, `X44-0226-03`, `X44-0226-04`, `X44-0226-05`.

### k. XSM checks for stub domains or driver domains
- Checked all hypercalls in `libxl_dom_suspend.c` (`xc_hvm_param_get`, `xc_domain_shutdown`, `xc_domain_getinfo_single`, `xc_domain_resume`, `xc_domain_unpause`, `xc_suspend_evtchn_init_exclusive`): all are issued by dom0 toolstack (`libxl`), not directly by a stubdomain or driver domain.
- Leads produced: none.

### l. Chunk's own XSA history (`XSA-368`)
- `xsa-history.tsv` records `XSA-368` (`b0d7739f10dc(+2)`, upstream commit `dae3c3e8b257`, *"libxl: Fix domain soft reset state handling"*), which added `libxl__domain_suspend_dispose()` (`libxl_dom_suspend.c:118`) and called `libxl__domain_suspend_init()`/`libxl__domain_suspend_dispose()` from `do_domain_soft_reset()` (`libxl_create.c:2357, 2378`).
- Checked whether the XSA-368 fix in `libxl__domain_suspend_dispose()` is complete: it disposes `pvcontrol`, `guest_evtchn` (waiter registration only), `guest_watch`, `guest_timeout`, and `qmp`, but does not call `xc_suspend_evtchn_release()` to unbind `dsps->guest_evtchn.port` or close/unlink `dsps->guest_evtchn_lockfd`. Qubes patch `0610` extended `libxl__domain_suspend_init()` and `libxl__domain_suspend_dispose()` to support `dm_dsps` while keeping the same omission for both `dsps` (including error path line 108) and `dm_dsps`.
- Leads produced: `X44-0226-04`.
