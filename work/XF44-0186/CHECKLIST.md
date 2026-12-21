# Bug-Class Checklist — X44-0186 (`xen/arch/x86/time.c:1-1490`, tree `r44`)

Scope note cross-check against `scope.tsv`:
- `scope.tsv` carries the generic G10 bucket text ("core services every hypercall and exit path uses (locks, RCU, timers, scheduling, allocation, string and page helpers, speculation thunks); guest debug output reaches the console code").
- In `xen/arch/x86/time.c:1-1490`, there is no console or guest debug output code. Six of the 51 functions are reachable from untrusted domains under Qubes OS defaults: `scale_delta` (136-151), `scale_reciprocal` (156-176), and `stime2tsc` (1179-1199) via PV/PVH/HVM timer and TSC paths; `mktime` (1235-1251) via HVM virtual RTC (`xen/arch/x86/hvm/rtc.c:585,596`); and `is_cmos_port` (1413-1442) and `rtc_guest_read` (1445-1490) via PV64 stub-domain I/O port traps (`xen/arch/x86/pv/emul-priv-op.c:222,292,294,434`).
- The remaining 45 functions consist of 7 functions compiled out by Kconfig (`CONFIG_XEN_GUEST` / `CONFIG_HYPERV_GUEST`) and 38 boot (`__init` / `__initcall`), hardware-IRQ, host-calibration, C-state, or dom0-only (`XSM_PRIV`) functions.

## a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `scale_delta` (`time.c:136-151`): left shift `delta <<= scale->shift` (`time.c:143`) truncates high bits modulo 2^64 when `scale->shift > 0`, and `mulq; shrd $32` (`time.c:145-148`) truncates products >= 2^96. Traced both guest-influenced callers:
  - `gtsc_to_gtime` (`time.c:2876`) called from `vlapic_tdt_msr_set` (`xen/arch/x86/hvm/vlapic.c:1227`): passes guest 64-bit `value - guest_tsc`; `vlapic_tdt_msr_set` clamps negative `int64_t` to 0 (`vlapic.c:1228`), and the result only schedules that guest's own virtual LAPIC timer, EXCEPT that a large positive `delta` feeds into `create_periodic_time` -> `set_timer` -> `reprogram_timer` -> `stime2tsc`.
  - `stime2tsc` (`time.c:1179-1199`): called from `reprogram_timer` (`xen/arch/x86/apic.c:1222`) with `s_time_t stime` up to `STIME_MAX - 1` from `VCPUOP_set_singleshot_timer` (`xen/common/domain.c:2275`), `SCHEDOP_poll` (`xen/common/sched/core.c:1509`), and `vlapic_tdt_msr_set` (`xen/arch/x86/hvm/vlapic.c:1236`). Neither the guest entry points nor `set_timer`, `timer_softirq_action`, `reprogram_timer`, or `stime2tsc` apply an upper bound or overflow saturation; `scale_delta(stime_delta, &sys_to_tsc)` overflows `delta <<= sys_to_tsc.shift` for TSC >= 2.0 GHz (`sys_to_tsc.shift >= 2`) and `t->stamp.local_tsc + delta` (`time.c:1198`) can also wrap modulo 2^64.
- Checked `scale_reciprocal` (`time.c:156-176`): verified `scale.mul_frac` is always computed by `set_time_scale` (`time.c:257-280`, producing `[0x80000000, 0xffffffff]`) or `local_time_calibration` (`time.c:1994-2040`, producing `>= 0x40000000`), never 0, and the `while` loop shifts `dividend` strictly below `scale.mul_frac` before `divl`.
- Checked `div_frac` (`time.c:107-116`) and `set_time_scale` (`time.c:257-280`): only invoked from host boot/calibration and dom0-only `XEN_DOMCTL_settscinfo` (`domctl.c:550,904`) / `XENPF_change_freq` (`platform_hypercall.c:254,513`).
- Checked `mktime` (`time.c:1235-1251`): traced caller `rtc_set_time` (`xen/arch/x86/hvm/rtc.c:585-597`); guest CMOS bytes are converted by `from_bcd`/`convert_hour`/`get_year` into `year` in `[2000, 2255]` and `mon`/`day`/`hour`/`min`/`sec` in `[0, 255]`. Checked `mon == 0` underflow of `mon -= 2` cast to `(int)` (`time.c:1240`), which wraps cleanly into `mon += 12` (`10`) and `year -= 1`, and checked all unsigned multiplications against 32-bit/64-bit bounds.
- Checked `is_cmos_port` (`time.c:1413-1442`): traced callers in `xen/arch/x86/pv/emul-priv-op.c:222,292,434`, `xen/arch/x86/hvm/rtc.c:860`, and `xen/arch/x86/setup.c:2328`. `port` is at most `0x10002` and `bytes` is 1, 2, or 4, so `port + bytes` cannot overflow `unsigned int`. Observed a dom0-only loop issue at `time.c:1433-1439`: `for ( offs = 2; offs <= cmos_alias_mask; offs <<= 1 )` tests only single-bit powers of two (`2`, `4`) and skips `offs == 6` (ports `0x76-0x77`) when `cmos_alias_mask == 6`; non-hardware domains return earlier at `time.c:1417-1418` and lack `ioport_caps` for `0x70-0x77`.
- Checked `rtc_guest_read` (`time.c:1445-1490`): `port` is constrained by `is_cmos_port` (`0x70` or `0x71` for non-dom0), `cmos_alias_mask` only has bits in `{2, 4}` (`time.c:1373,1403`), shift `0xff >> (port == RTC_PORT(0))` is 0 or 1, and `port - 1` executes only for `RTC_PORT(1)` (`port >= 0x71`).
- Leads produced: `X44-0186-01`

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array indexing expression in `xen/arch/x86/time.c:1-1490`: `opt_clocksource[10]` (`time.c:49,1078`), `s[20]` (`time.c:284`), and `plt_timers[i]` (`time.c:1063,1082,1100`).
- All three sit in `__init` or boot-only code (`freq_string`, `init_platform_timer`) with no guest-controlled index.
- Leads produced: none

## c. Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Grepped `xen/arch/x86/time.c:1-1490` for `copy_from_guest`, `copy_to_guest`, `__copy_`, `guest_handle`, and guest pointer dereferences.
- None of the 51 functions in lines 1-1490 read or write guest memory directly (guest `vcpu_time_info` updates are in the second half of `time.c` past line 1490).
- Leads produced: none

## d. Locking (missing lock, lock order, lock dropped before state reuse, RCU, teardown races, UAF)
- Audited `pit_lock` (`time.c:92,225,234,360,368`), `platform_timer_lock` (`time.c:926,936,958,978,990,994,1008,1013,1031,1036`), and `rtc_lock` (`time.c:53,1263,1297,1386,1394,1477,1481`).
- Verified lock ordering when `plt_src` is PIT: `plt_overflow` (`time.c:958-960`), `read_platform_stime` (`time.c:990-991`), and `platform_time_calibration` (`time.c:1008-1009`) acquire `platform_timer_lock` then `pit_lock` inside `read_pit_count`; `timer_interrupt` (`time.c:225`) acquires only `pit_lock`, with IRQs disabled under both locks, so no ABBA cycle exists.
- Checked lockless reads of `this_cpu(cpu_time)` in `stime2tsc` (`time.c:1181-1199`): callers (`timer_softirq_action` under `spin_lock_irq(&ts->lock)` at `timer.c:498`, `hpet_broadcast_exit` / `pit_broadcast_exit` during idle exit, and `cstate_restore_tsc`) execute on the same CPU as `local_time_calibration` (`TIME_CALIBRATE_SOFTIRQ`) and `cpu_frequency_change` (`continue_hypercall_on_cpu`), preventing concurrent modification of `this_cpu(cpu_time)`.
- Checked `currd->arch.cmos_idx` in `rtc_guest_read` (`time.c:1460,1478`) against `rtc_guest_write` (`time.c:1508`): single `uint8_t` per-domain field; concurrent vCPU access within the same guest only affects that domain's own latched byte, and physical port I/O is blocked for untrusted domains by `ioports_access_permitted`.
- Checked RCU/domain/vCPU lifecycle: no domain/vCPU pointers are stored or dereferenced across sleep/teardown in lines 1-1490 (`rtc_guest_read` uses `current->domain`).
- Leads produced: none

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant counts)
- Checked all allocation and refcount calls in `xen/arch/x86/time.c:1-1490`.
- Only `alloc_domheap_page` / `free_domheap_page` appear (`time.c:835,842`), inside `#ifdef CONFIG_HYPERV_GUEST` (`init_hyperv_timer`, compiled out in Qubes `xen/.config`). No page, domain, or grant refcount manipulation occurs in any built function in this chunk.
- Leads produced: none

## f. Error paths leaving state half-updated
- Checked error return paths in `init_pit` (`time.c:404-407`: sets `using_pit = true` only after confirming `count != 0`), `init_hpet` (`time.c:577-580`: updates `pts->frequency` only if `hpet_rate != 0 && !disable_hpet`), `init_pmtimer` (`time.c:617-620`), `init_tsc` (`time.c:664-679`), `try_platform_timer` (`time.c:1043-1056`: updates `plt_*` globals only if `rc > 0`), `init_platform_timer` (`time.c:1090-1107`), `cmos_rtc_probe` (`time.c:1328-1342`), and `rtc_guest_read` (`time.c:1475-1486`: returns `~0` without side effects when `ioports_access_permitted` fails).
- Leads produced: none

## g. Hypercall continuations and preemption (guest-controlled counters, unbounded work without preemption)
- No hypercall continuation or loop over a guest-controlled count exists directly in `xen/arch/x86/time.c:1-1490`.
- However, `stime2tsc` (`time.c:1179-1199`), when reached from `reprogram_timer` (`xen/arch/x86/apic.c:1222`) on a guest-supplied far-future timer deadline (`VCPUOP_set_singleshot_timer`, `SCHEDOP_poll`, or `WRMSR MSR_IA32_TSC_DEADLINE`), wraps the TSC deadline into the past; this causes an unbounded, non-preemptible `apic_timer_interrupt` -> `TIMER_SOFTIRQ` (`bit 0`) loop inside `__do_softirq` (`xen/common/softirq.c:36-54`) that permanently starves `RCU_SOFTIRQ`, `SCHEDULE_SOFTIRQ`, and `TIME_CALIBRATE_SOFTIRQ` on that pCPU.
- Checked bounded loops in `__get_cmos_time` (`time.c:1267-1276`, boot/S3 only), `probe_pit_alias` (`time.c:455-491`, `__init`), `probe_cmos_alias` (`time.c:1373-1407`, `__init`, calls `process_pending_softirqs()`), `scale_reciprocal` (`time.c:164-168`, terminates in <= 31 shifts since `scale.mul_frac != 0`), and `plt_overflow` (`time.c:966-973`, bounded at 10 iterations, host timer only).
- Leads produced: `X44-0186-01`

## h. Debug-only `ASSERT()` checks, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every assertion/panic site in `xen/arch/x86/time.c:1-1490`:
  - `ASSERT(dividend < divisor)` (`time.c:110` in `div_frac`): not guest-reachable.
  - `ASSERT(scale.mul_frac != 0)` (`time.c:161` in `scale_reciprocal`): verified `set_time_scale` and `local_time_calibration` (`time.c:1994-2040`) never produce `mul_frac == 0`.
  - `ASSERT(local_irq_is_enabled())` (`time.c:205` in `timer_interrupt`): hardware IRQ 0 only.
  - `ASSERT(tps64 != 0)` (`time.c:263` in `set_time_scale`): not guest-reachable.
  - `ASSERT(xen_guest)` / `ASSERT_UNREACHABLE()` (`time.c:799,811` in `read_xen_wallclock`): unreachable with `CONFIG_XEN_GUEST` unset.
  - `ASSERT(spin_is_locked(&platform_timer_lock))` (`time.c:936`) and `ASSERT(!local_irq_is_enabled())` (`time.c:988`): host calibration/timer paths only.
  - `panic(...)` (`time.c:1107` in `__init init_platform_timer`) and `ASSERT_UNREACHABLE()` (`time.c:1349` in `__init cmos_rtc_probe`): boot-only.
  - `ASSERT_UNREACHABLE()` (`time.c:1485` in `rtc_guest_read`): unreachable from both callers (`pv/emul-priv-op.c:292` and `hvm/rtc.c:860`) because `is_cmos_port()` runs first and `cmos_alias_mask` only contains bits `{2, 4}`, so `port & ~cmos_alias_mask` is always `RTC_PORT(0)` or `RTC_PORT(1)`.
- Leads produced: none

## i. Uninitialized data copied to a guest (padding, partial structures)
- Checked all return values and writes visible to guests in `xen/arch/x86/time.c:1-1490`.
- `rtc_guest_read` (`time.c:1445-1490`) initializes `unsigned int data = ~0` (`time.c:1449`) and overwrites it with masked `currd->arch.cmos_idx` or `inb(port)` (gated by `ioports_access_permitted`). No structs with padding are copied to guests in lines 1-1490.
- Leads produced: none

## j. 32-bit compat translation; PV vs HVM vs PVH path differences; state of other vCPUs
- Verified `CONFIG_PV32` is not set in `r44` `xen/.config` (PV guests are PV64, e.g., Qubes Linux stub domains; 32-bit HVM guests can still invoke compat hypercalls via `compat_vcpu_op` -> `compat_common_vcpu_op` -> `common_vcpu_op`).
- Checked PV vs PVH vs HVM paths for guest-reachable functions in this chunk:
  - `stime2tsc`: reachable from PV64, PVH, and HVM via `VCPUOP_set_singleshot_timer` (`xen/include/hypercall-defs.c:260` -> `xen/common/domain.c:2275`) and `SCHEDOP_poll` (`xen/common/sched/core.c:1509`), plus from HVM via `WRMSR MSR_IA32_TSC_DEADLINE` (`xen/arch/x86/hvm/hvm.c:3699` -> `vlapic_tdt_msr_set` -> `create_periodic_time`).
  - `mktime`: reachable only from HVM virtual RTC (`xen/arch/x86/hvm/rtc.c:585,596`).
  - `is_cmos_port` / `rtc_guest_read`: reachable from PV64 stub domains via `pv/emul-priv-op.c:222,292,294,434`; for PVH/HVM, `hw_rtc_io` is registered only when `!has_vrtc(d) && is_hardware_domain(d)` (`xen/arch/x86/hvm/rtc.c:848-863`), while HVM domains use virtual `handle_rtc_io`.
- Checked cross-vCPU state: `rtc_guest_read` / `rtc_guest_write` share `currd->arch.cmos_idx` (`uint8_t`) within a single domain only; `stime2tsc` reads `this_cpu(cpu_time)` on the local pCPU only.
- Leads produced: `X44-0186-01` (cross-domain-type reachability noted)

## k. XSM checks (privileged operations reachable by stub domains or driver domains)
- Verified `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, `xen/include/xsm/dummy.h:151-175`) restricts `XEN_DOMCTL_settscinfo` (`tsc_set_info` -> `set_time_scale`, `div_frac`, `scale_reciprocal`) to `is_control_domain()` (dom0 only; not in the `XSM_DM_PRIV` set).
- Verified `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:254`, `dummy.h:606`) restricts `XENPF_change_freq` (`cpu_frequency_change`) and `XENPF_enter_acpi_sleep` (`time_suspend` / `time_resume`) to dom0 only.
- Verified `xsm_sysctl(XSM_PRIV, op)` (`dummy.h:177`) restricts `XEN_SYSCTL_pm_op` (`acpi_pm_tick_to_ns`) to dom0 only.
- Verified `rtc_guest_read` (`time.c:1470,1475`) gates all physical CMOS port I/O with `ioports_access_permitted()`, which denies `0x70-0x77` to stub domains and driver domains under Qubes defaults.
- Leads produced: none

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/arch/x86/time.c` has `-` (no historical XSA fix commits recorded against this file).
- Checked `git log -L :stime2tsc:xen/arch/x86/time.c` in `/srv/qubes-lab/repos/xen` on `aws`: commit `4fb768fc38` ("x86/time: adjust handling of negative delta in stime2tsc()") only addressed negative `stime_delta`, leaving positive-delta overflow unaddressed.
- Leads produced: `X44-0186-01`
