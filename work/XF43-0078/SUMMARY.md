# Summary — XF43-0078 (Chunk X43-0078)

Chunk: `X43-0078` | tree `r43` | class `G` | `tools/libs/light/libxl_internal.h:3592-4898` (1307 lines, 20 functions)

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 20 |
| `clean` | 19 |
| `lead` | 0 |
| `unreachable` | 1 |
| `not-built` | 0 |

`ledger_check.py` result: `OK X43-0078 rows=20` (exit 0).

- Unreachable function: `libxl__save_helper_inuse` (`4291-4294`), called only from dom0 domain save/restore code (`libxl_save_callout.c`, `libxl_stream_read.c`, `libxl_stream_write.c`) which Qubes OS does not expose to guests or use under defaults.
- Clean functions (19): `libxl__device_type_get_ptr`, `libxl__device_type_get_elem`, `libxl__device_type_get_num`, `libxl__ctx_lock`, `libxl__ctx_unlock`, `libxl__numa_candidate_init`, `libxl__numa_candidate_alloc`, `libxl__numa_candidate_dispose`, `libxl__numa_candidate_get_nodemap`, `libxl__numa_candidate_put_nodemap`, `libxl__defbool_is_default`, `libxl__hwcap_is_default`, `libxl__string_list_is_empty`, `libxl__key_value_list_is_empty`, `libxl__get_targetmem_fudge`, `libxl__acpi_defbool_val`, `libxl__timer_mode_is_default`, `libxl__string_is_default`, `libxl__qemu_qmp_path`.

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

## Scope Verification Note

`scope.tsv` marks `tools/libs/light/libxl_internal.h` as class `G` because compilation units that include it read guest/stubdom/backend xenstore or QMP replies. Within lines `3592-4898`, however, none of the 20 inline functions reads xenstore or QMP data or takes guest-controlled inputs; macros in this range that read xenstore (`LIBXL_DEFINE_DEVID_TO_DEVICE`, `LIBXL_DEFINE_UPDATE_DEVID`) read exclusively from dom0-only `/libxl/<domid>/...` paths.

## Model Record (from session transcript)

- Transcript file: `/root/.omo/agent/sessions/--srv-lanes-XF43-0078--/2026-12-21T06-13-00-676Z_01a2973b-6084-7d3a-9e42-48270bc34ac3.jsonl`
- Model used (all assistant messages, no refusal fallback): `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`)
- Per-step attribution:
  - Source review and caller tracing (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon`
  - 12-class bug audit, macro audit, and XSA history review (`CHECKLIST.md`, `FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon`
  - Ledger validation (`ledger_check.py`) and summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon`
