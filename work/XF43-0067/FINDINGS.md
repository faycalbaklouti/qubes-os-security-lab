# Findings — Chunk X43-0067

Chunk: `X43-0067` | Tree: `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9) | File: `tools/libs/light/libxl_disk.c:1-1495`

---

## LEAD X43-0067-01 | tools/libs/light/libxl_disk.c:108 | libxl_evenable_disk_eject() reads backend pointer and dev from guest-writable frontend path instead of dom0-only libxl path

- **Path from attacker to line:**
  1. Domain creation sets up a removable VBD via `device_disk_add()` (`tools/libs/light/libxl_disk.c:512`) -> `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:188-249`), which creates `frontend_path` (`/local/domain/<domid>/device/vbd/<devid>`) and its `backend` child with `frontend_perms` (`id = device->domid, perms = XS_PERM_NONE`), making the entire frontend subtree writable by `domid` (the stub domain for stubdom HVM, or the guest itself for PVH / non-stubdom HVM). `device_disk_add()` writes `dev` only to `back` (`libxl_disk.c:453-454`), not to `front` (`libxl_disk.c:479-489`).
  2. A toolstack using `libxl` (such as `xl` in `tools/xl/xl_vmcontrol.c:1027`) calls `libxl_evenable_disk_eject(ctx, domid, vdev, ...)`, which selects `domid = libxl_get_stubdom_id(ctx, guest_domid)` or `guest_domid` (`libxl_disk.c:96-99`) and constructs `libxl_path` using `libxl__domain_device_frontend_path()` (`libxl_disk.c:108-109`).
  3. The attacker domain writes or removes `/local/domain/<domid>/device/vbd/<devid>/dev`, `/backend`, and `/eject`. When `"eject"` is written to `/eject`, XenStore fires `disk_eject_xswatch_callback()` (`libxl_disk.c:21-79`), which delivers `LIBXL_EVENT_TYPE_DISK_EJECT` to the toolstack (for `xl`, `tools/xl/xl_vmcontrol.c:1115` passes `&event->u.disk_eject.disk` directly into `libxl_cdrom_insert()` at `libxl_disk.c:861`).

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:101-117
  int devid = libxl__device_disk_dev_number(vdev, NULL, NULL);

  path = GCSPRINTF("%s/eject",
                  libxl__domain_device_frontend_path(gc, domid, devid,
                  LIBXL__DEVICE_KIND_VBD));
  if (!path) { rc = ERROR_NOMEM; goto out; }

  const char *libxl_path = libxl__domain_device_frontend_path(gc, domid, devid,
                                                              LIBXL__DEVICE_KIND_VBD);
  evg->be_ptr_path = libxl__sprintf(NOGC, "%s/backend", libxl_path);

  const char *configured_vdev;
  rc = libxl__xs_read_checked(gc, XBT_NULL,
          GCSPRINTF("%s/dev", libxl_path), &configured_vdev);
  if (rc) goto out;

  evg->vdev = libxl__strdup(NOGC, configured_vdev);
  ```
  - **Consequence 1 (`shown`):** `libxl_path` uses `libxl__domain_device_frontend_path()` instead of `libxl__domain_device_libxl_path()`. `evg->be_ptr_path` therefore points to `/local/domain/<domid>/device/vbd/<devid>/backend`, which the guest or stubdom owns and can freely overwrite or delete, feeding attacker-controlled strings into `disk_eject_xswatch_callback()` (`libxl_disk.c:44-68`).
  - **Consequence 2 (`shown`):** `libxl__xs_read_checked()` returns `0` with `configured_vdev = NULL` on `ENOENT` (`libxl_xshelp.c:217-222`), and `device_disk_add()` never writes `dev` into `frontend_path`. Because `configured_vdev == NULL` is not checked and `libxl__strdup(NOGC, NULL)` returns `NULL` (`libxl_internal.c:179`), `evg->vdev` is `NULL` by default. When `"eject"` is written and `xl_vmcontrol.c:1115` passes `event->u.disk_eject.disk` (with `disk->vdev == NULL`) to `libxl_cdrom_insert()`, non-stubdom HVM reaches `strcmp(disk->vdev, disks[i].vdev)` (`libxl_disk.c:911`), dereferencing `NULL` and crashing the dom0 toolstack process (`SIGSEGV`).
  - **Consequence 3 (`shown`):** If the guest or stubdom creates `/local/domain/<domid>/device/vbd/<devid>/dev` before `libxl_evenable_disk_eject()` runs (e.g., in `xl`, where the guest is unpaused before `libxl_evenable_disk_eject()`), the attacker controls `evg->vdev` and therefore `event->u.disk_eject.disk.vdev`, allowing it to name another CD-ROM `vdev` of the domain.
  - **Consequence 4 (`shown`):** `devid` from `libxl__device_disk_dev_number()` (`libxl_disk.c:101`) is not checked for `< 0`, so an invalid `vdev` registers a watch on `.../vbd/-1/eject` and reads `.../vbd/-1/dev`.

- **Preconditions under Qubes defaults:**
  - Requires a dom0 toolstack calling `libxl_evenable_disk_eject()` on a domain with a removable disk.
  - Under Qubes OS 4.3 defaults, `qubesd` manages domains via `libvirt` (`virtxend` / `libvirt_driver_libxl.so`), which does **not** call `libxl_evenable_disk_eject()` (confirmed in `qubes-core-libvirt` grep and tracker verification of `libvirt_driver_libxl.so`).
  - XSM is disabled under Qubes defaults (dummy policy); XenStore node permissions alone govern access, and `frontend_perms` unconditionally grants write ownership to `domid`.
  - Could not establish whether any non-default Qubes script or admin invocation runs `xl create` directly on a guest with a removable CD-ROM; if `xl` is used manually, the path is immediately reachable.

- **Decisive observation for a lab test:**
  - Create a non-stubdom HVM domain with a removable CD-ROM via `xl` (or call `libxl_evenable_disk_eject()` directly on a domain with a VBD), confirm via XenStore permissions that `domid` owns `/local/domain/<domid>/device/vbd/<devid>` and that `.../dev` is absent, and observe that writing `"eject"` to `.../eject` produces a `DISK_EJECT` event with `disk.vdev == NULL` and causes `xl` to terminate with `SIGSEGV` at `libxl_cdrom_insert()` (`libxl_disk.c:911`).

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. `git blame` shows lines `103-105, 108-109` were introduced by commit `43a858403e9` (2018-01-24, *"libxl: use libxl__device_kind to get device XS entry"*), regressing XSA-175 (`e4dccc73a36f`) and XSA-178 (`c69871a2fb26`, `62b4d4769ca3`).
  - `xsa-history.tsv`: lists only `XSA-403` for `tools/libs/light/libxl_disk.c` (does not list XSA-175/178).
  - Tracker grep (`/srv/qubes-lab/tracker`): **already tracked** in `work/EXP-U29-ver/` (`EXP-U29-01`, proof `xenproject__xen__libxl-disk-eject-libxl-path`), `work/XEN-KITS-PUBLIC/council/evidence-libxl-eject.md`, `work/XF44-0219/`, and `work/XV-023/`.

- **Comparison with r44:**
  - `r44` (`tools/libs/light/libxl_disk.c:81-134`) has the **exact same code** (lines `108-117` identical). In `r44`, `libxl_cdrom_insert()` also removed the stubdom rejection (commit `a18b50614d`), widening downstream `cdrom_insert` reach to stubdom HVM domains when `libxl_evenable_disk_eject()` is used.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_disk.c:libxl_evenable_disk_eject -k 10`: top hits were within `libxl_disk.c` (`libxl__evdisable_disk_eject`, `libxl_evdisable_disk_eject`, `disk_eject_xswatch_callback`, `cdrom_insert_*`, `libxl__device_disk_local_initiate_detach`, `libxl_vdev_to_device_disk`). Checked `libxl_vdev_to_device_disk` (`760-782`): uses `libxl__device_disk_get_path` -> dom0-only `/libxl`.
  - `xenidx.py query --tree r43 "read xenstore frontend backend path and parse with sscanf without checking return value" -k 10`: checked `libxl__parse_backend_path` (`libxl_device.c:124-140`, checks `rc != 4`), `libxl__backendpath_parse_domid` (`libxl_device.c:440-453`, checks `r == 2 && delim_sc == '/'`), `libxl__nic_from_xenstore` (`libxl_nic.c:278-426`, uses `libxl_path`), `libxl__disk_from_xenstore` (`libxl_disk.c:545-722`, uses `libxl_path`), `libxl__device_pci_from_xs_be` (`libxl_pci.c:2504-2551`, called with dom0 backend path; notes unchecked `sscanf` at `libxl_pci.c:2515` on dom0-owned PCI backend path, outside this chunk). Also checked `libxl_nic.c:457-466`, `libxl_usb.c:792-796`, `libxl_vtpm.c:104-110`, `libxl_vdispl.c:166-174`, `libxl_vkb.c:295-303`, `libxl_vsnd.c:603-611`: all correctly call `libxl__domain_device_libxl_path()` for `backend`. No other `libxl_evenable_*` function has this bug.

- **Optional features / modes / parameters and Qubes defaults:**
  - Toolstack using `libxl_evenable_disk_eject()`: Qubes default is `libvirt` (`virtxend`) + `qubesd`, which does not call `libxl_evenable_disk_eject()` (`qubes-core-libvirt` grep / tracker `f2-qubes-432-live.log`); guest cannot change the dom0 toolstack.
  - Removable disk (`disk->removable`): configured in domain XML (`qubes-core-admin/templates/libvirt/xen.xml:50` supports optional CD-ROM boot); guest cannot add a removable disk.
  - Non-stubdom HVM (needed in `r43` to reach `libxl_cdrom_insert:911`): Qubes default enables Linux stubdomain for HVM (`qubes-core-admin/templates/libvirt/xen.xml:196`, `linux-stubdom` defaults to `True`); guest cannot disable its stubdomain.

- **Ratings:**
  - `defect: high` — Direct regression of XSA-175/XSA-178; constructs `libxl_path` from the guest-writable frontend directory instead of `/libxl`, handing control of `be_ptr_path` and `vdev` (including NULL `vdev` crash) to an untrusted guest or stubdom.
  - `trigger under Qubes defaults: low` — Neither `virtxend` nor `qubesd` calls `libxl_evenable_disk_eject()` in default Qubes OS 4.3; only reachable if `xl` or another libxl consumer calls it directly.

---

## LEAD X43-0067-02 | tools/libs/light/libxl_disk.c:55 | disk_eject_xswatch_callback() runs unchecked sscanf() into uninitialized stack buffer backend_type[6] and truncates vbd3

- **Path from attacker to line:**
  1. A toolstack registers `disk_eject_xswatch_callback()` via `libxl_evenable_disk_eject()` (`libxl_disk.c:119-120`), which sets `evg->be_ptr_path` to guest/stubdom-writable `/local/domain/<domid>/device/vbd/<devid>/backend` (`libxl_disk.c:108-110`) and watches `/local/domain/<domid>/device/vbd/<devid>/eject` (`libxl_disk.c:103-105`).
  2. The attacker writes a crafted string (not matching `"/local/domain/%d/backend/%5[a-z]/..."`) to `.../backend` and writes `"eject"` to `.../eject`.
  3. XenStore invokes `disk_eject_xswatch_callback()` (`libxl_disk.c:21-79`), which reads `evg->be_ptr_path` at line `44` and passes `backend` to `sscanf()` at lines `55-58`.

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:27, 44-68
  char backend_type[BACKEND_STRING_SIZE+1];
  ...
  rc = libxl__xs_read_checked(gc, XBT_NULL, evg->be_ptr_path, &backend);
  ...
  if (!backend) {
      /* device has been removed, not simply ejected */
      return;
  }

  sscanf(backend,
          "/local/domain/%d/backend/%" TOSTRING(BACKEND_STRING_SIZE)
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
  - **Consequence 1 (`shown`):** `backend_type[6]` is uninitialized on the stack (`libxl_disk.c:27`) and the return value of `sscanf()` (`libxl_disk.c:55`) is ignored. If the attacker writes any non-matching string (such as `"foo"` or `"/local/domain/1/backend/123"`) to `evg->be_ptr_path`, `sscanf()` returns `0` or `1` without writing `backend_type`, leaving all 6 bytes uninitialized (and potentially lacking any NUL byte). Lines `59-64` pass `backend_type` to `strcmp()`, causing undefined behavior and out-of-bounds stack reads in the dom0 toolstack.
  - **Consequence 2 (`shown`):** If the attacker writes `"/local/domain/<arbitrary_domid>/backend/vbd/0/0"`, `sscanf()` sets `disk->backend_domid` to the attacker-chosen domain ID, spoofing the backend domain in `LIBXL_EVENT_TYPE_DISK_EJECT`.
  - **Consequence 3 (`shown`):** The scanset `%5[a-z]` excludes ASCII digits `'0'-'9'`, so even for a legitimate `vbd3` backend path (`"/local/domain/0/backend/vbd3/1/51712"`), `sscanf()` stops before `'3'` and stores `"vbd"` in `backend_type`. Line `60` (`!strcmp(backend_type, "vbd3")`) is therefore dead code, and Qubes patch `1002` (`ebffa1e232`, lines `64-65`) causes `"vbd3"` backends to be misclassified as `LIBXL_DISK_BACKEND_PHY` instead of `LIBXL_DISK_BACKEND_TAP`.

- **Preconditions under Qubes defaults:**
  - Consequence 1 & 2 require a dom0 toolstack calling `libxl_evenable_disk_eject()` (not called by `virtxend` or `qubesd` under Qubes 4.3 defaults) combined with Lead `X43-0067-01` (guest/stubdom control over `evg->be_ptr_path`).
  - Consequence 3 (`vbd3` truncation) triggers for any `LIBXL_DISK_BACKEND_TAP` (`vbd3`) disk even after `X43-0067-01` is fixed, whenever `disk_eject_xswatch_callback()` runs.
  - XSM is off under Qubes defaults.

- **Decisive observation for a lab test:**
  - Build `libxl` with ASan/MSan/UBSan or run `disk_eject_xswatch_callback()` with `evg->be_ptr_path` containing `"invalid"` and observe an uninitialized-memory read (or out-of-bounds stack read if the stack slot has no NUL byte) at `strcmp(backend_type, ...)` (`libxl_disk.c:59`). With `evg->be_ptr_path` set to `"/local/domain/0/backend/vbd3/1/5632"`, observe `disk->backend == LIBXL_DISK_BACKEND_PHY` instead of `LIBXL_DISK_BACKEND_TAP`.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. `git blame` shows lines `27, 55, 57-58` from `da73cb99960` (2017), line `56` macro rename `36ce9faad9e` (2025), lines `59-60` from `6d7d8d2b3e3` (2024), lines `64-65` from Qubes patch `1002` (`ebffa1e232`, 2015).
  - `xsa-history.tsv`: lists only `XSA-403` for `libxl_disk.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already tracked** in `work/EXP-U29-ver/kit/0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch`, `work/DOCS-PROOFS-09-A2/`, and `work/XF44-0219/`.

- **Comparison with r44:**
  - `r44` (`tools/libs/light/libxl_disk.c:21-79`) has the **exact same defect** (only `TOSTRING` was renamed to `STR` at line `56`).

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_disk.c:disk_eject_xswatch_callback -k 10` and `xenidx.py query --tree r43 "read xenstore frontend backend path and parse with sscanf without checking return value" -k 10`:
    - Checked `libxl__parse_backend_path` (`libxl_device.c:124-140`): checks `if (rc != 4) return ERROR_FAIL;` and uses `%15[^/]` (handles `vbd3` cleanly).
    - Checked `libxl__backendpath_parse_domid` (`libxl_device.c:440-453`): checks `if (!(r == 2 && delim_sc == '/')) return ERROR_FAIL;`.
    - Checked `backend_watch_callback` (`libxl_device.c:1781-1825`): delegates path parsing to `libxl__parse_backend_path()` and checks `rc`.
    - Checked `device_destroy_be_watch_cb` (`libxl_device.c:1410-1434`) and `dm_resume_xswatch_cb` (`libxl_dom_suspend.c:722-741`): no `sscanf` or uninitialized stack buffer.
    - Checked `libxl__device_pci_from_xs_be` (`libxl_pci.c:2504-2551`, outside chunk): initializes `domain/bus/dev/func = 0`, calls unchecked `sscanf(s, PCI_BDF, ...)` on dom0-only PCI backend path (separate chunk).

- **Optional features / modes / parameters and Qubes defaults:**
  - Toolstack calling `libxl_evenable_disk_eject()`: not called by Qubes default `virtxend` or `qubesd` (`qubes-core-libvirt` grep / tracker live check); guest cannot enable it.
  - `LIBXL_DISK_BACKEND_TAP` (`vbd3`): not used for Qubes CD-ROMs by default (`qubes-core-admin` uses `phy`/`vbd` or `qdisk` in stubdom); guest cannot change backend type.

- **Ratings:**
  - `defect: high` — Unchecked `sscanf()` into an uninitialized 6-byte stack buffer followed by `strcmp()` causes UB / OOB stack reads on malformed input, and `%5[a-z]` breaks `vbd3` matching.
  - `trigger under Qubes defaults: low` — Requires `libxl_evenable_disk_eject()` to be registered, which `virtxend` and `qubesd` do not call under Qubes 4.3 defaults.

---

## LEAD X43-0067-03 | tools/libs/light/libxl_disk.c:41 | disk_eject_xswatch_callback() leaks NOGC libxl_event on every eject write when be_ptr_path is missing or unreadable

- **Path from attacker to line:**
  1. A toolstack registers `disk_eject_xswatch_callback()` via `libxl_evenable_disk_eject()` (`libxl_disk.c:119-120`).
  2. Via Lead `X43-0067-01`, the guest or stubdom owns both `wpath` (`/local/domain/<domid>/device/vbd/<devid>/eject`) and `evg->be_ptr_path` (`/local/domain/<domid>/device/vbd/<devid>/backend`).
  3. The attacker deletes `.../backend` (so `libxl__xs_read_checked()` returns `rc = 0, backend = NULL`) and writes `"eject"` to `.../eject` repeatedly.

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:30-53
  value = libxl__xs_read(gc, XBT_NULL, wpath);

  if (!value || strcmp(value,  "eject"))
      return;

  if (libxl__xs_printf(gc, XBT_NULL, wpath, "")) {
      LIBXL__EVENT_DISASTER(gc, "xs_write failed acknowledging eject",
                            errno, LIBXL_EVENT_TYPE_DISK_EJECT);
      return;
  }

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
  ```
  - **Consequence 1 (`shown`):** `NEW_EVENT()` calls `libxl__event_new()` (`libxl_event.c:1674`), which allocates `ev` using `libxl__zalloc(NOGC, sizeof(*ev))` (not tracked by `gc`). When `rc != 0` (line `48`) or `!backend` (line `52`), `disk_eject_xswatch_callback()` returns without calling `libxl_event_free(CTX, ev)` or queuing `ev` via `libxl__event_occurred()`, permanently leaking `ev`.
  - **Consequence 2 (`shown`):** Even after `X43-0067-01` is fixed (moving `be_ptr_path` to `/libxl/...`), if a removable disk is removed from `/libxl` while the eject watch remains active, or if a guest/stubdom repeatedly writes `"eject"` to `<fe>/eject` after device removal, every `"eject"` write is acknowledged to `""` (`libxl_disk.c:35`) and leaks one `libxl_event` (`NOGC`) without bound, eventually exhausting dom0 toolstack memory and triggering `libxl__alloc_failed()` (`abort()`).

- **Preconditions under Qubes defaults:**
  - Requires a dom0 toolstack calling `libxl_evenable_disk_eject()` (not called by `virtxend` or `qubesd` under Qubes 4.3 defaults).
  - Requires either Lead `X43-0067-01` (attacker deletes `<fe>/backend`) or device removal leaving the eject watch registered while the guest/stubdom can still write `<fe>/eject`.
  - XSM is disabled under Qubes defaults.

- **Decisive observation for a lab test:**
  - Enable a disk eject watch via `libxl_evenable_disk_eject()`, remove the node at `evg->be_ptr_path`, write `"eject"` to `wpath` `N` times under Valgrind/LSan or RSS monitoring, and observe `N` leaked `libxl_event` allocations from `libxl__event_new()` (`libxl_event.c:1674`) with zero events delivered.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. `git blame` shows lines `41-53` unchanged since `da73cb99960` (2017-02-08; error message text at line `46` touched by `8898caeb95c` in 2020).
  - `xsa-history.tsv`: lists only `XSA-403` for `libxl_disk.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already tracked** in `work/EXP-U29-ver/kit/0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch` (line 13: *"NEW_EVENT() is allocated before reading evg->be_ptr_path, leaking..."*) and `work/XF44-0219/`.

- **Comparison with r44:**
  - `r44` (`tools/libs/light/libxl_disk.c:41-53`) has the **exact same code**.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_disk.c:disk_eject_xswatch_callback -k 10` plus grep of all `NEW_EVENT(` call sites in `r43/tools/libs/light/`:
    - `libxl_create.c:1485`: passes `NEW_EVENT(...)` directly to `libxl__event_occurred()` (no intermediate early return).
    - `libxl_event.c:2114`: assigns `ev = NEW_EVENT(...)` and immediately calls `libxl__event_occurred()` (no early return).
    - `libxl_domain.c:904` (`domain_death_occurred`) and `libxl_domain.c:988` (`domain_death_xswatch_callback`): allocate `ev` only after checks pass and immediately call `libxl__event_occurred()`.
    - No other `NEW_EVENT()` call site in `libxl` leaks `ev` on an early return.

- **Optional features / modes / parameters and Qubes defaults:**
  - Toolstack calling `libxl_evenable_disk_eject()`: not called by Qubes default `virtxend` or `qubesd`; guest cannot change this.

- **Ratings:**
  - `defect: high` — Unconditional `NOGC` heap leak on every watch firing when `be_ptr_path` is absent or fails to read, directly repeatable by a guest/stubdom owning `wpath`.
  - `trigger under Qubes defaults: low` — Not reachable through `virtxend` or `qubesd` in default Qubes OS 4.3; only reachable if `xl` or another libxl consumer registers disk eject watches.

---

## LEAD X43-0067-04 | tools/libs/light/libxl_disk.c:91 | libxl_evenable_disk_eject() omits libxl__ev_xswatch_init(), causing error cleanup to deregister slot 0 with NULL path

- **Path from attacker to line:**
  1. A toolstack calls `libxl_evenable_disk_eject()` (`libxl_disk.c:81-134`).
  2. Lines `90-91` allocate `evg` with `malloc()` and clear it with `memset(evg, 0, sizeof(*evg))` without calling `libxl__ev_xswatch_init(&evg->watch)` (`libxl_internal.h:1195-1196`, which sets `slotnum = -1`).
  3. If any error occurs before `libxl__ev_xswatch_register()` succeeds — at line `106` (`!path`), line `115` (`libxl__xs_read_checked()` error), or line `121` (`libxl__ev_xswatch_register()` error, such as XenStore watch registration failure or OOM) — execution jumps to `out:` (`libxl_disk.c:128-130`) and calls `libxl__evdisable_disk_eject(gc, evg)` (`libxl_disk.c:136-149`).
  4. `libxl__evdisable_disk_eject()` checks `libxl__ev_xswatch_isregistered(&evg->watch)` (`libxl_disk.c:141`), which tests `xw->slotnum >= 0` (`libxl_internal.h:1197-1198`) and calls `libxl__ev_xswatch_deregister(gc, &evg->watch)` (`libxl_disk.c:142` -> `libxl_event.c:841-862`).

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:90-94, 113-130
  evg = malloc(sizeof(*evg));  if (!evg) { rc = ERROR_NOMEM; goto out; }
  memset(evg, 0, sizeof(*evg));
  evg->user = user;
  evg->domid = guest_domid;
  XEN_LIST_INSERT_HEAD(&CTX->disk_eject_evgens, evg, entry);
  ...
  rc = libxl__xs_read_checked(gc, XBT_NULL,
          GCSPRINTF("%s/dev", libxl_path), &configured_vdev);
  if (rc) goto out;
  ...
  rc = libxl__ev_xswatch_register(gc, &evg->watch,
                                  disk_eject_xswatch_callback, path);
  if (rc) goto out;
  ...
   out:
      if (evg)
          libxl__evdisable_disk_eject(gc, evg);
  ```
  ```c
  // tools/libs/light/libxl_internal.h:1195-1198
  static inline void libxl__ev_xswatch_init(libxl__ev_xswatch *xswatch_out)
                  { xswatch_out->slotnum = -1; }
  static inline int libxl__ev_xswatch_isregistered(const libxl__ev_xswatch *xw)
                  { return xw->slotnum >= 0; }
  ```
  - **Consequence 1 (`shown`):** Because `evg->watch.slotnum` is `0` (`>= 0`) and `evg->watch.path` is `NULL`, `libxl__ev_xswatch_isregistered()` returns true and `libxl__ev_xswatch_deregister()` calls `xs_unwatch(CTX->xsh, w->path, token)` (`libxl_event.c:852`). In `tools/libs/store/xs.c:1185`, `xs_unwatch()` executes `strlen(path) + 1` on `path == NULL`, immediately crashing the dom0 toolstack process with `SIGSEGV`.
  - **Consequence 2 (`shown`):** Even if `xs_unwatch()` did not crash (e.g., mocked or guarded), `libxl__ev_xswatch_deregister()` (`libxl_event.c:857-860`) indexes `&CTX->watch_slots[0]` (which may be `NULL` if no watch has ever been registered, or an unrelated active watch such as `CTX->death_watch`), inserts slot `0` onto `CTX->watch_freeslots` (corrupting the live slot / double-allocating it on the next watch), and decrements `CTX->nwatches` (underflowing if `0`).
  - **Note on tracker patch hygiene (`shown`):** `work/EXP-U29-ver/kit/0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch` adds two `goto out` error paths (`devid < 0` and `!configured_vdev`) after `memset(evg, 0, sizeof(*evg))` without adding `libxl__ev_xswatch_init(&evg->watch)`, which would hit this exact crash on those new error returns.

- **Preconditions under Qubes defaults:**
  - Requires a dom0 toolstack calling `libxl_evenable_disk_eject()` (not called by `virtxend` or `qubesd` under Qubes 4.3 defaults) AND an error at lines `106`, `115`, or `121` (dom0 XenStore/watch error or OOM; dom0 is exempt from XenStore permissions and guest watch quotas, so an unprivileged guest cannot directly force those errors in unmodified `r43`).

- **Decisive observation for a lab test:**
  - Call `libxl_evenable_disk_eject()` under a failure condition before watch registration completes (e.g., failing `xs_watch` or `xs_read` returning `EIO`, or an invalid `vdev` with a `devid < 0` check before `libxl__ev_xswatch_init`), and observe `SIGSEGV` in `strlen()` called from `xs_unwatch()` (`tools/libs/store/xs.c:1185`) via `libxl__ev_xswatch_deregister()` (`libxl_event.c:852`).

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. `git blame` shows lines `90-91` unchanged since `da73cb99960` (2017-02-08).
  - `xsa-history.tsv`: lists only `XSA-403` for `libxl_disk.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already tracked** on `r44` in `work/XF44-0219/FINDINGS.md` (`X44-0219-04`) and `work/XV-023/VERIFY.md` (lines 133-135, noting the `EXP-U29-ver` Patch 0002 interaction).

- **Comparison with r44:**
  - `r44` (`tools/libs/light/libxl_disk.c:90-91, 129-130`) has the **exact same code**.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_disk.c:libxl_evenable_disk_eject -k 10` and `xenidx.py query --tree r43 "allocate struct with memset zero and deregister xswatch in error path without init" -k 10`, plus grep of every `libxl__ev_xswatch` struct field and `libxl__ev_xswatch_init()` call in `r43/tools/libs/light/`:
    - `libxl_aoutils.c:28` (`xswa->watch_ev`): calls `libxl__ev_xswatch_init()`.
    - `libxl_dom_save.c:60` (`lds->watch`): calls `libxl__ev_xswatch_init()`.
    - `libxl_colo_restore.c:184` and `libxl_dom_suspend.c:35` (`dsps->guest_watch`): call `libxl__ev_xswatch_init()`.
    - `libxl_dom_suspend.c:596` (`dmrs->watch`): calls `libxl__ev_xswatch_init()`.
    - `libxl.c:67` (`ctx->death_watch`): calls `libxl__ev_xswatch_init()`.
    - `libxl_event.c:1123` (`dc->watch`): calls `libxl__ev_xswatch_init()`.
    - `libxl_device.c:1876` (`ddomain.watch` in `libxl_device_events_handler`): does not call `libxl__ev_xswatch_init()`, but does not call `libxl__ev_xswatch_deregister()` on error before registration.
    - `libxl_evenable_disk_eject` (`libxl_disk.c:91`) is the only `libxl__ev_xswatch` owner in `r43` that clears with `memset(..., 0)` and then calls `libxl__ev_xswatch_deregister()` in its `out:` error path.

- **Optional features / modes / parameters and Qubes defaults:**
  - Toolstack calling `libxl_evenable_disk_eject()`: not called by Qubes default `virtxend` or `qubesd`.
  - XenStore read/watch failure before registration: dom0-only error condition; guest cannot directly trigger it under normal xenstored operation.

- **Ratings:**
  - `defect: high` — Guaranteed `SIGSEGV` (`strlen(NULL)` in `xs_unwatch`) and watch-slot table corruption on any error path before watch registration completes.
  - `trigger under Qubes defaults: low` — Requires both an unused API (`libxl_evenable_disk_eject`) and a dom0 XenStore/watch error prior to registration.

---

## LEAD X43-0067-05 | tools/libs/light/libxl_disk.c:1335 | libxl__device_disk_find_local_path() checks backend_domname instead of backend_domid, exposing dom0 paths and driver-domain physical-device-path

- **Path from attacker to line:**
  1. A toolstack configures a disk backed by a storage driver domain (`disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, such as `sys-usb` or a storage qube) using numeric `backend_domid` while leaving `disk->backend_domname == NULL` (e.g., direct `libxl` API caller, or a `libxl_device_disk` reconstructed via `libxl__disk_from_xenstore()`, which sets only `backend_domid`).
  2. During non-stubdom HVM domain creation, `libxl__build_device_model_args_new()` (`tools/libs/light/libxl_dm.c:1912`) calls `libxl__device_disk_find_local_path(gc, guest_domid, &disks[i], true)` and interpolates the returned `target_path` directly into QEMU's `-drive ...,file=%s,...` argument (`libxl_dm.c:1937, 1969, 1976`). Alternatively, during PV/PVH dom0 bootloader startup, `libxl_bootloader.c:478` -> `libxl__device_disk_local_initiate_attach()` (`libxl_disk.c:1427`) calls `libxl__device_disk_find_local_path(gc, INVALID_DOMID, in_disk, false)` and opens the returned path in dom0.
  3. When `disk->script != NULL` (with `guest_domid != INVALID_DOMID`) or `disk->backend == LIBXL_DISK_BACKEND_TAP`, `libxl__device_disk_find_local_path()` constructs `be_path = /local/domain/<backend_domid>/backend/...` (`libxl_disk.c:1375-1381`) — a directory owned and writable by the untrusted driver domain (`libxl_device.c:193-196, 263`) — and reads `<be_path>/physical-device-path` (`libxl_disk.c:1384`).

- **What the attacker controls and what goes wrong:**
  ```c
  // tools/libs/light/libxl_disk.c:1334-1399
  /* No local paths for driver domains */
  if (disk->backend_domname != NULL) {
      LOG(DEBUG, "Non-local backend, can't access locally.\n");
      goto out;
  }

  if (disk->format == LIBXL_DISK_FORMAT_RAW
      && disk->script == NULL) {
      path = libxl__strdup(gc, disk->pdev_path);
      LOG(DEBUG, "Directly accessing local RAW disk %s", path);
      goto out;
  }

  if (qdisk_direct && disk->backend == LIBXL_DISK_BACKEND_QDISK) {
      path = libxl__strdup(gc, disk->pdev_path);
      LOG(DEBUG, "Directly accessing local QDISK target %s", path);
      goto out;
  }

  if ((disk->script && guest_domid != INVALID_DOMID) ||
      disk->backend == LIBXL_DISK_BACKEND_TAP) {
      ...
      rc = libxl__device_from_disk(gc, guest_domid, disk, &device);
      if (rc < 0)
          goto out;

      be_path = libxl__device_backend_path(gc, &device);

      pdpath = libxl__sprintf(gc, "%s/physical-device-path", be_path);

      LOGD(DEBUG, guest_domid, "Attempting to read node %s", pdpath);
      path = libxl__xs_read(gc, XBT_NULL, pdpath);

      if (path) {
          ...
          if (disk->backend == LIBXL_DISK_BACKEND_TAP) {
              path = libxl__sprintf(gc, "nbd+unix:///?socket=%s", path);
          }
      }
      goto out;
  }
  ```
  - **Consequence 1 (`shown`):** Line `1335` checks only `disk->backend_domname != NULL` instead of `disk->backend_domid != LIBXL_TOOLSTACK_DOMID` (which every other driver-domain guard in `libxl_device.c:352, 396, 484` and `libxl_disk.c:189, 214, 676` uses). When a driver-domain disk has `backend_domid != 0` and `backend_domname == NULL`, the guard is bypassed.
  - **Consequence 2 (`shown`):** For `RAW` (no script) or `QDISK` (`qdisk_direct`), lines `1344-1359` return `disk->pdev_path` as a dom0 local path, causing dom0 QEMU (`libxl_dm.c:1912`) or a dom0 bootloader (`libxl_disk.c:1427`) to open that path on **dom0's own filesystem** (e.g., dom0's `/dev/sda`) instead of attaching the device from the driver domain.
  - **Consequence 3 (`shown`):** For `disk->script != NULL` or `LIBXL_DISK_BACKEND_TAP`, line `1384` reads `<be_path>/physical-device-path` directly from the untrusted driver domain's writable XenStore directory without path validation or comma escaping. In `libxl_dm.c:1912 -> 1937/1969/1976`, this string is formatted verbatim into QEMU `-drive ...,file=%s,...`, allowing the driver domain to expose arbitrary dom0 files or inject comma-separated QEMU `-drive` options.
  - **Consequence 4 (`shown`):** Line `1366` (`disk->backend == LIBXL_DISK_BACKEND_TAP`) omits the `guest_domid != INVALID_DOMID` guard present on line `1365`. When called from `libxl__device_disk_local_initiate_attach()` (`libxl_disk.c:1427`) with `guest_domid == INVALID_DOMID`, it builds and reads `/local/domain/<backend_domid>/backend/vbd3/4294967295/<devid>/physical-device-path`.

- **Preconditions under Qubes defaults:**
  - Requires a disk configured with `backend_domid != LIBXL_TOOLSTACK_DOMID` AND `backend_domname == NULL`, AND a call path reaching `libxl__device_disk_find_local_path()`:
    1. Either non-stubdom HVM domain creation (`libxl_dm.c:1893-1913`: stubdom HVM takes the `/dev/xvd<c>` branch at line `1893` and never calls `libxl__device_disk_find_local_path()`), OR
    2. PV/PVH dom0 bootloader (`libxl_bootloader.c:478` -> `libxl__device_disk_local_initiate_attach()`).
  - Under Qubes OS 4.3 defaults, `qubes-core-admin/templates/libvirt/xen.xml:157` emits `<backenddomain name="{{ device.domain }}" />`, which `libvirt` (`qubes-core-libvirt/0014-libxl-set-net-disk-trusted-parameter-based-on-backen.patch:40`) copies into `x_disk->backend_domname`; HVM qubes run with a Linux stubdomain (`xen.xml:196`); and PVH qubes do not run a dom0 bootloader (`pygrub`).
  - XSM is disabled under Qubes defaults.

- **Decisive observation for a lab test:**
  - Invoke `libxl__device_disk_find_local_path()` with `disk->backend_domid = <driver_domid>` (non-zero), `disk->backend_domname = NULL`, and either `RAW` (no script) or `script = "block"` with `<be_path>/physical-device-path` written by `<driver_domid>` (e.g., `"/etc/shadow,format=raw"`). Observe that `libxl__device_disk_find_local_path()` returns the dom0 path or the driver-domain-controlled XenStore string instead of `NULL`.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. `git blame` shows lines `1668-1672` (`r43:1334-1338`) unchanged since `da73cb99960` (2017-02-08) and the `TAP` branch (`r43:1365-1366, 1386-1394`) added by `d7c4d59b519` (2024-04-25).
  - `xsa-history.tsv`: lists only `XSA-403` for `libxl_disk.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **already tracked** in `work/EXP-U29-ver/SUMMARY.md` (`EXP-U29-04`) and `work/DOCS-PROOFS-09-A2/docs.patch:1049, 1066, 1092`.

- **Comparison with r44:**
  - `r44` (`tools/libs/light/libxl_disk.c:1661-1739`) has the **exact same code**.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_disk.c:libxl__device_disk_find_local_path -k 10` and `xenidx.py query --tree r43 "check backend_domname instead of backend_domid to detect driver domain local disk path" -k 10`, plus grep of every occurrence of `backend_domname` in `r43/tools/libs/light/`:
    - Checked `disk_try_backend` (`libxl_device.c:352, 396`) and `libxl__device_disk_set_backend` (`libxl_device.c:484`): all properly check `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`.
    - Checked `libxl__device_disk_setdefault` (`libxl_disk.c:189, 214`) and `libxl__disk_from_xenstore` (`libxl_disk.c:676`): all properly check `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`.
    - Checked `libxl__live_device_backend_path` (`libxl_device.c:78-95`): reads dom0-only `/libxl/.../backend`.
    - Checked `libxl__query_qemu_backend` (`libxl_dm.c:3083-3101`): takes numeric `backend_id` directly.
    - Checked all other `backend_domname` references (`libxl_nic.c:92`, `libxl_usb.c:126`, `libxl_console.c:448, 699`, `libxl_9pfs.c:41`, `libxl_vtpm.c:27`, `libxl_pvcalls.c:24`, `libxl_vdispl.c:23`, `libxl_vkb.c:26`, `libxl_virtio.c:28`, `libxl_vsnd.c:23`): all pass `backend_domname` solely to `libxl__resolve_domid()` / `libxl_domain_qualifier_to_domid()`. `libxl_disk.c:1335` is the sole instance of checking `backend_domname != NULL` as a driver-domain guard.

- **Optional features / modes / parameters and Qubes defaults:**
  - Driver domain specified via `backend_domid` with `backend_domname == NULL`: Qubes default sets `<backenddomain name="{{ device.domain }}" />` in `qubes-core-admin/templates/libvirt/xen.xml:157`, which `libvirt` (`qubes-core-libvirt/0014-...patch:40`) copies to `x_disk->backend_domname`; guest/driver domain cannot clear `backend_domname`.
  - Non-stubdom HVM (`device_model_stubdomain=false`): Qubes default runs HVM with Linux stubdomain (`qubes-core-admin/templates/libvirt/xen.xml:196`, `linux-stubdom` defaults to `True`), hitting `libxl_dm.c:1893` before `find_local_path()`; guest cannot disable stubdom.
  - Dom0 bootloader (`pygrub`, `libxl_bootloader.c:478`): not used by Qubes OS defaults (PVH boots dom0 kernel or in-guest PVGrub2); guest cannot force dom0 `pygrub`.

- **Ratings:**
  - `defect: high` — Wrong driver-domain check (`backend_domname != NULL` instead of `backend_domid != LIBXL_TOOLSTACK_DOMID`) causes dom0 local path confusion and reads an unsanitized driver-domain-controlled XenStore path into QEMU `-drive` arguments.
  - `trigger under Qubes defaults: low` — Blocked by three independent Qubes defaults: `libvirt` populates `backend_domname`, HVM uses a Linux stubdomain (skipping `libxl_dm.c:1912`), and dom0 `pygrub` is unused.
