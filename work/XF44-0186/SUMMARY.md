# Summary — XF44-0186 (`X44-0186`, `xen/arch/x86/time.c:1-1490`, tree `r44`)

## Counts

| Category | Count |
|---|---:|
| Total functions in chunk | 51 |
| `clean` | 5 |
| `lead` | 1 |
| `unreachable` | 38 |
| `not-built` | 7 |

Guest-reachable functions audited (`clean` + `lead`):
- `scale_delta` (`136-151`) — `clean`
- `scale_reciprocal` (`156-176`) — `clean`
- `stime2tsc` (`1179-1199`) — `lead` (`X44-0186-01`)
- `mktime` (`1235-1251`) — `clean`
- `is_cmos_port` (`1413-1442`) — `clean`
- `rtc_guest_read` (`1445-1490`) — `clean`

Functions marked `not-built` (`built=no` in `chunks/X44-0186.tsv`):
- `CONFIG_XEN_GUEST` not set (5): `xen_timer_cpu_frequency`, `init_xen_timer`, `read_cycle`, `read_xen_timer`, `resume_xen_timer`
- `CONFIG_HYPERV_GUEST` not set (2): `init_hyperv_timer`, `read_hyperv_timer`

## Leads by rating

1. **`LEAD X44-0186-01`** (`xen/arch/x86/time.c:1179`, `stime2tsc`) — `defect: high`, `trigger under Qubes defaults: high`
   - Unchecked positive-delta left-shift overflow in `scale_delta(stime_delta, &sys_to_tsc)` (for host TSC `>= 2.0 GHz`, where `sys_to_tsc.shift >= 2`) and unchecked `t->stamp.local_tsc + delta` wrap allow a PVH, HVM, or PV64 guest to program `MSR_IA32_TSC_DEADLINE` with a past non-zero TSC via `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, or `WRMSR MSR_IA32_TSC_DEADLINE`, permanently livelocking a non-BSP host pCPU in `apic_timer_interrupt` / `TIMER_SOFTIRQ` and starving `RCU_SOFTIRQ`, `SCHEDULE_SOFTIRQ`, and `TIME_CALIBRATE_SOFTIRQ`.
   - **Duplicate status**: duplicate of our earlier finding `EXP-U19-02` / `EXP-U19-ver-02` / `XEN-KITS-stime2tsc` (also `EXP-U56-D01`, `XV-003`), already published in `proofs/xenproject__xen__stime2tsc-overflow` and `proofs/xenproject__xen__kits-2026-12-15/` and mailed to `security@xenproject.org` on 2026-12-16 18:55 UTC (`ops/completion-2026-12-12/ACTIONS.md:859`, subject `"x86/time: a far single-shot timer can stop scheduling on a host CPU"`). Still unfixed in newest upstream `/srv/qubes-lab/repos/xen` HEAD and present identically in `r43`. No new judge-queue item was created.

## Additional notes

- **`scope.tsv` reachability note**: The generic G10 bucket text in `scope.tsv` mentions locks, RCU, allocation, string/page helpers, speculation thunks, and guest debug output reaching console code. For `xen/arch/x86/time.c:1-1490`, none of those apply except timer/TSC scaling (`scale_delta`, `scale_reciprocal`, `stime2tsc`), HVM virtual RTC date conversion (`mktime`), and PV I/O port trapping (`is_cmos_port`, `rtc_guest_read`); 38 functions are boot/host-only/dom0-only and 7 are compiled out.
- **Dom0-only non-security bug observed (not a threat-model lead)**: In `is_cmos_port()` (`xen/arch/x86/time.c:1433-1439`), the loop `for ( offs = 2; offs <= cmos_alias_mask; offs <<= 1 )` checks only single-bit powers of two (`2` and `4`), missing the combined alias `offs == 6` (ports `0x76-0x77`) when `cmos_alias_mask == 6` (even though `rtc_guest_read()` / `rtc_guest_write()` mask with `port & ~cmos_alias_mask`). Non-hardware domains return early at line 1417-1418 and have no `ioport_caps` for `0x70-0x77`, so only trusted dom0 is affected.

## Verification & Model Record

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0186 LEDGER.tsv`: `OK X44-0186 rows=51`
- Every function row was appended incrementally to `LEDGER.tsv` and timestamped in `LEDGER.times` as it was read in source order.
- Model used (verified from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0186--/2026-12-21T03-33-04-541Z_01a296a8-f39c-7fa4-af7b-e8b6c6ece517.jsonl`):
  - Source review, ledger recording, bug-class checklist, duplicate/r43/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback model answered any turn.
