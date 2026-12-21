# Summary — XF44-0102 (`X44-0102`: `xen/common/event_channel.c:1-1353`)

## Counts
- Total functions: 41
- `clean`: 36
- `lead`: 3
- `unreachable`: 1 (`set_global_virq_handler` — dom0-only via `XEN_DOMCTL_set_virq_handler`)
- `not-built`: 1 (`old_state` — uncompiled under `!CONFIG_DEBUG`)

## Leads by Confidence
1. **Medium defect / High trigger** — `X44-0102-01` (`xen/common/event_channel.c:330`, `evtchn_alloc_unbound`): acquires `write_lock(&d->event_lock)`, scans/allocates ports and Xen heap buckets (raising `d->valid_evtchns`), and exposes domain state (`-ESRCH`/`-EINVAL`/`-ENOSPC` vs `-EPERM`) on arbitrary foreign `alloc->dom` before `xsm_evtchn_unbound()`.
2. **Low defect / High trigger** — `X44-0102-02` (`xen/common/event_channel.c:399`, `evtchn_bind_interdomain`): holds remote `write_lock(&rd->event_lock)` across the caller's full local `evtchn_get_port(ld)` scan and optional bucket allocation before verifying `rport` is `ECS_UNBOUND` for `ld`, and exposes domain existence (`-ESRCH`).
3. **Low defect / High trigger** — `X44-0102-03` (`xen/common/event_channel.c:1136`, `evtchn_status`): checks `_evtchn_from_port(d, port)` and takes `read_lock(&d->event_lock)` before `xsm_evtchn_status()`, exposing foreign domain existence (`-ESRCH`) and exact `d->valid_evtchns` (`-EINVAL` vs `-EPERM`).

## Model Record
- Source review, ledger, checklist, duplicate/variant checks, and findings: `ai-gateway/gemini/gemini-4-neon` (xhigh; no refusal fallback triggered).
- No patches, upstream texts, or lab tests were produced (source review only).
