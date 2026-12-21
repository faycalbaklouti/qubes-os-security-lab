# Summary — Lane XF44-0238 (Chunk X44-0238)

## Chunk
- Chunk ID: `X44-0238` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue)
- Files reviewed: `tools/libs/light/libxl_linux.c:1-371` (9 functions), `tools/libs/light/libxl_mem.c:1-659` (15 functions)
- `ledger_check.py`: `OK X44-0238 rows=24`

## Function Verdict Counts
- Total functions: 24
- `clean`: 22
- `lead`: 0
- `unreachable`: 2 (`libxl__local_dm_preexec_restrict`, `libxl_wait_for_memory_target`)
- `not-built`: 0

## Leads by Confidence
- None (0 leads).

## Key Conclusions
- Neither `libxl_linux.c` nor `libxl_mem.c` reads guest-writable, stubdom-writable, or driver-domain-writable XenStore nodes or QMP replies. `scope.tsv` lists both as class `G`, but both are functionally `D0` (dom0 / local-backend-only) under the Qubes OS threat model.
- Three clear dom0-only bugs in `libxl_mem.c` (uninitialized stack out-params on concurrent `domid == 0` init in `libxl__fill_dom0_memory_info` / `libxl__get_memory_target`, silent non-`EAGAIN` transaction commit failure in `libxl_set_memory_target`, and positive `rc = 1` error returns in `libxl_domain_setmaxmem`) are documented in `FINDINGS.md` as outside the threat model (not security leads).

## Model Attribution (from session transcript)
- Full source review, caller/permission verification, bug-class checklist, ledger, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns, no refusal fallbacks).
