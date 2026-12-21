# Bug-Class Checklist — X43-0057 (`xen/arch/x86/time.c:1-1451`, tree `r43`)

## a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `scale_delta` (`time.c:134-149`), `stime2tsc` (`time.c:1153-1167`), `scale_reciprocal` (`time.c:154-174`), `div_frac` (`time.c:105-114`), `mul_frac` (`time.c:120-128`), `set_time_scale` (`time.c:255-278`), `mktime` (`time.c:1203-1219`), `is_cmos_port` (`time.c:1375-1404`), and `rtc_guest_read` (`time.c:1407-1451`).
- `stime2tsc` (`time.c:1153-1167`) computes `stime_delta = stime - t->stamp.local_stime` and passes it to `scale_delta(stime_delta, &sys_to_tsc)` without an upper bound. For CPUs at >= 1 GHz, `sys_to_tsc.shift` is positive (`+1` for 1.0–1.999 GHz, `+2` for 2.0–3.999 GHz, `+3` for 4.0–7.999 GHz), so `delta <<= scale->shift` at `time.c:141` truncates the top `sys_to_tsc.shift` bits of `stime_delta` for guest-controlled timeouts >= `2^(64 - sys_to_tsc.shift)` (which is `< STIME_MAX` for all CPUs >= 2.0 GHz). Additionally, `t->stamp.local_tsc + scale_delta(...)` at `time.c:1166` can wrap modulo `2^64` back to `<= rdtsc()` or `0`. Guest paths (`VCPUOP_set_singleshot_timer` at `xen/common/domain.c:1951-1975`, `SCHEDOP_poll` at `xen/common/sched/core.c:1491-1492`, `vlapic_tdt_msr_set` at `xen/arch/x86/hvm/vlapic.c:1235`, and `VCPUOP_set_periodic_timer` up to `STIME_DELTA_MAX` at `xen/common/domain.c:1939`) do not clamp `expires` below the overflow threshold before `timer_softirq_action` (`xen/common/timer.c:533-536`) calls `reprogram_timer` (`xen/arch/x86/apic.c:1309`).
- Checked `scale_delta` via `gtsc_to_gtime` (`time.c:2729` from `vlapic_tdt_msr_set` at `vlapic.c:1235`): on CPUs >= 1 GHz, `vtsc_to_ns.shift <= 0`, so `scale_delta` shifts right and does not truncate high bits; `vlapic.c:1236` clamps negative signed results to 0.
- Checked `mktime` (`time.c:1203-1219`) from `hvm/rtc.c:585,596`: inputs derive from `uint8_t` CMOS registers (`year` >= 2000 via `get_year(from_bcd(...) + 100)`, `mon`/`day`/`hour`/`min`/`sec` <= 255); unsigned arithmetic with constant divisors cannot trap.
- Checked `is_cmos_port` (`time.c:1375-1404`): for non-hardware domains (`!is_hardware_domain(d)`), `port <= 0xffff` and `bytes <= 4`, so `port + bytes` cannot wrap 32-bit `unsigned int`. Noted a hardware-domain-only omission at `time.c:1395-1401`: `for ( offs = 2; offs <= cmos_alias_mask; offs <<= 1 )` checks `offs = 2` and `offs = 4`, skipping combined offset `6` (`0x76`/`0x77`) when `cmos_alias_mask == 6`; this loop executes only when `is_hardware_domain(d)` is true (trusted dom0).
- Leads produced: `LEAD X43-0057-01`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Audited every array indexing site in `time.c:1-1451`: `opt_clocksource[0]` (`time.c:1052`, `__init`), `plt_timers[i]` (`time.c:1056,1074`, `__init`, bounded by `ARRAY_SIZE(plt_timers)`), and per-CPU fixed-offset `this_cpu(cpu_time)` (`time.c:1159,1171`).
- No guest-controlled array index exists anywhere in `time.c:1-1451`.
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Searched `time.c:1-1451` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `raw_copy_*`, `guest_handle_okay`, and domain page mappings.
- No guest memory copy or guest handle dereference occurs in `time.c:1-1451`. The only page mapping is `__map_domain_page_global(hyperv_tsc_page)` in `init_hyperv_timer` (`time.c:813`), which maps a Xen-allocated page under `#ifdef CONFIG_HYPERV_GUEST` (disabled in `r43` `xen/.config`).
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, use after free
- Checked all three spinlocks in `time.c:1-1451` and their callers across `r43`:
  - `pit_lock` (`time.c:90`): held with IRQs disabled in `timer_interrupt` (`time.c:223-232`, `spin_lock_irq`) and `read_pit_count` (`time.c:358-366`, `spin_lock_irqsave`). No inner lock is taken under `pit_lock`.
  - `platform_timer_lock` (`time.c:900`): held with IRQs disabled in `plt_overflow` (`time.c:932-952`), `platform_time_calibration` (`time.c:982-987`), `reset_platform_timer` (`time.c:1005-1010`), and `read_platform_stime` (`time.c:964-968`, which asserts `!local_irq_is_enabled()`, verified on all 7 callers: `cstate_restore_tsc`, `cpu_frequency_change`, `time_calibration_tsc_rendezvous`, `time_calibration_std_rendezvous`, `time_calibration`, `time_latch_stamps`, `init_percpu_time`). Lock nesting when PIT is active is strictly `platform_timer_lock -> pit_lock`; `NOW()` called at `plt_overflow:938` reads only `this_cpu(cpu_time)` without locking.
  - `rtc_lock` (`time.c:51`): held with `spin_lock_irqsave` in `get_cmos_time` (`time.c:1278-1295`), `probe_cmos_alias` (`time.c:1348-1356`), `rtc_guest_read` (`time.c:1439-1443`), and `rtc_guest_write` (`time.c:1492-1495`), plus `xen/common/efi/runtime.c`.
- Checked `this_cpu(cpu_time)` reads in `stime2tsc` (`time.c:1159-1166`) and `cstate_restore_tsc` (`time.c:1171-1180`): all callers (`timer_softirq_action` under `spin_lock_irq(&ts->lock)`, `hpet_broadcast_exit`, `pit_broadcast_exit`, `acpi_processor_idle`, `mwait_idle`) execute on the local CPU with IRQs disabled.
- Checked `currd->arch.cmos_idx` in `rtc_guest_read` (`time.c:1422,1440`): single-byte per-domain field, no cross-domain state or UAF window (`currd = current->domain`).
- Checked `reset_platform_timer` (`time.c:1002`): calls `kill_timer(&plt_overflow_timer)` before taking `platform_timer_lock` so it cannot deadlock against an active `plt_overflow` callback.
- Leads produced: none.

## e. Reference counts (pages, domains, RCU domain locks, grant maps)
- Checked all allocation and reference-count operations in `time.c:1-1451`.
- Only `init_hyperv_timer` (`time.c:809-819`, compiled out via `#ifdef CONFIG_HYPERV_GUEST`) allocates a page (`alloc_domheap_page(NULL, 0)`) and frees it (`free_domheap_page`) on `__map_domain_page_global` failure. No `get_page`, `get_domain`, `rcu_lock_domain_by_id`, or grant map count operations appear in this chunk.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked error returns in `init_pit` (`time.c:371-408`: restores port `0x61` before returning 0 on `count == 0`, sets `using_pit = true` only after success), `init_hpet` (`time.c:507-581`: returns 0 before updating `pts->frequency`), `init_pmtimer` (`time.c:613-621`: returns 0 before updating `pts->counter_bits`), `init_tsc` (`time.c:658-678`), `init_hyperv_timer` (`time.c:809-819`: frees page and clears `hyperv_tsc_page` on map failure), `try_platform_timer` (`time.c:1013-1033`: checks `rc <= 0` before calling `reset_platform_timer()` or updating `plt_mask`/`plt_scale`/`plt_src`), and `get_cmos_time` (`time.c:1251-1323`).
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked all loops and indirect loops in `time.c:1-1451`:
  - `scale_reciprocal` (`time.c:162`): `while ( unlikely(dividend >= scale.mul_frac) )` would spin forever if `scale.mul_frac == 0`; checked both callers (`stime2tsc` using `t->tsc_scale` and `tsc_set_info` using `d->arch.vtsc_to_ns`), which always initialize `mul_frac >= 0x40000000` via `set_time_scale` or `local_time_calibration`.
  - `set_time_scale` (`time.c:263,270`): `while ( tps32 <= MILLISECS(1000) )` would spin forever if `ticks_per_sec == 0`; checked all 5 callers (boot-only or dom0-only `cpu_frequency_change` with `freq >= 1000000u` and `tsc_set_info` with `gtsc_khz ?: cpu_khz`).
  - `plt_overflow` (`time.c:940`): wraparound catch-up loop is capped at 10 iterations.
  - `get_cmos_time` (`time.c:1274-1317`): bounded to at most 2 outer iterations (1s and 3ms inner bounds, calls `process_pending_softirqs()`), boot and host S3 only.
  - Boot-only polling loops in `read_pt_and_tsc` (`time.c:300`), `calibrate_tsc` (`time.c:328`), `init_pit` (`time.c:394`), `probe_pit_alias` (`time.c:453,461`), `read_pt_and_tmcct` (`time.c:1095`), `calibrate_apic_timer` (`time.c:1130`), and `probe_cmos_alias` (`time.c:1335,1340`).
  - Indirect unbounded IRQ/softirq loop via `stime2tsc` (`time.c:1153-1167`): when `stime2tsc(timeout)` wraps to `<= rdtsc()`, `reprogram_timer` (`apic.c:1309`) triggers an immediate `LOCAL_TIMER_VECTOR` interrupt on `spin_unlock_irq(&ts->lock)` in `timer_softirq_action` (`timer.c:539`), re-raising `TIMER_SOFTIRQ` (bit 0, highest priority in `__do_softirq` at `xen/common/softirq.c:51`) on every pass without ever expiring the far-future timer or yielding to `RCU_SOFTIRQ`, `SCHEDULE_SOFTIRQ`, or `TIME_CALIBRATE_SOFTIRQ`.
- Leads produced: `LEAD X43-0057-01`.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT`, `ASSERT_UNREACHABLE`, `BUILD_BUG_ON`, and `panic` in `time.c:1-1451` (noting `CONFIG_DEBUG` is disabled in `r43` `xen/.config`):
  - `div_frac` (`time.c:108`): `ASSERT(dividend < divisor)` guards `divl` (`#DE` if violated); callers (`set_time_scale`, `local_time_calibration`) enforce `dividend < divisor` and `divisor != 0` on host/dom0 inputs only.
  - `scale_reciprocal` (`time.c:159`): `ASSERT(scale.mul_frac != 0)` guards infinite loop / `divl`; callers always pass host/dom0-initialized `mul_frac >= 0x40000000`.
  - `timer_interrupt` (`time.c:203`): `ASSERT(local_irq_is_enabled())` (physical IRQ 0).
  - `set_time_scale` (`time.c:261`): `ASSERT(tps64 != 0)` (boot/dom0 callers always pass non-zero).
  - `init_pit` (`time.c:386`): `BUILD_BUG_ON(CALIBRATE_LATCH >> 16)` (compile-time).
  - `__read_platform_stime` (`time.c:910`): `ASSERT(spin_is_locked(&platform_timer_lock))` (all callers hold lock).
  - `read_platform_stime` (`time.c:962`): `ASSERT(!local_irq_is_enabled())` (all 7 callers disable IRQs).
  - `init_platform_timer` (`time.c:1081`), `get_cmos_time` (`time.c:1271,1320`): `panic()` on boot/S3 hardware failure only.
  - `rtc_guest_read` (`time.c:1447`): `ASSERT_UNREACHABLE()` on unexpected `port & ~cmos_alias_mask`; both callers (`pv/emul-priv-op.c:288` and `hvm/rtc.c:860`) gate entry with `is_cmos_port()`, which for non-hwdom matches only `0x70` and `0x71` (and for hwdom only `0x70..0x71` or alias pairs matching `cmos_alias_mask`), so the default branch is unreachable.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked all guest-visible return values in `time.c:1-1451` (`scale_delta`, `mktime`, `rtc_guest_read`).
- No `copy_to_guest` or struct copy to guest memory exists in this chunk. `rtc_guest_read` initializes `data = ~0` (`time.c:1411`) and reads only `currd->arch.cmos_idx` (domain-private, zero-initialized on domain creation) or gated physical RTC ports. `scale_delta` and `mktime` return fully defined scalar values.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs' state
- Checked `compat_vcpu_op` (`xen/common/compat/domain.c:119-130`) and `hypercall-defs.c:259`: `vcpu_op` (`VCPUOP_set_singleshot_timer` and `VCPUOP_set_periodic_timer`) and `sched_op` (`SCHEDOP_poll`) are exposed across PV64 (Qubes stub domains), HVM64/PVH (Qubes AppVMs and driver domains), and HVM32 (`CONFIG_COMPAT=y`). All three paths reach `stime2tsc` (`time.c:1153`) via `reprogram_timer`, affecting the shared physical CPU's LAPIC timer and thus other vCPUs/domains and host RCU/scheduling on that pCPU.
- Checked `is_cmos_port` / `rtc_guest_read` differences: PV64 stub domains reach `pv/emul-priv-op.c:288-290` (`is_cmos_port` restricts them to `0x70`/`0x71`, `rtc_guest_read` denies physical port access via `ioports_access_permitted`); HVM domains with `has_vrtc(d)` hit emulated `handle_rtc_io` (`hvm/rtc.c:872`, calling `mktime` at `hvm/rtc.c:585,596`), not `rtc_guest_read`; PVH AppVMs have `!has_vrtc(d)` and `!is_hardware_domain(d)` so `rtc_init` (`hvm/rtc.c:852`) registers no port handler.
- Leads produced: `LEAD X43-0057-01`.

## k. XSM checks (stub domain and driver domain privilege boundaries)
- Checked privilege enforcement on every path reaching `time.c:1-1451` under Qubes default dummy XSM (`CONFIG_XSM` is not set; `xen/include/xsm/dummy.h`):
  - `XEN_DOMCTL_settscinfo` / `XEN_DOMCTL_gettscinfo` (`domctl.c:801,816`) -> `tsc_set_info` -> `set_time_scale`/`scale_reciprocal`: gated by `xsm_domctl` -> `xsm_default_action(XSM_PRIV, ...)` (`dummy.h:171`), restricting access to dom0 (control domain), not stub domains or driver domains.
  - `XENPF_change_freq` (`platform_hypercall.c:65`) -> `cpu_frequency_change` -> `set_time_scale`: gated by `xsm_platform_op` (hardware domain / dom0 only).
  - `rtc_guest_read` (`time.c:1432,1437`): physical port I/O is gated by `ioports_access_permitted(currd, ...)`, which neither stub domains nor PCI driver domains hold for `0x70`/`0x71`.
  - `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, `vlapic_tdt_msr_set`: intentionally unprivileged guest operations on `current`.
- Leads produced: none.

## l. Chunk's own XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/arch/x86/time.c` has no listed XSAs (`-`).
- Checked legacy hardware port aliasing mitigation code in this chunk (`probe_pit_alias` at `time.c:432-496`, `probe_cmos_alias` at `time.c:1327-1372`, `is_cmos_port` at `time.c:1375-1404`, `rtc_guest_read` at `time.c:1407-1451`): non-hardware domains are always denied physical CMOS port access unless explicitly granted `ioports_access_permitted`; the `is_cmos_port` alias loop omission for `cmos_alias_mask == 6` (`0x76`/`0x77`) affects only the `is_hardware_domain(d)` (dom0) branch.
- Checked `scope.tsv` reachability note for `xen/arch/x86/time.c`: class `G` matches the code (`stime2tsc`, `scale_delta`, `mktime`, `is_cmos_port`, and `rtc_guest_read` are directly guest-reachable with guest-controlled inputs; 9 additional helpers are indirectly reached via host VMEXIT/C-state idle), while the generic boilerplate note in `scope.tsv` ("guest debug output reaches the console code") does not enumerate `time.c`'s actual guest entry points (vCPU timers, vLAPIC TDT MSR, HVM vRTC, and PV I/O port 0x70-0x71 emulation).
- Leads produced: none.
