# Security Audit Leads — X44-0219 (`tools/libs/light/libxl_disk.c:1-1442`, tree r44)

## LEAD X44-0219-01 | tools/libs/light/libxl_disk.c:108 | libxl_evenable_disk_eject() reads backend pointer and vdev from guest/stubdom-writable frontend XenStore directory (XSA-175/XSA-178 regression)

- **Path from attacker to the line:**
  1. Dom0 toolstack (e.g., `xl`: `tools/xl/xl_vmcontrol.c:1065` inside `create_domain()`, after `libxl_domain_unpause()` at line 1029) calls `libxl_evenable_disk_eject(ctx, guest_domid, vdev, user, &evg)` (`tools/libs/light/libxl_disk.c:81`).
  2. `libxl_evenable_disk_eject()` sets `domid` to `libxl_get_stubdom_id(ctx, guest_domid)` if a stubdom is present, else `guest_domid` (`libxl_disk.c:96-99`).
  3. At `libxl_disk.c:108-117`, `libxl_evenable_disk_eject()` calls `libxl__domain_device_frontend_path()` instead of `libxl__domain_device_libxl_path()` to construct `libxl_path`, saves `evg->be_ptr_path = "<frontend>/backend"`, reads `"<frontend>/dev"` into `configured_vdev` without checking `configured_vdev == NULL`, and stores `evg->vdev = libxl__strdup(NOGC, configured_vdev)`.
  4. `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:188-191, 238-244`) gives `/local/domain/<domid>/device/vbd/<devid>` and its children `frontend_perms` (`domid` owner, `backend_domid` read-only), so the unprivileged guest (or stubdom) owns and can write/delete `<frontend>/backend`, `<frontend>/dev`, and `<frontend>/eject`.
  5. When the guest or stubdom writes `"eject"` to `<frontend>/eject`, `disk_eject_xswatch_callback()` (`libxl_disk.c:21-79`) reads the attacker-controlled `<frontend>/backend`, parses `disk->backend_domid` and `disk->backend`, copies `evg->vdev`, and delivers `LIBXL_EVENT_TYPE_DISK_EJECT` to the toolstack (`xl_vmcontrol.c:1169` -> `libxl_cdrom_insert()`).

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:108-117
  const char *libxl_path = libxl__domain_device_frontend_path(gc, domid, devid,
                                                              LIBXL__DEVICE_KIND_VBD);
  evg->be_ptr_path = libxl__sprintf(NOGC, "%s/backend", libxl_path);

  const char *configured_vdev;
  rc = libxl__xs_read_checked(gc, XBT_NULL,
          GCSPRINTF("%s/dev", libxl_path), &configured_vdev);
  if (rc) goto out;

  evg->vdev = libxl__strdup(NOGC, configured_vdev);
  ```
  - **Consequence 1 (`shown`):** Because `libxl__device_generic_add()` does not create a `dev` node in the frontend directory, `libxl__xs_read_checked()` gets `ENOENT`, returns `rc = 0` with `configured_vdev = NULL` (`libxl_xshelp.c:217-222`), and `evg->vdev` is `NULL`. When the attacker writes `"eject"` to `<frontend>/eject`, `disk_eject_xswatch_callback()` delivers an event with `disk->vdev == NULL`. Passing this event to `libxl_cdrom_insert()` (`xl_vmcontrol.c:1169`) dereferences `NULL` in `strcmp(disk->vdev, disks[i].vdev)` (`libxl_disk.c:1013`), crashing the dom0 monitor process (`SIGSEGV`).
  - **Consequence 2 (`shown`):** If the attacker creates `<frontend>/dev` matching the CD-ROM vdev before `libxl_evenable_disk_eject()` runs (feasible in `xl` because `xl_vmcontrol.c:1029` unpauses the guest before line 1065), and overwrites `<frontend>/backend` with `/local/domain/<chosen_domid>/backend/<type>/0/0` before writing `"eject"`, `disk_eject_xswatch_callback()` populates `disk->backend_domid` with `<chosen_domid>` and `disk->backend` with `<type>`.
  - **Consequence 3 (`inferred`):** When `xl` passes that spoofed `libxl_device_disk` to `libxl_cdrom_insert()`, `cdrom_insert_ejected()` (`libxl_disk.c:1341-1375`) and `cdrom_insert_inserted()` (`libxl_disk.c:1533-1580`) construct `be_path` from `disk->backend_domid` and write `"type"` and `"params"` as dom0 into `/local/domain/<chosen_domid>/backend/...`, and persist the modified `backend_domid` into dom0's saved domain JSON configuration.
  - **Consequence 4 (`shown`):** Missing `devid < 0` check at `libxl_disk.c:101` allows an invalid `vdev` string to register watches/reads against `/local/domain/<domid>/device/vbd/-1/...`.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires a dom0 toolstack that calls `libxl_evenable_disk_eject()` for a guest with a CD-ROM (such as `xl`).
  - Under Qubes OS defaults, `virtxend` (`libvirt-daemon-driver-libxl`, verified via `nm -D /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` on `perf3bm`) and `qubesd` do **not** import or call `libxl_evenable_disk_eject()`. The vulnerable function is compiled into shipped `libxenlight.so` but is not reached unless `xl` or a custom libxl consumer is invoked.
  - With a Linux stubdom (Qubes HVM default), `domid` at line 96 resolves to the stubdom's domid, so the stubdom owns the frontend directory rather than the HVM guest.

- **Decisive observation for a lab test:**
  - In a test where `xl` (or a libxl harness calling `libxl_evenable_disk_eject()`) monitors an HVM domain with a CD-ROM, observe whether modifying the guest/stubdom-owned `<frontend>/backend` and writing `"eject"` to `<frontend>/eject` produces a `LIBXL_EVENT_TYPE_DISK_EJECT` event with `disk.vdev == NULL` (crashing `xl` in `strcmp`) or with the attacker-chosen `backend_domid` when `<frontend>/dev` is pre-populated.

- **Duplicate search:**
  - **Duplicate of prior audit finding `EXP-U29-01` / `XEN-KITS-libxl-eject`** in `/srv/qubes-lab/tracker/work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path/README.md` and `/srv/qubes-lab/tracker/work/XEN-KITS-PUBLIC/libxl-eject/mail.txt` (reported to `security@xenproject.org` on 15 Dec 2026).
  - `git log -L 81,134:tools/libs/light/libxl_disk.c` on newest upstream Xen (`119f9b8f47` in `/srv/qubes-lab/repos/xen` on `aws`): still unfixed; `libxl_disk.c:108` still calls `libxl__domain_device_frontend_path()`.
  - `xsa-history.tsv` lists only XSA-403 for `libxl_disk.c`; XSA-175 (`e4dccc73a36f`) and XSA-178 (`c69871a2fb26`, `62b4d4769ca3`) touched `libxl.c` before disk code was split out, and commit `43a858403e9d` regressed both.

- **r43 comparison:**
  - `r43` (`tools/libs/light/libxl_disk.c:81-134`) has the exact same code.

- **Variants checked:**
  - `xenidx.py similar r44:tools/libs/light/libxl_disk.c:libxl_evenable_disk_eject -k 10` and `xenidx.py query --tree r44 "libxl reads backend pointer or device name from guest frontend xenstore path instead of libxl path" -k 10`, plus grep of all `libxl__domain_device_frontend_path` call sites across `tools/libs/light/`.
  - Checked `libxl_nic.c:457-462`, `libxl_usb.c:792-795`, `libxl_console.c:615-623`, `libxl_disk.c:801-806` (`libxl_device_disk_getinfo`), `libxl_vtpm.c:104-109`, `libxl_vdispl.c:166-172`, `libxl_vkb.c:295-301`, `libxl_vsnd.c:603-609`: every other caller pairs `libxl__domain_device_frontend_path()` with `libxl__domain_device_libxl_path()` and reads `backend` from `libxl_path`. Only `libxl_evenable_disk_eject` has this bug.

- **Optional features/modes/parameters:**
  - CD-ROM device (`is_cdrom = 1`): optional in Qubes (`qvm-start --cdrom=...`); not attached to default AppVMs.
  - Toolstack calling `libxl_evenable_disk_eject()`: not used by Qubes default `virtxend` (`libvirt_driver_libxl.so`) or `qubesd`; only used by `xl` (`tools/xl/xl_vmcontrol.c:1065`). Guest cannot enable it.

- **Ratings:**
  - `defect: high` — Clear regression of XSA-175 and XSA-178 reading trusted metadata from a guest/stubdom-writable path with immediate NULL dereference in `xl`.
  - `trigger under Qubes defaults: low` — Shipped in `libxenlight.so`, but neither `virtxend` nor `qubesd` calls `libxl_evenable_disk_eject()` under default Qubes OS.

---

## LEAD X44-0219-02 | tools/libs/light/libxl_disk.c:55 | disk_eject_xswatch_callback() leaves backend_type uninitialized on sscanf failure, leaks NOGC libxl_event on early return, and misparses vbd3

- **Path from attacker to the line:**
  1. Toolstack registers `disk_eject_xswatch_callback` via `libxl_evenable_disk_eject()` (`libxl_disk.c:119-120`).
  2. Guest (or stubdom, when a stubdom is configured) writes `"eject"` to `<frontend>/eject` (`wpath`), firing the watch callback (`libxl_disk.c:21`).
  3. Callback acknowledges `wpath` (`libxl_disk.c:35`), allocates `libxl_event *ev = NEW_EVENT(egc, DISK_EJECT, ...)` (`libxl_disk.c:41`, allocated with `NOGC` via `libxl__zalloc(NOGC, sizeof(*ev))` at `libxl_event.c:1674`), and reads `evg->be_ptr_path` (`libxl_disk.c:44`).
  4. Due to **X44-0219-01**, `evg->be_ptr_path` points to the attacker-writable `<frontend>/backend` node.

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:27, 41-68
  char backend_type[BACKEND_STRING_SIZE+1];
  ...
  libxl_event *ev = NEW_EVENT(egc, DISK_EJECT, evg->domid, evg->user);
  libxl_device_disk *disk = &ev->u.disk_eject.disk;

  rc = libxl__xs_read_checked(gc, XBT_NULL, evg->be_ptr_path, &backend);
  if (rc) {
      LIBXL__EVENT_DISASTER(gc, "xs_read failed reading be_ptr_path",
                            errno, LIBXL_EVENT_TYPE_DISK_EJECT);
      return;
  }
  if (!backend) {
      /* device has been removed, not simply ejected */
      return;
  }

  sscanf(backend,
         "/local/domain/%d/backend/%" STR(BACKEND_STRING_SIZE)
         "[a-z]/%*d/%*d",
         &disk->backend_domid, backend_type);
  if (!strcmp(backend_type, "tap") ||
      !strcmp(backend_type, "vbd3")) {
      disk->backend = LIBXL_DISK_BACKEND_TAP;
  } else if (!strcmp(backend_type, "qdisk")) {
      disk->backend = LIBXL_DISK_BACKEND_QDISK;
  } else if (!strcmp(backend_type, "vbd")) {
      disk->backend = LIBXL_DISK_BACKEND_PHY;
  } else {
      disk->backend = LIBXL_DISK_BACKEND_UNKNOWN;
  }
  ```
  - **Consequence 1 (`shown`):** `backend_type` is an uninitialized 6-byte stack buffer, and the return value of `sscanf()` is not checked. If `backend` does not match `/local/domain/%d/backend/%5[a-z]/...` (e.g., attacker writes `"X"` to `<frontend>/backend`), `backend_type` is never written or NUL-terminated. `strcmp(backend_type, ...)` at lines 59-64 then reads uninitialized stack bytes and may read past the end of `backend_type` until hitting a NUL byte (UB / stack OOB read).
  - **Consequence 2 (`shown`):** `ev` is allocated with `NOGC` at line 41 before reading `evg->be_ptr_path`. On error (line 48) or missing `backend` (`!backend`, line 52), the function returns without freeing `ev` (`libxl_event_free(CTX, ev)`). An attacker who removes `<frontend>/backend` (or races removal) and repeatedly writes `"eject"` to `<frontend>/eject` leaks one `libxl_event` heap allocation in the dom0 toolstack on every write.
  - **Consequence 3 (`shown`):** The `%5[a-z]` scanset rejects digits, so a valid backend path containing `"vbd3"` stops scanning before `'3'`, writes `"vbd"` into `backend_type`, and matches `else if (!strcmp(backend_type, "vbd"))` (line 64, added by Qubes patch 1002), classifying a TAP/`vbd3` disk as `LIBXL_DISK_BACKEND_PHY` instead of `LIBXL_DISK_BACKEND_TAP`.

- **Preconditions under Qubes defaults and unknowns:**
  - Same toolstack precondition as **X44-0219-01**: requires a toolstack calling `libxl_evenable_disk_eject()` (e.g. `xl`); `virtxend` and `qubesd` do not call it under default Qubes OS.
  - Even after fixing **X44-0219-01** to read from `/libxl`, the `ev` leak on `!backend` (when a device is removed concurrently with an `"eject"` write) and the `[a-z]` `"vbd3"` parsing bug remain reachable.

- **Decisive observation for a lab test:**
  - Under ASan/MSan/Valgrind, invoke `disk_eject_xswatch_callback` (via `libxl_evenable_disk_eject` + writing `"eject"`) with (a) `<frontend>/backend` set to `"INVALID"` to observe uninitialized read / stack OOB read in `strcmp(backend_type, ...)`, (b) `<frontend>/backend` deleted and repeated `"eject"` writes to observe unbounded `libxl_event` leak growth, and (c) `backend` containing `/backend/vbd3/` to observe `disk->backend == LIBXL_DISK_BACKEND_PHY` instead of `LIBXL_DISK_BACKEND_TAP`.

- **Duplicate search:**
  - **Partially duplicate of `EXP-U29-ver` Patch 2** (`/srv/qubes-lab/tracker/work/EXP-U29-ver/proof/xenproject__xen__libxl-disk-eject-libxl-path/0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch`), which specifically addressed the unchecked `sscanf`, uninitialized `backend_type`, `NEW_EVENT` placement/leak, and `[a-z0-9]` for `vbd3`.
  - Still unfixed in newest upstream Xen (`119f9b8f47`, `tools/libs/light/libxl_disk.c:27-68`).
  - `xsa-history.tsv`: no XSA covers this parsing bug.

- **r43 comparison:**
  - `r43` (`tools/libs/light/libxl_disk.c:21-79`) has the identical bug (only `TOSTRING` vs `STR` macro name differs on line 56).

- **Variants checked:**
  - `xenidx.py similar r44:tools/libs/light/libxl_disk.c:disk_eject_xswatch_callback -k 10`, plus grep for `sscanf` across `tools/libs/light/`: `libxl__parse_backend_path()` (`libxl_device.c:130`) uses `%15[^/]` and checks `rc != 4`, confirming `disk_eject_xswatch_callback()` is the outlier that open-codes backend parsing without checking `sscanf` return.

- **Optional features/modes/parameters:**
  - Same as **X44-0219-01**: requires `libxl_evenable_disk_eject()` (not called by Qubes default `virtxend`/`qubesd`).

- **Ratings:**
  - `defect: high` — Definite uninitialized stack read/OOB `strcmp`, NOGC heap leak on `!backend`, and broken `vbd3` matching.
  - `trigger under Qubes defaults: low` — Not called by Qubes default `virtxend` or `qubesd`.

---

## LEAD X44-0219-03 | tools/libs/light/libxl_disk.c:1197 | Stubdom CD-ROM change leaves cis->aodev watches, timers, and hotplug child active when cis->time expires, causing use-after-free in dom0 libxl

- **Path from attacker to the line:**
  1. Dom0 toolstack initiates a CD-ROM media change or eject on an HVM domain running with a Linux QEMU stubdom by calling `libxl_cdrom_insert(ctx, domid, disk, ao_how)` (`tools/libs/light/libxl_disk.c:958`). Note: `libvirt_driver_libxl.so` in Qubes imports `libxl_cdrom_insert` (via `virDomainUpdateDeviceFlags`, verified on `perf3bm`), and `xl cd-insert`/`xl cd-eject` also call it.
  2. `libxl_cdrom_insert()` allocates `libxl__cdrom_insert_state *cis` on `ao->gc` via `GCNEW(cis)` (`libxl_disk.c:968`), where `cis->aodev` (`libxl__ao_device`) is embedded by value (`libxl_disk.c:906`).
  3. `cdrom_insert_lock_acquired()` (`libxl_disk.c:1054-1056`) registers `cis->time` with `LIBXL_HOTPLUG_TIMEOUT * 1000` (40 seconds), calling `cdrom_insert_timout()` (`libxl_disk.c:1601`) -> `cdrom_insert_done()` (`libxl_disk.c:1611`) on expiration.
  4. `cdrom_insert_lock_acquired()` sends QMP `"query-version"` to the stubdom (`libxl_disk.c:1069`), then `cdrom_insert_qmp_connected()` sends QMP `"eject"` (`libxl_disk.c:1106`), `cdrom_insert_stubdom_query_fdset_rm()` sends `"query-fdsets"` (`libxl_disk.c:1127`), and `cdrom_insert_stubdom_parse_fdset_rm()` sends `"remove-fd"` (`libxl_disk.c:1166`) — all answered by the untrusted stubdom QEMU over QMP.
  5. When the stubdom completes `"remove-fd"` (or returns empty fdsets), `cdrom_insert_stubdom_ejected()` (`libxl_disk.c:1197-1202`) starts async `libxl__initiate_device_generic_remove(egc, &cis->aodev)` (which registers `cis->aodev.backend_ds` watch + 10 s `LIBXL_DESTROY_TIMEOUT` timer in `CTX->etimes` and `CTX->watch_slots[]`, and then runs `device_hotplug()` which may spawn a hotplug child `cis->aodev.aes` or driver-domain `cis->aodev.xswait`).
  6. Upon PV remove completion, `cdrom_insert_stubdom_disk_remove_cb()` (`libxl_disk.c:1223-1226`) starts async `libxl__device_disk_add(egc, stubdomid, cis->disk, &cis->aodev)` -> `libxl__wait_device_connection()` (which registers `cis->aodev.backend_ds` watch + 10 s `LIBXL_INIT_TIMEOUT` timer and hotplug `aes`).

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:1197-1203 (and analogously lines 1223-1226)
  /* stubdom PV block dev eject */
  libxl__prepare_ao_device(ao, &cis->aodev);
  cis->aodev.action = LIBXL__DEVICE_ACTION_REMOVE;
  cis->aodev.dev = device;
  cis->aodev.callback = cdrom_insert_stubdom_disk_remove_cb;
  cis->aodev.force.flag = LIBXL__FORCE_OFF;
  libxl__initiate_device_generic_remove(egc, &cis->aodev);
  return;

  // tools/libs/light/libxl_disk.c:1601-1624
  static void cdrom_insert_timout(libxl__egc *egc, libxl__ev_time *ev,
                                  const struct timeval *requested_abs,
                                  int rc)
  {
      EGC_GC;
      libxl__cdrom_insert_state *cis = CONTAINER_OF(ev, *cis, time);
      LOGD(ERROR, cis->domid, "cdrom insertion timed out");
      cdrom_insert_done(egc, cis, rc);
  }

  static void cdrom_insert_done(libxl__egc *egc,
                                libxl__cdrom_insert_state *cis,
                                int rc)
  {
      EGC_GC;

      libxl__ev_time_deregister(gc, &cis->time);
      libxl__ev_time_deregister(gc, &cis->retry_timer);
      libxl__ev_qmp_dispose(gc, &cis->qmp);
      if (cis->qmp.payload_fd >= 0) close(cis->qmp.payload_fd);
      libxl__ev_slowlock_unlock(gc, &cis->qmp_lock);
      libxl_device_disk_dispose(&cis->disk_saved);
      libxl__ao_complete(egc, cis->ao, rc);
  }
  ```
  - **Consequence 1 (`shown`):** A compromised stubdom controls both the timing of QMP replies (`query-version`, `eject`, `query-fdsets`, `remove-fd`) and the PV blkfront state transitions in the stubdom kernel during `libxl__initiate_device_generic_remove()`. By delaying QMP replies for ~38 seconds (just under the 40-second `cis->time` deadline) and then replying, the stubdom forces execution into `cdrom_insert_stubdom_ejected()` (or `cdrom_insert_stubdom_disk_remove_cb()`), where `cis->aodev` registers `backend_ds.w.time_ev` on `CTX->etimes`, `backend_ds.w.watch_ev` in `CTX->watch_slots[]`, and abortables on `ao->abortables` (and potentially `aes` child process/timer or `xswait` watch/timer). By then holding its PV frontend open for >2 seconds, the stubdom causes `cis->time` to fire `cdrom_insert_timout()` -> `cdrom_insert_done()` **while `cis->aodev` is still active**.
  - **Consequence 2 (`shown`):** `cdrom_insert_done()` does not cancel `cis->aodev` (and `libxl__ao_device` does not even support cancellation of an in-flight remove/add/hotplug). It calls `libxl__ao_complete(egc, cis->ao, rc)` immediately. When `libxl_cdrom_insert()` returns (`ao__manip_leave` -> `libxl__ao__destroy`, `libxl_event.c:2032-2041`), `libxl__free_all(&ao->gc)` frees `cis` (including `cis->aodev`, `cis->aodev.backend_ds`, `cis->aodev.xswait`, `cis->aodev.aes`, `cis->aodev.timeout`) and `free(ao)` frees `ao`, **while pointers to `cis->aodev.backend_ds.w.time_ev` remain linked on `CTX->etimes` and pointers to `cis->aodev.backend_ds.w.watch_ev` remain live in `CTX->watch_slots[]`** (plus any active `aes` child in `CTX->children`).
  - **Consequence 3 (`shown`):** On the very next event-loop poll (`libxl_osevent_beforepoll` walking `CTX->etimes`, `libxl_event.c:1300`), xenstore watch delivery (`watchfd_callback` reading `CTX->watch_slots[slotnum]`, `libxl_event.c:717`), timer expiration, or `libxl_ctx_free()`, dom0's `libxl` process (such as long-lived `virtxend`!) dereferences freed heap memory (`cis` and `ao`), causing heap use-after-free, corrupted `CTX->etimes` doubly-linked list, `assert(ao->magic == LIBXL__AO_MAGIC)` abort, or arbitrary heap corruption in dom0.
  - Note: Even a benign slow backend/hotplug script on a stubdom CD-ROM change can trigger this if total elapsed time hits 40 s while `cis->aodev` is running, because `device_hotplug()` alone sets `aes->timeout_ms = LIBXL_HOTPLUG_TIMEOUT * 1000` (40 s) on top of prior QMP + `LIBXL_DESTROY_TIMEOUT` (10 s) + `LIBXL_INIT_TIMEOUT` (10 s).

- **Preconditions under Qubes defaults and unknowns:**
  - Attacker: compromised Linux QEMU stubdom servicing an HVM qube (explicitly in threat model).
  - Precondition: dom0 invokes `libxl_cdrom_insert()` on that HVM qube while the stubdom is running.
  - Under Qubes OS 4.4 (`r44`, Xen 4.22): HVM qubes run with a Linux QEMU stubdom by default, and `libvirt_driver_libxl.so` imports `libxl_cdrom_insert()` (invoked via `virDomainUpdateDeviceFlags`, e.g., `virsh change-media` / `virsh update-device`). However, `qubes-core-admin` (`qvm-start --cdrom` / `qvm-block`) uses `libvirt_domain.attachDevice()` rather than `updateDeviceFlags()`, so reaching this in Qubes requires either `virsh update-device`/`change-media`, `xl cd-insert`/`cd-eject`, or another libvirt client calling `virDomainUpdateDeviceFlags` on a CD-ROM of a stubdom HVM qube.
  - Unknown: whether any Qubes management tool or extension outside `qubes-core-admin` / `qubes-core-admin-client` invokes `virDomainUpdateDeviceFlags` on CD-ROM devices.

- **Decisive observation for a lab test:**
  - On Xen 4.22 (`r44`) with an HVM guest using a Linux stubdom and a CD-ROM, invoke `libxl_cdrom_insert()` inside a long-lived `libxl_ctx` (or `virtxend` via `virsh update-device` / `change-media`) built with ASan or standard libxl assertions while the stubdom delays QMP `"eject"`/`"remove-fd"` replies by ~35-38 s and then stalls PV blkfront disconnect across the 40 s `cis->time` deadline. Observe `cdrom insertion timed out`, `ao ... destroy` freeing `cis`, followed immediately by ASan heap-use-after-free (in `CTX->etimes` / `watchfd_callback` / `device_backend_callback`) or `assert(ao->magic == LIBXL__AO_MAGIC)` abort in dom0.

- **Duplicate search:**
  - **New finding (not a duplicate).**
  - Checked `/srv/qubes-lab/tracker`: zero matches for `cdrom_insert_timout`, `cdrom_insert_done`, `cdrom_insert_stubdom_ejected`, or `cis->aodev` UAF.
  - Checked newest upstream Xen (`119f9b8f47` in `/srv/qubes-lab/repos/xen`): introduced by commit `a18b50614d` ("libxl: Enable stubdom cdrom changing", Jul 2024, Xen 4.20+) and completely unfixed at HEAD `119f9b8f47` (`cdrom_insert_done` at lines 1611-1624 still omits any `aodev` handling/guard).
  - `xsa-history.tsv`: no XSA covers this.

- **r43 comparison:**
  - `r43` (Xen 4.19.6) does **not** have this code: `libxl_cdrom_insert()` in `r43` rejects stubdom guests immediately with `ERROR_INVAL` ("cdrom-insert doesn't work for stub domains"). This is a regression/new defect in Xen 4.20+ / Qubes r44 (`Xen 4.22.0`).

- **Variants checked:**
  - `xenidx.py similar r44:tools/libs/light/libxl_disk.c:cdrom_insert_stubdom_ejected -k 10`, `xenidx.py similar r44:tools/libs/light/libxl_disk.c:cdrom_insert_stubdom_disk_remove_cb -k 10`, and `xenidx.py query --tree r44 "libxl timeout callback completes ao and frees state while ao_device remove or add watch is still active" -k 10`, plus manual check of every `libxl__ev_time_register_rel` caller in `tools/libs/light/`:
    - `libxl_pci.c:2037-2206` (`pci_remove_timeout` / `pci_remove_detached` / `pci_remove_stubdom_done`): CLEAN — `pci_remove_detached` explicitly deregisters `prs->timeout`, `prs->retry_timer`, and `prs->qmp` at lines 2075-2077 BEFORE starting `stubdom_aodev` at line 2190.
    - `libxl_usb.c:488-548` (`device_usbctrl_add_timeout`): CLEAN — `aodev->timeout` is only registered for QMP-only (`LIBXL__DEVICE_KIND_NONE`) branch, never concurrently with `libxl__wait_device_connection`.
    - `libxl_domain.c:1944` (`set_vcpuonline_timeout`): CLEAN — only drives QMP (`svos->qmp`), no `aodev`.
    - `cdrom_insert_stubdom_ejected` / `cdrom_insert_stubdom_disk_remove_cb` is uniquely broken because commit `a18b50614d` spliced `cis->aodev` remove and add operations into the middle of an existing QMP state machine without pausing/deregistering `cis->time` while `cis->aodev` is active (unlike `pci_remove_detached`).

- **Optional features/modes/parameters:**
  - HVM qube with Linux QEMU stubdom: Qubes OS default for all HVM qubes (`qubes-core-libvirt` patch `0008-libxl-add-linux-stubdom-support.patch`).
  - CD-ROM device attached to HVM qube + runtime media change via `libxl_cdrom_insert()` (`virsh update-device`/`change-media` or `xl cd-insert`/`cd-eject`): optional user/admin action; guest cannot initiate `libxl_cdrom_insert()` directly unless `xl` is also monitoring `libxl_evenable_disk_eject` (which triggers `libxl_cdrom_insert()` on guest/stubdom eject).

- **Ratings:**
  - `defect: high` — Unambiguous, deterministic heap use-after-free and `CTX->etimes`/`watch_slots` corruption in dom0 `libxl` when `cis->time` expires during stubdom `aodev` remove or add.
  - `trigger under Qubes defaults: medium` — Present in Qubes r44 (`Xen 4.22.0`) and reachable in long-lived `virtxend` via `libvirt_driver_libxl.so` (`virDomainUpdateDeviceFlags`), which runs HVM qubes with Linux stubdoms by default; requires an admin/toolstack CD-ROM update on an HVM qube (`qubes-core-admin` itself uses `attachDevice` rather than `updateDeviceFlags`).

---

## LEAD X44-0219-04 | tools/libs/light/libxl_disk.c:91 | libxl_evenable_disk_eject() fails to call libxl__ev_xswatch_init(), causing error cleanup to deregister active watch slot 0 with NULL path

- **Path from attacker to the line:**
  1. Dom0 toolstack calls `libxl_evenable_disk_eject(ctx, guest_domid, vdev, user, &evg)` (`tools/libs/light/libxl_disk.c:81`).
  2. Lines 90-91 allocate `evg` with `malloc()` and zero it with `memset(evg, 0, sizeof(*evg))`. `libxl__ev_xswatch_init(&evg->watch)` (which sets `evg->watch.slotnum = -1`, `libxl_internal.h:1196-1197`) is **never called**, leaving `evg->watch.slotnum == 0` and `evg->watch.path == NULL`.
  3. If any error occurs before `libxl__ev_xswatch_register()` succeeds — e.g., at line 106 (`!path`), line 115 (`libxl__xs_read_checked()` error), or line 121 (`libxl__ev_xswatch_register()` fails, for instance if XenStore watch quota is hit or `xs_watch` fails) — execution jumps to `out:` (`libxl_disk.c:128-130`), which calls `libxl__evdisable_disk_eject(gc, evg)`.
  4. `libxl__evdisable_disk_eject()` (`libxl_disk.c:141-142`) checks `if (libxl__ev_xswatch_isregistered(&evg->watch))`, which evaluates `evg->watch.slotnum >= 0` (`libxl_internal.h:1199`) -> **true** (`0 >= 0`), and calls `libxl__ev_xswatch_deregister(gc, &evg->watch)`.

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:90-94, 128-130, 141-142
  evg = malloc(sizeof(*evg));  if (!evg) { rc = ERROR_NOMEM; goto out; }
  memset(evg, 0, sizeof(*evg));
  evg->user = user;
  evg->domid = guest_domid;
  XEN_LIST_INSERT_HEAD(&CTX->disk_eject_evgens, evg, entry);
  ...
  out:
      if (evg)
          libxl__evdisable_disk_eject(gc, evg);
  ...
  if (libxl__ev_xswatch_isregistered(&evg->watch))
      libxl__ev_xswatch_deregister(gc, &evg->watch);
  ```
  And in `libxl__ev_xswatch_deregister()` (`tools/libs/light/libxl_event.c:846-861`):
  ```c
  if (w->slotnum >= 0) {
      const char *token = watch_token(gc, w->slotnum, w->counterval);
      ...
      if (!xs_unwatch(CTX->xsh, w->path, token))
          ...
      libxl__ev_watch_slot *slot = &CTX->watch_slots[w->slotnum];
      XEN_SLIST_INSERT_HEAD(&CTX->watch_freeslots, slot, empty);
      w->slotnum = -1;
      CTX->nwatches--;
      watches_check_fd_deregister(gc);
  }
  ```
  - **Consequence 1 (`shown`):** `xs_unwatch(CTX->xsh, NULL, token)` evaluates `strlen(path) + 1` at `tools/libs/store/xs.c:1249` with `path == NULL`, immediately crashing the dom0 toolstack process with `SIGSEGV`.
  - **Consequence 2 (`shown`):** Even if `xs_unwatch` were not reached or tolerated `NULL`, `libxl__ev_xswatch_deregister()` would index `CTX->watch_slots[0]` (`NULL` dereference if no watch was ever registered), push slot 0 onto `CTX->watch_freeslots` while it belongs to an unrelated active watch (such as `ctx->death_watch`), and decrement `CTX->nwatches` (corrupting the watch slot table and potentially closing `CTX->watch_efd`).
  - Note: On unmodified code, hitting `out:` requires `libxl__xs_read_checked` or `libxl__ev_xswatch_register` to fail (not trivially forced by an ordinary guest under normal XenStore quotas). Notably, `EXP-U29-ver`'s Patch 2 (`0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch`) added `if (devid < 0) goto out;` and `if (!configured_vdev) goto out;` after `evg` allocation without adding `libxl__ev_xswatch_init(&evg->watch)` — meaning that patch turns missing `dev` or invalid `vdev` directly into this `xs_unwatch(NULL)` crash on any caller.

- **Preconditions under Qubes defaults and unknowns:**
  - Same toolstack precondition as **X44-0219-01**: `libxl_evenable_disk_eject()` is not called by Qubes default `virtxend` or `qubesd`.
  - Additionally requires hitting an `out:` error path before `libxl__ev_xswatch_register()` succeeds.

- **Decisive observation for a lab test:**
  - Call `libxl_evenable_disk_eject()` in a state where `libxl__ev_xswatch_register()` fails (or after forcing an error before line 119, e.g., `xs_watch` error or read failure on `dev`), and observe immediate `SIGSEGV` in `libxl__ev_xswatch_deregister()` -> `xs_unwatch(xsh, NULL, ...)` or corruption of `CTX->watch_slots[0]`.

- **Duplicate search:**
  - **New finding (not a duplicate).**
  - Checked `/srv/qubes-lab/tracker`: zero matches for `libxl__ev_xswatch_init` missing in `libxl_evenable_disk_eject`; `EXP-U29-ver`'s Patch 2 did not notice or fix this (it jumps to `out:` after `evg` is allocated with `watch.slotnum == 0`, which hits this crash whenever `devid < 0` or `!configured_vdev`).
  - Checked newest upstream Xen (`119f9b8f47`, `tools/libs/light/libxl_disk.c:90-130`): still unfixed (`libxl__ev_xswatch_init` is never called anywhere in `libxl_disk.c`).
  - `xsa-history.tsv`: no XSA covers this.

- **r43 comparison:**
  - `r43` (`tools/libs/light/libxl_disk.c:90-130`) has the exact same missing `libxl__ev_xswatch_init(&evg->watch)`.

- **Variants checked:**
  - `xenidx.py similar r44:tools/libs/light/libxl_disk.c:libxl_evenable_disk_eject -k 10` and grep for `libxl__ev_xswatch ` across `tools/libs/light/`:
    - `libxl.c:67` calls `libxl__ev_xswatch_init(&ctx->death_watch)`.
    - `libxl_aoutils.c:28` calls `libxl__ev_xswatch_init(&xswa->watch_ev)`.
    - `libxl_dom_save.c:47`, `libxl_dom_suspend.c:35, 575`, `libxl_colo_restore.c:184`, `libxl_event.c:1123` all call `libxl__ev_xswatch_init()`.
    - Only `libxl_evenable_disk_eject()` relies on `memset(evg, 0, sizeof(*evg))` and omits `libxl__ev_xswatch_init(&evg->watch)`.

- **Optional features/modes/parameters:**
  - Requires `libxl_evenable_disk_eject()` (not used by Qubes default `virtxend`/`qubesd`) plus an error before watch registration completes.

- **Ratings:**
  - `defect: high` — Definite NULL dereference (`xs_unwatch(..., NULL, ...)`) and `watch_slots[0]` corruption on any error path in `libxl_evenable_disk_eject()`.
  - `trigger under Qubes defaults: low` — `libxl_evenable_disk_eject()` is not called under default Qubes OS, and an attacker cannot easily force the error path on unmodified code without a XenStore failure.
