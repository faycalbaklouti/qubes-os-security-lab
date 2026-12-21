# Summary — XF44-0239 (`X44-0239`, `tools/libs/light/libxl_nic.c:1-566`, tree `r44`)

## Function Counts

- **Total functions**: 20
- **clean**: 17
- **lead**: 3 (`libxl__device_nic_add`, `libxl_device_nic_destroy`, `libxl_device_nic_remove` — all part of 1 defect lead, `X44-0239-01`)
- **unreachable**: 0
- **not-built**: 0
- **Distinct leads in `FINDINGS.md`**: 1
- **Gate check**: `python3 /srv/lanes/xenwave/ledger_check.py X44-0239 LEDGER.tsv` -> `OK X44-0239 rows=20`

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- **`X44-0239-01`** (`tools/libs/light/libxl_nic.c:551`, also `libxl_nic.c:271-276`): NIC hot-remove (`libxl_device_nic_remove` / `libxl_device_nic_destroy`) and hot-add (`libxl__device_nic_add`) operate only on `guest_domid` and ignore the HVM stubdomain's mirrored vif created by `libxl_dm.c:1842-1859, 2546`. Any HVM qube that keeps its emulated NIC active (non-PV-net OS such as Windows without QWT, or a compromised Linux HVM kernel that skips `xen_emul_unplug`) retains live network access through the old NetVM even after `qvm-prefs <hvm> netvm ''` or switching `netvm`.
  - **Duplicate status**: duplicate of `QubesOS/qubes-issues#6829` (and `#10459`, `#10574`), previously investigated in `IF10-gemrev` and `RESUBMIT-V3-core-admin-1029` (`proof-for-publish/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/`). Still unfixed in `r44` (Xen 4.22.0 + `main`), `r43` (Xen 4.19.6 + `release4.3`, byte-identical file), and newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`). No PR, issue, or mail queued.

## Non-Security dom0-Only Bugs Noted

Two clear dom0-only defects (not attacker-triggerable under the threat model) were observed:
1. `libxl_mac_to_device_nic` (`tools/libs/light/libxl_nic.c:20-54`): `GC_INIT(ctx)` at line 23 has no matching `GC_FREE` on any return path (lines 30, 34, 53), leaking `gc` allocations on every call (including inside long-lived `virtxend` during `libxlDomainDetachNetDevice()`).
2. `libxl__device_nic_set_devids` (`tools/libs/light/libxl_nic.c:514-543`): `size_t last_devid = -1;` (line 519) compared against signed `int devid` (line 533) is always false, causing auto-assigned `devid` values (`++last_devid` wrapping to `0`) to collide with explicit `devid >= 0` entries in the same dom0 `d_config->nics` array.

## `scope.tsv` Reachability Check

`scope.tsv` lists the generic libxl note ("reads xenstore nodes a guest, a stub domain (`device-model/<id>/`) or a driver-domain backend can write, or QMP replies"). In `tools/libs/light/libxl_nic.c`:
- Neither stubdomain `device-model/<id>/` nodes, nor driver-domain backend paths, nor QMP replies are read anywhere in the file. Every XenStore read outside `libxl_device_nic_getinfo` uses dom0-only `/libxl/<domid>/device/vif/...` (`XS_PERM_NONE` for dom0).
- Only `libxl_device_nic_getinfo` (lines 471-478) reads guest-writable frontend XenStore keys (`state`, `event-channel`, `tx-ring-ref`, `rx-ring-ref`), parsing them safely via `strtoul` into display-only `int` fields for `xl network-list`.
- Class `G` remains appropriate because of `libxl_device_nic_getinfo` and the HVM guest/stubdomain interaction on NIC detach (`X44-0239-01`).

## Model Record (from session transcript)

- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks).
- **Steps performed by `ai-gateway/gemini/gemini-4-neon`**: source review of all 20 functions in `tools/libs/light/libxl_nic.c:1-566`, caller/permission tracing, incremental `LEDGER.tsv`/`LEDGER.times` recording, 12-class bug checklist (`CHECKLIST.md`), XSA-403 completeness audit, duplicate/r43/variant checks (`FINDINGS.md`), and `ledger_check.py` validation. No fix code, PR text, issue text, or public prose was written.
