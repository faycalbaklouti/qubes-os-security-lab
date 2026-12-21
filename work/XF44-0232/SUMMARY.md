# Summary: XF44-0232 (Chunk X44-0232)

- Chunk: `X44-0232` (`tools/libs/light/libxl_internal.h:1-1268`, tree `r44`, class `G`, priority `G11 dom0 tools`)
- Ledger gate: `OK X44-0232 rows=14` (exit 0 on both `aws2` and `aws`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 14 |
| clean | 12 |
| lead | 0 |
| unreachable | 0 |
| not-built | 2 |

Not-built functions (`built=no` in DWARF, zero callers anywhere in `r44`):
- `libxl__ao_abortable_isregistered` (`tools/libs/light/libxl_internal.h:282-283`)
- `libxl__ev_evtchn_iswaiting` (`tools/libs/light/libxl_internal.h:1232-1233`)

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

No leads were found in chunk `X44-0232`. All 14 `static inline` functions in lines 1-1268 are one-line dom0-internal initializers, getters, or sentinel predicates operating strictly on dom0-owned structs, and all macros (`DIV_ROUNDUP`, `pfn_to_paddr`, `PCI_DEVFN`/`PCI_SLOT`/`PCI_FUNC`, `QEMU_BACKEND`, `ACCUMULATE_RC`, `QMP_PARAMETERS_SPRINTF`, `LIBXL__LOG*`, `LIBXL_INIT_GC`) and struct definitions were checked across their callers and against the 6 XSAs in `xsa-history.tsv`.

One latent API-contract detail was examined and cleared: `libxl__ev_xswatch_init` (lines 1196-1197) clears only `slotnum = -1` without zeroing `path`, while `libxl__ev_xswatch_deregister` (`libxl_event.c:866`, outside this chunk) calls `free(w->path)` unconditionally. Every caller of `libxl__ev_xswatch_init` in `r44` zero-allocates the enclosing struct (`GCNEW`/`libxl__zalloc` or `calloc`), so `w->path` is always `NULL` on all existing paths and no untrusted domain can trigger an uninitialized free.

## `scope.tsv` Reachability Check

`scope.tsv` marks `tools/libs/light/libxl_internal.h` as class `G` because `libxl_*.c` files reading guest/stubdom/driver-domain xenstore nodes and QMP replies include it and compile 12 of the 14 inline helpers in this chunk. Lines 1-1268 themselves do not read xenstore, QMP, or guest memory; they only provide dom0-internal state helpers, macros, constants, struct definitions, and prototypes.

## Models Used (from Session Transcript)

All steps were performed solely by `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; zero refusal fallbacks):
- Source audit and caller tracing (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon`
- Bug-class checklist, macro caller audit, and XSA history review (`CHECKLIST.md`, `FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon`
- Ledger gate verification and lane summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon`

## Deliverables

Written to `/srv/qubes-lab/runs/completion-20261212/XF44-0232/` on `aws` (and `/srv/lanes/XF44-0232/` on `aws2`):
- `LEDGER.tsv`
- `LEDGER.times`
- `CHECKLIST.md`
- `FINDINGS.md`
- `SUMMARY.md`
- `STATUS`

No `proof-for-publish/` folders (source review only, 0 leads).
