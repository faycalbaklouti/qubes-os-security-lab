# Summary: XF44-0093 (Chunk X44-0093)

- **Chunk:** `X44-0093` | tree `r44` | class `G` | `xen/arch/x86/include/asm/grant_table.h:1-69`
- **Scope note check:** `scope.tsv` class `G` ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends") is accurate; all 3 inline functions and the file's macros are reached by HVM/PVH qubes, PV64 stub domains, and driver domains through `do_grant_table_op()`.
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0093 LEDGER.tsv` -> `OK X44-0093 rows=3`.

## Counts

| Metric | Count |
|---|---:|
| functions | 3 |
| clean | 3 |
| lead | 0 |
| unreachable | 0 |
| not-built | 0 |

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

No leads found. All three inline functions (`create_grant_host_mapping`, `replace_grant_host_mapping`, `gnttab_clear_flags`) and all surrounding macros in lines 1-69 are clean.

## Models used

- Source review, caller/callee tracing, bug-class audit (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant turns in this session's transcript, zero refusal fallbacks).
