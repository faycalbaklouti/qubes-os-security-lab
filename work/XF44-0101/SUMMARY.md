# Summary: XF44-0101 (`X44-0101`, `xen/common/event_2l.c:1-124`)

## Counts

- **Chunk:** `X44-0101` (`r44`, class `G`, `xen/common/event_2l.c:1-124`, 124 lines)
- **Functions audited:** 7
  - `clean`: 2 (`evtchn_2l_clear_pending`, `evtchn_2l_init`)
  - `lead`: 4 (`evtchn_2l_set_pending`, `evtchn_2l_unmask`, `evtchn_2l_is_pending`, `evtchn_2l_is_masked`)
  - `unreachable`: 1 (`evtchn_2l_print_state` — dom0 `SYSCTL_debug_keys` / serial console `'e'` keyhandler only)
  - `not-built`: 0
- **Distinct leads in `FINDINGS.md`:** 3
- **Gate check:** `ledger_check.py X44-0101 LEDGER.tsv` -> `OK X44-0101 rows=7`

## Reachability Note Check (`scope.tsv`)

Class `G` is accurate: HVM, PVH, PV64 stubdom, and driver domains reach `evtchn_2l_set_pending`, `evtchn_2l_clear_pending`, `evtchn_2l_unmask`, `evtchn_2l_is_pending`, and `evtchn_2l_init` under Qubes defaults, and PV64 stubdoms reach `evtchn_2l_is_masked` via `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (HVM/PVH are rejected by `hvm_physdev_op()` in `xen/arch/x86/hvm/hypercall.c:95-96`). Precision notes on the `scope.tsv` text: `event_2l.c` implements only the 2-level event channel ABI (not hypercall dispatch or FIFO), and `evtchn_2l_print_state` is dom0/console-only (`'e'` debug key).

## Leads by Confidence

### Medium defect / Low trigger under Qubes defaults
1. **`LEAD X44-0101-01`** (`xen/common/event_2l.c:36`, `evtchn_2l_set_pending` and `evtchn_2l_unmask` lines 36-39, 63-66) — **duplicate/variant of `XF44-0004` (`vcpu_mark_events_pending`), unfixed in upstream `QubesOS/xen` `119f9b8f47` and `r43`**: mutates host-global `dummy_vcpu_info.evtchn_pending_sel` (and via `vcpu_mark_events_pending()`, `dummy_vcpu_info.evtchn_upcall_pending`) without checking `v->vcpu_info_area.map != &dummy_vcpu_info` when targeting an unregistered vCPU `>= 32`. Trigger under Qubes defaults is low because `qubes-core-admin/qubes/vm/qubesvm.py:903` defaults `vcpus = 2` (`<= 32`).
2. **`LEAD X44-0101-02`** (`xen/common/event_2l.c:76`, `evtchn_2l_is_pending` line 76, `evtchn_2l_is_masked` line 87, and compat bitfield overruns in `evtchn_2l_{set_pending,clear_pending,unmask}`) — **duplicate of `XF44-0037` (`LEAD X44-0037-03`, root cause in `hvm_latch_shinfo_size()`), unfixed in upstream `QubesOS/xen` `119f9b8f47` and `r43`**: after allocating 2-level ports `>= 1024` in 64-bit mode and flipping `d->arch.has_32bit_shinfo` to `true` via `hvm_latch_shinfo_size()`, `ASSERT(port < max_ports)` crashes debug Xen builds and release-build bitops overrun `compat.evtchn_pending[32]` / `compat.evtchn_mask[32]` / `compat.evtchn_pending_sel` within the guest's own `shared_info`/`vcpu_info` pages. Trigger under Qubes defaults is low because libxl sets `b_info->event_channels = 1023` (`tools/libs/light/libxl_create.c:277-278`) and Qubes ships `# CONFIG_DEBUG is not set`.

### Low defect / Low trigger under Qubes defaults
3. **`LEAD X44-0101-03`** (`xen/common/event_2l.c:77`, `evtchn_2l_is_pending` lines 77-78 and `evtchn_2l_is_masked` lines 88-89) — **new (not in tracker), unfixed in upstream `QubesOS/xen` `119f9b8f47` and `r43`**: missing `array_index_nospec()` / `evaluate_nospec()` on the `port < max_ports` / `port >= max_ports` bounds check before `guest_test_bit()` (`btl`), allowing a double-mispredicted speculative out-of-page xenheap read via `SCHEDOP_poll` after a FIFO-to-2L `EVTCHNOP_reset` if `d->max_evtchn_port >= 16384`. Unreachable under Qubes defaults (`b_info->event_channels = 1023`).

## Model Record

From this session's transcript (`PI_SESSION_FILE` and `out.jsonl`):
- Source review, ledger, checklist, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns; no refusal fallbacks, no subagents).
- Note: No fix code or public prose was written or queued (defensive source audit only).
