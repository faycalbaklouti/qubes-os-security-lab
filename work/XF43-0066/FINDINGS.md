# Findings — X43-0066 (`tools/libs/light/libxl_device.c:1491-2217`)

## LEAD X43-0066-01 | tools/libs/light/libxl_device.c:1856 | backend_watch_callback leaks nested_ao and nested_progeny on every non-removal watch event for an existing device

- **Consequences:**
  - `shown`: Every XenStore watch event on `/local/domain/<driver_domid>/backend/<kind>/<guest>/<devid>/{state,online}` for an already-tracked device where `!(state == XenbusStateClosed && online == 0)` (and any `remove_device()` failure returning `rc < 0` at line 1852) returns without calling `libxl__nested_ao_free(nested_ao)`, permanently leaking a `struct libxl__ao`, all `nested_ao->gc` allocations (`path`, `sstate`, `sonline`, `dev`, formatted paths, `gc->alloc_ptrs`), and incrementing `ddomain->ao->nested_progeny`.
  - `shown`: Unbounded repetition exhausts `xl devd` memory in the driver domain (triggering `libxl__alloc_failed` abort or Linux OOM kill) or hits `assert(root->nested_progeny < INT_MAX)` in `libxl__nested_ao_create()` (`libxl_event.c:2441`), causing cross-domain DoS against the driver domain (`sys-firewall`, `sys-net`, `sys-whonix`, `sys-usb`).
- **Path from attacker:**
  1. Untrusted AppVM owns `/local/domain/<guest_domid>/device/{vif,vbd}/<devid>` (`frontend_perms`, `libxl_device.c:188-191`) and updates its frontend `state` node.
  2. Kernel backend driver (`xen-netback`/`xen-blkback`) in the Qubes driver domain observes the frontend transition and writes `/local/domain/<driver_domid>/backend/<kind>/<guest_domid>/<devid>/state` while `online` remains `"1"`.
  3. `xendriverdomain.service` (`qubes-core-agent-linux/vm-systemd/xendriverdomain.service`, enabled in `vm-systemd/75-qubes-vm.preset:112`) runs `/usr/sbin/xl devd` -> `main_devd()` (`tools/xl/xl_misc.c:204`) -> `libxl_device_events_handler(ctx, 0)` (`libxl_device.c:1870`), which registers `backend_watch_callback` on `/local/domain/<driver_domid>/backend` (`libxl_device.c:1899-1900`).
  4. Each backend `state` update invokes `backend_watch_callback()` (`libxl_device.c:1781`), hitting lines `1840-1861`.
- **What goes wrong:**
  ```c
  // tools/libs/light/libxl_device.c:1786-1794, 1840-1861
  libxl__ao *nested_ao = libxl__nested_ao_create(ddomain->ao);
  STATE_AO_GC(nested_ao);
  ...
  bool free_ao = false;
  ...
  ddev = search_for_device(dguest, dev);
  if (ddev == NULL && state == XenbusStateClosed) {
      goto skip;
  } else if (ddev == NULL) {
      rc = add_device(egc, nested_ao, dguest, dev);
      if (rc > 0)
          free_ao = true;
  } else if (state == XenbusStateClosed && online == 0) {
      rc = remove_device(egc, nested_ao, dguest, ddev);
      if (rc > 0)
          free_ao = true;
      check_and_maybe_remove_guest(gc, ddomain, dguest);
  }

  if (free_ao)
      libxl__nested_ao_free(nested_ao);

  return;
  ```
  When `ddev != NULL` and `!(state == XenbusStateClosed && online == 0)`, there is no `else` branch setting `free_ao = true`, so `nested_ao` is never freed. Likewise, `if (rc > 0)` at line `1853` fails to free `nested_ao` when `remove_device()` returns `rc < 0`.
- **Preconditions under Qubes defaults:**
  Any default networked AppVM connected to a NetVM/ProxyVM (`sys-firewall`, `sys-net`, `sys-whonix`) or any VM with a block device attached from `sys-usb`/storage VM; `xendriverdomain.service` is enabled by default in Qubes VM templates (`75-qubes-vm.preset:112`). Exact per-second event rate depends on `xen-netback`/`xen-blkback` state-machine pacing and xenstored rate limits (not measured in source review).
- **Decisive lab observation:**
  While an attached AppVM repeatedly cycles its `vif` frontend state (keeping `online=1`), observe `xl devd` RSS in the driver domain growing monotonically without bound and never returning to baseline even after quiescence.
- **Duplicate search:**
  - Newest `QubesOS/xen` HEAD (`119f9b8f47`, `libxl_device.c:1762-1848`): identical unfixed code (`git log -L` shows last change was list-macro rename `9096f0e01e`, bug present since `508e8d82a5`).
  - `xsa-history.tsv`: no XSA covers this defect (`XSA-57,175,178,258` are unrelated).
  - Tracker grep (`/srv/qubes-lab/tracker`): already recorded for `r44` as `X44-0218-01` in `work/XF44-0218/FINDINGS.md`.
- **r44 comparison:** Identical code at `r44:tools/libs/light/libxl_device.c:1762-1848` (chunk lines 1491-2217 in `r43` are byte-identical to 1472-2198 in `r44`).
- **Variants:**
  `libxl__nested_ao_create` has only one caller in the entire `r43` tree (`libxl_device.c:1786`). Checked `xenidx.py similar r43:tools/libs/light/libxl_device.c:backend_watch_callback` and `xenidx.py query --tree r43 "nested_ao leak watch callback not freed on ignored xenstore state event"`: `device_destroy_be_watch_cb` (`1410`), `device_backend_callback` (`1206`), `disk_eject_xswatch_callback` (`libxl_disk.c:21`), `devstate_callback` (`libxl_event.c:1030`), and `xswait_xswatch_callback` (`libxl_aoutils.c:64`) use `EGC_GC` or parent `ao->gc` and do not allocate a `nested_ao`.
- **Optional features / defaults:**
  `xendriverdomain.service` (`xl devd`): enabled by default in `qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112`; guest cannot change the service setting but owns its frontend `vif`/`vbd` `state` node by default (`libxl_device.c:188-191`).
- **Ratings:**
  - `defect: high` — unambiguous unconditional leak on the normal active-device watch path.
  - `trigger under Qubes defaults: high` — reachable from any default networked AppVM against its NetVM/ProxyVM (`sys-firewall`/`sys-net`/`sys-whonix`) or attached storage driver domain (`sys-usb`).

---

## LEAD X43-0066-02 | tools/libs/light/libxl_device.c:1771 | Heap use-after-free of nested_ao->gc in remove_device and backend_watch_callback after synchronous device_complete

- **Consequences:**
  - `shown`: If `libxl__initiate_device_generic_remove()` (`1758`) finishes synchronously via `out:` (`libxl_device.c:1109-1112, 1148-1153`), `device_hotplug_done()` (`1451`) -> `device_complete()` (`1572`) calls `libxl__nested_ao_free(ao)`, freeing `nested_ao` and `gc = &nested_ao->gc`. On return, `remove_device()` (`1771-1772`) dereferences freed `gc` in `libxl__device_backend_path(gc, dev)` and `LOGD()`, and `backend_watch_callback()` (`1855`) passes the same freed `gc` to `check_and_maybe_remove_guest(gc, ddomain, dguest)` (`1659-1662`, `LOGD`, `GCSPRINTF`, `libxl__xs_rm_checked`).
  - `shown`: At `skip:` (`1864-1865`), `libxl__nested_ao_free(nested_ao)` also executes before `check_and_maybe_remove_guest(gc, ddomain, dguest)` (latent today because `dguest->devices` is non-empty on the only `dguest != NULL` path to `skip:`).
  - `inferred`: Heap corruption or crash in `xl devd` running as root inside the Qubes driver domain.
- **Path from attacker:**
  1. Untrusted AppVM disconnects/closes a `vif`/`vbd` concurrently with dom0 device removal or forced detach timeout.
  2. `backend_watch_callback()` (`1786-1787`) creates `nested_ao` (`gc = &nested_ao->gc`), reads `state == XenbusStateClosed` (`1807`) and `online == 0` (`1813`), and calls `remove_device(egc, nested_ao, dguest, ddev)` (`1852`).
  3. `remove_device()` (`1757-1758`) sets `aodev->callback = device_complete` and calls `libxl__initiate_device_generic_remove(egc, aodev)`.
  4. If dom0 removes `state_path` between `1807` and `1101` (or any error occurs at `1055/1063/1094/1104/1116/1126/1132/1141`), `libxl__initiate_device_generic_remove()` jumps to `out:` (`1148`) -> `device_hotplug_done()` (`1152`) -> `device_complete()` (`1451, 1572`) -> `libxl__nested_ao_free(nested_ao)`.
  5. Execution returns to `remove_device()` (`1771-1772`) and `backend_watch_callback()` (`1855`) with a dangling `gc`.
- **What goes wrong:**
  ```c
  // tools/libs/light/libxl_device.c:1757-1775
  aodev->callback = device_complete;
  libxl__initiate_device_generic_remove(egc, aodev);
  ...
  XEN_SLIST_REMOVE(&dguest->devices, ddev, libxl__ddomain_device, next);
  LOGD(DEBUG, dev->domid, "Removed device %s from the list of active devices",
       libxl__device_backend_path(gc, dev));
  ```
  ```c
  // tools/libs/light/libxl_device.c:1851-1856, 1863-1866
  } else if (state == XenbusStateClosed && online == 0) {
      rc = remove_device(egc, nested_ao, dguest, ddev);
      if (rc > 0)
          free_ao = true;
      check_and_maybe_remove_guest(gc, ddomain, dguest);
  }
  ...
  skip:
      libxl__nested_ao_free(nested_ao);
      check_and_maybe_remove_guest(gc, ddomain, dguest);
  ```
- **Preconditions under Qubes defaults:**
  Requires a driver domain running `xl devd` (`xendriverdomain.service`) plus a timing race where dom0 deletes `backend/.../state` (e.g., forced detach/timeout or VM destruction) between `backend_watch_callback:1807` and `libxl__initiate_device_generic_remove:1101`, or a XenStore error during `libxl__initiate_device_generic_remove`. Race window width is not established without live testing.
- **Decisive lab observation:**
  Run `xl devd` under ASan during concurrent forced device detach/VM teardown and observe heap-use-after-free in `libxl__device_backend_path` (`remove_device:1772`) or `check_and_maybe_remove_guest` (`backend_watch_callback:1855`), with the free stack inside `device_complete` (`1572`) -> `libxl__nested_ao_free`.
- **Duplicate search:**
  - Newest `QubesOS/xen` HEAD (`119f9b8f47`): identical unfixed code (`remove_device` and `backend_watch_callback`).
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep: already recorded for `r44` as `X44-0218-02` in `work/XF44-0218/FINDINGS.md`.
- **r44 comparison:** Identical code in `r44` (`tools/libs/light/libxl_device.c:1738-1756, 1832-1847`).
- **Variants:**
  Checked `xenidx.py similar r43:tools/libs/light/libxl_device.c:remove_device` and `xenidx.py query --tree r43 "use of gc after nested_ao or ao freed in synchronous callback"`: `add_device:1719` calls `libxl__wait_device_connection` (which can also call `device_hotplug_done` synchronously at `1030`), but neither `add_device` nor `backend_watch_callback` touches `gc` afterwards. No other `libxl` file uses `libxl__nested_ao_create`.
- **Optional features / defaults:**
  `xendriverdomain.service` (`xl devd`): enabled by default (`75-qubes-vm.preset:112`); forced detach occurs on normal VM shutdown/kill or unresponsive frontend timeout (`LIBXL_DESTROY_TIMEOUT`).
- **Ratings:**
  - `defect: high` — direct heap use-after-free of freed `nested_ao->gc`.
  - `trigger under Qubes defaults: medium` — depends on a teardown timing race (dom0 removing `state_path` in the narrow window between `1807` and `1101`), though an untrusted guest can influence shutdown/detach timing.

---

## LEAD X43-0066-03 | tools/libs/light/libxl_device.c:1698 | add_device leaks nested_ao when adding a second QDISK or 9PFS device (pvqemu_refcnt > 0)

- **Consequences:**
  - `shown`: When `dguest->pvqemu_refcnt > 0`, `add_device()` neither dispatches an async operation nor sets `rc > 0` (violating the contract documented at lines `1670-1672`), so `backend_watch_callback()` (`1849-1859`) never frees `nested_ao`.
- **Path from attacker:**
  Dom0-only: dom0 attaches two or more `QDISK` or `9PFS` devices backed by a driver domain running `xl devd` (`libxl_device_events_handler` -> `backend_watch_callback:1848` -> `add_device:1696-1707`). Untrusted guests cannot create backend xenstore nodes (`libxl_device.c:193-196`).
- **What goes wrong:**
  ```c
  // tools/libs/light/libxl_device.c:1695-1707
  switch(dev->backend_kind) {
  case LIBXL__DEVICE_KIND_QDISK:
  case LIBXL__DEVICE_KIND_9PFS:
      if (dguest->pvqemu_refcnt == 0) {
          GCNEW(dmss);
          ...
          libxl__spawn_qemu_xenpv_backend(egc, dmss);
      }
      dguest->pvqemu_refcnt++;
      break;
  ```
  Missing `else { rc = 1; }` leaves `rc == 0`, preventing `backend_watch_callback:1849` from setting `free_ao = true`.
- **Preconditions under Qubes defaults:**
  Requires dom0 attaching multiple `QDISK`/`9PFS` backends via a driver domain. Qubes defaults use `vbd`/`vif`/`vusb` rather than driver-domain `qdisk`/`9pfs`.
- **Decisive lab observation:**
  Attaching a second `qdisk`/`9pfs` backend to a guest in a driver domain running `xl devd` increments `ddomain->ao->nested_progeny` without a matching `libxl__nested_ao_free`.
- **Duplicate search:**
  - Newest `QubesOS/xen` HEAD (`119f9b8f47`): identical unfixed code.
  - `xsa-history.tsv`: none.
  - Tracker grep: recorded for `r44` as `X44-0218-03` in `work/XF44-0218/FINDINGS.md`.
- **r44 comparison:** Identical code in `r44` (`tools/libs/light/libxl_device.c:1679-1688`).
- **Variants:** Checked `add_device` and `remove_device` (lines `1745` properly sets `rc = 1` on the `QDISK`/`9PFS` success path, confirming the omission in `add_device`); no other `libxl__nested_ao_create` users exist.
- **Optional features / defaults:**
  Driver-domain `QDISK`/`9PFS` backends: not enabled under Qubes OS defaults (`qubes-core-admin` uses `vbd` for block attach and does not configure driver-domain `qdisk`/`9pfs`); guest cannot enable them.
- **Ratings:**
  - `defect: high` — clear leak violating the function's own return-value contract (`1670-1672`).
  - `trigger under Qubes defaults: low` — dom0-only action and non-default backend kind.

---

## LEAD X43-0066-04 | tools/libs/light/libxl_device.c:1738 | remove_device decrements pvqemu_refcnt before destroy succeeds, underflowing on retry

- **Consequences:**
  - `shown`: If `libxl__destroy_qemu_xenpv_backend()` returns non-zero (`1739-1741`), `remove_device()` jumps to `out:` with `dguest->pvqemu_refcnt` already decremented to `0` while `ddev` remains on `dguest->devices`. A subsequent removal attempt decrements `pvqemu_refcnt` to `-1` (skipping `== 0` destroy check), and `backend_watch_callback:1853` also leaks `nested_ao` because `rc < 0` fails `if (rc > 0)`.
- **Path from attacker:**
  Dom0-only: dom0 removes a `QDISK`/`9PFS` device from a driver domain running `xl devd` (`backend_watch_callback:1852` -> `remove_device:1736-1742`) when `libxl__destroy_qemu_xenpv_backend()` fails.
- **What goes wrong:**
  ```c
  // tools/libs/light/libxl_device.c:1736-1746
  case LIBXL__DEVICE_KIND_QDISK:
  case LIBXL__DEVICE_KIND_9PFS:
      if (--dguest->pvqemu_refcnt == 0) {
          rc = libxl__destroy_qemu_xenpv_backend(gc, dev->domid);
          if (rc)
              goto out;
      }
      libxl__device_destroy(gc, dev);
      rc = 1;
      break;
  ```
- **Preconditions under Qubes defaults:**
  Requires driver-domain `QDISK`/`9PFS` backend (not used in Qubes defaults) plus a failure in `libxl__destroy_qemu_xenpv_backend()`.
- **Decisive lab observation:**
  Inducing `libxl__destroy_qemu_xenpv_backend()` failure on last `qdisk`/`9pfs` removal leaves `ddev` tracked with `pvqemu_refcnt == 0`, causing underflow to `-1` on retry.
- **Duplicate search:**
  - Newest `QubesOS/xen` HEAD (`119f9b8f47`): identical unfixed code.
  - `xsa-history.tsv`: none.
  - Tracker grep: recorded for `r44` as `X44-0218-04` in `work/XF44-0218/FINDINGS.md`.
- **r44 comparison:** Identical code in `r44` (`tools/libs/light/libxl_device.c:1719-1727`).
- **Variants:** Checked `add_device:1704-1706` (likewise increments `pvqemu_refcnt` unconditionally even if `qemu_xenpv_spawn_outcome` later fails with `rc != 0`); no other `pvqemu_refcnt` sites exist in `r43`.
- **Optional features / defaults:**
  Driver-domain `QDISK`/`9PFS` backends: not used in Qubes defaults; guest cannot enable them.
- **Ratings:**
  - `defect: medium` — half-updated error path causing refcount underflow and `nested_ao` leak.
  - `trigger under Qubes defaults: low` — dom0-only and non-default backend kind.

---

## LEAD X43-0066-05 | tools/libs/light/libxl_device.c:1876 | libxl_device_events_handler registers stack-allocated ddomain.watch before returning AO_INPROGRESS

- **Consequences:**
  - `shown`: `libxl__ddomain ddomain` is a stack local (`1876`) whose address `&ddomain.watch` is registered in `ctx` (`1899`) before `return AO_INPROGRESS` (`1930`). Any caller invoking the public API asynchronously (`ao_how != NULL`) immediately unwinds the stack frame, leaving a dangling watch pointer and stack use-after-return on the first watch event.
- **Path from attacker:**
  Public API caller only (`libxl_device_events_handler(ctx, ao_how)` with `ao_how != NULL`). In Xen and Qubes, the sole caller `main_devd()` (`tools/xl/xl_misc.c:204`) passes `ao_how = 0` (synchronous), keeping the frame live inside `AO_INPROGRESS`.
- **What goes wrong:**
  ```c
  // tools/libs/light/libxl_device.c:1870-1901, 1930
  int libxl_device_events_handler(libxl_ctx *ctx,
                                  const libxl_asyncop_how *ao_how)
  {
      AO_CREATE(ctx, 0, ao_how);
      ...
      libxl__ddomain ddomain;
      ...
      rc = libxl__ev_xswatch_register(gc, &ddomain.watch, backend_watch_callback,
                                      be_path);
      if (rc) goto out;
      ...
      return AO_INPROGRESS;
  ```
- **Preconditions under Qubes defaults:**
  Not reached under Qubes defaults because `xl devd` calls `libxl_device_events_handler(ctx, 0)` synchronously; only affects external callers using the advertised `ao_how` parameter.
- **Decisive lab observation:**
  Calling `libxl_device_events_handler(ctx, &ao_how)` asynchronously triggers stack-use-after-return under ASan as soon as a backend watch event fires.
- **Duplicate search:**
  - Newest `QubesOS/xen` HEAD (`119f9b8f47`): identical unfixed code.
  - `xsa-history.tsv`: none.
  - Tracker grep: recorded for `r44` as `X44-0218-05` in `work/XF44-0218/FINDINGS.md`.
- **r44 comparison:** Identical code in `r44` (`tools/libs/light/libxl_device.c:1851-1915`).
- **Variants:** Checked `xenidx.py similar r43:tools/libs/light/libxl_device.c:backend_watch_callback` and other `AO_CREATE` users in `libxl_device.c`; other async handlers allocate state on `gc` (`GCNEW`) rather than the stack.
- **Optional features / defaults:**
  Asynchronous `ao_how != NULL` call to `libxl_device_events_handler`: unused in Qubes OS (`xl devd` passes `0`); guest cannot change it.
- **Ratings:**
  - `defect: high` — guaranteed stack use-after-return when used asynchronously as declared in `libxl.h:2587`.
  - `trigger under Qubes defaults: low` — not triggered by `xl devd` (`ao_how = 0`).

---

## LEAD X43-0066-06 | tools/libs/light/libxl_device.c:2055 | libxl__device_add_async and libxl__device_add ignore set_xenstore_config and libxl__device_generic_add errors

- **Consequences:**
  - `shown`: `libxl__device_add_async()` ignores the `int` return values of `dt->set_xenstore_config()` (`2035`) and `libxl__device_generic_add()` (`2055`), proceeding to commit transaction `t` (`2060`) even when writing/setting permissions failed partway through. `libxl__device_add()` likewise discards `dt->set_xenstore_config()`'s return value (`2117`).
  - `inferred`: Under a XenStore write/permission failure (e.g., xenstored OOM), partial frontend/backend nodes without `ro_front` permissions can be committed, reproducing the same error-handling gap addressed for consoles in upstream commit `531d3bea5e`.
- **Path from attacker:**
  Dom0 toolstack only (`libxl__device_nic_add`, `libxl_9pfs`, `libxl_vtpm`, `libxl_vdispl`, `libxl_vsnd` -> `libxl__device_add_async`; `domcreate_launch_dm`/`spawn_stub_launch_dm` -> `libxl__device_add`). Dom0 bypasses XenStore quotas; an untrusted guest cannot directly force `libxl__device_generic_add` to fail.
- **What goes wrong:**
  ```c
  // tools/libs/light/libxl_device.c:2034-2035, 2055-2061
  if (dt->set_xenstore_config)
      dt->set_xenstore_config(gc, domid, type, back, front, ro_front);
  ...
  libxl__device_generic_add(gc, t, device,
                            libxl__xs_kvs_of_flexarray(gc, back),
                            libxl__xs_kvs_of_flexarray(gc, front),
                            libxl__xs_kvs_of_flexarray(gc, ro_front));

  rc = libxl__xs_transaction_commit(gc, &t);
  ```
  Compare `libxl__device_add:2119-2123`, which checks `rc = libxl__device_generic_add(...)`, while still ignoring `dt->set_xenstore_config` at `2117`.
- **Preconditions under Qubes defaults:**
  Requires dom0 device creation coinciding with a `set_xenstore_config` failure or xenstored error/OOM during `libxl__device_generic_add`.
- **Decisive lab observation:**
  Fault-injecting a failure in `libxl__device_generic_add()` (after partial writes inside transaction `t`) or in `dt->set_xenstore_config()` still commits the XenStore transaction instead of aborting and returning an error.
- **Duplicate search:**
  - Newest `QubesOS/xen` HEAD (`119f9b8f47`): identical unfixed code (`531d3bea5e` added checks inside `libxl__device_generic_add` and `libxl_console.c:354`, but missed `libxl__device_add_async:2055` and `dt->set_xenstore_config`).
  - `xsa-history.tsv`: related class to `XSA-57` / commit `531d3bea5e`, not fixed here.
  - Tracker grep: recorded for `r44` as `X44-0218-06` in `work/XF44-0218/FINDINGS.md`.
- **r44 comparison:** Identical code in `r44` (`tools/libs/light/libxl_device.c:2016, 2036, 2098`).
- **Variants:**
  Checked `xenidx.py similar r43:tools/libs/light/libxl_device.c:libxl__device_add_async` and all callers of `libxl__device_generic_add`: `libxl_disk.c:512` and `libxl_usb.c:282` likewise ignore the return value of `libxl__device_generic_add()` inside a transaction loop.
- **Optional features / defaults:**
  Default dom0 device creation (`vif`, `vfb`, `vkb`, etc.); guest cannot trigger xenstored OOM under normal XenStore quotas.
- **Ratings:**
  - `defect: medium` — unchecked error return values before transaction commit.
  - `trigger under Qubes defaults: low` — dom0-only path requiring xenstored OOM/error or failing config callback.
