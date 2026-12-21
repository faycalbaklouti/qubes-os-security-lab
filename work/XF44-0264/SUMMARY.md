# Summary: XF44-0264 (`X44-0264`, `xen/arch/x86/apic.c:1-1461`, tree `r44`)

## Counts
- Total functions reviewed: 43 (all `built=yes`)
- `clean`: 5 (`ack_bad_irq`, `apic_timer_interrupt`, `spurious_interrupt`, `error_interrupt`, `check_for_unexpected_msi`)
- `lead`: 1 (`reprogram_timer`)
- `unreachable`: 37 (18 `__init` boot-only functions; 19 D0 runtime/dom0/hardware-PM functions)
- `not-built`: 0
- Class changes (`D0 -> G`): 6 (`ack_bad_irq`, `reprogram_timer`, `apic_timer_interrupt`, `spurious_interrupt`, `error_interrupt`, `check_for_unexpected_msi`)
- `ledger_check.py`: `OK X44-0264 rows=43`

## Leads
- `LEAD X44-0264-01` (`xen/arch/x86/apic.c:1222`, `reprogram_timer`): `defect: medium`, `trigger under Qubes defaults: high`, `confidence: high`. Unbounded guest timer deadline passed to `stime2tsc()` in default TSC-deadline mode overflows `scale_delta()` shift (pCPU timer-IRQ livelock) or wraps to 0 (silent TDT disarm). Confirmed duplicate of `EXP-U19/finding-02`, `XEN-KITS-PUBLIC/stime2tsc` (mailed to `security@xenproject.org` on 2026-12-16), and `LEAD X44-0017-02` (`XV-003`); still unfixed in newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`).

## Model Record (from session transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0264--/2026-12-21T06-24-35-700Z_01a29745-fb73-7e06-ac86-547c09d51991.jsonl`
- Finding, reachability/class review, verification against upstream/tracker, and internal lane notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
- No submitted code, patches, or user-facing docs were written.
