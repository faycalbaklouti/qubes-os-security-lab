# Class Verification for chunk X43-0086 (`r43`)

**Chunk:** `X43-0086` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:1-690`, 22 functions, initial class `D0`).

**Result:** **0 class changes.** No function in `xen/arch/x86/acpi/cpufreq/cpufreq.c` is reachable with attacker-controlled data from an HVM/PVH qube, a PV64 stub domain, or a driver domain under Qubes OS 4.3 defaults (`# CONFIG_XSM is not set`, dummy `XSM_PRIV` enforcing `is_control_domain(current->domain)`). All 22 functions remain non-G (`20 D0`, `2 BOOT` `__init` functions inside this `D0` file).

## Entry-point verification

- **`do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:217-231`):** Checks `xsm_platform_op(XSM_PRIV, op->cmd)` before dispatching `XENPF_set_processor_pminfo` -> `set_px_pminfo()` -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` or `cpufreq_limit_change()`. Only dom0 passes `XSM_PRIV`. Dom0 Linux (`xen-acpi-processor`) supplies host firmware ACPI `_PCT`/`_PSS`/`_PSD`/`_PPC` tables; no guest xenstore, QEMU, or guest buffer data enters `set_px_pminfo()`.
- **`do_sysctl()` (`xen/common/sysctl.c:32-47`):** Checks `xsm_sysctl(XSM_PRIV, op)` before dispatching `XEN_SYSCTL_pm_op` -> `do_pm_op()` (`GET_CPUFREQ_PARA`, `SET_CPUFREQ_GOV`, `SET_CPUFREQ_PARA`, `GET_CPUFREQ_AVGFREQ`). Only dom0 passes `XSM_PRIV`.
- **CPU hotplug and ACPI S3 (`cpu_callback`, `enter_state`):** Triggered only by dom0 `XENPF_cpu_online`/`XENPF_cpu_offline` and `XENPF_enter_acpi_sleep` (all gated by `xsm_platform_op(XSM_PRIV, ...)`).
- **Boot initcalls (`presmp_initcall`, `__initcall`):** `cpufreq_driver_init()` and `cpufreq_driver_late_init()` are `__init` functions executed once during Xen boot before any domain runs.
- **Guest MSR / I/O emulation:** `xen/arch/x86/msr.c:163-171,481-487` and `xen/arch/x86/pv/emul-priv-op.c:1152-1160` treat `MSR_IA32_PERF_STATUS`, `MSR_IA32_PERF_CTL`, `MSR_IA32_APERF`, and `MSR_IA32_MPERF` as RAZ/write-discard for all non-`is_cpufreq_controller(d)` domains and never call into `cpufreq.c`.
- **Internal `ondemand` timer / idle exit (`do_dbs_timer`, `cpufreq_dbs_timer_resume` -> `dbs_check_cpu`):** When `acpi-cpufreq` and `ondemand` are active, `dbs_check_cpu()` calls `get_measured_perf(j, GOV_GETAVG)` and `acpi_cpufreq_target()`. Guests running on a physical CPU only influence aggregate CPU utilization and hardware APERF/MPERF ratios, never supplying any structured input, index, pointer, or ACPI state outside dom0-configured `freq_table` and `policy->min..max` bounds. Both functions were additionally checked against bug classes (a)-(l) and contain no guest-triggerable defect.

## Per-function class check

| File | Function | Lines | Setup Class | Verified Class | Justification |
|---|---|---|---|---|---|
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `extract_io` | 58-70 | D0 | D0 | Called via `extract_freq` from `check_freqs` (`acpi_cpufreq_target`) and `get_cur_freq_on_cpu`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `extract_msr` | 72-85 | D0 | D0 | Called via `extract_freq` from `check_freqs` and `get_cur_freq_on_cpu`; dom0/ondemand timer on host MSRs only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `extract_freq` | 87-97 | D0 | D0 | Called by `get_cur_freq_on_cpu` and `check_freqs`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `do_drv_read` | 120-137 | D0 | D0 | IPI callback from `drv_read` <- `get_cur_val`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `do_drv_write` | 139-160 | D0 | D0 | IPI callback from `drv_write` <- `acpi_cpufreq_target`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `drv_read` | 162-173 | D0 | D0 | Called only by `get_cur_val`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `drv_write` | 175-181 | D0 | D0 | Called only by `acpi_cpufreq_target`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `get_cur_val` | 183-221 | D0 | D0 | Called by `get_cur_freq_on_cpu` and `check_freqs`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `read_measured_perf_ctrs` | 235-241 | D0 | D0 | IPI callback from `get_measured_perf`; reads host APERF/MPERF MSRs only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `get_measured_perf` | 256-309 | D0 | D0 | Called via `cpufreq_driver_getavg` from dom0 `XEN_SYSCTL_pm_op` (`GET_CPUFREQ_AVGFREQ`) and internal ondemand timer. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `get_cur_freq_on_cpu` | 311-329 | D0 | D0 | Called by `acpi_cpufreq_cpu_init` (`XENPF_set_processor_pminfo`) and `get_cpufreq_para` (`XEN_SYSCTL_pm_op`, `XSM_PRIV`). |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `intel_feature_detect` | 331-342 | D0 | D0 | Called by `feature_detect` (`acpi_cpufreq_cpu_init`) and `hwp_init_msrs` (`hwp_cpufreq_cpu_init`); dom0/host CPUID only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `feature_detect` | 344-347 | D0 | D0 | IPI callback from `acpi_cpufreq_cpu_init`; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `check_freqs` | 349-362 | D0 | D0 | Called only by `acpi_cpufreq_target` when boot param `acpi_pstate_strict=1`; dom0/ondemand timer only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `acpi_cpufreq_target` | 364-443 | D0 | D0 | `cpufreq_driver.target` hook via `__cpufreq_driver_target` from dom0 `XEN_SYSCTL_pm_op`/`XENPF_set_processor_pminfo` or internal ondemand timer. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `acpi_cpufreq_verify` | 445-460 | D0 | D0 | `cpufreq_driver.verify` hook via `__cpufreq_set_policy` from dom0 `XENPF_set_processor_pminfo` / `XEN_SYSCTL_pm_op`. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `acpi_cpufreq_guess_freq` | 463-488 | D0 | D0 | Called only by `acpi_cpufreq_cpu_init` (`SYSTEM_IO` path); dom0 only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `acpi_cpufreq_cpu_init` | 490-602 | D0 | D0 | `cpufreq_driver.init` hook via `cpufreq_add_cpu` from dom0 `XENPF_set_processor_pminfo`, CPU hotplug, or S3 resume. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `acpi_cpufreq_cpu_exit` | 604-615 | D0 | D0 | `cpufreq_driver.exit` hook via `cpufreq_add_cpu` error path or `cpufreq_del_cpu` on CPU offline / S3 suspend; dom0 only. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `cpufreq_driver_init` | 627-666 | D0 (BOOT init) | D0 (BOOT init) | `__init` `presmp_initcall` run once at Xen boot; stays non-G inside this D0 file. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `cpufreq_driver_late_init` | 669-679 | D0 (BOOT init) | D0 (BOOT init) | `__init` `__initcall` run once at Xen boot; stays non-G inside this D0 file. |
| `xen/arch/x86/acpi/cpufreq/cpufreq.c` | `cpufreq_cpu_init` | 682-690 | D0 | D0 | Called only by `set_px_pminfo` via `XENPF_set_processor_pminfo` (`XSM_PRIV`); dom0 only. |
