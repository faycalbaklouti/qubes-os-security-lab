# Audit Summary — Chunk Q44-G-0138

- **Chunk:** `Q44-G-0138` (`tree r44`, class `G`, 642 lines)
- **Target:** `qubes-core-admin/qubes/vm/qubesvm.py:2845-3486`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0138 LEDGER.tsv` -> `OK Q44-G-0138 rows=25` (exit 0)

## Verdict Counts
- **Total functions:** 25
- **clean:** 25
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Non-Security Functional Notes (Out of Cross-Boundary Threat Model)
- `QubesVM.update_qdb_netvm_entries` (`qubesvm.py:3372-3377`): does not remove stale `/qubes-ip6` and `/qubes-gateway6` QubesDB keys when a running qube switches from an IPv6-enabled NetVM to an IPv4-only NetVM (and `qubes/vm/mix/net.py:639-640` returns before calling it when `netvm` is set to `None`). Dom0-triggered and non-default (`ipv6` feature disabled by default).
- `_clean_volume_config` (`qubesvm.py:3432-3442`): `common_attributes` omits `"ephemeral"` and `"revisions_to_keep"`, dropping manually configured non-default `volatile.ephemeral=True` when creating or cloning a VM with explicit `pool`/`pools` (`DispVM` with `ephemeral-storage` re-applies `ephemeral=True` on start at `dispvm.py:520,537`). Dom0/Admin-API only and non-default.
- `QubesVM.is_paused` (`qubesvm.py:3093`): reads `self._power_state == "Paused"` without calling `self.set_power_state()`, returning `False` if called before `get_power_state()` or a libvirt event after a `qubesd` restart with a paused domain. Dom0-only.
- `QubesVM.on_property_set_maxmem` (`qubesvm.py:3345`): returns early on `newvalue == 0` without clearing XenStore `memory/hotplug-max` on a running hotplug VM. Dom0-only.
- `QubesVM.get_mem` / `QubesVM.get_cputime` (`qubesvm.py:3125-3157`): known functional regressions from `QubesOS/qubes-core-admin#859` already documented in `ref/tracker/docs/audits/upstream-delta-2026-12-22.md` (R1 ms vs ns unit change, R3 `KeyError` on `{'name': None}` cache entry, R4 brief `0` memory on newly started qube).
