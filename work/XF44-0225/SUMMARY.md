# Summary: XF44-0225 (Chunk X44-0225)

Target: `tools/libs/light/libxl_dom.c:1466-1535` (tree `r44`, class `G`, 70 lines).

## Counts

- functions: 2
- clean: 1 (`libxl__domain_set_paging_mempool_size`)
- lead: 0
- unreachable: 1 (`libxl_userdata_unlink`)
- not-built: 0

## Leads by confidence

- high: 0
- medium: 0
- low: 0

## Notes

- `ledger_check.py X44-0225 LEDGER.tsv`: `OK X44-0225 rows=2`
- `scope.tsv` reachability check: file-level class `G` reflects earlier xenstore-reading functions in `libxl_dom.c` (`X44-0224`); both functions in `X44-0225` are dom0-only and read neither xenstore nor QMP replies.
- `r43` comparison: `r43` (`1444-1513`) is identical to `r44` (`1466-1535`).
- No proof folders or judge queue items generated (source review only, 0 leads).

## Model record (from session transcript)

- Source review, caller/input tracing, bug-class checklist, XSA history / `r43` comparison, and ledger validation: `ai-gateway/gemini/gemini-4-neon` (`xhigh`). No refusal fallback occurred.
