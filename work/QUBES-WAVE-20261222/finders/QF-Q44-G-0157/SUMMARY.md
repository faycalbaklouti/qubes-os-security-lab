# Audit Summary — Chunk Q44-G-0157

- **Chunk**: `Q44-G-0157` (`r44`, class `G`, `qubes-core-agent-linux/qubes-rpc/post-install.d/*.sh`, 6 files, 216 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0157 LEDGER.tsv` -> `OK Q44-G-0157 rows=7` (exit `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 7 |
| clean | 7 |
| lead | 0 |
| unreachable | 0 |
| not-built | 0 |

## Leads by Confidence

- **high**: 0
- **medium**: 0
- **low**: 0

No cross-boundary security leads were found. All 6 scripts run as `root` inside the guest VM under `/etc/qubes-rpc/qubes.PostInstall` (default-deny for peer qubes in `90-default.policy`), read only local guest system state, and send feature/appmenu advertisements to dom0 where dom0 validates them as untrusted guest input.
