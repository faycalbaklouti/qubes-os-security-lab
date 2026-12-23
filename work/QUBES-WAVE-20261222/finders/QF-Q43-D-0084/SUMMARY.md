# Audit Summary — Chunk Q43-D-0084

- **Chunk:** `Q43-D-0084` (`tree: r43`, `class: R43D`, `qubes-core-admin/qubes/vm/qubesvm.py:2083-2977`, 895 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0084 LEDGER.tsv` -> `OK Q43-D-0084 rows=32` (exit code `0`)

## Function Counts
| Metric | Count |
|---|---:|
| Total functions | 32 |
| `clean` | 29 |
| `lead` | 1 |
| `unreachable` | 2 |
| `not-built` | 0 |

Unreachable functions (0 non-test callers across `r43`, both removed in `r44`):
- `QubesVM.relative_path` (`qubesvm.py:2775-2782`)
- `QubesVM.get_pref_mem` (`qubesvm.py:2907-2925`) — shares the already-tracked `qmemman/algo.py` >=309-digit `OverflowError` (`ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`).

## Leads Grouped by Confidence

### High confidence (0)
- None.

### Medium confidence (1)
- **LEAD Q43-D-0084-01** (`qubes-core-admin/qubes/vm/qubesvm.py:2347`, `QubesVM.get_default_user`): Returns unvalidated `boot-mode.default-user.<bootmode>` feature values, bypassing `_setter_default_user` (`123-135`) and `on_property_pre_set_default_user` (`1257-1274`). Enables:
  - `:` protocol/command injection into `qrexec-daemon` `DEFAULT:` expansion -> `libqrexec/exec.c:550` -> `qrexec-agent.c:316` root shell execution inside the target qube for callers with `admin.vm.feature.Set` (`api/admin.py:1184`);
  - leading-`-` option injection into dom0's `qrexec-client` (`qubesvm.py:1902,1952`, missing `"--"`) from a StandaloneVM/TemplateVM via default-allowed `qubes.FeaturesRequest` (`ext/core_features.py:156-186`), where `"-h"` causes `qrexec-client` to print usage and exit `0` without running the service (no dom0 `-l` execution due to `optind >= argc` at `qrexec-client.c:258`).
  - Status: **NEW** (not in `history.tsv` or `ref/tracker/`); identical vulnerable code present in `r44`.

### Low confidence (0)
- None.

## Notable Non-Security Observations
- `QubesVM.update_qdb_netvm_entries` (`qubesvm.py:2848-2881`): does not remove stale `/qubes-ip6`, `/qubes-gateway6`, or `/qubes-secondary-dns` entries when switching a running VM from an IPv6-enabled or dual-DNS NetVM to a non-IPv6 or single-DNS NetVM (and `qubes/vm/mix/net.py:643-644` skips calling it when `netvm` becomes `None`). Functional/reliability bug; NetVM firewalls enforce IPv6/DNS isolation independently.
