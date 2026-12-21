# Summary — XF43-0057 (`X43-0057`, `xen/arch/x86/time.c:1-1451`, tree `r43`)

## Counts

- **Functions:** 49
- **clean:** 13
- **lead:** 1
- **unreachable:** 28
- **not-built:** 7 (5 under `#ifdef CONFIG_XEN_GUEST`, 2 under `#ifdef CONFIG_HYPERV_GUEST`, both disabled in `trees/r43/xen/.config`)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0057 LEDGER.tsv` -> `OK X43-0057 rows=49`

## Leads by confidence

### High confidence (`defect: high`, `trigger under Qubes defaults: high`)
- **`LEAD X43-0057-01`** (`xen/arch/x86/time.c:1153`, `stime2tsc`): Unbounded guest-controlled `stime` (via `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, `MSR_IA32_TSC_DEADLINE` -> `vlapic_tdt_msr_set`, or `VCPUOP_set_periodic_timer` on >= 4 GHz CPUs) produces a positive `stime_delta` that truncates high bits in `scale_delta(stime_delta, &sys_to_tsc)` (`time.c:141`, since `sys_to_tsc.shift >= 2` on CPUs >= 2.0 GHz) or wraps `t->stamp.local_tsc + scale_delta(...)` modulo `2^64`, causing an infinite LAPIC TSC-deadline IRQ / `TIMER_SOFTIRQ` livelock on a host pCPU or disarming the LAPIC timer.
  - **Duplicate status:** `duplicate of` the prior `EXP-U19-02` / `XEN-KITS-stime2tsc` report mailed to `security@xenproject.org` on 2026-12-16 18:55 UTC (`ops/completion-2026-12-12/ACTIONS.md:859`; tracker proofs `proofs/xenproject__xen__stime2tsc-overflow` and `proofs/xenproject__xen__kits-2026-12-15/`). Still unfixed in `r44` and newest upstream `dev-qubes` (`119f9b8f47`). No new submission or judge-queue item created.

## Non-security observations and `scope.tsv` verification

- **Dom0-only `is_cmos_port()` alias quirk (`xen/arch/x86/time.c:1395-1401`):** `probe_cmos_alias()` sets `cmos_alias_mask |= offs` for `offs` in `{2, 4}`, so `cmos_alias_mask` can be `6`. The loop `for ( offs = 2; offs <= cmos_alias_mask; offs <<= 1 )` in `is_cmos_port()` checks only `offs = 2` (`0x72`/`0x73`) and `offs = 4` (`0x74`/`0x75`), missing combined offset `6` (`0x76`/`0x77`). This loop executes only when `is_hardware_domain(d)` is true (trusted dom0); non-hardware domains return early at `time.c:1379-1380`. Not a security issue under the Qubes threat model.
- **`scope.tsv` check:** Class `G` is accurate for `xen/arch/x86/time.c:1-1451` (5 functions receive guest-controlled inputs directly: `scale_delta`, `stime2tsc`, `mktime`, `is_cmos_port`, `rtc_guest_read`; 9 additional helpers are reached indirectly via VMEXIT/C-state idle with host-only state; 28 are boot/S3/host-IRQ/dom0-only; 7 are not built). The generic `scope.tsv` reachability text ("guest debug output reaches the console code") does not reflect `time.c`'s actual guest surfaces (vCPU timers, vLAPIC TDT MSR, HVM vRTC, and PV I/O port `0x70`-`0x71` emulation).
- **Qubes patches in chunk:** Only patch `603` (`0603-x86-time-Don-t-use-EFI-s-GetTime-call-by-default.patch`) touches this chunk (`get_cmos_time`, `time.c:1248-1266`, boot/S3 only). Patches `304` and `305` touch lines `1593-1610` and `2607`, outside `X43-0057`.

## Model record (from session transcript)

- **Source review (reading `time.c:1-1451`, caller tracing, `LEDGER.tsv`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- **Bug-class audit (`CHECKLIST.md`) and lead / duplicate / `r44` / variant analysis (`FINDINGS.md`, `SUMMARY.md`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- **Refusal fallbacks used:** none (all assistant turns in session `01a29726-9b5c-7235-90ec-e9b25ad88dff` ran on `ai-gateway/gemini/gemini-4-neon`)
