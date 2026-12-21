# Class Check — X44-0325

Setup class: `BOOT` (`xen/arch/x86/cpu/mwait-idle.c:1-1490`, 9 functions, tree `r44`).

**Class changes:** 1 function moved from `BOOT` to `G`. The remaining 8 functions stay in `BOOT` (4 strictly `__init` early-boot table-update helpers, and 4 static MSR-tweak helpers invoked only from boot/AP bringup or `XSM_PRIV`-gated dom0 S3 resume and CPU hotplug with no guest input).

## Functions moved to another class (1)

### 1. `xen/arch/x86/cpu/mwait-idle.c:mwait_idle` (1042–1140): `BOOT` -> `G`
- **Installation path:** On Intel CPUs matched by `intel_idle_ids` (`mwait-idle.c:1311-1362`, Nehalem through Granite Rapids), `cpuidle_presmp_init()` (`xen/arch/x86/acpi/cpu_idle.c:1706`) calls `mwait_idle_init(&cpu_nfb, false)` (`mwait-idle.c:2015-2045`), which installs `pm_idle = mwait_idle` (`mwait-idle.c:2040`). Active under Qubes OS defaults (`xen_cpuidle = -1`, `opt_mwait_idle = true`, `max_cstate = UINT_MAX`).
- **Runtime guest-reachable path:** Whenever any unprivileged HVM or PVH qube, PV64 stub domain, or PCI driver domain blocks, halts, or yields (`HLT`, `SCHEDOP_block`, `SCHEDOP_poll`, `SCHEDOP_yield`), the scheduler switches to the idle vCPU in `idle_loop()` (`xen/arch/x86/domain.c:173,175`), invoking `pm_idle()` or `sched_guest_idle(pm_idle, cpu)` (`xen/common/sched/core.c:297-309`) -> `mwait_idle()`.
- **Guest-controlled state and security boundaries inside `mwait_idle()`:**
  - `sched_has_urgent_vcpu()` (`mwait-idle.c:1053`): directly controlled by any unprivileged guest calling `HYPERVISOR_sched_op(SCHEDOP_poll, ...)` (`xen/common/sched/core.c:1449` -> `vcpu_urgent_count_update()` at `core.c:237-259`), which increments `per_cpu(sched_urgent_count, cpu)` and caps `max_state` to `ACPI_STATE_C1`.
  - `cpuidle_current_governor->select(power)` (`mwait-idle.c:1052` -> `menu_select()` at `xen/arch/x86/acpi/cpuidle_menu.c:186`): reads `this_cpu(timer_deadline)` (driven by guest timers) and `this_cpu(irq_count)` (affected by guest IPIs and driver-domain passthrough PCI interrupts), selecting `next_state` and the C-state `cx`.
  - `errata_c6_workaround()` (`mwait-idle.c:1097` -> `cpu_idle.c:588-656`): checks `cpu_has_pending_apic_eoi()`, influenced by passthrough PCI interrupts from driver domains (`sys-net`/`sys-usb`).
  - `mwait_idle_with_hints()` (`mwait-idle.c:1117-1118` -> `cpu_idle.c:459-512`): monitors `irq_stat[cpu].__softirq_pending` (written by guest event channels/IPIs), enforces the guest-to-idle speculative-execution scrubbing boundary (`__spec_ctrl_enter_idle_verw`, `__spec_ctrl_enter_idle`, `spec_ctrl_exit_idle` — XSA-471), and invokes `sti_mwait_cli()` on `CPUIDLE_FLAG_IRQ_ENABLE` states (`skx_cstates[0]`, `icx_cstates[0]`).
  - Waking passthrough PCI hard interrupts and softirqs execute directly inside `mwait_idle()`'s `rcu_idle_enter(cpu)`..`rcu_idle_exit(cpu)` window (`mwait-idle.c:1083-1135`; see `LEAD X44-0325-01`).
- Consistent with peer lane `XF44-0259` (`xen/arch/x86/acpi/cpu_idle.c`), which moved `acpi_processor_idle` and its runtime idle helpers (`mwait_idle_with_hints`, `sti_mwait_cli`, `errata_c6_workaround`, `update_last_cx_stat`, `update_idle_stats`) to `G`.

## Functions remaining `BOOT` (8)

### Static MSR-tweak helpers (4 functions — boot/AP bringup and dom0-only S3 resume / CPU hotplug)
- `auto_demotion_disable` (`1142-1149`), `byt_cht_auto_demotion_disable` (`1151-1155`), `c1e_promotion_enable` (`1157-1164`), `c1e_promotion_disable` (`1166-1173`).
- All four are `static` and referenced exclusively from `mwait_idle_cpu_tweak()` (`mwait-idle.c:1896-1924`): `auto_demotion_disable` (`1899`), `c1e_promotion_disable` (`1903`), `c1e_promotion_enable` (`1907`, dead code — no `struct idle_cpu` entry ever sets `C1E_PROMOTION_ENABLE`), and `byt_cht_auto_demotion_disable` (`1921`, `bsp == true` on Silvermont/Airmont).
- `mwait_idle_cpu_tweak()` is called only from:
  1. `mwait_idle_cpu_init()` (`2009`, `CPU_ONLINE`) during BSP boot (`cpuidle_presmp_init` at `cpu_idle.c:1708`), SMP AP bringup (`setup.c:2150`), dom0 S3 resume AP bringup (`enable_nonboot_cpus` <- `enter_state` <- `XENPF_enter_acpi_sleep`), dom0 CPU hotplug / core parking (`XENPF_cpu_online`, `XENPF_core_parking`, `XEN_SYSCTL_cpu_hotplug`), and dom0 `XENPF_set_processor_pminfo` (`cpu_idle.c:1388`, when `mwait-idle-acpi=1`; note `idle_cpu_acpi` leaves `auto_demotion_disable_flags = 0` and `c1e_promotion = C1E_PROMOTION_PRESERVE`).
  2. `mwait_idle_resume()` (`2052`, `bsp = true`) <- `enter_state()` (`xen/arch/x86/acpi/power.c:303`) <- `acpi_enter_sleep()` <- `XENPF_enter_acpi_sleep`.
- Every post-boot hypercall path checks `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`). Under Qubes defaults (`CONFIG_XSM` unset, `CONFIG_PV_SHIM` unset), `xsm_default_action(XSM_PRIV, ...)` requires `is_control_domain(current->domain)` (dom0 only). None of these four functions take guest or dom0 data; they read/write fixed hardware MSRs. Consistent with peer BOOT lanes (`XF44-0324`, `XF44-0327`), CPU init/hotplug/S3-resume hardware hooks with no hypercall data remain `BOOT` (`unreachable`).

### Early-boot `__init` state-table updaters (4 functions — strictly boot-only)
- `ivt_idle_state_table_update` (`1369-1388`), `irtl_2_usec` (`1397-1407`), `bxt_idle_state_table_update` (`1414-1453`), `sklh_idle_state_table_update` (`1461-1490`).
- All four are `static ... __init`, called exclusively via `mwait_idle_state_table_update()` (`mwait-idle.c:1548-1569`, `__init`) <- `if (!from_acpi) mwait_idle_state_table_update();` (`mwait_idle_probe:1888-1889`) <- `mwait_idle_init(&cpu_nfb, false)` (`2027`) <- `cpuidle_presmp_init()` (`xen/arch/x86/acpi/cpu_idle.c:1706`, `presmp_initcall`). They cannot be reached on the `from_acpi == true` path or after `init_done()` frees `.init`.
