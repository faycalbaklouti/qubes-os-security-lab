# Summary — XF43-0065 (Chunk `X43-0065`, tree `r43`)

- **Chunk:** `X43-0065` | tree `r43` | class `G` | `tools/libs/light/libxl_device.c:1-1490` (1,490 lines, 44 functions, touched by Qubes patch `0606`)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0065 LEDGER.tsv` -> `OK X43-0065 rows=44`

## Counts

| Metric | Count |
|---|---:|
| Functions | 44 |
| `clean` | 39 |
| `lead` | 3 |
| `unreachable` | 2 (`libxl__device_physdisk_major_minor`, `libxl__wait_for_device_model_deprecated`) |
| `not-built` | 0 |

## Scope-Note Verification
`scope.tsv` states `libxl_device.c` reads guest-writable `/local/domain/<id>/` nodes, stubdom `device-model/<id>/`, driver-domain backend nodes, or QMP replies. For lines 1-1490:
- QMP replies: none read in this chunk (only `libxl__ev_qmp_init` at line 752).
- Guest-writable `/local/domain/<id>/` nodes: none read; lookups use dom0-only `/libxl/<domid>/...` (`84`, `114`, `909-930`).
- Stubdom `device-model/<id>/state`: read only in `libxl__wait_for_device_model_deprecated` (`1473-1490`), which is unreachable under Qubes defaults (`QEMU_XEN_TRADITIONAL` only; removed in `r44`).
- Driver-domain / stubdom backend nodes (`/local/domain/<backend_domid>/backend/...`): read and watched in `libxl__wait_device_connection` (`1017`), `libxl__initiate_device_generic_remove` (`1101`, `1135`), `device_qemu_timeout` (`1184`), and `device_hotplug` / `device_destroy_be_watch_cb` (`1277`, `1410`).

## Leads by Confidence

- **`X43-0065-01`** (`tools/libs/light/libxl_device.c:87,1039`, `libxl__live_device_backend_path` / `libxl__initiate_device_generic_remove`) — `defect: high`, `trigger under Qubes defaults: medium`: Qubes patch `0606` (also `r44` patch `0605`, upstream `5a8b01a74c`) returns `NULL` on `EACCES` reading dom0-only `/libxl/.../backend` in driver domains (`xl devd` / `xendriverdomain.service`) instead of falling back, and `libxl__initiate_device_generic_remove` uses `be_path` unchecked. In driver domains this formats `"(null)/state"`, unconditionally skips `device_hotplug()` teardown scripts (`vif-route-qubes offline`), and deterministically hits the synchronous `goto out;` UAF path (`X44-0218-02` in `remove_device`/`backend_watch_callback`). In dom0 (`backend_domid == 0`), a non-`ENOENT` read error causes `sscanf(NULL, ...)` SIGSEGV (dom0-only path partially noted as `C-05` in tracker).
- **`X43-0065-02`** (`tools/libs/light/libxl_device.c:1055`, `libxl__initiate_device_generic_remove`) — `defect: high`, `trigger under Qubes defaults: low`: Qubes patch `0606` (also `r44` patch `0605`, upstream `5a8b01a74c`) executes `if (rc) goto out;` before `libxl_dominfo_init(&info)` at line 1058, calling `libxl_dominfo_dispose(&info)` -> `free(info.ssid_label)` on an uninitialized stack pointer. Dom0-only error path; not previously tracked.
- **`X43-0065-03`** (`tools/libs/light/libxl_device.c:1184`, `device_qemu_timeout`) — `defect: medium`, `trigger under Qubes defaults: low`: Starts and commits XenStore transaction `t` (`1172`, `1192`) while passing `XBT_NULL` to `libxl__xs_read_checked` (`1184`) and `libxl__xs_write_checked` (`1188`), allowing a TOCTOU race with concurrent backend removal by a non-dom0 QEMU backend domain that recreates `<be_path>/state = "6"` with dom0-owned permissions and causes a 10 s `ERROR_TIMEDOUT`. Identical in `r44` and upstream HEAD; not previously tracked.

Previously tracked issues in this chunk (not re-filed as new leads):
- `EXP-U29-02`: `device_backend_callback`/`device_destroy_be_watch_cb`/`device_hotplug_done` NetVM detach timeout -> `libxl`/`libvirt` desync (tracker-only `bug:mid`).
- `EXP-U29-03`: `device_virtdisk_matches` `memcmp` OOB read and `*index_r == -1` signed shift UB on dom0-only `vdev` inputs (tracker-only `bug:low`).

## Model Record
From session transcript (`PI_SESSION_FILE`):
- All steps (source reading, caller/input tracing, `LEDGER.tsv` & `LEDGER.times` generation, bug-class audit, `CHECKLIST.md`, duplicate/r44/`xenidx.py` variant checks, `FINDINGS.md`, `SUMMARY.md`, and verification): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns (no refusal fallback occurred; internal audit notes only, no submitted code or public prose written).
