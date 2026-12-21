# Class Check — X44-0262

Class changes: `0` (no functions moved to class `G`).

All 30 functions in chunk `X44-0262` (`xen/arch/x86/acpi/cpufreq/hwp.c:1-594`, 20 functions; `xen/arch/x86/acpi/cpufreq/powernow.c:1-318`, 10 functions; tree `r44`) were traced back to every direct and indirect caller under Qubes OS defaults (`CONFIG_XSM` disabled so `xen/include/xsm/dummy.h` enforces access via `xsm_default_action()`, PVH AppVMs, PV64 stub domains, PCI-passthrough driver domains). None of the 30 functions receives attacker-controlled input or is reachable from a guest, stub domain, or driver domain. Within these two `D0`-classed files, 6 functions are `__init` boot-only and 24 are dom0-only or hardware/timer-driven with no guest-controlled data.

## Reachability gates verified

1. **Boot command line and initcalls (6 `__init` functions, boot only):**
   - `hwp_cmdline_parse` and `hwp_handle_option` (`hwp.c`) are invoked only from `setup_cpufreq_option` (`xen/drivers/cpufreq/cpufreq.c:168`, `custom_param("cpufreq", ...)`).
   - `cpufreq_gov_hwp_init` (`hwp.c:112`) is an `__initcall`.
   - `hwp_register_driver` -> `hwp_available` (`hwp.c`) and `powernow_register_driver` (`powernow.c`) are invoked only from `cpufreq_driver_init` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:149,174`, `presmp_initcall`).

2. **Platform hypercall (`do_platform_op` / `compat_platform_op`, dom0 only):**
   - `xen/arch/x86/platform_hypercall.c:254` gates all sub-ops behind `xsm_platform_op(XSM_PRIV, op->cmd)`, which requires `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:98,608`; even under FLASK, `XENPF_set_processor_pminfo` requires `XEN__PM_OP` at `xen/xsm/flask/hooks.c:1602-1604`).
   - This gates `XENPF_set_processor_pminfo` (`XEN_PM_PX` -> `set_px_pminfo` -> `cpufreq_cpu_init` -> `cpufreq_add_cpu`; `XEN_PM_PDC` -> `acpi_set_pdc_bits` -> `arch_acpi_set_pdc_bits`), `XENPF_enter_acpi_sleep` (S3 suspend/resume `cpufreq_del_cpu`/`cpufreq_add_cpu` in `xen/arch/x86/acpi/power.c:202,304`), and `XENPF_cpu_online`/`XENPF_cpu_offline` (`cpu_callback` in `xen/drivers/cpufreq/cpufreq.c:933,936`).
   - Dom0's Linux kernel uploads host ACPI firmware tables (`_PCT`, `_PSS`, `_PSD`, `_PPC`, `_PDC`); no guest, xenstore node, or device model supplies this data.

3. **Sysctl hypercall (`do_sysctl`, dom0 only):**
   - `xen/common/sysctl.c:45` gates all sub-ops behind `xsm_sysctl(XSM_PRIV, op)` (`xen/include/xsm/dummy.h:177-182`, `is_control_domain(current->domain)`; under FLASK, `XEN__PM_OP` at `xen/xsm/flask/hooks.c:912-916`).
   - This gates `XEN_SYSCTL_pm_op` -> `do_pm_op` (`xen/drivers/acpi/pm-op.c:332`) and `XEN_SYSCTL_get_pmstat` -> `do_get_pm_info` (`xen/drivers/acpi/pmstat.c:223`).
   - In `tools/`, all callers of `XEN_SYSCTL_pm_op` / `XEN_SYSCTL_get_pmstat` (`tools/libs/ctrl/xc_pm.c`) are invoked solely by the dom0 admin CLI `tools/misc/xenpm.c`; neither `libxl`, `xl`, `xenstored`, nor QEMU calls them.

4. **Hardware interrupt and internal host governor timer paths (no guest-controlled input):**
   - `intel_thermal_interrupt()` (`xen/arch/x86/cpu/mcheck/mce_intel.c:68`) is an APIC LVT thermal hardware interrupt calling `hwp_active()`, which takes no arguments and returns `__ro_after_init bool hwp_in_use`.
   - `do_dbs_timer()` -> `dbs_check_cpu()` (`xen/drivers/cpufreq/cpufreq_ondemand.c:99,114,154,174`) calls `__cpufreq_driver_target()` -> `powernow_cpufreq_target()` -> `transition_pstate()` based on host physical CPU idle-time percentage; `target_freq` only selects an entry from the dom0/ACPI-supplied `data->freq_table` within `[policy->min, policy->max]`, with no guest-supplied buffer, handle, MSR, or hypercall data.
   - No guest MSR, CPUID, MMIO, or I/O port emulation path calls into `hwp.c` or `powernow.c`.

## Per-function class verification

| Function | File | Lines | Setup class | Verified class | Reachability path and gate |
|---|---|---:|---|---|---|
| `hwp_governor` | `hwp.c` | 34-56 | D0 | D0 (unchanged) | `cpufreq_gov_hwp.governor` via `__cpufreq_set_policy`/`cpufreq_del_cpu` behind `xsm_platform_op(XSM_PRIV)` / `xsm_sysctl(XSM_PRIV)`. |
| `hwp_handle_option` | `hwp.c` | 58-77 | D0 | D0 / BOOT-only (no escalation) | `__init`, called only by `hwp_cmdline_parse` (`hwp.c:85`) via `custom_param("cpufreq", ...)` at boot. |
| `hwp_cmdline_parse` | `hwp.c` | 79-97 | D0 | D0 / BOOT-only (no escalation) | `__init`, called only by `setup_cpufreq_option` (`drivers/cpufreq/cpufreq.c:168`) at boot. |
| `cpufreq_gov_hwp_init` | `hwp.c` | 105-111 | D0 | D0 / BOOT-only (no escalation) | `__init`, registered via `__initcall(cpufreq_gov_hwp_init)` (`hwp.c:112`), runs once at boot. |
| `hwp_active` | `hwp.c` | 114-117 | D0 | D0 (unchanged) | Called from `arch_acpi_set_pdc_bits` (`XSM_PRIV`), `pm-op.c`/`pmstat.c` (`XSM_PRIV`), and `intel_thermal_interrupt` (APIC IRQ); returns `__ro_after_init hwp_in_use` with no inputs. |
| `hwp_available` | `hwp.c` | 119-167 | D0 | D0 / BOOT-only (no escalation) | `__init`, called only by `hwp_register_driver` (`hwp.c:587`) from `presmp_initcall(cpufreq_driver_init)`. |
| `hwp_cpufreq_verify` | `hwp.c` | 169-181 | D0 | D0 (unchanged) | `hwp_cpufreq_driver.verify` via `__cpufreq_set_policy` (`utility.c:246`) behind `XSM_PRIV`. |
| `hwp_write_request` | `hwp.c` | 183-199 | D0 | D0 (unchanged) | Synchronous IPI callback from `hwp_cpufreq_target` (`hwp.c:223`) <- `set_hwp_para` behind `xsm_sysctl(XSM_PRIV)`. |
| `hwp_cpufreq_target` | `hwp.c` | 201-226 | D0 | D0 (unchanged) | Called by `set_hwp_para` (`hwp.c:579`) behind `xsm_sysctl(XSM_PRIV)`; `hwp_governor` never invokes `.target`. |
| `hdc_set_pkg_hdc_ctl` | `hwp.c` | 228-250 | D0 | D0 (unchanged) | Called only by `hwp_init_msrs` (`hwp.c:342`) during `cpufreq_add_cpu` behind `xsm_platform_op(XSM_PRIV)`. |
| `hdc_set_pm_ctl1` | `hwp.c` | 252-274 | D0 | D0 (unchanged) | Called only by `hwp_init_msrs` (`hwp.c:343`) during `cpufreq_add_cpu` behind `xsm_platform_op(XSM_PRIV)`. |
| `hwp_get_cpu_speeds` | `hwp.c` | 276-292 | D0 | D0 (unchanged) | Called only by `hwp_init_msrs` (`hwp.c:349`) during `cpufreq_add_cpu` behind `xsm_platform_op(XSM_PRIV)`. |
| `hwp_init_msrs` | `hwp.c` | 294-358 | D0 | D0 (unchanged) | Synchronous IPI callback from `hwp_cpufreq_cpu_init` (`hwp.c:369`) <- `cpufreq_add_cpu` behind `xsm_platform_op(XSM_PRIV)`. |
| `hwp_cpufreq_cpu_init` | `hwp.c` | 360-397 | D0 | D0 (unchanged) | `hwp_cpufreq_driver.init` via `cpufreq_add_cpu` (`cpufreq.c:360`) behind `xsm_platform_op(XSM_PRIV)`. |
| `hwp_cpufreq_cpu_exit` | `hwp.c` | 399-402 | D0 | D0 (unchanged) | `hwp_cpufreq_driver.exit` via `cpufreq_add_cpu`/`cpufreq_del_cpu` (`cpufreq.c:426,494`) behind `xsm_platform_op(XSM_PRIV)`. |
| `hwp_set_misc_turbo` | `hwp.c` | 411-439 | D0 | D0 (unchanged) | Synchronous IPI callback from `hwp_cpufreq_update` (`hwp.c:443`) behind `xsm_sysctl(XSM_PRIV)`. |
| `hwp_cpufreq_update` | `hwp.c` | 441-446 | D0 | D0 (unchanged) | `hwp_cpufreq_driver.update` via `cpufreq_update_turbo` (`pm-op.c:43`) <- `do_sysctl(XEN_SYSCTL_pm_op)` (`XSM_PRIV`). |
| `get_hwp_para` | `hwp.c` | 462-483 | D0 | D0 (unchanged) | Called by `get_cpufreq_cppc` (`pm-op.c:88`) <- `do_sysctl(XEN_SYSCTL_pm_op, GET_CPUFREQ_CPPC)` (`XSM_PRIV`). |
| `set_hwp_para` | `hwp.c` | 485-580 | D0 | D0 (unchanged) | Called by `set_cpufreq_cppc` (`pm-op.c:329`) <- `do_sysctl(XEN_SYSCTL_pm_op, SET_CPUFREQ_CPPC)` (`XSM_PRIV`). |
| `hwp_register_driver` | `hwp.c` | 583-594 | D0 | D0 / BOOT-only (no escalation) | `__init`, called only by `cpufreq_driver_init` (`x86/acpi/cpufreq/cpufreq.c:149`, `presmp_initcall`). |
| `transition_pstate` | `powernow.c` | 47-50 | D0 | D0 (unchanged) | Called only by `powernow_cpufreq_target` (`powernow.c:114,124,127`) with masked 3-bit hardware P-state from dom0/ACPI `_PSS`. |
| `update_cpb` | `powernow.c` | 53-69 | D0 | D0 (unchanged) | Synchronous IPI callback from `powernow_cpufreq_update` (`powernow.c:77`) behind `xsm_sysctl(XSM_PRIV)`. |
| `powernow_cpufreq_update` | `powernow.c` | 71-80 | D0 | D0 (unchanged) | `powernow_cpufreq_driver.update` via `cpufreq_update_turbo` (`pm-op.c:43`) <- `do_sysctl(XEN_SYSCTL_pm_op)` (`XSM_PRIV`). |
| `powernow_cpufreq_target` | `powernow.c` | 83-137 | D0 | D0 (unchanged) | `powernow_cpufreq_driver.target` via `__cpufreq_driver_target` (`utility.c:203`) from host `ondemand` timer or dom0 `XSM_PRIV` sysctl/platform_op; selects only from dom0/ACPI `freq_table`. |
| `amd_fixup_frequency` | `powernow.c` | 139-164 | D0 | D0 (unchanged) | Called only by `get_cpu_data` (`powernow.c:183`) during `powernow_cpufreq_cpu_init` behind `xsm_platform_op(XSM_PRIV)`. |
| `get_cpu_data` | `powernow.c` | 171-184 | D0 | D0 (unchanged) | Synchronous IPI callback from `powernow_cpufreq_cpu_init` (`powernow.c:255`) behind `xsm_platform_op(XSM_PRIV)`. |
| `powernow_cpufreq_verify` | `powernow.c` | 186-200 | D0 | D0 (unchanged) | `powernow_cpufreq_driver.verify` via `__cpufreq_set_policy` (`utility.c:246`) behind `xsm_platform_op(XSM_PRIV)` / `xsm_sysctl(XSM_PRIV)`. |
| `powernow_cpufreq_cpu_init` | `powernow.c` | 202-291 | D0 | D0 (unchanged) | `powernow_cpufreq_driver.init` via `cpufreq_add_cpu` (`cpufreq.c:360`) behind `xsm_platform_op(XSM_PRIV)`. |
| `powernow_cpufreq_cpu_exit` | `powernow.c` | 293-298 | D0 | D0 (unchanged) | `powernow_cpufreq_driver.exit` via `cpufreq_add_cpu`/`cpufreq_del_cpu` (`cpufreq.c:426,494`) behind `xsm_platform_op(XSM_PRIV)`. |
| `powernow_register_driver` | `powernow.c` | 312-318 | D0 | D0 / BOOT-only (no escalation) | `__init`, called only by `cpufreq_driver_init` (`x86/acpi/cpufreq/cpufreq.c:174`, `presmp_initcall`). |
