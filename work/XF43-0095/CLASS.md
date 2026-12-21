# Class Check for Chunk X43-0095 (`xen/drivers/cpufreq/cpufreq.c`, `xen/drivers/cpufreq/utility.c`, tree `r43`)

**Class changes: 0** (0 functions moved to class `G`; both files remain `D0`).

## Reachability Summary

Every one of the 30 functions in chunk `X43-0095` (17 in `xen/drivers/cpufreq/cpufreq.c:1-716` and 13 in `xen/drivers/cpufreq/utility.c:1-487`) was traced transitively to its root entry points across `/srv/lanes/xenwave/trees/r43` using `xenidx.py callers` and tree-wide `grep`. Under Qubes OS 4.3 defaults (`# CONFIG_XSM is not set` in `r43/xen/.config`, `# CONFIG_PV32 is not set`, AppVMs are PVH, HVM qubes use PV64 stub domains, driver domains have PCI passthrough), no HVM/PVH qube, PV64 stub domain, or driver domain can reach any function in this chunk, directly or via data forwarded by dom0:

1. **Boot-only `__init` functions (6 functions in `cpufreq.c`, stay in `D0` chunk as boot-only):**
   - `setup_cpufreq_option` (`73-139`, `custom_param("cpufreq")`), `cpufreq_cmdline_parse` (`613-669`), and `cpufreq_handle_common_option` (`593-611`) run only during Xen boot command-line parsing before any domain exists and reside in `.init`.
   - `cpufreq_register_governor` (`158-168`), `cpufreq_presmp_init` (`696-700`, `presmp_initcall`), and `cpufreq_register_driver` (`703-716`, from `presmp_initcall(cpufreq_driver_init)`) run once at boot and reside in `.init`.

2. **Platform hypercall paths (`do_platform_op` / `compat_platform_op`, dom0 only):**
   - `xen/arch/x86/platform_hypercall.c:229` (shared by `compat_platform_op` via `xen/arch/x86/x86_64/platform_hypercall.c:48`) enforces `xsm_platform_op(XSM_PRIV, op->cmd)` before dispatching `XENPF_set_processor_pminfo` (`XEN_PM_PX` -> `set_px_pminfo` / `compat_set_px_pminfo`), `XENPF_enter_acpi_sleep` (`acpi_enter_sleep` -> `enter_state` -> `cpufreq_del_cpu(0)` / `cpufreq_add_cpu(0)`), `XENPF_cpu_online`, `XENPF_cpu_offline`, and `XENPF_core_parking` (`cpu_up`/`cpu_down` -> `cpu_callback`).
   - Under `# CONFIG_XSM is not set`, `xsm_platform_op` (`xen/include/xsm/dummy.h:611-615`) calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`) -> `is_control_domain(src)` -> `evaluate_nospec(d->is_privileged)` (`xen/include/xen/sched.h:1114`). `CDF_privileged` is assigned only to `DOMID_IDLE` (`xen/common/sched/core.c:3043`) and dom0 (`xen/arch/x86/setup.c:923`). HVM/PVH qubes, PV64 stub domains (`XSM_DM_PRIV` only), and driver domains all fail with `-EPERM`.

3. **Sysctl hypercall paths (`do_sysctl`, dom0 only):**
   - `xen/common/sysctl.c:45` enforces `xsm_sysctl(XSM_PRIV, op)` before dispatching `XEN_SYSCTL_get_pmstat` (`do_get_pm_info` -> `cpufreq_residency_update`, `cpufreq_statistic_reset`), `XEN_SYSCTL_pm_op` (`do_pm_op` -> `__find_governor`, `cpufreq_driver_getavg`, `cpufreq_update_turbo`, `cpufreq_get_turbo_status`, `__cpufreq_set_policy`, and governor callbacks), and `XEN_SYSCTL_smt` (`cpu_up`/`cpu_down` -> `cpu_callback`).
   - `xsm_sysctl` (`xen/include/xsm/dummy.h:175-180`) enforces `XSM_PRIV`, rejecting all non-dom0 callers with `-EPERM`.

4. **Internal timer / idle callbacks (no guest-controlled data):**
   - When the `ondemand` governor (`cpufreq_gov_dbs`) is active (default on AMD/Hygon `powernow`; not registered on Intel hosts where Qubes patch 1016 enables HWP), `do_dbs_timer` and `cpufreq_dbs_timer_resume` (invoked from `mwait-idle.c` / `cpu_idle.c`) call `dbs_check_cpu()` -> `cpufreq_driver_getavg()` and `__cpufreq_driver_target()` -> `acpi_cpufreq_target()` / `powernow_cpufreq_target()` -> `cpufreq_frequency_table_target()` and `cpufreq_statistic_update()` -> `cpufreq_residency_update()`.
   - These callbacks consume only Xen's monotonic `NOW()`, `get_cpu_idle_time()`, hardware `MSR_IA32_APERF`/`MSR_IA32_MPERF`, and dom0-supplied ACPI `_PSS`/`_PSD`/`_PPC` tables; no guest memory, hypercall input, xenstore key, MSR write, or device-model data reaches them.

5. **Dom0 toolstack / indirect forwarding check:**
   - Across `r43/tools/`, every caller of `XEN_SYSCTL_get_pmstat` and `XEN_SYSCTL_pm_op` (`tools/libs/ctrl/xc_pm.c`) is invoked exclusively by the dom0 admin CLI `tools/misc/xenpm.c`. `XENPF_set_processor_pminfo` is invoked only by dom0's `xen-acpi-processor` kernel driver using host ACPI firmware tables. No guest-controlled xenstore key, stubdom request, or guest buffer is forwarded into cpufreq.

## Per-Function Verification

| File | Function | Lines | Setup Class | Verified Class | Justifying Path |
|---|---|---:|---|---|---|
| `cpufreq.c` | `setup_cpufreq_option` | 73-139 | D0 | D0 (boot only) | `__init`, `custom_param("cpufreq")` at boot |
| `cpufreq.c` | `__find_governor` | 144-156 | D0 | D0 | boot `cpufreq_register_governor`; `do_sysctl(XEN_SYSCTL_pm_op)` gated by `xsm_sysctl(XSM_PRIV)` |
| `cpufreq.c` | `cpufreq_register_governor` | 158-168 | D0 | D0 (boot only) | `__init`, `__initcall` governor registrations |
| `cpufreq.c` | `cpufreq_limit_change` | 170-191 | D0 | D0 | `set_px_pminfo` <- `do_platform_op`/`compat_platform_op` gated by `xsm_platform_op(XSM_PRIV)` |
| `cpufreq.c` | `cpufreq_add_cpu` | 193-352 | D0 | D0 | `set_px_pminfo`, `cpu_callback`, `enter_state` (boot or `XSM_PRIV` hypercalls) |
| `cpufreq.c` | `cpufreq_del_cpu` | 354-420 | D0 | D0 | `cpu_callback`, `enter_state` (`XSM_PRIV` hypercalls) |
| `cpufreq.c` | `print_PCT` | 422-428 | D0 | D0 | `set_px_pminfo` (`XSM_PRIV`, `cpufreq_verbose` only) |
| `cpufreq.c` | `print_PSS` | 430-445 | D0 | D0 | `set_px_pminfo` (`XSM_PRIV`, `cpufreq_verbose` only) |
| `cpufreq.c` | `print_PSD` | 447-453 | D0 | D0 | `set_px_pminfo` (`XSM_PRIV`, `cpufreq_verbose` only) |
| `cpufreq.c` | `print_PPC` | 455-458 | D0 | D0 | `set_px_pminfo` (`XSM_PRIV`, `cpufreq_verbose` only) |
| `cpufreq.c` | `set_px_pminfo` | 460-583 | D0 | D0 | `do_platform_op`/`compat_platform_op(XENPF_set_processor_pminfo)` gated by `xsm_platform_op(XSM_PRIV)` |
| `cpufreq.c` | `cpufreq_cmdline_common_para` | 585-591 | D0 | D0 | `cpufreq_add_cpu` using boot cmdline `usr_min_freq`/`usr_max_freq` |
| `cpufreq.c` | `cpufreq_handle_common_option` | 593-611 | D0 | D0 (boot only) | `__init`, `cpufreq_cmdline_parse` <- `setup_cpufreq_option` |
| `cpufreq.c` | `cpufreq_cmdline_parse` | 613-669 | D0 | D0 (boot only) | `__init`, `setup_cpufreq_option` |
| `cpufreq.c` | `cpu_callback` | 671-690 | D0 | D0 | `cpu_chain` notifier from boot SMP bringup or `XSM_PRIV` hotplug/S3/core-parking |
| `cpufreq.c` | `cpufreq_presmp_init` | 696-700 | D0 | D0 (boot only) | `__init`, `presmp_initcall` |
| `cpufreq.c` | `cpufreq_register_driver` | 703-716 | D0 | D0 (boot only) | `__init`, `presmp_initcall(cpufreq_driver_init)` |
| `utility.c` | `cpufreq_residency_update` | 44-61 | D0 | D0 | `do_get_pm_info` (`xsm_sysctl(XSM_PRIV)`) and `cpufreq_statistic_update` (driver/timer, no guest data) |
| `utility.c` | `cpufreq_statistic_update` | 63-87 | D0 | D0 | `acpi_cpufreq_target` / `powernow_cpufreq_target` (dom0/timer, no guest data) |
| `utility.c` | `cpufreq_statistic_init` | 89-146 | D0 | D0 | `cpufreq_add_cpu` (dom0/boot only) |
| `utility.c` | `cpufreq_statistic_exit` | 148-167 | D0 | D0 | `cpufreq_add_cpu` / `cpufreq_del_cpu` (dom0 only) |
| `utility.c` | `cpufreq_statistic_reset` | 169-198 | D0 | D0 | `do_get_pm_info(PMSTAT_reset_pxstat)` gated by `xsm_sysctl(XSM_PRIV)` |
| `utility.c` | `cpufreq_frequency_table_cpuinfo` | 205-244 | D0 | D0 | `acpi_cpufreq_cpu_init` / `powernow_cpufreq_cpu_init` <- `cpufreq_add_cpu` |
| `utility.c` | `cpufreq_frequency_table_verify` | 246-276 | D0 | D0 | `acpi_cpufreq_verify` / `powernow_cpufreq_verify` <- `__cpufreq_set_policy` |
| `utility.c` | `cpufreq_frequency_table_target` | 278-349 | D0 | D0 | `acpi_cpufreq_target` / `powernow_cpufreq_target` <- `__cpufreq_driver_target` |
| `utility.c` | `__cpufreq_driver_target` | 356-373 | D0 | D0 | cpufreq governors from `do_sysctl(XEN_SYSCTL_pm_op)`, `do_platform_op`, or `do_dbs_timer` |
| `utility.c` | `cpufreq_driver_getavg` | 375-388 | D0 | D0 | `do_pm_op` (`xsm_sysctl(XSM_PRIV)`) and `dbs_check_cpu` timer reading APERF/MPERF MSRs |
| `utility.c` | `cpufreq_update_turbo` | 390-420 | D0 | D0 | `do_pm_op` gated by `xsm_sysctl(XSM_PRIV)` |
| `utility.c` | `cpufreq_get_turbo_status` | 423-429 | D0 | D0 | `get_cpufreq_para` <- `do_pm_op` gated by `xsm_sysctl(XSM_PRIV)` |
| `utility.c` | `__cpufreq_set_policy` | 439-487 | D0 | D0 | `do_pm_op` (`xsm_sysctl(XSM_PRIV)`), `cpufreq_add_cpu`, `cpufreq_limit_change` (`xsm_platform_op(XSM_PRIV)`) |
