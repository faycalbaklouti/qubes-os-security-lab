# Summary: XF44-0223 (`X44-0223`, `tools/libs/light/libxl_dm.c:2392-3838`)

## Scope and Counts

- Chunk: `X44-0223` (`r44`, class `G`, `tools/libs/light/libxl_dm.c:2392-3838`, 1,447 lines)
- Total functions reviewed: `38` (all `built=yes`)
  - `clean`: `30`
  - `lead`: `1` (`spawn_qmp_proxy`, producing 2 leads)
  - `unreachable`: `7` (`libxl__query_qemu_backend`, `device_model_postconfig_vnc`, `device_model_postconfig_vnc_passwd`, `libxl__spawn_qemu_xenpv_backend`, `libxl__destroy_qemu_xenpv_backend`, `get_reaper_lock_and_uid`, `kill_device_model_uid_child`)
  - `not-built`: `0`
- `ledger_check.py`: `OK X44-0223 rows=38`
- `LEDGER.times`: 38 entries in exact source order (`2026-12-21T04:13:24Z` to `2026-12-21T04:19:50Z`)

## `scope.tsv` Reachability Check

`scope.tsv` notes that `libxl_dm.c` reads xenstore nodes writable by guests (`/local/domain/<id>/`), stub domains (`device-model/<id>/`), or driver domains, plus QMP replies. For chunk X44-0223 specifically:
- **Guest (`/local/domain/<id>/`)**: No function in lines 2392-3838 reads a guest-writable xenstore node; `/local/domain/<id>/image/*` and `/hvmloader/*` inherit `roperm` (`libxl_create.c:859-871`).
- **Stub domain (`device-model/<id>/`)**: Reached under Qubes defaults via `stubdom_xswait_cb` (`2605-2628`, reading stubdom-owned `/local/domain/<dm_domid>/device-model/<guest_domid>/state` under a non-resetting 30s timeout) and indirectly via `spawn_qmp_proxy` (`2393-2464`, attaching dom0 `vchan-socket-proxy` to stubdom-owned `qmp-vchan`).
- **Driver domain (`sys-net`, `sys-usb`)**: Reaches `stubdom_pvqemu_cb` (`2555-2576`) only through the `libxl__add_nics` multidev error status `rc`. `libxl__query_qemu_backend` (`3039-3057`) reads `<backend_id>/device-model/<domid>/backends` but is called only for QUSB (`libxl_usb.c:255`), which Qubes does not use.
- **QMP replies**: All QMP callbacks in this chunk (`device_model_probe_*`, `device_model_qmp_cb`, `device_model_postconfig_*`) belong solely to local dom0 QEMU (`libxl__spawn_local_dm`), not stubdomain QMP; under Qubes defaults (Linux stubdomains plus patches `0616`/`1003`) that local dom0 QEMU path does not run, and when enabled it runs prior to guest/stubdom unpause.

## Leads by Confidence

### Medium defect / Low trigger under Qubes defaults
1. **`X44-0223-01` (`tools/libs/light/libxl_dm.c:2412`, `spawn_qmp_proxy`)**: Compromised stubdomain can make `vchan-socket-proxy` exit early while the stubdomain remains alive, leaving a stale bare PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid` that `dm_destroy_cb` (`libxl_domain.c:1330-1332`) later signals with `kill(pid, SIGHUP)` as root without UID isolation or process-identity checks (`defect: medium`, `trigger under Qubes defaults: low` — early proxy exit is deterministically triggerable from any Qubes HVM stubdomain, while hitting an unrelated dom0 process requires blind PID wraparound across dom0 `pid_max`).
2. **`X44-0223-02` (`tools/libs/light/libxl_dm.c:2413`, `spawn_qmp_proxy` + Qubes patch `0616` at `:2504`)**: Dom0-only bug (not security / not attacker-triggered). Because Qubes patch `0616` suppresses dom0 pvqemu for Linux stubdomains, `libxl__dm_active(gc, dm_domid)` (`3794-3808`) returns `0` on stubdomain destruction, skipping `libxl__destroy_device_model` (`3512-3513`). Consequently `/local/domain/0/device-model/<dm_domid>/qmp-proxy-state = "running"` leaks permanently in XenStore for every HVM lifecycle and causes `qmp_proxy_confirm` (`2466-2478`) to detach prematurely if `dm_domid` is later reused (`defect: medium`, `trigger under Qubes defaults: low`).

## Minor Non-Security Notes (Not Leads)

- `kill_device_model_uid_child` (`libxl_dm.c:3714`): unconditionally resets `rc = 0` on success, discarding a non-zero error code from `get_reaper_lock_and_uid` (`3676`) contrary to the comment at `3672-3674`. Unreachable under Qubes defaults (`dm_restrict` local dom0 QEMU is not used).
- `device_model_postconfig_chardev` (`libxl_dm.c:3214`): `port = strtol(...)` does not check for negative values or `ERANGE` overflow, but parses only local dom0 QEMU QMP output before guest unpause (unused on Qubes defaults).

## Models Used

Recorded directly from session transcript (`PI_SESSION_FILE`):
- Source review, caller/input tracing, bug-class checklist, duplicate/variant checks, and report writing (all steps): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallback occurred).
- No submitted fix code or user-facing upstream prose was written (source review only).
