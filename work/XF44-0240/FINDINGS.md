# Findings — X44-0240 (`tools/libs/light/libxl_pci.c:1-1465`, tree `r44`)

## LEAD X44-0240-01 | tools/libs/light/libxl_pci.c:1172 | Stubdomain QMP error followed by disconnect/unexpected JSON double-registers `pas->timeout_retries`, corrupting `CTX->etimes`/`root->abortables` and causing dom0 libxl hang, assert crash, or UAF

- **Path from the attacker to the line:**
  - Attacker: compromised PV64 Linux stub domain (`qemu` / stubdom user space) controlling the QMP stream over vchan (`/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan`), bridged raw to dom0 Unix socket `/var/run/xen/qmp-libxl-<guest_domid>` by `qmp-proxy` (`tools/libs/light/libxl_dm.c:2423-2429`).
  - Dom0 PCI attach (at HVM boot or live hot-plug via `qvm-pci attach` -> `qubes-core-admin/qubes/ext/pci.py:468` `vm.libvirt_domain.attachDevice(...)` -> `libxl_device_pci_add` `libxl_pci.c:1548-1560`) -> `libxl__device_pci_add` (`libxl_pci.c:1586-1660`) -> `device_pci_add_stubdom_done` (`libxl_pci.c:1701-1747`) -> `do_pci_add` (`libxl_pci.c:1064-1094`, registers `pas->timeout` for 10s) -> `pci_add_qmp_device_add` (`libxl_pci.c:1107-1151`, sets `qmp->callback = pci_add_qmp_device_add_cb` at `1148` and sends QMP `device_add` at `1149`).
  - First reply (QMP error JSON): `qmp_ev_fd_callback` (`libxl_qmp.c:1477`) -> `qmp_ev_callback_readable` (`libxl_qmp.c:1602`) -> `qmp_ev_handle_message` (`libxl_qmp.c:1819-1830`, sets `ev->state = qmp_state_connected` at `1828`, leaving `ev->efd` registered with `POLLIN` via `qmp_ev_ensure_reading_writing` at `libxl_qmp.c:1233,1244`) -> `pci_add_qmp_device_add_cb` (`libxl_pci.c:1157-1177`).
  - Second event (socket close/`POLLHUP`, malformed JSON, or any non-event QMP message arriving within 1000 ms while `ev->state == qmp_state_connected`): `qmp_ev_fd_callback` (`libxl_qmp.c:1442-1498`, `goto error:` calls `libxl__ev_qmp_dispose` at `1495` — which calls `libxl__ev_qmp_init` at `1979`, preserving `ev->ao`, `ev->domid`, and `ev->callback` per `1901-1926` — and then invokes `ev->callback(egc, ev, NULL, rc)` at `1498`) -> re-enters `pci_add_qmp_device_add_cb` (`libxl_pci.c:1157-1177`) -> calls `libxl__ev_time_register_rel` (`libxl_pci.c:1172`) a second time on the already-registered `&pas->timeout_retries`.

- **What the attacker controls and what goes wrong:**
  - In `tools/libs/light/libxl_pci.c:1157-1190`:
    ```c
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
  - Unlike `pci_remove_qmp_query_cb` (`libxl_pci.c:1994,2025`), `pci_add_qmp_device_add_cb` does not call `libxl__ev_qmp_dispose(gc, qmp)` before registering `&pas->timeout_retries`, and does not guard against `&pas->timeout_retries` already being registered (`libxl__ev_time_isregistered`).
  - When the stubdomain replies to `device_add` with a valid QMP error (e.g. `{"error":{"class":"GenericError","desc":"..."},"id":<id>}`), `qmp_ev_handle_message` (`libxl_qmp.c:1828`) transitions `qmp` to `qmp_state_connected` (keeping `efd` polled for `POLLIN`) and calls `pci_add_qmp_device_add_cb` with `rc = ERROR_QMP_GENERIC_ERROR`. That first call registers `&pas->timeout_retries` for 1000 ms and returns.
  - When the stubdomain then closes the QMP connection (`POLLHUP`) or sends any unexpected/malformed JSON within 1000 ms, `qmp_ev_fd_callback` (`libxl_qmp.c:1495-1498`) calls `libxl__ev_qmp_dispose(gc, ev)` (leaving `qmp->domid` and `qmp->callback` intact) and calls `pci_add_qmp_device_add_cb` a second time with `rc = ERROR_PROTOCOL_ERROR_QMP`. Because `pas->retries` is `1 < 10`, line 1172 calls `libxl__ev_time_register_rel` again on the already-registered `&pas->timeout_retries`.
  - Consequences:
    1. (`shown`) **`root->abortables` intrusive linked-list self-cycle:** `libxl__ev_time_register_rel` (`libxl_event.c:580`) -> `time_register_abortable` (`536`) -> `libxl__ao_abortable_register` (`2360`) executes `XEN_LIST_INSERT_HEAD(&root->abortables, abrt, entry)` when `abrt` is already at the head of `root->abortables`, setting `abrt->entry.le_next = abrt`.
    2. (`shown`) **`CTX->etimes` intrusive tailq self-cycle and permanent infinite loop under `CTX_LOCK`:** `time_register_finite` (`libxl_event.c:488-490`) overwrites `ev->abs` with the new timestamp and then calls `LIBXL_TAILQ_INSERT_SORTED(&CTX->etimes, entry, ev, evsearch, ..., timercmp(&ev->abs, &evsearch->abs, >))` (`libxl_internal.h:4567-4584`). When `evsearch` reaches `ev` itself (already in `CTX->etimes`), `timercmp(&ev->abs, &ev->abs, >)` is false, so it breaks with `elm_search == ev` and executes `XEN_TAILQ_INSERT_BEFORE(ev, ev, entry)`, setting `ev->entry.tqe_next = ev` and `ev->entry.tqe_prev = &ev->entry.tqe_next`. This runs unconditionally whether or not `CTX->osevent_hooks` is installed. Any subsequent `LIBXL_TAILQ_INSERT_SORTED` with a later deadline (including any timer registered for another domain on a shared `libxl_ctx`, such as in `libvirtd`) or any `beforepoll_internal`/`afterpoll_internal` traversal spins infinitely while holding `CTX_LOCK`, permanently wedging the dom0 toolstack process.
    3. (`shown`) **Orphaned `osevent_hook_nexus`, `assert()` crash, or use-after-free + indirect function call when `CTX->osevent_hooks` is registered (e.g. `libvirtd`):** `time_register_finite` (`libxl_event.c:483`) calls `OSEVENT_HOOK(timeout, register, alloc, ...)` -> `osevent_hook_pre_alloc` (`libxl_event.c:300-312`), which has no assertion that `ev->nexus` is NULL; it allocates a second nexus `N2` with `N2->ev = ev` and overwrites `ev->nexus = N2`, leaving the first nexus `N1` registered with the host event loop with `N1->ev == &pas->timeout_retries`.
       - If `N1` fires first and triggers `pci_add_qmp_device_add_retry` -> `pci_add_qmp_device_add` -> `libxl__ev_qmp_send`, and `N2` fires while `qmp->state` is `waiting_lock`/`connecting`/`waiting_reply`, `libxl__ev_qmp_send` (`libxl_qmp.c:1939`) aborts on `assert(ev->state == qmp_state_disconnected || ev->state == qmp_state_connected)`.
       - If `pci_add_dm_done` completes the AO and frees `pas` (via `GC_FREE`) before the orphaned nexus timer fires, `libxl__ev_time_deregister` (`libxl_event.c:502-503`) only clears `N2->ev = 0` (leaving `N1->ev` pointing into freed `pas`), or skips deregistration altogether if `T1` already cleared `ev->func = 0` (`libxl_event.c:610,631`, leaving `N2->ev` pointing into freed `pas`). When the orphaned timer subsequently delivers `libxl_osevent_occurred_timeout(ctx, nexus)` (`libxl_event.c:1522-1539`), it dereferences dangling `ev = nexus->ev`, runs `XEN_TAILQ_REMOVE(&CTX->etimes, ev, entry)` on freed memory, and invokes `ev->func(egc, ev, ...)` from freed heap memory in dom0.
    4. (`inferred`) In dom0 `libvirtd` (running as root), memory corruption/UAF on the freed `pas` allocation or permanent `CTX_LOCK` hang breaks dom0 toolstack availability or potentially integrity if `pas` is reallocated before the orphaned timeout fires.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Domain type: HVM qube running with a PV64 Linux stub domain (`libxl_get_stubdom_id(CTX, qmp->domid) != 0`, which is the Qubes default for all HVM qubes per `qubes-core-admin/templates/libvirt/xen.xml:195-200`).
  - Trigger event: PCI device attachment to that HVM qube while the stub domain is compromised (either live `qvm-pci attach` on a running HVM qube via `qubes/ext/pci.py:468`, or during HVM startup if the stub domain is already compromised).
  - XSM: dummy XSM (Qubes default); no special XSM privilege needed since QMP communication runs between dom0 `libxl` and the stub domain over vchan.
  - Not established from local source: the upstream `libvirt` `libxl` driver source tarball is not extracted in `/srv/qubes-lab/repos/qubes-core-libvirt/` (only spec and Qubes patches are present), so whether Qubes' `libvirtd` registers `libxl_osevent_register_hooks` (triggering consequence 3's UAF in addition to consequence 2's `CTX->etimes` infinite loop, which occurs regardless of `osevent_hooks`) was not directly verified in source (`unknown`, expected yes for libvirt's `libxl` driver).

- **Decisive observation for a lab test:**
  - Attach a PCI device to an HVM qube whose stubdomain QMP responder replies to `device_add` with a QMP error JSON (`{"error":{"class":"GenericError","desc":"test"},"id":<matching-id>}`) and then immediately (within <500 ms) closes the QMP vchan/socket or sends an unexpected JSON message.
  - Observe dom0 `xl`/`libvirtd` logs showing two `"Retrying PCI add 1"` and `"Retrying PCI add 2"` lines less than 1 second apart (without waiting 1000 ms), followed by either a 100% CPU hang in `libxl_event.c` (`CTX->etimes` self-loop), an `assert()` abort in `libxl__ev_qmp_send` (`libxl_qmp.c:1939`), or an ASan/Valgrind heap-use-after-free report in `libxl_osevent_occurred_timeout` (`libxl_event.c:1529-1538`).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 3 -L 1157,1190:tools/libs/light/libxl_pci.c` shows the last commit touching `pci_add_qmp_device_add_cb` is `0f4fd6b6d8` (*"libxl: retry QMP PCI device_add"*, 2022-04-27), which introduced the bug; still unfixed in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: lists `XSA-57`, `XSA-61`, `XSA-302`, `XSA-476` for `libxl_pci.c`; none relates to `pci_add_qmp_device_add_cb` or `timeout_retries`.
  - Tracker grep (`/srv/qubes-lab/tracker`) and `earlier-reviews.tsv`: zero hits for `pci_add_qmp_device_add_cb` or `timeout_retries`.

- **Comparison with `r43`:**
  - `r43` (`/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_pci.c:1264-1297`) has the exact same vulnerable code.

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:pci_add_qmp_device_add_cb -k 10`: checked `pci_add_qmp_device_add_retry` (`libxl_pci.c:1192-1199`), `pci_add_qmp_query_pci_cb` (`1201-1290`, no retry timer), `pci_remove_qmp_device_del_cb` (`1938-1959`, calls `pci_remove_qmp_retry_timer_cb` directly rather than registering a timer while `qmp` is open), and `pci_remove_qmp_query_cb` (`1977-2035`, explicitly calls `libxl__ev_qmp_dispose(gc, qmp)` at line 1994 before registering `&prs->retry_timer` at line 2025 — clean).
  - `xenidx.py query --tree r44 "QMP callback registers retry timer without disposing qmp event" -k 10` plus grep of all `libxl__ev_time_register_rel` callers across `tools/libs/light/`: checked `pci_remove_qmp_retry_timer_cb` (`libxl_pci.c:1961-1975`, clean), `device_qemu_timeout` (`libxl_device.c:1156-1204`, clean), and `cdrom_insert_stubdom_parse_fdset` (`libxl_disk.c:1278-1315`). In `cdrom_insert_stubdom_parse_fdset` (`libxl_disk.c:1297`), `&cis->retry_timer` is also registered without calling `libxl__ev_qmp_dispose(gc, qmp)`, but on a subsequent `qmp` disconnect/error (`rc != 0`), line 1288 (`if (rc) goto out;`) routes to `cdrom_insert_done` rather than re-registering `&cis->retry_timer`. `pci_add_qmp_device_add_cb` is the only QMP callback in `libxl` that registers a retry timer inside the `if (rc)` branch.

- **Optional features / modes / parameters and Qubes defaults:**
  - Linux stub domain (`linux-stubdom` / `device_model_stubdomain`): enabled by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-200`, `vm.features.check_with_template('linux-stubdom', True)`); guest cannot change it.
  - QMP proxy (`STUBDOM_QMP_PROXY_PATH` / `vchan-socket-proxy --reconnect-marker=1`): enabled by default for Linux stub domains (`tools/libs/light/libxl_dm.c:2423-2429`); forwards raw QMP bytes and disconnect markers; guest cannot change dom0 proxy config, compromised stub domain controls the vchan endpoint.
  - Live PCI hot-plug (`qvm-pci attach` on running HVM): enabled by default in `qubes-core-admin/qubes/ext/pci.py:462-477`; requires dom0 user/admin to attach a PCI device.
  - `libxl_osevent_register_hooks` in Qubes `libvirtd`: `unknown` from local checkout (upstream libvirt tarball not present in `/srv/qubes-lab/repos/qubes-core-libvirt/`); note the `CTX->etimes` self-loop and `libxl__ev_qmp_send` `assert()` do not require `osevent_hooks`.

- **Ratings:**
  - `defect: high` — Unambiguous missing `libxl__ev_qmp_dispose` / double-registration bug that self-loops intrusive event lists (`CTX->etimes`, `root->abortables`) and orphans an `osevent_hook_nexus` pointing to freed heap memory.
  - `trigger under Qubes defaults: high` — Directly reachable on default Qubes OS HVM-with-Linux-stubdomain whenever dom0 attaches a PCI device (live hot-plug or boot) to a compromised stubdomain, with two trivial QMP events.

---

## LEAD X44-0240-02 | tools/libs/light/libxl_pci.c:1352 | `pci_add_dm_done` grants Xen `iomem`/`ioport`/`pirq`/`irq` permissions and `pciback/allow_interrupt_control` without error rollback, letting a compromised stubdomain retain direct BAR access after a failed PCI hot-plug

- **Path from the attacker to the line:**
  - Attacker: compromised PV64 Linux stub domain (`sys-net-dm`, `sys-usb-dm`, or any running HVM qube's stub domain) controlling its own `xen-pcifront` xenstore state (`/local/domain/<stubdomid>/device/pci/0/state`) and/or QMP responses.
  - Dom0 initiates live PCI hot-plug (`qvm-pci attach <running-hvm> dom0:<bdf>` -> `qubes-core-admin/qubes/ext/pci.py:468` `vm.libvirt_domain.attachDevice(...)` -> `libxl_device_pci_add` `libxl_pci.c:1548-1560`) -> `libxl__device_pci_add` (`libxl_pci.c:1586-1657`, writes `/libxl/pci/<bdf>/domid` at `1647`, resets PCI device at `1650`, and for `stubdomid != 0 && !starting` sets `pas->callback = device_pci_add_stubdom_wait` and calls `do_pci_add(egc, stubdomid, pas)` at `1652-1656`) -> `do_pci_add` (`libxl_pci.c:1064-1104`, `stubdomid` is PV so calls `pci_add_dm_done(egc, pas, 0)` directly) -> `pci_add_dm_done` (`libxl_pci.c:1310-1465`).

- **What the attacker controls and what goes wrong:**
  - In `tools/libs/light/libxl_pci.c:1346-1465`:
    ```c
    for (i = 0; i < PROC_PCI_NUM_RESOURCES; i++) {
        if (fscanf(f, "0x%llx 0x%llx 0x%llx\n", &start, &end, &flags) != 3)
            continue;
        size = end - start + 1;
        if (start) {
            if (flags & PCI_BAR_IO) {
                r = xc_domain_ioport_permission(ctx->xch, domid, start, size, 1);
                if (r < 0) { ... rc = ERROR_FAIL; goto out; }
            } else {
                r = xc_domain_iomem_permission(ctx->xch, domid, start>>XC_PAGE_SHIFT,
                                                (size+(XC_PAGE_SIZE-1))>>XC_PAGE_SHIFT, 1);
                if (r < 0) { ... rc = ERROR_FAIL; goto out; }
            }
        }
    }
    ...
        if (fscanf(f, "%u", &irq) == 1 && irq > 0 && irq < PCI_IRQ_LINE_LIMIT) {
            int pirq = irq;
            r = xc_physdev_map_pirq(ctx->xch, domid, irq, &pirq);
            if (r < 0) { ... rc = ERROR_FAIL; goto out; }
            r = xc_domain_irq_permission(ctx->xch, domid, pirq, 1);
            if (r < 0) { ... rc = ERROR_FAIL; goto out; }
        }
    ...
    } else if (libxl_is_stubdom(ctx, domid, NULL)) {
        /* Allow acces to MSI enable flag in PCI config space for the stubdom */
        if ( sysfs_write_bdf(gc, SYSFS_PCIBACK_DRIVER"/allow_interrupt_control",
                             pci) < 0 ) { ... goto out; }
    }
    ...
    if (!libxl_get_stubdom_id(CTX, domid))
        rc = libxl__device_pci_add_xenstore(gc, domid, pci, starting);
    else
        rc = 0;
    out:
    libxl__ev_time_deregister(gc, &pas->timeout);
    libxl__ev_time_deregister(gc, &pas->timeout_retries);
    pas->callback(egc, pas, rc);
    ```
  - `pci_add_dm_done` grants all PCI BAR `ioport`/`iomem` permissions (`1352,1362`), maps/grants the legacy PIRQ/IRQ (`1397,1405`), and enables `pciback/allow_interrupt_control` (`1427`) **before** calling `libxl__device_pci_add_xenstore` (`1458`), and performs **zero rollback** on any error path (`goto out;`).
  - A compromised PV64 stubdomain can actively force the hot-plug to fail after those permissions are granted via two paths:
    1. **Inside `pci_add_dm_done` -> `libxl__device_pci_add_xenstore` (when stubdomain already has >=1 PCI device attached, `num_devs != NULL`):** before or during hot-plug, the stubdomain moves `/local/domain/<stubdomid>/device/pci/0/state` so dom0's `xen-pciback` is not in `XenbusStateConnected`. `libxl__device_pci_add_xenstore` (`libxl_pci.c:165-169`) times out in `libxl__wait_for_backend` after 10 s and returns `ERROR_FAIL` without writing the new device into `/local/domain/0/backend/pci/<stubdomid>/0`. `pci_add_dm_done` jumps to `out:` (`1461-1464`) without revoking the permissions just granted at lines 1352-1435, and `device_pci_add_stubdom_wait` (`1675`) -> `device_pci_add_done` (`1764-1782`) removes `/libxl/pci/<bdf>/domid` (`1778`) and returns `ERROR_FAIL`.
    2. **Post-`pci_add_dm_done` stubdomain wait or QMP failure (works even when stubdomain has 0 prior PCI devices):** `pci_add_dm_done` grants all `iomem`/`ioport`/`pirq`/`irq` permissions, `allow_interrupt_control`, and writes the device to `/local/domain/0/backend/pci/<stubdomid>/0`. The stubdomain then either refuses to transition `xen-pcifront` to `Connected` (timing out `device_pci_add_stubdom_wait` at `1682-1689`) or connects `xen-pcifront` and rejects QMP `device_add` (`pci_add_qmp_device_add_cb` -> `pci_add_dm_done` -> `device_pci_add_done`). Again, `device_pci_add_done` (`1764-1782`) only deletes `/libxl/pci/<bdf>/domid` and never revokes `stubdomid`'s hypervisor permissions or xen-pciback export.
  - The same lack of rollback also applies within `pci_add_dm_done` for a non-stubdom target if a later BAR (`1353,1364`), IRQ (`1398,1406`), `permissive` (`1420`), or `xc_assign_device` (`1448`, e.g., RDM strict conflict) fails.
  - Consequences:
    1. (`shown`) After `libxl_device_pci_add` returns `ERROR_FAIL`, `/libxl/pci/<bdf>/domid` is deleted (`libxl_pci.c:1778`), so `libxl_device_pci_assignable_list` (`475`) reports the PCI device as unassigned/available, and in Path 1 the device is absent from `/local/domain/0/backend/pci/<stubdomid>/0`, so even later PCI detach/cleanup on the stubdomain has no record of it.
    2. (`shown`) The compromised PV64 stubdomain permanently retains Xen `iomem_caps`, `ioport_caps`, `irq_caps`, and the mapped PIRQ for every BAR and legacy IRQ of that PCI device (plus active `xen-pciback` export and `allow_interrupt_control` in Path 2) for the remainder of its lifetime.
    3. (`inferred`) Because Xen's PV `HYPERVISOR_mmu_update` permits a PV64 domain to map any physical MFN in its `iomem_caps`, if the admin/user subsequently attaches the "failed" PCI device to another qube `D2` or rebinds it to dom0 (`xl pci-assignable-remove -r`), the compromised stubdomain can directly map and read/write the device's live hardware MMIO BARs and I/O ports — allowing sniffing/tampering of `D2` or dom0 device traffic and, for DMA-capable PCI devices whose IOMMU context now points to `D2` or dom0 RAM, arbitrary DMA into `D2` or dom0 memory (the exact security boundary broken by XSA-476).

- **Preconditions under Qubes defaults (and what could not be established):**
  - Domain type: running HVM qube with a PV64 Linux stub domain (Qubes default for HVM qubes per `xen.xml:195-200`).
  - Trigger event: dom0 attempts a live PCI hot-plug (`qvm-pci attach <running-hvm> dom0:<bdf>`, supported by `qubes-core-admin/qubes/ext/pci.py:462-477`) to a qube whose stub domain is compromised, and after the attach fails, the user/admin attaches that PCI device to another qube or rebinds it to dom0 while the first HVM/stubdom remains running. (For Path 1 inside `libxl__device_pci_add_xenstore:166`, the running stubdom must already have >=1 PCI device attached, such as `sys-net` or `sys-usb`; Path 2 works with 0 prior PCI devices.)
  - XSM: dummy XSM (Qubes default); no extra privileges needed beyond stubdomain code execution.
  - Not established: whether `qubes-core-admin` automatically unbinds/rebinds a device to dom0 after a failed `attachDevice` (in `pci.py:478-485`, note `except subprocess.CalledProcessError` does not catch `libvirt.libvirtError`, so the error propagates to the user, leaving the device in `pciback` and assignable to another qube or rebindable to dom0).

- **Decisive observation for a lab test:**
  - On a running HVM qube with a PV64 stubdomain that already has 1 PCI device attached (Path 1), set the stubdomain's `/local/domain/<stubdomid>/device/pci/0/state` out of `4` (`Connected`) and run `xl pci-attach` / `qvm-pci attach` for a second PCI device `P2` (or for Path 2 with 0 prior devices, reject QMP `device_add` in the stubdomain).
  - Observe that attach fails with an error and `/libxl/pci/<P2>/domid` is absent, while Xen's `xl debug-keys q` (domain `iomem_caps` / `ioport_caps` / `irq_caps` dump for `<stubdomid>`) still lists `P2`'s MMIO BAR MFN ranges, I/O port ranges, and legacy IRQ as permitted to `<stubdomid>`, and the stubdomain can still `mmap`/`ioremap` `P2`'s BAR pages.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 3 -L 1310,1465:tools/libs/light/libxl_pci.c` shows only Qubes patches `0606`, `0617`, `1014`; no error-path rollback exists in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: `XSA-61` (`826eb17271d3`) noted in its commit message that it was a stopgap for missing error recovery in libxl's PCI assignment paths; `XSA-476` (`421432b82218`, CVE-2025-58149) fixed 64-bit BAR address truncation in `pci_remove_detached`, not error-path leaks in `pci_add_dm_done`.
  - Tracker grep (`/srv/qubes-lab/tracker`) and `earlier-reviews.tsv`: `XF44-0040`, `XF44-0111`, and `XF44-0146` reference `pci_add_dm_done:1352,1362,1405` as the source of stubdomain capabilities during normal attach, but zero entries report the missing error-path rollback / leaked BAR permissions on failed hot-plug.

- **Comparison with `r43`:**
  - `r43` (`/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_pci.c:1417-1560`) has the exact same missing rollback across BAR/IRQ/`allow_interrupt_control`/`xc_assign_device`/`libxl__device_pci_add_xenstore`.

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:pci_add_dm_done -k 10`: checked `do_pci_add` (`1064-1105`), `libxl__device_pci_add` (`1586-1664`), `device_pci_add_done` (`1755-1783`, only calls `pci_info_xs_remove(gc, pci, "domid")`, confirming no outer rollback exists for `stubdomid` either), and `pci_remove_detached` (`2056-2198`, revokes permissions on remove).
  - `xenidx.py query --tree r44 "grant iomem ioport irq permission without revoking on error" -k 10`: checked `libxl__grant_igd_opregion_permission` (`libxl_pci.c:2508-2554`) and `libxl__grant_vga_iomem_permission` (`2556-2588`). Those also lack error rollback if granting `domid` fails after granting `stubdom_domid`, though they run only during domain creation (`gfx_passthru=1`, off by default in Qubes) where creation failure destroys both domains.

- **Optional features / modes / parameters and Qubes defaults:**
  - Linux stub domain (`linux-stubdom`): enabled by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-200`); not guest-changeable.
  - Live PCI hot-plug (`qvm-pci attach` on running HVM): enabled by default (`qubes-core-admin/qubes/ext/pci.py:462-477`); initiated by dom0 admin/user.
  - `CONFIG_PCI_SUPP_LEGACY_IRQ`: enabled by default on x86 (`tools/libs/light/Makefile:43`); not guest-changeable.
  - `allow_interrupt_control` (`0617-libxl-Allow-stubdomain-to-control-interupts-of-PCI-d.patch`): enabled by default for all stubdomains in Qubes (`libxl_pci.c:1425-1435`); not guest-changeable.

- **Ratings:**
  - `defect: high` — Grants hypervisor `iomem`/`ioport`/`pirq`/`irq` capabilities without any rollback on failure, directly enabling cross-domain or stubdom-to-dom0 hardware BAR access after a failed hot-plug (same privilege-leak class as XSA-476).
  - `trigger under Qubes defaults: medium` — Reached on default Qubes HVM-with-stubdomain via standard `qvm-pci attach`, but requires a dom0 user/admin to attempt live PCI hot-plug to a running compromised HVM/stubdomain and subsequently reassign or rebind the failed device while that stubdomain remains running.

---

## LEAD X44-0240-03 | tools/libs/light/libxl_pci.c:250 | `libxl__device_pci_remove_xenstore` relies on untrusted PV frontend cooperation to detach `xen-pciback` and its failure is ignored, letting a compromised PV stubdomain/guest retain `xen-pciback` config-space access after detach succeeds

- **Path from the attacker to the line:**
  - Attacker: compromised PV64 Linux stub domain (or PV domain with PCI passthrough) controlling its xenstore frontend state node `/local/domain/<domid>/device/pci/0/state`.
  - Dom0 PCI detach on a PV domain or stubdomain: `libxl_device_pci_remove` / `libxl_device_pci_destroy` (`libxl_pci.c:2314-2345`) -> `libxl__device_pci_remove_common` (`libxl_pci.c:2221-2269`) -> `do_pci_remove` (`libxl_pci.c:1871-1909`) -> `pci_remove_detached` (`libxl_pci.c:2056-2197`, or for HVM -> stubdom via `2178-2192`) -> `pci_remove_done` (`libxl_pci.c:2208-2219`, line `2216` calls `libxl__device_pci_remove_xenstore(gc, prs->domid, &prs->pci)` and discards its return value) -> `libxl__device_pci_remove_xenstore` (`libxl_pci.c:230-354`).

- **What the attacker controls and what goes wrong:**
  - In `tools/libs/light/libxl_pci.c:244-287`:
    ```c
    state_before = libxl__xs_read(gc, XBT_NULL, libxl__sprintf(gc, "%s/state", be_path));

    libxl_domain_type domtype = libxl__domain_type(gc, domid);
    if (domtype == LIBXL_DOMAIN_TYPE_INVALID)
        return ERROR_FAIL;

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
  - In dom0 Linux `drivers/xen/xen-pciback/xenbus.c`, `xen_pcibk_be_watch` (`659-682`) ignores `XenbusStateReconfiguring` (`default: break;`). `xen_pcibk_reconfigure(pdev, XenbusStateReconfiguring)` -> `xen_pcibk_remove_device` (`457-495`) is invoked **only** from `xen_pcibk_frontend_changed` (`530-532`) when the untrusted PV frontend voluntarily sets `fe_path/state = XenbusStateReconfiguring (7)`. Meanwhile, `xen_pcibk_frontend_changed` (`534-539`) unconditionally switches `be_path/state` to `XenbusStateConnected (4)` whenever the frontend transitions `fe_path/state` to `XenbusStateConnected (4)` without checking whether reconfiguration occurred.
  - Because `libxl__device_pci_remove_xenstore` trusts `be_path/state == Connected` and has no `force` path (even when called from `libxl_device_pci_destroy`), a compromised PV stubdomain or PV guest can prevent `xen-pciback` from ever releasing the PCI device in two ways:
    1. **Refusal/timeout path (any `num >= 1`, including single device and `force = true`):** The frontend ignores `state = Reconfiguring` (never writes `fe_path/state = 7`), or keeps `fe_path/state` in a non-Connected/non-Closed state, or switches to `Closed` between line 244 and line 282. `libxl__wait_for_backend` at line 251 or 282 times out after 10 s and returns `ERROR_FAIL` before `retry_transaction2` (`288-338`) and before `libxl__device_destroy` (`349`). Caller `pci_remove_done` (`libxl_pci.c:2216`) ignores the return value and `pci_remove_stubdom_done` (`2205`) hardcodes `rc = 0`, reporting detach success.
    2. **Zero-error bypass path (when `num >= 2`):** After dom0 writes `state-<i> = Closing` and `state = Reconfiguring` (`275-276`), the frontend writes an ignored state (e.g. `1`) followed immediately by `4` (`XenbusStateConnected`), skipping `7` (`XenbusStateReconfiguring`). `xen-pciback` switches `be_path/state` straight back to `Connected` without calling `xen_pcibk_reconfigure`/`xen_pcibk_remove_device`; line 282 immediately succeeds, `retry_transaction2` deletes `dev-<i>` from xenstore, and `libxl__device_pci_remove_xenstore` returns `0` cleanly while `xen-pciback` still exports the device to the attacker.
  - Consequences:
    1. (`shown`) `libxl_device_pci_remove` and `libxl_device_pci_destroy` report success (`rc = 0`) and remove `/libxl/pci/<bdf>/domid` (`device_pci_remove_common_next:2307`) while `xen-pciback` in dom0 continues exporting the detached PCI device to the attacker's active `pciback` shared ring.
    2. (`shown`) The compromised PV stubdomain/guest retains live `XEN_PCI_OP_conf_read` and `XEN_PCI_OP_conf_write` access (plus `allow_interrupt_control` from Qubes patch `0617`) to the detached PCI device while the domain keeps running.
    3. (`inferred`) Subsequent re-attachment of that PCI device to another HVM qube with a stubdomain fails in `xen-pciback` (`pcistub_get_pci_dev_by_slot` sees it still owned by the first stubdomain -> persistent device DoS), or if assigned to a domain without `xen-pciback` export, allows concurrent cross-domain PCI configuration-space read/write tampering by the first stubdomain.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Domain type: PV64 Linux stubdomain (or PV domain with PCI passthrough) that stays running after a PCI device is detached.
  - **Important Qubes-defaults caveat verified in source:** Because `pci_add_dm_done` (`libxl_pci.c:1457`, upstream commit `83aa53f11094`) skips `libxl__device_pci_add_xenstore` for an HVM target that has a stubdomain (`if (!libxl_get_stubdom_id(CTX, domid))`), `/local/domain/0/backend/pci/<hvm_domid>/0` is not created. Consequently, `qubes-core-admin/qubes/ext/pci.py:502-513` (`xl pci-list <vm.xid>`) does not find the PCI device on an HVM-with-stubdom and returns early before calling `detachDevice`, and `do_pci_remove(<hvm_domid>)` (`libxl_pci.c:1881`) also fails unless invoked directly on the stubdomain (`xl pci-detach <stubdomid> <bdf>`), or on a PV domain with PCI passthrough (`qubes.enable_insecure_pv_passthrough`), or during domain destroy (`libxl__destroy_domid(stubdomid)` -> `libxl__device_pci_destroy_all`, `libxl_domain.c:1247`, where the stubdomain is paused and torn down immediately afterward, reducing impact there to a 10 s shutdown delay per PCI device). Live exploitation of the retained `xen-pciback` access on a running Qubes stubdomain therefore requires either direct stubdom PCI detach (`xl pci-detach <stubdomid>`) or a fix to the `EXP-U18-04` (`libxl_pci.c:1457`) HVM PCI-list/detach bug.
  - XSM: dummy XSM (Qubes default).

- **Decisive observation for a lab test:**
  - Attach two PCI devices (`P1`, `P2`) to a running PV domain or PV64 stubdomain `S`, block `xen-pcifront` in `S` from writing state `7` (`XenbusStateReconfiguring`) and instead write `1` then `4` (`XenbusStateConnected`) on detach (or simply hold `fe_path/state` steady for Path 1).
  - Run `xl pci-detach <S> <P1>` (or `xl pci-detach -f <S> <P1>`), observe exit status `0` (and in Path 2 `P1` gone from `xenstore-ls /local/domain/0/backend/pci/<S>/0`), and verify in dom0 `dmesg`/sysfs or via `S` sending `XEN_PCI_OP_conf_read` on `P1` that `xen-pciback` still exports `P1` to `S`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 3 -L 230,354:tools/libs/light/libxl_pci.c` shows the last commit is `a293af484b` (Qubes patch `0601`); unchanged in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: none of `XSA-57`, `XSA-61`, `XSA-302`, `XSA-476` covers `libxl__device_pci_remove_xenstore`.
  - Tracker grep (`/srv/qubes-lab/tracker`) and `earlier-reviews.tsv`: zero hits for `libxl__device_pci_remove_xenstore` (`EXP-U18-04` covers the separate `libxl_pci.c:1457` missing HVM xenstore entry; `EXP-U55-09` covers MSI-X PIRQs on `xl pci-detach -f`; `EXP-U67-02` covers `xc_deassign_device` error swallowing at `2172-2175`).

- **Comparison with `r43`:**
  - `r43` (`/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_pci.c:226-350`) has the exact same code (including Qubes patch `0601`).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:libxl__device_pci_remove_xenstore -k 10`: checked `pci_remove_done` (`libxl_pci.c:2208-2219`, confirms return value is discarded at `2216`), `libxl__device_pci_add_xenstore` (`138-228`, waits on `libxl__wait_for_backend` at `166` and returns error, which feeds `X44-0240-02`), and `libxl__initiate_device_generic_remove` (`libxl_device.c:1034-1154`, handles `force` by calling `libxl__device_destroy` directly, unlike `libxl__device_pci_remove_xenstore`).
  - `xenidx.py query --tree r44 "wait for xenstore backend state on device remove returning error" -k 10`: checked `device_destroy_be_watch_cb` (`libxl_device.c:1410-1434`), `libxl__devices_destroy` (`893-958`), and `libxl__device_destroy` (`833-886`) — generic device teardown properly forces removal via `libxl__device_destroy`; PCI's bespoke `libxl__device_pci_remove_xenstore` lacks this.

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM PCI backend xenstore creation (`libxl_pci.c:1457`): skipped when `libxl_get_stubdom_id != 0` (upstream Xen commit `83aa53f11094`), causing `qubes-core-admin/qubes/ext/pci.py:502-513` to bail out on live HVM `qvm-pci detach`; not guest-changeable.
  - Qubes patch `0601-libxl-do-not-wait-for-backend-on-PCI-remove-when-bac.patch`: enabled by default in Qubes `r43`/`r44`, only skips waiting when `state_before == XenbusStateClosed (6)`; not guest-changeable.
  - `qubes.enable_insecure_pv_passthrough`: off by default (dom0 `/proc/cmdline`, Qubes patch `1014`); not guest-changeable.

- **Ratings:**
  - `defect: high` — Clear protocol/error-handling bug in `libxl__device_pci_remove_xenstore` + `pci_remove_done` + `xen-pciback` allowing a PV frontend to retain `xen-pciback` device export after `libxl` reports detach success.
  - `trigger under Qubes defaults: low` — Live HVM `qvm-pci detach` currently hits the `EXP-U18-04` early-exit (`libxl_pci.c:1457` / `pci.py:502-513`) before reaching stubdomain hot-unplug, while domain destroy tears down the stubdomain right after `libxl__device_pci_destroy_all`; directly triggerable only on explicit `xl pci-detach <stubdomid>`, PV passthrough domains, or once `EXP-U18-04` is fixed.

---

## LEAD X44-0240-04 | tools/libs/light/libxl_pci.c:1271 | `pci_add_qmp_query_pci_cb` accepts unvalidated QMP `function` into `pci->vdevfn`, letting a restricted QEMU skip `libxl__device_pci_reset()` on detach/destroy

- **Path from the attacker to the line:**
  - Attacker: compromised QEMU device model (stub domain or `dm_restrict=1` dom0 QEMU) controlling the JSON reply to QMP command `query-pci`.
  - Dom0 PCI attach (`libxl_device_pci_add` `libxl_pci.c:1548-1560` -> `libxl__device_pci_add` `1586-1660` -> `device_pci_add_stubdom_done` `1701-1747` -> `do_pci_add` `1064-1094` -> `pci_add_qmp_device_add` `1107-1151` -> `pci_add_qmp_device_add_cb` `1183-1185`, sends `query-pci`) -> `qmp_ev_handle_message` (`libxl_qmp.c:1829`) -> `pci_add_qmp_query_pci_cb` (`libxl_pci.c:1201-1290`, sets `pci->vdevfn` at `1271`) -> `pci_add_dm_done` (`libxl_pci.c:1457-1458`, when `!libxl_get_stubdom_id(CTX, domid)`) -> `libxl__device_pci_add_xenstore` (`175`) -> `libxl_create_pci_backend_device` (`63-64`, writes `vdevfn-<num>`).
  - Later on domain destroy or detach: `libxl__device_pci_destroy_all` (`libxl_pci.c:2427`) -> `libxl_device_pci_list` -> `libxl__device_pci_from_xs_be` (`2362-2364`, reads `vdevfn-<nr>` into `pci->vdevfn`) -> `pci_remove_detached` (`2167-2169`, skips `libxl__device_pci_reset` whenever `(pci->vdevfn & 0x7) != 0`).

- **What the attacker controls and what goes wrong:**
  - In `tools/libs/light/libxl_pci.c:1258-1274`:
    ```c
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

             rc = 0;
             goto out;
    ```
  - `pci_add_qmp_query_pci_cb` masks `dev_slot` and `dev_func` with `PCI_DEVFN` (`((((slot) & 0x1f) << 3) | ((func) & 0x07))`, `libxl_internal.h:761`) but never checks that `dev_func` matches `0` (for single-function passthrough) or `PCI_FUNC(pci->vdevfn)` (when a virtual address was requested).
  - By replying to `query-pci` with a matching `qdev_id` and any `"function"` where `(dev_func & 0x7) != 0` (e.g. `"slot": 5, "function": 1`), the compromised QEMU sets `pci->vdevfn = 0x29` (`(pci->vdevfn & 0x7) == 1`).
  - Consequences:
    1. (`shown`) When `!libxl_get_stubdom_id(CTX, domid)` (non-stubdom HVM, e.g., upstream Xen with `dm_restrict=1`), `pci_add_dm_done` (`libxl_pci.c:1457-1458`) persists `vdevfn-<n> = "29"` in `/local/domain/0/backend/pci/<domid>/0`. On subsequent domain destroy (`libxl__device_pci_destroy_all:2427`) or list-based detach, `pci_remove_detached` (`libxl_pci.c:2167-2169`: `if ((pci->vdevfn & 0x7) == 0) libxl__device_pci_reset(...)`) evaluates false and **skips `libxl__device_pci_reset()`** (`pciback/do_flr` and sysfs `reset`).
    2. (`inferred`) If the PCI device is then de-quarantined and rebound to dom0 (`libxl__device_pci_assignable_remove`, `libxl_pci.c:899-956`, which does not call `libxl__device_pci_reset`), guest-programmed device/DMA state may persist into dom0 if `xen-pciback` does not independently reset the device on release (or for devices lacking FLR where `pciback` fails reset).
    3. (`shown`) Under Qubes OS defaults (HVM with Linux stub domain, `libxl_get_stubdom_id(CTX, domid) != 0`), `pci_add_dm_done` (`libxl_pci.c:1457`) skips `libxl__device_pci_add_xenstore` for the target HVM domain and `device_pci_add_done` (`1780`) disposes `pas->pci`, so the forged `pci->vdevfn` is discarded and never reaches `pci_remove_detached`.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Requires an HVM domain running **without** a stubdomain (`libxl_get_stubdom_id(CTX, domid) == 0`) whose QEMU is untrusted (e.g., upstream Xen `dm_restrict=1`). Under Qubes OS defaults, all HVM qubes use a Linux stubdomain (`xen.xml:195-200`), so `pci_add_dm_done:1457` discards `pas->pci.vdevfn`.
  - XSM: dummy XSM.

- **Decisive observation for a lab test:**
  - On a non-stubdom HVM domain with a single-function PCI device attached, have QEMU return `"function": 1` for the device's `qdev_id` in `query-pci`.
  - Observe `xenstore-read /local/domain/0/backend/pci/<domid>/0/vdevfn-0` ends in an odd hex digit (e.g. `29`) and confirm during `xl destroy <domid>` (with `strace` on `xl` or kernel trace on `pciback/do_flr` and `/sys/bus/pci/devices/<bdf>/reset`) that `libxl__device_pci_reset()` is never invoked.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `git log -n 3 -L 1201,1290:tools/libs/light/libxl_pci.c` shows `pci_add_qmp_query_pci_cb` has no `dev_func` validation in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: none of `XSA-57`, `XSA-61`, `XSA-302`, `XSA-476` covers QMP `function` validation in `pci_add_qmp_query_pci_cb`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:223` noted only that `query-pci` masks via `PCI_DEVFN`, without identifying the `vdevfn & 0x7` reset-bypass defect; no other hits.

- **Comparison with `r43`:**
  - `r43` (`/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_pci.c:1308-1397`) has the exact same unvalidated `dev_slot`/`dev_func` assignment into `pci->vdevfn`.

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_pci.c:pci_add_qmp_query_pci_cb -k 10`: checked `pci_remove_qmp_query_cb` (`libxl_pci.c:1977-2035`, reads only `qdev_id` string, not `slot`/`function`), `set_vcpuonline_qmp_query_hotpluggable_cpus` (`libxl_domain.c:2034-2070`), `qmp_parse_query_cpus` (`libxl_domain.c:1840-1867`).
  - `xenidx.py query --tree r44 "parse QMP query-pci response slot and function into vdevfn" -k 10`: checked `libxl__device_pci_from_xs_be` (`libxl_pci.c:2347-2394`, reads dom0-owned `be_path/vdevfn-%d` back into `pci->vdevfn`, which is the consumer of the forged value).

- **Optional features / modes / parameters and Qubes defaults:**
  - Linux stub domain (`linux-stubdom`): enabled by default in Qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-200`), which prevents `pci_add_dm_done:1457` from storing `pas->pci.vdevfn`; not guest-changeable.
  - `dm_restrict`: not used under Qubes defaults (Qubes isolates QEMU in a stub domain instead of restricted dom0 QEMU); not guest-changeable.

- **Ratings:**
  - `defect: medium` — Missing validation of untrusted QMP `function` lets a compromised QEMU forge `pci->vdevfn & 0x7 != 0` and bypass `libxl__device_pci_reset()` on detach/destroy.
  - `trigger under Qubes defaults: low` — Not persisted under Qubes OS's default Linux-stubdomain HVM configuration because `pci_add_dm_done:1457` skips `libxl__device_pci_add_xenstore` when `libxl_get_stubdom_id != 0` (relevant to non-stubdom `dm_restrict=1` Xen deployments, or if `EXP-U18-04` is fixed by writing `vdevfn` for stubdom HVMs).
