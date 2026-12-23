# Audit Summary: Q44-G-0125

- **Chunk:** `Q44-G-0125` (`r44`, class `G`, `qubes-core-admin/qubes/storage/zfs.py:892-1789`, 898 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger check:** `OK Q44-G-0125 rows=36` (exit code `0`)

## Function Counts

| Category | Count |
| --- | ---: |
| Total functions | 36 |
| `clean` | 33 |
| `lead` | 0 |
| `unreachable` | 3 |
| `not-built` | 0 |

Unreachable functions (zero callers in `r44`, including tests):
- `ZFSAccessor.rename_snapshot_async` (`zfs.py:1354-1369`)
- `ZFSAccessor.get_volume_size_async` (`zfs.py:1461-1474`)
- `ZFSAccessor.get_volume_creation_async` (`zfs.py:1757-1772`)

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security leads were found under Qubes OS defaults. Five dom0-only functional/reliability observations (non-security) are recorded in `CHECKLIST.md` and `FINDINGS.md`.
