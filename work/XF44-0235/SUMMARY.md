# Summary: XF44-0235 (`X44-0235`)

## Chunk
- Chunk ID: `X44-0235`
- Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue)
- File and range: `tools/libs/light/libxl_internal.h:3541-4857` (1,317 lines, class `G`, priority `G11 dom0 tools`)
- Qubes patches touching this chunk: `0610` (line 3581: `dm_dsps`/`parent_dsps` fields in `libxl__domain_suspend_state`), `1014` (lines 4812-4813: `libxl__is_insecure_pv_passthrough_enabled` declaration)

## Counts
- Functions reviewed: 20
- `clean`: 19
- `lead`: 0
- `unreachable`: 1 (`libxl__save_helper_inuse`, dom0 save/restore stream helper unused and unreachable by untrusted domains under Qubes OS defaults)
- `not-built`: 0

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0

## Verification
- `ledger_check.py X44-0235 LEDGER.tsv`: `OK X44-0235 rows=20`
- `LEDGER.times`: 20 sequential UTC timestamps recorded incrementally as each function was read and audited in source order.
- `scope.tsv` check: file-level `G` class is inherited from `libxl_*.c` compilation units; within lines 3541-4857 itself, none of the 20 inline functions parse guest/stubdom/driver-domain xenstore or QMP data (see `FINDINGS.md`).

## Model record (from session transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0235--/2026-12-21T04-24-19-992Z_01a296d7-e118-78c2-bb49-4030747a04e8.jsonl`
- Configured and actual model across all steps: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`); 0 refusal fallbacks.
- Steps performed by `ai-gateway/gemini/gemini-4-neon:xhigh`:
  - Metadata inspection (`chunks.tsv`, `chunks/X44-0235.tsv`, `scope.tsv`, `xsa-history.tsv`, `meta/r44/patches.tsv`, `meta/r44/patch-lines.json`)
  - Sequential line-by-line reading of `tools/libs/light/libxl_internal.h:3541-4857` in <=200-line slices
  - Caller and input tracing (`xenidx.py callers`, `grep`, caller source inspection in `r44`) and incremental recording of `LEDGER.tsv` + `LEDGER.times`
  - Bug-class pass (`a` through `l`) across all 20 inline functions, macros, and XSA history (`XSA-57`, `XSA-175`, `XSA-258`, `XSA-368`, `XSA-409`, `XSA-443`)
  - `r43` comparison and deliverable authoring (`CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`)
  - Validation via `ledger_check.py`
