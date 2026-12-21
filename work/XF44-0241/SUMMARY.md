# Summary — Lane XF44-0241 (Chunk X44-0241)

- **Chunk:** `X44-0241` | tree `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` queue) | class `G` | `tools/libs/light/libxl_pci.c:1466-2612` (1,147 lines)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0241 LEDGER.tsv` -> `OK X44-0241 rows=35`

## Function Counts

| Category | Count |
|---|---:|
| Total functions in chunk | 35 |
| `clean` | 25 |
| `lead` | 10 (9 distinct leads in `FINDINGS.md`; `pci_remove_stubdom_done` and `pci_remove_done` share `X44-0241-02`) |
| `unreachable` | 0 |
| `not-built` | 0 |

## Reachability Note Check (`scope.tsv`)

`scope.tsv` notes that `libxl_pci.c` reads xenstore nodes writable by guests (`/local/domain/<id>/`), stub domains (`device-model/<id>/`), driver-domain backends, or QMP replies. In lines `1466-2612`:
- **QMP JSON replies** (`pci_remove_qmp_device_del_cb`, `pci_remove_qmp_query_cb`) are directly attacker-controlled by a compromised stubdomain, though under current Qubes defaults `do_pci_remove()` fails earlier at line `1882` for HVM+stubdom qubes because `pci_add_dm_done()` (`libxl_pci.c:1457`) omits `backend/pci/<hvm-domid>/0` (known issue `EXP-U18` / `U18-04`).
- **PV stubdomain / PV driver-domain `pcifront` xenbus state** indirectly controls `xen-pciback` state transitions watched during `device_pci_add_stubdom_wait()` and `pci_remove_done()` -> `libxl__device_pci_remove_xenstore()`.
- **All xenstore paths directly read in lines `1466-2612`** (`/local/domain/0/backend/pci/<domid>/0/*`, `/local/domain/<domid>/image/device-model-domid`, `/libxl/pci/*`) are dom0-owned (`XS_PERM_READ` or `XS_PERM_NONE` for guests/stubdoms); no guest-writable xenstore nodes or `device-model/<id>/` nodes are read in this chunk (qemu-trad `xswait` was removed in `r44`).

## Leads by Confidence

### Guest / Stubdomain / Cross-Domain Boundary Leads

| Lead | Location | Defect | Trigger (Qubes defaults) | Duplicate Status | Summary |
|---|---|---|---|---|---|
| `X44-0241-02` | `libxl_pci.c:2205`, `2216` | high | medium | New | `pci_remove_stubdom_done()` drops `aodev->rc` and `pci_remove_done()` drops `libxl__device_pci_remove_xenstore()`'s error; a refusing PV stubdom or PV driver domain causes `/libxl/pci/<bdf>/domid` to be deleted (device marked assignable) while `xen-pciback` still holds the device attached to that domain. |
| `X44-0241-04` | `libxl_pci.c:2528` | high | low | Duplicate of tracker `A01.6` (`08-LOW`), still unfixed in `r44`/`dev-qubes` | Qubes patch `1017` `libxl__grant_igd_opregion_permission()` checks unsigned `fread()` for `< 0`, passing uninitialized stack data or unvalidated ASLS (`0xfc` = `0`, `~0U`, or prior permissive write) to `xc_domain_iomem_permission()`, and omits `stubdom_domid != 0` guard. |
| `X44-0241-01` | `libxl_pci.c:2003` | medium | low | New | `pci_remove_qmp_query_cb()` does not check `libxl__json_object_is_array(response)`; a non-array QMP `query-pci` reply exits the loop with `rc=0` instead of `ERROR_QEMU_API`, advancing to `pci_remove_detached()` prematurely (currently masked on HVM+stubdom by `U18-04`). |
| `X44-0241-03` | `libxl_pci.c:2167` | medium | low | Partially duplicate (`EXP-U67/finding-02` for `xc_deassign_device` `rc=0`); stubdom ordering and `pci_s->name` leak new | `pci_remove_detached()` performs FLR and `xc_deassign_device()` before detaching the device from the stubdomain, swallows `xc_deassign_device()` errors, and leaks heap-allocated `pci_s->name`. |

### Clear Dom0-Only Toolstack Bugs (Not in Guest Threat Model)

| Lead | Location | Defect | Trigger (Qubes defaults) | Duplicate Status | Summary |
|---|---|---|---|---|---|
| `X44-0241-05` | `libxl_pci.c:2240` | high | low (dom0-only) | New | Early `name2bdf()` failure in `libxl__device_pci_remove_common()` jumps to `device_pci_remove_common_next()` before `libxl__xswait_init()`/`libxl__ev_qmp_init()`, causing NULL dereference / invalid deregistration on zeroed `efd.fd == 0` and `watch_ev.slotnum == 0`. |
| `X44-0241-06` | `libxl_pci.c:1506` | high | low (dom0-only) | New (`strtok` previously triaged in `LHF-SWEEP-C`, FD leak new) | Qubes patch `1014` `libxl__is_insecure_pv_passthrough_enabled()` calls `fopen("/proc/cmdline")` before the cached `is_enabled != -1` early return, leaking a `FILE *` and FD on every subsequent call, plus non-thread-safe `strtok()`. |
| `X44-0241-09` | `libxl_pci.c:1778` | high | low (dom0-only) | New | Incomplete XSA-61 error path: `device_pci_add_done()` unconditionally removes `/libxl/pci/<bdf>/domid` on any `rc != 0`, even when `libxl__device_pci_add()` failed at `xc_test_assign_device` (`1613`) or `!libxl_pci_assignable` (`1640`) because the device already belongs to another guest, clearing the owner's xenstore marker. |
| `X44-0241-07` | `libxl_pci.c:2455` | medium | low (dom0-only) | New | Qubes patch `1017` `libxl__grant_legacy_vga_permissions()` omits `stubdom_domid != 0`, calling `xc_domain_memory_mapping()` / `xc_domain_iomem_permission()` / `xc_domain_ioport_permission()` against dom0 when stubdom is disabled, and mixes page/byte units in log output. |
| `X44-0241-08` | `libxl_pci.c:2358` | medium | low (dom0-only) | New (`sscanf`/`atoi` triaged in `LHF-SWEEP-C` without NULL-deref race) | `libxl__device_pci_from_xs_be()` lacks NULL checks on `dev-%d` read (`sscanf(NULL, ...)` on transactionless race with `num_devs`) and on `strtok_r()` return values when parsing `opts-%d`. |

## Models Used (Measured from Session Transcript)

- Source review, call/input tracing, `LEDGER.tsv` / `LEDGER.times`, bug-class checklist (`CHECKLIST.md`), duplicate/variant checks (`FINDINGS.md`), and summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (all assistant turns in session `01a296d8-387c-7dbc-b32c-ddbdd84177f9`, 0 fallback turns). No submitted code or public prose was written in this lane.
