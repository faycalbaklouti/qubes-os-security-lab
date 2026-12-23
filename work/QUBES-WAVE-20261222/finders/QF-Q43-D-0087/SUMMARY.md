# Audit Summary — Chunk Q43-D-0087

- **Chunk**: `Q43-D-0087` | tree `r43` | class `R43D`
- **Scope**: `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:1-830` (830 lines, 34 functions)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0087 LEDGER.tsv` -> `OK Q43-D-0087 rows=34` (exit `0`)

## Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 34 |
| `clean` | 25 |
| `lead` | 9 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence (`FINDINGS.md`: 3 distinct leads across 9 `lead` function rows)

### High Confidence (1)
- **LEAD Q43-D-0087-01** (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:478`, also touching `:219`, `:247`, `:411`, `:460`) — Unbounded `preload-dispvm-max` with low `memory` (`1` MiB) and missing `backup-restore-in-progress` guard triggers massive parallel `DispVM` creation in dom0 `qubesd` (CPU lockup, storage storm, orphaned domains on `create_on_disk` error, and 7-day system-wide `dispid` exhaustion) during `--paranoid-mode` backup restore (`85-admin-backup-restore.policy`) or from delegated `admin-local-rwx` qubes. **NEW; also present in `r44`.**

### Medium Confidence (2)
- **LEAD Q43-D-0087-02** (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181`, consumed at `:516-517`, `:567-576`) — `on_feature_pre_set_preload_dispvm_delay` accepts non-finite floats (`nan`, `inf`, `-inf`), causing `asyncio.sleep(abs(delay))` in `qubesd` to sleep indefinitely and leak immortal `asyncio` tasks (same sibling bug in `qubes/vm/adminvm.py:402-424`). **NEW; also present in `r44`.**
- **LEAD Q43-D-0087-03** (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:723`, also touching `:171`, `:685`) — Waiting preloaded disposables bypass template `prohibit-start` (via `request_preload()` + `QubesVM.start()` early return on `Paused` state), miss global/template dynamic default changes (`default_guivm`/`default_audiovm`/`default_kernel`/`default_netvm` and `TemplateVM` defaults because `is_preload_outdated()` compares live dynamic getters), and retain stale template features / `default_dispvm`. **Partially NEW (`prohibit-start` bypass + dynamic default blind spot) / partially known (`EXP-U7` tracker-only for general features & `default_dispvm`; `#11372` / `#1015` for stock `r43` firewall/tags); also present in `r44`.**

### Low Confidence (0)
- None.

## Notable Non-Security / Latent Observations (documented in `CHECKLIST.md`)
- `refresh_outdated_preload(skip_check=True)` (`dvmtemplate.py:696-713`): exhausts the un-filtered `self.dispvms` generator on line 709 so cleanup `tasks` on line 712 is empty (no caller passes `skip_check=True` in `r43`; fixed in `r44` commit `0127da52`).
- `on_feature_pre_set_preload_dispvm` (`dvmtemplate.py:324`): `getattr(self.app.domains[qube], "template")` lacks a `None` default (unreachable from guests due to `PROHIBITED_FEATURES`; fixed in `r44`).
- `request_preload` (`dvmtemplate.py:736`): `self.app.domains[item]` lacks a membership guard (`if item not in self.app.domains`).
