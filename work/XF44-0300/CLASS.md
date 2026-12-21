# Reachability Class Check — X44-0300

No functions in chunk `X44-0300` were moved to another class. All 23 functions across the four files remain class `D0` under Qubes OS defaults (`CONFIG_XSM` unset, dummy policy in `xen/include/xsm/dummy.h`, AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough).

## Per-file verification

### `xen/drivers/acpi/hwregs.c` (7 functions — remains D0)
- `acpi_hw_get_bit_register_info`, `acpi_get_register`, `acpi_set_register`, `acpi_hw_register_read`, `acpi_hw_register_write`, `acpi_hw_low_level_read`, `acpi_hw_low_level_write`
- External callers in `r44`:
  - `xen/arch/x86/acpi/cpu_idle.c`: `acpi_idle_bm_check()` (`:552`, `:554`) and `acpi_processor_idle()` (`:835`, `:854`), reached only from Xen's idle vCPU loop (`pm_idle` in `xen/arch/x86/domain.c:175`); and `check_cx()` (`:1170`), reached only from `set_cx_pminfo()` <- `do_platform_op(XENPF_set_processor_pminfo)` (`xen/arch/x86/platform_hypercall.c:590`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`).
  - `xen/arch/x86/acpi/power.c`: `acpi_get_wake_status()` (`:391`, `:397`) and `acpi_enter_sleep_state()` (`:477`, `:482`, `:485`), reached only from `enter_state()` <- `acpi_enter_sleep()` <- `do_platform_op(XENPF_enter_acpi_sleep)` (`platform_hypercall.c:502`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)`.
  - `xen/drivers/acpi/reboot.c`: `acpi_reboot()` (`:34`), reached only from `machine_restart()` (`xen/arch/x86/shutdown.c:614`).
- Under Qubes defaults (`!CONFIG_XSM`), `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97-100`) permits only `is_control_domain(src)` (dom0). All register IDs passed to `hwregs.c` are compile-time `ACPI_BITREG_*` / `ACPI_REGISTER_*` constants and all register addresses come from firmware-populated `acpi_gbl_FADT` / `acpi_gbl_xpm1*_enable`. Even if a passthrough device in a driver domain triggers DMA activity that sets the hardware `BM_STS` bit read by `acpi_idle_bm_check()`, the driver domain controls no arguments, register IDs, widths, or addresses.

### `xen/drivers/acpi/pm-op.c` (9 functions — remains D0)
- `cpufreq_update_turbo`, `cpufreq_get_turbo_status`, `read_scaling_available_governors`, `get_cpufreq_cppc`, `get_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_para`, `set_cpufreq_cppc`, `do_pm_op`
- All eight static helpers are called only from `do_pm_op()` (directly or via `get_cpufreq_para()`).
- `do_pm_op()` is called only from `do_sysctl()` (`xen/common/sysctl.c:177`, `case XEN_SYSCTL_pm_op:`), after `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`) rejects any caller where `!is_control_domain(current->domain)` with `-EPERM`.
- Userspace callers in `r44/tools/` (`xc_get_cpufreq_*`, `xc_set_cpufreq_*`, `xc_enable_turbo`, `xc_disable_turbo`, `xc_pm_*`) exist only in `tools/libs/ctrl/` and `tools/misc/xenpm.c`; no toolstack daemon passes guest xenstore values or guest buffers into `XEN_SYSCTL_pm_op`.

### `xen/drivers/acpi/pmstat.c` (6 functions — remains D0)
- `cpufreq_residency_update`, `cpufreq_statistic_update`, `cpufreq_statistic_init`, `cpufreq_statistic_exit`, `cpufreq_statistic_reset`, `do_get_pm_info`
- `do_get_pm_info()` (and static helper `cpufreq_statistic_reset()`) is called only from `do_sysctl()` (`xen/common/sysctl.c:171`, `case XEN_SYSCTL_get_pmstat:`), gated by `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:45`, dom0 only). Userspace callers in `r44/tools/` are confined to `tools/libs/ctrl/` and `tools/misc/xenpm.c`.
- `cpufreq_statistic_init()` and `cpufreq_statistic_exit()` are called only from `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:381,419`) and `cpufreq_del_cpu()` (`cpufreq.c:488`), which run only from dom0 `XENPF_set_processor_pminfo` (`set_px_pminfo`/`set_cppc_pminfo`), dom0 CPU hotplug (`XEN_SYSCTL_cpu_hotplug` / `XENPF_cpu_online` / `XENPF_cpu_offline` / `XENPF_core_parking`), or dom0 S3 suspend/resume (`XENPF_enter_acpi_sleep`).
- `cpufreq_statistic_update()` (and its helper `cpufreq_residency_update()`) is called only from `acpi_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/acpi.c:322`) and `powernow_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/powernow.c:115,130`), using Xen-internal P-state indices derived from dom0/firmware `_PSS` tables (`set_px_pminfo`). Guest workload can affect which P-state an ondemand governor selects, but guests do not control `_PSS` table contents, state counts, or driver indices.

### `xen/drivers/acpi/reboot.c` (1 function — remains D0)
- `acpi_reboot`
- Called only from `machine_restart()` (`xen/arch/x86/shutdown.c:614`), whose callers are `hwdom_shutdown()` (`xen/common/shutdown.c:29,50,56,61`, reached from `domain_shutdown()` only when `is_hardware_domain(d)` at `xen/common/domain.c:1396`), `panic()` (`xen/drivers/char/console.c:1376`), and `halt_machine()` (`xen/common/keyhandler.c:256`, serial console or dom0 `XEN_SYSCTL_debug_keys`).
- Takes no parameters and reads only firmware-populated `acpi_gbl_FADT.reset_register` and `acpi_gbl_FADT.reset_value`.

## Class changes

None (0 functions moved).
