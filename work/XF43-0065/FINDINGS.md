# Findings — X43-0065 (`tools/libs/light/libxl_device.c:1-1490`, tree `r43`)

## LEAD X43-0065-01 | tools/libs/light/libxl_device.c:87 | libxl__live_device_backend_path returns NULL on EACCES/read error and libxl__initiate_device_generic_remove uses it unchecked

- **Path from attacker to line:**
  1. Driver-domain path (`xl devd` / `xendriverdomain.service` in `sys-net`, `sys-firewall`, or `sys-usb`): guest detach or shutdown transitions `<be_path>/state` to `XenbusStateClosed` (6) and `online` to `0` -> `backend_watch_callback()` (`libxl_device.c:1781,1851-1852`) -> `remove_device()` (`libxl_device.c:1726,1758`) -> `libxl__initiate_device_generic_remove()` (`libxl_device.c:1034,1039`) -> `libxl__live_device_backend_path()` (`libxl_device.c:78,84-89`).
  2. Dom0 path (`virtxend` / `xl`): device removal (`libxl_device_*_remove`/`destroy` -> `libxl__initiate_device_generic_remove()` at `libxl_device.c:1039,1053`) -> `libxl__live_device_backend_path()` (`libxl_device.c:84-89`) -> `libxl__backendpath_parse_domid()` (`libxl_device.c:440,446`).

- **What goes wrong (quoted code):**
  ```c
  // tools/libs/light/libxl_device.c:78-95
  const char *libxl__live_device_backend_path(libxl__gc *gc, libxl__device *device)
  {
      const char *libxl_dom_path = libxl__device_libxl_path(gc, device);
      const char *be_path;
      int rc;

      rc = libxl__xs_read_checked(gc, XBT_NULL,
                                  GCSPRINTF("%s/backend", libxl_dom_path),
                                  &be_path);
      if (rc)
          /* read failure */
          return NULL;
      if (be_path)
          return be_path;

      /* fallback to constructing the path */
      return libxl__device_backend_path(gc, device);
  }
  ```
  ```c
  // tools/libs/light/libxl_device.c:1039-1056
      const char *be_path = libxl__live_device_backend_path(gc, aodev->dev);
      char *state_path = GCSPRINTF("%s/state", be_path);
      char *online_path = GCSPRINTF("%s/online", be_path);
      ...
      if (!aodev->dev->backend_domid) {
          rc = libxl__backendpath_parse_domid(gc, be_path,
                                              &aodev->dev->backend_domid);
          if (rc) goto out;
      }
  ```
  - `shown`: `/libxl/<domid>` is created dom0-only (`noperm`, `libxl_create.c:878-879,899-901`). When a driver domain (`xl devd`) calls `libxl__live_device_backend_path()`, C `xenstored` rejects the read with `EACCES` (`tools/xenstored/core.c:963-998`). Because `libxl__xs_read_checked()` (`libxl_xshelp.c:217-219`) returns `ERROR_FAIL` for every `errno != ENOENT`, `libxl__live_device_backend_path()` returns `NULL` at line 89 instead of falling back to `libxl__device_backend_path()`.
  - `shown`: `libxl__initiate_device_generic_remove()` never checks `be_path` for `NULL`. Lines 1040-1041 pass `NULL` to `%s` (C UB; glibc produces `"(null)/state"` and `"(null)/online"`). In `xl devd` (`backend_domid != 0`), line 1047 is skipped, line 1101 reads `"(null)/state"` -> `ENOENT` -> `state == NULL`, and line 1109 unconditionally jumps to `out:` (`rc = 0`) -> `device_hotplug_done()` -> `libxl__device_destroy()`, completely bypassing `device_hotplug()` (driver-domain hotplug teardown scripts).
  - `shown`: That synchronous `goto out;` -> `device_hotplug_done()` (`1451`) -> `device_complete()` -> `libxl__nested_ao_free(ao)` frees `nested_ao` before `remove_device()` (`1771-1772`) and `backend_watch_callback()` (`1855`) finish using `gc` (`&nested_ao->gc`), deterministically triggering the heap use-after-free recorded in `X44-0218-02` without any timing race.
  - `shown`: In dom0 when `aodev->dev->backend_domid == 0`, any non-`ENOENT` XenStore read failure on `/libxl/<domid>/device/.../backend` passes `be_path == NULL` into `libxl__backendpath_parse_domid()` (line 1053) -> `sscanf(NULL, ...)` (SIGSEGV).
  - `inferred`: In Qubes driver domains (`sys-net`, `sys-firewall`, `sys-usb`), skipping `device_hotplug()` on every guest detach/shutdown skips `vif-route-qubes offline` (and block/USB offline scripts), leaving stale network/firewall teardown work undone if the VM's `xen-libs` carries patch `0606`.

- **Preconditions under Qubes defaults & unknowns:**
  - Qubes driver domains run `xendriverdomain.service` (`ExecStart=/usr/sbin/xl devd`, `qubes-core-agent-linux`), and Qubes `r43` applies `0606-libxl-do-not-require-filling-backend_domid-to-remove.patch` (`0605` in `r44`).
  - Not established from this tree alone: whether Debian VM templates (`qubes-vmm-xen-guest`) also carry patch `0606` in their VM `xen-libs` package (Fedora VM packages build from `qubes-vmm-xen/xen.spec.in` which applies it).
  - Dom0 NULL dereference requires a non-`ENOENT` XenStore read failure on dom0-owned `/libxl/...`; an untrusted guest cannot induce `EACCES` for dom0.

- **Decisive lab observation:**
  - In a Qubes NetVM (`sys-net`/`sys-firewall`) running `xendriverdomain.service` with patched `xen-libs`, shut down or detach a VIF from an attached AppVM and check `xl devd` logs and hotplug script invocation: `xl devd` logs `xenstore read failed: '/libxl/<domid>/device/vif/<devid>/backend'` (`Permission denied`) followed by `backend (null) already removed, cleanup frontend only`, never runs `vif-route-qubes offline`, and under ASan/debug allocator hits UAF in `remove_device`/`backend_watch_callback`.

- **Duplicate search:**
  - Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`): commit `5a8b01a74c` (`libxl: do not require filling backend_domid to remove device`) is still unfixed at HEAD.
  - `xsa-history.tsv`: `XSA-57`, `XSA-175`, `XSA-178`, `XSA-258`; none cover this patch `0606` regression.
  - Tracker grep (`/srv/qubes-lab/tracker`): `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:36,209` (`C-05`) recorded only the dom0-local `sscanf(NULL, ...)` path and missed the deterministic driver-domain `EACCES` -> `"(null)/state"` -> hotplug-skip and `X44-0218-02` UAF trigger (`work/XF44-0218/FINDINGS.md`).

- **Comparison with `r44`:**
  - Identical code in `r44` (`tools/libs/light/libxl_device.c:78-95,1039-1056`, Qubes patch `0605`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_device.c:libxl__live_device_backend_path -k 10`: checked `libxl__device_backend_path`, `libxl__domain_device_backend_path`, `libxl__device_frontend_path`, `libxl__device_libxl_path`, `libxl__domain_device_frontend_path`, `libxl_pci.c:libxl__device_pci_get_path`, `libxl__parse_backend_path`, `libxl__domain_device_libxl_path`, `libxl_disk.c:libxl__device_disk_get_path`. None of the others return `NULL` on `/libxl` `EACCES` from a driver-domain `xl devd` path.
  - `xenidx.py similar r43:tools/libs/light/libxl_device.c:libxl__initiate_device_generic_remove -k 10`: checked `remove_device`, `libxl__device_destroy`, `device_backend_callback`, `libxl_pci.c:libxl__device_pci_remove_xenstore`, `libxl__devices_destroy`, `device_hotplug_done`. Only `libxl__initiate_device_generic_remove` calls `libxl__live_device_backend_path`.

- **Optional features/config & Qubes defaults:**
  - `xendriverdomain.service` (`xl devd`): enabled by default in Qubes templates via `75-qubes-vm.preset` (`qubes-core-agent-linux/debian/changelog:3209`, `xendriverdomain.service`); guest cannot change dom0's `/libxl` ACLs.
  - VM `xen-libs` containing patch `0606`: default in Fedora builds (`qubes-vmm-xen/xen.spec.in`); Debian VM build status `unknown`.

- **Ratings:**
  - `defect: high` — breaks `libxl__initiate_device_generic_remove()` on every driver-domain removal (returning `NULL` on `EACCES`, skipping hotplug teardown, triggering UAF in `remove_device`) and dereferences `NULL` in dom0 on read errors.
  - `trigger under Qubes defaults: medium` — deterministically triggered in driver domains (`sys-net`/`sys-firewall`/`sys-usb`) on normal guest shutdown/detach when VM `xen-libs` carries patch `0606`, though confined to the driver domain (`xl devd`) rather than escalating directly to dom0; dom0 crash path requires a `/libxl` read failure.

---

## LEAD X43-0065-02 | tools/libs/light/libxl_device.c:1055 | libxl__initiate_device_generic_remove disposes uninitialized libxl_dominfo on backend_domid parse failure

- **Path from attacker to line:**
  1. Dom0 device removal (`libxl_device_*_remove`/`destroy` with `backend_domid == 0`) -> `libxl__initiate_device_generic_remove()` (`libxl_device.c:1034,1043,1047-1058,1148-1150`) -> `libxl_dominfo_dispose(&info)`.

- **What goes wrong (quoted code):**
  ```c
  // tools/libs/light/libxl_device.c:1043-1058,1148-1152
      libxl_dominfo info;
      uint32_t my_domid, domid = aodev->dev->domid;
      int rc = 0;

      if (!aodev->dev->backend_domid) {
          rc = libxl__backendpath_parse_domid(gc, be_path,
                                              &aodev->dev->backend_domid);
          if (rc) goto out;
      }

      libxl_dominfo_init(&info);
  ...
  out:
      aodev->rc = rc;
      libxl_dominfo_dispose(&info);
      libxl__xs_transaction_abort(gc, &t);
      device_hotplug_done(egc, aodev);
  ```
  - `shown`: `libxl_dominfo` contains `("ssid_label", string)` (`tools/libs/light/libxl_types.idl:370`), so `libxl_dominfo_dispose(&info)` calls `free(info->ssid_label)`. Because `if (rc) goto out;` at line 1055 executes before `libxl_dominfo_init(&info);` at line 1058, any failure in `libxl__backendpath_parse_domid()` (for example a malformed `/libxl/.../backend` value or a fallback `"(null)/backend/..."` string if `libxl__xs_get_dompath()` returned `NULL`) passes an uninitialized stack pointer to `free()`, corrupting heap state or crashing `virtxend`/`xl`.

- **Preconditions under Qubes defaults & unknowns:**
  - Requires `aodev->dev->backend_domid == 0` in dom0 and `libxl__backendpath_parse_domid()` returning `ERROR_FAIL` on `be_path`.
  - No untrusted guest, stubdom, or driver domain can write `/libxl/<domid>/device/<kind>/<devid>/backend`, so this is a dom0-only error-path memory-corruption bug (clear bug in Qubes patch `0606`, not guest-triggerable under normal XenStore operation).

- **Decisive lab observation:**
  - Trigger `libxl__initiate_device_generic_remove()` with `backend_domid == 0` against a `/libxl/<domid>/device/<kind>/<devid>/backend` entry that fails `libxl__backendpath_parse_domid()` (or with `xs_get_domain_path` failing on fallback) under ASan/MSan: `libxl_dominfo_dispose(&info)` at line 1150 accesses and frees uninitialized `info.ssid_label`.

- **Duplicate search:**
  - Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`): introduced by `5a8b01a74c`, still unfixed at HEAD.
  - `xsa-history.tsv`: not covered.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits for uninitialized `libxl_dominfo_dispose` in `libxl__initiate_device_generic_remove`.

- **Comparison with `r44`:**
  - Identical code in `r44` (`tools/libs/light/libxl_device.c:1043-1058,1150`, Qubes patch `0605`).

- **Variants (`xenidx.py`):**
  - `xenidx.py query --tree r43 "libxl_dominfo_dispose called on error path before libxl_dominfo_init or unchecked NULL xenstore path" -k 10` plus `grep -rn libxl_dominfo_init tools/libs/light/`: checked all `libxl_dominfo_init`/`libxl_dominfo_dispose` pairs (`libxl_dom.c:1240,1253`, `libxl_mem.c:114,147-148`, `libxl_utils.c:1183`). All other sites initialize `info` before the first `goto out;`; only `libxl_device.c:1055` jumps before `libxl_dominfo_init(&info)`.

- **Optional features/config & Qubes defaults:**
  - Active by default in Qubes `r43` (patch `0606`) and `r44` (patch `0605`); guest cannot control `/libxl` contents.

- **Ratings:**
  - `defect: high` — guaranteed `free()` on an uninitialized stack pointer on the line 1055 error path.
  - `trigger under Qubes defaults: low` — dom0-only error path on `/libxl/.../backend` parse failure or `dom_path` failure; not triggerable by an untrusted guest.

---

## LEAD X43-0065-03 | tools/libs/light/libxl_device.c:1184 | device_qemu_timeout passes XBT_NULL instead of transaction t for state read and write

- **Path from attacker to line:**
  1. Dom0 removes a `QEMU_BACKEND` device (`QDISK`, `VFB`, `VKBD`, `QUSB`, or `9PFS`, `libxl_internal.h:752-757`) from a paused, dying, or shutdown domain -> `libxl__devices_destroy()` (`libxl_device.c:951`) or `libxl_device_*_remove()` -> `libxl__initiate_device_generic_remove()` (`libxl_device.c:1072-1086`, registers `LIBXL_QEMU_BODGE_TIMEOUT` = 2 s timer) -> `device_qemu_timeout()` (`libxl_device.c:1156,1171-1197`).

- **What goes wrong (quoted code):**
  ```c
  // tools/libs/light/libxl_device.c:1171-1197
      for (;;) {
          rc = libxl__xs_transaction_start(gc, &t);
          if (rc) {
              LOGD(ERROR, aodev->dev->domid, "unable to start transaction");
              goto out;
          }

          /*
           * Check that the state path exists and is actually different than
           * 6 before unconditionally setting it. If Qemu runs on a driver
           * domain it is possible that the driver domain has already cleaned
           * the backend path if the device has reached state 6.
           */
          rc = libxl__xs_read_checked(gc, XBT_NULL, state_path, &xs_state);
          if (rc) goto out;

          if (xs_state && atoi(xs_state) != XenbusStateClosed) {
              rc = libxl__xs_write_checked(gc, XBT_NULL, state_path, GCSPRINTF("%d", XenbusStateClosed));
              if (rc) goto out;
          }

          rc = libxl__xs_transaction_commit(gc, &t);
          if (!rc) break;
          if (rc < 0) goto out;
      }

      device_hotplug(egc, aodev);
  ```
  - `shown`: Lines 1172 and 1192 start and commit XenStore transaction `t`, but lines 1184 and 1188 pass `XBT_NULL` instead of `t`. The transaction accesses zero nodes and always commits without detecting concurrent changes to `<be_path>/state`.
  - `shown`: When `backend_domid != 0` (a driver domain or stubdom running QEMU owns `<be_path>`), if that domain removes `<be_path>` after line 1184 reads a non-`6` state and before line 1188 executes, `xs_write(XBT_NULL, state_path, "6")` recreates `<be_path>` and `<be_path>/state` inheriting the parent directory's permissions (dom0-owned, backend read-only). Line 1197 then calls `device_hotplug()` (`1265-1287`), which registers `device_destroy_be_watch_cb()` waiting `LIBXL_DESTROY_TIMEOUT` (10 s) for the backend domain to delete `<be_path>` — which it can no longer delete — causing `ERROR_TIMEDOUT` (and on non-`FORCE_ON` removal, skipping `libxl__device_destroy()` at line 1445 and leaving the recreated node behind).

- **Preconditions under Qubes defaults & unknowns:**
  - Requires a paused, dying, or shutdown domain with a `QEMU_BACKEND` device (`QDISK`, `VFB`, `VKBD`, `QUSB`, or `9PFS`) whose `backend_domid != 0` (driver domain or stubdom), plus the backend domain removing `<be_path>` between lines 1184 and 1188.
  - Under Qubes OS defaults (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_dm.c:2118,2124`), AppVM disks use `phy`/`vbd`, stubdom `vfb`/`vkb` have `backend_domid == 0`, and USB passthrough uses `vusb` (PVUSB) or PCI passthrough; a `qdisk`/`qusb`/`9pfs` device served from a driver domain is non-default.

- **Decisive lab observation:**
  - Attach a `qdisk` (or other `QEMU_BACKEND`) device served from a non-dom0 driver domain to a paused/shutdown guest, delete `<be_path>` in the driver domain between the `xs_read` and `xs_write` of `device_qemu_timeout()`, and observe: `<be_path>/state = "6"` is recreated with dom0-only write permissions (`n0,r<be>`), transaction `t` does not return `EAGAIN`, and `device_destroy_be_watch_cb` times out after 10 s.

- **Duplicate search:**
  - Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`): introduced by commit `f39b1af257e3` (2013) and still passes `XBT_NULL` at HEAD.
  - `xsa-history.tsv`: not covered.
  - Tracker grep (`/srv/qubes-lab/tracker`): `XV-022/VARIANTS.md` checked `device_qemu_timeout` only for timer cleanup; zero coverage of the `XBT_NULL`-in-transaction bug.

- **Comparison with `r44`:**
  - Identical code in `r44` (`tools/libs/light/libxl_device.c:1171-1195`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:tools/libs/light/libxl_device.c:device_qemu_timeout -k 10`: checked `libxl__wait_device_connection`, `libxl_pci.c:pci_remove_timeout`, `pci_add_timeout`, `libxl_dom_suspend.c:suspend_common_wait_guest_timeout`, `dm_resume_timeout`, `libxl_domain.c:set_vcpuonline_timeout`, `libxl_dm.c:devise_model_postconfig_timeout`. None use a XenStore transaction loop.
  - `xenidx.py query --tree r43 "xenstore transaction started and committed while read or write uses XBT_NULL" -k 10` plus `grep` of every `libxl__xs_transaction_commit` block in `tools/libs/light/`: `device_qemu_timeout` (lines 1184, 1188) is the sole instance passing `XBT_NULL` inside a transaction loop.

- **Optional features/config & Qubes defaults:**
  - `QEMU_BACKEND` devices (`QDISK`, `QUSB`, `9PFS`) with `backend_domid != 0`: not enabled by default in Qubes (`templates/libvirt/xen.xml` uses `phy`/`vbd` disks and `backend_domid == 0` for stubdom `vfb`/`vkb`); guests cannot configure `backend_kind` or `backend_domid`.

- **Ratings:**
  - `defect: medium` — defeats the XenStore transaction added by `f39b1af257e3` and creates a TOCTOU race recreating `<be_path>/state`, with impact limited to a 10 s detach timeout / stale node (no memory corruption).
  - `trigger under Qubes defaults: low` — requires a non-default non-dom0 `QEMU_BACKEND` device plus winning a narrow race window.
