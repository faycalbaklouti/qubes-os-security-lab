# Class Check for Chunk X43-0091 (Redo XF43-0091-R)

Chunk: `X43-0091` (`r43`, `xen/drivers/acpi/pmstat.c:1-560`, 8 functions)
Assigned class: `D0`
Class changes: **0** (all 8 functions remain `D0`)

## Verification of every entry point

1. `do_get_pm_info` (`xen/drivers/acpi/pmstat.c:49-169`)
   - Only caller: `do_sysctl()` (`xen/common/sysctl.c:171`, `case XEN_SYSCTL_get_pmstat:`).
   - Access gate: `do_sysctl()` invokes `xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:44` before acquiring `sysctl_lock` or dispatching. Under Qubes OS defaults (`CONFIG_XSM` is not set in `trees/r43/xen/.config`), `xsm_sysctl()` (`xen/include/xsm/dummy.h:175-179`) calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`), which permits only `is_control_domain(current->domain)` (`d->is_privileged`, `xen/include/xen/sched.h:1114-1120`) and returns `-EPERM` for every HVM/PVH qube, PV64 stub domain, and PCI driver domain (`sys-net`, `sys-usb`).
   - Toolstack / indirect guest input check: in `tools/`, only `tools/libs/ctrl/xc_pm.c` -> `tools/misc/xenpm.c` (manual dom0 admin CLI) invokes `XEN_SYSCTL_get_pmstat`. A search across `/srv/qubes-lab/repos/qubes-*` found zero references to `XEN_SYSCTL_get_pmstat`, `xc_pm_get_*`, or `xenpm`. All kernel data read (`processor_pminfo`, `cpufreq_statistic_data`, `processor_powers`) comes from dom0 ACPI/platform_op setup and hypervisor hardware counters, not guest-controlled buffers or xenstore.
   - Verdict: stays `D0`.

2. `do_pm_op` (`xen/drivers/acpi/pmstat.c:428-529`) and its 5 `static` helpers:
   - `read_scaling_available_governors` (`:175-194`, called only by `get_cpufreq_para` at `:271`)
   - `get_cpufreq_para` (`:196-312`, called only by `do_pm_op` at `:484`)
   - `set_cpufreq_gov` (`:314-329`, called only by `do_pm_op` at `:490`)
   - `set_cpufreq_para` (`:331-413`, called only by `do_pm_op` at `:496`)
   - `set_cpufreq_cppc` (`:415-426`, called only by `do_pm_op` at `:501`)
   - Only caller of `do_pm_op`: `do_sysctl()` (`xen/common/sysctl.c:175`, `case XEN_SYSCTL_pm_op:`), behind the same `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain()` gate (`sysctl.c:44`).
   - Toolstack / indirect guest input check: in `tools/`, only `tools/libs/ctrl/xc_pm.c` -> `tools/misc/xenpm.c` invokes `XEN_SYSCTL_pm_op`; zero references in `/srv/qubes-lab/repos/qubes-*`.
   - Verdict: all 6 functions stay `D0`.

3. `acpi_set_pdc_bits` (`xen/drivers/acpi/pmstat.c:531-560`)
   - Only caller: `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:558`, `case XENPF_set_processor_pminfo: case XEN_PM_PDC:`), also compiled into `compat_platform_op()` via `#include "../platform_hypercall.c"` in `xen/arch/x86/x86_64/platform_hypercall.c:44`.
   - Access gate: `do_platform_op()` / `compat_platform_op()` invokes `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:229` before acquiring `xenpf_lock` or dispatching. Under Qubes OS defaults (`CONFIG_XSM` unset), `xsm_platform_op()` (`xen/include/xsm/dummy.h:611-615`) calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` -> `is_control_domain(current->domain)` (dom0 only).
   - Indirect guest input check: invoked only by dom0's Linux kernel ACPI processor driver using host firmware `_PDC` tables; no guest-controlled input reaches it.
   - Verdict: stays `D0`.

(Note: `xen/common/sysctl.c` and `xen/arch/x86/(x86_64/)platform_hypercall.c` themselves are classed `G` in `scope.tsv` because their entry points copy the top-level hypercall struct and check `interface_version` before calling `xsm_sysctl`/`xsm_platform_op`. All functions in `xen/drivers/acpi/pmstat.c` sit strictly behind those `XSM_PRIV` checks and therefore remain `D0`.)
