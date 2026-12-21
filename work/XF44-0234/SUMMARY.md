# Summary for XF44-0234 (Chunk X44-0234)

- Chunk: `X44-0234` | tree `r44` | class `G` | `tools/libs/light/libxl_internal.h:2294-3540` (1,247 lines)
- `ledger_check.py` result: `OK X44-0234 rows=4` (exit 0)

## Counts

- functions: 4
- clean: 0
- lead: 0
- unreachable: 4 (`libxl__device_disk_local_init`, `libxl__conversion_helper_inuse`, `libxl__stream_read_inuse`, `libxl__stream_write_inuse`)
- not-built: 0

## Leads by confidence

None (0 leads).

## Scope and reachability note

`scope.tsv` marks `tools/libs/light/libxl_internal.h` as class `G` because libxl `.c` files including it read guest-, stubdom-, or driver-domain-writable xenstore paths and QMP replies. That file-level note holds for the header as a whole and for the chunk's macros (`DEVICE_MODEL_XS_PATH`, `EGC_*`, `AO_*`, `STATE_AO_GC`) and structs used by guest-facing `.c` files, all of which were audited in `CHECKLIST.md`. However, all 4 compiled `static inline` functions in lines `2294-3540` belong exclusively to dom0-only bootloader (`libxl_bootloader.c`) or migration/save-restore/COLO/Remus paths (`libxl_convert_callout.c`, `libxl_stream_read.c`, `libxl_stream_write.c`) and are unreachable by any untrusted qube, stub domain, or driver domain under Qubes OS defaults.

## Models used (from session transcript)

Session transcript (`PI_SESSION_FILE`: `/root/.omo/agent/sessions/--srv-lanes-XF44-0234--/2026-12-21T04-24-16-144Z_01a296d7-d210-7c3b-8c83-16341173124f.jsonl`) ran exclusively on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), with no refusal fallbacks:

- Source review and caller tracing (all 1,247 lines and 4 functions): `ai-gateway/gemini/gemini-4-neon`
- Bug-class audit (`CHECKLIST.md` classes a-l, macros, XSA history): `ai-gateway/gemini/gemini-4-neon`
- Findings and summary notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon`
- Ledger verification (`ledger_check.py`): `ai-gateway/gemini/gemini-4-neon`
- Patch / external submission text / lab tests: none (source review only, 0 leads)
