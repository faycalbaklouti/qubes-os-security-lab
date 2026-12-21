# Findings - Chunk X44-0199

## LEAD X44-0199-01 | xen/common/timer.c:534 | Uncapped guest timer deadline passed to reprogram_timer() wraps stime2tsc() into the past and triggers a host pCPU timer IRQ storm

- **Path from attacker to line:**
  1. Unprivileged PVH, HVM, or PV stub domain invokes hypercall `HYPERVISOR_vcpu_op(VCPUOP_set_singleshot_timer, vcpuid, &set)` -> `do_vcpu_op()` (`xen/common/domain.c:2362`) or 32-bit `compat_vcpu_op()` (`xen/common/compat/domain.c:119-128`) -> `common_vcpu_op()` (`xen/common/domain.c:2253-2278`).
  2. `common_vcpu_op()` checks only `if ( set.timeout_abs_ns < NOW() )` (`xen/common/domain.c:2263`), then calls `migrate_timer(&v->singleshot_timer, smp_processor_id())` (`domain.c:2274`) and `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` (`domain.c:2275`).
  3. `set_timer()` (`xen/common/timer.c:314-329`) stores `timer->expires = expires` without an upper bound and calls `activate_timer()` (`timer.c:326`) -> `add_entry()` (`timer.c:230`) -> `cpu_raise_softirq(timer->cpu, TIMER_SOFTIRQ)` (`timer.c:231`) when the timer becomes the earliest entry on that pCPU.
  4. `timer_softirq_action()` (`xen/common/timer.c:461-541`) selects `deadline = heap[1]->expires` (`timer.c:529-530`), leaves any `deadline < STIME_MAX` un-clamped at `timer.c:534-535`, and calls `reprogram_timer(this_cpu(timer_deadline))` (`timer.c:537`).
  5. `reprogram_timer()` (`xen/arch/x86/apic.c:1211-1239`), when `tdt_enabled` is true (`apic.c:1220`), writes `wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0)` (`apic.c:1222`).
  6. `stime2tsc()` (`xen/arch/x86/time.c:1179-1199`) computes `stime_delta = stime - t->stamp.local_stime` and calls `scale_delta(stime_delta, &sys_to_tsc)` (`x86/time.c:1195`, defined at `x86/time.c:136-151`), which shifts `delta <<= scale->shift` and multiplies via `mulq`/`shrd $32` without overflow saturation, then adds `t->stamp.local_tsc + delta` (`x86/time.c:1198`).

- **What the attacker controls and what goes wrong:**
  The guest controls the full 64-bit `set.timeout_abs_ns` value passed into `set_timer()`, up to `STIME_MAX - 1` (`0x7ffffffffffffffe`). In `xen/common/timer.c:528-538`:
  ```c
    /* Find earliest deadline from head of linked list and top of heap. */
    deadline = STIME_MAX;
    if ( heap_metadata(heap)->size != 0 )
        deadline = heap[1]->expires;
    if ( (ts->list != NULL) && (ts->list->expires < deadline) )
        deadline = ts->list->expires;
    now = NOW();
    this_cpu(timer_deadline) =
        (deadline == STIME_MAX) ? 0 : MAX(deadline, now + timer_slop);

    if ( !reprogram_timer(this_cpu(timer_deadline)) )
        raise_softirq(TIMER_SOFTIRQ);
  ```
  In `xen/arch/x86/time.c:136-151` and `1179-1199`:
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
  - **Consequence 1 (`shown`):** When the guest's far deadline (`< STIME_MAX`, e.g., with top bits dropped by `delta <<= scale->shift` on CPUs with TSC frequency >= 2 GHz where `sys_to_tsc.shift >= 1`, or where `t->stamp.local_tsc + delta` wraps modulo `2^64`) becomes the earliest timer on a pCPU (for example after the vCPU blocks or on an otherwise idle pCPU), `stime2tsc(deadline)` returns a 64-bit TSC value less than or equal to the current hardware TSC (or near `t->stamp.local_tsc`).
  - **Consequence 2 (`shown`):** Writing a past or equal TSC value to `MSR_IA32_TSC_DEADLINE` causes the local APIC to assert `LOCAL_TIMER_VECTOR` (`apic_timer_interrupt`, `apic.c:1241-1246`), raising `TIMER_SOFTIRQ`. In `timer_softirq_action()`, `t->expires < now` (`timer.c:504`) is false because `t->expires` is still far in the future, so the timer is not retired; line 537 reprograms `MSR_IA32_TSC_DEADLINE` with the same wrapped past TSC value.
  - **Consequence 3 (`inferred`):** While no earlier timer sits ahead of the guest timer on that pCPU, the pCPU loops continuously in `apic_timer_interrupt` -> `timer_softirq_action`, starving scheduling on that host pCPU (host pCPU DoS / livelock; already live-verified in the earlier `XEN-KITS-stime2tsc` run).
  - Note: Unlike the APIC `TMICT` fallback (`apic.c:1226-1234`), which guards overflow with `__builtin_umull_overflow` and clamps to `UINT32_MAX`, neither `timer_softirq_action()` nor `stime2tsc()` clamps far-future deadlines.

- **Preconditions under Qubes defaults and unknowns:**
  - Domain type: any unprivileged PVH AppVM, HVM qube, driver domain (`sys-net`, `sys-usb`), or PV64 stub domain; no special privileges or XSM permissions are required (`VCPUOP_set_singleshot_timer` and `SCHEDOP_poll` are open to every domain).
  - Host hardware / Xen config: x86_64 CPU with TSC-deadline timer enabled (`tdt_enabled == true`, which is on by default when CPUID reports `X86_FEATURE_TSC_DEADLINE`) and TSC frequency > 1 GHz (so `sys_to_tsc` scales nanoseconds upward, causing `scale_delta` left-shift or 64-bit addition wrap for deadlines `< STIME_MAX`).
  - Scheduling condition: the far guest timer must become the earliest active timer (`heap[1]`) on a pCPU (for example when the vCPU blocks via `SCHEDOP_block`/`SCHEDOP_poll` or when no earlier system timer is queued on that pCPU).
  - Unknowns: exact duration before another host timer (such as RCU, scheduler replenishment, or time calibration on CPU 0) preempts the loop on a given multi-vCPU Qubes workload was not re-measured in this source-only pass (the prior tracker run observed complete scheduling starvation on CPU 1).

- **Decisive observation for a lab test (description only):**
  On an x86_64 Qubes/Xen host with `tdt_enabled=true` and `cpu_khz >= 2000000`, after an unprivileged guest vCPU schedules a singleshot timer with `timeout_abs_ns` near `STIME_MAX - 1` (chosen so `stime_delta << sys_to_tsc.shift` discards the high bits or `local_tsc + delta` wraps below current `rdtsc()`) and blocks on a non-CPU0 pCPU, observe: (1) `apic_timer_interrupt` / `TIMER_SOFTIRQ` firing continuously on that pCPU while `this_cpu(timer_deadline)` remains fixed at the far future value and the timer is never retired; and (2) after saturating `stime2tsc()` or clamping far deadlines before `reprogram_timer()`, the pCPU stays idle with no APIC timer IRQ storm and schedules normal workloads without delay.

- **Duplicate search:**
  - **Tracker (`/srv/qubes-lab/tracker`):** **Confirmed duplicate** of the earlier audit finding `EXP-U19-02` / `EXP-U19-ver-02-stime2tsc-saturate-rfc` / `XEN-KITS-stime2tsc`, mailed to `security@xenproject.org` on 2026-12-16 18:55 UTC (`ACTIONS.md:859`: `"x86/time: a far single-shot timer can stop scheduling on a host CPU"`, proof at `proofs/xenproject__xen__kits-2026-12-15/`, evidence note `work/XEN-KITS-PUBLIC/council/evidence-stime2tsc.md:79-82` which explicitly cites `xen/common/timer.c:527-538`, `xen/common/domain.c:2262-2287`, and `xen/arch/x86/apic.c:1211-1239`). Also recorded as a duplicate in `XV-003` (`ops/memory/notes/facts/2026-12.md:1576`).
  - **Upstream newest tree (`ssh aws` `/srv/qubes-lab/repos/xen`):** `git log -L 527,540:xen/common/timer.c` shows the last touch to `timer.c:527-540` was `12381e20b5` (2019-03-29, heap metadata refactor) and `054b6dfb61` (2014-05-28, `MAX(deadline, now + timer_slop)`). Not yet fixed in `dev-qubes` / `r44`.
  - **`xsa-history.tsv`:** lists only `XSA-453` (`197ecd838a2a` + 4 commits, speculation barriers on lock wrappers) for `xen/common/timer.c`; no XSA covers this deadline wraparound.

- **Comparison with `r43`:**
  Identical code. `diff -u trees/r43/xen/common/timer.c trees/r44/xen/common/timer.c` differs only by `#include <xen/sections.h>` at line 14; lines 527-540 (lines 526-539 in `r43`) are byte-for-byte identical, so `r43` (Qubes OS 4.3, Xen 4.19.6) has the exact same behavior.

- **Variants checked:**
  - `xenidx.py similar r44:xen/common/timer.c:timer_softirq_action -k 15`: returned timer heap/hotplug helpers (`free_percpu_timers`, `cpu_callback`, `remove_from_heap`, `timer_init`, `migrate_timers_from_cpu`, `add_to_heap`, `up_heap`, `activate_timer`, `down_heap`, `add_entry`, `heap_metadata`), `s_timer_fn` (`sched/core.c:2738`, internal scheduler tick), `timer_interrupt` (`x86/time.c:203`, PIT/HPET IRQ), and `tasklet_softirq_action` (`tasklet.c:138`). None of those pass guest deadlines to `reprogram_timer`.
  - `xenidx.py query --tree r44 "guest timer deadline passed to reprogram_timer or stime2tsc without upper bound causing overflow" -k 15`: returned `reprogram_timer` (`x86/apic.c:1211`, confirmed TSC-deadline path lacks the overflow check present in the TMICT branch), `do_set_timer_op` (`sched/core.c:2044`, **safe**: clamps `timeout < 0` and `(timeout - NOW()) >> 50 != 0` to `NOW() + 100ms`), `compat_set_timer_op` (`sched/compat.c:41`, forwards to `do_set_timer_op`, safe), `stime2tsc` (`x86/time.c:1179`, the arithmetic overflow site), `check_update_timer` (`hvm/rtc.c:176`, bounded <= 1s), and `align_timer` (`timer.c:543`, callers bounded).
  - Direct grep of all `set_timer()` callers in `xen/common/` and `xen/arch/x86/hvm/` identified four sibling guest-controlled entry points into the same `timer_softirq_action` -> `reprogram_timer` -> `stime2tsc` sink:
    1. `do_poll()` / `SCHEDOP_poll` (`xen/common/sched/core.c:1508-1509`): passes unchecked guest `sched_poll->timeout` (`!= 0`) directly to `set_timer(&v->poll_timer, sched_poll->timeout)` while blocking the vCPU.
    2. `domain_watchdog()` / `SCHEDOP_watchdog` (`xen/common/sched/core.c:1575,1596`): passes `NOW() + SECONDS(timeout)` with `uint32_t timeout` (up to `~4.29e18` ns), which can still overflow `scale_delta` / `local_tsc + delta` on high-frequency CPUs (>= ~4.3 GHz or large `local_tsc`).
    3. `vlapic_tdt_msr_set()` (`xen/arch/x86/hvm/vlapic.c:1225-1239`): passes `NOW() + gtsc_to_gtime(d, value - guest_tsc)` via `create_periodic_time()` for HVM guests using virtual TSC-deadline mode.
    4. `start_stimer()` (`xen/arch/x86/hvm/viridian/time.c:218-223`): passes `(expiration - now) * 100ULL + NOW()` for HVM guests with Viridian enlightenments enabled.

- **Optional features / modes / parameters reach depends on:**
  - `tdt` / `tdt_enabled` (`xen/arch/x86/apic.c:49-50`, `boolean_param("tdt", tdt_enable)`): defaults to `true` in Xen (`tdt_enable = true`) whenever hardware supports `X86_FEATURE_TSC_DEADLINE` (standard on Intel Ivy Bridge+ and AMD Zen 4+; Qubes does not disable `tdt` by default, verified in `r44` Xen source; exact Qubes GRUB/xen.cfg default command line on all hardware is `unknown` in this source-only chunk, though `tdt=1` is Xen's default). Guest cannot change it.
  - `HVM_PARAM_VIRIDIAN` (only for the `start_stimer` variant, not required for `VCPUOP_set_singleshot_timer` or `SCHEDOP_poll`): disabled by default for Linux Qubes VMs, enabled for Windows HVMs (`unknown` exact libvirt/qubes-core-admin file line in this source-only pass). Guest cannot change it.
  - `VCPUOP_set_singleshot_timer` and `SCHEDOP_poll`: unconditional core hypercalls enabled for all PV, PVH, and HVM domains; no optional feature required.

- **Ratings:**
  - `defect: high` - `timer_softirq_action()` hands any non-`STIME_MAX` deadline straight to `reprogram_timer()` -> `stime2tsc()` -> `scale_delta()`, where unguarded left-shift and 64-bit wraparound produce a past TSC deadline that repeatedly re-triggers `LOCAL_TIMER_VECTOR` without retiring the timer.
  - `trigger under Qubes defaults: high` - Any default unprivileged PVH AppVM, HVM qube, driver domain, or PV64 stub domain can reach it via `VCPUOP_set_singleshot_timer` or `SCHEDOP_poll` on any x86_64 host with TSC-deadline timer enabled (`tdt=true` default). (Already reported upstream on 2026-12-16 as `XEN-KITS-stime2tsc`; DoS-only under Qubes threat model, host pCPU DoS upstream.)
