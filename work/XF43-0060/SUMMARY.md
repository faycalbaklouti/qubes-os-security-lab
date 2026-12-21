# Summary — XF43-0060 (`X43-0060`: `xen/include/xen/pdx.h:1-251`)

## Scope
- Chunk: `X43-0060` (`r43`, Xen 4.19.6 + Qubes release4.3 patch queue rel 9)
- File: `xen/include/xen/pdx.h:1-251` (251 lines, 8 functions; no Qubes patches, no XSAs)
- `scope.tsv` check: `scope.tsv` lists this file as class `G` because `pdx_is_region_compressible` is inlined into class-`G` compile unit `xen/arch/x86/x86_64/mm.c`. Inspection shows its caller in `mm.c` (`mem_hotadd_check`) is only reachable via dom0-only `XENPF_mem_hotadd` (`xsm_platform_op(XSM_PRIV)`), while the other 3 compiled functions are `__init` boot-only in `xen/arch/x86/srat.c` and the 4 `CONFIG_PDX_COMPRESSION` functions are compiled out on x86. Only the header's preprocessor macros expand into guest-reachable compile units; all of those macros and their x86 call sites were checked in `CHECKLIST.md`.

## Counts
- functions: 8
- clean: 0
- lead: 0
- unreachable: 4 (`pdx_is_region_compressible`, `pdx_init_mask`, `pdx_region_mask`, `pfn_pdx_hole_setup`)
- not-built: 4 (`pfn_to_pdx`, `pdx_to_pfn`, `maddr_to_directmapoff`, `directmapoff_to_maddr`)

## Leads by confidence
- high: 0
- medium: 0
- low: 0

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X43-0060 LEDGER.tsv`: `OK X43-0060 rows=8`
- `LEDGER.times`: 8 sequential per-function UTC timestamps (`2026-12-21T05:58:53Z` to `2026-12-21T06:02:13Z`)
- Upstream / `r44` check: `r44` adds `CONFIG_PDX_OFFSET_COMPRESSION` (Xen 4.22.0), which is absent from `r43`.

## Model record (from session transcript)
- All steps (metadata inspection, source review of `xen/include/xen/pdx.h:1-251`, caller/XSM tracing, bug-class checklist a-l, `r44`/upstream comparison, `ledger_check.py` verification, and report authoring): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified in session transcript `PI_SESSION_FILE`, no refusal fallbacks occurred).
