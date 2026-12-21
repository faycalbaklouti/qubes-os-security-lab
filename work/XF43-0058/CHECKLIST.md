# Bug-Class Audit Checklist: X43-0058

Chunk: `X43-0058` | Tree: `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9) | File: `xen/arch/x86/time.c:1452-2942` (1,491 lines, 51 functions).

## Scope and Reachability Check (`scope.tsv`)

`scope.tsv` places `xen/arch/x86/time.c` in class `G` with the generic G10 note ("core services every hypercall and exit path uses (locks, RCU, timers, scheduling, allocation, string and page helpers, speculation thunks); guest debug output reaches the console code"). Checking this chunk (`1452-2942`) against the `r43` source:

- Class `G` matches the chunk because 17 of the 51 functions are reachable by an HVM/PVH qube, PV64 stub domain, or driver domain under Qubes defaults (`CONFIG_XSM` unset, `CONFIG_PV32` unset, `CONFIG_SHADOW_PAGING` unset, `CONFIG_DEBUG` unset, `CONFIG_XEN_GUEST` unset):
  - `rtc_guest_write` (`1453-1501`) via PV64 `#GP` port I/O emulation (`xen/arch/x86/pv/emul-priv-op.c:431`);
  - `get_s_time_fixed` (`1531-1547`) and `get_s_time` (`1549-1552`) via `NOW()` on hypercall, VMEXIT, timer, and scheduling paths;
  - `collect_time_info` (`1561-1627`), `__update_vcpu_system_time` (`1629-1658`), `write_time_guest_area` (`1660-1673`), `update_secondary_system_time` (`1675-1710`), `update_vcpu_system_time` (`1712-1715`), `force_update_vcpu_system_time` (`1717-1720`), `force_update_secondary_system_time` (`1722-1730`), and `local_time_calibration` (`1794-1933`) via context switch, `TIME_CALIBRATE_SOFTIRQ`, HVM TSC MSR writes, PV kernel/user page-table toggle, and `VCPUOP_register_vcpu_{info,time_memory_area,time_phys_area}`;
  - `send_timer_event` (`2591-2594`) via `VCPUOP_set_singleshot_timer` (`xen/common/domain.c:1968`) and vCPU timer callbacks;
  - `gtime_to_gtsc` (`2715-2725`), `gtsc_to_gtime` (`2727-2734`), `pv_soft_rdtsc` (`2736-2747`), `clocksource_is_tsc` (`2749-2752`), and `host_tsc_is_safe` (`2754-2757`) via pvclock updates, vLAPIC TSC-deadline MSR writes (`vlapic_tdt_msr_set`), PV `MSR_IA32_TSC` / trapped `RDTSC`, Viridian reference TSC, and hypervisor CPUID leaf `0x40000003`.
- Where the `scope.tsv` note is inaccurate for this chunk: the console-code sentence does not apply to `xen/arch/x86/time.c:1452-2942`, and the remaining 34 functions in this range are boot-only (`__init`/`__initcall`), host ACPI S3 suspend/resume or CPU hotplug, host periodic timer calibration IPIs, host ACPI cpuidle callbacks, hardware-domain-only PIT emulation (`hwdom_pit_access`), or dom0-only `XSM_PRIV` domctl/platform_op/sysctl paths.

## Bug-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `rtc_guest_write` (`1453-1501`): `port` and `data` arrive from PV guest I/O emulation (`guest_io_write`, `emul-priv-op.c:431`); `is_cmos_port(port, 1, currd)` (`time.c:1375-1380`) restricts non-hardware domains to ports `0x70` and `0x71`; `data` is masked to 7 bits for `RTC_PORT(0)` (`0xff >> (port == RTC_PORT(0))`) and stored only in per-domain `uint8_t currd->arch.cmos_idx`; physical port writes are gated by `ioports_access_permitted`.
- Checked `collect_time_info` (`1561-1627`): `u->tsc_timestamp += v->arch.hvm.cache_tsc_offset` (`1626`) performs unsigned 64-bit addition where `cache_tsc_offset` can be modified by HVM TSC MSR writes; in vTSC mode (`1574-1583`), `stime += pl->stime_offset + v->arch.hvm.stime_offset` branches on `stime >= 0`, with `stime_offset` derived only from `hvm_init_guest_time` and `vpt.c` timer catch-up.
- Checked `get_s_time_fixed` (`1531-1547`): handles `tsc < t->stamp.local_tsc` (`1541-1544`) via signed negation of `scale_delta(t->stamp.local_tsc - tsc, &t->tsc_scale)`; `at_tsc` is always `0` or a host TSC stamp.
- Checked `gtime_to_gtsc` (`2715-2725`): checks `time < d->arch.vtsc_offset` (`2719-2721`) before subtracting on PV domains; `scale_delta` (`time.c:134-149`) uses shift values bounded by `set_time_scale` (`time.c:255-278`) and `scale_reciprocal` (`time.c:154-174`).
- Checked `gtsc_to_gtime` (`2727-2734`): called from `vlapic_tdt_msr_set` (`xen/arch/x86/hvm/vlapic.c:1235`) with guest-controlled `value - guest_tsc`; caller checks `value > guest_tsc` (`vlapic.c:1233`) and clamps `delta = max_t(s64, delta, 0)` (`vlapic.c:1236`); large deltas that truncate under positive `scale->shift` in `scale_delta` affect only the guest's own one-shot vLAPIC timer.
- Checked `tsc_set_info` (`2806-2878`, dom0-only): `d->arch.tsc_khz = gtsc_khz ?: cpu_khz` (`2823`) avoids zero; `d->arch.tsc_khz * 1000UL` (`2824`) uses 64-bit multiplication; invalid `tsc_mode` returns `-EINVAL` (`2846-2847`).
- Checked `local_time_calibration` (`1794-1933`): arithmetic uses host TSC and platform timer stamps only.
- Leads: none.

### b. Guest-controlled array indices without speculation hardening (`array_index_nospec` / `evaluate_nospec`)
- Checked all array dereferences across `1452-2942`: `socket_cpumask[socket]` and `tsc_adjust[socket]` in `init_percpu_time` (`2255, 2273, 2275, 2279`, host boot/hotplug only, indexed by `cpu_to_socket(smp_processor_id())`); `d->vcpu[0]` in `tsc_set_info` (`2860, 2871-2872`, constant index `0`, dom0-only). No guest-controlled array index exists in this chunk.
- Leads: none.

### c. Guest memory double fetch, unchecked handles, `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`
- Checked `__update_vcpu_system_time` (`1629-1658`): reads `u->version` from guest-shared `vcpu_info` at `1642`, `1647`, and `1653`. For private per-vCPU `vcpu_info` (`vcpu_id < 32` or registered via `VCPUOP_register_vcpu_info`), concurrent guest writes to `u->version` affect only that guest's own pvclock sequence (`version_update_begin` always produces an odd non-zero `_u.version`). When `v->vcpu_info_area.map == &dummy_vcpu_info` (`vcpu_id >= 32` on unregistered HVM/PVH vCPUs), `u` points to host-global `dummy_vcpu_info.native.time` rather than per-domain memory, and `u->version` read at `1647` is copied into guest-readable secondary time areas at `1655`.
- Checked `update_secondary_system_time` (`1675-1710`): calls `__copy_field_to_guest` (`1694, 1705`) and `__copy_to_guest` (`1701`) on `v->arch.time_info_guest`. Verified registration pre-checks in `do_vcpu_op` (`xen/arch/x86/domain.c:1637`, `guest_handle_okay(area.addr.h, 1)`) and `compat_vcpu_op` (`xen/arch/x86/x86_64/domain.c:110`, `compat_handle_okay(area.addr.h, 1)`). Checked 64-bit HVM `paging_mode_external` handle acceptance combined with `copy_to_user_hvm` (`xen/arch/x86/hvm/hvm.c:3484`): `is_compat_arg_xlat_range` confines any `hcall_compat` match to the calling vCPU's own 8 KiB `compat_arg_xlat` buffer, and the only 32-bit compat path reaching `force_update_vcpu_system_time` without first overwriting `time_info_guest` (`VCPUOP_register_vcpu_info`, `compat_common_vcpu_op:101`) does not store live data in `compat_arg_xlat`. Ignored fault counts on lines `1701` and `1705` affect only the caller's own secondary time struct.
- Checked `write_time_guest_area` (`1660-1673`) and `force_update_secondary_system_time` (`1722-1730`): write only through `v->arch.time_guest_area.map` pre-validated by `map_guest_area` (`xen/common/domain.c:1560-1588`) for single-page containment, alignment, GFN ownership, and `PGT_writable_page` type ref.
- No `copy_from_guest` calls exist in this chunk.
- Leads: `LEAD X43-0058-01`.

### d. Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked `__update_vcpu_system_time` (`1629-1658`): line `1634` checks only `if ( !v->vcpu_info_area.map ) return;` and omits `v->vcpu_info_area.map == &dummy_vcpu_info`. Unregistered HVM/PVH vCPUs with `vcpu_id >= 32` perform unsynchronized concurrent read/write accesses (`1642-1653`) to the single host-global `dummy_vcpu_info.native.time` across pCPUs and across domains.
- Checked remote vCPU time-area races (`__update_vcpu_system_time`, `write_time_guest_area`, `update_secondary_system_time`, `force_update_secondary_system_time`): in `r43` (with patches `0513` and `0514` applied), `VCPUOP_register_vcpu_time_phys_area` rejects `v != current` (`xen/arch/x86/domain.c:1656`), `update_vcpu_time_handle` pauses remote `v` under `d->hypercall_deadlock_mutex` before mutating `v->arch.time_info_guest` and calls `force_update_vcpu_system_time` only when `v == current` (`xen/arch/x86/domain.c:1590-1605`), and `map_guest_area` pauses remote `v` before swapping `vcpu_info_area` and calls `force_update_vcpu_system_time` only when `v == current` (`xen/common/domain.c:1591-1643`). All remaining callers (`context_switch`, `local_time_calibration`, `hvm_set_guest_tsc_msr`, `hvm_set_guest_tsc_adjust`, `hvm_set_guest_time`, `_toggle_guest_pt`, `cpu_frequency_change`, `time_resume`) execute on `v == current`.
- Checked lock nesting along `pt_restore_timer` / `pt_intr_post` (`xen/arch/x86/hvm/vpt.c:251, 457`) holding `pt_vcpu_lock(v)` (`tm_lock`) -> `hvm_set_guest_time` -> `update_vcpu_system_time` -> `update_secondary_system_time` -> `hvm_copy_to_guest_linear` -> `get_page_from_gfn` (`p2m` read lock): interrupts remain enabled on all callers (`vmx/entry.S:88,96`, `svm/entry.S:30,38`, `hvm_do_resume`), no `p2m` lock path acquires `tm_lock`, `hvm_mmio_internal` does not acquire `tm_lock` or `pl_time_lock`, and `libxl` defaults to `LIBXL_TIMER_MODE_NO_DELAY_FOR_MISSED_TICKS` (`libxl_create.c:526`).
- Checked spinlocks and RCU in `rtc_guest_write` (`1492-1495`, `rtc_lock` irqsave/irqrestore), `update_domain_rtc` (`1736-1742`, `domlist_read_lock`), `dump_softtsc` (`2902-2921`, `domlist_read_lock`), `check_tsc_warp` (`1964-1968, 1989-1992`, `sync_lock`), `tsc_check_reliability` (`2016-2027`, `lock`), `pv_soft_rdtsc` (`2741-2744`, lock-free `cmpxchg`), and local IRQ save/disable sections in `cpu_frequency_change` (`1767-1776`), `local_time_calibration` (`1824-1826, 1834-1836, 1919-1923`), `time_calibration` (`2202-2204`), `time_latch_stamps` (`2221-2224`), and `init_percpu_time` (`2283-2286`).
- Leads: `LEAD X43-0058-01`.

### e. Reference counts
- Checked lines `1452-2942`: no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map count operations appear inside this chunk.
- Verified caller reference balancing: `map_guest_area` and `unmap_guest_area` (`xen/common/domain.c:1572-1686`) balance `check_get_page_from_gfn` + `get_page_type(PGT_writable_page)` with `unmap_domain_page_global` + `put_page_and_type` on swap and failure paths; `do_domctl` balances `rcu_lock_domain_by_id` / `rcu_unlock_domain` around `domain_set_time_offset`, `tsc_get_info`, and `tsc_set_info`.
- Leads: none.

### f. Error paths leaving state half-updated
- Checked `update_secondary_system_time` (`1691-1709`): `update_guest_memory_policy(v, &policy)` is balanced on both the early `return false` (`1696`) and normal exit (`1707`).
- Checked `rtc_guest_write` (`1483-1484`): breaks before `pv_rtc_handler` or `outb` when `!ioports_access_permitted`.
- Checked `cpu_frequency_change` (`1760-1765`): returns `-EINVAL` before modifying `cpu_time` or `calibration_timer`.
- Checked `tsc_parse` (`2708-2709`) and `tsc_set_info` (`2846-2847`): return `-EINVAL` before mutating state.
- Leads: none.

### g. Hypercall continuations and preemption
- Checked loops in `1452-2942`: no hypercall continuations are issued inside this chunk. `pv_soft_rdtsc` (`2741-2744`) is a single-word `cmpxchg` loop bounded by contention among the calling domain's vCPUs; `local_time_calibration` shift loops (`1880-1907`) are bounded by bit width on host timestamps; `check_tsc_warp` (`1957-1994`) has a 20 ms / `10000000` iteration cap (boot/keyhandler only); `time_calibration_tsc_rendezvous` (`2067-2142`) executes a fixed 5 iterations (host timer IPI); `for_each_domain` loops in `update_domain_rtc` (`1738`) and `dump_softtsc` (`2904`) are host S3 resume and dom0 keyhandler only.
- Checked callers issuing continuations: `VCPUOP_register_vcpu_time_memory_area` (`x86/domain.c:1641-1643`, `x86_64/domain.c:115-117`) and `VCPUOP_register_vcpu_time_phys_area` (`x86/domain.c:1667-1669`) recreate continuations only on `-ERESTART` before modifying vCPU state.
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `ASSERT_UNREACHABLE()` in `rtc_guest_write` (`1499`): `is_cmos_port(port, 1, currd)` (`time.c:1375-1404`) admits only `RTC_PORT(0)`/`RTC_PORT(1)` for non-hardware domains (and aliases matching `cmos_alias_mask` bits `{2, 4}` for hwdom), so `port & ~cmos_alias_mask` always hits case `RTC_PORT(0)` or `RTC_PORT(1)`.
- Checked `ASSERT` in `local_time_calibration` (`1898, 1902`): non-`CONSTANT_TSC` host-only calibration path with no guest inputs.
- Checked `ASSERT(system_state >= SYS_STATE_smp_boot)` in `init_percpu_time` (`2245`): AP bringup only.
- Checked `BUG()` in `time_resume` (`2626`): host S3 resume only (dom0 `XENPF_enter_acpi_sleep`).
- Checked `ASSERT(!is_system_domain(d))` in `tsc_set_info` (`2810`): dom0-only domain creation and domctl paths (`domain_create` skips `arch_domain_create` for system domains; `rcu_lock_domain_by_id` excludes system domains).
- No `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in `1452-2942`.
- Leads: none.

### i. Uninitialized data copied to a guest
- Checked `collect_time_info` (`1568`): zeroes the entire `struct vcpu_time_info` via `memset(u, 0, sizeof(*u))` (including `pad0` and `pad[2]`) before filling fields and before `__update_vcpu_system_time`, `write_time_guest_area`, or `update_secondary_system_time` copies it to guest memory.
- Checked `force_update_secondary_system_time` (`1725-1729`): stack `struct vcpu_time_info u` is fully initialized via `collect_time_info(v, &u)` and `u.version = -1` prior to `write_time_guest_area`.
- Checked `tsc_get_info` (`2763-2796`, dom0-only): assigns all four output parameters across every `switch` path (`XEN_CPUID_TSC_MODE_NEVER_EMULATE`, `_DEFAULT`, `_ALWAYS_EMULATE`).
- Leads: none.

### j. 32-bit compat translation; PV vs HVM vs PVH; state of other vCPUs
- Checked `struct vcpu_time_info` ABI compatibility: identical 32-byte layout in 32-bit and 64-bit modes. `compat_vcpu_op` (`xen/arch/x86/x86_64/domain.c:100-125`) zero-extends 32-bit `area.addr.h`, verifies `area.addr.h.c == area.addr.p && compat_handle_okay(area.addr.h, 1)`, and forwards `VCPUOP_register_vcpu_time_phys_area` (64-bit `paddr_t`) directly to `do_vcpu_op`.
- Checked PV vs HVM/PVH handling in `__update_vcpu_system_time` (`1629-1658`): PV guests cannot initialize vCPUs with `v->vcpu_info_area.map == &dummy_vcpu_info` (`xen/common/domain.c:1858`, `xen/common/compat/domain.c:52`), whereas HVM and PVH guests are allowed to initialize and run vCPUs `>= 32` without calling `VCPUOP_register_vcpu_info`, reaching the global `dummy_vcpu_info` read/write and version leak path.
- Checked PV64 user-mode deferral (`1655-1657`): saves `_u` into `v->arch.pv.pending_system_time` when `!is_pv_32bit_domain(d) && !(v->arch.flags & TF_kernel_mode)`, later flushed in `_toggle_guest_pt` (`xen/arch/x86/pv/domain.c:509-511`) and cleared by `time_area_populate` (`xen/arch/x86/domain.c:1571`).
- Checked PV-only `pv_soft_rdtsc` (`2736-2747`), HVM-only `gtsc_to_gtime` (`2727-2734`), and `is_hvm_domain(d)` branches in `collect_time_info` (`1574-1626`) and `gtime_to_gtsc` (`2717-2723`).
- Checked other-vCPU state access: all time-area update paths in `1629-1730` act exclusively on `v == current`.
- Leads: `LEAD X43-0058-01`.

### k. XSM checks for stub domains and driver domains
- Checked all privileged callers reaching `xen/arch/x86/time.c:1452-2942` under Qubes dummy XSM (`CONFIG_XSM` unset, `xen/include/xsm/dummy.h`):
  - `XEN_DOMCTL_settimeoffset` (`domain_set_time_offset`), `XEN_DOMCTL_gettscinfo` (`tsc_get_info`), `XEN_DOMCTL_settscinfo` (`tsc_set_info`), `XEN_DOMCTL_createdomain` (`tsc_set_info`): gated by `xsm_domctl` -> `XSM_PRIV` (`is_control_domain`, `dummy.h:171`), rejecting stub domains and driver domains.
  - `XENPF_change_freq` (`cpu_frequency_change`), `XENPF_enter_acpi_sleep` (`time_suspend`, `time_resume`, `get_wallclock_time`, `update_domain_rtc`, `_disable_pit_irq`), `XENPF_cpu_online`/`offline` (`time_latch_stamps`, `init_percpu_time`, `time_suspend`): gated by `xsm_platform_op(XSM_PRIV, ...)` (`xen/arch/x86/platform_hypercall.c:229`).
  - `XEN_SYSCTL_debug_keys` (`dump_softtsc`, `tsc_check_reliability`) and `XEN_SYSCTL_get_pmstat` (`tsc_ticks2ns`): gated by `xsm_sysctl` (`XSM_PRIV`, `dummy.h:175-180`).
  - `hwdom_pit_access` (`xen/arch/x86/emul-i8254.c:590`) and `hw_rtc_io` (`xen/arch/x86/hvm/rtc.c:852`): gated by `is_hardware_domain()`.
  - `rtc_guest_write` (`1478, 1483`): physical RTC I/O and `pv_rtc_handler` gated by `ioports_access_permitted(currd, ...)`, denied for stub domains and driver domains (ISA ports `0x70-0x71` are not PCI device BARs).
- Leads: none.

### l. XSA history and prior patches in this chunk
- Checked `xsa-history.tsv`: no historical XSAs directly modified `xen/arch/x86/time.c` (`-`).
- Checked XSA-552 (`0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` applied in `r43`, touching `xen/common/domain.c`, `xen/arch/x86/domain.c`, `xen/arch/x86/x86_64/domain.c`): confirmed the fix for remote vCPU `force_update_vcpu_system_time` -> `update_secondary_system_time` races is complete in `r43`, with every remaining caller enforcing `v == current`.
- Checked Qubes `release4.3` patches in this chunk:
  - Patch `304` (`time_suspend:2607`, `stop_timer(&calibration_timer)`): host S3 suspend only.
  - Patch `305` (`collect_time_info:1593-1611`, using native per-CPU `t->tsc_scale` when `tsc_stamp == t->stamp.local_tsc`): affects only the calling guest's own pvclock fields.
- Checked historical upstream fixes in `git log` (`ad15a0a8ca` 64-bit `tsc_khz * 1000UL` in `tsc_set_info:2824`, `7b3e1b4e84` negative delta handling in `get_s_time_fixed:1541-1544`, `801b804945` UBSAN fix in `__update_vcpu_system_time:1634-1637`): all are present in `r43`. Commit `801b804945` moved `u = &vcpu_info(v, time)` below `if ( !v->vcpu_info_area.map ) return;` without checking `v->vcpu_info_area.map == &dummy_vcpu_info`.
- Leads: `LEAD X43-0058-01`.
