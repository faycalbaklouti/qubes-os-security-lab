# Summary — XF44-0236 (Chunk `X44-0236`, `tools/libs/light/libxl_json.c:1-1486`, tree `r44`)

## Function Counts

| Metric | Count |
|---|---:|
| Total functions in chunk | 55 |
| `clean` | 14 |
| `lead` (rows in `LEDGER.tsv`) | 5 |
| `unreachable` | 22 |
| `not-built` | 14 |
| Distinct leads in `FINDINGS.md` | 3 |

Note: the 5 `lead` rows in `LEDGER.tsv` map to 3 distinct defects (`libxl__json_parse` + `libxl__json_object_alloc` -> `X44-0236-01`; `libxl__json_object_to_yajl_gen` -> `X44-0236-02`; `is_decimal` + `json_callback_number` -> `X44-0236-03`).

## `scope.tsv` Reachability Check

`scope.tsv` classifies `tools/libs/light/libxl_json.c` as class `G` with reachability note: `"QMP client and JSON parser for replies from QEMU in the stub domain"`.

- **Class `G` is correct:** under Qubes OS defaults, HVM domains (`sys-net`, `sys-usb`, and user HVM qubes) run QEMU in a PV64 Linux stub domain (`linux-stubdom = True` in `qubes-core-admin/templates/libvirt/xen.xml:196`) whose QMP channel is proxied to dom0 over vchan via `vchan-socket-proxy` (`tools/libs/light/libxl_dm.c:2393`). Compromised QEMU in any HVM stub domain directly reaches the JSON parser, AST lookup helpers, and JSON error-log serializer in `libxl_json.c`.
- **Two refinements to the reachability note:**
  1. `libxl_json.c` is the JSON parser/AST/serializer library, not the QMP client itself (`libxl_qmp.c` is the QMP client). Only 19 of the 55 functions in lines 1–1486 are reachable from stubdom QEMU QMP messages (through `libxl_qmp.c`, `libxl_dm.c`, `libxl_disk.c`, `libxl_domain.c`, and `libxl_pci.c`).
  2. The other 36 functions in this chunk are not guest-reachable: 14 are `not-built` (`#ifdef HAVE_LIBJSONC` / `USE_LIBJSONC_*`, disabled in Qubes r44 which builds with `yajl-devel` / `HAVE_LIBYAJL`), 21 are `unreachable` dom0-only IDL serializers/deserializers and YAJL status strings invoked only on root-owned dom0 `libxl-json` userdata or `xl` CLI, and 1 (`libxl__json_object_free`) is a `_hidden` function with zero non-recursive callers anywhere in `r44`.
  3. Default PVH AppVMs have no QEMU device model and do not reach this file.

## Leads by Confidence

| Lead ID | Location | Defect rating | Trigger under Qubes defaults | Summary |
|---|---|---:|---:|---|
| `X44-0236-01` | `tools/libs/light/libxl_json.c:1379` (and `:724-742`) | high | high | Unbounded per-token `gc` allocations on `ao->gc` in `libxl__json_parse` / `libxl__json_object_alloc` trigger O(N^2) `libxl__ptr_add` linear-scan CPU hang under `CTX_LOCK` (~5.45e11 iterations per 1 MiB message) and unbounded `ao->gc` memory growth across ignored QMP events until `abort()`; plus unchecked `libxl__yajl_alloc` NULL. |
| `X44-0236-02` | `tools/libs/light/libxl_json.c:991` | high | high | `libxl__json_object_to_yajl_gen` (called via `JSON(resp)` -> `libxl__json_object_to_json` with `yajl_gen_beautify = 1`) has no output cap, expanding a 1 MiB depth-126 QMP reply ~253x (~252 MiB string, >500 MiB peak RAM + 252 MiB log line in `libxl__logv`) under `CTX_LOCK`. |
| `X44-0236-03` | `tools/libs/light/libxl_json.c:1114` (and `:1096-1150`) | high | high | `json_callback_number` and `is_decimal` miss negative double overflow `-HUGE_VAL` (storing `-INFINITY` in `JSON_DOUBLE`, breaking `yajl_gen_double` and suppressing `JSON(resp)` logs), omit `errno = 0` before `strtod`/`strtoll`, misparse exponent integers (`1e5` -> `1`), and truncate `size_t` `len` to `unsigned`. (Low security impact: log suppression / wrong number parsing only.) |

All three leads are present identically in `r43` (Xen 4.19.6 / Qubes OS 4.3) and remain unfixed in newest upstream `QubesOS/xen` (`119f9b8f47`, 4.23-unstable), with no prior XSA or tracker duplicates.

## Model Record

All steps in this session were performed by a single model with no refusal fallbacks:
- Source review & per-function ledger (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Bug-class audit (`CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Duplicate checks (`QubesOS/xen` git history, `xsa-history.tsv`, tracker grep), `r43` comparison, Qubes defaults check, and `xenidx.py` variant checks (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Verification (`ledger_check.py`) and summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
