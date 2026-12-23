# Audit Summary: Q44-S-0017

- Chunk: `Q44-S-0017`
- Tree: `r44` (comparison tree `r43` identical for both files)
- Class: `S`
- Files:
  - `qubes-core-admin/linux/aux-tools/fix-dir-perms.sh` (lines 1-18, 1 function)
  - `qubes-core-admin/linux/aux-tools/startup-misc.sh` (lines 1-88, 2 functions)
- Total lines: 106
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- Ledger check: `OK Q44-S-0017 rows=3` (exit 0)

## Counts

| Metric | Count |
| --- | ---: |
| Functions audited | 3 |
| Clean | 3 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

No cross-boundary security leads were found. Both scripts execute strictly in dom0 as root (at boot via `qubes-core.service` before VMs start, and `fix-dir-perms.sh` also via `%triggerin -- xen-runtime`) with no guest-controlled inputs under Qubes OS defaults.
