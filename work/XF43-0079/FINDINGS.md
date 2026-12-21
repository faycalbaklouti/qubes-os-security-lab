# Findings — X43-0079 (`tools/libs/light/libxl_pci.c:1-1415`, tree `r43`)

---

## LEAD X43-0079-01 | tools/libs/light/libxl_pci.c:1279 | `pci_add_qmp_device_add_cb` double-registers `&pas->timeout_retries` while `pas->qmp` stays connected, causing `CTX->etimes`/`abortables` self-loops, `CTX_LOCK` hang, `assert` abort, or heap UAF in dom0 `libvirtd`

- **Path from attacker to line:**
  1. Dom0 attaches a PCI device to an HVM qube with a PV64 Linux stub domain (`sys-net`, `sys-usb`, or any HVM qube with PCI passthrough at boot or live `qvm-pci attach`): `libxl__add_pcis` (`libxl_pci.c:1889-1914`) / `libxl_device_pci_add` (`1643-1657`) -> `libxl__device_pci_add` (`1681-1759`, allocates `GCNEW(pas)` at `1691`) -> `device_pci_add_stubdom_done` (`1796-1848`) -> `do_pci_add` (`1138-1189`, `case LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN:` at `1171-1178`) -> `pci_add_qmp_device_add` (`1214-1262`, sets `qmp->callback = pci_add_qmp_device_add_cb` at `1255` and calls `libxl__ev_qmp_send` at `1256`).
  2. `libxl__ev_qmp_send` (`libxl_qmp.c:1875-1915`) connects to the stub domain's QMP socket (`/var/run/xen/qmp-libxl-<domid>`, bridged to stubdom `qmp-vchan` via `vchan-socket-proxy`) and sends `device_add`.
  3. Compromised QEMU in the stub domain replies with a QMP error JSON object (`{"id": <n>, "error": {"class": "GenericError", "desc": "..."}}`). `qmp_ev_fd_callback` (`libxl_qmp.c:1424`) -> `qmp_ev_callback_readable` (`1549`) -> `qmp_ev_handle_message` (`1770-1776`) sets `rc = ERROR_QMP_GENERIC_ERROR`, transitions `qmp` to `qmp_state_connected` (leaving `ev->efd` registered for `POLLIN` via `qmp_ev_ensure_reading_writing`, `libxl_qmp.c:1180,1191`, and keeping `ev->callback == pci_add_qmp_device_add_cb`), and calls `pci_add_qmp_device_add_cb` (`libxl_pci.c:1264-1297`).
  4. Within `< 1000 ms`, the stub domain closes the QMP connection (`POLLHUP`) or sends malformed JSON or an unsolicited `{"return":{}}` frame (`libxl_qmp.c:1778-1780`). `qmp_ev_fd_callback` (`libxl_qmp.c:1389-1445`) jumps to `error:`, calls `libxl__ev_qmp_dispose(gc, ev)` (`1442`), and invokes `ev->callback(egc, ev, NULL, rc)` (`1445`), re-entering `pci_add_qmp_device_add_cb` (`libxl_pci.c:1264`) while `&pas->timeout_retries` is still registered!

- **What the attacker controls and what goes wrong:**
  The compromised stub domain controls all bytes and EOF/close events on the QMP channel. `pci_add_qmp_device_add_cb` fails to call `libxl__ev_qmp_dispose(gc, qmp)` before registering `&pas->timeout_retries` (unlike `pci_remove_qmp_query_cb`, which calls `libxl__ev_qmp_dispose(gc, qmp)` at `libxl_pci.c:2161` before registering `&prs->retry_timer` at `2192`), and fails to check `libxl__ev_time_isregistered(&pas->timeout_retries)`:
  ```c
  /* tools/libs/light/libxl_pci.c:1264-1288 */
  static void pci_add_qmp_device_add_cb(libxl__egc *egc,
                                        libxl__ev_qmp *qmp,
                                        const libxl__json_object *response,
                                        int rc)
  {
      EGC_GC;
      pci_add_state *pas = CONTAINER_OF(qmp, *pas, qmp);

      if (rc) {
          /* Retry only applicable for HVM with stubdom. */
          if (libxl_get_stubdom_id(CTX, qmp->domid) == 0)
              goto out;

          if (pas->retries++ < 10) {
              LOGD(ERROR, qmp->domid, "Retrying PCI add %d", pas->retries);
              rc = libxl__ev_time_register_rel(pas->aodev->ao,
                                               &pas->timeout_retries,
                                               pci_add_qmp_device_add_retry,
                                               1000);
              if (rc) goto out;
              return; /* Wait for the timeout to then retry. */
          } else {
              goto out;
          }
      }
  ```
  On the first error reply, `pas->retries` increments `0 -> 1` and `libxl__ev_time_register_rel` inserts `&pas->timeout_retries` into `root->abortables` (`libxl_event.c:2360`), inserts it into `CTX->etimes` (`libxl_event.c:489`), and (under `libvirtd`, which sets `CTX->osevent_hooks`) allocates `nexus1` with `nexus1->ev = &pas->timeout_retries` and sets `pas->timeout_retries.nexus = nexus1` (`libxl_event.c:300-312,483`).
  On the immediate QMP close / protocol error before 1000 ms, `pci_add_qmp_device_add_cb` is re-entered, increments `pas->retries` (`1 -> 2 < 10`), and calls `libxl__ev_time_register_rel` a second time on the already-registered `&pas->timeout_retries`. Neither `libxl__ev_time_register_rel`, `libxl__ao_abortable_register`, `osevent_hook_pre_alloc`, nor `time_register_finite` checks `!libxl__ev_time_isregistered(ev)`.
  Consequences:
  - `shown`: **Self-loop in `CTX->etimes` and permanent `CTX_LOCK` hang in dom0 `libvirtd`/`xl`**: `time_register_finite` (`libxl_event.c:488-490`) overwrites `ev->abs` in place, then runs `LIBXL_TAILQ_INSERT_SORTED` (`libxl_internal.h:4611-4628`). When `evsearch` visits `ev` itself (already in `CTX->etimes`), `timercmp(&ev->abs, &ev->abs, >)` is `0`, so it breaks and executes `XEN_TAILQ_INSERT_BEFORE(ev, ev, entry)` (`tools/include/xen_list.h:450-455`), setting `ev->entry.tqe_next = ev` and `ev->entry.tqe_prev = &ev->entry.tqe_next` (also unlinking all subsequent timers such as `pas->timeout` from `CTX->etimes`). The next traversal of `CTX->etimes` (any subsequent `libxl__ev_time_register_*` for any qube in `libvirtd`, or `beforepoll_internal`/`afterpoll_check_fds` in `xl`) spins forever while holding `CTX_LOCK`, permanently freezing VM management in dom0.
  - `shown`: **Self-loop in `root->abortables`**: `XEN_LIST_INSERT_HEAD(&root->abortables, &ev->abrt, entry)` (`libxl_event.c:2360`) sets `ev->abrt.entry.le_next = &ev->abrt`, causing an infinite loop if the AO is aborted.
  - `shown`: **Orphaned `osevent_hook_nexus` leading to NULL function pointer call (`SIGSEGV`), `assert()` abort (`SIGABRT`), or heap Use-After-Free in dom0 `libvirtd`**: `osevent_hook_pre_alloc` (`libxl_event.c:300-312`) allocates `nexus2` and overwrites `ev->nexus = nexus2` without clearing `nexus1->ev`. When `nexus1` fires at `t = 1000 ms`, `time_occurs` (`libxl_event.c:630-632`) sets `pas->timeout_retries.func = 0` and invokes `pci_add_qmp_device_add_retry` -> `pci_add_qmp_device_add`. When `nexus2` fires milliseconds later:
    - If `pas` is still alive and `func == 0`, `time_occurs` (`libxl_event.c:630-632`) executes `func(egc, etime, ...)` with `func == NULL` (`SIGSEGV` in `libvirtd`).
    - If `pas` completed before `nexus2` fires (e.g., retry #1 succeeded or failed synchronously within `< 1 ms`), `pci_add_dm_done` (`libxl_pci.c:1558`) calls `libxl__ev_time_deregister(&pas->timeout_retries)`, which returns immediately at `libxl_event.c:610` (`if (!libxl__ev_time_isregistered(ev)) goto out;`) because `func` was already cleared to `0` by `nexus1`, leaving `nexus2->ev` pointing to freed `GCNEW(pas)` memory after `device_pci_add_done` (`1877`) finishes the AO. When `nexus2` then fires in `libvirtd`, `libxl_osevent_occurred_timeout` (`libxl_event.c:1528-1538`) dereferences freed `pas` (running `XEN_TAILQ_REMOVE` and calling `ev->func` from freed heap memory in dom0 `libvirtd`).
    - If `ev->func` was re-armed by another error reply before `nexus2` fires while `qmp` is in `connecting`/`waiting_reply`, calling `pci_add_qmp_device_add` hits `assert(ev->state == qmp_state_disconnected || ev->state == qmp_state_connected)` at `libxl_qmp.c:1886` (`SIGABRT`).

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with a PV64 Linux stub domain and PCI passthrough (`sys-net`, `sys-usb`, or any HVM qube with PCI devices).
  - Config: Qubes OS 4.3 default (`linux-stubdom=True` -> `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN`, `libxl_get_stubdom_id != 0`).
  - XSM: off (Qubes default); QMP channel to stub domain is always connected during PCI attach (boot or `qvm-pci attach`).
  - Could not establish: whether `libvirtd`'s glib timeout dispatcher always invokes `nexus1` before `nexus2` vs reverse order when timestamps differ by `< 1 ms` (both orderings trigger corruption/crash).

- **Decisive observation for a lab test:**
  During a PCI attach to an HVM qube with a stub domain under dom0 `libvirtd` (or `xl`), have the stub domain QMP endpoint respond to `device_add` with a QMP `{"id": ..., "error": {"class": "GenericError", "desc": "test"}}` frame and immediately close the QMP socket within `< 100 ms`. Observe dom0 `libvirtd`/`xl` logging two `"Retrying PCI add 1"` / `"Retrying PCI add 2"` lines milliseconds apart, followed by `libvirtd`/`xl` spinning at 100% CPU under `CTX_LOCK` on the next timer registration (infinite loop in `LIBXL_TAILQ_INSERT_SORTED`), crashing with `SIGSEGV` at `time_occurs` (`func == NULL`), crashing with `SIGABRT` at `libxl_qmp.c:1886`, or triggering ASan heap-use-after-free in `libxl_osevent_occurred_timeout`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 3 -L 1157,1190:tools/libs/light/libxl_pci.c` shows the retry code was introduced in `0f4fd6b6d8` (`libxl: retry QMP PCI device_add`) and has **not** been fixed in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: none of `XSA-57`, `XSA-61`, `XSA-302`, `XSA-476` covers `pci_add_qmp_device_add_cb`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already found in `r44` by lane `XF44-0240`** as `X44-0240-01` (`/srv/qubes-lab/tracker/work/XF44-0240/SUMMARY.md`); no advisory or upstream submission exists yet in `advisories/` or `docs/submissions.md`.

- **Comparison with `r44`:**
  `r44` (`tools/libs/light/libxl_pci.c:1157-1190`) has the **exact same code**.

- **Variants checked:**
  - `xenidx.py similar r43:tools/libs/light/libxl_pci.c:pci_add_qmp_device_add_cb -k 12` and `xenidx.py query --tree r43 "QMP callback registers retry timer without disposing QMP connection" -k 12`, plus `grep -rn libxl__ev_time_register_rel tools/libs/light/`:
    - `pci_remove_qmp_query_cb` (`libxl_pci.c:2144-2202`): **clean** — explicitly calls `libxl__ev_qmp_dispose(gc, qmp)` at line `2161` before registering `&prs->retry_timer` at line `2192`.
    - `pci_remove_qmp_device_del_cb` (`libxl_pci.c:2105-2126`): **clean** — invokes `pci_remove_qmp_retry_timer_cb` directly rather than arming a timer while `qmp` is open.
    - `pci_add_qmp_query_pci_cb` (`libxl_pci.c:1308-1397`): **clean** for this bug — does not register a retry timer; calls `pci_add_dm_done` which disposes `qmp`.
    - `dm_resume_qmp_done` (`libxl_dom_suspend.c:743-750`) and all remaining 22 `libxl__ev_time_register_rel` call sites in `libxl_usb.c`, `libxl_device.c`, `libxl_disk.c`, `libxl_aoutils.c`, `libxl_dom_save.c`, `libxl_remus.c`, `libxl_dm.c`, `libxl_bootloader.c`, `libxl_dom_suspend.c`, `libxl_domain.c`: **clean** — none register a retry timer from inside a QMP callback while leaving `qmp` open.

- **Optional features / Qubes defaults:**
  - Linux stub domain (`linux-stubdom`): default `True` in `qubes-core-admin/templates/libvirt/xen.xml:196` (`<emulator type="stubdom-linux">`, mapping to `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` and non-zero `libxl_get_stubdom_id`). Guest cannot change it.
  - PCI passthrough to HVM qubes (`sys-net`, `sys-usb`): configured by default in Qubes OS (`qubes-core-admin/qubes/ext/pci.py`). Guest cannot change it.
  - `LIBXL_QMP_CMD_TIMEOUT`: compile-time default `10` s (`libxl_internal.h:102`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — Clear event-loop state corruption (tailq/list self-loops, orphaned nexus, NULL function pointer call, `assert` abort, and heap UAF) proven directly from source code.
  - `trigger under Qubes defaults: high` — Directly reachable on default Qubes OS 4.3 HVM qubes with Linux stub domains (`sys-net`, `sys-usb`) during PCI attach via two trivial QMP actions (error reply + disconnect).

---

## LEAD X43-0079-02 | tools/libs/light/libxl_pci.c:246 | `libxl__device_pci_remove_xenstore` relies on untrusted PV frontend reconfiguration and has no forced teardown, letting a PV stub domain retain `xen-pciback` config-space access after detach reports success

- **Path from attacker to line:**
  1. Dom0 detaches a PCI device from a running HVM qube with a PV64 stub domain (or a PV domain with PCI passthrough): `libxl_device_pci_remove` / `libxl_device_pci_destroy` (`libxl_pci.c:2471-2502`) -> `libxl__device_pci_remove_common` (`2378-2426`) -> `do_pci_remove` (`2004-2053`) -> `pci_remove_detached` (`2223-2355`, which calls `xc_deassign_device` for the HVM domain at `2329` and then recursively invokes `libxl__device_pci_remove_common(egc, stubdomid, pci_s, prs->force, stubdom_aodev)` at `2347`).
  2. For the PV stub domain (`domid = stubdomid`, `domtype == LIBXL_DOMAIN_TYPE_PV`), `do_pci_remove` goes straight to `pci_remove_detached` -> `pci_remove_done` (`2365-2376`), which calls `libxl__device_pci_remove_xenstore(gc, prs->domid, &prs->pci)` at line `2373` and **discards its return value** (and `pci_remove_stubdom_done` at `2362` passes `0` to the outer `pci_remove_done`).
  3. Inside `libxl__device_pci_remove_xenstore` (`226-350`), the PV stub domain controls `/local/domain/<stubdomid>/device/pci/0/state`, which drives dom0 `xen-pciback`'s `xen_pcibk_frontend_changed` (`drivers/xen/xen-pciback/xenbus.c:518-560`) and thereby controls `/local/domain/0/backend/pci/<stubdomid>/0/state` read at lines `240`, `247`, and `278`.

- **What the attacker controls and what goes wrong:**
  A compromised PV stub domain (or PV driver domain) controls its own frontend xenstore node `/local/domain/<domid>/device/pci/0/state`. In Linux `xen-pciback`, `xen_pcibk_be_watch` (`drivers/xen/xen-pciback/xenbus.c:659-680`) does **not** handle `XenbusStateReconfiguring`; `xen_pcibk_remove_device()` is only invoked when the untrusted frontend writes `fe_path/state = XenbusStateReconfiguring` (`xenbus.c:530-532`). Meanwhile `libxl__device_pci_remove_xenstore` performs:
  ```c
  /* tools/libs/light/libxl_pci.c:246-282 */
  if (domtype == LIBXL_DOMAIN_TYPE_PV && state_before && atoi(state_before) != 6) {
      if (libxl__wait_for_backend(gc, be_path, GCSPRINTF("%d", XenbusStateConnected)) < 0) {
          LOGD(DEBUG, domid, "pci backend at %s is not ready", be_path);
          return ERROR_FAIL;
      }
  }
  ...
  retry_transaction:
      if (state_before && atoi(state_before) == XenbusStateClosed)
          goto retry_transaction2;
      t = xs_transaction_start(ctx->xsh);
      xs_write(ctx->xsh, t, GCSPRINTF("%s/state-%d", be_path, i), GCSPRINTF("%d", XenbusStateClosing), 1);
      xs_write(ctx->xsh, t, GCSPRINTF("%s/state", be_path), GCSPRINTF("%d", XenbusStateReconfiguring), 1);
      if (!xs_transaction_end(ctx->xsh, t, 0))
          if (errno == EAGAIN)
              goto retry_transaction;

      if (domtype == LIBXL_DOMAIN_TYPE_PV) {
          if (libxl__wait_for_backend(gc, be_path, GCSPRINTF("%d", XenbusStateConnected)) < 0) {
              LOGD(DEBUG, domid, "pci backend at %s is not ready", be_path);
              return ERROR_FAIL;
          }
      }
  ```
  Two distinct failure modes occur:
  - `shown` **(Refusal path — works for any `num >= 1`, even with `force == true`)**: If the PV stub domain ignores `be_path/state = XenbusStateReconfiguring` (or previously left `be_path/state` in a state other than `Connected (4)` or `Closed (6)`), `libxl__wait_for_backend` times out after 10 s and `libxl__device_pci_remove_xenstore` returns `ERROR_FAIL` at line `249` or `280` **before** `retry_transaction2` (`285-334`) and **before** `libxl__device_destroy` (`345`). `xen-pciback` never calls `xen_pcibk_remove_device()`, and the backend xenstore entries remain stuck in `Reconfiguring` (also blocking subsequent PCI attach/detach on that stubdom). Because caller `pci_remove_done` (`2373`) ignores the return value and `pci_remove_stubdom_done` (`2362`) passes `0`, `libxl` reports detach success to dom0/libvirt/qubesd.
  - `shown` **(State-skip path — works for `num >= 2`, returns `0` cleanly)**: After lines `271-272` set `be_path/state = Reconfiguring (7)`, if the PV stub domain flips `fe_path/state` to `XenbusStateConnected (4)` (via a transient state such as `Initialised` without ever writing `XenbusStateReconfiguring`), `xen_pcibk_frontend_changed` (`xenbus.c:534-538`) immediately executes `xenbus_switch_state(xdev, XenbusStateConnected)` without calling `xen_pcibk_reconfigure()` or `xen_pcibk_remove_device()`. `libxl__wait_for_backend` at line `278` immediately succeeds, `retry_transaction2` removes `dev-i` and compacts the xenstore array, `num == 1` (`336`) is false so `libxl__device_destroy` is skipped, and `libxl__device_pci_remove_xenstore` returns **`0`** while `xen-pciback` still exports the physical `struct pci_dev` to the stub domain!
  - `shown` **(Cross-domain / device-access consequence)**: The detached PCI device has already been deassigned from the HVM domain (`xc_deassign_device` at `2329`), so Xen now considers it free in `DOMID_IO` quarantine and allows reassigning it to another HVM domain (without a stubdom, or into dom0 via `libxl_device_pci_assignable_remove` — see `X43-0079-03`), while the still-running compromised PV stub domain retains active `xen-pciback` PCI config-space R/W access (`xen_pcibk_get_pci_dev`) to that physical device. If reassigned to another HVM with a stubdom, `pcistub_device_get_pci_dev` (`pci_stub.c:217`) rejects the new stubdom ("perhaps already in-use?"), permanently pinning the device until the old stubdom is destroyed.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube with PV64 Linux stub domain (`sys-net`, `sys-usb`) or PV domain with PCI passthrough.
  - Operation: live PCI hot-unplug while the PV stub domain remains running (on full VM shutdown, `libxl__destroy_domid` destroys the stub domain, causing `xen-pciback` to observe `XenbusStateUnknown` and disconnect/release the device).
  - Additional Qubes quirk (`r43` / `r44`): in `pci_add_dm_done` (`libxl_pci.c:1552`), `if (!libxl_get_stubdom_id(CTX, domid))` skips `libxl__device_pci_add_xenstore` for HVM domains that have a stub domain, so `backend/pci/<hvm_domid>/0` is not created on HVM+stubdom coldplug; live `qvm-pci detach` on an HVM+stubdom qube only reaches `libxl__device_pci_remove_common(stubdomid)` when invoked on the stubdom directly or if an HVM backend entry exists. On a PV domain with PCI passthrough (enabled via `qubes.enable_insecure_pv_passthrough`), `libxl__device_pci_remove_xenstore` is hit directly on hot-unplug.
  - XSM: off (Qubes default).

- **Decisive observation for a lab test:**
  Attach two PCI devices (or one device) to a PV stub domain or PV guest, prevent its frontend from transitioning to `XenbusStateReconfiguring` (either ignoring `Reconfiguring` or flipping `fe_path/state` directly back to `XenbusStateConnected`), and detach one PCI device via `libxl_device_pci_remove` / `xl pci-detach`. Observe `libxl` reporting success (exit 0) while the stub domain/PV guest can still issue `XEN_PCI_OP_conf_read`/`conf_write` through `xen-pciback` on the detached BDF and `pcistub_device_get_pci_dev` still reports `psdev->pdev != NULL`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 3 -L :libxl__device_pci_remove_xenstore:tools/libs/light/libxl_pci.c` shows the latest commit is Qubes patch `a293af484b` (patch 601, `libxl: do not wait for backend on PCI remove when backend already closed`), which only bypasses the wait when `state_before == XenbusStateClosed (6)`; the defect is unfixed in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: none of `XSA-57`, `XSA-61`, `XSA-302`, `XSA-476` fixes PV frontend non-cooperation in `libxl__device_pci_remove_xenstore`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already found in `r44` by lanes `XF44-0240` (`X44-0240-03`) and `XF44-0241` (`pci_remove_done`)**; no advisory or upstream submission yet in `advisories/` or `docs/submissions.md`.

- **Comparison with `r44`:**
  `r44` (`tools/libs/light/libxl_pci.c:230-354`) has the **exact same code**.

- **Variants checked:**
  - `xenidx.py similar r43:tools/libs/light/libxl_pci.c:libxl__device_pci_remove_xenstore -k 12` and `xenidx.py query --tree r43 "wait for backend xenstore state before removing device entries on PV remove" -k 12`:
    - `libxl__initiate_device_generic_remove` (`libxl_device.c:1034-1154`): **clean** — supports `force` teardown and destroys backend xenstore on timeout/force via `device_destroy_be_watch_cb`.
    - `libxl__device_pci_add_xenstore` (`libxl_pci.c:134-224`): **clean** — PV wait failure on attach simply aborts attach cleanly without leaving an already-detached device exported.
    - `qemu_pci_remove_xenstore` (`libxl_pci.c:1927-1961`): has an unrelated unchecked `NULL` deref on `strlen(state)` (noted under `X43-0079-04`); skips wait on `force`.

- **Optional features / Qubes defaults:**
  - Qubes patch `0601-libxl-do-not-wait-for-backend-on-PCI-remove-when-bac.patch`: enabled by default in Qubes `r43` and `r44`, only bypasses wait when `state_before == 6 (Closed)`. Guest cannot change it.
  - Live PCI hot-unplug (`qvm-pci detach` while VM stays running): optional user/admin action (`qubes-core-admin/qubes/ext/pci.py:488-538`). Guest cannot trigger it directly.

- **Ratings:**
  - `defect: high` — Protocol and error-handling flaw allowing an untrusted PV frontend to defeat `xen-pciback` revocation while `libxl` reports detach success.
  - `trigger under Qubes defaults: low` — Requires live PCI hot-unplug while the PV stub domain stays running (and is further constrained on HVM+stubdom by `pci_add_dm_done:1552` skipping HVM xenstore backend creation); full VM shutdown destroys the stub domain and disconnects `xen-pciback`.

---

## LEAD X43-0079-03 | tools/libs/light/libxl_pci.c:910 | `libxl__device_pci_assignable_remove` de-quarantines PCI device from `DOMID_IO` back to dom0 IOMMU before unbinding `xen-pciback` and ignores `pciback_dev_unassign` failure

- **Path from attacker to line:**
  1. A PCI device was previously passed through to an untrusted driver domain (`sys-net`/`sys-usb`) and detached (or left attached to a compromised PV stub domain in `xen-pciback` via `X43-0079-02` while `pdev->domain == dom_io` in Xen).
  2. Dom0 reclaims the PCI device from `xen-pciback` back to dom0 via `libxl_device_pci_assignable_remove` (`libxl_pci.c:967-977`, e.g., `xl pci-assignable-remove` or `libvirt` `virNodeDeviceReAttach`) -> `libxl__device_pci_assignable_remove` (`895-952`).

- **What the attacker controls and what goes wrong:**
  `libxl__device_pci_assignable_remove` executes `xc_deassign_device(ctx->xch, DOMID_IO, ...)` **before** unbinding the device from `xen-pciback`, ignores the return value of `pciback_dev_unassign()`, and never resets the device after unbinding:
  ```c
  /* tools/libs/light/libxl_pci.c:909-925 */
      /* De-quarantine */
      rc = xc_deassign_device(ctx->xch, DOMID_IO, pci_encode_bdf(pci));
      if ( rc < 0 ) {
          LOG(ERROR, "failed to de-quarantine "PCI_BDF, pci->domain, pci->bus,
              pci->dev, pci->func);
          return ERROR_FAIL;
      }

      /* Unbind from pciback */
      if ( (rc = pciback_dev_is_assigned(gc, pci)) < 0 ) {
          return ERROR_FAIL;
      } else if ( rc ) {
          pciback_dev_unassign(gc, pci);
      } else {
          LOG(WARN, "Not bound to pciback");
      }
  ```
  In Xen `deassign_device` (`xen/drivers/passthrough/pci.c:920-954`), calling `xc_deassign_device(DOMID_IO)` when `pdev->domain == dom_io` immediately reassigns the device's IOMMU context from `dom_io` quarantine back to `hardware_domain` (**dom0**) and clears `pdev->quarantine = false`.
  Consequences:
  - `shown`: **Ordering inversion against XSA-302 quarantine**: between line `910` (device moved into dom0's IOMMU) and line `921` (`pciback_dev_unassign` unbinding from `xen-pciback`, which triggers `pcistub_remove` -> `xen_pcibk_release_pci_dev` -> FLR only if still owned by a guest), the device is mapped into dom0's IOMMU while still bound to `xen-pciback` (and before any unbind-time FLR). Compare with `libxl__device_pci_assignable_add` (`813,835,851`), which correctly unbinds dom0's driver before quarantining.
  - `shown`: **Ignored `pciback_dev_unassign` error (`921`)**: if `pciback_dev_unassign(gc, pci)` returns `ERROR_FAIL` (e.g., `sysfs_dev_unbind` or `remove_slot` fails), `libxl__device_pci_assignable_remove` silently continues without re-quarantining the device into `DOMID_IO` or returning an error.
  - `inferred`: **Dom0 IOMMU exposure when composed with `X43-0079-02` (or un-reset device DMA)**: if a compromised PV stub domain retained `xen-pciback` config-space access via `X43-0079-02` while `pdev->domain == dom_io`, it can configure/enable Bus Master or trigger DMA/MSI right before or during lines `910-921` (or persistently if `pciback_dev_unassign` fails) against dom0's IOMMU, defeating XSA-302 quarantine protection for dom0.

- **Preconditions under Qubes defaults:**
  - Domain type: compromised driver domain / PV stub domain that previously controlled a passthrough PCI device.
  - Operation: dom0 explicitly calls `libxl_device_pci_assignable_remove` (`xl pci-assignable-remove` or `virNodeDeviceReAttach`) to return a previously passed-through PCI device to dom0.
  - Qubes default: `qubes-core-admin/qubes/ext/pci.py` binds passthrough PCI devices to `xen-pciback` (`bind_pci_to_pciback`, lines `467,549`) and does **not** automatically call `libxl_device_pci_assignable_remove` on VM shutdown or `qvm-pci detach`; returning a PCI device to dom0 requires manual admin action.
  - XSM: off (Qubes default); Xen `iommu=quarantine=scratch-page` (Qubes default).

- **Decisive observation for a lab test:**
  With a PCI device in `DOMID_IO` quarantine and still exported in `xen-pciback` to a PV stub domain (per `X43-0079-02`), trace `xc_deassign_device(DOMID_IO)` vs `/sys/bus/pci/drivers/pciback/unbind` during `xl pci-assignable-remove <bdf>`. Observe Xen's IOMMU reassigning `<bdf>` to `dom0` (`d0`) **before** `xen-pciback` releases the stub domain's `psdev->pdev` ownership, and observe that if `pciback/unbind` fails, `xl pci-assignable-remove` still leaves `<bdf>` assigned to `dom0` (de-quarantined) and returns `0` when `rebind == 0`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 3 -L :libxl__device_pci_assignable_remove:tools/libs/light/libxl_pci.c` shows this ordering dates back to `319f9a0ba94c` (XSA-302) and `57bff091f4`, and is **unfixed** in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: `XSA-302` (`319f9a0ba94c`) introduced line `910` in this exact order before line `921` and did not check line `921`'s return code.
  - Tracker grep (`/srv/qubes-lab/tracker`): **not previously reported** (`XF44-0240` did not flag `libxl__device_pci_assignable_remove`; no hits in `advisories/` or `docs/submissions.md`).

- **Comparison with `r44`:**
  `r44` (`tools/libs/light/libxl_pci.c:899-956`) has the **exact same code**.

- **Variants checked:**
  - `xenidx.py similar r43:tools/libs/light/libxl_pci.c:libxl__device_pci_assignable_remove -k 12` and `xenidx.py query --tree r43 "deassign PCI device from DOMID_IO quarantine before unbinding pciback" -k 12`:
    - `libxl__device_pci_assignable_add` (`libxl_pci.c:760-859`): **clean** — unbinds dom0 driver (`813`) and binds `pciback` (`835`) before calling `xc_assign_device(DOMID_IO)` (`851`), and checks every return value.
    - `pciback_dev_unassign` (`libxl_pci.c:741-758`): **clean** — propagates `ERROR_FAIL` from `sysfs_dev_unbind` (`744`) and `sysfs_write_bdf` (`751`), which caller `libxl__device_pci_assignable_remove:921` discards.
    - `pci_remove_detached` (`libxl_pci.c:2223-2355`): already covered separately in `EXP-U67` (`xc_deassign_device` failure overwritten by `rc = 0` at `2352`).

- **Optional features / Qubes defaults:**
  - `iommu=quarantine`: enabled by default in Qubes OS (`iommu=quarantine=scratch-page` in Xen cmdline). Guest cannot change it.
  - `libxl_device_pci_assignable_remove` invocation: not called automatically by `qubes-core-admin`; requires manual admin `xl pci-assignable-remove` or `virNodeDeviceReAttach`. Guest cannot invoke it.

- **Ratings:**
  - `defect: medium` — Clear quarantine-ordering inversion (`deassign DOMID_IO` before `pciback_dev_unassign`) plus unchecked error return from `pciback_dev_unassign`.
  - `trigger under Qubes defaults: low` — Qubes keeps passthrough PCI devices bound to `xen-pciback` and does not automatically return them to dom0; requires manual admin reattach plus either a stale `pciback` holder (`X43-0079-02`) or a device that requires unbind-time reset.

---

## LEAD X43-0079-04 | tools/libs/light/libxl_pci.c:1074 | `qemu_pci_add_xenstore` dereferences unchecked `NULL` pointers from stubdom-writable xenstore `/parameter` and `/state` (`SIGSEGV` in dom0 `libxl`, `r43`-only)

- **Path from attacker to line:**
  1. Dom0 attaches a PCI device to an HVM qube configured with `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL` (MiniOS stub domain): `do_pci_add` (`libxl_pci.c:1161-1170`) -> `pci_add_qemu_trad_watch_state_cb` (`1191-1212`) -> `qemu_pci_add_xenstore` (`1042-1081`).
  2. `qemu_pci_add_xenstore` reads `/local/domain/<dm_domid>/device-model/<domid>/state` at line `1053` and `/local/domain/<dm_domid>/device-model/<domid>/parameter` at line `1070`, both owned by and writable/removable by the untrusted stub domain `dm_domid`.

- **What the attacker controls and what goes wrong:**
  The stub domain `dm_domid` has full write/remove permissions on `/local/domain/<dm_domid>/device-model/<domid>/{state,parameter}`. `qemu_pci_add_xenstore` reads both nodes via `libxl__xs_read` (which returns `NULL` if the node does not exist) and passes them directly to `sscanf` and `strlen` without `NULL` checks:
  ```c
  /* tools/libs/light/libxl_pci.c:1051-1080 */
      dm_domid = libxl_get_stubdom_id(CTX, domid);
      path = DEVICE_MODEL_XS_PATH(gc, dm_domid, domid, "/state");
      state = libxl__xs_read(gc, XBT_NULL, path);
      ...
      libxl__qemu_traditional_cmd(gc, domid, "pci-ins");
      rc = libxl__wait_for_device_model_deprecated(gc, domid, NULL, NULL,
                                        pci_ins_check, state);
      path = DEVICE_MODEL_XS_PATH(gc, dm_domid, domid, "/parameter");
      vdevfn = libxl__xs_read(gc, XBT_NULL, path);
      path = DEVICE_MODEL_XS_PATH(gc, dm_domid, domid, "/state");
      if ( rc < 0 )
          LOGD(ERROR, domid, "qemu refused to add device: %s", vdevfn);
      else if ( sscanf(vdevfn, "0x%x", &pci->vdevfn) != 1 ) {
          LOGD(ERROR, domid, "wrong format for the vdevfn: '%s'", vdevfn);
          rc = -1;
      }
      xs_write(ctx->xsh, XBT_NULL, path, state, strlen(state));
  ```
  Consequences:
  - `shown`: **Dom0 `libxl`/`libvirtd` `SIGSEGV` at line `1074`**: after receiving `pci-ins`, the compromised stub domain deletes `/parameter` and writes `"pci-inserted"` to `/state`. `libxl__wait_for_device_model_deprecated` returns `rc = 0`, line `1070` returns `vdevfn == NULL`, and `sscanf(NULL, "0x%x", &pci->vdevfn)` at line `1074` immediately crashes dom0 `libxl`/`libvirtd` with `SIGSEGV`.
  - `shown`: **Dom0 `libxl`/`libvirtd` `SIGSEGV` at line `1078`**: if the stub domain removes `/state` between `pci_add_qemu_trad_watch_state_cb:1203` (`"running"`) and line `1053` (so `state == NULL`), and then writes `"pci-inserted"` or `"pci-insert-failed"` to `/state`, `strlen(NULL)` at line `1078` immediately crashes dom0 `libxl`/`libvirtd` with `SIGSEGV`.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube using `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL` (`linux-stubdom` disabled, or missing `/libxl/<domid>/dm-version` which defaults to `QEMU_XEN_TRADITIONAL` at `libxl_internal.c:390-391`).
  - Under Qubes OS 4.3 defaults, `qubes-core-admin/templates/libvirt/xen.xml:196-200` defaults `linux-stubdom` to `True` (`<emulator type="stubdom-linux">`, which uses `QEMU_XEN`), and MiniOS `qemu-xen-traditional` stubdom is deprecated/non-default.
  - XSM: off (Qubes default).

- **Decisive observation for a lab test:**
  On an HVM qube running `qemu-xen-traditional` with a stub domain on Xen `r43`, have the stub domain delete `/local/domain/<dm_domid>/device-model/<domid>/parameter` and write `"pci-inserted"` to `.../state` upon receiving `pci-ins` during `xl pci-attach`. Observe dom0 `xl`/`libvirtd` terminating with `SIGSEGV` in `sscanf` at `libxl_pci.c:1074` (or in `strlen` at `libxl_pci.c:1078` when `.../state` is deleted prior to line `1053`).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -S qemu_pci_add_xenstore` shows `qemu_pci_add_xenstore` was **removed** in commit `19ab8356ab` (`tools: remove support for running a guest with qemu-traditional`). It remains present in `r43` (Xen 4.19.6-9).
  - `xsa-history.tsv`: none of `XSA-57`, `XSA-61`, `XSA-302`, `XSA-476` fixed these `NULL` dereferences.
  - Tracker grep (`/srv/qubes-lab/tracker`): **not previously reported** (`r44` does not contain this function; zero hits in `advisories/`, `docs/submissions.md`, or `work/`).

- **Comparison with `r44`:**
  **Not present in `r44`** — removed by upstream commit `19ab8356ab`.

- **Variants checked:**
  - `xenidx.py similar r43:tools/libs/light/libxl_pci.c:qemu_pci_add_xenstore -k 12` and `xenidx.py query --tree r43 "xs_read device-model state or parameter passed to strlen or sscanf without NULL check" -k 12`:
    - `qemu_pci_remove_xenstore` (`libxl_pci.c:1927-1961`, outside chunk lines 1-1415, also `r43`-only): **same bug** — reads `state = libxl__xs_read(gc, XBT_NULL, path)` (`1938`) from stubdom-writable `device-model/<domid>/state` and passes it unchecked to `strlen(state)` at line `1958` (`SIGSEGV` if `/state` is removed).
    - `libxl__device_pci_from_xs_be` (`libxl_pci.c:2504-2551`): reads `dev-%d` from dom0-owned `be_path`, not stubdom-writable xenstore.

- **Optional features / Qubes defaults:**
  - `linux-stubdom` VM feature: defaults to `True` (`stubdom-linux` / `QEMU_XEN`) in `qubes-core-admin/templates/libvirt/xen.xml:196`. Only `linux-stubdom=False` selects `type="stubdom"` (`qemu-xen-traditional`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — Deterministic `NULL` pointer dereference (`SIGSEGV`) in dom0 `libxl`/`libvirtd` triggered directly by deleting stubdomain-writable xenstore keys.
  - `trigger under Qubes defaults: low` — Requires non-default `qemu-xen-traditional` (`linux-stubdom=False`); Qubes OS 4.3 defaults to `stubdom-linux` (`QEMU_XEN`), and `qemu-xen-traditional` is already removed in `r44`.

---

## LEAD X43-0079-05 | tools/libs/light/libxl_pci.c:1036 | `pci_ins_check` dereferences unchecked `NULL` `orig_state` in `strcmp()` when stubdom deletes `device-model/<domid>/state` (`SIGSEGV` in dom0 `libxl`, `r43`-only)

- **Path from attacker to line:**
  1. Dom0 attaches a PCI device to an HVM qube configured with `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL`: `do_pci_add` (`libxl_pci.c:1161-1170`) -> `pci_add_qemu_trad_watch_state_cb` (`1191-1212`) -> `qemu_pci_add_xenstore` (`1053`, reads `state` from stubdom-writable `device-model/<domid>/state`, passes it as `priv` to `libxl__wait_for_device_model_deprecated` at `1067-1068`).
  2. `libxl__wait_for_device_model_deprecated` (`libxl_device.c:1473-1490`) -> `libxl__xenstore_child_wait_deprecated` (`libxl_exec.c:160-205`) reads `p` from `.../state` and invokes `pci_ins_check(gc, domid, p, state)` (`libxl_exec.c:202`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `/local/domain/<dm_domid>/device-model/<domid>/state`. If the stub domain deletes `.../state` before `qemu_pci_add_xenstore:1053` reads it, `orig_state` (`priv`) is `NULL`. When the stub domain subsequently writes any non-terminal string (e.g., `"running"`) to `.../state`, `libxl__xenstore_child_wait_deprecated` invokes `pci_ins_check`:
  ```c
  /* tools/libs/light/libxl_pci.c:1028-1040 */
  static int pci_ins_check(libxl__gc *gc, uint32_t domid, const char *state, void *priv)
  {
      char *orig_state = priv;

      if ( !strcmp(state, "pci-insert-failed") )
          return -1;
      if ( !strcmp(state, "pci-inserted") )
          return 0;
      if ( !strcmp(state, orig_state) )
          return 1;

      return 1;
  }
  ```
  (Note also that lines `1036-1039` return `1` unconditionally whether `strcmp(state, orig_state)` matches or not, making the `strcmp` entirely redundant while introducing a `NULL` dereference.)
  - `shown`: **Dom0 `libxl`/`libvirtd` `SIGSEGV` at line `1036`**: `strcmp(state, NULL)` dereferences `NULL` and crashes dom0 `libxl`/`libvirtd`.

- **Preconditions under Qubes defaults:**
  - Same as `X43-0079-04`: requires non-default `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL` (`linux-stubdom=False` in Qubes 4.3, where `qubes-core-admin/templates/libvirt/xen.xml:196` defaults `linux-stubdom` to `True`).
  - XSM: off (Qubes default).

- **Decisive observation for a lab test:**
  On an HVM qube running `qemu-xen-traditional` with a stub domain on Xen `r43`, have the stub domain delete `/local/domain/<dm_domid>/device-model/<domid>/state` immediately after triggering `pci_add_qemu_trad_watch_state_cb` (before line `1053` reads it) and then write `"running"` to `.../state`. Observe dom0 `xl`/`libvirtd` crashing with `SIGSEGV` in `strcmp` called from `pci_ins_check` (`libxl_pci.c:1036`).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `pci_ins_check` was **removed** in commit `19ab8356ab` (`tools: remove support for running a guest with qemu-traditional`). Present in `r43` (Xen 4.19.6-9).
  - `xsa-history.tsv`: not covered by `XSA-57`, `XSA-61`, `XSA-302`, or `XSA-476`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **not previously reported** (`r44` does not contain `pci_ins_check`; zero hits in `advisories/`, `docs/submissions.md`, or `work/`).

- **Comparison with `r44`:**
  **Not present in `r44`** — removed by upstream commit `19ab8356ab`.

- **Variants checked:**
  - `xenidx.py similar r43:tools/libs/light/libxl_pci.c:pci_ins_check -k 12`:
    - `pvcontrol_acked` (`libxl_domain.c:832-838`): **clean** — explicitly checks `if (!state || !strcmp(state, ""))`.
    - `domain_suspend_pvcontrol_acked` (`libxl_dom_suspend.c:232-236`): **clean** — delegates to `pvcontrol_acked` / checks `NULL`.
    - `check_qemu_running` (`libxl_pci.c:1083-1102`): **clean** — explicitly checks `if (!state || strcmp(state, "running"))`.

- **Optional features / Qubes defaults:**
  - `linux-stubdom` VM feature: defaults to `True` (`stubdom-linux` / `QEMU_XEN`) in `qubes-core-admin/templates/libvirt/xen.xml:196`. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional `NULL` pointer dereference in redundant `strcmp(state, orig_state)` inside dom0 `libxl`.
  - `trigger under Qubes defaults: low` — Requires non-default `qemu-xen-traditional` (`linux-stubdom=False`) and a narrow timing window before line `1053`; already removed in `r44`.

---

## LEAD X43-0079-06 | tools/libs/light/libxl_pci.c:1378 | `pci_add_qmp_query_pci_cb` accepts unvalidated QMP `function` into `pci->vdevfn`, allowing a non-stubdom restricted QEMU to skip `libxl__device_pci_reset()` on detach/destroy

- **Path from attacker to line:**
  1. Dom0 attaches a PCI device to an HVM qube using `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN`: `libxl__device_pci_add` (`1681-1759`) -> `device_pci_add_stubdom_done` (`1796-1848`) -> `do_pci_add` (`1171-1178`) -> `pci_add_qmp_device_add` (`1214-1262`) -> `pci_add_qmp_device_add_cb` (`1290-1291`, sends QMP `query-pci`) -> `qmp_ev_handle_message` (`libxl_qmp.c:1776`) -> `pci_add_qmp_query_pci_cb` (`1308-1397`).
  2. `pci_add_qmp_query_pci_cb` sets `pci->vdevfn = PCI_DEVFN(dev_slot, dev_func)` at line `1378`, then calls `pci_add_dm_done` (`1396`), which writes `vdevfn-%d` to backend xenstore via `libxl__device_pci_add_xenstore` (`1553`) -> `libxl_create_pci_backend_device` (`59-60`) **only when `!libxl_get_stubdom_id(CTX, domid)`** (`1552`).
  3. On later detach or domain destroy, `libxl__device_pci_from_xs_be` (`2519-2521`) restores `pci->vdevfn`, and `pci_remove_detached` (`2324-2326`) skips `libxl__device_pci_reset()` whenever `(pci->vdevfn & 0x7) != 0`.

- **What the attacker controls and what goes wrong:**
  A compromised QEMU controls the `slot` and `function` integers in its QMP `query-pci` response. `pci_add_qmp_query_pci_cb` masks them to 5 and 3 bits via `PCI_DEVFN` (`libxl_internal.h:760`), but never validates `dev_func` against `0` (for single-function passthrough, where `device_pci_add_stubdom_done:1838` forces virtual function 0) or against requested `PCI_FUNC(pci->vdevfn)`:
  ```c
  /* tools/libs/light/libxl_pci.c:1365-1381 */
               o = libxl__json_map_get("slot", device, JSON_INTEGER);
               if (!o) {
                   rc = ERROR_QEMU_API;
                   goto out;
               }
               dev_slot = libxl__json_object_get_integer(o);
               o = libxl__json_map_get("function", device, JSON_INTEGER);
               if (!o) {
                   rc = ERROR_QEMU_API;
                   goto out;
               }
               dev_func = libxl__json_object_get_integer(o);

               pci->vdevfn = PCI_DEVFN(dev_slot, dev_func);
  ```
  Consequences:
  - `shown`: **Bypass of `libxl__device_pci_reset()` on detach/destroy in non-stubdom restricted-QEMU configurations**: if QEMU returns `"function": 1` (or any non-zero low 3 bits) for a single-function passthrough PCI device, `pci->vdevfn` has `(pci->vdevfn & 0x7) != 0`. When `!libxl_get_stubdom_id(CTX, domid)`, `pci_add_dm_done:1553` persists `vdevfn-%d` to backend xenstore and domain config. On detach/destroy, `pci_remove_detached:2324` (`if ((pci->vdevfn & 0x7) == 0) libxl__device_pci_reset(...)`) skips PCI reset entirely, leaving device firmware/DMA state un-reset across reassignment.
  - `shown` **(Mitigation under Qubes defaults)**: under Qubes OS default HVM-with-stubdomain (`libxl_get_stubdom_id(CTX, domid) != 0`), `pci_add_dm_done:1552` skips `libxl__device_pci_add_xenstore` for the HVM domain, so `pas->pci.vdevfn` is discarded at `device_pci_add_done:1875` and does not reach `pci_remove_detached:2324`.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube **without** a stub domain (`libxl_get_stubdom_id == 0`) running untrusted/restricted dom0 QEMU (`dm_restrict=1`).
  - Under Qubes OS 4.3 defaults, HVM qubes run QEMU inside a Linux stub domain (`linux-stubdom=True`, `qubes-core-admin/templates/libvirt/xen.xml:196`) and do not run dom0 QEMU with `dm_restrict=1`.
  - XSM: off (Qubes default).

- **Decisive observation for a lab test:**
  On an HVM domain without a stub domain (`dm_restrict=1`), have QEMU reply to QMP `query-pci` with `"function": 1` for a single-function passthrough PCI device (`pci->func == 0`). Observe `/local/domain/0/backend/pci/<domid>/0/vdevfn-0` recording `(vdevfn & 0x7) == 1`, and observe `pci_remove_detached` (`libxl_pci.c:2324`) skipping `libxl__device_pci_reset()` (no write to `pciback/do_flr` or sysfs `reset`) on `xl pci-detach` / `xl destroy`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `pci_add_qmp_query_pci_cb` has the same unvalidated `PCI_DEVFN(dev_slot, dev_func)` assignment (`dev-qubes` `119f9b8f47`).
  - `xsa-history.tsv`: none of `XSA-57`, `XSA-61`, `XSA-302`, `XSA-476` covers QMP `function` validation.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already found in `r44` by lane `XF44-0240`** as `X44-0240-04` (`/srv/qubes-lab/tracker/work/XF44-0240/SUMMARY.md`); no advisory or upstream submission yet in `advisories/` or `docs/submissions.md`.

- **Comparison with `r44`:**
  `r44` (`tools/libs/light/libxl_pci.c:1201-1290`) has the **exact same code**.

- **Variants checked:**
  - `xenidx.py similar r43:tools/libs/light/libxl_pci.c:pci_add_qmp_query_pci_cb -k 10` and `xenidx.py query --tree r43 "QMP JSON integer parsed without range check into device address or vdevfn" -k 10`:
    - `pci_remove_qmp_query_cb` (`libxl_pci.c:2144-2202`): only reads `qdev_id` string, not `slot`/`function`.
    - `set_vcpuonline_qmp_query_hotpluggable_cpus` (`libxl_domain.c:2034-2070`) and `qmp_parse_query_cpus` (`libxl_domain.c:1838-1865`): parse CPU IDs, not PCI `vdevfn`.

- **Optional features / Qubes defaults:**
  - `linux-stubdom`: defaults to `True` in `qubes-core-admin/templates/libvirt/xen.xml:196` (so `libxl_get_stubdom_id != 0` and `pci_add_dm_done:1552` discards `pas->pci.vdevfn`). Guest cannot change it.
  - `dm_restrict`: not enabled by Qubes OS (Qubes isolates QEMU in a stub domain instead of restricted dom0 QEMU). Guest cannot change it.

- **Ratings:**
  - `defect: medium` — Missing validation of untrusted QMP `function` field allows spoofing `vdevfn & 0x7` to bypass downstream PCI reset in non-stubdom restricted QEMU setups.
  - `trigger under Qubes defaults: low` — Under default Qubes HVM-with-stubdomain, `pci_add_dm_done:1552` skips `libxl__device_pci_add_xenstore` and discards `pas->pci.vdevfn`; non-stubdom `dm_restrict=1` is not used by Qubes OS.
