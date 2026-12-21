# Summary for XF44-0366 (Chunk X44-0366)

Chunk: `X44-0366` | tree `r44` | class `BOOT` (unchanged) | 1,185 lines | 61 functions
Files:
- `xen/common/zstd/huf_decompress.c:1-958` (28 functions, all `built=yes`)
- `xen/common/zstd/mem.h:1-153` (27 functions: 8 `built=yes`, 19 `built=no`)
- `xen/common/zstd/zstd_common.c:1-74` (6 functions, all `built=yes`)

## Counts

- Total functions reviewed: 61
- `unreachable` (boot-only `.init.text`, no guest/stubdom/driver-domain reach): 40
- `not-built` (unused `static inline` helpers in `mem.h`, `built=no`): 19
- `lead`: 2 (both `code-note`, not security)
- `clean`: 0
- Class changes: 0 (all 61 functions stay `BOOT`)

## Leads

- `X44-0366-01` (`xen/common/zstd/huf_decompress.c:273`, `HUF_decompress4X2_usingDTable_internal`) - `code-note` (not security), `defect: low`, `trigger under Qubes defaults: low`: missing `dstSize < 6` check lets `opStart4 = ostart + 3 * ((dstSize + 3) / 4)` exceed `oend` for `dstSize` in `{1, 2, 5}`, writing 1-2 bytes past `dst + dstSize`. Reachable via `ZSTD_decodeLiteralsBlock` (`set_repeat`, 4-stream) on a malformed dom0 kernel ZSTD image, but absorbed inside Xen's fixed 131,080-byte `dctx->litBuffer` and immediately zeroed.
- `X44-0366-02` (`xen/common/zstd/huf_decompress.c:733`, `HUF_decompress4X4_usingDTable_internal`) - `code-note` (not security), `defect: low`, `trigger under Qubes defaults: low`: same missing `dstSize < 6` check in the 4X4 decoder, with the same `dctx->litBuffer` masking in `ZSTD_decodeLiteralsBlock`.

Additional dead-code observation (not a lead): `ZSTD_stackAllocAll()` (`xen/common/zstd/zstd_common.c:50-55`) underflows `*size` if `ZSTD_PTR_ALIGN(stack->ptr) > stack->end`, but has zero callers anywhere in Xen or tools.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0366 LEDGER.tsv`: `OK X44-0366 rows=61`
- `LEDGER.times`: 61 lines in source order matching all 61 functions
- `FINDINGS.md` lead headers verified against `wave_status.py` `LEAD_RE` regex (`^## LEAD (\S+) \| ([^|:\s]+):(\d+) \|`)
- Upstream duplicate check against `/srv/qubes-lab/repos/xen` (`dev-qubes`), `r43`, `xsa-history.tsv`, and `/srv/qubes-lab/tracker` completed.

## Model Record (from session transcript)

- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0366--/2026-12-21T07-58-13-619Z_01a2979b-b473-7f97-8272-a2285b278007.jsonl`
- Model used for all steps (class verification, source review, mathematical/bounds checks, ledger generation, duplicate/variant checks, report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback occurred.
