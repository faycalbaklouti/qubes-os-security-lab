# Summary — XF44-0233 (`X44-0233`)

- Chunk: `X44-0233` (`tools/libs/light/libxl_internal.h:1269-2293`, tree `r44`, class `G`, 1,025 lines)
- `ledger_check.py`: `OK X44-0233 rows=19`

## Counts

| Metric | Count |
|---|---:|
| Functions | 19 |
| Clean | 15 |
| Lead | 0 |
| Unreachable | 1 |
| Not-built | 3 |

## Leads by confidence

None (0 leads).

## Reachability (`scope.tsv`) check

`scope.tsv` class `G` holds for this chunk because 10 built `libxl__json_object_{is,get}_*` helpers (`bool`, `string`, `integer`, `map`, `array`) run on QMP JSON replies from a stub domain QEMU and `libxl__ev_devstate_cancel` is invoked from `devstate_callback` on driver-domain/stubdomain backend XenStore state watches. Within the chunk, 3 functions are unused `static inline` (`built=no`: `libxl__ev_devstate_init`, `libxl__spawn_inuse`, `libxl__json_object_is_double`), 1 (`libxl__stubdomain_is_linux`) is dom0-only domain creation (`unreachable`), 3 built JSON helpers (`is_null`, `is_number`, `get_number`) are currently only inlined in `libxl_json.c` for dom0 JSON config parsing, and `libxl__stubdomain_is_linux_running` reads dom0-only `/libxl/<domid>/dm-version` (note the stale comment on `libxl_internal.h:2275` still referencing `/local/domain/$domid/dm-version`).

## Models used (from session transcript)

- Source audit, caller/input tracing, bug-class pass (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (100% of assistant turns in session transcript; no refusal fallbacks occurred).
