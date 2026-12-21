# Findings for X44-0242 (`tools/libs/light/libxl_qmp.c:1-1499`, tree `r44`)

---

## LEAD X44-0242-01 | tools/libs/light/libxl_qmp.c:1488 | qmp_ev_fd_callback invokes ev->callback unsolicited on socket error/close while ev->state == qmp_state_connected, causing dom0 timer-list corruption and heap UAF in stubdom PCI and CD-ROM paths

### Path from attacker to the line
1. Attacker controls compromised QEMU inside a PV64 Linux stub domain of an HVM qube (e.g., `sys-net` or `sys-usb`), talking over vchan to dom0's `qmp-proxy` (`tools/libs/light/libxl_dm.c:2380-2445`), which exposes `/var/run/xen/qmp-libxl-<domid>`.
2. Dom0 toolstack (`libvirtd` / `xl`) connects to the QMP socket via `libxl__ev_qmp_send` (`libxl_qmp.c:1928`) -> `qmp_ev_connect` (`libxl_qmp.c:1324`) -> `qmp_ev_lock_aquired` (`libxl_qmp.c:1362`), registering `qmp_ev_fd_callback` (`libxl_qmp.c:1393`) on `ev->efd` with `POLLIN`.
3. After a command reply (either `return` or `error` with matching `id`), `qmp_ev_handle_message` (`libxl_qmp.c:1828-1829`) transitions `ev->state` to `qmp_state_connected` via `qmp_ev_set_state` (`libxl_qmp.c:1247-1275`) -> `qmp_ev_ensure_reading_writing` (`libxl_qmp.c:1229-1245`), which keeps `ev->efd` registered with `POLLIN` (`libxl_qmp.c:1233,1244`), and invokes `ev->callback` once.
4. When a caller keeps `ev` in `qmp_state_connected` (idle between QMP commands) while another asynchronous step runs, the stubdom QEMU closes the QMP connection (`POLLHUP` / EOF) or sends invalid/unexpected JSON (e.g., `X\r\n` or `{"invalid":1}\r\n`).
5. The dom0 event loop invokes `qmp_ev_fd_callback` (`libxl_qmp.c:1431`), which takes either `POLLHUP|POLLERR` (`libxl_qmp.c:1442-1458`) or `POLLIN` -> `qmp_ev_callback_readable` (`libxl_qmp.c:1476-1479`, returning `ERROR_PROTOCOL_ERROR_QMP` at `libxl_qmp.c:1635`, `1682`, `1833`, or `1844`, or `ERROR_BUFFERFULL` at `1616`), jumps to `error:` (`libxl_qmp.c:1488`), disposes `ev` (`libxl_qmp.c:1495`), and calls `ev->callback(egc, ev, NULL, rc)` (`libxl_qmp.c:1498`) a second time without checking whether `ev->state == qmp_state_connected`.

### What the attacker controls and what goes wrong
`libxl_internal.h:474-482` defines the `libxl__ev_qmp` contract: `ev->callback` transitions `Active -> Connected` (or `Idle` on fatal error) and `"The callback is only called once."` However, `qmp_ev_ensure_reading_writing` leaves `POLLIN` armed while `ev->state == qmp_state_connected`, and `qmp_ev_fd_callback` unconditionally fires `ev->callback` on any socket error or unexpected message:

```c
// tools/libs/light/libxl_qmp.c:1229-1245
static void qmp_ev_ensure_reading_writing(libxl__gc *gc, libxl__ev_qmp *ev)
{
    short events = POLLIN;

    if (ev->state == qmp_state_waiting_lock)
        return;

    if (ev->tx_buf)
        events |= POLLOUT;
    else if ((ev->state == qmp_state_waiting_reply) && ev->msg)
        events |= POLLOUT;

    libxl__ev_fd_modify(gc, &ev->efd, events);
}

// tools/libs/light/libxl_qmp.c:1488-1499
error:
    assert(rc);

    LOGD(ERROR, ev->domid,
         "Error happened with the QMP connection to QEMU");

    /* On error, deallocate all private ressources */
    libxl__ev_qmp_dispose(gc, ev);

    /* And tell libxl__ev_qmp user about the error */
    ev->callback(egc, ev, NULL, rc); /* must be last */
}
```

Consequences in active Qubes OS stubdom callers:

1. **Double timer registration -> `root->abortables` and `CTX->etimes` self-cycle corruption, `libvirtd` deadlock, and `osevent` nexus UAF during stubdom PCI attach (`libxl_pci.c:1157-1190`)** [`shown`]:
   - On cold boot or hot-attach of a PCI device to an HVM qube with a Linux stubdom (`libxl__add_pcidevs` -> `libxl__device_pci_add` -> `do_pci_add` -> `pci_add_qmp_device_add` at `libxl_pci.c:1149`), the stubdom QEMU replies to `device_add` with a QMP error (`{"error":{"class":"GenericError","desc":"..."},"id":<id>}\r\n`).
   - `qmp_ev_handle_message:1828-1829` transitions `pas->qmp` to `qmp_state_connected` (leaving `efd` armed on `POLLIN`) and calls `pci_add_qmp_device_add_cb(egc, qmp, NULL, ERROR_QMP_GENERIC_ERROR)`.
   - Because `libxl_get_stubdom_id(CTX, qmp->domid) != 0` (`libxl_pci.c:1167`) and `pas->retries++ < 10` (`libxl_pci.c:1170`), `pci_add_qmp_device_add_cb` registers `&pas->timeout_retries` (1000 ms) via `libxl__ev_time_register_rel` (`libxl_pci.c:1172-1175`) and returns, keeping `pas->qmp` in `qmp_state_connected` with `pas->qmp.callback == pci_add_qmp_device_add_cb`.
   - Within that 1000 ms window, the stubdom QEMU closes the QMP socket or sends invalid JSON (`X\r\n`). `qmp_ev_fd_callback:1488-1498` disposes `pas->qmp` and calls `pci_add_qmp_device_add_cb` a second time with `rc = ERROR_PROTOCOL_ERROR_QMP`.
   - `pci_add_qmp_device_add_cb:1172` calls `libxl__ev_time_register_rel` a second time on the already-registered `&pas->timeout_retries`:
     - `libxl__ao_abortable_register` (`libxl_event.c:2360`) runs `XEN_LIST_INSERT_HEAD(&root->abortables, abrt, entry)` on an already-linked node, creating a self-loop in `root->abortables` (`shown`).
     - `time_register_finite` (`libxl_event.c:488-490`) overwrites `ev->abs = absolute` and runs `LIBXL_TAILQ_INSERT_SORTED(&CTX->etimes, entry, ev, evsearch, , timercmp(&ev->abs, &evsearch->abs, >))` (`libxl_internal.h:4567-4584`). Because `&pas->timeout_retries` is already in `CTX->etimes` ahead of longer timers (such as the 10s `pas->timeout`), `evsearch` visits `ev` itself where `timercmp(&ev->abs, &ev->abs, >)` is false, executing `XEN_TAILQ_INSERT_BEFORE(ev, ev, entry)` and creating a self-loop (`ev->entry.tqe_next == ev`) in `CTX->etimes` (`shown`). Any subsequent timer insertion or scan over `CTX->etimes` while holding `CTX_LOCK` spins forever (`shown` from `LIBXL_TAILQ_INSERT_SORTED` loop at `libxl_internal.h:4570-4572`).
     - When `osevent_hooks` are registered (as in `libvirtd`), the second `OSEVENT_HOOK(timeout, register, alloc, ...)` (`libxl_event.c:483`) allocates a second nexus `nexus_2` and overwrites `ev->nexus`, leaving `nexus_1->ev` pointing at `&pas->timeout_retries`. Subsequent `time_deregister` (`libxl_event.c:503`) only zeroes `nexus_2->ev`, so when `nexus_1` fires in `libxl_osevent_occurred_timeout` (`libxl_event.c:1522-1538`), it dereferences `&pas->timeout_retries` (and calls `pci_add_qmp_device_add_retry` on `pas`) even after `pas` has been freed (`shown` for `nexus_1->ev` remaining non-NULL; UAF after `pas` frees is `inferred` depending on whether the `CTX->etimes` infinite loop hangs first).

2. **Dom0 heap use-after-free and double AO completion during stubdom CD-ROM insert/change (`libxl_disk.c:1181-1207`)** [`shown`]:
   - During `libxl_cdrom_insert` on an HVM qube with a Linux stubdom, `cdrom_insert_stubdom_ejected` (`libxl_disk.c:1181`) is reached with `cis->qmp.state == qmp_state_connected`, `cis->qmp.efd` still armed for `POLLIN`, and `cis->qmp.callback` set to `cdrom_insert_stubdom_ejected` (or `cdrom_insert_stubdom_parse_fdset_rm` via `libxl_disk.c:1174`).
   - `cdrom_insert_stubdom_ejected:1197-1203` starts an async stubdom PV disk removal (`libxl__initiate_device_generic_remove(egc, &cis->aodev)`), and its completion starts `libxl__device_disk_add(egc, stubdomid, cis->disk, &cis->aodev)` (`libxl_disk.c:1226`), both registering XenStore watches and timers pointing to `&cis->aodev` inside GC-owned `cis`.
   - While `&cis->aodev` is active, the stubdom QEMU closes the QMP socket or sends invalid JSON (`X\r\n`). `qmp_ev_fd_callback:1488-1498` fires `cis->qmp.callback(egc, &cis->qmp, NULL, ERROR_PROTOCOL_ERROR_QMP)`.
   - Both `cdrom_insert_stubdom_ejected:1190` and `cdrom_insert_stubdom_parse_fdset_rm:1146` jump to `cdrom_insert_done(egc, cis, rc)` (`libxl_disk.c:1611-1624`), which does not cancel `&cis->aodev` and calls `libxl__ao_complete(egc, cis->ao, rc)` (`libxl_disk.c:1623`).
   - `libxl__ao_complete` completes and frees `cis->ao` and its GC (`cis`, `&cis->aodev`) while `&cis->aodev`'s XenStore watch / `ev_devstate` / timer remains registered in `CTX` (`shown`). When the stubdom finishes or times out the PV disk op, libxl accesses freed `cis->aodev` / `cis` (heap UAF, `shown`) and invokes `cdrom_insert_done` -> `libxl__ao_complete` a second time (`assert(!ao->complete)` at `libxl_event.c:2069`, `shown`).

### Preconditions under Qubes defaults
- Domain type: HVM qube running QEMU in a PV64 Linux stub domain (Qubes default for `sys-net`, `sys-usb`, and all HVM qubes with PCI devices).
- Attacker position: compromised QEMU or root inside the PV64 Linux stub domain (within the threat model).
- Trigger 1 (`libxl_pci.c`): starting `sys-net`, `sys-usb`, or any PCI-passthrough HVM qube, or hot-attaching a PCI device to an HVM qube.
- Trigger 2 (`libxl_disk.c`): attaching/changing a CD-ROM on an HVM qube.
- XSM: XSM is off by default; dom0 `libvirtd` / `xl` accepts QMP messages over `/var/run/xen/qmp-libxl-<domid>` forwarded by `qmp-proxy`.
- Could not establish: whether `qmp-proxy` itself rate-limits or alters EOF timing (by inspection of `libxl_dm.c:2380-2445`, `qmp-proxy` forwards the QMP stream verbatim, and sending a malformed line like `X\r\n` does not even require closing the socket).

### Decisive observation for a lab test
- On a live Qubes dom0 (or `libxl` harness linked against `libxenlight.so` with `libxl_osevent_register_hooks`), during `libxl_device_pci_add` against a mock/stubdom QMP server: have the QMP server reply to `device_add` with `{"error":{"class":"GenericError","desc":"retry"},"id":<id>}\r\n` and then immediately send `X\r\n` (or close the socket). Observe a second log entry `"Retrying PCI add 2"` within milliseconds (before the 1000 ms retry timer expires), followed by a hang (100% CPU loop in `LIBXL_TAILQ_INSERT_SORTED` on `CTX->etimes` on the next timer registration) or ASan/Valgrind UAF on `&pas->timeout_retries` / `pas` when `nexus_1` fires.
- For CD-ROM insert: during `libxl_cdrom_insert` against a stubdom, after `remove-fd` (or empty `query-fdsets`), hold the stubdom PV disk removal open and send `X\r\n` on QMP. Observe `cdrom_insert` returning `ERROR_PROTOCOL_ERROR_QMP` prematurely while the PV disk removal is still active, followed by ASan heap-use-after-free or `Assertion '!ao->complete' failed` when the PV disk watch/timeout fires.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): `git log -L :qmp_ev_fd_callback:tools/libs/light/libxl_qmp.c` shows only initial commit `a40e753fa1` (`libxl_qmp: Implementation of libxl__ev_qmp_*`). Unfixed upstream.
- `xsa-history.tsv`: only `XSA-131` and `XSA-258` touched `libxl_qmp.c`; neither relates to `qmp_ev_fd_callback`.
- Tracker grep (`/srv/qubes-lab/tracker`): no match. Earlier tracker item `xen-libxl-qmp-early-reply` (`advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md:91`) is a distinct bug in `qmp_ev_handle_message:1815` / `qmp_ev_callback_writable:1514` (`assert(!ev->tx_buf)` on pipelined early reply during capability negotiation).

### Comparison with `r43`
- `diff -u /srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_qmp.c /srv/lanes/xenwave/trees/r44/tools/libs/light/libxl_qmp.c` shows only `HAVE_LIBJSONC` support in `qmp_prepare_cmd`. `qmp_ev_ensure_reading_writing`, `qmp_ev_set_state`, and `qmp_ev_fd_callback` are byte-for-byte identical in `r43` and `r44`.

### Variants checked
- `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_ev_fd_callback -k 8` and `xenidx.py query --tree r44 "fd callback invokes user callback on error or disconnect even when state is idle connected" -k 8`:
  - `tools/libs/light/libxl_event.c:evtchn_fd_callback` (`893-942`): checked; only invokes `evev->callback` for entries present on `CTX->evtchns_waiting` and unlinks `evev` before calling `evev->callback` (no unsolicited second callback).
  - `tools/libs/light/libxl_qmp.c:qmp_ev_callback_readable` (`1569-1646`) and `qmp_ev_callback_writable` (`1501-1567`): direct callees of `qmp_ev_fd_callback`; `qmp_ev_callback_readable` returns errors up to `qmp_ev_fd_callback:1478-1479` which triggers this defect.
  - `tools/libs/light/libxl_qmp.c:qmp_ev_ensure_reading_writing` (`1229-1245`): co-cause of this defect by keeping `POLLIN` armed when `ev->state == qmp_state_connected`.

### Optional features, modes, and parameters
- HVM mode with PCI passthrough (`sys-net`, `sys-usb`): Qubes default (`qubes-core-admin/qubes/vm/qubesvm.py:187-192` mandates `virt_mode == 'hvm'` whenever PCI devices are assigned). Guest cannot change it.
- PV64 Linux stub domain (`linux-stubdom`): Qubes default is enabled (`True`) for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch`). Guest cannot change it.
- `qmp-proxy` Unix socket bridge: automatically spawned by `libxl_dm.c:2380` whenever `libxl__stubdomain_is_linux` is true. Guest cannot change it.
- `libxl_cdrom_insert` (Trigger 2): invoked on user/admin CD-ROM attach/change to an HVM qube (`qubes-core-admin/templates/libvirt/devices/block.xml:6`). Guest cannot initiate it directly.

### Ratings
- `defect: high` — Clear violation of `libxl__ev_qmp` single-callback contract that deterministically causes `CTX->etimes`/`root->abortables` list corruption (dom0 `libvirtd` deadlock), `osevent` nexus UAF, and `cdrom_insert` heap UAF.
- `trigger under Qubes defaults: high` — Reached on default Qubes OS HVM stubdoms (`sys-net`, `sys-usb`) during PCI passthrough attach (every boot or hot-attach) and on HVM stubdom CD-ROM attach, requiring only a compromised stubdom QEMU sending one QMP error followed by invalid JSON or socket close.

---

## LEAD X44-0242-02 | tools/libs/light/libxl_qmp.c:1411 | qmp_ev_lock_aquired registers uncancellable libxl__ev_immediate (lock_error_callback) not deregistered by libxl__ev_qmp_dispose, risking UAF or rc=0 callback on disposed/freed ev_qmp

### Path from attacker to the line
1. Attacker controls a compromised PV64 Linux stub domain (or exits/kills QEMU so `qmp-proxy` stops listening, or stops accepting connections so the Unix socket backlog fills).
2. Dom0 initiates any `libxl__ev_qmp_send` (`libxl_qmp.c:1928`) -> `qmp_ev_connect` (`libxl_qmp.c:1324`) -> `libxl__ev_slowlock_lock` (`libxl_qmp.c:1354`).
3. Either synchronously in release builds (`#ifndef CONFIG_DEBUG` at `libxl_internal.c:659-673`, where non-blocking `flock` succeeds immediately and calls `qmp_ev_lock_aquired`) or asynchronously when a contended slowlock helper exits, `qmp_ev_lock_aquired` (`libxl_qmp.c:1362`) calls `connect()` (`libxl_qmp.c:1384`).
4. When `connect()` fails with `ECONNREFUSED`, `ENOENT`, or `EAGAIN` (i.e. `r != 0 && errno != EINPROGRESS` at `libxl_qmp.c:1386`), `qmp_ev_lock_aquired` jumps to `out:` (`libxl_qmp.c:1402`) and appends `&ev->ei` (`lock_error_callback`) onto `egc->ev_immediates` via `libxl__ev_immediate_register(egc, &ev->ei)` (`libxl_qmp.c:1411`).

### What the attacker controls and what goes wrong
`libxl__ev_immediate` (`libxl_event.c:1095-1098`) inserts `ei` onto `egc->ev_immediates` and provides **no** deregister function. `libxl__ev_qmp_dispose` (`libxl_qmp.c:1970-1980`) does not cancel `ev->ei` and calls `libxl__ev_qmp_init(ev)` which resets `ev->rc = 0` (`libxl_qmp.c:1925`):

```c
// tools/libs/light/libxl_qmp.c:1402-1427
out:
    ev->rc = rc;
    ev->ei.callback = lock_error_callback;
    libxl__ev_immediate_register(egc, &ev->ei);
}

static void lock_error_callback(libxl__egc *egc, libxl__ev_immediate *ei)
    /* broken -> disconnected */
{
    EGC_GC;
    libxl__ev_qmp *ev = CONTAINER_OF(ei, *ev, ei);

    int rc = ev->rc;

    /* On error, deallocate all private resources */
    libxl__ev_qmp_dispose(gc, ev);

    /* And tell libxl__ev_qmp user about the error */
    ev->callback(egc, ev, NULL, rc); /* must be last */
}

// tools/libs/light/libxl_qmp.c:1970-1980
void libxl__ev_qmp_dispose(libxl__gc *gc, libxl__ev_qmp *ev)
{
    LOGD(DEBUG, ev->domid, " ev %p", ev);

    libxl__ev_fd_deregister(gc, &ev->efd);
    libxl__carefd_close(ev->cfd);
    libxl__ev_slowlock_dispose(gc, &ev->lock);

    libxl__ev_qmp_init(ev);
}
```

Consequences if `libxl__ev_qmp_dispose(gc, ev)` runs before `egc_run_callbacks` (`libxl_event.c:1579-1587`) drains `egc->ev_immediates`:
1. **Use-after-free when the AO / containing state struct is destroyed before `egc_run_callbacks` runs** [`shown`]:
   - In `afterpoll_internal` (`libxl_event.c:1430-1468`), the fd-event loop (1430-1453) runs before the timeout loop (1455-1468) within a single `egc`. If an fd event (e.g., slowlock child pipe or another callback calling `libxl__ev_qmp_send`) triggers `qmp_ev_lock_aquired` -> `connect()` failure -> `libxl__ev_immediate_register(egc, &ev->ei)`, and in the same `afterpoll_internal` pass an expiring AO timeout (`pci_add_timeout`, `cdrom_insert_timout`, `device_usbctrl_add_timeout`, `set_vcpuonline_timeout`, `retrieve_domain_configuration_timeout`, `dm_resume_timeout`) calls `libxl__ev_qmp_dispose(gc, ev)` and `libxl__ao_complete(egc, ao, ERROR_TIMEDOUT)`, then:
     - For event-delivery AOs (`ao->how.u.for_event`), `ao__check_destroy` (`libxl_event.c:2122`) frees `ao` and its GC (including `ev` and `ev->ei`) immediately while `&ev->ei` is still linked in `egc->ev_immediates` (`shown`). `egc_run_callbacks:1579-1586` then reads freed `ei->entry` and calls `lock_error_callback` on freed `ev` (`shown`).
     - Similarly, if `qmp_ev_connect` synchronously queues `&ev->ei` and a subsequent step in `libxl__ev_qmp_send:1953` (`qmp_prepare_cmd` failure) or caller (`libxl_dm.c:2766,3016` `libxl__spawn_spawn` failure) calls `libxl__ev_qmp_dispose` and completes/destroys the AO, `egc_run_callbacks` dereferences freed `ev->ei` (`shown`).
2. **Bogus `ev->callback(egc, ev, NULL, 0)` and double AO completion if `ev` was disposed but not yet freed** [`shown`]:
   - If `ao` is callback-delivered or synchronous (not freed until after `egc_run_callbacks`), `libxl__ev_qmp_dispose` calls `libxl__ev_qmp_init(ev)` which zeroes `ev->rc = 0` (`libxl_qmp.c:1925`). When `lock_error_callback` runs in `egc_run_callbacks`, it reads `rc = 0` (`libxl_qmp.c:1420`) and calls `ev->callback(egc, ev, NULL, 0)` on an already-disposed `ev` and already-completed AO (`shown`), hitting `assert(!ao->complete)` at `libxl_event.c:2069` (`shown`).

### Preconditions under Qubes defaults
- Domain type: HVM qube with PV64 Linux stub domain.
- Attacker controls stubdom QEMU (can cause QMP socket `connect()` to fail by exiting/closing listener or filling listen backlog).
- Timing precondition: either (a) a timeout on the same AO expires in the same `afterpoll_internal` iteration as `qmp_ev_lock_aquired` failing `connect()` (reachable via `xl` / `libxl_osevent_afterpoll`, whereas `libvirtd` uses `osevent_hooks` which dispatches `libxl_osevent_occurred_fd` and `libxl_osevent_occurred_timeout` in separate `EGC_INIT`/`EGC_FREE` frames, narrowing the window under `libvirtd` to callers that call `libxl__ev_qmp_dispose` synchronously after `libxl__ev_qmp_send` returns 0), or (b) `qmp_prepare_cmd` / `libxl__spawn_spawn` fails after synchronous `qmp_ev_connect` error.
- Could not establish: whether `libvirtd` ever uses `libxl_osevent_afterpoll` vs `libxl_osevent_occurred_*` in Qubes's packaged `libvirt` (`qubes-core-libvirt` repo only contained patch files on `aws`, not full upstream libvirt source; standard upstream libvirt uses `libxl_osevent_register_hooks`, while `xl` and synchronous libxl API calls use `eventloop_iteration` -> `afterpoll_internal`). Note that even inside `libvirtd`, synchronous libxl calls (those passing `ao_how == NULL`) use `libxl__ao_inprogress` -> `eventloop_iteration` -> `afterpoll_internal`, which DOES share one `egc` across fd and timeout loops!

### Decisive observation for a lab test
- In a `libxl` test harness using synchronous AO (`ao_how == NULL`, which runs `afterpoll_internal`) with a missing/refused QMP socket and a contended slowlock whose child exits in the same poll cycle as the AO's timeout, observe `egc_run_callbacks` invoking `lock_error_callback` after `libxl__ev_qmp_dispose` already ran, either reading `ev->rc == 0` and triggering `Assertion '!ao->complete' failed` at `libxl_event.c:2069` or triggering ASan heap-use-after-free if the AO was destroyed.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): `git log -L :qmp_ev_lock_aquired:tools/libs/light/libxl_qmp.c` shows only `5a870b02cb` (`libxl_qmp: Have a lock for QMP socket access`). Unfixed upstream.
- `xsa-history.tsv`: no related XSA.
- Tracker grep (`/srv/qubes-lab/tracker`): no advisory or finding for `qmp_ev_lock_aquired` / `lock_error_callback` (only incidental similarity matches in `work/XV-008/xenidx-runs.txt` and `work/XV-PILOT-C/xenidx-runs.txt`).

### Comparison with `r43`
- Identical in `r43` and `r44`.

### Variants checked
- `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_ev_lock_aquired -k 8`, `similar ...:lock_error_callback -k 8`, `query --tree r44 "register immediate callback on egc that is not deregistered on dispose causing use after free" -k 8`, plus `grep -rn libxl__ev_immediate_register tools/libs/light/`:
  - `qmp_ev_lock_aquired:1411` is the **only** caller of `libxl__ev_immediate_register` in the entire `r44` `libxl` codebase. No other variants exist.

### Optional features, modes, and parameters
- `CONFIG_DEBUG` off (release build): Qubes builds Xen tools as a release build (`xen.spec.in`, README "The dom0 tools in scope were built with the `./configure` line and flags of the spec"), enabling the synchronous `flock` fast path at `libxl_internal.c:659-673`. Guest cannot change it.
- HVM with PV64 Linux stubdom: Qubes default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196-197`). Guest cannot change it.
- Synchronous libxl AO (`ao_how == NULL`, using `afterpoll_internal`) vs async `osevent_hooks`: depends on caller (`xl` and synchronous libvirt `libxl_*` calls use `afterpoll_internal`; async libvirt calls use `osevent_hooks`). Exact split in Qubes's `libvirt` `libxl` driver is `unknown` without full libvirt source.

### Ratings
- `defect: high` — Uncancellable `egc->ev_immediates` entry paired with `libxl__ev_qmp_dispose` that leaves `ev->ei` linked and clears `ev->rc = 0` is a real lifecycle/UAF bug.
- `trigger under Qubes defaults: medium` — Active `libxl__ev_qmp` code path on Qubes HVM stubdoms, but requires a narrow race (slowlock completion + `connect()` failure coinciding with AO timeout in the same `afterpoll_internal` pass) or a post-`qmp_ev_connect` failure before `EGC_FREE`.

---

## LEAD X44-0242-03 | tools/libs/light/libxl_qmp.c:444 | qmp_next heap buffer overflow via embedded NUL bytes (libxl__strndup/strncat length mismatch) and unchecked FD_SET

### Path from attacker to the line
1. Attacker controls QEMU connected to `/var/run/xen/qmp-libxl-<domid>` (only reachable via the legacy synchronous `libxl__qmp_handler` API).
2. Entry chain: COLO (`libxl_colo_restore.c`, `libxl_colo_save.c`, `libxl_colo_qdisk.c`) or Remus (`libxl_remus.c:270` -> `libxl__domain_resume_deprecated` -> `libxl__domain_resume_device_model_deprecated:522` -> `libxl__qmp_resume:821`) -> `qmp_run_command:799` -> `libxl__qmp_initialize:752` (or `qmp_synchronous_send:652`) -> `qmp_next:396`.
3. `qmp_next:428` reads raw bytes from `qmp->qmp_fd` into `qmp->buffer` and accumulates incomplete lines at lines 440-454.

### What the attacker controls and what goes wrong
The attacker controls arbitrary raw bytes (including `0x00` NUL bytes) sent over the QMP socket:

```c
// tools/libs/light/libxl_qmp.c:414-454
        FD_ZERO(&rfds);
        FD_SET(qmp->qmp_fd, &rfds);
...
        rd = read(qmp->qmp_fd, qmp->buffer, QMP_RECEIVE_BUFFER_SIZE);
...
        qmp->buffer[rd] = '\0';

        if (incomplete) {
            size_t current_pos = s - incomplete;
            incomplete = libxl__realloc(gc, incomplete,
                                        incomplete_size + rd + 1);
            strncat(incomplete + incomplete_size, qmp->buffer, rd);
            s = incomplete + current_pos;
            incomplete_size += rd;
            s_end = incomplete + incomplete_size;
        } else {
            incomplete = libxl__strndup(gc, qmp->buffer, rd);
            incomplete_size = rd;
            s = incomplete;
            s_end = s + rd;
            rd = 0;
        }
```

Consequences:
1. **Heap buffer overflow on embedded NUL byte** [`shown`]:
   - On the first read, if QEMU sends `rd` bytes containing a NUL byte before offset `rd` (e.g., `'\0'` at offset 0 followed by non-`\r\n` bytes), `libxl__strndup(gc, qmp->buffer, rd)` (`libxl_internal.c:196`, calling `strndup`) stops at the embedded `'\0'` and allocates a buffer shorter than `rd + 1` bytes (e.g., 1 byte), while line 450 sets `incomplete_size = rd` and `s_end = incomplete + rd` (`shown`).
   - `strstr(s, "\r\n")` (`libxl_qmp.c:459`) stops at the embedded `'\0'` and returns `NULL`; since `s < s_end`, the outer `do ... while (s < s_end)` loop reads a second chunk of `rd2` bytes (`shown`).
   - Line 442 calls `libxl__realloc(gc, incomplete, incomplete_size + rd2 + 1)`, leaving bytes `[strlen(incomplete)+1 .. incomplete_size + rd2]` uninitialized, including `incomplete[incomplete_size]` (`shown`).
   - Line 444 calls `strncat(incomplete + incomplete_size, qmp->buffer, rd2)`. `strncat` scans forward from uninitialized `incomplete + incomplete_size` for a `'\0'` byte and then appends `rd2 + 1` bytes there. Because only `rd2 + 1` bytes exist from `incomplete + incomplete_size` to the end of the allocation, any non-zero byte at `incomplete[incomplete_size]` (or absence of NUL before the end of the chunk) causes `strncat` to write attacker-controlled bytes past the end of the heap allocation (`shown`).
   - The same length desynchronization also happens if a second or later read contains an embedded `'\0'`, since `strncat` stops at the `'\0'` while `incomplete_size += rd` advances past uninitialized bytes (`shown`).
2. **Stack buffer overflow in `FD_SET` if `qmp->qmp_fd >= FD_SETSIZE`** [`shown`]:
   - Line 415 executes `FD_SET(qmp->qmp_fd, &rfds)` without verifying `qmp->qmp_fd < FD_SETSIZE` (1024), writing out of bounds on stack variable `rfds` if the process has >= 1024 open fds (`shown`).

### Preconditions under Qubes defaults
- Requires invoking the legacy synchronous `libxl__qmp_handler` API, which is called ONLY by COLO (`libxl_colo_*.c`) and Remus (`libxl_remus.c`).
- Qubes OS does not use COLO or Remus; normal Qubes HVM lifecycle operations (`libvirtd`, `xl`) use `libxl__ev_qmp` instead.

### Decisive observation for a lab test
- Under ASan, call `qmp_next` (via `libxl__qmp_initialize` or `libxl__qmp_resume`) against a mock QMP socket that sends `"\x00A"` (2 bytes) followed by 64 non-NUL bytes (after dirtying heap chunks so `realloc` memory is non-zero). Observe ASan `heap-buffer-overflow` (read/write past `incomplete`) inside `strncat` at `libxl_qmp.c:444`.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): `git log -L :qmp_next:tools/libs/light/libxl_qmp.c` shows last functional change was `75ac495dc9` (`libxl_qmp: Move the buffer realloc to the same scope level as read`). Unfixed upstream.
- `xsa-history.tsv`: no related XSA.
- Tracker grep (`/srv/qubes-lab/tracker`): **DUPLICATE / ALREADY RECORDED** as `C-03` in `/srv/qubes-lab/tracker/audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:34,181-187` and `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:132` (which documented the `libxl__strndup`/`strncat` heap overflow and missing `QMP_MAX_SIZE_RX_BUF`, though not `FD_SET`).

### Comparison with `r43`
- Identical in `r43` and `r44`.

### Variants checked
- `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_next -k 8`, `query --tree r44 "read socket bytes into buffer using strndup and strncat without bounds or NUL check" -k 8`, plus `grep -rn strncat tools/libs/light/`:
  - `libxl_qmp.c:444` is the only `strncat` call in `tools/libs/light/`.
  - `qmp_ev_get_next_msg` (`libxl_qmp.c:1650-1693`, active `ev_qmp` client) uses binary-safe `memmem` and `ev->rx_buf[len - eoml] = '\0'` rather than `strndup`/`strncat`, so the active `ev_qmp` client does not have this heap overflow.

### Optional features, modes, and parameters
- COLO / Remus fault-tolerant replication: disabled/unused in Qubes OS (`qubes-core-admin` has no COLO/Remus support; `libxl_domain_resume`/`libxl_domain_unpause` use `libxl__ev_qmp`). Guest cannot enable it.

### Ratings
- `defect: high` — Deterministic heap buffer overflow via embedded NUL bytes plus unchecked `FD_SET`.
- `trigger under Qubes defaults: low` — Legacy synchronous QMP client is compiled into `libxenlight.so` but only called by COLO and Remus, which Qubes OS does not use. (Also already tracked as `C-03`.)

---

## LEAD X44-0242-04 | tools/libs/light/libxl_qmp.c:442 | Legacy sync QMP client (qmp_next, qmp_synchronous_send, libxl__qmp_initialize) lacks RX buffer cap and overall timeout, allowing hang and OOM

### Path from attacker to the line
1. Attacker controls QEMU on `/var/run/xen/qmp-libxl-<domid>` in a COLO or Remus session (legacy synchronous `libxl__qmp_handler` API).
2. Entry chain: COLO (`libxl_colo_*.c`) or Remus (`libxl_remus.c:270`) -> `qmp_run_command:799,803` -> `libxl__qmp_initialize:751-755` and `qmp_synchronous_send:651-655` -> `qmp_next:406-479`.

### What the attacker controls and what goes wrong
The attacker controls the byte rate and message stream on the QMP socket:

```c
// tools/libs/light/libxl_qmp.c:406-447
    do {
        ...
        struct timeval timeout = {
            .tv_sec = qmp->timeout,
            .tv_usec = 0,
        };
        ...
        ret = select(qmp->qmp_fd + 1, &rfds, NULL, NULL, &timeout);
        ...
        if (incomplete) {
            size_t current_pos = s - incomplete;
            incomplete = libxl__realloc(gc, incomplete,
                                        incomplete_size + rd + 1);

// tools/libs/light/libxl_qmp.c:635-655
static int qmp_synchronous_send(libxl__qmp_handler *qmp, const char *cmd,
                                libxl__json_object *args,
                                qmp_callback_t callback, void *opaque,
                                time_t ask_timeout)
{
    ...
    while (qmp->wait_for_id == id) {
        if ((ret = qmp_next(gc, qmp)) < 0) {
            break;
        }
    }

// tools/libs/light/libxl_qmp.c:751-755
    while (!qmp->connected) {
        if ((ret = qmp_next(gc, qmp)) < 0) {
            break;
        }
    }
```

Consequences:
1. **Unbounded RX buffer allocation / OOM in `qmp_next`** [`shown`]: `qmp_next:442` never checks `QMP_MAX_SIZE_RX_BUF` (1 MiB, line 93) and never compacts parsed bytes from the front of `incomplete`. Sending bytes without `\r\n` grows `incomplete` until `libxl__realloc` aborts on OOM (`libxl_internal.c:126`).
2. **Infinite hang and unbounded `gc` exhaustion in `qmp_next`, `libxl__qmp_initialize`, and `qmp_synchronous_send`** [`shown`]:
   - `qmp_next:409-412` resets the `select()` timeout to `qmp->timeout` (5 s) on every read, so sending 1 byte without `\r\n` every <5 s hangs `qmp_next` indefinitely (`shown`).
   - `qmp_synchronous_send:638` ignores `ask_timeout` completely, and both `libxl__qmp_initialize:751` and `qmp_synchronous_send:651` loop calling `qmp_next(gc, qmp)` on the same `gc` without any total deadline or iteration cap. Streaming valid `{"event":"X"}\r\n` messages keeps `qmp_next` returning `0`, hanging forever while accumulating every `incomplete` buffer and parsed JSON AST in `gc` until OOM (`shown`).
   - Also noted: `qmp_synchronous_send:646-648` returns `ERROR_FAIL` without `GC_FREE` if `qmp_send` fails (`shown`).

### Preconditions under Qubes defaults
- Requires COLO or Remus (legacy synchronous `libxl__qmp_handler` API). Not used under Qubes OS defaults.

### Decisive observation for a lab test
- Connect `libxl__qmp_initialize` or `libxl__qmp_resume` to a mock QMP server that streams `{"event":"X"}\r\n` (or non-`\r\n` bytes >1 MiB). Observe that the call never times out after 5 seconds and process RSS grows monotonically past `QMP_MAX_SIZE_RX_BUF` until OOM/abort.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): unfixed upstream (commit `6c0a14d324` only changed `ask_timeout`'s type from `int` to `time_t` while leaving it unused).
- `xsa-history.tsv`: no related XSA.
- Tracker grep (`/srv/qubes-lab/tracker`): **PARTIAL DUPLICATE** — missing `QMP_MAX_SIZE_RX_BUF` in `qmp_next()` is recorded under `C-03` in `/srv/qubes-lab/tracker/audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:186`; the infinite hang / unbounded `gc` exhaustion in `libxl__qmp_initialize:751` and `qmp_synchronous_send:651` (and ignored `ask_timeout`) were not previously recorded.

### Comparison with `r43`
- Identical in `r43` and `r44`.

### Variants checked
- `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_synchronous_send -k 8`, `similar ...:libxl__qmp_initialize -k 8`, `query --tree r44 "synchronous read loop waiting for reply without total timeout or receive buffer limit" -k 8`:
  - `qmp_ev_callback_readable` (`libxl_qmp.c:1569-1646`, outside chunk 1-1499) enforces `QMP_MAX_SIZE_RX_BUF` (1 MiB) for a single incomplete message (`libxl_qmp.c:1612`), though its `while (1)` loop also lacks a per-callback cap on continuously arriving valid event messages (noted for the next chunk).

### Optional features, modes, and parameters
- COLO / Remus: unused in Qubes OS (`qubes-core-admin` does not configure COLO or Remus). Guest cannot enable it.

### Ratings
- `defect: medium` — Deterministic hang and unbounded memory growth / OOM in legacy synchronous QMP client.
- `trigger under Qubes defaults: low` — Only reachable via COLO/Remus, unused under Qubes OS defaults.

---

## LEAD X44-0242-05 | tools/libs/light/libxl_qmp.c:255 | qmp_handle_response accepts repeated QMP greeting messages without state check, allocating unbounded callback_list nodes

### Path from attacker to the line
1. Attacker controls QEMU on `/var/run/xen/qmp-libxl-<domid>` in a COLO or Remus session (legacy synchronous `libxl__qmp_handler` API).
2. Entry chain: COLO (`libxl_colo_*.c`) or Remus (`libxl_remus.c:270`) -> `qmp_run_command` -> `libxl__qmp_initialize:752` (or `qmp_synchronous_send:652`) -> `qmp_next:468` -> `qmp_handle_response:232-256` -> `enable_qmp_capabilities:161` -> `qmp_send:610` -> `qmp_send_prepare:578`.

### What the attacker controls and what goes wrong
Unlike the modern event-driven handler (`qmp_ev_handle_message:1730`, which rejects any greeting received outside `qmp_state_connecting` with `ERROR_PROTOCOL_ERROR_QMP`), `qmp_handle_response` never checks whether a greeting was already received or `qmp->connected` is already set:

```c
// tools/libs/light/libxl_qmp.c:241-256
    case LIBXL__QMP_MESSAGE_TYPE_QMP: {
        const libxl__json_object *o;
        o = libxl__json_map_get("QMP", resp, JSON_MAP);
        o = libxl__json_map_get("version", o, JSON_MAP);
        o = libxl__json_map_get("qemu", o, JSON_MAP);
        qmp->version.major = libxl__json_object_get_integer(
            libxl__json_map_get("major", o, JSON_INTEGER));
        qmp->version.minor = libxl__json_object_get_integer(
            libxl__json_map_get("minor", o, JSON_INTEGER));
        qmp->version.micro = libxl__json_object_get_integer(
            libxl__json_map_get("micro", o, JSON_INTEGER));
        LOGD(DEBUG, qmp->domid, "QEMU version: %d.%d.%d",
             qmp->version.major, qmp->version.minor, qmp->version.micro);
        /* On the greeting message from the server, enable QMP capabilities */
        return enable_qmp_capabilities(qmp);
    }
```

Consequences:
- **Unbounded `callback_list` allocation and command amplification** [`shown`]: every `{"QMP":{}}\r\n` message sent by QEMU invokes `enable_qmp_capabilities(qmp)` -> `qmp_send` -> `qmp_send_prepare`, which `malloc()`s a new `callback_id_pair` (`libxl_qmp.c:593`), appends it to `qmp->callback_list` (`libxl_qmp.c:602`), increments signed `qmp->last_id_used` (`libxl_qmp.c:586`), and writes another `qmp_capabilities` command to the socket while returning `0` so `libxl__qmp_initialize`/`qmp_synchronous_send` continues looping (`shown`). Entries remain on `callback_list` until matching IDs are returned or `qmp_close` runs.

### Preconditions under Qubes defaults
- Requires COLO or Remus (legacy synchronous `libxl__qmp_handler` API). Not used under Qubes OS defaults.

### Decisive observation for a lab test
- Connect `libxl__qmp_initialize` to a mock QMP server that sends repeated `{"QMP":{}}\r\n` frames while draining incoming `qmp_capabilities` commands without replying to them. Observe `qmp_handle_response` repeatedly emitting `qmp_capabilities` with increasing `id` and allocating `callback_id_pair` entries on `qmp->callback_list` without error or limit.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): `git log -L :qmp_handle_response:tools/libs/light/libxl_qmp.c` shows last touch was `9096f0e01e` (list macro rename). Unfixed upstream.
- `xsa-history.tsv`: no related XSA.
- Tracker grep (`/srv/qubes-lab/tracker`): no match.

### Comparison with `r43`
- Identical in `r43` and `r44`.

### Variants checked
- `xenidx.py similar r44:tools/libs/light/libxl_qmp.c:qmp_handle_response -k 8` and `query --tree r44 "handle protocol greeting message repeatedly allocating callback list entries without checking connected state" -k 8`:
  - `qmp_ev_handle_message` (`libxl_qmp.c:1727-1734`, active `ev_qmp` client) explicitly checks `if (ev->state != qmp_state_connecting) return ERROR_PROTOCOL_ERROR_QMP;`, so the active `ev_qmp` client is not affected.

### Optional features, modes, and parameters
- COLO / Remus: unused in Qubes OS. Guest cannot enable it.

### Ratings
- `defect: medium` — Missing greeting state check causes unbounded `callback_list` heap allocations and command writes on repeated QMP greetings.
- `trigger under Qubes defaults: low` — Only reachable via COLO/Remus, unused under Qubes OS defaults.
