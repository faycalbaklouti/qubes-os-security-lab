# Summary — XF44-0217-R (`X44-0217`: `tools/libs/light/libxl_device.c:1-1497`, tree `r44`)

## Counts

- **Functions:** 44
- **clean:** 39
- **lead:** 4 (`libxl__live_device_backend_path`, `libxl__device_destroy`, `libxl__initiate_device_generic_remove`, `device_qemu_timeout`) -> 4 distinct leads in `FINDINGS.md`
- **unreachable:** 1 (`libxl__device_physdisk_major_minor`, uncalled `_hidden` helper)
- **not-built:** 0
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0217 LEDGER.tsv` -> `OK X44-0217 rows=44` (exit 0)

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- **`X44-0217R-01`** (`tools/libs/light/libxl_device.c:78`, `libxl__live_device_backend_path` & `libxl__initiate_device_generic_remove:1039-1056`) — `defect: high`, `trigger under Qubes defaults: high`. Qubes patch `0605` (`r43` patch `0606`, `QubesOS/xen` `5a8b01a74c`) reads dom0-only `/libxl/<domid>/device/<kind>/<devid>/backend` via `libxl__xs_read_checked`, returning `NULL` on any non-`ENOENT` error (including `EACCES` in every Qubes driver domain running `xendriverdomain.service` / `xl devd`), and `libxl__initiate_device_generic_remove` never checks `be_path == NULL`. In driver domains (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`), `state_path` becomes `"(null)/state"`, `xenstored` rejects it with `EINVAL`, synchronous `goto out` frees `nested_ao` in `device_complete()` (`1553`) before `remove_device()` returns (causing heap use-after-free of `nested_ao->gc` at `1753` and `1836`), and remove hotplug/backend cleanup is bypassed on every device teardown. In dom0 (`backend_domid == 0`), a `NULL` `be_path` reaches `sscanf(NULL, ...)` in `libxl__backendpath_parse_domid()` (`446`) causing `SIGSEGV`. Present in `r43` and newest `QubesOS/xen` (`119f9b8f47`). (Already tracked in tracker as `C-05` and `V-023-01`.)

### Medium defect / Medium trigger under Qubes defaults
- **`X44-0217R-03`** (`tools/libs/light/libxl_device.c:1090`, `libxl__initiate_device_generic_remove` & `libxl__device_destroy:851`) — `defect: medium`, `trigger under Qubes defaults: medium`. Unbounded synchronous `for (;;)` XenStore transaction `EAGAIN` retry loops under `CTX_LOCK` touching driver-domain/stubdom-owned `<be_path>` and guest-owned `<fe_path>` with monotonic `ao->gc` allocations per retry. Practical stall severity depends on dom0 C `xenstored` WRL throttling (needs lab verification). Present in `r43` and newest `QubesOS/xen` (`119f9b8f47`). (Same class tracked for `libxl_dom_suspend.c` / `libxl_domain.c`.)

### High defect / Low trigger under Qubes defaults
- **`X44-0217R-02`** (`tools/libs/light/libxl_device.c:1055`, `libxl__initiate_device_generic_remove`) — `defect: high`, `trigger under Qubes defaults: low`. Qubes patch `0605` (`5a8b01a74c`) executes `if (rc) goto out;` at line `1055` before `libxl_dominfo_init(&info)` at line `1058`, so `out:` (`1150`) invokes `libxl_dominfo_dispose(&info)` -> `free(info.ssid_label)` on uninitialized stack memory when `backend_domid == 0` and `be_path` is non-`NULL` but unparseable. Dom0-only error path (`/libxl` is dom0-only `noperm`). Present in `r43` and newest `QubesOS/xen` (`119f9b8f47`). (Tracked as `X43-0065-02` and noted in `XV-023`.)

### Medium defect / Low trigger under Qubes defaults
- **`X44-0217R-04`** (`tools/libs/light/libxl_device.c:1184`, `device_qemu_timeout`) — `defect: medium`, `trigger under Qubes defaults: low`. Opens XenStore transaction `t` (`1172`) and commits it (`1192`), but passes `XBT_NULL` to `libxl__xs_read_checked` (`1184`) and `libxl__xs_write_checked` (`1188`), allowing a TOCTOU race against stubdom/driver-domain backend removal that resurrects `<be_path>/state = "6"` owned by dom0 and forces a 10 s `LIBXL_DESTROY_TIMEOUT` (already achievable by a malicious stubdom directly without racing). Present in `r43` and newest `QubesOS/xen` (`119f9b8f47`).

## Scope Note Audit (`scope.tsv`)

- `scope.tsv` omits that `libxl_device.c` (including `libxl__live_device_backend_path` and `libxl__initiate_device_generic_remove`) also runs inside unprivileged Qubes driver domains (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`) via `xendriverdomain.service` (`xl devd`), where `/libxl` is unreadable (`EACCES`).
- For lines 1-1497, `libxl_device.c` does not read `device-model/<id>/` or QMP replies; dom0 only reads/writes/watches driver-domain/stubdom `<be_path>` and removes/writes guest `<fe_path>`.

## Model Record

Verified from this session's transcript (`PI_SESSION_FILE`):
- Sequential source audit, caller/input tracing, XSA/r43/upstream/tracker checks, `xenidx.py` variant search, and internal deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of assistant messages, no refusal fallbacks). No submitted code or public prose was written.
