# Findings: Chunk X44-0022 (`xen/common/sched/core.c:1448-2943`)

## LEAD X44-0022-01 | xen/common/sched/core.c:1509 | Guest-controlled far-future timers in do_poll, domain_watchdog, and vcpu_periodic_timer_work_locked overflow stime2tsc() and livelock a host pCPU

### Summary and consequences
Unlike `do_set_timer_op()` (`xen/common/sched/core.c:2053-2070`), which clamps guest timeouts more than `2^50` ns in the future to `NOW() + 100 ms`, three other guest-reachable timer-arming paths in this chunk pass far-future `s_time_t` expiry values directly to `set_timer()` without preventing 64-bit left-shift overflow in `stime2tsc()` (`xen/arch/x86/time.c:1179-1199`) -> `scale_delta()` (`xen/arch/x86/time.c:136-151`) when the host uses TSC-deadline APIC timer mode (`tdt_enabled`):

- `shown`: `do_poll()` (`xen/common/sched/core.c:1508-1509`) passes the raw 64-bit guest `sched_poll->timeout` directly to `set_timer(&v->poll_timer, sched_poll->timeout)` with no upper bound. On CPUs with TSC >= 2.0 GHz (`sys_to_tsc.shift >= +2`), any value in `[local_stime + 2^(64 - shift), STIME_MAX - 1]` wraps `delta <<= scale->shift` in `scale_delta()` to a small value, so `stime2tsc()` returns a past TSC deadline.
- `shown`: `domain_watchdog()` (`xen/common/sched/core.c:1575, 1596`) computes `NOW() + SECONDS(timeout)` for a guest-controlled `uint32_t timeout` (up to `4,294,967,295 * 10^9 = 0x3b9ac9ffc4653600` ns) and queues `&d->watchdog_timer[id]` specifically on pCPU 0 (`init_timer(..., 0)` at `core.c:1621`). On CPUs with TSC >= 4.0 GHz (`sys_to_tsc.shift == +3`), `timeout >= 2,305,843,010` (`0x89705f42`) exceeds the wrap boundary `2^61` (`0x2000000000000000` ns) and wraps `stime2tsc()` on pCPU 0.
- `shown`: `vcpu_set_periodic_timer()` (`xen/common/sched/core.c:2179-2190`) calls `vcpu_periodic_timer_work_locked()` (`core.c:2146-2163`), which computes `periodic_next_event = v->periodic_last_event + v->periodic_period` (or `now + v->periodic_period`) and calls `set_timer(&v->periodic_timer, periodic_next_event)`. `VCPUOP_set_periodic_timer` (`xen/common/domain.c:2241`) permits `period_ns` up to `STIME_DELTA_MAX = 0x3fffffffffffffff` (`2^62 - 1` ns). Whenever `now` (or `v->periodic_last_event`) is at least 1 ns ahead of `t->stamp.local_stime` (the normal state between 1 s time-calibration ticks), `periodic_next_event - local_stime >= 2^62` ns, wrapping `stime2tsc()` on CPUs >= 2.0 GHz (`shift >= +2`). Moreover, `common_vcpu_op` (`domain.c:2231-2247`) allows vCPU A to invoke `vcpu_set_periodic_timer()` on a different, already blocked/offline vCPU B (`v != current`) of the same domain, leaving `v->periodic_timer` armed on vCPU B's idle pCPU without `sched_context_switch()` (`core.c:2428`) stopping it.
- `shown` (from `timer.c:503-540`, `apic.c:1220-1224`, `softirq.c:36-54`) and `inferred` for these three specific callers (already demonstrated live on `VCPUOP_set_singleshot_timer` and Viridian in the tracker): when such a timer is the earliest entry on its pCPU's timer heap/list, `reprogram_timer()` writes the wrapped past TSC value to `MSR_IA32_TSC_DEADLINE`, causing the local APIC to immediately raise a timer interrupt and `TIMER_SOFTIRQ` (priority bit 0 in `xen/include/xen/softirq.h:8`). Because `t->expires` is still far in the future (`>= now`), `timer_softirq_action()` leaves the timer queued and reprograms the same wrapped past TSC deadline in an infinite loop, starving `SCHEDULE_SOFTIRQ` and `TIME_CALIBRATE_SOFTIRQ` and livelocking that host pCPU (a host DoS; no memory corruption or cross-domain data leak).

### Attacker paths and call chains

Path 1 (`SCHEDOP_poll` -> `do_poll`):
1. Guest (PVH, HVM64, HVM32, PV64 stubdom, or driver domain) invokes `__HYPERVISOR_sched_op` (`xen/include/hypercall-defs.c:267`).
2. `do_sched_op(SCHEDOP_poll, arg)` (`xen/common/sched/core.c:1907, 1961-1971`) copies `struct sched_poll` (or `compat_sched_op` -> `compat_poll` at `xen/common/sched/compat.c:24-34` translates `compat_sched_poll`).
3. `do_poll(&sched_poll)` (`xen/common/sched/core.c:1449-1521`) blocks the vCPU and calls `set_timer(&v->poll_timer, sched_poll->timeout)` (`core.c:1508-1509`).
4. When `v->poll_timer` is the earliest timer on the pCPU, `timer_softirq_action()` (`xen/common/timer.c:527-538`) calls `reprogram_timer(this_cpu(timer_deadline))` (`xen/arch/x86/apic.c:1211-1224`) -> `stime2tsc(timeout)` (`xen/arch/x86/time.c:1179-1199`) -> `scale_delta(stime_delta, &sys_to_tsc)` (`xen/arch/x86/time.c:136-151`).

Path 2 (`SCHEDOP_watchdog` -> `domain_watchdog`):
1. Guest invokes `__HYPERVISOR_sched_op` (`xen/include/hypercall-defs.c:267`) with `cmd = SCHEDOP_watchdog`.
2. `do_sched_op(SCHEDOP_watchdog, arg)` (`xen/common/sched/core.c:1997-2008`) copies `struct sched_watchdog` and calls `domain_watchdog(current->domain, sched_watchdog.id, sched_watchdog.timeout)` (`core.c:2005-2006`).
3. `domain_watchdog()` (`xen/common/sched/core.c:1562-1601`) calls `set_timer(&d->watchdog_timer[id], NOW() + SECONDS(timeout))` (`core.c:1575` when allocating `id == 0`, or `core.c:1596` when updating an active slot) on a timer pinned to pCPU 0 (`watchdog_domain_init`, `core.c:1621`).
4. On pCPU 0, `timer_softirq_action()` -> `reprogram_timer()` -> `stime2tsc()` -> `scale_delta()`.

Path 3 (`VCPUOP_set_periodic_timer` -> `vcpu_set_periodic_timer` -> `vcpu_periodic_timer_work_locked`):
1. Guest invokes `__HYPERVISOR_vcpu_op` (`xen/include/hypercall-defs.c:260`) with `cmd = VCPUOP_set_periodic_timer` and any valid `vcpuid` of `current->domain` (native `do_vcpu_op` or 32-bit `compat_vcpu_op` at `xen/common/compat/domain.c:98-103`).
2. `common_vcpu_op()` (`xen/common/domain.c:2231-2247`) checks `set.period_ns < MILLISECS(1)` and `set.period_ns > STIME_DELTA_MAX` (`2^62 - 1`) and calls `vcpu_set_periodic_timer(v, set.period_ns)` (`domain.c:2244`).
3. `vcpu_set_periodic_timer()` (`xen/common/sched/core.c:2179-2190`) calls `vcpu_periodic_timer_work_locked(v)` (`core.c:2187`).
4. `vcpu_periodic_timer_work_locked()` (`xen/common/sched/core.c:2146-2163`) computes `periodic_next_event = v->periodic_last_event + v->periodic_period` (or `now + v->periodic_period` when `now >= periodic_next_event`) and calls `set_timer(&v->periodic_timer, periodic_next_event)` (`core.c:2162`) on `v->processor`.
5. On `v->processor`, `timer_softirq_action()` -> `reprogram_timer()` -> `stime2tsc()` -> `scale_delta()`.

### Controlled inputs and defect code

`xen/common/sched/core.c:1508-1510` (`do_poll`):
```c
    if ( sched_poll->timeout != 0 )
        set_timer(&v->poll_timer, sched_poll->timeout);
```
The guest controls `sched_poll->timeout` (`uint64_t`) with no upper-bound check.

`xen/common/sched/core.c:1575` and `1596` (`domain_watchdog`):
```c
            set_timer(&d->watchdog_timer[id], NOW() + SECONDS(timeout));
```
The guest controls `timeout` (`uint32_t`, up to `0xffffffff`, so `SECONDS(timeout)` reaches `0x3b9ac9ffc4653600` ns > `2^61` ns) with no upper-bound check; `watchdog_domain_init` (`core.c:1621`) initializes `d->watchdog_timer[i]` on pCPU 0.

`xen/common/sched/core.c:2151-2163` (`vcpu_periodic_timer_work_locked`) and `2179-2190` (`vcpu_set_periodic_timer`):
```c
    now = NOW();
    periodic_next_event = v->periodic_last_event + v->periodic_period;

    if ( now >= periodic_next_event )
    {
        send_timer_event(v);
        v->periodic_last_event = now;
        periodic_next_event = now + v->periodic_period;
    }

    migrate_timer(&v->periodic_timer, v->processor);
    set_timer(&v->periodic_timer, periodic_next_event);
```
The guest controls `v->periodic_period` up to `STIME_DELTA_MAX = 0x3fffffffffffffff` (`2^62 - 1` ns) and may call `vcpu_set_periodic_timer()` on a blocked/offline sibling vCPU.

Downstream sink in `xen/arch/x86/time.c:136-151` (`scale_delta`) and `1179-1199` (`stime2tsc`):
```c
static uint64_t scale_delta(uint64_t delta, const struct time_scale *scale)
{
    uint64_t product;

    if ( scale->shift < 0 )
        delta >>= -scale->shift;
    else
        delta <<= scale->shift;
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
At 2.0–3.999 GHz, `set_time_scale()` + `scale_reciprocal()` yields `sys_to_tsc.shift = +2`, so any `stime_delta >= 2^62` (`0x4000000000000000` ns) drops high bits in `delta <<= 2`. At 4.0–7.999 GHz, `sys_to_tsc.shift = +3`, so any `stime_delta >= 2^61` (`0x2000000000000000` ns) wraps.

### Preconditions under Qubes defaults and unknowns
- Domain type: any unprivileged PVH or HVM qube, PV64 stub domain, or driver domain (no privileges beyond self hypercalls; XSM dummy policy does not restrict `SCHEDOP_poll`, `SCHEDOP_watchdog`, or `VCPUOP_set_periodic_timer`).
- Host timer mode: `tdt_enabled` must be true (x86 CPU with `X86_FEATURE_TSC_DEADLINE` and default `tdt=1`).
- Host CPU TSC frequency: >= 2.0 GHz (`sys_to_tsc.shift >= +2`) for `do_poll` and `vcpu_periodic_timer_work_locked`/`vcpu_set_periodic_timer`; >= 4.0 GHz (`sys_to_tsc.shift >= +3`) for `domain_watchdog`.
- Queueing condition: the far-future timer must become the earliest deadline on its target pCPU (i.e., no nearer Xen timer such as `s_timer`, a guest's own `periodic_timer`, or another domain's timer is queued on that pCPU when `timer_softirq_action()` reprograms the LAPIC). For `do_poll` and `vcpu_set_periodic_timer`, the guest stops its own periodic timer and blocks its vCPU; on a busy shared pCPU where dom0 or another domain keeps nearer timers active, livelock only occurs once that pCPU has a quiet window with no nearer timer (for `domain_watchdog`, that window must occur on pCPU 0, which also hosts Xen's periodic time calibration timer on CPU 0 — whether CPU 0's calibration timer `calibration_timer` prevents `domain_watchdog` from ever becoming the earliest deadline on pCPU 0 without stopping calibration was not verified dynamically here and is marked unknown).

### Decisive observation for a lab test
- On a Qubes/Xen x86-64 host with `TSC deadline timer enabled` and TSC >= 2.0 GHz (for `do_poll` / `vcpu_set_periodic_timer`) or >= 4.0 GHz (for `domain_watchdog`), observe a second test guest pinned to the same target pCPU while the triggering unprivileged guest has armed the far-future timer and gone idle on that pCPU: on unpatched Xen, the target pCPU stays pinned in `__do_softirq` / `TIMER_SOFTIRQ` (`xl debug-key d` shows the pCPU stack in `idle_loop` -> `__do_softirq` rather than `default_idle`), and the second guest receives 0.0 s CPU time / times out; with either caller clamping (matching `do_set_timer_op`'s `2^50` ns limit) or `stime2tsc()` saturation, the second guest completes normally and `xl debug-key d` shows the idle pCPU in `default_idle`.
- For `domain_watchdog` specifically, test on a >= 4.0 GHz CPU (`amd1bm` or similar) to verify whether pCPU 0's own Xen timers (such as `calibration_timer`) prevent `watchdog_timer[0]` from becoming the earliest heap entry on pCPU 0.

### Duplicate search
- **Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable)**: NOT fixed. `git blame` shows all three call sites unchanged since their original introduction:
  - `do_poll` (`xen/common/sched/core.c:1548`): `badff410e40` (2006-03-14)
  - `domain_watchdog` (`xen/common/sched/core.c:1614, 1635`): `78c8506e77b` (2010-06-04)
  - `vcpu_periodic_timer_work_locked` (`xen/common/sched/core.c:2201`): `eb1a565927c` (2007-03-09)
- **`xsa-history.tsv`**: none of the 7 XSAs touching `xen/common/sched/core.c` (`XSA-9, XSA-221, XSA-342, XSA-343, XSA-453, XSA-492, XSA-499`) address `stime2tsc()` or far-future timer clamping.
- **Tracker grep (`/srv/qubes-lab/tracker`)**: **DUPLICATE ROOT CAUSE** of `/srv/qubes-lab/tracker/proofs/xenproject__xen__stime2tsc-overflow/README.md` (reported to the Xen Security Team on 16 Dec 2026; acknowledged privately, no public fix yet). In `/srv/qubes-lab/tracker/work/XEN-KITS-PUBLIC/council/evidence-stime2tsc.md` (lines 106-107, 150), `SCHEDOP_poll` (`do_poll()`) was already listed as an unclamped caller alongside `VCPUOP_set_singleshot_timer`, Viridian synthetic timers, and vLAPIC TSC-deadline MSR. However, **`domain_watchdog()` (`SCHEDOP_watchdog`, >= 4.0 GHz, pCPU 0) and `vcpu_set_periodic_timer()` / `vcpu_periodic_timer_work_locked()` (`VCPUOP_set_periodic_timer` with `STIME_DELTA_MAX`, >= 2.0 GHz, including cross-vCPU arming on blocked sibling vCPUs) were NOT listed** in `evidence-stime2tsc.md` or the proof README; both would remain live if upstream chose to clamp individual callers rather than saturating `stime2tsc()`.

### Comparison with `r43` (`/srv/lanes/xenwave/trees/r43`)
`r43` (Xen 4.19.6 + `release4.3` rel 9) has the exact same code at all three sites and the same unchecked `scale_delta()` in `stime2tsc()`:
- `do_poll`: `xen/common/sched/core.c:1491-1492` (`if ( sched_poll->timeout != 0 ) set_timer(&v->poll_timer, sched_poll->timeout);`)
- `domain_watchdog`: `xen/common/sched/core.c:1551` and `1572` (`set_timer(&d->watchdog_timer[id], NOW() + SECONDS(timeout));`)
- `vcpu_periodic_timer_work_locked` / `vcpu_set_periodic_timer`: `xen/common/sched/core.c:2115, 2121, 2125` and `2142-2153`
- `stime2tsc`: `xen/arch/x86/time.c:1153-1167` (`t->stamp.local_tsc + scale_delta(stime_delta, &sys_to_tsc)` with the same unchecked `delta <<= scale->shift`).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/common/sched/core.c:do_poll -k 10`: checked `compat_poll` (`xen/common/sched/compat.c:24-34`, forwards 64-bit `timeout` directly to `do_poll`, same issue for 32-bit HVM guests), `poll_timer_fn` (`core.c:2759-2765`, callback only), `evtchn_port_poll` (`event.h:290-307`), `evtchn_check_pollers` (`event_channel.c:1604-1624`), `vcpu_unblock` (`core.c:1016-1035`).
- `xenidx.py similar r44:xen/common/sched/core.c:domain_watchdog -k 10`: checked `watchdog_domain_init` (`core.c:1603-1623`, confirms CPU 0 binding), `domain_watchdog_timeout` (`core.c:1544-1560`), `watchdog_domain_destroy` (`core.c:1625-1631`); other hits were userspace tools/domain lifecycle functions.
- `xenidx.py similar r44:xen/common/sched/core.c:vcpu_periodic_timer_work_locked -k 10` and `xenidx.py query --tree r44 "guest-controlled timeout or period passed to set_timer without clamping far future expiry" -k 15`:
  - `do_set_timer_op` (`xen/common/sched/core.c:2044-2078`) and `compat_set_timer_op` (`compat.c:41-44`): SAFE, clamps negative and `>= 2^50` ns offsets to `NOW() + 100 ms`.
  - `vcpu_set_periodic_timer` (`core.c:2179-2190`): affected (included in this lead).
  - `hpet_set_timer` (`xen/arch/x86/hvm/hpet.c:228-317`), `create_periodic_time` (`xen/arch/x86/hvm/vpt.c:489-558`), `vlapic_update_timer` (`xen/arch/x86/hvm/vlapic.c:717-788`), `stimer_expire` (`xen/arch/x86/hvm/viridian/time.c:134-143`): outside this chunk; all feed `set_timer()` -> `reprogram_timer()` -> `stime2tsc()` (Viridian and vLAPIC already noted in `evidence-stime2tsc.md`; `hpet_set_timer` also feeds `create_periodic_time` -> `set_timer`).

### Optional features, modes, and parameters
- **TSC-deadline APIC timer mode (`tdt_enable` / `tdt=`)**: default `true` in `xen/arch/x86/apic.c:49`, active whenever the host CPU has `X86_FEATURE_TSC_DEADLINE` (`apic.c:1157, 1165-1168`, standard on modern x86-64 CPUs). Qubes `xen/.config` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`) and `qubes-vmm-xen/xen.spec.in` do not override `tdt`. Guest cannot change it.
- **Host CPU TSC frequency (>= 2.0 GHz for `do_poll` and `vcpu_set_periodic_timer`; >= 4.0 GHz for `domain_watchdog`)**: hardware-dependent. >= 2.0 GHz is typical on Qubes x86-64 hosts; >= 4.0 GHz applies to high-frequency desktop/workstation CPUs. Guest cannot change it.
- **32-bit HVM compat (`CONFIG_COMPAT=y`, `CONFIG_PV32` unset)**: enabled in `r44/xen/.config` for 32-bit HVM guests (`compat_sched_op` -> `compat_poll` / `domain_watchdog`, `compat_vcpu_op` -> `vcpu_set_periodic_timer`). Not required; 64-bit PVH/HVM/PV64 guests reach the native handlers directly.
- **pCPU idle/timer-heap state (no nearer timer on target pCPU)**: for `do_poll` and `vcpu_set_periodic_timer`, the guest controls its own timers and can reach an idle pCPU with no nearer timer on multi-core hosts; for `domain_watchdog` on pCPU 0, whether Xen's own pCPU 0 timers prevent `watchdog_timer` from being earliest is `unknown` without a live test.

### Ratings
- `defect: high` — Clear missing upper-bound / shift-overflow defect across three guest-reachable timer hypercall paths (`do_poll`, `domain_watchdog`, `vcpu_periodic_timer_work_locked` / `vcpu_set_periodic_timer`) reaching `stime2tsc()`, in direct contrast to `do_set_timer_op()` in the same file; already live-proven at the `stime2tsc()` sink to cause a host pCPU livelock (DoS-only; duplicate root cause of `xenproject__xen__stime2tsc-overflow`, with two newly identified caller paths).
- `trigger under Qubes defaults: high` (for `do_poll` and `vcpu_set_periodic_timer` on >= 2.0 GHz TDT hosts; `low` / `unknown` for `domain_watchdog` due to >= 4.0 GHz TSC requirement and pCPU 0 timer contention) — Any default unprivileged PVH/HVM qube or PV64 stub domain can issue `SCHEDOP_poll` or `VCPUOP_set_periodic_timer` with zero special config, no XSM bypass, and no Viridian enlightenment on standard Qubes x86-64 hardware.
