# Class Changes for Chunk X44-0263

Setup class for chunk `X44-0263` (`xen/arch/x86/acpi/cpuidle_menu.c:1-301`, `xen/arch/x86/acpi/power.c:1-497`, tree `r44`): `D0`.

Total class changes: **6** (5 functions moved `D0 -> G`; 1 function moved `D0 -> BOOT`; 12 functions stay `D0`).

## Moved `D0 -> G` (5 functions)

All five runtime idle-governor functions in `xen/arch/x86/acpi/cpuidle_menu.c` run on host physical CPUs whenever a pCPU idles and process timing/interrupt counters directly influenced by untrusted guests (HVM/PVH qubes, PV stub domains, and passthrough driver domains). Every one of these five functions was audited across bug classes `a` through `l` of `XEN-FINDER.template.md` and found `clean` (no leads).

| Function | File:Lines | Old | New | Verdict |
|---|---|---:|---:|---|
| `which_bucket` | `xen/arch/x86/acpi/cpuidle_menu.c:117-132` | D0 | G | `clean` |
| `avg_intr_interval_us` | `xen/arch/x86/acpi/cpuidle_menu.c:147-175` | D0 | G | `clean` |
| `get_sleep_length_us` | `xen/arch/x86/acpi/cpuidle_menu.c:177-186` | D0 | G | `clean` |
| `menu_select` | `xen/arch/x86/acpi/cpuidle_menu.c:188-238` | D0 | G | `clean` |
| `menu_reflect` | `xen/arch/x86/acpi/cpuidle_menu.c:240-276` | D0 | G | `clean` |

### Justification path (`D0 -> G`)

1. An untrusted HVM or PVH qube, PV stub domain, or driver domain sets virtual timers (`VCPUOP_set_singleshot_timer`, `VCPUOP_set_periodic_timer`, or HVM vLAPIC/vHPET/vPIT/vPMT timers) -> `set_timer()` -> `timer_softirq_action()` writes the earliest pending timer expiry to `this_cpu(timer_deadline)` (`xen/common/timer.c:534`).
2. Guests and passthrough devices also trigger interrupts that increment `this_cpu(irq_count)`: VT-d posted interrupts (`pi_wakeup_interrupt` at `xen/arch/x86/hvm/vmx/vmx.c:2930`, `pi_notification_interrupt` at `vmx.c:2957`), event-channel wakeup IPIs (`event_check_interrupt` at `xen/arch/x86/smp.c:411`), and passthrough PCI interrupts (`do_IRQ` at `xen/arch/x86/irq.c:1989`).
3. When the guest blocks (`HLT` / `SCHEDOP_block`) and the pCPU enters `idle_loop()` (`xen/arch/x86/domain.c:175`) -> `pm_idle()`:
   - `mwait_idle()` (`xen/arch/x86/cpu/mwait-idle.c:1052`) or `acpi_processor_idle()` (`xen/arch/x86/acpi/cpu_idle.c:702`) invokes `cpuidle_current_governor->select(power)` -> `menu_select()` (`cpuidle_menu.c:188`).
   - `menu_select()` calls `get_sleep_length_us()` (`199`, reads `this_cpu(timer_deadline)`), `which_bucket(data->expected_us)` (`201`, classifies the guest-shaped sleep length), and `avg_intr_interval_us()` (`203`, reads `this_cpu(irq_count)`).
4. When a guest timer, IPI, or passthrough IRQ wakes the pCPU, `update_idle_stats()` (`cpu_idle.c:681`) writes `power->last_residency`, and `mwait_idle()` (`mwait-idle.c:1139`) or `acpi_processor_idle()` (`cpu_idle.c:893`) invokes `cpuidle_current_governor->reflect(power)` -> `menu_reflect()` (`cpuidle_menu.c:240`).

## Moved `D0 -> BOOT` (1 function)

| Function | File:Lines | Old | New | Verdict |
|---|---|---:|---:|---|
| `parse_acpi_sleep` | `xen/arch/x86/acpi/power.c:44-68` | D0 | BOOT | `unreachable` |

### Justification path (`D0 -> BOOT`)

- `parse_acpi_sleep` is marked `__init` (`power.c:44`) and registered solely via `custom_param("acpi_sleep", parse_acpi_sleep)` (`power.c:69`). It runs only during Xen boot command-line parsing (`cmdline_parse`) and is discarded after boot; no dom0 or guest runtime path can reach it.

## Confirmed `D0` (12 functions, unchanged)

- `xen/arch/x86/acpi/cpuidle_menu.c`:
  - `menu_enable_device` (`278-283`): invoked only via `cpuidle_current_governor->enable()` from `set_cx_pminfo()` (`cpu_idle.c:1402`, dom0 `XENPF_set_processor_pminfo` after `xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:254`) and `CPU_UP_PREPARE` notifiers (`cpu_idle.c:1678`, `mwait-idle.c:1943`).
  - `menu_get_trace_data` (`295-301`): invoked only inside `if ( tb_init_done )` (`cpu_idle.c:721`, `mwait-idle.c:1065`), which is compile-time `false` under Qubes defaults (`# CONFIG_TRACEBUFFER is not set`, `xen/include/xen/trace.h:47`), and tracebuffers are dom0-only when built.
- `xen/arch/x86/acpi/power.c`:
  - `acpi_enter_sleep` (`330-382`), `enter_state_helper` (`320-324`), `enter_state` (`172-318`), `device_power_down` (`89-110`), `device_power_up` (`112-141`), `acpi_sleep_prepare` (`143-167`), `acpi_sleep_post` (`169`), `acpi_enter_sleep_state` (`452-497`), `acpi_get_wake_status` (`384-404`), and `tboot_sleep` (`406-449`): sole entry point is `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:502` and its compat build in `xen/arch/x86/x86_64/platform_hypercall.c`), gated at `platform_hypercall.c:254` by `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:98`), rejecting every untrusted qube, PV stub domain, and driver domain. Dom0 supplies only trusted ACPI firmware sleep values.
