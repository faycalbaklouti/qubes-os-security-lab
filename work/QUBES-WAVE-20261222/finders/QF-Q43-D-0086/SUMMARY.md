# Audit Summary: Q43-D-0086

- **Chunk:** `Q43-D-0086` (`r43`, class `R43D`)
- **Scope:** `qubes-core-admin/qubes/vm/templatevm.py:1-188`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 8 |
| `clean` | 8 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security leads were found in `qubes-core-admin/qubes/vm/templatevm.py:1-188`. See `CHECKLIST.md` and `FINDINGS.md` for per-class verification details, `r44` parity (`templatevm.py` differs only in a 1-line docstring at line 180), historical QSB/tracker duplicate checks, and three non-security dom0-only functional observations.
