# Class Verification for Chunk X43-0091 (`xen/drivers/acpi/pmstat.c:1-560`, tree `r43`)

## Class Changes

**None (0 class changes).** Every function in chunk `X43-0091` remains class `D0` (dom0 only).

## Reachability Verification Summary

Under Qubes OS 4.3 defaults (`r43` `xen/.config` has `CONFIG_XSM` unset, `CONFIG_ACPI=y`, `CONFIG_HAS_CPUFREQ=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32` unset), `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97-100`) permits only domains with `is_control_domain(src)` (`d->is_privileged`, set via `CDF_privileged` at `xen/common/domain.c:623` solely for dom0). All HVM/PVH qubes, PV64 stub domains, and PCI-passthrough driver domains receive `-EPERM` before reaching any function in `xen/drivers/acpi/pmstat.c`.

1. **Sysctl entry points (7 functions):**
   - `do_sysctl()` (`xen/common/sysctl.c:32`) enforces `xsm_sysctl(XSM_PRIV, op)` at line 45 before dispatching `XEN_SYSCTL_get_pmstat` -> `do_get_pm_info()` (line 171) and `XEN_SYSCTL_pm_op` -> `do_pm_op()` (line 175).
   - Toolstack callers checked across `r43/tools/` and Qubes repositories: `XEN_SYSCTL_get_pmstat` and `XEN_SYSCTL_pm_op` are wrapped exclusively in `tools/libs/ctrl/xc_pm.c` and invoked exclusively by the dom0 admin CLI `tools/misc/xenpm.c`. No dom0 service (`libxl`, `xl`, `xenstored`, `qemu`, or Qubes admin daemons) forwards guest, xenstore, or device-model data into these sysctls.
2. **Platform-op entry point (1 function):**
   - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:217`) and `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c`, includes `../platform_hypercall.c`) enforce `xsm_platform_op(XSM_PRIV, op->cmd)` at line 229 before dispatching `XENPF_set_processor_pminfo` -> `XEN_PM_PDC` -> `acpi_set_pdc_bits()` (line 558).
   - Invoked only by the dom0 Linux kernel ACPI processor driver for host firmware `_PDC` capability negotiation, with no guest-controlled data.

**Scope note refinement (no class change):** `scope.tsv` describes `xen/drivers/acpi/pmstat.c` as driven by `dom0 platform_op`. Strictly, 7 of the 8 functions are driven by dom0 `do_sysctl` (`XEN_SYSCTL_get_pmstat`, `XEN_SYSCTL_pm_op`) and 1 (`acpi_set_pdc_bits`) is driven by dom0 `do_platform_op` / `compat_platform_op` (`XENPF_set_processor_pminfo` `XEN_PM_PDC`). Both entry points enforce `XSM_PRIV` (dom0 only).

## Per-Function Class Table

| File | Function | Lines | Setup Class | Verified Class | Justification |
|---|---|---:|---|---|---|
| `xen/drivers/acpi/pmstat.c` | `do_get_pm_info` | 49-169 | D0 | D0 | Called only from `do_sysctl` (`xen/common/sysctl.c:171`, `XEN_SYSCTL_get_pmstat`) after `xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`; dom0 `xenpm` only. |
| `xen/drivers/acpi/pmstat.c` | `read_scaling_available_governors` | 175-194 | D0 | D0 | `static`; called only by `get_cpufreq_para` (`pmstat.c:271`) <- `do_pm_op` <- `do_sysctl` (`XSM_PRIV`). |
| `xen/drivers/acpi/pmstat.c` | `get_cpufreq_para` | 196-312 | D0 | D0 | `static`; called only by `do_pm_op` (`pmstat.c:484`, `GET_CPUFREQ_PARA`) <- `do_sysctl` (`XSM_PRIV`); dom0 `xenpm` only. |
| `xen/drivers/acpi/pmstat.c` | `set_cpufreq_gov` | 314-329 | D0 | D0 | `static`; called only by `do_pm_op` (`pmstat.c:490`, `SET_CPUFREQ_GOV`) <- `do_sysctl` (`XSM_PRIV`); dom0 `xenpm` only. |
| `xen/drivers/acpi/pmstat.c` | `set_cpufreq_para` | 331-413 | D0 | D0 | `static`; called only by `do_pm_op` (`pmstat.c:496`, `SET_CPUFREQ_PARA`) <- `do_sysctl` (`XSM_PRIV`); dom0 `xenpm` only. |
| `xen/drivers/acpi/pmstat.c` | `set_cpufreq_cppc` | 415-426 | D0 | D0 | `static`; called only by `do_pm_op` (`pmstat.c:501`, `SET_CPUFREQ_CPPC`) <- `do_sysctl` (`XSM_PRIV`); dom0 `xenpm` only. |
| `xen/drivers/acpi/pmstat.c` | `do_pm_op` | 428-529 | D0 | D0 | Called only from `do_sysctl` (`xen/common/sysctl.c:175`, `XEN_SYSCTL_pm_op`) after `xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`; dom0 `xenpm` only. |
| `xen/drivers/acpi/pmstat.c` | `acpi_set_pdc_bits` | 531-560 | D0 | D0 | Called only from `do_platform_op` / `compat_platform_op` (`xen/arch/x86/platform_hypercall.c:558`, `XENPF_set_processor_pminfo` `XEN_PM_PDC`) after `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:229`; dom0 kernel ACPI only. |
