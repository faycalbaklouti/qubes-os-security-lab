# Audit Summary: Chunk Q44-G-0104

- **Chunk**: `Q44-G-0104` | tree `r44` | class `G` | `qubes-core-admin/qubes/api/admin.py:893-1786` (894 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0104 LEDGER.tsv` -> `OK Q44-G-0104 rows=34` (exit `0`)

## Function Counts

- **Total functions audited**: `34`
- **clean**: `29`
- **lead**: `5` (`QubesAdminAPI.events`, `QubesAdminAPI._get_template_feature_options`, `QubesAdminAPI.vm_feature_checkwithtemplate`, `QubesAdminAPI.vm_feature_checkwithtpladminvm`, `QubesAdminAPI.vm_feature_set`)
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence (4 distinct leads across 5 lead functions)

### High Confidence (3)

1. **`LEAD Q44-G-0104-01`** (`qubes-core-admin/qubes/api/admin.py:1349`, **NEW** in `qubes-core-admin`, also in `r43`): `QubesAdminAPI.events` wires `QubesMgmtEventsDispatcher.vm_handler` -> `QubesDaemonProtocol.send_event` with no exception isolation when serializing `device-added:block`, allowing any unprivileged guest to trigger an uncaught `RecursionError` in dom0 `qubesd` via a self-parent `/qubes-block-devices/<dev>/parent` QubesDB cycle in `BlockDevice.device_id` (`qubes/ext/block.py:271-287`), aborting event delivery and `devices_cache` updates and breaking block device listing (`qvm-block` / `qui-devices`) for that VM.
2. **`LEAD Q44-G-0104-02`** (`qubes-core-admin/qubes/api/admin.py:1349`, **already reported** as open PR `QubesOS/qubes-core-admin#1022`, unpatched in `r44` and `r43`): `QubesAdminAPI.events` forwards unfiltered `features-request` events containing the full `untrusted_features` dict from `qubes.FeaturesRequest`, allowing any unprivileged guest under default policy to kill dom0 `qvm-start-daemon` and `qui-*` widgets with `asyncio.LimitOverrunError` (>64 KiB field).
3. **`LEAD Q44-G-0104-03`** (`qubes-core-admin/qubes/api/admin.py:1425`, **already reported** as open issue `QubesOS/qubes-issues#11374` / PR `QubesOS/qubes-core-admin#1017`, unpatched in `r44`, not in `r43`): `QubesAdminAPI._get_template_feature_options`, `vm_feature_checkwithtemplate`, and `vm_feature_checkwithtpladminvm` silently ignore unknown `+option` suffixes (and accept empty feature names), bypassing per-feature qrexec deny rules via `+<feature>+<arbitrary>` when a fallback wildcard allow exists.

### Medium Confidence (1)

1. **`LEAD Q44-G-0104-04`** (`qubes-core-admin/qubes/api/admin.py:1534`, **partially reported / unpatched upstream** with new sinks `qemu-extra-args` and `input-dom0-proxy`, also in `r43`): Under shipped `85-admin-backup-restore.policy:18` (`admin.vm.feature.Set *`), `QubesAdminAPI.vm_feature_set` and `AdminExtension.PROHIBITED_FEATURES` permit a compromised paranoid-backup-restore disposable (`@tag:backup-restore-mgmt`) to set privileged features (`preload-dispvm-max`, `tag-created-vm-with`, `set-created-guivm`, `qemu-extra-args`, `input-dom0-proxy`, `internal`) on restored qubes, enabling restore-time preload churn, automatic post-reboot execution of the restored qube's private volume via `qubes-preload-dispvm.service` even with `autostart=False`, stubdomain QEMU cmdline injection, and dom0 `qubes-input-trigger --all --dom0` execution on start.

### Low Confidence (0)

None.
