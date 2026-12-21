# Summary: XF43-0074 (`X43-0074`, `tools/libs/light/libxl_domain.c:1460-2706`, r43)

## Counts
- **Functions:** 30
- **Clean:** 29
- **Lead:** 1
- **Unreachable:** 0
- **Not-built:** 0

## Leads by Confidence
- **Medium defect / Low trigger under Qubes defaults:**
  - `X43-0074-01` (`tools/libs/light/libxl_domain.c:2201`, `domain_s3_resume`): calls `libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL)` without a `libxl__ev_time` timeout (while `libxl__ev_qmp` has no internal timeout), letting an unresponsive HVM stubdom hang `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)` and hold `qmp-socket-lock` indefinitely. Identical in `r44` and newest upstream (`dev-qubes`); already filed on `r44` as `X44-0228-01` (`work/XF44-0228/FINDINGS.md`).

## Scope & r43 Delta Notes
- `scope.tsv` classifies `tools/libs/light/libxl_domain.c` as `G` for guest/stubdom/driver-domain XenStore reads and QMP replies. Within `1460-2706`, all direct XenStore reads (`dom_path/vm`, `vm_path/start_time`, `dom_path/cpu/*/availability`, `dom_path/memory/*`, `dom_path/name`, `/libxl/<domid>/*`, `domid`) target dom0-only `roperm`/`noperm` nodes rather than guest-writable nodes; the untrusted inputs in this chunk are HVM stubdom QMP responses/timing (`libxl_set_vcpuonline`, `domain_s3_resume`, `libxl_retrieve_domain_configuration`) plus indirect `libxl__device_list` calls in `retrieve_domain_configuration_end`.
- `r43`-only differences in this chunk — Qubes patch `1202` (`destroy_vgt_instance(domid)` in `devices_destroy_cb:1610`) and the `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL` branches (`1941`, `2192`, `2545`) — are clean.
- Minor dom0-only bugs (not guest-triggerable): `libxl__mark_domid_recent` skips `rc = ERROR_FAIL` on `fopen`/`fprintf`/`fclose` failures (1481-1514) and skips unlock on `rename` failure (1522); `libxl_list_vcpu` error path (1775-1780) leaks bitmaps of prior `ret[0..nr_vcpus-1]` entries; `retrieve_domain_configuration_end` leaves `rc == 0` if `libxl_domid_to_name` returns NULL (2504-2506).

## Model Record
- Finding, source review, bug-class audit, duplicate/variant checks, and report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallback).
