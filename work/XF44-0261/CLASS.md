# Class Check — X44-0261

No class changes (`0` functions moved to class `G`). All 41 functions across `xen/arch/x86/acpi/cpufreq/acpi.c` (18), `xen/arch/x86/acpi/cpufreq/amd-cppc.c` (18), and `xen/arch/x86/acpi/cpufreq/cpufreq.c` (5) in tree `r44` remain non-G (`D0` chunk: 35 dom0/hardware-timer functions and 6 `__init` boot-only functions inside the `D0` files).

## Reachability verification

Under Qubes OS defaults (`CONFIG_XSM` is not set in `xen/.config`, so `xen/include/xsm/dummy.h` governs access via `xsm_default_action()`), every call path into `X44-0261` is blocked from HVM/PVH qubes, PV stub domains, and driver domains:

1. **Boot command line and initcalls (6 functions, boot only):**
   - `amd_cppc_cmdline_parse` and `amd_cppc_handle_option` (`amd-cppc.c`) are `__init` and called only from `setup_cpufreq_option` (`xen/drivers/cpufreq/cpufreq.c:175`, `custom_param("cpufreq", ...)`).
   - `cpufreq_driver_init` (`cpufreq.c:237`, `presmp_initcall`) calls `__init` `acpi_cpufreq_register` (`acpi.c:492`) or `__init` `amd_cppc_register_driver` (`amd-cppc.c:499`).
   - `cpufreq_driver_late_init` (`cpufreq.c:250`, `__initcall`) clears `cpufreq_driver.get`.

2. **Platform hypercall (`do_platform_op` / `compat_platform_op`, dom0 only):**
   - `xen/arch/x86/platform_hypercall.c:254` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` before dispatching `XENPF_set_processor_pminfo` (`XEN_PM_PX` -> `set_px_pminfo`, `XEN_PM_CPPC` -> `set_cppc_pminfo`), `XENPF_enter_acpi_sleep` (`xen/arch/x86/acpi/power.c:202,304`), and `XENPF_cpu_online`/`XENPF_cpu_offline` (`cpu_callback`).
   - `xsm_platform_op(XSM_PRIV, ...)` evaluates `is_control_domain(current->domain)` (`d->is_privileged`), which holds only for dom0. Neither stub domains (`XSM_DM_PRIV`) nor driver domains pass `XSM_PRIV`.
   - Dom0's Linux kernel uploads host ACPI firmware tables (`_PCT`, `_PSS`, `_PSD`, `_PPC`, `_CPC`) for physical CPUs; no guest, xenstore node, or device model supplies this data.

3. **Sysctl hypercall (`do_sysctl`, dom0 only):**
   - `xen/common/sysctl.c:42` enforces `xsm_sysctl(XSM_PRIV, op)` before dispatching `XEN_SYSCTL_pm_op` -> `do_pm_op` (`xen/drivers/acpi/pm-op.c:332`), which reaches `cpufreq_driver.get` (`GET_CPUFREQ_PARA`), `cpufreq_driver.verify` / `setpolicy` / `target` (`SET_CPUFREQ_GOV`, `SET_CPUFREQ_PARA`), and `cpufreq_driver_getavg` -> `get_measured_perf` (`GET_CPUFREQ_AVGFREQ`).
   - Under Qubes defaults, `XSM_PRIV` restricts `do_sysctl` strictly to dom0 (`xenpm` / `libxc`).

4. **Internal ondemand governor timer and hardware MSRs (D0 hardware event, no guest input):**
   - When the `ondemand` governor (`cpufreq_gov_dbs`) is active, `do_dbs_timer` and `cpufreq_dbs_timer_resume` call `dbs_check_cpu` -> `cpufreq_driver_getavg(j, GOV_GETAVG)` -> `get_measured_perf` -> `read_measured_perf_ctrs` and `__cpufreq_driver_target` -> `acpi_cpufreq_target` / `amd_cppc_cpufreq_target`.
   - This path reads only host idle time and hardware `MSR_IA32_APERF`/`MSR_IA32_MPERF` counters (guest MSR writes to `APERF`, `MPERF`, `PERF_CTL`, `PERF_STATUS` are write-discarded or `#GP` unless `is_cpufreq_controller(d)`, dom0-only; `xen/arch/x86/msr.c:235,553` and `xen/arch/x86/pv/emul-priv-op.c:1176`), and targets frequencies bounded by dom0-configured `policy->min`/`policy->max`. No guest-controlled values enter these functions.

## Per-function class table

| File | Function | Lines | Initial class | Final class | Justification |
|---|---|---:|---|---|---|
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `extract_io` | 36-48 | D0 | D0 | Called via `extract_freq` from `check_freqs` (`acpi_cpufreq_target`) and `get_cur_freq_on_cpu`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `extract_msr` | 50-63 | D0 | D0 | Called via `extract_freq` from `check_freqs` and `get_cur_freq_on_cpu`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `extract_freq` | 65-75 | D0 | D0 | Called only by `get_cur_freq_on_cpu` and `check_freqs`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `do_drv_read` | 98-115 | D0 | D0 | Called only by `drv_read` (`get_cur_val`); reads host MSR or ACPI `_PCT` I/O port. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `do_drv_write` | 117-138 | D0 | D0 | Called only by `drv_write` (`acpi_cpufreq_target`); writes host MSR or ACPI `_PCT` I/O port. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `drv_read` | 140-151 | D0 | D0 | Called only by `get_cur_val`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `drv_write` | 153-159 | D0 | D0 | Called only by `acpi_cpufreq_target`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `get_cur_val` | 161-200 | D0 | D0 | Called only by `get_cur_freq_on_cpu` and `check_freqs`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `get_cur_freq_on_cpu` | 202-219 | D0 | D0 | Called by `acpi_cpufreq_cpu_init` (`XENPF_set_processor_pminfo`) and `get_cpufreq_para` (`XEN_SYSCTL_pm_op`, `XSM_PRIV`). |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `intel_feature_detect` | 221-229 | D0 | D0 | Called by `feature_detect` (`acpi_cpufreq_cpu_init`) and `hwp_init_msrs` (`hwp_cpufreq_cpu_init`); dom0/host CPUID only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `feature_detect` | 231-234 | D0 | D0 | IPI callback from `acpi_cpufreq_cpu_init`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `check_freqs` | 236-249 | D0 | D0 | Called only by `acpi_cpufreq_target` when `acpi_pstate_strict` boot param is set; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `acpi_cpufreq_target` | 251-328 | D0 | D0 | `cpufreq_driver.target` hook invoked by governors via dom0 hypercalls or internal ondemand timer. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `acpi_cpufreq_verify` | 330-344 | D0 | D0 | `cpufreq_driver.verify` hook via `__cpufreq_set_policy` from dom0 `XENPF_set_processor_pminfo` / `XEN_SYSCTL_pm_op`. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `acpi_cpufreq_guess_freq` | 347-372 | D0 | D0 | Called only by `acpi_cpufreq_cpu_init` (`SYSTEM_IO` path); dom0 only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `acpi_cpufreq_cpu_init` | 374-472 | D0 | D0 | `cpufreq_driver.init` hook via `cpufreq_add_cpu` from dom0 `XENPF_set_processor_pminfo`, CPU hotplug, or S3 resume. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `acpi_cpufreq_cpu_exit` | 474-479 | D0 | D0 | `cpufreq_driver.exit` hook via `cpufreq_add_cpu` error path or `cpufreq_del_cpu` (CPU offline/S3 suspend); dom0 only. |
| `xen/arch/x86/acpi/cpufreq/acpi.c` | `acpi_cpufreq_register` | 492-495 | D0 | D0 (boot only) | `__init` called only by `presmp_initcall(cpufreq_driver_init)`. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_handle_option` | 40-59 | D0 | D0 (boot only) | `__init` called only by `amd_cppc_cmdline_parse` (`custom_param("cpufreq")`). |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_cmdline_parse` | 61-79 | D0 | D0 (boot only) | `__init` called only by `setup_cpufreq_option` (`custom_param("cpufreq")`). |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_khz_to_perf` | 89-137 | D0 | D0 | Called only by `amd_cppc_cpufreq_target`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_get_cpc_freq` | 144-167 | D0 | D0 | Called only by `amd_cppc_init_msrs` and `amd_get_max_freq`; dom0 `XENPF_set_processor_pminfo`/hotplug/S3 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_get_max_freq` | 170-184 | D0 | D0 | Called only by `amd_cppc_init_msrs`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_cpufreq_verify` | 186-192 | D0 | D0 | `cpufreq_driver.verify` hook via `__cpufreq_set_policy` from dom0 `XENPF_set_processor_pminfo` / `XEN_SYSCTL_pm_op`. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_write_request_msrs` | 194-199 | D0 | D0 | IPI callback from `amd_cppc_write_request`; writes host `MSR_AMD_CPPC_REQ`. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_write_request` | 201-219 | D0 | D0 | Called only by `amd_cppc_cpufreq_target` and `amd_cppc_epp_set_policy`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_cpufreq_target` | 221-247 | D0 | D0 | `cpufreq_driver.target` hook via governors from dom0 hypercalls or internal ondemand timer. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_init_msrs` | 249-333 | D0 | D0 | IPI callback from `amd_cppc_cpufreq_init_perf`; dom0 `XENPF_set_processor_pminfo`/hotplug/S3 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_boost_init` | 342-349 | D0 | D0 | Called only by `amd_cppc_cpufreq_init_perf`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_cpufreq_cpu_exit` | 351-354 | D0 | D0 | `cpufreq_driver.exit` hook and `amd_cppc_cpufreq_init_perf` error path; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_cpufreq_init_perf` | 356-384 | D0 | D0 | Called only by `amd_cppc_cpufreq_cpu_init` and `amd_cppc_epp_cpu_init`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_cpufreq_cpu_init` | 386-398 | D0 | D0 | `amd_cppc_cpufreq_driver.init` hook via `cpufreq_add_cpu`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_epp_cpu_init` | 400-414 | D0 | D0 | `amd_cppc_epp_driver.init` hook via `cpufreq_add_cpu`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_prepare_policy` | 416-465 | D0 | D0 | Called only by `amd_cppc_epp_set_policy`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_epp_set_policy` | 467-477 | D0 | D0 | `amd_cppc_epp_driver.setpolicy` hook via `__cpufreq_set_policy`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/amd-cppc.c` | `amd_cppc_register_driver` | 499-512 | D0 | D0 (boot only) | `__init` called only by `presmp_initcall(cpufreq_driver_init)`. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `read_measured_perf_ctrs` | 50-56 | D0 | D0 | Called only by `get_measured_perf`; reads host `APERF`/`MPERF` MSRs. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `get_measured_perf` | 71-124 | D0 | D0 | Called via `cpufreq_driver_getavg` from dom0 `XEN_SYSCTL_pm_op`, `amd_cppc_init_msrs`, or internal ondemand timer on host MSRs. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `cpufreq_driver_init` | 126-236 | D0 | D0 (boot only) | `__init` `presmp_initcall`. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `cpufreq_driver_late_init` | 239-249 | D0 | D0 (boot only) | `__init` `__initcall`. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `cpufreq_cpu_init` | 252-260 | D0 | D0 | Called only by `set_px_pminfo` and `set_cppc_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
