# Summary: X43-0071 (`tools/libs/light/libxl_dm.c:2635-3883`, tree `r43`)

## Counts
- Total functions: 31
- `clean`: 28
- `lead`: 3
- `unreachable`: 0
- `not-built`: 0
- Gate check: `ledger_check.py X43-0071 LEDGER.tsv` -> `OK X43-0071 rows=31`

## Leads by Confidence

| Lead ID | Location | Summary | Defect | Trigger (Qubes defaults) | Duplicate / r44 Status |
|---|---|---|---|---|---|
| `X43-0071-01` | `tools/libs/light/libxl_dm.c:2655` | `spawn_qmp_proxy` records bare `qmp-proxy-pid` without UID reaper or exit cleanup; stubdom-induced early exit leaves stale PID signaled with `SIGHUP` as root on teardown | medium | low | Duplicate of `X44-0223-01` (`XV-023`); same in `r44` and upstream `119f9b8f47` |
| `X43-0071-02` | `tools/libs/light/libxl_dm.c:3258` | `device_model_postconfig_chardev` writes unvalidated QMP `pty:` path and unchecked `strtol` port to `/serial/<port>/tty`, opened as root by `xenconsole` | medium | low | New (no tracker hit); same in `r44` and upstream `119f9b8f47` |
| `X43-0071-03` | `tools/libs/light/libxl_dm.c:3324` | `device_model_postconfig_vnc` writes unvalidated QMP `host`/`service` to `console/vnc-listen` and `vnc-port`, passed as `vncviewer` `argv[1]` without `--` | medium | low | New (no tracker hit); same in `r44` and upstream `119f9b8f47` |

## Scope Note Assessment
- `scope.tsv` classifies `tools/libs/light/libxl_dm.c` as class `G` because libxl interacts with stubdom/driver-domain writable XenStore nodes and QMP replies.
- Within lines 2635-3883, stubdom/driver-domain reachability under Qubes OS defaults applies to `spawn_qmp_proxy` (paired with stubdom vchan), `stubdom_pvqemu_cb` (driver-domain NIC setup `rc`), `stubdom_xswait_cb` (stubdom-owned `device-model/<guest_domid>/state`), and `libxl__query_qemu_backend` (backend-owned `device-model/<domid>/backends`). Local dom0 QEMU paths (`libxl__spawn_local_dm`, `device_model_qmp_cb`, `device_model_postconfig_*`, `kill_device_model_uid_*`) are not used for HVM qubes under Qubes defaults (Linux stubdomains + Qubes GUI).
- Three dom0-only functional bugs (outside the guest/stubdom threat model) are noted in `CHECKLIST.md` and `FINDINGS.md`: leaked `/local/domain/0/device-model/<dm_domid>/qmp-proxy-state` when `need_pvqemu == 0` (`X44-0223-02`), `kill_device_model_uid_child:3759` discarding `get_reaper_lock_and_uid` error `rc`, and `libxl__spawn_local_dm:3015-3026` XenStore transaction leak when `vm_path` is NULL.

## Model Record
- Source review, ledgering, bug-class checklist, duplicate/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant messages in session transcript; no refusal fallback triggered; no fix code or public prose written).
