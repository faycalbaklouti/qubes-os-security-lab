# Summary: XF44-0228 (Chunk X44-0228)

Chunk: `X44-0228` | Tree: `r44` (Xen 4.22.0 + Qubes patch queue) | Class: `G` | File: `tools/libs/light/libxl_domain.c:1462-2704` (1,243 lines)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 30 |
| clean | 29 |
| lead | 1 |
| unreachable | 0 |
| not-built | 0 |

`ledger_check.py X44-0228 LEDGER.tsv`: `OK X44-0228 rows=30` (exit 0).
`LEDGER.times`: 30 entries recorded sequentially in source order (`2026-12-21T04:18:58Z` to `2026-12-21T04:26:45Z`).

## Leads by Confidence

### Medium defect / Low trigger under Qubes defaults (1)
- **`X44-0228-01`** (`tools/libs/light/libxl_domain.c:2192`, `domain_s3_resume`): calls `libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL)` without registering a `libxl__ev_time` timeout (unlike `libxl_set_vcpuonline` and `retrieve_domain_configuration_lock_acquired` in the same file). Because `libxl__ev_qmp` has no internal timeout, a compromised HVM stubdomain QEMU (`stubdom-linux` via `qmp-proxy`) can withhold a QMP reply and hang `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)` indefinitely while holding the per-domain `qmp-socket-lock` slowlock. Present identically in `r43` and newest upstream (`dev-qubes`). Trigger under Qubes defaults is `low` because `libvirt_driver_libxl.so` (`10.5.0`) calls `libxl_domain_resume` in `libxlDomainPMWakeup` rather than `libxl_send_trigger(LIBXL_TRIGGER_S3RESUME)` (only manual `xl trigger <dom> s3resume` or direct `libxl` API calls reach it).

### Non-Security Dom0-Only Bugs Noted (0 leads)
- `libxl__mark_domid_recent` (`1482-1525`): `rename()` failure returns without unlocking `lock` or disposing `ctxt`; `fopen`/`fprintf`/`fclose` failures jump to `out:` with `rc == 0`; `.new` opened with `"a"` instead of `"w"`.
- `libxl_list_vcpu` (`1777-1780`): `err:` only disposes bitmaps of the failing iteration `ptr`, leaking earlier iterations' bitmaps.
- `retrieve_domain_configuration_end` (`2495-2498`): `libxl_domid_to_name` returning `NULL` jumps to `out:` without setting `rc = ERROR_FAIL`, returning `0` with partially updated `d_config`.

## Scope Note Verification
`scope.tsv` marks `tools/libs/light/libxl_domain.c` as class `G` for guest/stubdom/driver-domain xenstore reads and QMP replies. Within this chunk (`1462-2704`), direct xenstore reads target only dom0-owned `roperm`/`noperm` nodes (`/local/domain/<id>/{vm,name,cpu/*/availability,memory/*}`, `/vm/<uuid>/start_time`, `/libxl/<id>`); the actual untrusted surfaces in this chunk are the QMP responses/timing from HVM stubdomain QEMU (`libxl_set_vcpuonline`, `domain_s3_resume`, `libxl_retrieve_domain_configuration`) and indirect `libxl__device_list` calls (`retrieve_domain_configuration_end:2644`).

## Model Record
- Finding, source review, bug-class checklist, variant search, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, verified from session transcript: 100% of assistant turns on `ai-gateway/gemini/gemini-4-neon`, no refusal fallbacks). No fix code or public submission prose was written.
