# Summary - XF44-0100 (Chunk X44-0100)

Chunk: `X44-0100` (`r44`, class `G`, `xen/arch/x86/include/asm/event.h:1-55`, 55 lines, 5 functions)

## Counts

| Metric | Count | Functions |
|---|---:|---|
| functions | 5 | `vcpu_event_delivery_is_enabled`, `local_events_need_delivery`, `local_event_delivery_disable`, `local_event_delivery_enable`, `arch_get_virq_type` |
| clean | 3 | `local_events_need_delivery`, `local_event_delivery_enable`, `arch_get_virq_type` |
| lead | 0 | none |
| unreachable | 1 | `vcpu_event_delivery_is_enabled` (only x86 caller is dom0-only `dump_domains()` at `xen/common/keyhandler.c:339`) |
| not-built | 1 | `local_event_delivery_disable` (unused `static inline`, zero callers in `r44`, `built=no`) |

## Leads by confidence

None (0 high, 0 medium, 0 low).

## Verification and scope notes

- `ledger_check.py`: `OK X44-0100 rows=5` (incremental per-function timestamps recorded in `LEDGER.times`).
- `scope.tsv` check: class `G` is accurate, but the reachability note (`"event channel hypercalls and the 2-level and FIFO ABIs, used by every qube"`) is imprecise: only `arch_get_virq_type()` is reached from event-channel hypercalls (none implement the 2-level/FIFO ABIs), while `local_events_need_delivery()` and `local_event_delivery_enable()` are reached via `SCHEDOP_block`/`SCHEDOP_poll`, HVM/PVH `HLT` VMEXITs, preemption checks, and `x86_emulate()`; `vcpu_event_delivery_is_enabled()` is dom0-only (`keyhandler.c`); `local_event_delivery_disable()` is unreferenced (`built=no`); `arch_evtchn_is_special()` is disabled (`CONFIG_PV_SHIM` unset).
- `XSA-343` (`e045199c7c9c`): the `arch_evtchn_is_special` macro it added at lines 49-53 is behind `#ifdef CONFIG_PV_SHIM`, which is disabled in Qubes' `xen/.config`.
- Upstream and `r43` comparison: `r44` is byte-for-byte identical to `/srv/qubes-lab/repos/xen` (`dev-qubes`). `r43` differs only in keeping `vcpu_kick()`'s prototype, using `arch_virq_is_global()` instead of `arch_get_virq_type()`, and still having a caller of `local_event_delivery_disable()` in `svm.c`.

## Model record

Verified from session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0100--/2026-12-21T01-35-48-816Z_01a2963d-9850-7174-8034-23c08e0766be.jsonl`):
- Finding / source review, caller tracing, bug-class checklist, upstream/`r43` comparison, and ledger verification: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, no refusal fallbacks).
- Patch / submitted prose: none (defensive source review only; 0 leads).
