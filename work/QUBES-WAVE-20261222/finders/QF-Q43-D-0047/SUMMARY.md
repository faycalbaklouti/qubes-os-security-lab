# Audit Summary: Q43-D-0047

- Chunk: `Q43-D-0047` (tree `r43`, class `R43D`)
- Files audited: `qubes-core-admin/qubes/events.py:1-247`, `qubes-core-admin/qubes/exc.py:1-324` (571 lines)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- Mechanical gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0047 LEDGER.tsv` -> `OK Q43-D-0047 rows=37` (exit 0)

## Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 37 |
| `clean` | 33 |
| `lead` | 0 |
| `unreachable` | 4 |
| `not-built` | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

No cross-boundary security leads were found in chunk `Q43-D-0047`. Four unused exception constructors (`QubesVMNotSuspendedError.__init__`, `QubesNoTemplateError.__init__`, `QubesNotImplementedError.__init__`, `BackupCancelledError.__init__`) have zero callers anywhere in `r43` and were classified `unreachable`.
