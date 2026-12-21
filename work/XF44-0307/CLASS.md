# Class Verification for Chunk X44-0307

Chunk: `X44-0307` | tree `r44` | assigned class: `D0` | 33 functions (24 in `xen/drivers/cpufreq/cpufreq.c`, 9 in `xen/drivers/cpufreq/cpufreq_misc_governors.c`).

## Class Changes

**0 functions moved to another class (0 moved to G).**

Every function in chunk `X44-0307` is confirmed unreachable from an untrusted HVM/PVH qube, PV stub domain, or PCI-passthrough driver domain under Qubes OS defaults:

- **Boot-only (`__init`):** 12 functions are marked `__init` (command-line `custom_param("cpufreq", ...)` helpers, `presmp_initcall`, `__initcall` governor registrations, and `cpufreq_register_driver`). Their code is executed once during hypervisor boot before any guest runs and freed with `.init`.
- **Runtime D0-only:** All 21 runtime functions are reachable strictly through one of three privileged/host paths:
  1. `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, `XENPF_set_processor_pminfo`, `XENPF_enter_acpi_sleep`, `XENPF_cpu_online`, `XENPF_cpu_offline`, `XENPF_core_parking`), gated before command dispatch by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:253`).
  2. `do_sysctl()` (`xen/common/sysctl.c:32`, `XEN_SYSCTL_pm_op` -> `do_pm_op()`, and `XEN_SYSCTL_cpu_hotplug`), gated before command dispatch by `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:47`).
  3. Boot/S3/hotplug CPU notifier paths (`cpu_up()` / `cpu_down()` from `xen/arch/x86/setup.c`, `enter_state()` in `xen/arch/x86/acpi/power.c`, or the privileged hypercalls above).
- **XSM / Qubes default policy check:** In `r44/xen/.config`, `# CONFIG_XSM is not set`, so `xen/include/xsm/dummy.h` enforces `XSM_PRIV` via `xsm_default_action(XSM_PRIV, current->domain, NULL)` -> `is_control_domain(src)` -> `evaluate_nospec(d->is_privileged)` (`xen/include/xen/sched.h:1169`). Only dom0 (and `idle_domain`) receives `CDF_privileged` (`xen/arch/x86/setup.c:1077`, `xen/common/domain.c:911`). Neither HVM/PVH qubes, PV stub domains, nor driver domains have `CDF_privileged`.
- **Indirect / dom0-forwarded data check:** `XENPF_set_processor_pminfo` receives host ACPI firmware `_PCT`/`_PSS`/`_PSD`/`_PPC`/`_PDC`/`_CPC` data from dom0's `xen-acpi-processor` kernel driver (trusted firmware + trusted dom0). `XEN_SYSCTL_pm_op` cpufreq operations (`xc_set_cpufreq_gov`, `xc_set_cpufreq_para`, `xc_get_cpufreq_para`) are invoked in `tools/` only by dom0's `tools/misc/xenpm.c`; no guest-writable xenstore key, stubdomain RPC, or device-model interface feeds data into them.

## Per-Function Class Check Table

| File | Function | Lines | Original Class | Verified Class | Justification |
|---|---|---:|---|---|---|
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_opts_contain` | 74-85 | D0 | D0 (boot `__init`) | Static `__init` helper called only by `handle_cpufreq_cmdline` during Xen cmdline parsing. |
| `xen/drivers/cpufreq/cpufreq.c` | `handle_cpufreq_cmdline` | 87-114 | D0 | D0 (boot `__init`) | Static `__init` helper called only by `setup_cpufreq_option` during Xen cmdline parsing. |
| `xen/drivers/cpufreq/cpufreq.c` | `setup_cpufreq_option` | 116-184 | D0 | D0 (boot `__init`) | `custom_param("cpufreq", ...)` boot cmdline handler. |
| `xen/drivers/cpufreq/cpufreq.c` | `__find_governor` | 189-201 | D0 | D0 | Called at boot by `cpufreq_register_governor` and at runtime only by `set_cpufreq_gov` (`pm-op.c:217`) behind `xsm_sysctl(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_register_governor` | 203-213 | D0 | D0 (boot `__init`) | `__init` called only by `__initcall` governor initializers. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_limit_change` | 215-236 | D0 | D0 | Called only by `set_px_pminfo` (`cpufreq.c:666`) behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `get_psd_info` | 238-261 | D0 | D0 | Static helper called only by `cpufreq_add_cpu` and `cpufreq_del_cpu`. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_add_cpu` | 263-438 | D0 | D0 | Called only via `cpufreq_cpu_init` (`XENPF_set_processor_pminfo`), `enter_state` (`XENPF_enter_acpi_sleep`), and `cpu_callback` (boot/S3/hotplug), all behind `XSM_PRIV` or boot. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_del_cpu` | 440-510 | D0 | D0 | Called only via `enter_state` (`XENPF_enter_acpi_sleep`) and `cpu_callback` (`cpu_down`), all behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/cpufreq.c` | `print_PCT` | 512-518 | D0 | D0 | Static verbose helper called only by `set_px_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `print_PSS` | 520-535 | D0 | D0 | Static verbose helper called only by `set_px_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `print_PSD` | 537-543 | D0 | D0 | Static verbose helper called only by `set_px_pminfo`/`set_cppc_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `print_PPC` | 545-548 | D0 | D0 | Static verbose helper called only by `set_px_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `check_psd_pminfo` | 550-559 | D0 | D0 | Static helper called only by `set_px_pminfo`/`set_cppc_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `set_px_pminfo` | 561-681 | D0 | D0 | Called only by `do_platform_op`/`compat_set_px_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `acpi_set_pdc_bits` | 683-712 | D0 | D0 | Called only by `do_platform_op`/`compat_platform_op` (`XEN_PM_PDC`) behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `print_CPPC` | 714-722 | D0 | D0 | Static verbose helper called only by `set_cppc_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `set_cppc_pminfo` | 724-836 | D0 | D0 | Called only by `do_platform_op`/`compat_set_cppc_pminfo` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_cmdline_common_para` | 838-844 | D0 | D0 | Static helper called only by `cpufreq_add_cpu`. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_handle_common_option` | 846-864 | D0 | D0 (boot `__init`) | Static `__init` helper called only by `cpufreq_cmdline_parse`. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_cmdline_parse` | 866-922 | D0 | D0 (boot `__init`) | Static `__init` helper called only by `setup_cpufreq_option`. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpu_callback` | 924-943 | D0 | D0 | CPU hotplug notifier called only via `cpu_up`/`cpu_down` (boot, S3, dom0 hotplug/core_parking behind `XSM_PRIV`). |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_presmp_init` | 949-953 | D0 | D0 (boot `__init`) | `presmp_initcall` registering `cpu_nfb`. |
| `xen/drivers/cpufreq/cpufreq.c` | `cpufreq_register_driver` | 956-969 | D0 | D0 (boot `__init`) | `__init` called only from `cpufreq_driver_init` (`presmp_initcall`). |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_governor_userspace` | 29-65 | D0 | D0 | Governor callback via `__cpufreq_governor` from `cpufreq_add_cpu`/`cpufreq_del_cpu`/`cpufreq_limit_change`/`pm-op.c`, all behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `write_userspace_scaling_setspeed` | 68-83 | D0 | D0 | Called only by `set_cpufreq_para` (`pm-op.c:278`) behind `xsm_sysctl(XSM_PRIV)`. |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_userspace_handle_option` | 87-94 | D0 | D0 (boot `__init`) | Static `__init` callback invoked only by `cpufreq_cmdline_parse`. |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_userspace_cpu_callback` | 96-109 | D0 | D0 | `CPU_UP_PREPARE` notifier invoked only by `cpu_up` (boot, S3 resume, dom0 hotplug behind `XSM_PRIV`). |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_gov_userspace_init` | 121-132 | D0 | D0 (boot `__init`) | `__initcall` registering userspace governor and notifier. |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_governor_performance` | 139-161 | D0 | D0 | Governor callback via `__cpufreq_governor`, all callers behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_gov_performance_init` | 168-174 | D0 | D0 (boot `__init`) | `__initcall` registering performance governor. |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_governor_powersave` | 181-203 | D0 | D0 | Governor callback via `__cpufreq_governor`, all callers behind `XSM_PRIV`. |
| `xen/drivers/cpufreq/cpufreq_misc_governors.c` | `cpufreq_gov_powersave_init` | 210-216 | D0 | D0 (boot `__init`) | `__initcall` registering powersave governor. |
