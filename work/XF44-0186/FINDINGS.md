# Findings — X44-0186 (`xen/arch/x86/time.c:1-1490`, tree `r44`)

## LEAD X44-0186-01 | xen/arch/x86/time.c:1179 | Unchecked positive delta overflow in stime2tsc() allows a guest to wrap MSR_IA32_TSC_DEADLINE and livelock a host pCPU

### Path from attacker to line

Three unprivileged guest entry paths place an unbounded far-future `s_time_t` deadline into a pCPU timer heap and reach `stime2tsc()` (`xen/arch/x86/time.c:1179`) when the APIC TSC-deadline timer is programmed:

1. PV64 / PVH / HVM single-shot vCPU timer hypercall:
   - `HYPERVISOR_vcpu_op(VCPUOP_set_singleshot_timer, vcpuid, &set)` (`xen/include/hypercall-defs.c:260` enables `vcpu_op` for PV, PVH, and HVM)
   - `do_vcpu_op()` (`xen/arch/x86/domain.c:1672`) -> `common_vcpu_op()` (`xen/arch/x86/domain.c:1754`)
   - `case VCPUOP_set_singleshot_timer:` (`xen/common/domain.c:2253-2278`) -> `migrate_timer(&v->singleshot_timer, smp_processor_id())` (`domain.c:2274`) -> `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` (`domain.c:2275`)
2. PV64 / PVH / HVM event-channel poll hypercall:
   - `HYPERVISOR_sched_op(SCHEDOP_poll, &sched_poll)` -> `do_poll()` (`xen/common/sched/core.c:1449`)
   - `if ( sched_poll->timeout != 0 ) set_timer(&v->poll_timer, sched_poll->timeout);` (`xen/common/sched/core.c:1508-1509`), followed by `raise_softirq(SCHEDULE_SOFTIRQ)` (`core.c:1512`) which blocks the vCPU so the scheduler can switch to `idle_vcpu` (disarming `sr->s_timer`).
3. HVM virtual LAPIC TSC-deadline MSR write:
   - Guest `WRMSR MSR_IA32_TSC_DEADLINE` -> `hvm_msr_write_intercept()` (`xen/arch/x86/hvm/hvm.c:3698-3699`) -> `vlapic_tdt_msr_set()` (`xen/arch/x86/hvm/vlapic.c:1209`)
   - `delta = gtsc_to_gtime(v->domain, value - guest_tsc); delta = max_t(int64_t, delta, 0);` (`vlapic.c:1227-1228`) -> `create_periodic_time(v, &vlapic->pt, delta, 0, ...)` (`vlapic.c:1236`)
   - `pt->scheduled = NOW() + delta; set_timer(&pt->timer, pt->scheduled);` (`xen/arch/x86/hvm/vpt.c:526,550`)

Common timer programming tail on the target pCPU:
- `set_timer()` (`xen/common/timer.c:314-329`) -> `activate_timer()` (`timer.c:224-232`) -> `cpu_raise_softirq(timer->cpu, TIMER_SOFTIRQ)` (`timer.c:231`)
- `__do_softirq()` (`xen/common/softirq.c:28-55`) -> `timer_softirq_action()` (`xen/common/timer.c:461-541`)
- `this_cpu(timer_deadline) = (deadline == STIME_MAX) ? 0 : MAX(deadline, now + timer_slop);` (`timer.c:534-535`)
- `reprogram_timer(this_cpu(timer_deadline))` (`timer.c:537` -> `xen/arch/x86/apic.c:1211`)
- `if ( tdt_enabled ) { wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0); return 1; }` (`xen/arch/x86/apic.c:1220-1224`)
- `stime2tsc(timeout)` (`xen/arch/x86/time.c:1179-1199`) -> `scale_delta(stime_delta, &sys_to_tsc)` (`xen/arch/x86/time.c:136-151`)

### What the attacker controls and what goes wrong

The attacker supplies an arbitrary 64-bit absolute nanosecond deadline `timeout` (up to `STIME_MAX - 1`, `0x7ffffffffffffffe`, ~292 years in the future) via `VCPUOP_set_singleshot_timer` or `SCHEDOP_poll`, or an arbitrary 64-bit `MSR_IA32_TSC_DEADLINE` value yielding a positive `int64_t` `delta` in `vlapic_tdt_msr_set`. Unlike `VCPUOP_set_periodic_timer` (`xen/common/domain.c:2241`, checked against `STIME_DELTA_MAX`) and `do_set_timer_op` (`xen/common/sched/core.c:2054`, clamped when `offset >> 50`), none of these paths clamp far-future deadlines.

Quoted code (`xen/arch/x86/time.c:136-151` and `1179-1199`):
```c
static uint64_t scale_delta(uint64_t delta, const struct time_scale *scale)
{
    uint64_t product;

    if ( scale->shift < 0 )
        delta >>= -scale->shift;
    else
        delta <<= scale->shift;

    asm (
        "mulq %2 ; shrd $32,%1,%0"
        : "=a" (product), "=d" (delta)
        : "rm" (delta), "0" ((u64)scale->mul_frac) );

    return product;
}
```
```c
uint64_t stime2tsc(s_time_t stime)
{
    const struct cpu_time *t = &this_cpu(cpu_time);
    s_time_t stime_delta = stime - t->stamp.local_stime;
    uint64_t delta = 0;

    if ( stime_delta > 0 )
    {
        struct time_scale sys_to_tsc = scale_reciprocal(t->tsc_scale);

        delta = scale_delta(stime_delta, &sys_to_tsc);
    }

    return t->stamp.local_tsc + delta;
}
```
And in `xen/arch/x86/apic.c:1220-1224`:
```c
    if ( tdt_enabled )
    {
        wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0);
        return 1;
    }
```
(Compare the non-TDT branch immediately below at `xen/arch/x86/apic.c:1226-1236`, which explicitly uses `__builtin_umull_overflow` and saturates `apic_tmict` to `UINT32_MAX`.)

For any host CPU whose TSC frequency is `>= 2.0 GHz`, `set_time_scale()` (`time.c:257-280`) and `scale_reciprocal()` (`time.c:156-176`) produce `sys_to_tsc.shift >= 2` (specifically `shift == 2` for `2.0..4.0 GHz`, `shift == 3` for `> 4.0..8.0 GHz`). Consequently, `1ULL << (64 - sys_to_tsc.shift)` is `<= 1ULL << 62` (`0x4000000000000000`), which is strictly below `STIME_MAX` (`0x7fffffffffffffff`).

When `stime` is a positive `s_time_t` near `NOW() + (1ULL << (64 - sys_to_tsc.shift))` (and is the earliest timer on that pCPU's heap):
1. **Left-shift overflow in `scale_delta()` (`time.c:143`) and unchecked addition in `stime2tsc()` (`time.c:1198`)** (`shown`): `stime_delta` is positive (`~1ULL << (64 - shift)`), so `delta <<= sys_to_tsc.shift` discards the high bit(s) modulo 2^64. `scale_delta()` returns only the scaled low remainder `tsc(T0) - t->stamp.local_tsc`, so `stime2tsc()` returns a non-zero TSC value `<= current TSC` (already in the past), or wraps `t->stamp.local_tsc + delta` to `0` (disarming the APIC timer).
2. **Immediate APIC TSC-deadline firing and infinite `TIMER_SOFTIRQ` livelock** (`shown`): `reprogram_timer()` writes the wrapped non-zero past TSC value to `MSR_IA32_TSC_DEADLINE` while IRQs are masked under `spin_lock_irq(&ts->lock)` (`xen/common/timer.c:498,537`). Because any non-zero value `<= current TSC` triggers the hardware TSC-deadline interrupt immediately, `LOCAL_TIMER_VECTOR` (`0xfa`) fires as soon as `spin_unlock_irq(&ts->lock)` (`timer.c:540`) re-enables interrupts. `apic_timer_interrupt()` (`xen/arch/x86/apic.c:1241-1246`) raises `TIMER_SOFTIRQ`. In `__do_softirq()` (`xen/common/softirq.c:36-54`), `i = ffsl(pending) - 1` always selects `TIMER_SOFTIRQ` (`enum` bit 0, `xen/include/xen/softirq.h:7`) ahead of all other softirqs, re-entering `timer_softirq_action()`. Because `heap[1]->expires` (`T`) is still far in the future (`!(t->expires < now)` at `timer.c:504`), the timer is never popped, so `reprogram_timer(T)` writes the same past TSC value again in a tight infinite loop.
3. **Starvation of all lower-priority softirqs on the pCPU** (`shown`): Because `TIMER_SOFTIRQ` (bit 0) never clears before the next iteration of `__do_softirq()`, `RCU_SOFTIRQ` (bit 1), `SCHED_SLAVE_SOFTIRQ` (bit 2), `SCHEDULE_SOFTIRQ` (bit 3), `TASKLET_SOFTIRQ` (bit 5), and `TIME_CALIBRATE_SOFTIRQ` (bit 7) never run on that pCPU. Even though `CALL_FUNCTION_VECTOR` (`0xfb`) has higher APIC priority than `LOCAL_TIMER_VECTOR` (`0xfa`) and can run the 1 s `time_calibration_std_rendezvous` IPI, `TIME_CALIBRATE_SOFTIRQ` cannot run to advance `t->stamp.local_stime` / `t->stamp.local_tsc`, so `stime2tsc(T)` remains frozen at the same past value indefinitely.
4. **Host-wide RCU stall, pCPU loss, and optional watchdog panic** (`inferred`): The affected pCPU cannot schedule other domains or complete RCU callbacks (`rcu_check_callbacks()` at `xen/common/rcupdate.c:591-597` only raises `RCU_SOFTIRQ`), stalling RCU grace periods host-wide (blocking domain teardown/reclamation). If `watchdog` is enabled on the Xen command line (`opt_watchdog`), the NMI watchdog panics the host after `opt_watchdog_timeout` seconds (`xen/arch/x86/nmi.c:498-501`).

### Preconditions under Qubes defaults

- Any default unprivileged domain type in the threat model: PVH AppVM, HVM qube, driver domain, or PV64 Linux stub domain (`VCPUOP_set_singleshot_timer` and `SCHEDOP_poll` require no XSM privilege; HVM `MSR_IA32_TSC_DEADLINE` is guest-accessible when vLAPIC TDT mode is active).
- Host CPU supports `X86_FEATURE_TSC_DEADLINE` (`tdt_enabled == true`, Xen default) and has TSC frequency `>= 2.0 GHz` (so `sys_to_tsc.shift >= 2`).
- At least 2 online host pCPUs so the guest vCPU can execute on a non-BSP pCPU (`cpu != 0`, where Xen's 1 s `calibration_timer` and `plt_overflow_timer` are not queued).
- No shorter host timer stays continuously queued on that pCPU:
  - `sr->s_timer` is stopped when the pCPU goes idle under credit2 (`csched2_runtime()` returns `-1` at `xen/common/sched/credit2.c:3295-3296`), e.g. when the guest blocks after arming the timer (`SCHEDOP_poll` or `VCPUOP_set_singleshot_timer` + `SCHEDOP_block`).
  - On Intel CPUs with HWP, Qubes enables HWP by default (`qubes-vmm-xen/1016-cpufreq-enable-HWP-by-default.patch`), so `cpufreq_ondemand`'s periodic `dbs_timer` does not run.
- What could not be established from source alone: on non-HWP systems (e.g., AMD or older Intel CPUs falling back from HWP to `cpufreq=xen` with `ondemand`), whether `dbs_timer` is active on every non-BSP pCPU or only policy-lead CPUs depends on ACPI `_PSD` frequency-domain topology (unknown across all user hardware).

### Decisive observation for a lab test

On a multi-CPU Qubes/Xen x86-64 host with `tdt_enabled` (`>= 2.0 GHz` TSC, `cpu != 0`), observe a guest vCPU on a non-BSP pCPU arming a far-future single-shot timer (e.g. near `NOW() + (1ULL << (64 - sys_to_tsc.shift))`) and blocking while no shorter timer is queued on that pCPU. On unpatched Xen, compare `xl debug-keys` / per-CPU interrupt counts (`LOCAL_TIMER_VECTOR` / `apic_timer` perfc) and scheduling responsiveness on that pCPU: the pCPU shows a continuous `apic_timer_interrupt` storm and ceases scheduling other work (or triggers an NMI watchdog panic if `watchdog` is enabled). With `stime2tsc()` saturating overflow to `UINT64_MAX`, `MSR_IA32_TSC_DEADLINE` receives `UINT64_MAX`, no interrupt storm occurs, and the pCPU continues scheduling normally.

### Duplicate search

- **Newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD on `aws`)**: `git log -L :stime2tsc:xen/arch/x86/time.c` shows the latest commit touching `stime2tsc()` is `4fb768fc38` ("x86/time: adjust handling of negative delta in stime2tsc()"), and `HEAD:xen/arch/x86/time.c:1179-1199` is byte-identical to `r44`. Not fixed upstream yet.
- **`xsa-history.tsv`**: `-` (no historical XSA fix recorded for `xen/arch/x86/time.c`).
- **Tracker (`/srv/qubes-lab/tracker` on `aws`)**: **CONFIRMED DUPLICATE** of our earlier finding `EXP-U19-02` / `EXP-U19-ver-02` / `XEN-KITS-stime2tsc` (also matched by `EXP-U56-D01` and `XV-003`):
  - Published in tracker `proofs/xenproject__xen__stime2tsc-overflow` (commit `6c56d05`) and `proofs/xenproject__xen__kits-2026-12-15/` (commit `8bf627092f42`).
  - Mailed as a patchless bug report to `security@xenproject.org` on 2026-12-16 18:55 UTC (`ops/completion-2026-12-12/ACTIONS.md:859`, subject `"x86/time: a far single-shot timer can stop scheduling on a host CPU"`, verdict `XEN-KITS-stime2tsc`).
  - No new submission or judge-queue item should be created for this lead.

### Comparison with `r43`

`r43` (`xen/arch/x86/time.c:1153-1167`) has the pre-`4fb768fc38` version of `stime2tsc()` (`u64 stime2tsc(s_time_t stime)` clamping `if ( stime_delta < 0 ) stime_delta = 0;` and returning `t->stamp.local_tsc + scale_delta(stime_delta, &sys_to_tsc)`) together with the identical `scale_delta()` (`time.c:134-149`). It has the exact same unchecked positive-delta overflow and `local_tsc + delta` wrap.

### Variants

Ran `xenidx.py similar r44:xen/arch/x86/time.c:stime2tsc -k 15` and `xenidx.py query --tree r44 "scale or convert guest timer timeout nanoseconds to hardware TSC or APIC deadline without overflow check" -k 15`:

- `xen/arch/x86/time.c:cstate_restore_tsc` (1201-1213, similar #2): calls `stime2tsc(t->stamp.master_stime)` using only host `read_platform_stime(NULL)`, not guest-controlled.
- `xen/arch/x86/time.c:get_s_time_fixed` (1659-1675, similar #3) and `__read_platform_stime` (933-938, similar #5): scale short host hardware counter deltas (<= 1 s calibration/overflow period), not guest deadlines.
- `xen/arch/x86/time.c:gtsc_to_gtime` (2876-2880, similar #4, query #4): calls `scale_delta(tsc, &d->arch.vtsc_to_ns)` from `vlapic_tdt_msr_set`; `vtsc_to_ns.shift` is typically `<= 0` for >= 1 GHz CPUs, `vlapic_tdt_msr_set` clamps negative `int64_t` to 0, and large positive results feed back into `set_timer` -> `stime2tsc` (same root defect).
- `xen/arch/x86/time.c:gtime_to_gtsc` (2863-2873, similar #6, query #9): scales host guest time (`get_s_time_fixed`), not an arbitrary guest-supplied far-future value.
- `xen/arch/x86/hvm/viridian/time.c:trc_val` (81-89, similar #7, query #3) and `start_stimer` (145-256): `trc_val` uses `hv_scale_tsc` (`mulq; shrd` on current guest TSC); `start_stimer` is gated on Hyper-V Viridian enlightenment (`HVMPV_stimer`, off by default for Linux Qubes guests) and feeds into `set_timer` -> `stime2tsc` (outside this chunk).
- `xen/arch/x86/hvm/hvm.c:hvm_scale_tsc` (379-394, query #6): scales host TSC by `d->arch.hvm.tsc_scaling_ratio` via `mulq; shrdq`, no hardware APIC deadline programming.
- `xen/arch/x86/apic.c:reprogram_timer` (1211-1239, query #8): non-TDT `APIC_TMICT` branch (`apic.c:1226-1236`) already checks `__builtin_umull_overflow` and saturates to `UINT32_MAX`; only the `tdt_enabled` branch (`apic.c:1220-1224`) lacks saturation.
- `xen/arch/x86/hpet.c:ns2ticks` (118-124, query #7, outside this chunk): called from `reprogram_hpet_evt_channel` (`hpet.c:167`) with `delta = expire - now`. `((uint64_t)nsec * factor) >> shift` can overflow 64-bit multiplication before `reprogram_hpet_evt_channel` checks `if ( delta > UINT32_MAX )` (`hpet.c:169`) when CPUs enter deep C-states with HPET legacy broadcast active and `timer_deadline` is a far-future guest timer. Outside chunk X44-0186; noted for the `hpet.c` chunk reviewer.

### Optional features, modes, and parameters

| Parameter / feature | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| `tdt` (`tdt_enable` / `X86_FEATURE_TSC_DEADLINE`) | Enabled (`true`) on CPUs with `TSC_DEADLINE` | `xen/arch/x86/apic.c:49` (`tdt_enable = true`); not disabled in `qubes-anaconda/qubesos.conf:56` (`GRUB_CMDLINE_XEN_DEFAULT`) | No |
| Host TSC frequency `>= 2.0 GHz` (`sys_to_tsc.shift >= 2`) | Hardware-dependent (true on most modern x86-64 Qubes hosts) | `xen/arch/x86/time.c:257-280,156-176` | No |
| `cpufreq` (`CPUFREQ_hwp` vs `cpufreq_ondemand`) | Intel HWP enabled by default (no `dbs_timer`); fallback `cpufreq=xen` (`ondemand`) on non-HWP hardware (per-CPU `dbs_timer` presence on non-HWP is `unknown`) | `qubes-vmm-xen/1016-cpufreq-enable-HWP-by-default.patch` (`xen/drivers/cpufreq/cpufreq.c:38`) | No |
| `sched` (scheduler) | `credit2` (`csched2_runtime` returns `-1` when idle, disarming `s_timer`) | Xen default (`xen/common/sched/credit2.c:3295-3296`); not overridden in `qubes-anaconda/qubesos.conf:56` | No |
| `watchdog` (`opt_watchdog`) | Disabled (`false`) — pCPU stays livelocked rather than panicking after 5 s | `xen/arch/x86/nmi.c:46`; not enabled in `qubes-anaconda/qubesos.conf:56` | No |
| `vcpu_op` (`VCPUOP_set_singleshot_timer`) & `SCHEDOP_poll` | Enabled for PV64, PVH, and HVM | `xen/include/hypercall-defs.c:260` | Always available to guest kernel |
| Guest `vcpus` | `2` by default | `qubes-core-admin/qubes/vm/qubesvm.py:903` | No |
| HVM vLAPIC TSC-deadline mode (`MSR_IA32_TSC_DEADLINE`) | Available on HVM domains when CPUID exposes `TSC_DEADLINE` | `xen/arch/x86/hvm/vlapic.c:1209-1240` | Yes (HVM guest selects TDT mode in its own virtual LVTT) |

### Ratings

- `defect: high` — `stime2tsc()` and `scale_delta()` perform unchecked 64-bit left-shift and addition on arbitrary guest-controlled `s_time_t` deadlines passed to `MSR_IA32_TSC_DEADLINE` (in direct contrast to the saturating `__builtin_umull_overflow` check in the adjacent `APIC_TMICT` branch at `xen/arch/x86/apic.c:1231`), deterministically turning a far-future timer into a past hardware deadline and an infinite `TIMER_SOFTIRQ` loop.
- `trigger under Qubes defaults: high` — reachable from any default unprivileged PVH AppVM, HVM qube, driver domain, or PV64 stub domain via `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, or `WRMSR MSR_IA32_TSC_DEADLINE` on standard multi-core `>= 2.0 GHz` Qubes OS hosts with `TSC_DEADLINE` and HWP enabled by default (and previously reproduced live on PV in `XEN-KITS-stime2tsc`).
