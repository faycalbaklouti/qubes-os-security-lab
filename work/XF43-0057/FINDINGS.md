## LEAD X43-0057-01 | xen/arch/x86/time.c:1153 | Unbounded stime_delta overflows scale_delta() and local_tsc addition in stime2tsc(), causing host pCPU timer livelock or timer disarm

### Attacker path to the line

Multiple unprivileged guest paths enqueue a Xen per-pCPU `struct timer` with a guest-controlled far-future `s_time_t` expiry (`< STIME_MAX = 0x7fffffffffffffff`) and reach `stime2tsc()` when `reprogram_timer()` programs the host local APIC TSC-deadline MSR (`tdt_enabled == true`):

1. **PVH, HVM, and PV64 stub-domain path A (`VCPUOP_set_singleshot_timer`):**
   - `xen/include/hypercall-defs.c:259` (`vcpu_op` enabled for `pv64`, `hvm64`, `hvm32`)
   - -> `xen/arch/x86/domain.c:1610` `do_vcpu_op()` -> `:1695` `common_vcpu_op()`
   - -> `xen/common/domain.c:1951` `case VCPUOP_set_singleshot_timer:` -> `:1961` checks only `set.timeout_abs_ns < NOW()` (no upper bound) -> `:1973` `set_timer(&v->singleshot_timer, set.timeout_abs_ns)`
   - -> `xen/common/timer.c:313` `set_timer()` activates timer on current pCPU -> raises `TIMER_SOFTIRQ`
   - -> `xen/common/timer.c:460` `timer_softirq_action()` -> `:527-534` sets `this_cpu(timer_deadline)` (skipping only exact `STIME_MAX`) -> `:536` `reprogram_timer(this_cpu(timer_deadline))`
   - -> `xen/arch/x86/apic.c:1298` `reprogram_timer()` -> `:1307-1309` `if ( tdt_enabled ) wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0);`
   - -> `xen/arch/x86/time.c:1153` `stime2tsc(s_time_t stime)` -> `:1166` `scale_delta(stime_delta, &sys_to_tsc)` (`xen/arch/x86/time.c:134-149`).

2. **PVH, HVM, and PV64 stub-domain path B (`SCHEDOP_poll`):**
   - `xen/include/hypercall-defs.c:121` (`sched_op`) -> `xen/common/sched/core.c:1432` `do_poll()` -> `:1491-1492` `if ( sched_poll->timeout != 0 ) set_timer(&v->poll_timer, sched_poll->timeout);` (no upper bound, and immediately blocks the vCPU at `:1447,1495`, letting the pCPU go idle with `v->poll_timer` as its earliest deadline) -> `timer_softirq_action()` -> `reprogram_timer()` -> `stime2tsc()`.

3. **HVM and PVH path C (`MSR_IA32_TSC_DEADLINE` write):**
   - Guest `WRMSR` to `MSR_IA32_TSC_DEADLINE` -> `xen/arch/x86/hvm/vlapic.c:1217` `vlapic_tdt_msr_set(vlapic, value)` -> `:1235` `delta = gtsc_to_gtime(v->domain, value - guest_tsc)` (`delta` up to `2^64 / freq_ghz`, exceeding `2^(64 - sys_to_tsc.shift)` on all CPUs >= 2.0 GHz) -> `:1244` `create_periodic_time(..., delta, 0, ...)`
   - -> `xen/arch/x86/hvm/vpt.c:527` `pt->scheduled = NOW() + delta` -> `:551` `set_timer(&pt->timer, pt->scheduled)` -> `timer_softirq_action()` -> `reprogram_timer()` -> `stime2tsc()`.

4. **PVH, HVM, and PV64 stub-domain path D (`VCPUOP_set_periodic_timer`, CPUs >= 4.0 GHz):**
   - `xen/common/domain.c:1939` caps `set.period_ns` only at `STIME_DELTA_MAX` (`0x3fffffffffffffff`, `xen/include/xen/time.h:63`), which still exceeds `2^61` (`0x2000000000000000`) -> `vcpu_set_periodic_timer()` -> `xen/common/sched/core.c:2125` `set_timer(&v->periodic_timer, now + period)` -> `reprogram_timer()` -> `stime2tsc()`.

### What the attacker controls and what goes wrong

In `xen/arch/x86/time.c:1153-1167`:

```c
u64 stime2tsc(s_time_t stime)
{
    struct cpu_time *t;
    struct time_scale sys_to_tsc;
    s_time_t stime_delta;

    t = &this_cpu(cpu_time);
    sys_to_tsc = scale_reciprocal(t->tsc_scale);

    stime_delta = stime - t->stamp.local_stime;
    if ( stime_delta < 0 )
        stime_delta = 0;

    return t->stamp.local_tsc + scale_delta(stime_delta, &sys_to_tsc);
}
```

And in `xen/arch/x86/time.c:134-149`:

```c
u64 scale_delta(u64 delta, const struct time_scale *scale)
{
    u64 product;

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

And in `xen/arch/x86/apic.c:1307-1311`:

```c
    if ( tdt_enabled )
    {
        wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0);
        return 1;
    }
```

The attacker controls `stime` (up to `STIME_MAX - 1 = 0x7ffffffffffffffe`), and therefore controls the positive 64-bit `stime_delta = stime - t->stamp.local_stime`.

`set_time_scale()` (`time.c:255-278`) normalizes `t->tsc_scale` so `ticks_per_sec` lands in `(1e9, 2e9]`, yielding `t->tsc_scale.shift <= 0` for all CPUs >= 1.0 GHz (`0` for 1.0–2.0 GHz, `-1` for >2.0–4.0 GHz, `-2` for >4.0–8.0 GHz). `scale_reciprocal()` (`time.c:154-174`) computes `sys_to_tsc.shift = 1 - t->tsc_scale.shift` (plus 1 when `t->tsc_scale.mul_frac <= 0x80000000`), which gives:
- `sys_to_tsc.shift == +1` for CPUs in `[1.0, 2.0)` GHz;
- `sys_to_tsc.shift == +2` for CPUs in `[2.0, 4.0)` GHz;
- `sys_to_tsc.shift == +3` for CPUs in `[4.0, 8.0)` GHz.

Because `sys_to_tsc.shift > 0`, `scale_delta()` executes `delta <<= scale->shift` (`time.c:141`) on a 64-bit unsigned integer before multiplying, silently discarding the top `sys_to_tsc.shift` bits:

- **Consequence 1 (`shown`): shift-truncation wrap to a past TSC deadline.** On any CPU >= 2.0 GHz (`sys_to_tsc.shift >= 2`), `2^(64 - sys_to_tsc.shift)` is `0x4000000000000000` (for 2.0–3.999 GHz) or `0x2000000000000000` (for 4.0–7.999 GHz), both strictly less than `STIME_MAX`. Supplying `stime` such that `stime_delta = 2^(64 - sys_to_tsc.shift) + eps` (with `0 <= eps < now - local_stime`) shifts the high bit out in `delta <<= sys_to_tsc.shift`, so `scale_delta()` returns only `scale_delta(eps, &sys_to_tsc)` (0 when `eps == 0`), and `stime2tsc(stime)` returns `t->stamp.local_tsc + scale_delta(eps) <= rdtsc()`.
- **Consequence 2 (`shown`): 64-bit unsigned addition wraparound to a past TSC deadline or to 0.** Even when `stime_delta < 2^(64 - sys_to_tsc.shift)` (including CPUs in `[1.0, 2.0)` GHz once `t->stamp.local_tsc` is large enough), `t->stamp.local_tsc + scale_delta(stime_delta, &sys_to_tsc)` at `time.c:1166` wraps modulo `2^64`. If the sum wraps to `0`, `wrmsrl(MSR_IA32_TSC_DEADLINE, 0)` disarms the pCPU's LAPIC timer completely; if it wraps into `[1, rdtsc()]`, the hardware timer fires immediately.
- **Consequence 3 (`shown`): permanent host pCPU IRQ/softirq livelock.** When the guest's far-future timer is the earliest timer on a pCPU (for example, on any non-boot pCPU where `calibration_timer` and `plt_overflow_timer` do not reside, once the vCPU blocks or runs as the only runnable vCPU), `timer_softirq_action()` (`xen/common/timer.c:527-539`) calls `reprogram_timer(deadline)` under `spin_lock_irq(&ts->lock)`. Writing a non-zero value `<= rdtsc()` to `MSR_IA32_TSC_DEADLINE` immediately pends `LOCAL_TIMER_VECTOR`. As soon as `spin_unlock_irq(&ts->lock)` (`timer.c:539`) re-enables interrupts, `apic_timer_interrupt()` (`apic.c:1322-1326`) fires and raises `TIMER_SOFTIRQ` (bit 0, `xen/include/xen/softirq.h:6`). Back in `__do_softirq()` (`xen/common/softirq.c:51`), `ffsl(pending) - 1` always selects bit 0 (`TIMER_SOFTIRQ`) ahead of `RCU_SOFTIRQ` (bit 1), `SCHEDULE_SOFTIRQ` (bit 3), and `TIME_CALIBRATE_SOFTIRQ` (bit 7, `xen/arch/x86/include/asm/softirq.h:7`). Because `t->expires > now`, the timer never expires and `reprogram_timer()` writes the same wrapped past deadline again in an infinite loop.
- **Consequence 4 (`inferred`): host-wide RCU stall, IPI/scheduler starvation, or watchdog crash.** Because `TIME_CALIBRATE_SOFTIRQ`, `RCU_SOFTIRQ`, and `SCHEDULE_SOFTIRQ` never run on the livelocked pCPU, `t->stamp.local_stime` never advances to shift `stime_delta` out of the wrap window, the pCPU stops scheduling all other domains' vCPUs, host RCU grace periods stall, and if Xen's NMI watchdog is enabled or dom0 blocks on that pCPU/RCU, the entire host hangs or panics.

### Preconditions under Qubes defaults

- **Domain types:** Any unprivileged PVH AppVM, HVM qube, driver domain (sys-net, sys-usb), or PV64 stub domain can reach `VCPUOP_set_singleshot_timer` and `SCHEDOP_poll`; any PVH or HVM domain with APIC enabled can also reach `vlapic_tdt_msr_set`.
- **Host hardware/config:** Host CPU supports `X86_FEATURE_TSC_DEADLINE` (standard on Intel Sandy Bridge+ and AMD Zen 4+) so `tdt_enabled == true`, and CPU TSC frequency >= 2.0 GHz for immediate shift truncation (or >= 1.0 GHz after sufficient uptime for addition wraparound). The guest's timer must become the earliest timer on its pCPU (straightforward on any pCPU other than CPU 0, e.g., when blocking via `SCHEDOP_poll` or `HLT`).
- **XSM:** No special privilege required; dummy XSM (`CONFIG_XSM` off) allows all domains to invoke `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, and `MSR_IA32_TSC_DEADLINE` writes for their own vCPUs.
- **Not established from source alone:** Whether a specific Qubes host's Xen command line enables the NMI watchdog (which converts the pCPU livelock into an immediate host panic) or runs a CPU below 2.0 GHz; also whether the Credit2 scheduler leaves any shorter-period background timer on an idle non-boot pCPU under all Qubes workloads (note `calibration_timer` and `plt_overflow_timer` are pinned to CPU 0).

### Decisive observation for a lab test

On a live Qubes OS 4.3.2 / Xen 4.19.6 host with `tdt_enabled == true` and CPU frequency >= 2.0 GHz:
- Observe an unprivileged guest vCPU scheduled on a non-boot pCPU programming a single-shot timer (via `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, or `MSR_IA32_TSC_DEADLINE`) with a positive future deadline such that `timeout - local_stime` equals `2^(64 - sys_to_tsc.shift)` (e.g. `0x4000000000000000` on a 2.0–3.999 GHz host) and then blocking.
- **Before fix:** The target pCPU stops scheduling other vCPUs (and stops completing RCU callbacks / softirqs), `apic_timer` interrupt counters (`xl debug-keys c` / perfc) climb continuously at maximum rate while the far-future timer remains un-expired on that pCPU's timer heap (`xl debug-keys t`), and tasks pinned to that pCPU time out with 0 progress.
- **After fix (clamping/saturating `stime2tsc()` or capping `reprogram_timer()` / `set_timer()` delta):** The target pCPU enters idle normally, `apic_timer` interrupt rate stays normal, and other vCPUs scheduled on that pCPU continue to run without stall.

### Duplicate search

- **Upstream git history (`ssh aws`, `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):**
  - `git log -L :stime2tsc:xen/arch/x86/time.c` shows commit `4fb768fc38` (2026-03-30, Jan Beulich, *"x86/time: adjust handling of negative delta in stime2tsc()"*) only skipped `scale_delta()` when `stime_delta <= 0`. Neither `stime2tsc()` nor `scale_delta()` (last touched by `5ecc04d9e0`, 2026-01-14, making it `static`) nor `reprogram_timer()`'s `tdt_enabled` branch (last touched by `fd1291a826`, 2010) fixes positive `stime_delta` shift truncation or 64-bit wraparound in newest upstream `dev-qubes`.
  - Contrast `git log -L :reprogram_timer:xen/arch/x86/apic.c`: commit `4f14d97a62` (2026-04-16, *"x86/APIC: handle overflow in TMICT calculation"*) added `__builtin_umull_overflow(bus_scale, expire, &product)` to the non-TDT TMICT branch only (present in `r44`, absent in `r43`).
- **`xsa-history.tsv`:** Lists no XSAs (`-`) for `xen/arch/x86/time.c`.
- **Tracker search (`ssh aws`, `/srv/qubes-lab/tracker/`): KNOWN DUPLICATE.**
  - Previously found in `EXP-U19` (`EXP-U19-02`), verified in `EXP-U19-ver` (`EXP-U19-ver-02-stime2tsc-saturate-rfc`), packaged in `XEN-KITS-PUBLIC` (`XEN-KITS-stime2tsc`), published in tracker `proofs/xenproject__xen__stime2tsc-overflow` and `proofs/xenproject__xen__kits-2026-12-15/`, and **already mailed to `security@xenproject.org` on 2026-12-16 18:55 UTC** (`ops/completion-2026-12-12/ACTIONS.md:859`: *"x86/time: a far single-shot timer can stop scheduling on a host CPU"*). Also flagged as a duplicate in `EXP-U56-ver` and `XV-003` (`X44-0017-02`). Do not re-submit.

### Comparison with the other tree (`r44`)

`r44` (`xen/arch/x86/time.c:1179-1199` for `stime2tsc()`, `:136-151` for `scale_delta()`, `xen/arch/x86/apic.c:1220-1224` for `reprogram_timer()`, `xen/common/domain.c:2253-2278` for `VCPUOP_set_singleshot_timer`) has the **same defect**. `r44` incorporates upstream commit `4fb768fc38` (which skips `scale_delta` only when `stime_delta <= 0`), leaving both the `delta <<= scale->shift` truncation for positive `stime_delta` and the `t->stamp.local_tsc + delta` 64-bit wraparound unfixed. In `r44`, only the non-TDT `APIC_TMICT` branch in `reprogram_timer()` (`apic.c:1226-1234`) gained `__builtin_umull_overflow()` via commit `4f14d97a62`.

### Variants checked (`xenidx.py`)

Ran `xenidx.py similar r43:xen/arch/x86/time.c:stime2tsc -k 15` and `xenidx.py query --tree r43 "convert nanoseconds timeout to hardware timer ticks with shift overflow or wraparound" -k 15`. Inspected hits:
- `xen/arch/x86/hpet.c:ns2ticks` (117-123, query rank 1): **not vulnerable** — caller `reprogram_hpet_evt_channel()` (`hpet.c:170-171`) clamps `delta` to `[MIN_DELTA_NS, MAX_DELTA_NS]` before calling `ns2ticks()`.
- `xen/arch/x86/apic.c:reprogram_timer` (non-TDT `APIC_TMICT` branch, `apic.c:1313-1315` in `r43`): **same bug class on `tdt=off` in `r43` only** — `(bus_scale * expire) >> BUS_SCALE_SHIFT` overflows 64 bits on large `expire` in `r43` (fixed in `r44` by upstream commit `4f14d97a62`). Outside chunk X43-0057.
- `xen/common/sched/core.c:do_set_timer_op` (2011-2045, query rank 11): **protected** — explicitly checks `timeout < 0 || (offset > 0 && (uint32_t)(offset >> 50) != 0)` (`core.c:2020-2021`) and clamps to `NOW() + 100ms`, confirming Xen's timer subsystem requires callers (or `stime2tsc`) to bound far-future guest deadlines.
- `xen/arch/x86/time.c:get_s_time_fixed` (1531-1547, similar rank 2) and `tsc_ticks2ns` (1554-1559, similar rank 12): **not vulnerable** — use `t->tsc_scale` (`shift <= 0` on >= 1 GHz CPUs) on host TSC values.
- `xen/arch/x86/time.c:gtsc_to_gtime` (2727-2734, similar rank 3): **not vulnerable itself on >= 1 GHz CPUs** (`vtsc_to_ns.shift <= 0`), though its output feeds `vlapic_tdt_msr_set` -> `create_periodic_time` -> `stime2tsc()`.
- `xen/arch/x86/time.c:gtime_to_gtsc` (2715-2725, similar rank 6): uses `ns_to_vtsc` (`shift > 0`), but its `time` input is host system time (`now` / `hvm_get_guest_time_fixed`), not guest-controlled.
- `xen/arch/x86/time.c:acpi_pm_tick_to_ns` (641-644, query rank 3) and `__read_platform_stime` (907-912, similar rank 4): **not vulnerable** — host-only C-state / platform counter deltas.
- `xen/arch/x86/hvm/viridian/time.c:trc_val` (81-89, similar rank 10): **not vulnerable** — uses `hv_scale_tsc()` (128-bit `mulq`, no left-shift truncation).

### Optional features, modes, and parameters

- **Xen `tdt` boot parameter (`tdt_enable`):** Qubes default is **enabled (`true`)**. Source: `xen/arch/x86/apic.c:47` (`static bool __initdata tdt_enable = true;`), and `qubes-vmm-xen/xen.spec.in` (`GRUB_CMDLINE_XEN_DEFAULT` at lines 779, 783) does not set `tdt=off`. Guest cannot change it. Requires host CPU `X86_FEATURE_TSC_DEADLINE`.
- **Guest `virt_mode` (PVH / HVM / PV64 stubdom):** Qubes defaults are PVH for AppVMs, HVM with PV64 Linux stub domain for PCI driver domains (`sys-net`, `sys-usb`) and HVM qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261,840`, `qubes-core-admin/templates/libvirt/xen.xml:79-109`). `vcpu_op` and `sched_op` are enabled for all three modes (`xen/include/hypercall-defs.c:120-121,259`). Guest cannot change its `virt_mode`.
- **HVM/PVH `<apic/>` (for vLAPIC TDT MSR path C):** Qubes default is **enabled** for all non-PV qubes (`qubes-core-admin/templates/libvirt/xen.xml:79-83`). Guest cannot change domain feature flags, though it controls its own vLAPIC LVTT mode (`MSR_IA32_TSC_DEADLINE`).
- **XSM (`CONFIG_XSM`):** Qubes default is **disabled** (`# CONFIG_XSM is not set` in `trees/r43/xen/.config`); dummy policy allows unprivileged guests to call `vcpu_op` and `sched_op` on themselves. Guest cannot change it.
- **Host NMI watchdog (`watchdog` Xen boot param):** `unknown` from the checked repos (not set in `qubes-vmm-xen/xen.spec.in`); determines only whether the pCPU livelock escalates to a watchdog panic versus persistent pCPU/RCU hang.

### Ratings

- `defect: high` — Unconditional 64-bit left-shift truncation in `scale_delta(stime_delta, &sys_to_tsc)` and unchecked 64-bit wraparound in `t->stamp.local_tsc + scale_delta(...)` directly turn valid positive future `s_time_t` deadlines into past TSC deadlines (or `0`, disarming the timer), causing an infinite LAPIC timer IRQ + `TIMER_SOFTIRQ` livelock on the host pCPU.
- `trigger under Qubes defaults: high` — Reachable by any default unprivileged PVH AppVM, HVM qube, driver domain, or PV64 stub domain via `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, or `MSR_IA32_TSC_DEADLINE` on standard x86-64 hardware (`tdt_enabled == true`, CPU >= 2.0 GHz), with no non-default Xen or Qubes option required (already independently confirmed and reported on 2026-12-16 as `XEN-KITS-stime2tsc`).
