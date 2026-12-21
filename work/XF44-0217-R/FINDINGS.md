# Findings — XF44-0217-R (`X44-0217`: `tools/libs/light/libxl_device.c:1-1497`, tree `r44`)

## LEAD X44-0217R-01 | tools/libs/light/libxl_device.c:78 | Qubes patch 605 reads dom0-only `/libxl` in `libxl__live_device_backend_path()`, returning `NULL` on `EACCES` in driver domains (`xl devd`) and failing or crashing unchecked in `libxl__initiate_device_generic_remove()`

- **Path from attacker to the line:**
  1. Driver-domain path (Qubes default in `sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`): `xendriverdomain.service` runs `/usr/sbin/xl devd` (`qubes-core-agent-linux/vm-systemd/xendriverdomain.service:7`) -> `libxl_device_events_handler()` (`tools/libs/light/libxl_device.c:1851`) watches `/local/domain/<driver_domid>/backend` -> `backend_watch_callback()` (`libxl_device.c:1762`) observes `state == XenbusStateClosed && online == 0` (`libxl_device.c:1832`) when a guest device is detached or a guest domain shuts down -> `remove_device()` (`libxl_device.c:1707, 1739`) -> `libxl__initiate_device_generic_remove()` (`libxl_device.c:1034, 1039`) -> `libxl__live_device_backend_path()` (`libxl_device.c:78-95`).
  2. Dom0 path (`backend_domid == 0`): `libxl_device_<type>_remove()` / `libxl_device_<type>_destroy()` (`libxl_internal.h:3746-3765`) or `libxl__devices_destroy()` (`libxl_device.c:951`) -> `libxl__initiate_device_generic_remove()` (`libxl_device.c:1039, 1053`) -> `libxl__live_device_backend_path()` (`libxl_device.c:78-95`) -> `libxl__backendpath_parse_domid()` (`libxl_device.c:440-453`).

- **What goes wrong (code quoted):**
  `libxl__live_device_backend_path()` (added by Qubes patch `0605-libxl-do-not-require-filling-backend_domid-to-remove.patch`, `QubesOS/xen` commit `5a8b01a74c`) reads `/libxl/<domid>/device/<kind>/<devid>/backend` using `libxl__xs_read_checked()` and only falls back to `libxl__device_backend_path()` when the read returns `ENOENT` (`rc == 0 && be_path == NULL`); on any other error it returns `NULL`:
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
  `/libxl/<domid>` and `/libxl/<domid>/device` are created with `noperm = { .id = 0, .perms = XS_PERM_NONE }` (`tools/libs/light/libxl_create.c:856-857, 877-879`), so only dom0 can read them. `libxl__xs_read_checked()` (`tools/libs/light/libxl_xshelp.c:213-223`) returns `ERROR_FAIL` whenever `errno != ENOENT` (including `EACCES` in every non-dom0 driver domain). `libxl__initiate_device_generic_remove()` never checks `if (!be_path)`:
  ```c
  // tools/libs/light/libxl_device.c:1039-1056
      const char *be_path = libxl__live_device_backend_path(gc, aodev->dev);
      char *state_path = GCSPRINTF("%s/state", be_path);
      char *online_path = GCSPRINTF("%s/online", be_path);
      const char *state;
      libxl_dominfo info;
      uint32_t my_domid, domid = aodev->dev->domid;
      int rc = 0;

      if (!aodev->dev->backend_domid) {
          rc = libxl__backendpath_parse_domid(gc, be_path,
                                              &aodev->dev->backend_domid);
          if (rc) goto out;
      }
  ```
  Consequences of this single defect:
  1. `shown` — **Driver-domain synchronous failure, bypassed hotplug/backend cleanup, and heap use-after-free of `nested_ao->gc` in `xl devd`**: Inside any Qubes driver domain (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`), `remove_device()` (`1739`) passes a non-zero `aodev->dev->backend_domid` (and `dev->kind == LIBXL__DEVICE_KIND_NONE`, left unset by `libxl__parse_backend_path()` at `1801`). The read of `/libxl/<domid>/device/.../backend` fails with `EACCES` in C `xenstored`, so `libxl__live_device_backend_path()` returns `NULL`. Lines `1040-1041` format `state_path = "(null)/state"` and `online_path = "(null)/online"`. Skipping lines `1047-1056`, line `1101` calls `libxl__xs_read_checked(gc, t, "(null)/state", &state)`, which `xenstored` rejects with `EINVAL` because `valid_chars()` (`tools/xenstored/core.c:1199-1206, 1253`) forbids `'('` and `')'`. Line `1104` jumps synchronously to `out:` (`1148-1153`), setting `aodev->rc = ERROR_FAIL` and calling `device_hotplug_done(egc, aodev)` (`1436-1453`). Because `aodev->rc != 0` and `aodev->force.flag == LIBXL__FORCE_OFF`, `device_hotplug_done()` skips `libxl__device_destroy()` (`1444-1449`) and immediately invokes `aodev->callback` = `device_complete()` (`1544-1554`), which calls `libxl__nested_ao_free(aodev->ao)` (`1553`) before `remove_device()` returns. When `remove_device()` resumes at `1752-1753`, `libxl__device_backend_path(gc, dev)` dereferences the freed `nested_ao->gc` (heap UAF), and `backend_watch_callback()` at `1836` passes the same freed `gc` to `check_and_maybe_remove_guest(gc, ddomain, dguest)`. Furthermore, driver-domain remove hotplug scripts and `libxl__device_destroy()` never execute for any removed device.
  2. `shown` — **Dom0 / `backend_domid == 0` NULL pointer dereference (`SIGSEGV`)**: Whenever `aodev->dev->backend_domid == 0` and `libxl__live_device_backend_path()` returns `NULL` on a non-`ENOENT` XenStore read error, line `1053` passes `NULL` directly to `libxl__backendpath_parse_domid(gc, be_path, ...)` (`440-453`), which calls `sscanf(NULL, "/local/domain/%u%c", ...)` at line `446`, crashing `virtxend`/`xl` with `SIGSEGV`.
  3. `inferred` — **Guest-triggered `xl devd` memory corruption / crash in Qubes driver domains**: An unprivileged AppVM attached to `sys-net`, `sys-firewall`, `sys-whonix`, or `sys-usb` triggers `remove_device()` on every guest shutdown/reboot or device disconnect when `online == 0` and `state == 6`, deterministically hitting the `nested_ao->gc` heap UAF in `xl devd` on every teardown cycle.

- **Preconditions under Qubes defaults (and unknowns):**
  - Driver-domain path: default Qubes configuration. `xendriverdomain.service` (`/usr/sbin/xl devd`) is enabled in all Qubes Linux VMs (`qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112`), including `sys-net`, `sys-firewall`, `sys-whonix`, and `sys-usb`; XSM is off; `/libxl/<domid>` is dom0-only (`noperm`). Any guest device teardown where dom0 sets `online=0` and the backend reaches `state=6` triggers it. Whether an unprivileged AppVM can trigger `online == 0 && state == 6` on its own without dom0 initiating detach/shutdown is `no` (dom0 owns `online` via `backend_perms`, and `backend_watch_callback:1832` requires `online == 0`), so the AppVM reaches it on shutdown/reboot or when dom0 detaches a device.
  - Dom0 NULL-deref path: requires a non-`ENOENT` XenStore error when dom0 reads `/libxl/<domid>/device/<kind>/<devid>/backend` with `backend_domid == 0`. Not directly triggerable by an unprivileged guest because dom0 owns `/libxl` and bypasses XenStore ACLs.

- **Decisive observation for a lab test:**
  Inside a running Qubes driver domain (`sys-net` or `sys-firewall`) with `xl devd` running under ASan or `libxl` debug logging, shut down or detach a VIF from an attached AppVM and observe: (1) `xenstore read failed: '/libxl/<domid>/device/none/<devid>/backend'` (`EACCES`), (2) `unable to read device state from path (null)/state` (`EINVAL`), (3) `device <be_path> remove failed` logged synchronously before `Removed device ... from the list of active devices`, and (4) an ASan heap-use-after-free report in `remove_device()` (`libxl_device.c:1753`) / `backend_watch_callback()` (`libxl_device.c:1836`) accessing the `nested_ao->gc` freed in `device_complete()` (`libxl_device.c:1553`).

- **Duplicate search:**
  - Newest `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes`): identical unfixed code (`5a8b01a74c`, `"libxl: do not require filling backend_domid to remove device"`, unchanged).
  - `xsa-history.tsv`: `XSA-178` (`deffd3cc8add`) introduced the dom0-private `/libxl` copy that Qubes patch `0605` later read unconditionally in `libxl__live_device_backend_path()`.
  - Tracker (`/srv/qubes-lab/tracker`): already tracked as `C-05` in `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:36,209` (dom0 NULL deref angle) and `V-023-01` in `work/XV-023/VARIANTS.md:8` / `work/XV-023/VERIFY.md:83` (driver-domain `EACCES` -> `"(null)/state"` -> synchronous `nested_ao` UAF angle).

- **Other tree (`r43`):**
  Present verbatim at identical lines `tools/libs/light/libxl_device.c:78-95` and `1039-1056` via Qubes patch `0606-libxl-do-not-require-filling-backend_domid-to-remove.patch`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:tools/libs/light/libxl_device.c:libxl__live_device_backend_path -k 10`:
    - `libxl__device_backend_path` (`libxl_device.c:49`), `libxl__domain_device_backend_path` (`58`), `libxl__device_frontend_path` (`21`), `libxl__device_libxl_path` (`69`), `libxl__domain_device_frontend_path` (`40`), `libxl__domain_device_libxl_path` (`97`): pure path formatters, do not read `/libxl`.
    - `libxl__device_pci_get_path` (`libxl_pci.c:2411`): constructs dom0 PCI backend path directly, no `/libxl` read.
    - `libxl__device_disk_get_path` (`libxl_disk.c:724`): reads `/libxl` with `libxl__xs_read_checked` and returns `rc` (error code, not unchecked `NULL`); called only in dom0 disk listing.
  - Ran `xenidx.py similar r44:tools/libs/light/libxl_device.c:libxl__initiate_device_generic_remove -k 10`:
    - `remove_device` (`libxl_device.c:1707`): directly triggers this defect via line `1739` and suffers the downstream `nested_ao->gc` UAF at `1753`.
    - `libxl__device_destroy` (`libxl_device.c:833`): guards `/libxl` cleanup with `if (domid == LIBXL_TOOLSTACK_DOMID)` (`855`), so it does not fail on `/libxl` in driver domains.
    - `libxl__devices_destroy` (`libxl_device.c:893`), `libxl__device_pci_remove_xenstore` (`libxl_pci.c:230`), `libxl__device_pci_remove_common` (`libxl_pci.c:2221`): dom0-only paths.
  - Ran `xenidx.py query --tree r44 "libxl xenstore read checked returns NULL without caller NULL check or EACCES fallback" -k 10`:
    - Checked `libxl__disk_from_xenstore` (`libxl_disk.c:545-570`), `libxl__device_channel_from_xenstore` (`libxl_console.c:496`), `pci_info_xs_read` (`libxl_pci.c:421`): all check `rc` and `!backend_path` before calling `libxl__backendpath_parse_domid` and run only in dom0. `libxl__live_device_backend_path` has only one caller (`libxl_device.c:1039`).

- **Optional features / Qubes defaults:**
  - `xendriverdomain.service` (`/usr/sbin/xl devd`): enabled by default in Qubes Linux templates via `qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112` (`enable xendriverdomain.service`) and `qubes-core-agent-linux/vm-systemd/xendriverdomain.service:7`. Guest cannot enable/disable it in the driver domain.
  - Qubes patch `0605` (`r44`) / `0606` (`r43`): applied unconditionally in `qubes-vmm-xen` `xen.spec.in`. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional dom0-only `/libxl` read without `EACCES` fallback or caller `NULL` check causes deterministic synchronous failure, bypassed teardown cleanup, and heap UAF in `xl devd` on every driver-domain device removal, plus a `SIGSEGV` in `sscanf(NULL, ...)` on dom0 read error.
  - `trigger under Qubes defaults: high` — Triggered on every normal VIF/VBD/VUSB teardown in Qubes default driver domains (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`) running `xendriverdomain.service`; dom0 `NULL`-deref sub-path is `low`.

---

## LEAD X44-0217R-02 | tools/libs/light/libxl_device.c:1055 | `libxl__initiate_device_generic_remove()` jumps to `out:` and calls `libxl_dominfo_dispose(&info)` on an uninitialized stack `libxl_dominfo` before `libxl_dominfo_init(&info)` runs

- **Path from attacker to the line:**
  Dom0 device removal (`libxl_device_<type>_remove()` / `libxl_device_<type>_destroy()` via `LIBXL_DEFINE_DEVICE_REMOVE_EXT` at `libxl_internal.h:3746-3765`, or `libxl__device_disk_local_initiate_detach()` at `libxl_disk.c:1857`, or `cdrom_insert_stubdom_ejected()` at `libxl_disk.c:1202`) with `aodev->dev->backend_domid == 0` -> `libxl__initiate_device_generic_remove()` (`libxl_device.c:1034, 1043, 1047-1058, 1148-1150`) -> `libxl_dominfo_dispose(&info)` (`_libxl_types.c`, generated from `libxl_types.idl:367-392`).

- **What goes wrong (code quoted):**
  Qubes patch `0605-libxl-do-not-require-filling-backend_domid-to-remove.patch` (`5a8b01a74c`) inserted lines `1047-1056` (`if (rc) goto out;`) before `libxl_dominfo_init(&info)` at line `1058`:
  ```c
  // tools/libs/light/libxl_device.c:1043-1058, 1148-1153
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
      return;
  ```
  `libxl_dominfo` defines `("ssid_label", string)` (`tools/libs/light/libxl_types.idl:371`), so `libxl_dominfo_dispose(&info)` calls `free(info.ssid_label)`.
  - `shown` — **Uninitialized pointer passed to `free()`**: Whenever `aodev->dev->backend_domid == 0` and `be_path` is non-`NULL` yet fails `libxl__backendpath_parse_domid()` (for example, an empty or malformed `/libxl/<domid>/device/<kind>/<devid>/backend` node, or the `libxl__device_backend_path()` fallback at line `94` formatting `"(null)/backend/..."` after `libxl__xs_get_dompath()` returns `NULL`), line `1055` jumps to `out:` with `info` completely uninitialized on the stack, causing `libxl_dominfo_dispose(&info)` at line `1150` to pass an uninitialized stack value (`info.ssid_label`) to `free()`, corrupting the heap or aborting `virtxend`/`xl`.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires dom0 to invoke `libxl__initiate_device_generic_remove()` with `aodev->dev->backend_domid == 0` and receive a non-`NULL` `be_path` that fails `sscanf(be_path, "/local/domain/%u%c", ...)`.
  - Because `/libxl/<domid>` is created with `noperm` (`{0, XS_PERM_NONE}`, `libxl_create.c:877-879`), an unprivileged guest, stubdom, or driver domain cannot write malformed content into `/libxl/<domid>/device/<kind>/<devid>/backend`. Reachable only on dom0-side XenStore corruption or `xs_get_domain_path()` failure during fallback.

- **Decisive observation for a lab test:**
  Under ASan/MSan in a dom0 unit harness, call `libxl__initiate_device_generic_remove()` with `aodev->dev->backend_domid = 0` when `/libxl/<domid>/device/<kind>/<devid>/backend` contains an empty string `""` (or when `xs_get_domain_path` returns `NULL` on `ENOENT` fallback); observe `libxl__backendpath_parse_domid()` returning `ERROR_FAIL`, jumping to `out:` at line `1055`, and ASan/MSan reporting `free()` of an uninitialized stack pointer inside `libxl_dominfo_dispose(&info)` at line `1150`.

- **Duplicate search:**
  - Newest `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes`): identical unfixed code (`5a8b01a74c`).
  - `xsa-history.tsv`: none (introduced by Qubes downstream patch `0605` / `0606`).
  - Tracker (`/srv/qubes-lab/tracker`): already noted in `work/XV-023/VARIANTS.md:33` and tracked as `X43-0065-02` in `work/XF43-0065/FINDINGS.md:82`.

- **Other tree (`r43`):**
  Present verbatim at identical lines `tools/libs/light/libxl_device.c:1043, 1053-1058, 1150` (via Qubes patch `0606`).

- **Variants (`xenidx.py` and full-directory scan):**
  - Ran `xenidx.py similar r44:tools/libs/light/libxl_device.c:libxl__initiate_device_generic_remove -k 10` and `xenidx.py query --tree r44 "libxl goto out before init calls dispose on uninitialized struct" -k 10`, plus scanned every `libxl_dominfo_init` / `libxl_dominfo_dispose` site across `tools/libs/light/*.c`:
    - `libxl_dom.c:1262/1275`, `libxl_domain.c:38/160`, `libxl_domain.c:1912/2165`, `libxl_domain.c:2506/2510/2514`, `libxl_mem.c:114/147/176`, `libxl_mem.c:333/338`, `libxl_mem.c:616/622/649`: all call `libxl_dominfo_init()` before any `goto out` reaching `libxl_dominfo_dispose()`. No other `libxl_dominfo` variant found in `tools/libs/light/`.

- **Optional features / Qubes defaults:**
  - Qubes patch `0605` (`r44`) / `0606` (`r43`): applied by default in `qubes-vmm-xen`. Guest cannot control it.

- **Ratings:**
  - `defect: high` — Unambiguous use of uninitialized stack memory in `free(info.ssid_label)` on a reachable error path.
  - `trigger under Qubes defaults: low` — Dom0-only error path; `/libxl` is owned exclusively by dom0, so no guest, stubdom, or driver domain can directly supply the malformed `be_path`.

---

## LEAD X44-0217R-03 | tools/libs/light/libxl_device.c:1090 | Unbounded synchronous `EAGAIN` XenStore transaction retry loops in `libxl__initiate_device_generic_remove()` and `libxl__device_destroy()` over driver-domain, stubdom, and guest-writable paths under `CTX_LOCK`

- **Path from attacker to the line:**
  1. `libxl__initiate_device_generic_remove()` (`libxl_device.c:1034, 1090-1133`): reached in dom0 on every device detach (`libxl_device_<type>_remove`/`destroy` -> `libxl_internal.h:3765`, `libxl_usb.c:662`, `libxl_disk.c:1202, 1857`) and domain destruction (`libxl__destroy_domid` -> `dm_destroy_cb` -> `libxl__devices_destroy:951`).
  2. `libxl__device_destroy()` (`libxl_device.c:833, 851-881`): reached in dom0 at the end of every device removal (`device_hotplug_done:1446`), console/vuart teardown (`libxl__devices_destroy:941`), and PCI removal (`libxl__device_pci_remove_xenstore:349`).
  3. Attacker control: a compromised driver domain (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`) or HVM stub domain owns `<be_path>` (`/local/domain/<backend_domid>/backend/<kind>/<domid>/<devid>`, via `backend_perms` at `libxl_device.c:193-196, 263`) and remains running during both live device detach and guest domain destruction; an unpaused guest owns `<fe_path>` (`/local/domain/<domid>/device/<kind>/<devid>`, via `frontend_perms` at `libxl_device.c:188-191, 238`) during live device detach/destroy.

- **What goes wrong (code quoted):**
  Both functions execute an unbounded synchronous `for (;;)` XenStore transaction loop while holding the libxl context lock (`CTX_LOCK`), touching nodes owned and writable by untrusted domains:
  ```c
  // tools/libs/light/libxl_device.c:1090-1133 (libxl__initiate_device_generic_remove)
      for (;;) {
          rc = libxl__xs_transaction_start(gc, &t);
          if (rc) {
              LOGD(ERROR, domid, "unable to start transaction");
              goto out;
          }

          if (aodev->force.flag == LIBXL__FORCE_ON)
              libxl__xs_path_cleanup(gc, t,
                                     libxl__device_frontend_path(gc, aodev->dev));

          rc = libxl__xs_read_checked(gc, t, state_path, &state);
          ...
          rc = libxl__xs_write_checked(gc, t, online_path, "0");
          ...
          if (state && atoi(state) != XenbusStateClosed) {
              rc = libxl__xs_write_checked(gc, t, state_path, GCSPRINTF("%d", XenbusStateClosing));
              ...
          }

          rc = libxl__xs_transaction_commit(gc, &t);
          if (!rc) break;
          if (rc < 0) goto out;
      }
  ```
  ```c
  // tools/libs/light/libxl_device.c:851-881 (libxl__device_destroy)
      for (;;) {
          rc = libxl__xs_transaction_start(gc, &t);
          if (rc) goto out;

          if (domid == LIBXL_TOOLSTACK_DOMID) {
              if (!libxl_only)
                  libxl__xs_path_cleanup(gc, t, fe_path);
              libxl__xs_path_cleanup(gc, t, libxl_path);
          }
          if (dev->backend_domid == domid && !libxl_only) {
              libxl__xs_path_cleanup(gc, t, be_path);
          } else if (domid == LIBXL_TOOLSTACK_DOMID && !libxl_only) {
              libxl__xs_path_cleanup(gc, t, be_path);
          }

          rc = libxl__xs_transaction_commit(gc, &t);
          if (!rc) break;
          if (rc < 0) goto out;
      }
  ```
  In `xenstored` (`tools/xenstored/transaction.c:367-376`), any write by the owning driver domain (to `<be_path>/state`, `<be_path>/online`, or children under `<be_path>`) or by an unpaused guest (under `<fe_path>`) between `xs_transaction_start` and `xs_transaction_end` increments `hdr->generation`, causing `finalize_transaction()` to return `EAGAIN` (`libxl__xs_transaction_commit()` returns `+1`, `libxl_xshelp.c:265-266`).
  Consequences:
  1. `shown` — **Synchronous dom0 toolstack stall under `CTX_LOCK`**: Neither loop has a retry bound, backoff, or timeout. Even when `aodev->force.flag == LIBXL__FORCE_ON`, continuous conflicting writes by a compromised driver domain or stubdom (or unpaused guest during live detach) keep returning `+1` (`EAGAIN`), stalling the dom0 `libxl`/`virtxend` thread inside `for (;;)` while holding `CTX_LOCK`.
  2. `shown` — **Monotonic `ao->gc` memory growth per retry**: `gc` is `ao->gc` (`STATE_AO_GC(aodev->ao)` in `libxl__initiate_device_generic_remove`, and caller's `ao->gc` / `egc->gc` in `libxl__device_destroy`). Every `EAGAIN` iteration appends fresh heap allocations (`libxl__device_frontend_path`, `libxl__xs_path_cleanup`'s `libxl__strdup`/`libxl__xs_read`/`libxl__xs_directory`, `libxl__xs_read_checked`'s `xs_read` buffer, `GCSPRINTF`) to `gc` without freeing them until the `ao`/`egc` finishes.
  3. `inferred` — **Dom0 `virtxend` hang / OOM DoS**: Sustaining `EAGAIN` conflicts across repeated retries blocks concurrent libvirt/libxl management operations in dom0 and grows `virtxend` RSS monotonically, subject to `xenstored` write rate-limiting (WRL) in dom0.

- **Preconditions under Qubes defaults (and unknowns):**
  - Driver domains (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`) and HVM Linux stubdoms are enabled by default in Qubes OS and own `<be_path>` for attached VIF/VBD/VUSB/VFB/VKBD/QDISK devices.
  - Unpaused guests own `<fe_path>` during live device detach/destroy (during full domain destroy, `libxl__destroy_domid` pauses the guest first, leaving only driver domains and stubdoms active).
  - **Unknown:** Exact sustained conflict rate achievable in dom0 under Qubes's default C `xenstored` WRL throttling parameters (whether WRL limits this to a multi-second delay or allows indefinite starvation/OOM must be measured on a live Qubes dom0).

- **Decisive observation for a lab test:**
  While a driver domain (or unpaused guest during live detach) continuously writes to `<be_path>/state` (or `<fe_path>/state`) in a tight loop, trigger `xl block-detach` / `xl network-detach` / `qvm-shutdown` from dom0 and measure: (1) number of `EAGAIN` retries in `libxl__initiate_device_generic_remove()` / `libxl__device_destroy()`, (2) wall-clock stall duration of the dom0 `libxl`/`virtxend` thread under `CTX_LOCK`, and (3) RSS growth of `virtxend`/`xl` during the stall under default `xenstored` WRL settings.

- **Duplicate search:**
  - Newest `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes`): identical unfixed code (`58f02be6b19` / `2dc6e6ef994` / `c992efd06a4`).
  - `xsa-history.tsv`: none for `EAGAIN` retry loops in `libxl_device.c`.
  - Tracker (`/srv/qubes-lab/tracker`): same bug class previously filed for `libxl_dom_suspend.c:335` (`X44-0226-03` / `X43-0072-04`) and `libxl_domain.c:792` (`XF44-0227`), and noted in `work/XF43-0065/LEDGER.tsv:32` (`libxl__device_destroy` reason line); not previously filed as a `FINDINGS.md` lead for `libxl__initiate_device_generic_remove:1090` / `libxl__device_destroy:851`.

- **Other tree (`r43`):**
  Present verbatim at identical lines `tools/libs/light/libxl_device.c:851-881` and `1090-1133`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:tools/libs/light/libxl_device.c:libxl__initiate_device_generic_remove -k 10` and `xenidx.py query --tree r44 "libxl unbounded xenstore transaction retry loop EAGAIN on guest or backend writable node" -k 10`:
    - `libxl__device_generic_add` (`libxl_device.c:198-310`, in this chunk): has the same unbounded `retry_transaction:` loop when `t == XBT_NULL` (called by `libxl__device_console_add`, `libxl__device_vuart_add`, `libxl__device_add`), touching `frontend_path` and `backend_path` (relevant on live re-add or if a driver domain already owns `backend_path`).
    - `libxl__xs_writev_atonce` (`libxl_xshelp.c:83-106`), `libxl__device_pci_add_xenstore` (`libxl_pci.c:138-228`), `cdrom_insert_inserted` (`libxl_disk.c:1563-1590`), `domain_suspend_common_pvcontrol_suspending` (`libxl_dom_suspend.c:335-356`), `libxl__domain_pvcontrol` (`libxl_domain.c:792-822`): share the same libxl-wide unbounded `EAGAIN` retry idiom (outside this chunk).

- **Optional features / Qubes defaults:**
  - Driver domains (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`): enabled by default in Qubes OS (`qubes-core-admin`). Guest cannot change driver-domain assignment, but a compromised driver domain owns its `<be_path>` by default.
  - C `xenstored` WRL throttling: default XenStore daemon setting in Qubes dom0; exact threshold interaction is `unknown` without lab measurement.

- **Ratings:**
  - `defect: medium` — Missing retry cap/timeout and unbounded `ao->gc` accumulation in synchronous `CTX_LOCK`-held transactions over untrusted-domain-writable XenStore paths.
  - `trigger under Qubes defaults: medium` — Driver domains and stubdoms own `<be_path>` and run concurrently during every device removal and domain teardown under Qubes defaults, though practical stall severity is bounded by dom0 `xenstored` WRL throttling (needs lab confirmation).

---

## LEAD X44-0217R-04 | tools/libs/light/libxl_device.c:1184 | `device_qemu_timeout()` passes `XBT_NULL` instead of transaction handle `t` to XenStore read/write inside its transaction loop, breaking atomicity against stubdom/driver-domain backend removal

- **Path from attacker to the line:**
  Dom0 HVM domain destruction or forced device removal while guest is paused, dying, or shutdown (`libxl__destroy_domid` -> `dm_destroy_cb` -> `libxl__devices_destroy:951` or `libxl_device_<type>_remove`/`destroy`) -> `libxl__initiate_device_generic_remove()` (`libxl_device.c:1072-1080`, when `QEMU_BACKEND(aodev->dev) && (info.paused || info.dying || info.shutdown)`) -> registers `LIBXL_QEMU_BODGE_TIMEOUT` timer -> `device_qemu_timeout()` (`libxl_device.c:1156, 1171-1195`).

- **What goes wrong (code quoted):**
  `device_qemu_timeout()` opens XenStore transaction `t` at line `1172` specifically to avoid racing with a stubdom or driver-domain QEMU that has already removed `<be_path>`, yet passes `XBT_NULL` instead of `t` at lines `1184` and `1188` and then commits the empty transaction `t` at line `1192`:
  ```c
  // tools/libs/light/libxl_device.c:1171-1195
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
  ```
  - `shown` — **TOCTOU backend node resurrection**: Because the read (`1184`) and write (`1188`) run outside transaction `t`, if the stubdom or driver domain removes `<be_path>` between line `1184` and line `1188`, `libxl__xs_write_checked(gc, XBT_NULL, state_path, "6")` recreates `<be_path>` and `<be_path>/state` with dom0 ownership (inheriting parent permissions rather than `backend_perms`), and `libxl__xs_transaction_commit(gc, &t)` succeeds because `t` recorded no node accesses. Subsequently, `device_hotplug()` (`1197` -> `1265-1280`) watches `be_path` for removal by the stubdom/driver domain (`device_destroy_be_watch_cb`), which cannot delete the recreated dom0-owned node and therefore stalls for `LIBXL_DESTROY_TIMEOUT` (10 s) before failing with `ERROR_TIMEDOUT`.
  - `shown` — **Bounded security impact**: A compromised stubdom or driver domain can already induce the exact same 10 s `LIBXL_DESTROY_TIMEOUT` simply by refusing to delete `<be_path>`, and on forced domain destroy (`LIBXL__FORCE_ON`) `device_hotplug_done()` (`1444-1449`) still runs `libxl__device_destroy()` to remove the recreated dom0-owned path afterward. On non-forced removal (`LIBXL__FORCE_OFF`), however, the race turns a clean removal into an `ERROR_TIMEDOUT` failure with a leaked dom0-owned `<be_path>/state` entry.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires an HVM qube (which uses a Linux stub domain by default in Qubes: `qubes-core-admin/templates/libvirt/xen.xml:196-200`, `vm.features.check_with_template('linux-stubdom', True)`) with at least one `QEMU_BACKEND` device (`VFB`, `VKBD`, `QDISK`, `QUSB`, or `9PFS`), being removed while the HVM domain is `paused`, `dying`, or `shutdown` (`libxl_device.c:1072-1073`).
  - Requires `<be_path>` removal by the stubdom/driver domain to land in the narrow window between lines `1184` and `1188`.

- **Decisive observation for a lab test:**
  Pause or shut down an HVM qube with a stubdom QEMU backend (`vfb`/`vkbd`/`qdisk`), trigger `libxl__initiate_device_generic_remove()`, and delete `<be_path>` from the stubdom between `device_qemu_timeout:1184` and `1188`; observe `libxl__xs_write_checked` recreating `<be_path>/state = "6"` owned by dom0 and `device_destroy_be_watch_cb` timing out after 10 s (`LIBXL_DESTROY_TIMEOUT`) despite the stubdom having already cleaned up its backend directory.

- **Duplicate search:**
  - Newest `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes`): identical unfixed code (`f39b1af257e`, 2013-09-18; `25519c75b7e`, 2015-04-24).
  - `xsa-history.tsv`: none.
  - Tracker (`/srv/qubes-lab/tracker`): briefly noted as an out-of-chunk observation in `work/XF43-0072/FINDINGS.md:229,300`; not filed as a standalone upstream lead.

- **Other tree (`r43`):**
  Present verbatim at identical lines `tools/libs/light/libxl_device.c:1171-1195`.

- **Variants (`xenidx.py` and full-directory scan):**
  - Ran `xenidx.py similar r44:tools/libs/light/libxl_device.c:device_qemu_timeout -k 10` and `xenidx.py query --tree r44 "libxl xenstore transaction started with XBT_NULL passed to read or write instead of transaction handle" -k 10`, plus scanned every `libxl__xs_transaction_start` block across `tools/libs/light/*.c`:
    - `libxl_pci.c:203-217`: uses `t` for all reads/writes inside the transaction (`XBT_NULL` at `libxl_pci.c:240` is in a different function `libxl__device_pci_remove_xenstore`).
    - `libxl_device.c:1172-1192` (`device_qemu_timeout`) is the only site in `tools/libs/light/*.c` passing `XBT_NULL` inside a `libxl__xs_transaction_start` / `libxl__xs_transaction_commit` block.

- **Optional features / Qubes defaults:**
  - HVM Linux stub domain (`linux-stubdom`): enabled by default for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:196-200` (`vm.features.check_with_template('linux-stubdom', True)`). HVM qubes also attach `<graphics type="qubes">` / `<input type="tablet" bus="usb"/>` (`xen.xml:227-246`). Guest cannot change stubdom selection, though an HVM guest can trigger `info.shutdown == true` by initiating guest shutdown.

- **Ratings:**
  - `defect: medium` — Clear upstream bug (`XBT_NULL` instead of `t`) that completely defeats the transaction's stated race-prevention purpose.
  - `trigger under Qubes defaults: low` — Code path is reached for HVM stubdoms under Qubes defaults, but requires winning a narrow race window and yields at most a 10 s timeout (already trivially inducible by a malicious stubdom without racing) or a leaked XenStore node on non-forced detach.
