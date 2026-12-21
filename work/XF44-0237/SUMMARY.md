# Summary — Lane XF44-0237 (Chunk X44-0237)

- Chunk: `X44-0237` (`tools/libs/light/libxl_json.c:1487-1745`, tree `r44`, class `G`, priority `G11 dom0 tools`)
- `ledger_check.py`: `OK X44-0237 rows=11`

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 11 | — |
| `clean` | 7 | `libxl__object_to_json`, `libxl__uint64_gen_json`, `libxl__object_from_json`, `libxl__int_parse_json`, `libxl__uint8_parse_json`, `libxl__uint16_parse_json`, `libxl__uint32_parse_json` |
| `lead` | 1 | `libxl__json_object_to_json` |
| `unreachable` | 1 | `libxl__uint64_parse_json` |
| `not-built` | 2 | `libxl__uint64_gen_jso`, `libxl__int_gen_jso` (`#ifdef HAVE_LIBJSONC`) |

## Leads by Confidence

### Medium defect / High trigger under Qubes defaults
- **`X44-0237-01`** (`tools/libs/light/libxl_json.c:1565`, `libxl__json_object_to_json`): Sole caller is the `JSON(o)` logging macro (`libxl_internal.h:2272-2273`), invoked on untrusted QMP JSON replies from QEMU in a PV64 Linux stub domain (`libxl_qmp.c:1805,1814,1832,1843`, `libxl_dm.c:3107,3253,3317`, `libxl_pci.c:1287`). Allocates yajl with `yajl_gen_beautify = 1` (4 spaces per depth level, up to `YAJL_MAX_DEPTH = 128`) without a length cap (amplifying a single `< 1 MiB` QMP message to ~250-350 MiB across `yajl_gen`, `libxl__strndup`, and `libxl__logv` `vasprintf` + log output) and copies via abort-on-OOM `libxl__strndup()` (`libxl_internal.c:198` -> `abort()`), terminating dom0 `libvirtd`/`virtxend` on allocation failure even though `JSON(o)` already handles `NULL`. Same yajl code is present in `r43` (`libxl_json.c:1021-1051`) and unfixed in upstream `dev-qubes` (`119f9b8f47`).

## Scope Note Check (`scope.tsv`)
- Class `G` is accurate for `libxl_json.c` and chunk `X44-0237` because `libxl__json_object_to_json` handles untrusted QMP replies from HVM Linux stubdomains (`sys-net`, `sys-usb`, HVM qubes).
- The `scope.tsv` note ("QMP client and JSON parser for replies from QEMU in the stub domain") is slightly imprecise for this chunk: `libxl_json.c` is the JSON helper library (not the QMP client), and 8 of the 11 functions in `X44-0237` belong solely to dom0-owned libxl IDL `*_to_json` / `*_from_json` serialization/parsing (with 2 more unbuilt under `HAVE_LIBYAJL`).
- One clear dom0-only bug (not a security lead under the threat model) was noted in `libxl__uint64_parse_json` (`1727-1732`): `JSON_NUMBER` `strtoull(s, NULL, 10)` accepts negative numbers `< LLONG_MIN` (wrapping modulo `2^64`), ignores trailing float/exponent text, and fails to restore `errno` on `ERANGE`.

## Model Record (from session transcript)
- All steps (metadata inspection, per-function source audit, bug-class checklist, duplicate/r43/variant checks, and report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session `01a296d7-fe49-7912-9427-0567174080fd`, no refusal fallbacks).
- No fix code, PR/issue prose, or external posts were written (source review only).
