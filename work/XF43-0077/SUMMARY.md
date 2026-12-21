# Summary: XF43-0077 (Chunk X43-0077)

- **Chunk:** `X43-0077` | tree `r43` | class `G` | `tools/libs/light/libxl_internal.h:2345-3591` (1,247 lines)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0077 LEDGER.tsv` -> `OK X43-0077 rows=4` (exit 0)

## Counts

- **Functions:** 4
- **clean:** 0
- **lead:** 0
- **unreachable:** 4 (`libxl__device_disk_local_init`, `libxl__conversion_helper_inuse`, `libxl__stream_read_inuse`, `libxl__stream_write_inuse`)
- **not-built:** 0

## Leads by Confidence

None (0 leads).

## `scope.tsv` Reachability Check

`scope.tsv` classifies `tools/libs/light/libxl_internal.h` as `G` (header whose inline functions are used by guest-facing libxl compile units; chunk lines 2346-2558 also define `DEVICE_MODEL_XS_PATH` and the `EGC_*`/`AO_*` macros used across device-model and device-management code). However, none of the 4 compiled inline functions in chunk `X43-0077` are reachable by an untrusted qube, stub domain, or driver domain under Qubes OS defaults: `libxl__device_disk_local_init` is called only by dom0's `libxl__bootloader_run` (`libxl_bootloader.c:473`, skipped when HVM or when `info->bootloader == NULL`), and the three `*_inuse` predicates are called only by dom0 domain save/restore/migration and COLO/Remus code (`libxl_convert_callout.c`, `libxl_stream_read.c`, `libxl_stream_write.c`) that Qubes OS never uses (`tools-selection.tsv` excludes all four caller files).

## Model Record (from session transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF43-0077--/2026-12-21T06-12-56-484Z_01a2973b-5023-7035-8c75-f6353db0fa64.jsonl`): every assistant turn ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), with no refusal fallbacks.

- **Metadata inspection & sequential code reading (`tools/libs/light/libxl_internal.h:2345-3591`):** `ai-gateway/gemini/gemini-4-neon`
- **Caller/input tracing & `LEDGER.tsv` / `LEDGER.times` recording:** `ai-gateway/gemini/gemini-4-neon`
- **Bug-class pass (`a`-`l`), XSA history review, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`:** `ai-gateway/gemini/gemini-4-neon`
- **Ledger verification (`ledger_check.py`):** `ai-gateway/gemini/gemini-4-neon`
