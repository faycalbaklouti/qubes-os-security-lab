# Audit Summary — Chunk Q44-S-0003

- **Chunk**: `Q44-S-0003` (`r44`, class `S`, `qubes-gui-daemon/gui-daemon/qubes-localgroup.sh:1-3`)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0003 LEDGER.tsv` -> `OK Q44-S-0003 rows=1` (exit `0`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Functions | 1 |
| Clean | 1 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

- **High**: 0
- **Medium**: 0
- **Low**: 0

## Conclusion

`qubes-gui-daemon/gui-daemon/qubes-localgroup.sh:1-3` is a 3-line local dom0/GuiVM X11 login script (`xhost +si:localgroup:qubes`) with no untrusted cross-boundary inputs and no security defects under the Qubes OS threat model. It is byte-identical between `r43` and `r44`. Two minor non-security local shell defects (non-POSIX `>& /dev/null` bashism under `#!/bin/sh`, SC3021, and unqualified `xhost` lookup after `[ -x /usr/bin/xhost ]`) are noted in `CHECKLIST.md` and `FINDINGS.md`.
