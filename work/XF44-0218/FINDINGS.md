# Findings: X44-0218 (`tools/libs/light/libxl_device.c:1498-2198`, tree `r44`)

## LEAD X44-0218-01 | tools/libs/light/libxl_device.c:1837 | backend_watch_callback leaks nested_ao and nested_progeny on every non-removal watch event for an existing device

- **Consequences:**
  - `shown`: Every XenStore watch event on `/local/domain/<driver_domid>/backend/<kind>/<guest>/<devid>/{state,online}` for an already-tracked device where `!(state == XenbusStateClosed && online == 0)` (or when `remove_device()` returns negative `rc < 0` at line 1833) fails to call `libxl__nested_ao_free(nested_ao)`, permanently leaking a `struct libxl__ao`, all heap buffers allocated on `nested_ao->gc` (`path`, `sstate`, `sonline`, `dev`, `GCSPRINTF` strings, `gc->alloc_ptrs`), and incrementing `ddomain->ao->nested_progeny` without bound.
  - `shown`: After `INT_MAX` leaked events `libxl__nested_ao_create()` hits `assert(root->nested_progeny < INT_MAX)` (`libxl_event.c:2441`), though heap exhaustion hits `libxl__zalloc` (`libxl__alloc_failed` abort) or the Linux OOM killer in the driver domain much earlier.
  - `inferred`: An unprivileged networked AppVM connected to a Qubes NetVM/ProxyVM (`sys-firewall`, `sys-net`, `sys-whonix`) can repeatedly cycle its own writable frontend `state` node so `xen-netback` updates the backend `state` node while `online == 1`, exhausting RAM in the driver domain (~300-400 MB default in `sys-firewall`) and killing `xl devd` or other networking services for all qubes sharing that NetVM/ProxyVM.

- **Path from attacker to line:**
  1. Untrusted guest (any PVH AppVM or HVM qube with a PV `vif` or `vbd`) writes its own XenStore frontend node `/local/domain/<guest_domid>/device/vif/<devid>/state` (owned by `<guest_domid>`, `libxl_device.c:188-189,238`).
  2. In the Qubes driver domain (`sys-firewall`, `sys-net`, `sys-whonix`, or a block backend VM), Linux `xen-netback` `frontend_changed()` (`drivers/net/xen-netback/xenbus.c:419-464`) handles `XenbusStateClosing` (5), `XenbusStateClosed` (6, stays registered when `xenbus_dev_is_online(dev)` is true at lines 451-452), `XenbusStateInitialising` (1), `XenbusStateConnected` (4), or `XenbusStateReconfiguring` (7 -> `xenbus_switch_state(dev, XenbusStateReconfigured)` at lines 440-443), updating `/local/domain/<driver_domid>/backend/vif/<guest_domid>/<devid>/state` while `online` remains `1`. (Linux `xen-blkback` `frontend_changed()` at `drivers/block/xen-blkback/xenbus.c:830-878` similarly transitions `5 -> 6 -> 2 -> 4` while `online == 1`.)
  3. Inside the driver domain, `xendriverdomain.service` runs `/usr/sbin/xl devd` (`qubes-core-agent-linux/vm-systemd/xendriverdomain.service:6`, enabled by default in `qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112`).
  4. `main_devd()` (`tools/xl/xl_misc.c:204`) calls `libxl_device_events_handler(ctx, 0)` (`tools/libs/light/libxl_device.c:1851`), which registers `backend_watch_callback` on `/local/domain/<driver_domid>/backend` (`tools/libs/light/libxl_device.c:1880-1881`).
  5. Each backend `state` update invokes `backend_watch_callback()` (`tools/libs/light/libxl_device.c:1762`), reaching lines `1821-1842`.

- **What the attacker controls and what goes wrong:**
  The attacker controls the frequency and sequence of frontend `state` writes on its own VIF/VBD device, causing repeated backend `state` writes while `online == 1`. On each callback, `backend_watch_callback()` unconditionally creates `nested_ao`, initializes `free_ao = false`, finds the existing `ddev`, and falls past all branches without setting `free_ao = true`:
  ```c
  // tools/libs/light/libxl_device.c:1766-1775
  libxl__ddomain *ddomain = CONTAINER_OF(watch, *ddomain, watch);
  libxl__ao *nested_ao = libxl__nested_ao_create(ddomain->ao);
  STATE_AO_GC(nested_ao);
  ...
  bool free_ao = false;
  ```
  ```c
  // tools/libs/light/libxl_device.c:1821-1842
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
  There is no `else { free_ao = true; }` branch after line 1837 for existing devices whose `state`/`online` changed without triggering removal. In addition, if `remove_device()` returns a negative error code (`rc < 0`, e.g. line 1721), `if (rc > 0)` at line 1834 is also false and leaks `nested_ao`.

- **Preconditions under Qubes defaults:**
  - Domain type: Any default networked PVH AppVM or HVM qube connected to `sys-firewall`, `sys-net`, or `sys-whonix`, or any qube with a PV block device attached from a driver domain (`sys-usb` or storage VM).
  - Config: `xendriverdomain.service` (`/usr/sbin/xl devd`) runs by default in Qubes driver domains (`qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112`). XSM is off under Qubes defaults; guest write access to its own `/local/domain/<guest>/device/vif/0/state` is standard XenStore `frontend_perms`.
  - Could not establish from source alone: exact leak rate in bytes/second (depends on xenstored watch rate-limiting and `xen-netback` transition overhead in the Qubes kernel) and whether Qubes' systemd unit or cgroups apply a memory limit to `xendriverdomain.service` (none is set in `vm-systemd/xendriverdomain.service`).

- **Decisive observation for a lab test:**
  Observe the RSS (VmRSS / heap growth) of the `/usr/sbin/xl devd` process in `sys-firewall` while an attached unprivileged AppVM repeatedly transitions its own `device/vif/0/state` (e.g. `Closing -> Closed -> Initialising -> Connected` or `Reconfiguring -> Connected`) with `online == 1`. Confirm whether `xl devd`'s RSS grows monotonically without bound across thousands of transitions and does not drop after the guest stops or shuts down.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `tools/libs/light/libxl_device.c:1821-1848`): identical unfixed code (`git blame`: commit `0529961c579`, 2017-02-08).
  - `xsa-history.tsv`: `XSA-57`, `XSA-175`, `XSA-178`, `XSA-258` do not cover `backend_watch_callback` or `nested_ao` leaks.
  - Tracker grep (`/srv/qubes-lab/tracker/` and `docs/submissions.md`): no existing issue, PR, or advisory mentions a `nested_ao` leak in `backend_watch_callback` (`RESUBMIT-V3-core-admin-1029/PLAN.md` only references the `state == XenbusStateClosed && online == 0` condition as background).

- **Comparison with `r43`:**
  Identical code in `r43` at `tools/libs/light/libxl_device.c:1781-1867` (diff between `r43` and `r44` in `libxl_device.c` only removes `libxl__wait_for_device_model_deprecated` above line 1498).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_device.c:backend_watch_callback -k 10`: checked `libxl_device_events_handler` (`1851-1915`), `device_destroy_be_watch_cb` (`1410-1434`), `device_backend_callback` (`1206-1238`), `devstate_callback` (`libxl_event.c:1030-1062`), `watchfd_callback` (`libxl_event.c:681-757`), `xswait_xswatch_callback` (`libxl_aoutils.c:64-80`), `domain_death_xswatch_callback` (`libxl_domain.c:915-1013`). None of the other watch callbacks use `libxl__nested_ao_create()`.
  - `grep libxl__nested_ao_` across `r44`: `backend_watch_callback` (`libxl_device.c:1767`) is the sole caller of `libxl__nested_ao_create()` in the entire tree.
  - `xenidx.py query --tree r44 "nested ao free callback use after free or leak in xenstore watch" -k 10`: returned `destroy_watch`, `libxl__ev_xswatch_deregister`, `watchfd_callback`, `libxl__ev_xswatch_register`, `xswait_xswatch_callback`; none create nested aos.
  - Related leak within the same subsystem: `add_device()` (`X44-0218-03`) also leaves `rc = 0` when `pvqemu_refcnt > 0`.

- **Optional features/modes/parameters:**
  - `xendriverdomain.service` (`xl devd`): enabled by default in Qubes VM templates (`qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112`, `vm-systemd/xendriverdomain.service`); runs inside the driver domain; guest cannot disable it, and any networked AppVM has a VIF attached to a NetVM running it.
  - `xen-netback` (`frontend_changed`): default Linux kernel backend driver in Qubes NetVMs/ProxyVMs; guest controls its own frontend `state` node.

- **Ratings:**
  - `defect: high` — Unconditional leak of `libxl__ao` and its `gc` heap allocations on every normal state/online watch event for an already-attached device, directly verifiable in source.
  - `trigger under Qubes defaults: high` — `xl devd` runs by default in `sys-firewall` and `sys-net`, and any attached unprivileged AppVM can drive `xen-netback` backend `state` transitions repeatedly via its own writable frontend `state` node while `online == 1`.

---

## LEAD X44-0218-02 | tools/libs/light/libxl_device.c:1752 | Heap use-after-free of nested_ao->gc in remove_device and backend_watch_callback after synchronous device_complete

- **Consequences:**
  - `shown`: When `libxl__initiate_device_generic_remove()` (`libxl_device.c:1034-1154`) takes its synchronous `goto out;` path (for example when `state_path` disappears between `backend_watch_callback:1788` and `libxl__initiate_device_generic_remove:1101`, or when any XenStore transaction/read/write or `libxl__ev_devstate_wait()` call fails), `device_hotplug_done()` (`1451`) synchronously calls `device_complete()` (`1544`), which calls `libxl__nested_ao_free(aodev->ao)` (`1553`) -> `libxl__ao__destroy()` (`libxl_event.c:2039-2040`), destroying `nested_ao->gc` and calling `free(nested_ao)`. Control then returns to `remove_device()` line `1752`, which dereferences and allocates on the freed `gc` (`&nested_ao->gc`) via `libxl__device_backend_path(gc, dev)` and `LOGD(DEBUG, ...)` (heap use-after-free and heap corruption/memory leak).
  - `shown`: Immediately afterward, `remove_device()` returns `0` to `backend_watch_callback()` line `1833`, and line `1836` calls `check_and_maybe_remove_guest(gc, ddomain, dguest)` with the same freed `gc`. When `ddev` was the guest's last device (the normal case for an AppVM with one VIF), lines `1640` (`LOGD`) and `1642-1643` (`libxl__xs_rm_checked(gc, ..., GCSPRINTF(...))`) dereference and write through the freed `gc` a second time.
  - `shown`: Independently, at the `skip:` label (`backend_watch_callback:1845-1846`), `libxl__nested_ao_free(nested_ao)` is called before `check_and_maybe_remove_guest(gc, ddomain, dguest)`, passing freed `gc` (currently dormant on `skip:` because every `goto skip` path has either `dguest == NULL` or a pre-existing non-empty `dguest`, so `1637` is false).
  - `inferred`: In `xl devd` (running as root in `sys-firewall`, `sys-net`, or `sys-usb`), this heap UAF on `nested_ao` can crash `xl devd` (SIGSEGV/abort on corrupted allocator metadata) or corrupt reused heap allocations if `libxl__xs_get_dompath` / `GCSPRINTF` reclaims the freed `nested_ao` chunk.

- **Path from attacker to line:**
  1. Dom0 initiates device removal or VM teardown for a guest attached to a Qubes driver domain (`sys-firewall`, `sys-net`, `sys-usb`) and sets `online = 0`, `state = 5` (`XenbusStateClosing`) on `/local/domain/<driver_domid>/backend/<kind>/<guest>/<devid>`.
  2. The untrusted guest controls when it transitions `/local/domain/<guest>/device/<kind>/<devid>/state` to `XenbusStateClosed` (6). By holding the frontend open until just as dom0's `LIBXL_DESTROY_TIMEOUT` (10s) expires and triggers `LIBXL__FORCE_ON` -> `libxl__device_destroy()` (`libxl_device.c:833-886`) -> `libxl__xs_path_cleanup()` (`libxl_xshelp.c:298`, `xs_rm` on `be_path`), or during a forced `qvm-kill` concurrent with guest close, the guest races backend `state = 6` against dom0's deletion of `be_path`.
  3. Driver domain `xen-netback`/`xen-blkback` writes `state = 6`; `xl devd`'s `backend_watch_callback()` (`libxl_device.c:1762`) wakes up, allocates `nested_ao` (`1767`, `gc = &nested_ao->gc`), reads `state = 6` and `online = 0` outside a transaction (`1788-1798`), and calls `remove_device(egc, nested_ao, dguest, ddev)` (`1833`).
  4. `remove_device()` (`1707`) takes `default:` (`1728`), sets `aodev->callback = device_complete` (`1738`), and calls `libxl__initiate_device_generic_remove(egc, aodev)` (`1739`).
  5. Inside `libxl__initiate_device_generic_remove()` (`1034`), dom0's `xs_rm` has now deleted `be_path`, so `libxl__xs_read_checked(gc, t, state_path, &state)` (`1101`) returns `state == NULL`; line `1109-1111` jumps to `out:` (`1148`), calling `device_hotplug_done(egc, aodev)` (`1152`) -> `device_complete(egc, aodev)` (`1451`) -> `libxl__nested_ao_free(aodev->ao)` (`1553`) -> `libxl__ao__destroy(ctx, child)` (`libxl_event.c:2458`) -> `libxl__free_all(&ao->gc); free(ao);` (`libxl_event.c:2039-2040`).
  6. Execution returns to `remove_device()` line `1752-1753` and then `backend_watch_callback()` line `1836`, both using the freed `gc`.

- **What the attacker controls and what goes wrong:**
  The attacker controls the timing of its frontend transition to `XenbusStateClosed` relative to dom0's device removal timeout / force-destroy, triggering the TOCTOU window between `backend_watch_callback:1788` and `libxl__initiate_device_generic_remove:1101`:
  ```c
  // tools/libs/light/libxl_device.c:1737-1757 (remove_device)
          aodev->action = LIBXL__DEVICE_ACTION_REMOVE;
          aodev->callback = device_complete;
          libxl__initiate_device_generic_remove(egc, aodev);
          break;
      }
      ...
      XEN_SLIST_REMOVE(&dguest->devices, ddev, libxl__ddomain_device, next);
      LOGD(DEBUG, dev->domid, "Removed device %s from the list of active devices",
           libxl__device_backend_path(gc, dev));

      free(ddev->dev);
      free(ddev);
  ```
  ```c
  // tools/libs/light/libxl_device.c:1832-1847 (backend_watch_callback)
      } else if (state == XenbusStateClosed && online == 0) {
          rc = remove_device(egc, nested_ao, dguest, ddev);
          if (rc > 0)
              free_ao = true;
          check_and_maybe_remove_guest(gc, ddomain, dguest);
      }

      if (free_ao)
          libxl__nested_ao_free(nested_ao);

      return;

  skip:
      libxl__nested_ao_free(nested_ao);
      check_and_maybe_remove_guest(gc, ddomain, dguest);
      return;
  ```
  In `LOGD(DEBUG, ...)` (`libxl_internal.h:4376`), `libxl__device_backend_path(gc, dev)` and `CTX` (`libxl__gc_owner(gc)`) are evaluated unconditionally as function call arguments regardless of log level, reading `gc->owner` and writing `gc->alloc_ptrs`/`gc->alloc_maxsize` inside freed `nested_ao`. In `check_and_maybe_remove_guest()` (`1637-1643`), `LOGD` and `libxl__xs_rm_checked(gc, XBT_NULL, GCSPRINTF(...))` repeat the UAF whenever `dguest->devices` is now empty.

- **Preconditions under Qubes defaults:**
  - Domain type: Any PVH AppVM or HVM qube with a device backed by a Qubes driver domain (`sys-firewall`, `sys-net`, `sys-whonix`, `sys-usb`) running `xl devd`.
  - Config: Default Qubes `xendriverdomain.service` (`xl devd`). Triggering the `!state` path requires a concurrent dom0 device removal (e.g. `qvm-shutdown`, `qvm-kill`, or `qvm-prefs <vm> netvm ''` / block/USB detach) where dom0 removes `be_path` in the TOCTOU window between lines 1788 and 1101.
  - Could not establish from source alone: exact width of the TOCTOU race window in microseconds under live Qubes XenStore load, and whether `xl devd` in Qubes builds with hardened allocator checks that immediately abort on the freed `gc` write.

- **Decisive observation for a lab test:**
  Run `xl devd` under AddressSanitizer (or Valgrind) in a driver domain, attach a VIF to a guest, and remove the backend XenStore path (`xs_rm`) immediately after `state=6, online=0` is observed (or race `qvm-kill`/forced detach against guest frontend close). ASan will report a heap-use-after-free in `libxl__device_backend_path` / `remove_device` (`libxl_device.c:1752-1753`) and `check_and_maybe_remove_guest` (`libxl_device.c:1640-1643` from `1836`) on the `libxl__ao` freed in `libxl__nested_ao_free` (`libxl_device.c:1553`).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `tools/libs/light/libxl_device.c:1737-1757,1832-1847`): identical unfixed code (`git blame`: commits `0529961c579`, `536ec5f13c0`, `508e8d82a52`, Feb-May 2017).
  - `xsa-history.tsv`: not covered by `XSA-57`, `XSA-175`, `XSA-178`, or `XSA-258`.
  - Tracker grep (`/srv/qubes-lab/tracker/` and `docs/submissions.md`): no existing report of `remove_device` / `backend_watch_callback` `nested_ao->gc` UAF.

- **Comparison with `r43`:**
  Identical code in `r43` at `tools/libs/light/libxl_device.c:1726-1779,1851-1866`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_device.c:remove_device -k 10`: checked `libxl__initiate_device_generic_remove` (`1034-1154`), `libxl__device_destroy` (`833-886`), `libxl__devices_destroy` (`893-958`), `device_backend_callback` (`1206-1238`), `device_hotplug_done` (`1436-1453`). Checked `add_device` (`1655-1705`) in the same file: `add_device:1700` calls `libxl__wait_device_connection(egc, aodev)` as its last action and neither `add_device` nor `backend_watch_callback:1829-1842` uses `gc` afterward, so `add_device` does not suffer the same post-call `gc` UAF.
  - `xenidx.py query --tree r44 "nested ao free callback use after free or leak in xenstore watch" -k 10`: no other `libxl__nested_ao_free` callers exist in `r44`.

- **Optional features/modes/parameters:**
  - `xendriverdomain.service` (`xl devd`): enabled by default in Qubes VM templates (`qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:112`).
  - Dom0 device detach / `qvm-kill` / `LIBXL_DESTROY_TIMEOUT` (10s, `libxl_internal.h`): default libxl behavior on detach/kill; guest cannot trigger dom0 detach on its own, but controls its frontend close timing whenever a detach/shutdown happens.

- **Ratings:**
  - `defect: high` — Definite heap use-after-free of freed `nested_ao->gc` on a directly reachable synchronous-completion error/`!state` path in `remove_device:1752-1753` and `backend_watch_callback:1836` (plus reversed free-before-use at `1845-1846`).
  - `trigger under Qubes defaults: medium` — Runs in default Qubes driver domains (`sys-firewall`, `sys-net`, `sys-usb`), but requires winning a TOCTOU race with a dom0-initiated detach/kill (or a XenStore error during removal).

---

## LEAD X44-0218-03 | tools/libs/light/libxl_device.c:1679 | add_device leaks nested_ao when adding a second QDISK or 9PFS device (pvqemu_refcnt > 0)

- **Consequences:**
  - `shown`: When `add_device()` handles a `LIBXL__DEVICE_KIND_QDISK` or `LIBXL__DEVICE_KIND_9PFS` device for a guest that already has `dguest->pvqemu_refcnt > 0`, `libxl__spawn_qemu_xenpv_backend()` is not called (no async operation is dispatched), yet `rc` remains `0` instead of being set `> 0` as required by the contract at lines `1648-1654` (and implemented in `remove_device:1726`).
  - `shown`: `backend_watch_callback()` (`1829-1831`) checks `if (rc > 0) free_ao = true;`, so `free_ao` remains `false` and `nested_ao` (plus `ddomain->ao->nested_progeny`) is permanently leaked.

- **Path from attacker to line:**
  1. Dom0 attaches two or more `qdisk` or `9pfs` devices to a guest backed by a driver domain running `xl devd` (`libxl_device_events_handler` at `libxl_device.c:1851`).
  2. `backend_watch_callback()` (`1762`) receives the backend watch event for the second device, allocates `nested_ao` (`1767`), finds `ddev == NULL` (`1821`), and calls `add_device(egc, nested_ao, dguest, dev)` (`1829`).
  3. `add_device()` (`1655`) enters `case LIBXL__DEVICE_KIND_QDISK: / case LIBXL__DEVICE_KIND_9PFS:` (`1677-1688`).

- **What the attacker controls and what goes wrong:**
  Dom0 (not the guest) controls adding `qdisk`/`9pfs` backend entries in a driver domain. On the second such device, `dguest->pvqemu_refcnt` is non-zero, skipping `libxl__spawn_qemu_xenpv_backend()` without setting `rc = 1`:
  ```c
  // tools/libs/light/libxl_device.c:1651-1653
   * If the return value is greater than 0, it means there's no ao dispatched,
   * so the free of the nested ao should be done by the parent when it has
   * finished.
  ```
  ```c
  // tools/libs/light/libxl_device.c:1676-1688
      switch(dev->backend_kind) {
      case LIBXL__DEVICE_KIND_QDISK:
      case LIBXL__DEVICE_KIND_9PFS:
          if (dguest->pvqemu_refcnt == 0) {
              GCNEW(dmss);
              dmss->guest_domid = dev->domid;
              dmss->spawn.ao = ao;
              dmss->callback = qemu_xenpv_spawn_outcome;

              libxl__spawn_qemu_xenpv_backend(egc, dmss);
          }
          dguest->pvqemu_refcnt++;
          break;
  ```
  `add_device()` returns `rc = 0`, so `backend_watch_callback:1830` never frees `nested_ao`.

- **Preconditions under Qubes defaults:**
  - Requires attaching multiple `qdisk` or `9pfs` backend devices to the same guest through a driver domain running `xl devd`.
  - Under Qubes OS defaults, `9pfs` is not used, and disks attached via driver domains use Linux kernel `vbd` (`phy`/`xen-blkback`), not `qdisk` (QEMU userspace disk backend in a driver domain).
  - Could not establish: whether any non-default Qubes storage driver domain setup uses `qdisk`.

- **Decisive observation for a lab test:**
  In a driver domain running `xl devd`, attach two `qdisk` (or `9pfs`) backends for the same guest and inspect `ddomain.ao->nested_progeny` or Valgrind/LSan leak output: the second `add_device()` leaves one `libxl__ao` and its `gc` allocations unfreed.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `tools/libs/light/libxl_device.c:1676-1688`): identical unfixed code (`git blame`: `0529961c579` / `09abf1b61b4`).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker/`: no matching XSA or tracker entry.

- **Comparison with `r43`:**
  Identical code in `r43` at `tools/libs/light/libxl_device.c:1695-1707`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_device.c:add_device -k 10`: checked `libxl__device_add` (`2062-2110`), `libxl__device_add_async` (`1947-2060`), `device_disk_add` (`libxl_disk.c:295-536`), `libxl__device_pci_add` (`libxl_pci.c:1586-1664`). Only `add_device` and `remove_device` use the `rc > 0` nested-ao convention (`remove_device:1726` properly sets `rc = 1` on success, but fails on `rc < 0` as noted in `X44-0218-01`).
  - `xenidx.py query --tree r44 "nested ao free callback use after free or leak in xenstore watch" -k 10`: no other nested-ao callers exist.

- **Optional features/modes/parameters:**
  - `QDISK` or `9PFS` backend in a driver domain: not enabled/used under Qubes OS defaults (`qubes-core-admin` uses `phy`/`vbd` backends; guest cannot choose `qdisk` or `9pfs`).

- **Ratings:**
  - `defect: high` — Clear violation of the documented `add_device`/`remove_device` return-value contract (`1648-1654`), leaking `nested_ao` on every additional `QDISK`/`9PFS` device.
  - `trigger under Qubes defaults: low` — Requires dom0 to attach multiple `QDISK`/`9PFS` devices via a driver domain, which Qubes defaults do not use and an untrusted guest cannot initiate.

---

## LEAD X44-0218-04 | tools/libs/light/libxl_device.c:1719 | remove_device decrements pvqemu_refcnt before destroy succeeds, underflowing on retry

- **Consequences:**
  - `shown`: When removing the last `QDISK` or `9PFS` device for a guest, `remove_device()` decrements `dguest->pvqemu_refcnt` from `1` to `0` at line `1719` before calling `libxl__destroy_qemu_xenpv_backend(gc, dev->domid)` at line `1720`. If `libxl__destroy_qemu_xenpv_backend()` returns a non-zero error `rc` (for example if the earlier `libxl__spawn_qemu_xenpv_backend()` failed in `qemu_xenpv_spawn_outcome` without rolling back `pvqemu_refcnt`, or if killing QEMU fails), line `1722` jumps to `out:` without removing or freeing `ddev` from `dguest->devices` and without restoring `dguest->pvqemu_refcnt`.
  - `shown`: On any subsequent watch event with `state == XenbusStateClosed && online == 0` for the still-linked `ddev`, `remove_device()` runs again and decrements `dguest->pvqemu_refcnt` from `0` to `-1` (skipping destroy, removing `ddev`, and leaving `pvqemu_refcnt == -1` if other non-QDISK devices keep `dguest` alive). A subsequent `QDISK`/`9PFS` addition then checks `dguest->pvqemu_refcnt == 0` (`1679`), which is false (`-1 != 0`), so QEMU is never spawned for the new device.
  - `shown`: The negative `rc` returned at line `1759` also fails `if (rc > 0)` in `backend_watch_callback:1834`, leaking `nested_ao`.

- **Path from attacker to line:**
  1. Driver domain running `xl devd` tracks a `QDISK` or `9PFS` device (plus optionally another device such as `vif` keeping `dguest` alive).
  2. `backend_watch_callback()` (`1762`) sees `state == XenbusStateClosed && online == 0` (`1832`) and calls `remove_device(egc, nested_ao, dguest, ddev)` (`1833`).
  3. `remove_device()` (`1707`) enters lines `1717-1723`.

- **What the attacker controls and what goes wrong:**
  Not directly attacker-triggered under Qubes defaults (dom0 controls `QDISK`/`9PFS` attachment/detachment). When `libxl__destroy_qemu_xenpv_backend()` returns non-zero:
  ```c
  // tools/libs/light/libxl_device.c:1716-1727
      switch(ddev->dev->backend_kind) {
      case LIBXL__DEVICE_KIND_QDISK:
      case LIBXL__DEVICE_KIND_9PFS:
          if (--dguest->pvqemu_refcnt == 0) {
              rc = libxl__destroy_qemu_xenpv_backend(gc, dev->domid);
              if (rc)
                  goto out;
          }
          libxl__device_destroy(gc, dev);
          /* Return > 0, no ao has been dispatched */
          rc = 1;
          break;
  ```
  `dguest->pvqemu_refcnt` is left at `0` while `ddev` stays on `dguest->devices`, so a retry underflows `pvqemu_refcnt` to `-1`.

- **Preconditions under Qubes defaults:**
  - Requires `QDISK` or `9PFS` devices in a driver domain running `xl devd` plus a failure of `libxl__destroy_qemu_xenpv_backend()`.
  - Qubes defaults do not use `QDISK` or `9PFS` in driver domains.

- **Decisive observation for a lab test:**
  Attach a `vif` and a `qdisk`/`9pfs` device via a driver domain where `libxl__destroy_qemu_xenpv_backend()` returns an error on the first removal attempt; observe `dguest->pvqemu_refcnt` becoming `-1` on retry and a subsequent `qdisk`/`9pfs` attach failing to spawn QEMU.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `tools/libs/light/libxl_device.c:1716-1727`): identical unfixed code (`git blame`: `8f486344a00` / `09abf1b61b4`).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker/`: no matching XSA or tracker entry.

- **Comparison with `r43`:**
  Identical code in `r43` at `tools/libs/light/libxl_device.c:1735-1746`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_device.c:remove_device -k 10` and `xenidx.py query --tree r44 "decrement reference count before destroy fails causing underflow on retry" -k 10`: checked `ao__check_destroy`, `talloc_unreference`, `dm_destroy_cb`, `libxl__device_destroy`. No other `pvqemu_refcnt` site exists in `r44`.

- **Optional features/modes/parameters:**
  - `QDISK` or `9PFS` backend in a driver domain: not used under Qubes OS defaults; guest cannot configure it.

- **Ratings:**
  - `defect: medium` — Clear reference-count state-machine bug on the error path leaving `ddev` linked with `pvqemu_refcnt == 0` and underflowing to `-1` on retry.
  - `trigger under Qubes defaults: low` — Requires `QDISK`/`9PFS` in a driver domain plus destroy failure; not used in default Qubes OS.

---

## LEAD X44-0218-05 | tools/libs/light/libxl_device.c:1857 | libxl_device_events_handler registers stack-allocated ddomain.watch before returning AO_INPROGRESS

- **Consequences:**
  - `shown`: `libxl_device_events_handler()` is a public libxl API accepting `const libxl_asyncop_how *ao_how` (`tools/include/libxl.h:2639`). It declares `libxl__ddomain ddomain;` as a local stack variable (`libxl_device.c:1857`), registers `&ddomain.watch` with `libxl__ev_xswatch_register()` (`1880`), and returns `AO_INPROGRESS` (`1911`).
  - `shown`: When called asynchronously (`ao_how != NULL`), `AO_INPROGRESS` returns immediately to the caller, popping `libxl_device_events_handler`'s stack frame while `CTX->watch_slots` retains a pointer to `&ddomain.watch`. On the first XenStore watch event, `watchfd_callback()` dereferences the dead stack slot and `backend_watch_callback()` computes `CONTAINER_OF(watch, *ddomain, watch)` into dead stack memory (stack use-after-return).

- **Path from attacker to line:**
  1. Any libxl API consumer calling `libxl_device_events_handler(ctx, &ao_how)` with non-NULL `ao_how`.
  2. `libxl_device_events_handler()` (`libxl_device.c:1851`) registers `&ddomain.watch` (`1880`) and returns `AO_INPROGRESS` (`1911`), destroying the stack frame containing `ddomain`.
  3. Any subsequent XenStore watch event under `/local/domain/<domid>/backend` triggers `watchfd_callback()` (`libxl_event.c:681`) -> `backend_watch_callback()` (`libxl_device.c:1762`) on the dangling stack pointer.

- **What the attacker controls and what goes wrong:**
  Under Qubes defaults, the only in-tree caller is `main_devd()` (`tools/xl/xl_misc.c:204`), which passes `ao_how = 0` (`NULL`), so `AO_INPROGRESS` blocks synchronously inside `libxl__ao_inprogress()` and the stack frame never returns. However, the public API accepts `ao_how != NULL` without rejecting it or allocating `ddomain` on `ao->gc` (`GCNEW(ddomain)`):
  ```c
  // tools/libs/light/libxl_device.c:1851-1882,1911
  int libxl_device_events_handler(libxl_ctx *ctx,
                                  const libxl_asyncop_how *ao_how)
  {
      AO_CREATE(ctx, 0, ao_how);
      int rc;
      uint32_t domid;
      libxl__ddomain ddomain;
      ...
      be_path = GCSPRINTF("/local/domain/%u/backend", domid);
      rc = libxl__ev_xswatch_register(gc, &ddomain.watch, backend_watch_callback,
                                      be_path);
      if (rc) goto out;
      ...
      return AO_INPROGRESS;
  ```

- **Preconditions under Qubes defaults:**
  - Requires a caller to invoke `libxl_device_events_handler()` with `ao_how != NULL`.
  - Under Qubes defaults, `xl devd` (`tools/xl/xl_misc.c:204`) calls `libxl_device_events_handler(ctx, 0)` (synchronous, `ao_how == NULL`), and `libvirt` does not call `libxl_device_events_handler`.

- **Decisive observation for a lab test:**
  A minimal C program calling `libxl_device_events_handler(ctx, &ao_how)` with a non-NULL `libxl_asyncop_how` and then running the libxl event loop under ASan (`detect_stack_use_after_return=1`) triggers a stack-use-after-return on the first watch event for `/local/domain/<domid>/backend`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `tools/libs/light/libxl_device.c:1851-1915`): identical unfixed code (`git blame`: `0529961c579`, 2017-02-08).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker/`: no matching XSA or tracker entry.

- **Comparison with `r43`:**
  Identical code in `r43` at `tools/libs/light/libxl_device.c:1870-1934`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_device.c:libxl_device_events_handler -k 10` and `xenidx.py query --tree r44 "stack allocated watch registered in async libxl function returning AO_INPROGRESS" -k 10`: checked `libxl__ao_inprogress`, `libxl__ev_xswatch_register`, `libxl__xswait_start`, `suspend_common_wait_guest_watch`. Other `AO_CREATE` entry points in `libxl` allocate their state structs via `GCNEW(...)` on `ao->gc` rather than on the stack.

- **Optional features/modes/parameters:**
  - Non-NULL `ao_how` argument to `libxl_device_events_handler`: not used by `xl devd` (`xl_misc.c:204` hardcodes `0`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional stack use-after-return for any asynchronous invocation of a public `libxl` API that explicitly takes `ao_how` and returns `AO_INPROGRESS`.
  - `trigger under Qubes defaults: low` — The sole Qubes caller (`xl devd`) passes `ao_how = 0` synchronously, so the stack frame stays alive.

---

## LEAD X44-0218-06 | tools/libs/light/libxl_device.c:2036 | libxl__device_add_async ignores libxl__device_generic_add and set_xenstore_config errors before committing transaction and holds userdata lock across wait

- **Consequences:**
  - `shown`: `libxl__device_add_async()` calls `libxl__device_generic_add(gc, t, ...)` inside an explicit XenStore transaction `t` at lines `2036-2039` without checking its return value, and immediately calls `libxl__xs_transaction_commit(gc, &t)` at line `2041`. Inside `libxl__device_generic_add()` (`libxl_device.c:175,314`), `create_transaction` is `0` when `t != XBT_NULL`, so an error (e.g. a failed `xs_set_permissions()` at `235/239/264` or failed `xs_write()` / `libxl__xs_writev_perms()` at `242/246/251/269`, added by commit `531d3bea5e` specifically to avoid leaving wrong permissions on partial creation) returns `ERROR_FAIL` without aborting `t`, and `libxl__device_add_async()` commits the half-populated transaction anyway.
  - `shown`: `dt->set_xenstore_config()` at line `2016` (and in `libxl__device_add:2098`) returns `int` (non-zero possible e.g. in `libxl__set_xenstore_vsnd` at `libxl_vsnd.c:498-527`), and its return value is ignored.
  - `shown`: `libxl__wait_device_connection(egc, aodev)` at line `2048` is invoked while the domain userdata `lock` (`libxl__lock_domain_userdata`, line `1986`) is still held (released only at line `2054`), and line `2057` overwrites `aodev->rc = 0` after `libxl__wait_device_connection()` has already started (and potentially completed synchronously with an error on `QEMU_BACKEND` or `libxl__ev_devstate_wait()` failure).

- **Path from attacker to line:**
  1. Dom0 attaches a NIC, 9pfs, vTPM, vdispl, or vsnd device (`libxl__device_nic_add` at `libxl_nic.c:275`, `libxl_9pfs.c:187,202`, `libxl_vtpm.c:58`, `libxl_vdispl.c:61`, `libxl_vsnd.c:303`) -> `libxl__device_add_async()` (`libxl_device.c:1947`).
  2. Reaches `dt->set_xenstore_config()` (`2016`), `libxl__device_generic_add()` (`2036`), `libxl__xs_transaction_commit()` (`2041`), `libxl__wait_device_connection()` (`2048`), `libxl__unlock_file()` (`2054`), and `aodev->rc = rc;` (`2057`).

- **What the attacker controls and what goes wrong:**
  Dom0 supplies the device configuration; an untrusted guest or driver domain does not directly control `libxl__device_generic_add` failures under normal XenStore operation because dom0 bypasses XenStore quotas (as noted in commit `531d3bea5e`: "This doesn't qualify for an XSA because guests should not be able to run xenstored out of memory, but it still needs to be fixed"). Commit `531d3bea5e` added error checks inside `libxl__device_generic_add()` and in `libxl__device_console_add()`, but missed `libxl__device_add_async()` (and `libxl_disk.c:512`, `libxl_usb.c:282`):
  ```c
  // tools/libs/light/libxl_device.c:2015-2059
      if (dt->set_xenstore_config)
          dt->set_xenstore_config(gc, domid, type, back, front, ro_front);

      for (;;) {
          ...
          libxl__device_generic_add(gc, t, device,
                                    libxl__xs_kvs_of_flexarray(gc, back),
                                    libxl__xs_kvs_of_flexarray(gc, front),
                                    libxl__xs_kvs_of_flexarray(gc, ro_front));

          rc = libxl__xs_transaction_commit(gc, &t);
          if (!rc) break;
          if (rc < 0) goto out;
      }

      aodev->dev = device;
      aodev->action = LIBXL__DEVICE_ACTION_ADD;
      libxl__wait_device_connection(egc, aodev);

      rc = 0;

  out:
      libxl__xs_transaction_abort(gc, &t);
      if (lock) libxl__unlock_file(lock);
      dt->dispose(type_saved);
      libxl_domain_config_dispose(&d_config);
      aodev->rc = rc;
      if (rc) aodev->callback(egc, aodev);
      return;
  ```
  Compare `libxl__device_add()` immediately below (`2100-2104`), which checks `rc = libxl__device_generic_add(...); if (rc) goto out;`.

- **Preconditions under Qubes defaults:**
  - Triggering the unchecked `libxl__device_generic_add` path requires XenStore operations by dom0 (`xs_mkdir`, `xs_set_permissions`, `xs_write`) to fail mid-transaction (e.g. `xenstored` OOM or transient I/O error).
  - Could not establish: whether any unprivileged domain in Qubes can force a dom0 `xs_set_permissions`/`xs_write` error inside `libxl__device_generic_add` (dom0 is exempt from xenstored quotas under defaults).

- **Decisive observation for a lab test:**
  Inject a failure in `xs_set_permissions()` or `libxl__xs_writev_perms()` inside `libxl__device_generic_add()` during `libxl_device_nic_add()`: `libxl__device_add_async()` ignores `ERROR_FAIL`, commits the partial transaction at line `2041`, and leaves XenStore nodes with incomplete keys or default permissions.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47`, `tools/libs/light/libxl_device.c:2015-2059`): identical unfixed code (`git blame`: `58907d389bb`, 2017-06-26; missed by commit `531d3bea5e` "libxl: Fix handling XenStore errors in device creation", 2024-04-26).
  - `xsa-history.tsv`: relates to `XSA-57` (`28d386fc4341`, read-only frontend permissions in `libxl__device_generic_add`).
  - Tracker grep (`/srv/qubes-lab/tracker/` and `docs/submissions.md`): no report of the unchecked `libxl__device_generic_add` call in `libxl__device_add_async`.

- **Comparison with `r43`:**
  Identical code in `r43` at `tools/libs/light/libxl_device.c:2034-2078`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_device.c:libxl__device_add_async -k 10` and `xenidx.py query --tree r44 "ignore return value of libxl__device_generic_add before committing xenstore transaction" -k 10` plus `grep libxl__device_generic_add`:
    - `tools/libs/light/libxl_disk.c:512-517` (`device_disk_add`): **same bug** — ignores `libxl__device_generic_add(gc, t, ...)` return value and commits transaction `t`, and holds `lock` across `libxl__wait_device_connection` (`524-530`).
    - `tools/libs/light/libxl_usb.c:282-287` (`libxl__device_usbctrl_add_xenstore` / `usbctrl_add`): **same bug** — ignores `libxl__device_generic_add(gc, t, ...)` return value and commits transaction `t`.
    - `tools/libs/light/libxl_device.c:2100` (`libxl__device_add`), `libxl_console.c:354`, `libxl_console.c:422`: properly check `rc = libxl__device_generic_add(...)`.

- **Optional features/modes/parameters:**
  - NIC (`vif`), disk (`vbd`), and USB controller hotplug/creation in dom0: enabled by default in Qubes OS (`libxl__device_add_async` runs on every VIF attach), but requires a dom0 XenStore write/permission failure to manifest, which guests cannot directly force under default XenStore quotas.

- **Ratings:**
  - `defect: high` — Unchecked error return on `libxl__device_generic_add()` directly undermines commit `531d3bea5e`'s permission-error safety guarantee by committing partial transactions (plus exact variants in `libxl_disk.c:512` and `libxl_usb.c:282`).
  - `trigger under Qubes defaults: low` — Requires dom0 XenStore operations to fail mid-transaction (e.g. `xenstored` OOM), which an unprivileged guest cannot trigger under default quotas.
