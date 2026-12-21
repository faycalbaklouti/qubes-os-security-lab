# Summary: XF44-0218 (`X44-0218`, `tools/libs/light/libxl_device.c:1498-2198`, tree `r44`)

## Counts

- Functions audited: 16 (`tools/libs/light/libxl_device.c:1498-2198`)
- `clean`: 11
- `lead`: 5 (`add_device`, `remove_device`, `backend_watch_callback`, `libxl_device_events_handler`, `libxl__device_add_async`), producing 6 distinct leads in `FINDINGS.md`
- `unreachable`: 0
- `not-built`: 0
- `ledger_check.py`: `OK X44-0218 rows=16`

## Leads by Confidence (Defect / Qubes Default Trigger)

### High trigger under Qubes defaults
- `X44-0218-01` (`tools/libs/light/libxl_device.c:1837`, `backend_watch_callback`) — `defect: high`, `trigger under Qubes defaults: high`: Leaks `nested_ao` (`libxl__ao` + `nested_ao->gc` allocations) and increments `nested_progeny` on every `state`/`online` watch event for an already-tracked device that is not being removed (missing `else { free_ao = true; }` branch, plus `rc < 0` from `remove_device` failing `if (rc > 0)`). Reachable in default Qubes driver domains (`sys-firewall`, `sys-net`, `sys-whonix`, `sys-usb` running `xendriverdomain.service` = `/usr/sbin/xl devd`) by any attached unprivileged AppVM toggling its writable frontend `device/vif/0/state` (or `vbd`) to drive `xen-netback`/`xen-blkback` backend `state` writes while `online == 1`.

### Medium trigger under Qubes defaults
- `X44-0218-02` (`tools/libs/light/libxl_device.c:1752`, `remove_device` & `backend_watch_callback:1836,1846`) — `defect: high`, `trigger under Qubes defaults: medium`: Heap use-after-free of `nested_ao->gc` in `remove_device:1752-1753` (`libxl__device_backend_path(gc, dev)` / `LOGD`) and `backend_watch_callback:1836` (`check_and_maybe_remove_guest(gc, ...)`) whenever `libxl__initiate_device_generic_remove()` completes synchronously via `device_hotplug_done` -> `device_complete` -> `libxl__nested_ao_free(ao)` (for example when dom0 deletes the backend path on forced detach/timeout between `backend_watch_callback:1788` and `libxl__initiate_device_generic_remove:1101`). Also frees `nested_ao` before `check_and_maybe_remove_guest(gc, ...)` at `skip:` (`1845-1846`).

### Low trigger under Qubes defaults
- `X44-0218-03` (`tools/libs/light/libxl_device.c:1679`, `add_device`) — `defect: high`, `trigger under Qubes defaults: low`: Missing `else { rc = 1; }` when `dguest->pvqemu_refcnt > 0` for `QDISK`/`9PFS`, leaking `nested_ao`. Qubes defaults do not attach `QDISK`/`9PFS` devices via driver domains.
- `X44-0218-04` (`tools/libs/light/libxl_device.c:1719`, `remove_device`) — `defect: medium`, `trigger under Qubes defaults: low`: Decrements `dguest->pvqemu_refcnt` before `libxl__destroy_qemu_xenpv_backend()` succeeds and exits early leaving `ddev` linked, so a retry underflows `pvqemu_refcnt` to `-1`. Requires `QDISK`/`9PFS` in a driver domain plus destroy failure.
- `X44-0218-05` (`tools/libs/light/libxl_device.c:1857`, `libxl_device_events_handler`) — `defect: high`, `trigger under Qubes defaults: low`: Stack-allocated `libxl__ddomain ddomain` has `&ddomain.watch` registered before returning `AO_INPROGRESS`, causing stack use-after-return for any async (`ao_how != NULL`) caller. `xl devd` passes `ao_how = 0` synchronously.
- `X44-0218-06` (`tools/libs/light/libxl_device.c:2036`, `libxl__device_add_async`) — `defect: high`, `trigger under Qubes defaults: low`: Ignores return values of `dt->set_xenstore_config()` (`2016`) and `libxl__device_generic_add()` (`2036`) inside explicit transaction `t`, committing partial XenStore state (including failed `xs_set_permissions()`) at line `2041`, and holds domain userdata `lock` across `libxl__wait_device_connection()` (`2048`) before writing `aodev->rc = 0` (`2057`). Exact variants found in `tools/libs/light/libxl_disk.c:512` and `tools/libs/light/libxl_usb.c:282`. Requires a dom0 XenStore write/permission error mid-transaction.

## Check of `scope.tsv` Reachability Note

`scope.tsv` describes `tools/libs/light/libxl_device.c` as class `G`: *"libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies"*.
For chunk `X44-0218` (`1498-2198`), class `G` is accurate, but the exact attack surface differs from that summary:
- None of the 16 functions in lines `1498-2198` read guest `/local/domain/<id>/` nodes, stubdom `device-model/<id>/` nodes, or QMP replies directly; `libxl__device_nextid` and `libxl__device_list` read dom0-only `/libxl/<domid>/...` (and `/local/domain/0/backend/pci/<domid>/0`).
- Instead, the primary untrusted-domain reachability in this chunk is **inside Qubes driver domains** (`sys-firewall`, `sys-net`, `sys-whonix`, `sys-usb`), which run `xendriverdomain.service` (`/usr/sbin/xl devd` -> `libxl_device_events_handler` -> `backend_watch_callback` / `add_device` / `remove_device`) watching `/local/domain/<driver_domid>/backend/`. Untrusted AppVMs reach `backend_watch_callback` and `remove_device` indirectly via their writable frontend `state` nodes driving `xen-netback`/`xen-blkback` backend `state` updates.

## Model Record (from session transcript)

- Source review, caller/input tracing, bug-class checklist, duplicate search, `r43` comparison, variant search, and report writing: `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, no refusal fallbacks; defensive source review only, no submitted code or prose written).
