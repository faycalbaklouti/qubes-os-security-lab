# Class Check — X44-0308

No class changes (`0` functions moved to class `G`). All 19 functions across `xen/drivers/cpufreq/cpufreq_ondemand.c` (12) and `xen/drivers/cpufreq/utility.c` (7) in tree `r44` remain non-G (`D0` chunk: 17 dom0/hardware-timer/idle functions and 2 `__init` boot-only functions inside the `D0` files).

## Reachability verification

Under Qubes OS defaults (`# CONFIG_XSM is not set` in `xen/.config`, so `xen/include/xsm/dummy.h` governs access via `xsm_default_action()`), every entry point into `X44-0308` is blocked from HVM/PVH qubes, PV stub domains, and driver domains:

1. **Boot command line and initcalls (2 functions, boot only):**
   - `cpufreq_dbs_handle_option()` (`cpufreq_ondemand.c:314-356`, `__init`) is invoked only via `cpufreq_gov_dbs.handle_option` from `cpufreq_cmdline_parse()` (`xen/drivers/cpufreq/cpufreq.c:911`) <- `setup_cpufreq_option()` (`custom_param("cpufreq", ...)`).
   - `cpufreq_gov_dbs_init()` (`cpufreq_ondemand.c:364-370`, `__init`) runs once at boot via `__initcall(cpufreq_gov_dbs_init)` (`:371`).

2. **Sysctl hypercall (`do_sysctl`, dom0 only):**
   - `xen/common/sysctl.c:45` enforces `xsm_sysctl(XSM_PRIV, op)` before dispatching `XEN_SYSCTL_pm_op` -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`).
   - `xsm_sysctl(XSM_PRIV, op)` evaluates `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97`), permitting only `is_control_domain(src)` (dom0) and returning `-EPERM` for unprivileged guests, PV stub domains (`XSM_DM_PRIV`), and driver domains.
   - `do_pm_op()` is the sole hypercall path to `write_ondemand_sampling_rate()`, `write_ondemand_up_threshold()`, `get_cpufreq_ondemand_para()`, `cpufreq_driver_getavg(..., USR_GETAVG)`, `cpufreq_policy_from_governor()` (via `set_cpufreq_gov`), and `__cpufreq_set_policy()` (via `set_cpufreq_gov` and `set_cpufreq_para`), and transitively `cpufreq_governor_dbs()`, `dbs_timer_init()`, `dbs_timer_exit()`, `cpufreq_frequency_table_verify()`, `__cpufreq_driver_target()`, and `cpufreq_frequency_table_target()`.
   - Toolstack verification: `xc_get_cpufreq_para`, `xc_set_cpufreq_gov`, `xc_set_cpufreq_para`, and `xc_get_cpufreq_avgfreq` in `tools/libs/ctrl/xc_pm.c` are called only by the dom0 admin CLI `tools/misc/xenpm.c`; no xenstore watcher, device model, or guest-filled buffer feeds `XEN_SYSCTL_pm_op`.

3. **Platform hypercall (`do_platform_op` / `compat_platform_op`, dom0 only):**
   - `xen/arch/x86/platform_hypercall.c:254` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` before dispatching `XENPF_set_processor_pminfo` (`set_px_pminfo`, `set_cppc_pminfo`), `XENPF_cpu_online` / `XENPF_cpu_offline` (`cpu_callback`), and `XENPF_enter_acpi_sleep` (`xen/arch/x86/acpi/power.c:202,304`).
   - These paths are the only callers of `cpufreq_add_cpu()`, `cpufreq_del_cpu()`, and `cpufreq_limit_change()`, reaching `cpufreq_frequency_table_cpuinfo()`, `cpufreq_frequency_table_verify()`, `cpufreq_frequency_table_target()`, `__cpufreq_driver_target()`, `cpufreq_driver_getavg()` (via `amd_cppc_init_msrs`), `__cpufreq_set_policy()`, `cpufreq_policy_from_governor()` (via `amd_cppc_epp_cpu_init`), `cpufreq_governor_dbs()`, `dbs_timer_init()`, and `dbs_timer_exit()`.
   - Only dom0's Linux kernel uploads host ACPI `_PCT`/`_PSS`/`_PSD`/`_PPC`/`_CPC` tables; no guest supplies data on this path. (`xen/arch/x86/pv/shim.c:899` calls `cpu_down_helper()` only in PV-shim mode, not Qubes host Xen.)

4. **Internal ondemand timer and CPU idle loop (D0 hardware events, no guest input):**
   - `do_dbs_timer()` -> `dbs_check_cpu()`, `cpufreq_dbs_timer_suspend()`, and `cpufreq_dbs_timer_resume()` execute from `TIMER_SOFTIRQ` or `acpi_processor_idle()` / `mwait_idle()` (`xen/arch/x86/acpi/cpu_idle.c` and `xen/arch/x86/cpu/mwait-idle.c`) when the `ondemand` governor is active.
   - These functions read only Xen monotonic time (`NOW()`), per-CPU idle vCPU runtime (`get_cpu_idle_time()`), and host `MSR_IA32_APERF`/`MSR_IA32_MPERF` counters (guest MSR accesses to cpufreq/APERF/MPERF MSRs are blocked unless `is_cpufreq_controller(d)`, dom0 only; `xen/arch/x86/msr.c:241,557` and `xen/arch/x86/pv/emul-priv-op.c:966,1133,1181`), and clamp frequency targets to dom0-configured `[policy->min, policy->max]`. No guest-controlled values reach these functions, and governor stop/start transitions (`dbs_timer_exit`/`dbs_timer_init`) require dom0 `XSM_PRIV`.

## Per-function class table

| File | Function | Lines | Initial class | Final class | Justification |
|---|---|---:|---|---|---|
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `write_ondemand_sampling_rate` | 61-69 | D0 | D0 | Called only by `set_cpufreq_para` behind `xsm_sysctl(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `write_ondemand_up_threshold` | 71-79 | D0 | D0 | Called only by `set_cpufreq_para` behind `xsm_sysctl(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `get_cpufreq_ondemand_para` | 81-96 | D0 | D0 | Called only by `get_cpufreq_para` behind `xsm_sysctl(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `dbs_check_cpu` | 99-176 | D0 | D0 | Called only by `do_dbs_timer` (internal timer / idle exit) on host idle time and APERF/MPERF counters; no guest input. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `do_dbs_timer` | 178-189 | D0 | D0 | Per-CPU timer callback registered in `dbs_timer_init` under `XSM_PRIV`, invoked by `TIMER_SOFTIRQ` or `cpufreq_dbs_timer_resume`. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `dbs_timer_init` | 191-205 | D0 | D0 | Called only by `cpufreq_governor_dbs(CPUFREQ_GOV_START)` behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `dbs_timer_exit` | 207-219 | D0 | D0 | Called only by `cpufreq_governor_dbs(CPUFREQ_GOV_STOP)` behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `cpufreq_governor_dbs` | 221-312 | D0 | D0 | `cpufreq_gov_dbs.governor` hook invoked only via `__cpufreq_set_policy` / `cpufreq_del_cpu` behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `cpufreq_dbs_handle_option` | 314-356 | D0 | D0 (boot only) | `__init` boot command-line parser called only from `setup_cpufreq_option` (`custom_param("cpufreq")`). |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `cpufreq_gov_dbs_init` | 364-370 | D0 | D0 (boot only) | `__init` `__initcall` run once at hypervisor boot. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `cpufreq_dbs_timer_suspend` | 373-383 | D0 | D0 | Called only from `acpi_processor_idle` / `mwait_idle` in Xen idle loop; no guest input. |
| `xen/drivers/cpufreq/cpufreq_ondemand.c` | `cpufreq_dbs_timer_resume` | 385-405 | D0 | D0 | Called only from `acpi_processor_idle` / `mwait_idle` in Xen idle loop; no guest input (governor toggle requires dom0 `XSM_PRIV`). |
| `xen/drivers/cpufreq/utility.c` | `cpufreq_frequency_table_cpuinfo` | 42-81 | D0 | D0 | Called only by `acpi_cpufreq_cpu_init` / `powernow_cpufreq_cpu_init` via `cpufreq_add_cpu` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/utility.c` | `cpufreq_frequency_table_verify` | 83-113 | D0 | D0 | Called only by `acpi_cpufreq_verify` / `powernow_cpufreq_verify` via `__cpufreq_set_policy` behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/utility.c` | `cpufreq_frequency_table_target` | 115-186 | D0 | D0 | Called only by `acpi_cpufreq_target` / `powernow_cpufreq_target` via `__cpufreq_driver_target` (dom0 `XSM_PRIV` or internal ondemand timer). |
| `xen/drivers/cpufreq/utility.c` | `__cpufreq_driver_target` | 193-210 | D0 | D0 | Called only by cpufreq governors from dom0 `XSM_PRIV` hypercalls or internal ondemand timer; no guest input. |
| `xen/drivers/cpufreq/utility.c` | `cpufreq_driver_getavg` | 212-225 | D0 | D0 | Called only by `do_pm_op(GET_CPUFREQ_AVGFREQ)` (`XSM_PRIV`), `amd_cppc_init_msrs` (`XSM_PRIV`), or `dbs_check_cpu` (internal timer). |
| `xen/drivers/cpufreq/utility.c` | `__cpufreq_set_policy` | 235-284 | D0 | D0 | Called only by `set_cpufreq_gov`, `set_cpufreq_para`, `cpufreq_add_cpu`, and `cpufreq_limit_change`, all behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/utility.c` | `cpufreq_policy_from_governor` | 286-298 | D0 | D0 | Called only by `set_cpufreq_gov` (`XSM_PRIV`) and `amd_cppc_epp_cpu_init` (`XSM_PRIV`). |
