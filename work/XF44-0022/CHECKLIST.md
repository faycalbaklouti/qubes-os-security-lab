# Bug-Class Checklist: X44-0022 (`xen/common/sched/core.c:1448-2943`)

Tree: `r44` (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue; `CONFIG_COMPAT=y`, `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32` unset, `CONFIG_XSM` unset, `CONFIG_DEBUG` unset, `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y`).
Lines reviewed: `xen/common/sched/core.c:1448-2943` (42 functions, all `built=yes`).

## `scope.tsv` Reachability Check

`scope.tsv` lists `xen/common/sched/core.c` as class `G` with the generic G01 group note: *"hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"*.

- Class `G` is accurate: unprivileged PVH/HVM qubes, PV64 stub domains, and driver domains directly reach `do_sched_op` / `compat_sched_op` (`__HYPERVISOR_sched_op`), `do_set_timer_op` / `compat_set_timer_op` (`__HYPERVISOR_set_timer_op`), `do_poll`, `vcpu_yield`, `domain_watchdog`, `domain_watchdog_timeout`, `vcpu_set_periodic_timer` / `vcpu_periodic_timer_work_locked` / `vcpu_periodic_timer_work` (via `VCPUOP_set_periodic_timer` / `VCPUOP_stop_periodic_timer`), `vcpu_temporary_affinity` (via `vcpu_reset` on HVM INIT-SIPI/S3 with `cpu=NR_CPUS`), and the scheduling/timer softirq paths (`schedule`, `sched_slave`, `do_schedule`, `sched_switch_units`, `sched_context_switch`, `sched_context_switched`, `vcpu_context_saved`, `unit_context_saved`, `sched_force_context_switch`, `sched_tasklet_check`, `sched_tasklet_check_cpu`, `s_timer_fn`, `vcpu_periodic_timer_fn`, `vcpu_singleshot_timer_fn`, `poll_timer_fn`).
- Stub domains (`XSM_DM_PRIV`) additionally reach `SCHEDOP_remote_shutdown` (`core.c:1974-1995`) on their target HVM domain.
- Inaccuracies in `scope.tsv`'s generic note for this chunk:
  - The domctl handlers in this chunk (`vcpu_affinity_domctl` at `1706-1813` and `sched_adjust` at `2089-2117`) are NOT in the stub-domain `XSM_DM_PRIV` subset; both sit behind `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`) and are dom0-only under Qubes defaults.
  - `SCHEDOP_pin_override` (`core.c:2010-2031`) is gated by `is_hardware_domain(current->domain)` (`core.c:2016`), so only dom0 reaches it.
  - Sysctl handlers (`scheduler_id`, `sched_adjust_global`), node-affinity helpers (`alloc_affinity_masks`, `free_affinity_masks`, `domain_update_node_aff`), `watchdog_domain_init`, and CPU hotplug/cpupool functions (`sched_alloc_res`, `sched_res_free`, `cpu_schedule_down`, `cpu_schedule_up`, `sched_rm_cpu`, `cpu_schedule_callback`) are boot/dom0-only.
  - `sched_wait_rendezvous_in` (`2512-2607`) is only entered when `sr->granularity > 1` (`sched-gran` != `cpu`); Qubes defaults use `sched-gran=cpu` and `smt=off` (`qubes-vmm-xen/xen.spec.in:769-779`).
  - `physdev_op`, `xen_version`, `multicall`, and guest-memory copy helpers are not in `xen/common/sched/core.c`.

## Bug-Class Review

### (a) Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `do_poll` (`core.c:1449-1521`): checked `sched_poll->nr_ports` (`unsigned int`, checked `> 128` at `1458`, `128 * sizeof(evtchn_port_t) = 512` bytes, no overflow in `guest_handle_okay` at `1461`), `port` (`evtchn_port_t`, validated in `evtchn_port_poll` with `d->max_evtchn_port <= INT_MAX` and port 0 `ECS_FREE`, so `v->poll_evtchn = port` at `1506` stays in `[1, INT_MAX]`), and `sched_poll->timeout` (`uint64_t` passed unclamped to `set_timer(&v->poll_timer, sched_poll->timeout)` at `1508-1509`). Missing upper bound on `sched_poll->timeout` allows far-future deadlines `>= local_stime + 2^(64 - sys_to_tsc.shift)` that overflow `stime2tsc()` (`xen/arch/x86/time.c:1179-1199`).
- `domain_watchdog` (`core.c:1562-1601`): checked `id` (`uint32_t`, bounded `id > NR_DOMAIN_WATCHDOG_TIMERS` where `NR_DOMAIN_WATCHDOG_TIMERS == 2` at `1564`, `id == 0` handled at `1569-1580`, then `id -= 1` yielding `0` or `1`) and `timeout` (`uint32_t`, `SECONDS(timeout)` up to `4,294,967,295 * 10^9 = 0x3b9ac9ffc4653600` ns at `1575` and `1596`). Missing upper bound on `timeout` allows deadlines `> local_stime + 2^61` ns on >=4.0 GHz CPUs (`sys_to_tsc.shift == +3`), overflowing `stime2tsc()` on pCPU 0.
- `vcpu_periodic_timer_work_locked` (`core.c:2146-2163`) and `vcpu_set_periodic_timer` (`core.c:2179-2190`): caller `VCPUOP_set_periodic_timer` (`xen/common/domain.c:2238-2242`) bounds `period_ns` to `[MILLISECS(1), STIME_DELTA_MAX]` (`0x3fffffffffffffff = 2^62 - 1`), which avoids `s_time_t` sign overflow in `now + v->periodic_period` (`2152, 2158`), but adding `v->periodic_last_event` or `now` (`> local_stime`) produces `expires - local_stime >= 2^62` ns on >=2.0 GHz CPUs (`sys_to_tsc.shift >= +2`), overflowing `stime2tsc()`.
- `do_set_timer_op` (`core.c:2044-2078`): checked `timeout == 0` (`2049`), `timeout < 0` (`2053`, short-circuiting before using `offset`), and `(offset > 0) && ((uint32_t)(offset >> 50) != 0)` (`2054`, where `offset >> 50` fits in 13 bits and clamps offsets `>= 2^50` ns to `NOW() + 100ms`). Safe against `stime2tsc()` overflow.
- `do_sched_op` (`core.c:1907-2039`): checked `cmd` switch (`1911-2036`), `(u8)sched_shutdown.reason` truncation at `1935`/`1954` and implicit `u8` parameter truncation at `1990` (matches 8-bit `XEN_DOMINF_shutdownmask`, cannot equal `SHUTDOWN_CODE_INVALID = ~0u`), `SCHEDOP_pin_override` `pcpu` bounds (`2024-2027`, dom0-only).
- `vcpu_temporary_affinity` (`core.c:1643-1694`): checked `cpu == NR_CPUS` (`1654`) and `cpu < nr_cpu_ids` + `cpumask_test_cpu(cpu, VCPU2ONLINE(v))` (`1664, 1669`).
- `vcpu_affinity_domctl` (`core.c:1706-1813`, dom0-only): checked `vcpuaff->vcpu >= d->max_vcpus` (`1713`).
- Leads produced: **X44-0022-01**.

### (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- `do_poll` (`core.c:1490-1496`): `i` indexes only guest memory via `__copy_from_guest_offset` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`); `port` is validated in `evtchn_port_poll` -> `evtchn_from_port` (`event.h:164-166`, uses `array_index_nospec` for bucket 0).
- `domain_watchdog` (`core.c:1564-1596`): `id > NR_DOMAIN_WATCHDOG_TIMERS` (`1564`) precedes `spin_lock(&d->watchdog_lock)` (`1567`), whose `lock xaddl` on x86 serializes loads before `test_bit(id, &d->watchdog_inuse_map)` (`1583`) and `&d->watchdog_timer[id]` (`1591, 1596`). After `spin_lock`, mispredicting `if (id == 0)` (`1569`) when `id == 0` yields constant `id - 1 = 0xffffffff` (not an attacker-controllable offset).
- `vcpu_temporary_affinity` (`core.c:1664-1669`): guest callers (`vcpu_reset`) only pass constant `NR_CPUS`; `SCHEDOP_pin_override` is dom0-only and runs `unit_schedule_lock_irq` before indexing.
- `vcpu_affinity_domctl` (`core.c:1713-1716`): `d->vcpu[vcpuaff->vcpu]` lacks `array_index_nospec` (unlike `domain_vcpu()`), but is strictly dom0-only behind `xsm_domctl(XSM_PRIV)` at `domctl.c:550`.
- `do_sched_op` (`core.c:1911`): 8-case switch under `CONFIG_INDIRECT_THUNK=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`.
- Leads produced: none.

### (c) Guest memory double fetch, unchecked handles, `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`
- `do_poll` (`core.c:1461, 1493, 1505-1506`): `sched_poll` struct copied once on stack in `do_sched_op` (`1966`) or translated in `compat_poll` (`compat.c:30`); `guest_handle_okay(sched_poll->ports, sched_poll->nr_ports)` checked (`1461`) for `nr_ports <= 128` before `__copy_from_guest_offset(&port, sched_poll->ports, i, 1)` (`1493`); when `nr_ports == 1`, the already-copied stack local `port` is stored to `v->poll_evtchn` (`1506`) without re-fetching guest memory.
- `do_sched_op` (`core.c:1930, 1946, 1966, 1980, 2002, 2020`): every sub-op with a guest handle uses checked `copy_from_guest(&local, arg, 1)` into a stack copy once.
- `vcpu_affinity_domctl` (`core.c:1755, 1767, 1771, 1795, 1805, 1808`): dom0-only; uses checked `xenctl_bitmap_to_bitmap` and `cpumask_to_xenctl_bitmap`.
- Leads produced: none.

### (d) Locking, lock order, lock dropped while state reused, RCU, teardown races, UAF
- `do_poll` (`core.c:1464-1520`) & `poll_timer_fn` (`core.c:2759-2765`): checked `#ifndef CONFIG_X86` skip of lines `1470-1484` and line `1506` `v->poll_evtchn = port` racing with `vcpu_unblock` / `evtchn_check_pollers` — can only leave stale `poll_mask`/`poll_evtchn` causing at worst a spurious wakeup of the caller's own vCPU; `vcpu_urgent_count_update` stays 1:1 gated by `v->is_urgent` under `schedule_lock`. Checked `arch_vcpu_block(v)` (`vmx_vcpu_block`) on early `goto out:` — `vmx_vmenter_helper` (`xen/arch/x86/hvm/vmx/vmx.c:4944-4945`) always calls `vmx_pi_do_resume` -> `vmx_pi_unblock_vcpu` before VM entry. Verified `sched_destroy_vcpu` (`domain.c:1504`) kills `v->poll_timer` before `evtchn_destroy_final` (`domain.c:1531`) frees `d->poll_mask`.
- `vcpu_yield` (`core.c:1529-1535`): balanced `sched_res_rculock` and `unit_schedule_lock_irq`.
- `domain_watchdog` / `domain_watchdog_timeout` / `watchdog_domain_destroy` (`core.c:1544-1631`): `d->watchdog_lock` only acquired in `domain_watchdog`, never in timer/IRQ context; `watchdog_domain_destroy` synchronously kills all timers at `domain.c:1512` before `_domain_destroy` at `domain.c:1541`.
- `vcpu_temporary_affinity` (`core.c:1650-1691`): balanced `sched_res_rculock` and `unit_schedule_lock_irq` with `sched_unit_migrate_start`/`finish`.
- `vcpu_periodic_timer_work_locked` / `vcpu_periodic_timer_work` / `vcpu_set_periodic_timer` (`core.c:2146-2190`): `v->periodic_timer_lock` acquired with IRQs enabled (after `schedule_lock` is released in `sched_context_switch` at `2433`, after `timers.lock` is released in `vcpu_periodic_timer_fn` at `2748`, and in hypercall `common_vcpu_op`); double-checked `v->periodic_period` prevents racing with `VCPUOP_stop_periodic_timer`; `v->periodic_timer` synchronously killed in `sched_destroy_vcpu` (`core.c:854`).
- `sched_switch_units` / `do_schedule` / `vcpu_context_saved` / `unit_context_saved` / `sched_context_switched` / `sched_context_switch` / `sched_force_context_switch` / `sched_wait_rendezvous_in` / `sched_slave` / `schedule` (`core.c:2192-2735`): verified every `sched_res_rculock` and `pcpu_schedule_lock_irq` lock/unlock pair across all return and non-returning x86 `context_switch`/`continue_running` paths. Verified `unit_context_saved` vs `sched_unit_migrate_finish` (`csched2_unit_migrate` checks `CSFLAG_scheduled`), vs `vcpu_wake` (`force_context_switch` window in `gran == 1` is self-healing), and vs `complete_domain_destroy` (RCU grace period).
- `domain_update_node_aff` (`1858-1897`), `sched_adjust` (`2109-2114`), `sched_adjust_global` (`2133-2138`), `cpu_schedule_down` (`2796-2809`), `sched_rm_cpu` (`2876-2879`), `cpu_schedule_callback` (`2896-2940`): dom0/boot-only; all lock/RCU pairs balanced.
- Leads produced: none.

### (e) Reference counts (leaks and underflows on every error path)
- `do_sched_op` (`SCHEDOP_remote_shutdown`, `core.c:1984-1992`): `rcu_lock_domain_by_id` paired with `rcu_unlock_domain(d)` on every path when `d != NULL` (both XSM pass and fail).
- `sched_adjust_global` (`core.c:2129-2140`, dom0-only): `cpupool_get_by_id` paired with `cpupool_put(pool)` on every path when `pool != NULL`.
- No page or grant reference counts in this chunk.
- Leads produced: none.

### (f) Error paths that leave state half-updated
- `do_poll` (`core.c:1516-1520`): `goto out:` clears `v->poll_evtchn`, `d->poll_mask` bit, and `_VPF_blocked`.
- `domain_watchdog` (`core.c:1564-1587`): early returns leave `watchdog_inuse_map` and timers untouched and unlock `d->watchdog_lock`.
- `vcpu_affinity_domctl` (`core.c:1734-1801`, dom0-only): rolls back hard affinity if soft affinity fails (`1783-1784`) and frees both cpumasks on all paths. (Minor dom0-only note: if `cpumask_to_xenctl_bitmap` at `1767` returns `-EFAULT`, execution still proceeds to the `SOFT` block without rolling back `HARD`; dom0-only, non-security.)
- `alloc_affinity_masks` (`1815-1826`), `sched_alloc_res` (`2767-2780`), `cpu_schedule_up` (`2812-2870`): all dom0/boot-only and roll back partial allocations on failure.
- Leads produced: none.

### (g) Hypercall continuations and preemption (guest-controlled counters, progress, unbounded work)
- No `hypercall_create_continuation` calls in `core.c:1448-2943`.
- All direct loops in guest-reachable paths are tightly bounded: `do_poll` (`<= 128` ports, `1458, 1490`) and `domain_watchdog` (`NR_DOMAIN_WATCHDOG_TIMERS == 2`, `1571`).
- Indirect unbounded host work: `do_poll:1509`, `domain_watchdog:1575,1596`, and `vcpu_periodic_timer_work_locked:2152,2158,2162` arm far-future timers that trigger an unbounded `TIMER_SOFTIRQ` hard-IRQ livelock in `timer_softirq_action()` via `stime2tsc()` overflow.
- Leads produced: **X44-0022-01**.

### (h) `ASSERT()` (gone in release builds), `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `domain_update_node_aff` (`1881`): `ASSERT(!cpumask_empty(affinity->hard))` — dom0-only; loop at `1893` is safe if empty.
- `sched_switch_units` (`2198, 2213, 2220`): internal scheduler unit state invariants; not guest-controlled.
- `sched_tasklet_check_cpu` (`2275`): `default: BUG()` — only bits 0 (`_TASKLET_enqueued`) and 1 (`_TASKLET_scheduled`) are ever written in `xen/common/tasklet.c`, so the 4 cases are exhaustive.
- `sched_wait_rendezvous_in` (`2597`): `ASSERT(is_idle_unit(prev))` — unreachable under Qubes defaults (`sched-gran=cpu`) and only on dom0 cpupool removal / `scheduler_disable`.
- `sched_slave` (`2618`), `schedule` (`2683`): `ASSERT_NOT_IN_ATOMIC()` — softirq context.
- `cpu_schedule_up` (`2843`), `sched_rm_cpu` (`2878`): `BUG_ON(cpu >= NR_CPUS)` and `BUG_ON(rc)` — boot/dom0 CPU hotplug only.
- No `domain_crash()` or `panic()` in lines `1448-2943`.
- Leads produced: none.

### (i) Uninitialized data copied to a guest (padding, partial structures)
- No guest-reachable function in `core.c:1448-2943` copies any structure to guest memory (`copy_to_guest` is absent).
- Only dom0-only `vcpu_affinity_domctl` writes cpumask bitmaps back via `cpumask_to_xenctl_bitmap`.
- Leads produced: none.

### (j) 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- `xen/common/sched/compat.c` compiles `do_sched_op` as `compat_sched_op` (`ret_t = int`, `do_poll` -> `compat_poll`, `sched_poll` -> `compat_sched_poll`) and implements `compat_set_timer_op(lo, hi)`. With `CONFIG_COMPAT=y` and `CONFIG_PV32` unset, 32-bit HVM guests use these compat paths.
- Checked `CHECK_sched_pin_override`, `CHECK_sched_shutdown`, `CHECK_sched_remote_shutdown` (`compat.c:12-22`), `struct sched_watchdog` (`{ uint32_t id; uint32_t timeout; }`), and `compat_poll` (`XLAT_sched_poll` with `guest_from_compat_handle`, `compat.c:24-34`). All return values fit in 32-bit `int`.
- Checked PV vs HVM vs PVH hypercall tables (`xen/include/hypercall-defs.c:237, 247, 260, 267`): `sched_op`, `set_timer_op`, and `vcpu_op` are reachable by PV64 (stubdoms), HVM64/PVH, and HVM32; legacy `sched_op_compat` (`arch/x86/compat.c:31-50`) is PV64-only and only forwards `yield`/`block`/`shutdown`.
- Checked cross-vCPU state: `common_vcpu_op` (`domain.c:2231-2251`) permits any vCPU to call `VCPUOP_set_periodic_timer` -> `vcpu_set_periodic_timer(v, period_ns)` (`core.c:2179`) on a different, already blocked/offline vCPU `v != current` of the same domain, arming `v->periodic_timer` on `v->processor` without `sched_context_switch` stopping it (part of **X44-0022-01**).
- Leads produced: **X44-0022-01**.

### (k) XSM checks (stub domain and driver domain privilege boundaries)
- With `CONFIG_XSM` unset, dummy XSM (`xen/include/xsm/dummy.h`) governs all checks:
  - `do_sched_op(SCHEDOP_remote_shutdown)` (`core.c:1988`): `xsm_schedop_shutdown(XSM_DM_PRIV, current->domain, d)` restricts stub domains strictly to `current->domain->target` and denies ordinary/driver domains (`-EPERM`). (Note: `rcu_lock_domain_by_id` at `1984` returns `-ESRCH` before XSM runs, consistent with `hvm/dm.c:355` and `event_channel.c:395`.)
  - `do_sched_op(SCHEDOP_pin_override)` (`core.c:2016`): `is_hardware_domain(current->domain)` restricts strictly to dom0 (driver domains `sys-net`/`sys-usb` and stub domains receive `-EPERM`).
  - `vcpu_affinity_domctl` and `sched_adjust`: behind `xsm_domctl(XSM_PRIV, d, op)` (`domctl.c:550`), dom0-only.
  - `scheduler_id` and `sched_adjust_global`: behind `xsm_sysctl(XSM_PRIV, op)`, dom0-only.
  - CPU hotplug (`cpu_schedule_callback`, `cpu_schedule_up`, `cpu_schedule_down`, `sched_rm_cpu`): behind dom0 `XSM_PRIV` platform_op/sysctl.
- Leads produced: none.

### (l) Chunk's own XSA history (`xsa-history.tsv`)
Checked every XSA listed in `xsa-history.tsv` for `xen/common/sched/core.c`:
- **XSA-9** (`8e66050e3223`): `domain_create()` error code propagation (touched `sched_init_domain`, outside `1448-2943`). Complete.
- **XSA-221** (`e7719a0dfac7`): NULL bucket deref via `do_poll()` / evtchn ops. `do_poll` now calls `evtchn_port_poll()` which checks `port_is_valid()` before `evtchn_from_port()`. Complete.
- **XSA-342** (`62bcdc4edbf6`): 32-bit 2-level evtchn limit and `do_poll()` switched to `port_is_valid()`. Complete.
- **XSA-343** (`e045199c7c9c`): `do_poll()` racing with `evtchn_reset()`. `evtchn_port_poll()` (`event.h:290-307`) holds `evtchn_read_lock(evtchn)` and checks `evtchn_usable(evtchn)` before reading `evtchn_is_pending()`. Complete.
- **XSA-453** (`197ecd838a2a`): inline lock wrappers with `block_lock_speculation()` (touched `sched_spin_lock_double`, outside `1448-2943`; all `spin_lock` calls inside `1448-2943` use the inline `spinlock.h` wrappers). Complete.
- **XSA-492** (`3ba374d3886f`): dropped `.scheduler_op()` domctl hook from `sched_adjust()` (`core.c:2089`) into early `xsm_domctl(XSM_PRIV)`. Verified applied in `r44`. Complete.
- **XSA-499** (`751e371c913c`): dropped `.scheduler_op()` sysctl hook from `sched_adjust_global()` (`core.c:2120`) into early `xsm_sysctl(XSM_PRIV)`. Verified applied in `r44`. Complete.
- Leads produced: none.
