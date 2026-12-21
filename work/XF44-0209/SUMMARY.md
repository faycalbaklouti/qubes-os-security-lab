# Summary — XF44-0209 (Chunk X44-0209, tree r44)

## Counts
- Functions reviewed: 37 (across 10 header files, 1,248 lines)
- Clean: 16
- Lead: 0
- Unreachable: 14
- Not-built: 7

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0
- Total leads: 0

## Gate verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0209 LEDGER.tsv`: `OK X44-0209 rows=37` (exit 0).
- `LEDGER.times`: 37 timestamped entries recorded in source order.

## scope.tsv reachability notes
Three headers classified as `G` in `scope.tsv` are not reachable by untrusted HVM/PVH qubes, stub domains, or driver domains under Qubes OS defaults:
- `xen/include/xen/sort.h`: BOOT-only (`sort_exception_table` is `__init` when `CONFIG_LIVEPATCH=n`, and `pfn_pdx_compression_setup` is `__init`).
- `xen/include/xen/suspend.h`: D0-only and an empty no-op stub on x86 (`domain_resume` is only reached via `XEN_DOMCTL_resumedomain` and `XEN_DOMCTL_soft_reset*` behind `xsm_domctl(XSM_PRIV)`).
- `xen/include/xen/unaligned.h`: BOOT/D0-only (9 built functions called only from `__init` decompressors including `xxhash64` -> `unzstd`, or `sha2-256` -> AMD microcode update behind `xsm_platform_op(XSM_PRIV)`; 3 functions `not-built`).

## Model record (from session transcript)
- Model ran on: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; zero refusal fallbacks).
- Per-step models:
  - Source reading, caller/input tracing, and ledger construction: `ai-gateway/gemini/gemini-4-neon`
  - Bug-class checklist review and XSA history re-check: `ai-gateway/gemini/gemini-4-neon`
  - Internal lane notes (`CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon`
  - Patching / public prose / lab testing: none (source-review-only lane with 0 leads)
