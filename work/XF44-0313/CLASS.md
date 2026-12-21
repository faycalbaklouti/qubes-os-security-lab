# Class Check - X44-0313

Class changes: `0` (no functions moved from `D0` to `G`).

All 4 functions in chunk `X44-0313` (`xen/include/acpi/cpufreq/cpufreq.h:1-429`, tree `r44`) were traced through every direct and indirect caller under Qubes OS defaults (`CONFIG_XSM` disabled so `xen/include/xsm/dummy.h` enforces `xsm_default_action()`, PVH AppVMs, PV64 stub domains, PCI-passthrough driver domains, `CONFIG_INTEL=y`, `CONFIG_HAS_CPUFREQ=y`). None of the 4 functions is reachable by an untrusted guest, stub domain, or driver domain, and no dom0 tool passes guest-controlled data into them.

## Reachability gates verified

1. **Sysctl hypercall (`do_sysctl`, dom0 only):**
   - `xen/common/sysctl.c:45` gates all sub-ops behind `xsm_sysctl(XSM_PRIV, op)`, which requires `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:84-87,177-182`; under FLASK, `XEN__PM_OP` at `xen/xsm/flask/hooks.c:912-916`).
   - This gates `XEN_SYSCTL_pm_op` -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`), `XEN_SYSCTL_get_pmstat` -> `do_get_pm_info()` (`xen/drivers/acpi/pmstat.c:223`), and `XEN_SYSCTL_smt_op` (`xen/arch/x86/sysctl.c:68,131`).
   - In `tools/`, `XEN_SYSCTL_pm_op` and `XEN_SYSCTL_get_pmstat` are invoked only through `tools/libs/ctrl/xc_pm.c`, whose sole caller is the dom0 administration CLI `tools/misc/xenpm.c` (no xenstore or guest input).

2. **Platform hypercall (`do_platform_op` / `compat_platform_op`, dom0 only):**
   - `xen/arch/x86/platform_hypercall.c:254` gates all sub-ops behind `xsm_platform_op(XSM_PRIV, op->cmd)`, which requires `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:84-87,606-610`; under FLASK, `XEN__PM_OP` at `xen/xsm/flask/hooks.c:1602-1604`).
   - This gates `XENPF_set_processor_pminfo` (`XEN_PM_PX` -> `set_px_pminfo()`, `XEN_PM_CPPC` -> `set_cppc_pminfo()`, `XEN_PM_PDC` -> `acpi_set_pdc_bits()`), `XENPF_enter_acpi_sleep` (`enter_state()` in `xen/arch/x86/acpi/power.c:202,304`), `XENPF_cpu_online`/`XENPF_cpu_offline` (`cpu_down_helper()`), and `XENPF_core_parking` (`core_parking_helper()`).
   - Dom0 uploads host ACPI firmware tables (`_PCT`, `_PSS`, `_PSD`, `_PPC`, `_CPC`, `_PDC`); no guest, stub domain, or xenstore node supplies this data.

3. **Boot and non-built paths:**
   - Boot-time SMT offlining (`xen/arch/x86/setup.c:2158`) runs in `__init` before guests exist.
   - `pv_shim_cpu_down()` (`xen/common/domain.c:2210`) is compiled out (`CONFIG_PV_SHIM` is not built in Qubes `r44`, confirmed absent in `meta/r44/build/dwarf-functions.tsv`) and only executes when Xen itself runs as a PV shim.
   - `hwp_active()` at `cpufreq.h:404` is in the `#else` branch of `#ifdef CONFIG_INTEL` and is not compiled in Qubes `r44` (`CONFIG_INTEL` defaults to `y` in `xen/arch/x86/Kconfig.cpu:13`, `arch/x86/acpi/cpufreq/hwp.o` is built in `meta/r44/build/objects.tsv:7`, and outline `hwp_active` is in `xen/arch/x86/acpi/cpufreq/hwp.c:114`). Even for the built `hwp_active()`, all callers are behind `xsm_sysctl(XSM_PRIV)` / `xsm_platform_op(XSM_PRIV)` or the hardware APIC thermal interrupt `intel_thermal_interrupt()` (`xen/arch/x86/cpu/mcheck/mce_intel.c:59,68`), with no guest input.

## Per-function class verification

| Function | Lines | Built | Setup class | Verified class | Reachability path and gate |
|---|---:|---|---|---|---|
| `__cpufreq_governor` | 286-289 | yes | D0 | D0 (unchanged) | Inlined into `__cpufreq_set_policy` (`utility.c:263,267,274,283`) and `cpufreq_del_cpu` (`cpufreq.c:486`); all callers are behind `xsm_sysctl(XSM_PRIV)`, `xsm_platform_op(XSM_PRIV)`, or `__init` boot SMT offlining. |
| `cpufreq_verify_within_limits` | 317-331 | yes | D0 | D0 (unchanged) | Inlined into `acpi_cpufreq_verify`, `amd_cppc_cpufreq_verify`, `powernow_cpufreq_verify`, and `cpufreq_frequency_table_verify`, reached only via `cpufreq_driver.verify` in `__cpufreq_set_policy` (`utility.c:246`) behind `xsm_sysctl(XSM_PRIV)` or `xsm_platform_op(XSM_PRIV)`. |
| `hwp_active` | 404-404 | no | D0 | D0 / not-built (unchanged) | `#else` stub compiled out because `CONFIG_INTEL=y` selects `xen/arch/x86/acpi/cpufreq/hwp.c:114`; all callers of `hwp_active()` are behind `XSM_PRIV` or hardware APIC thermal IRQ (`intel_thermal_interrupt`). |
| `cpufreq_is_governorless` | 423-427 | yes | D0 | D0 (unchanged) | Inlined into `get_cpufreq_para` (`pm-op.c:159`) and `set_cpufreq_para` (`pm-op.c:245`), reached exclusively via `do_pm_op` <- `do_sysctl(XEN_SYSCTL_pm_op)` behind `xsm_sysctl(XSM_PRIV)`. |
