# Bug-Class Checklist — X44-0229 (`tools/libs/light/libxl_event.c:1-1484`)

Scope note check against `scope.tsv`: `scope.tsv` lists xenstore nodes and QMP replies for `tools/libs/light/libxl_event.c` (class `G`). That note omits interdomain event channel notifications (`EVTCHNOP_send` -> `xenevtchn_pending`) delivered directly from an untrusted PVH/HVM guest to `evtchn_fd_callback` (`libxl_event.c:893-942`) via `libxl_dom_suspend.c:258,306`.

## a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `watchfd_callback` (`libxl_event.c:702-715`): `sscanf(token, "%d/%"SCNx32, ...)` validated by `slotnum < 0 || slotnum >= CTX->watch_nslots` before indexing `CTX->watch_slots[slotnum]` in `libxl__watch_slot_contents` (`:642`).
- Checked `libxl__ev_xswatch_register` (`:790-795`): `newarraysize = (CTX->watch_nslots + 1) << 2` grows only on dom0 watch registrations; `sizeof(*newarray) * newarraysize` uses `size_t`.
- Checked `time_rel_to_abs` (`:464-467`) and `libxl__ev_time_register_rel` (`:583-586`): `milliseconds < 0` handled as infinite; all 15 callers pass hardcoded dom0 millisecond constants.
- Checked `beforepoll_internal` (`:1257-1317`): `maxfd = req_fd + 1` checked with `ARRAY_SIZE_OK` (`:1266`); `fds[used]` guarded by `used < *nfds_io` (`:1281`); timeout calculation clamps `rel.tv_sec >= 2000000` to `2000000000` ms (`:1310-1314`), avoiding signed `int` overflow.
- Checked `afterpoll_check_fd` (`:1343-1375`): `fd >= poller->fd_rindices_allocd` and `slot >= nfds` guard `fd_rindices[fd]` and `fds[slot]`; `fd >= 0` enforced at registration (`:353`), `slot >= 0` (initialized to 0, assigned `used >= 0` or `INT_MAX`).
- Checked `devstate_callback` (`:1049`): `atoi(sstate)` parses untrusted backend xenstore strings; non-numeric strings yield `0` while all 3 callers wait for non-zero `XenbusState` values (2, 4, 6).
- Checked loop upper bounds in `watchfd_callback` (`:689-756`) and `evtchn_fd_callback` (`:904-941`): neither bounds drain iterations or lock hold time.
- Leads: `X44-0229-01`, `X44-0229-02`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Userspace dom0 library (`libxenlight`); hypervisor `array_index_nospec()` is not used in `tools/libs/light/`.
- Checked all array indexing in chunk: `CTX->watch_slots[slotnum]` (`:642`, `:857`, dom0-generated watch tokens), `poller->fd_rindices[req_fd]` (`:1286-1288`, `:1351`, dom0 fds), `fds[used]` / `fds[slot]` (`:1282`, `:1359`, dom0 poll array). None use guest-controlled indices.
- Leads: none.

## c. Guest memory double-fetch and guest copy helpers
- Userspace dom0 library; no direct guest shared-memory mappings or `copy_from_guest`/`copy_to_guest` calls.
- Checked untrusted IPC inputs: `xs_check_watch` (`:690`) returns a fresh heap-allocated `event` array (`epath`, `token`) validated once (`:702-747`) before callback dispatch (`:752`) and `free(event)` (`:755`); `devstate_callback` (`:1030-1062`) receives a single read string `sstate` from `xswait_xswatch_callback`; `evtchn_fd_callback` (`:919`) reads local dom0 port numbers from `xenevtchn_pending`.
- Leads: none.

## d. Locking, lock order, races with teardown, and use-after-free
- Checked `CTX_LOCK` (`PTHREAD_MUTEX_RECURSIVE`, `libxl_internal.c:365`) across all 53 functions and callers (`AO_CREATE`, `libxl_osevent_*`, `afterpoll_internal`).
- Checked `OSEVENT_HOOK_INTERN` (`:224-235`) and nexus helpers (`:285-340`): `CTX_LOCK` spans nexus release/alloc and hook call; `osevent_in_hook` guards against app reentrancy; `time_deregister` (`:502-506`) uses `noop` so timeout nexi release once in `libxl_osevent_occurred_timeout`.
- Checked `libxl__ev_xswatch_register` (`:787-800`): `realloc` of `CTX->watch_slots` occurs only when `watch_freeslots` is empty, avoiding stale intra-array freelist pointers; lock order `CTX_LOCK -> libxenstore mutex` has no reverse path.
- Checked `afterpoll_internal` (`:1430-1468`): re-scans `CTX->efds` from head after each `fd_occurs` callback and pops `CTX->etimes` head each iteration to handle list mutation by callbacks.
- Checked `watchfd_callback` (`:689-756`) and `evtchn_fd_callback` (`:904-941`): hold `CTX_LOCK` across unbounded drain loops, starving all other dom0 libxl threads and timers.
- Checked `time_occurs` (`:622-633`) with caller `libxl_osevent_occurred_timeout` (`:1522-1542`): `etime->abrt` is never deregistered from `root->abortables`, allowing list self-loop corruption on retry timers (`libxl_pci.c:2025`, `libxl_disk.c:1297`) and stale-nexus/double-remove/NULL-func dereference on `ao__abort`.
- Checked `time_aborted` (`:522-530`): invokes `ev->func` without clearing `ev->func = 0`, leaving `libxl__ev_time_isregistered(ev)` true so callbacks or later cleanup double-invoke `time_deregister` (`XEN_TAILQ_REMOVE` on `CTX->etimes` and `timeout_modify`).
- Leads: `X44-0229-01`, `X44-0229-02`, `X44-0229-03`, `X44-0229-04`.

## e. Reference counts, resource lists, leaks, and underflows on error paths
- No hypervisor page/domain/grant refcounts in userspace `libxl_event.c`.
- Checked `CTX->nwatches` (`:766`, `:824`, `:860`), `CTX->osevent_in_hook` (`:226`, `:233`), `watch_freeslots` (`:797`, `:803`, `:834`, `:858`), `hook_fd_nexi_idle`/`hook_timeout_nexi_idle` (`:296`, `:306`, `:317`, `:325`), and `w->path` allocation/free (`:805`, `:835`, `:866`).
- Checked `egc->gc` lifetime across `watchfd_callback` (`:684-756`): callbacks allocate per-event xenstore reads on `egc->gc`, which is only freed after `watchfd_callback` returns, leaking memory across unbounded iterations.
- Noted minor non-security leak in `evtchn_fd_callback` (`:938-940`): when a one-shot evtchn fires and is not re-armed, `evev->waiting` is 0 so `libxl__ev_evtchn_cancel` (`:1018`) skips `evtchn_check_fd_deregister`, leaving `CTX->evtchn_efd` registered (bounded to 1 fd per ctx).
- Leads: `X44-0229-01`.

## f. Error paths leaving state half-updated
- Checked error paths in `libxl__ev_fd_register` (`:359-374`), `libxl__ev_fd_modify` (`:386-396`), `time_register_finite` (`:483-493`), `libxl__ev_time_register_rel` (`:580-601`), `libxl__ev_xswatch_register` (`:781-838`), `libxl__ctx_evtchn_init` (`:951-969`, `xenevtchn_close(NULL)` verified safe), `libxl__ev_evtchn_wait` (`:985-1010`), `libxl__ev_devstate_wait` (`:1071-1088`), and `libxl__domaindeathcheck_start` (`:1171-1186`).
- Noted in `libxl__ev_time_register_abs` (`:560-561`, 0 callers in r44): `out:` unconditionally calls `libxl__ao_abortable_deregister(&ev->abrt)` even on success (`rc == 0`), missing the `if (!libxl__ev_time_isregistered(ev))` guard present in `libxl__ev_time_register_rel` (`:597`).
- Noted in `watchfd_callback` (`:686-687`): `if (revents & (POLLERR|POLLHUP)) LIBXL__EVENT_DISASTER(...)` does not `return`, falling through into `xs_check_watch` if an application installs a returning disaster callback.
- Noted in `libxl__ev_xswatch_deregister` (`:866`): `free(w->path)` runs outside `if (w->slotnum >= 0)` even though `libxl__ev_xswatch_init` (`libxl_internal.h:1196`) only sets `slotnum = -1`; all current callers zero-allocate their enclosing structs.
- Leads: none (uncalled/non-security defects noted above).

## g. Continuations, preemption, and unbounded work without yielding
- Userspace event loop (no hypercall continuations); checked all loops in chunk for unbounded attacker-driven work without yielding `CTX_LOCK` or returning to the event loop:
  - `libxl__fd_poll_recheck` (`:427-441`): loops only on `EINTR` from non-blocking `poll(..., 0)`.
  - `watchfd_callback` (`:689-756`): unbounded `for (;;)` draining `xs_check_watch` while background `libxenstore` reader thread enqueues continuous guest/stubdom/driver-domain watch events.
  - `evtchn_fd_callback` (`:904-941`): unbounded `for (;;)` draining `xenevtchn_pending` while `domain_suspend_common_wait_guest_evtchn` (`libxl_dom_suspend.c:306`) immediately re-unmasks the guest's suspend evtchn.
  - `afterpoll_internal` (`:1430-1453`): bounded by `3 * nfds` via `*slotp = INT_MAX` (`:1372`); timeout loop (`:1455-1468`) bounded by expired `CTX->etimes` entries.
- Leads: `X44-0229-01`, `X44-0229-02`.

## h. Debug-only checks (`ASSERT`/`assert`) and `abort()`/`BUG()` paths
- Checked all `assert()` and `abort()` calls in lines 1-1484: `osevent_hook_failed_release` (`:331`, `abort()`, `built=no`), `libxl__ev_fd_register` (`:353`), `libxl__ev_fd_modify` (`:382`), `libxl__fd_poll_recheck` (`:436`, `:442`), `watches_check_fd_deregister` (`:766`), `libxl__ev_xswatch_register` (`:802`), `evtchn_revents_check` (`:888`), `libxl__ctx_evtchn_init` (`:959`), `beforepoll_internal` (`:1266`, `:1285`), `afterpoll_check_fd` (`:1363`), `afterpoll_internal` (`:1460`). None are directly reachable by untrusted values; indirect `libxl__alloc_failed -> abort()` is reachable via `egc->gc` exhaustion in `watchfd_callback`.
- Leads: `X44-0229-01`.

## i. Uninitialized data copied to guests
- `libxl_event.c` performs no writes or copies to guest memory; it only reads xenstore/evtchn/poll events and writes to internal dom0 pipes/lists.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, other vCPUs
- 64-bit x86_64 dom0 userspace library; no 32-bit compat translation or vCPU state handling.
- Checked domain-type reachability: `watchfd_callback` (`X44-0229-01`) reaches PVH AppVMs (`control/shutdown`), HVM PV64 Linux stubdoms (`device-model/<id>/state`), and driver domains (`sys-net`/`sys-usb` `backend/.../state`); `evtchn_fd_callback` (`X44-0229-02`) reaches PVH and HVM guests with a suspend event channel (`device/suspend/event-channel`); `time_occurs` (`X44-0229-03`) reaches HVM stubdoms during QMP PCI detach/CDROM insert retries.
- Leads: `X44-0229-01`, `X44-0229-02`, `X44-0229-03`.

## k. XSM checks for stub domains and driver domains
- Userspace dom0 toolstack; no hypervisor `xsm_*` hooks. Checked XenStore ownership on watched nodes: `/local/domain/<domid>/control/shutdown` is explicitly owned by `domid` (`libxl_domain.c:775-815`); `/local/domain/<dm_domid>/device-model/<domid>/state` is under `dm_domid` (`libxl_internal.h:2295`); `/local/domain/<backend_domid>/backend/...` is under driver domain `backend_domid` (`libxl_device.c:1265-1280`).
- Leads: `X44-0229-01`.

## l. Chunk XSA history
- `xsa-history.tsv` lists no XSAs directly touching `tools/libs/light/libxl_event.c` (`-`).
- Reviewed adjacent `libxl` XSAs (`libxl_internal.h`/`libxl_device.c`/`libxl_qmp.c`/`libxl_dm.c`: XSA-57, XSA-131, XSA-175, XSA-258, XSA-368, XSA-409, XSA-443) for analogous dom0 toolstack DoS and untrusted xenstore/QMP handling patterns across `libxl_event.c`.
- Leads: `X44-0229-01`, `X44-0229-02`, `X44-0229-03`.
