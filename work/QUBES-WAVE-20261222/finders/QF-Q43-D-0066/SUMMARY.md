# Audit Summary — Chunk Q43-D-0066

- **Chunk:** `Q43-D-0066` (`tree: r43`, `class: R43D`)
- **File:** `qubes-core-admin/qubes/storage/callback.py:1-681`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger check:** `OK Q43-D-0066 rows=60` (exit 0)

## Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 60 |
| `clean` | 59 |
| `lead` | 0 |
| `unreachable` | 1 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security leads were found. The single `unreachable` row is `UnhandledSignalException.__init__` (`callback.py:36-40`), a dead exception class with zero references across the `r43` tree (removed in `r44`, which is the entire `r43` vs `r44` delta for `qubes/storage/callback.py`).
