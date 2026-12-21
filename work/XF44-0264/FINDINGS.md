# Findings: X44-0264 (`xen/arch/x86/apic.c:1-1461`, tree `r44`)

## LEAD X44-0264-01 | xen/arch/x86/apic.c:1222 | reprogram_timer() passes unbounded guest timeout to stime2tsc() in TSC-deadline mode, overflowing shift and wrap

- Classification: Security (host pCPU DoS; known duplicate of `EXP-U19/finding-02`, `XEN-KITS-PUBLIC/stime2tsc`, and `LEAD X44-0017-02`).
- Reclassed: `D0 -> G`.

### Path from attacker to defect
1. Entry points reachable by any default PVH, HVM, or PV64 guest (including PV64 stub domains and driver domains):
   - `do_vcpu_op()` `VCPUOP_set_singleshot_timer` (`xen/common/domain.c:2260-2276`): copies guest `set.timeout_abs_ns` and calls `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` (`domain.c:2275`) with no upper bound check (only `< NOW()` is handled at `domain.c:2263`).
   - `do_sched_op()` `SCHEDOP_poll` -> `do_poll()` (`xen/common/sched/core.c:1508-1509`): passes guest `sched_poll->timeout` (`!= 0`) directly to `set_timer(&v->poll_timer, sched_poll->timeout)` with no upper bound.
   - HVM/PVH guest write to `MSR_IA32_TSC_DEADLINE` -> `vlapic_tdt_msr_set()` (`xen/arch/x86/hvm/vlapic.c:1225-1238`): converts `value - guest_tsc` via `gtsc_to_gtime()` and passes `delta` to `create_periodic_time()` -> `set_timer()` without an upper clamp.
2. `timer_softirq_action()` (`xen/common/timer.c:528-538`): picks the earliest pending timer deadline `deadline` (up to `STIME_MAX - 1`), sets `this_cpu(timer_deadline) = (deadline == STIME_MAX) ? 0 : MAX(deadline, now + timer_slop)`, and calls `reprogram_timer(this_cpu(timer_deadline))` (`timer.c:537`).
3. `reprogram_timer()` (`xen/arch/x86/apic.c:1211-1224`):
   ```c
   if ( tdt_enabled )
   {
       wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0);
       return 1;
   }
   ```
4. `stime2tsc()` (`xen/arch/x86/time.c:1179-1199`) -> `scale_delta()` (`xen/arch/x86/time.c:136-151`):
   ```c
   if ( scale->shift < 0 )
       delta >>= -scale->shift;
   else
       delta <<= scale->shift;
   ...
   return t->stamp.local_tsc + delta;
   ```

### What the attacker controls and what goes wrong
The guest controls `timeout` up to `STIME_MAX - 1` (`0x7ffffffffffffffe`). Unlike the non-TDT `APIC_TMICT` fallback branch in `reprogram_timer()` (`xen/arch/x86/apic.c:1226-1235`), which guards multiplication overflow via `__builtin_umull_overflow(bus_scale, expire, &product)` and saturates to `UINT32_MAX`, the `tdt_enabled` branch at `apic.c:1220-1224` passes `timeout` directly to `stime2tsc(timeout)` and writes the result to `MSR_IA32_TSC_DEADLINE`.

On host CPUs with TSC frequency >= 2 GHz, `sys_to_tsc.shift` is positive (`+2` for 2-4 GHz, `+3` for 4-8 GHz). When `stime_delta = timeout - t->stamp.local_stime >= (1ULL << (64 - sys_to_tsc.shift))`, `delta <<= scale->shift` in `scale_delta()` (`time.c:143`) discards the top bits. Two failure modes follow:
1. Wrapped past/near-past TSC deadline: `stime2tsc(timeout)` returns a TSC value near or behind the current TSC while the timer's `expires` in Xen's timer heap stays ~2^62 ns in the future. The LAPIC timer fires immediately, `apic_timer_interrupt()` (`apic.c:1241`) raises `TIMER_SOFTIRQ`, and `timer_softirq_action()` leaves the far timer in the heap and calls `reprogram_timer()` with the same overflowing deadline again. Because `__do_softirq()` services the lowest pending softirq bit (`TIMER_SOFTIRQ`) first, scheduling and time calibration softirqs on that host pCPU are starved (host pCPU livelock).
2. Wrapped zero TSC deadline: if `t->stamp.local_tsc + delta` wraps mod 2^64 to exact `0` while `timeout != 0`, `wrmsrl(MSR_IA32_TSC_DEADLINE, 0)` disarms the TSC-deadline timer completely while `reprogram_timer()` returns `1`, silently dropping the timer interrupt until another event reprograms the pCPU timer.

### Preconditions under Qubes defaults
- Attacker domain: any unprivileged PVH AppVM, HVM qube, PV64 stub domain, or driver domain (all standard in Qubes OS 4.4 / 4.3).
- `tdt_enable`: `true` by default (`xen/arch/x86/apic.c:48`); `tdt_enabled` is enabled on modern x86_64 CPUs with `X86_FEATURE_TSC_DEADLINE` whose microcode passes `check_deadline_errata()` (`apic.c:1011`).
- Host TSC frequency >= 2 GHz so `sys_to_tsc.shift > 0` (standard on modern x86_64 Qubes hardware).
- XSM: `# CONFIG_XSM is not set` in Qubes `xen/.config`; `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, and `MSR_IA32_TSC_DEADLINE` require no special privileges.
- For the pCPU scheduling stall, the far-future timer must be the earliest pending timer on that host pCPU (e.g., the guest stops shorter timers and blocks while no closer timer is queued on that pCPU).

### Decisive observation for a lab test (description only)
On a host with `tdt_enabled` and TSC >= 2 GHz, a guest scheduling a far-future single-shot timer whose `stime_delta` exceeds `1ULL << (64 - sys_to_tsc.shift)` while no closer timer is pending on that pCPU causes continuous `LOCAL_TIMER_VECTOR` / `TIMER_SOFTIRQ` execution on that pCPU, preventing other vCPUs pinned to the same pCPU from receiving CPU time until clamped/saturated in `stime2tsc()` or `reprogram_timer()`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD 119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `xen/arch/x86/apic.c:1222` and `xen/arch/x86/time.c:1179-1199` are unchanged and still unfixed. Commit `4f14d97a62` ("x86/APIC: handle overflow in TMICT calculation", 2026-04-16) fixed overflow only in the non-TDT `APIC_TMICT` branch (`apic.c:1226-1235`).
- `xsa-history.tsv`: no XSAs recorded for `xen/arch/x86/apic.c`.
- Public tracker `/srv/qubes-lab/tracker` (`HEAD 7b5731de1`) and earlier lanes: **confirmed duplicate** of:
  - `EXP-U19/finding-02` (`EXP-U19-02`)
  - `XEN-KITS-PUBLIC/stime2tsc` (patchless bug report mailed to `security@xenproject.org` on 2026-12-16 18:55 UTC, subject `"x86/time: a far single-shot timer can stop scheduling on a host CPU"`)
  - `LEAD X44-0017-02` (`xen/common/domain.c:2275`, marked duplicate in verifier lane `XV-003`).

### Comparison with `r43` (Xen 4.19.6)
`r43/xen/arch/x86/apic.c:1307-1311` has the identical unguarded `tdt_enabled` call to `stime2tsc(timeout)` (`r43/xen/arch/x86/time.c` has the same unchecked `scale_delta()` shift). In addition, `r43/xen/arch/x86/apic.c:1313-1315` does not have commit `4f14d97a62` and still uses signed `(bus_scale * expire) >> BUS_SCALE_SHIFT` on the non-TDT fallback path.

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/apic.c:reprogram_timer -k 10` and `xenidx.py query --tree r44 "reprogram hardware timer with guest deadline overflow shift" -k 10`:
- `do_set_timer_op()` (`xen/common/sched/core.c:2044-2078`): explicitly rejects `timeout < 0` and `(offset >> 50) != 0` by clamping to `NOW() + MILLISECS(100)`; not vulnerable.
- `vlapic_update_timer()` (`xen/arch/x86/hvm/vlapic.c:717-788`): `period = (uint64_t)tmict * APIC_BUS_CYCLE_NS * divisor` is bounded below `~5.5e11` ns (`<< 2^62` ns); cannot reach the `scale_delta()` shift overflow threshold.
- `vlapic_tdt_msr_set()` (`xen/arch/x86/hvm/vlapic.c:1209-1269`): feeds unbounded `gtsc_to_gtime(v->domain, value - guest_tsc)` into `create_periodic_time()` -> `set_timer()`, reaching the same `reprogram_timer -> stime2tsc` sink (already noted in the call paths above and in `EXP-U19/finding-02`).

### Ratings
- `defect: medium` — host pCPU scheduling stall / DoS (or silent TDT disarm on 64-bit zero wrap); no memory corruption or cross-domain confidentiality/integrity break; XSA-eligible host DoS under Xen's security policy (already reported) and DoS-only under Qubes' threat model.
- `trigger under Qubes defaults: high` — reachable from any default unprivileged PVH, HVM, or PV64 guest on standard x86_64 hardware with `tdt_enabled` (default) and TSC >= 2 GHz.
- `confidence: high` — verified directly in `r44` and newest upstream source and previously reproduced end-to-end by `XEN-KITS-PUBLIC/stime2tsc`.

---

## Other functions and non-security code-notes

No clear memory-safety bugs (`code-note`) were found in the remaining 5 G-class functions (`ack_bad_irq`, `apic_timer_interrupt`, `spurious_interrupt`, `error_interrupt`, `check_for_unexpected_msi`) or in any of the 37 `unreachable` (D0/BOOT) functions in `xen/arch/x86/apic.c:1-1461`.
