# Class Verification — Chunk X43-0104 (`xen/arch/x86/cpu/mwait-idle.c:1-1477`, tree `r43`)

Setup classed `xen/arch/x86/cpu/mwait-idle.c` as `BOOT`. After tracing callers and guest-controlled state across `r43`, **1 function moves `BOOT -> G`** and **7 functions remain `BOOT`**.

## Moved Functions (`1`)

| Function | Lines | Old Class | New Class | Justification Path |
|---|---:|---|---|---|
| `mwait_idle` | 1058–1155 | `BOOT` | `G` | Registered as `pm_idle = mwait_idle` in `mwait_idle_init()` (`mwait-idle.c:1908`), then executed continuously at runtime from `idle_loop()` (`xen/arch/x86/domain.c:168,170`) via `pm_idle()` or `sched_guest_idle(pm_idle, cpu)` (`xen/common/sched/core.c:297-309`) whenever an untrusted guest vCPU blocks/yields (`HLT`, `SCHEDOP_block`, `SCHEDOP_poll`) or runs on a core-scheduling sibling on Intel hosts. Reads guest-influenced state: `sched_has_urgent_vcpu()` (`mwait-idle.c:1069`), directly incremented by guest `SCHEDOP_poll` (`xen/common/sched/core.c:254-258`), and `cpuidle_current_governor->select(power)` (`mwait-idle.c:1068` -> `menu_select()` in `xen/arch/x86/acpi/cpuidle_menu.c:177,192`), influenced by guest-programmed timers (`this_cpu(timer_deadline)`) and wakeup residency (`power->last_residency`). Guest timers (`TIMER_SOFTIRQ`) and passthrough PCI interrupts from driver domains (`sys-net`/`sys-usb`) also execute inside `mwait_idle()`'s `rcu_idle_enter`..`rcu_idle_exit` window (`mwait-idle.c:1098-1150`), and `mwait_idle()` drives the guest-to-idle speculative-execution scrubbing boundary (`mwait_idle_with_hints()`). |

## Unchanged Functions (`7`, stay `BOOT`)

| Function | Lines | Class | Why Unchanged |
|---|---:|---|---|
| `auto_demotion_disable` | 1157–1164 | `BOOT` | Invoked only via `on_selected_cpus()` from `mwait_idle_cpu_init()` (`mwait-idle.c:1862`) on boot (`cpuidle_presmp_init`, SMP `cpu_up`), S3 resume (`enable_nonboot_cpus`), or dom0-only `XENPF_cpu_online` / `core_parking` (`XSM_PRIV`); not used by `idle_cpu_acpi`. No guest input. |
| `byt_auto_demotion_disable` | 1166–1170 | `BOOT` | Same boot / S3 / dom0-only `mwait_idle_cpu_init()` path (`mwait-idle.c:1865`); writes constant `0` to Bay Trail/Cherry Trail demotion MSRs. No guest input. |
| `c1e_promotion_enable` | 1172–1179 | `BOOT` | Same boot / S3 / dom0-only `mwait_idle_cpu_init()` path (`mwait-idle.c:1873`); sets bit 1 of `MSR_IA32_POWER_CTL` on Alder Lake. No guest input. |
| `c1e_promotion_disable` | 1181–1188 | `BOOT` | Same boot / S3 / dom0-only `mwait_idle_cpu_init()` path (`mwait-idle.c:1869`); clears bit 1 of `MSR_IA32_POWER_CTL`. No guest input. |
| `ivt_idle_state_table_update` | 1393–1412 | `BOOT` | `__init` function called solely from `__init mwait_idle_state_table_update()` (`mwait-idle.c:1600`) during `presmp_initcall(cpuidle_presmp_init)` (`cpu_idle.c:1716`) before any domain exists; skipped when `from_acpi=true`. |
| `irtl_2_usec` | 1421–1431 | `BOOT` | `__init` helper called solely from `__init bxt_idle_state_table_update()` (`mwait-idle.c:1444-1472`) during `presmp_initcall(cpuidle_presmp_init)`. |
| `bxt_idle_state_table_update` | 1438–1477 | `BOOT` | `__init` function called solely from `__init mwait_idle_state_table_update()` (`mwait-idle.c:1604`) during `presmp_initcall(cpuidle_presmp_init)` on Goldmont/Goldmont Plus; skipped when `from_acpi=true`. |
