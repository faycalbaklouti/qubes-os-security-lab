# Summary — XF44-0103 (`X44-0103`, `xen/common/event_channel.c:1354-1823`)

## Scope and Counts
- Chunk: `X44-0103` (`r44`, class `G`, `xen/common/event_channel.c:1354-1823`, 470 lines)
- Functions reviewed: 12
- Clean: 7 (`do_event_channel_op`, `alloc_unbound_xen_event_channel`, `free_xen_event_channel`, `notify_via_xen_event_channel`, `evtchn_check_pollers`, `evtchn_destroy_final`, `evtchn_move_pirqs`)
- Lead: 1 (`evtchn_destroy`)
- Unreachable: 4 (`evtchn_init`, `domain_dump_evtchn_info`, `dump_evtchn_info`, `dump_evtchn_info_key_init`)
- Not-built: 0
- Gate result: `OK X44-0103 rows=12` (`ledger_check.py`)

## `scope.tsv` Reachability Check
`scope.tsv` marks `xen/common/event_channel.c` as class `G` ("event channel hypercalls and the 2-level and FIFO ABIs, used by every qube"). That classification is accurate for the file and this chunk: `do_event_channel_op`, `evtchn_check_pollers`, `evtchn_destroy`, and `evtchn_destroy_final` apply to all qubes; `alloc_unbound_xen_event_channel`, `free_xen_event_channel`, and `notify_via_xen_event_channel` are reached by HVM qubes and stub domains via `ioreq`; `evtchn_move_pirqs` is reached by driver domains with bound PIRQs; and the remaining 4 functions (`evtchn_init`, `domain_dump_evtchn_info`, `dump_evtchn_info`, `dump_evtchn_info_key_init`) are dom0/boot-only.

## Leads by Confidence
- **Defect high / Trigger under Qubes defaults low:**
  - `X44-0103-01` (`xen/common/event_channel.c:1688`, `evtchn_destroy`): calls `evtchn_fifo_destroy(d)` without holding `write_lock(&d->event_lock)` while `do_event_channel_op(EVTCHNOP_reset)` -> `evtchn_reset(d)` permits a stub domain (`XSM_TARGET` -> `XSM_DM_PRIV`) to invoke `evtchn_fifo_destroy(d)` on a dying domain (`d->is_dying == DOMDYING_dying`) whenever `d->controller_pause_count > 0`, causing concurrent double-unmap (`unmap_guest_page`/`put_page_and_type`) and double `xfree()` of `v->evtchn_fifo` and `d->evtchn_fifo`. Same code is present in `r43` and upstream `dev-qubes` HEAD (`119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`). Under Qubes defaults, normal `libxl__domain_destroy()` pauses the stubdom synchronously before `xc_domain_destroy(d)`, so triggering requires an error path skipping `xc_domain_pause(stubdom)` or an independent `xc_domain_destroy(d)` while the stubdom is still running.

## Model Record (from session transcript)
- All steps (source review, ledger creation, bug-class analysis, duplicate/r43/variant checks, findings and summary writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallback).
