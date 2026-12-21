# Summary — XF44-0229 (`X44-0229`)

Chunk: `X44-0229` | tree `r44` | class `G` | `tools/libs/light/libxl_event.c:1-1484`

## Counts
- Functions reviewed: 53 (`ledger_check.py`: `OK X44-0229 rows=53`)
- `clean`: 47
- `lead`: 4
- `unreachable`: 1 (`libxl__ev_time_register_abs`, 0 callers in `r44`)
- `not-built`: 1 (`osevent_hook_failed_release`, dead `if (0)` branch in `OSEVENT_HOOK_VOID`, `built=no`)

## Scope Note Check (`scope.tsv`)
`scope.tsv` lists xenstore nodes and QMP replies for `tools/libs/light/libxl_event.c` (class `G`). That note omits interdomain event channel notifications (`EVTCHNOP_send` -> `xenevtchn_pending`) sent directly by an untrusted PVH/HVM guest to `evtchn_fd_callback` (`libxl_event.c:893-942`) during suspend (`libxl_dom_suspend.c:258,306`).

## Leads by Confidence
1. **High confidence (defect: high, trigger under Qubes defaults: high)** — `X44-0229-01` (`tools/libs/light/libxl_event.c:689`, `watchfd_callback`): Unbounded `for (;;)` drain loop over `xs_check_watch` holds `CTX_LOCK` and accumulates per-callback `egc->gc` allocations without limit; continuous guest (`control/shutdown`), stubdom (`device-model/<id>/state`), or driver-domain (`backend/.../state`) writes starve `CTX_LOCK`, bypass the 60s `xswait` timeout, and grow `libvirtd`/`xl` heap until `abort()`/OOM.
2. **High confidence (defect: high, trigger under Qubes defaults: high)** — `X44-0229-02` (`tools/libs/light/libxl_event.c:904`, `evtchn_fd_callback`): Unbounded `for (;;)` drain loop over `xenevtchn_pending` holds `CTX_LOCK`; because `domain_suspend_common_wait_guest_evtchn` (`libxl_dom_suspend.c:306`) immediately re-unmasks the guest's suspend event channel, a guest continuously signaling it during `qvm-suspend` / host suspend starves `CTX_LOCK` and the 60s timeout indefinitely in `libvirtd`.
3. **Medium confidence (defect: high, trigger under Qubes defaults: medium)** — `X44-0229-03` (`tools/libs/light/libxl_event.c:622`, `time_occurs`): Neither `libxl_osevent_occurred_timeout` (`:1538`, used by `libvirtd`) nor `time_occurs` calls `libxl__ao_abortable_deregister(&etime->abrt)`, leaving expired timers linked on `root->abortables`. Stubdom QMP retry loops (`libxl_pci.c:2025`, `libxl_disk.c:1297`) corrupt `root->abortables` into a self-loop; `libxl_ao_abort` hits double-remove, released-nexus reuse, and NULL `ev->func` crash (not directly called by `libvirt-10.5.0`).
4. **Low trigger confidence / clear toolstack bug (defect: medium, trigger under Qubes defaults: low)** — `X44-0229-04` (`tools/libs/light/libxl_event.c:522`, `time_aborted`): Calls `time_deregister` and invokes `ev->func` without clearing `ev->func = 0`, leaving `libxl__ev_time_isregistered(ev)` true so callbacks or later cleanup double-invoke `time_deregister` (`XEN_TAILQ_REMOVE` and `timeout_modify`). Requires `libxl_ao_abort`, which `libvirt-10.5.0` does not call.

## Model Record (from session transcript)
- All steps (input review, exhaustive 53-function audit, 12-class checklist, duplicate/r43/Qubes-default/variant analysis, deliverable writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), no refusal fallback.
