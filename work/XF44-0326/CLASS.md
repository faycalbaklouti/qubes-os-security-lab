# Class Check for Chunk X44-0326 (`xen/arch/x86/cpu/mwait-idle.c:1491-2070`)

Chunk: `X44-0326` | tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` queue, patch `0625`) | setup class: `BOOT` | 13 functions (`built=yes` for all 13).

## Summary

- **Moved to `G`:** `0` functions. None of the 13 functions in `X44-0326` can be reached by an HVM or PVH qube, a PV64 stub domain, or a PCI-passthrough driver domain under Qubes OS defaults, either directly or through data dom0 passes on.
- **Moved `BOOT -> D0`:** `6` functions (`mwait_idle_state_table_from_acpi`, `mwait_idle_probe`, `mwait_idle_cpu_tweak`, `mwait_idle_cpu_init`, `mwait_idle_init`, `mwait_idle_resume`). Each is invoked post-boot from dom0-only hypercalls (`do_platform_op` / `compat_platform_op` or `do_sysctl`).
- **Remain `BOOT`:** `7` functions (`skx_idle_state_table_update`, `spr_idle_state_table_update`, `mwait_idle_state_table_update`, `get_cmdline_field`, `validate_cmdline_cstate`, `cmdline_table_adjust`, `mwait_pc10_supported`). All 7 are marked `__init` and intended for boot-only execution. Note that `cmdline_table_adjust` (and transitively `get_cmdline_field` and `validate_cmdline_cstate`) is erroneously reached post-boot from `mwait_idle_probe(true)` due to Qubes patch `0625` omitting a `!from_acpi` guard at `mwait-idle.c:1891`; that section-mismatch defect is tracked as `LEAD X44-0326-03` (`code-note`), and those three `__init` cmdline parsers are kept in `BOOT`.

## Access-Control and Data-Origin Verification

Under Qubes OS defaults (`# CONFIG_XSM is not set` in `r44/xen/.config`; `CONFIG_PV_SHIM` unset; dummy XSM policy in `xen/include/xsm/dummy.h`):

1. **`do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, `xen/arch/x86/x86_64/platform_hypercall.c:52`):** Enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254` before dispatching `XENPF_enter_acpi_sleep` (`:501`), `XENPF_set_processor_pminfo` (`:565`), `XENPF_cpu_online` (`:752`), or `XENPF_core_parking` (`:806`). Under the dummy policy (`xen/include/xsm/dummy.h:97-100, 606-610`), `XSM_PRIV` succeeds only when `is_control_domain(current->domain)` is true (dom0 only).
2. **`do_sysctl()` (`xen/common/sysctl.c:32`):** Enforces `xsm_sysctl(XSM_PRIV, op)` at `sysctl.c:45` before dispatching `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:67, 126`), permitting only dom0.
3. **Indirect / dom0-forwarded data:** `XENPF_set_processor_pminfo` (`XEN_PM_CX`) receives physical CPU ACPI `_CST` entries uploaded by dom0's `xen-acpi-processor` kernel driver (trusted firmware + trusted dom0). No guest-writable xenstore key, stubdomain request, or guest-filled buffer feeds into any function in this chunk.
4. **Idle loop separation:** The runtime idle callback `mwait_idle()` (`mwait-idle.c:1042-1140`) resides in chunk `X44-0325`, not in `X44-0326`. None of the 13 functions in `X44-0326` executes in the idle loop.

## Functions Moved to Another Class (`BOOT -> D0`, 6 functions)

1. **`xen/arch/x86/cpu/mwait-idle.c:mwait_idle_state_table_from_acpi` (`1776-1826`): `BOOT` -> `D0`**
   - Path: `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:254` `xsm_platform_op(XSM_PRIV)`, `:590` `XENPF_set_processor_pminfo` / `XEN_PM_CX`) -> `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1382`, when `cpu_id == 0 && pm_idle_save == NULL`) -> `mwait_idle_init(&cpu_nfb, true)` (`mwait-idle.c:2027`, gated by `opt_mwait_idle_acpi`) -> `mwait_idle_probe(true)` (`mwait-idle.c:1843`) -> `mwait_idle_state_table_from_acpi()`.
   - Never runs at boot (`from_acpi` is `false` in `cpuidle_presmp_init`); executes solely post-boot on dom0's `XENPF_set_processor_pminfo` hypercall.

2. **`xen/arch/x86/cpu/mwait-idle.c:mwait_idle_probe` (`1828-1894`): `BOOT` -> `D0`**
   - Path: called at boot from `cpuidle_presmp_init()` (`cpu_idle.c:1706`, `from_acpi=false`) and post-boot from dom0 via `do_platform_op(XENPF_set_processor_pminfo, XEN_PM_CX)` -> `set_cx_pminfo()` (`cpu_idle.c:1382`) -> `mwait_idle_init(&cpu_nfb, true)` (`mwait-idle.c:2027`) -> `mwait_idle_probe(true)`. Qubes patch `0625` explicitly removed `__init` from `mwait_idle_probe` for this runtime dom0 path.

3. **`xen/arch/x86/cpu/mwait-idle.c:mwait_idle_cpu_tweak` (`1896-1924`): `BOOT` -> `D0`**
   - Path 1 (dom0 S3 resume): `do_platform_op(XENPF_enter_acpi_sleep)` (`platform_hypercall.c:254, 502`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:381`) -> `enter_state()` (`power.c:303`) -> `mwait_idle_resume()` (`mwait-idle.c:2052`) -> `mwait_idle_cpu_tweak()`.
   - Path 2 (dom0 CPU hotplug / core parking / S3 AP resume / `set_cx_pminfo`): via `mwait_idle_cpu_init()` (`mwait-idle.c:2009`), all behind `xsm_platform_op(XSM_PRIV)` or `xsm_sysctl(XSM_PRIV)`.

4. **`xen/arch/x86/cpu/mwait-idle.c:mwait_idle_cpu_init` (`1926-2013`): `BOOT` -> `D0`**
   - Bound to `cpu_nfb.notifier_call` at `mwait-idle.c:2038` and registered via `register_cpu_notifier(&cpu_nfb)` at `cpu_idle.c:1709`.
   - Post-boot dom0 paths: (a) `set_cx_pminfo()` (`cpu_idle.c:1388-1389`, behind `xsm_platform_op(XSM_PRIV)`); (b) `enable_nonboot_cpus()` (`xen/common/cpu.c:235` <- `enter_state()` `power.c:308` <- `XENPF_enter_acpi_sleep`); (c) `cpu_up_helper()` / `core_parking_helper()` -> `cpu_up()` (`platform_hypercall.c:752, 806` and `xen/arch/x86/sysctl.c:67, 126`, behind `XSM_PRIV`). `CONFIG_PV_SHIM` (`pv/shim.c:866`) is disabled in Qubes `xen/.config`.

5. **`xen/arch/x86/cpu/mwait-idle.c:mwait_idle_init` (`2015-2045`): `BOOT` -> `D0`**
   - Path: called at boot from `cpuidle_presmp_init()` (`cpu_idle.c:1706`, `from_acpi=false`) and post-boot from dom0 via `do_platform_op(XENPF_set_processor_pminfo, XEN_PM_CX)` -> `set_cx_pminfo()` (`cpu_idle.c:1382`, `from_acpi=true`). Qubes patch `0625` explicitly removed `__init` from `mwait_idle_init`.

6. **`xen/arch/x86/cpu/mwait-idle.c:mwait_idle_resume` (`2047-2053`): `BOOT` -> `D0`**
   - Path: `do_platform_op()` / `compat_platform_op()` (`platform_hypercall.c:254` `xsm_platform_op(XSM_PRIV)`, `:502` `XENPF_enter_acpi_sleep`) -> `acpi_enter_sleep()` (`power.c:381`) -> `enter_state_helper()` (`power.c:323`) -> `enter_state()` (`power.c:303`) -> `mwait_idle_resume()`. Never runs at boot.

## Full Per-Function Class Verification Table

| Function | Lines | Original | Verified | Justification |
|---|---:|---|---|---|
| `skx_idle_state_table_update` | 1496-1520 | BOOT | BOOT | `__init`; called only via `mwait_idle_state_table_update` <- `mwait_idle_probe(false)` (`if (!from_acpi)`) <- `cpuidle_presmp_init`. |
| `spr_idle_state_table_update` | 1525-1541 | BOOT | BOOT | `__init`; called only via `mwait_idle_state_table_update` <- `mwait_idle_probe(false)` (`if (!from_acpi)`) <- `cpuidle_presmp_init`. |
| `mwait_idle_state_table_update` | 1548-1569 | BOOT | BOOT | `__init`; guarded by `if (!from_acpi)` at `mwait-idle.c:1888`, reached only from `cpuidle_presmp_init`. |
| `get_cmdline_field` | 1587-1603 | BOOT | BOOT | `__init` boot cmdline parser called only by `cmdline_table_adjust` (erroneously reached post-boot from `D0` `mwait_idle_probe(true)` via `LEAD X44-0326-03`). |
| `validate_cmdline_cstate` | 1612-1638 | BOOT | BOOT | `__init` boot cmdline validator called only by `cmdline_table_adjust` (erroneously reached post-boot via `LEAD X44-0326-03`). |
| `cmdline_table_adjust` | 1646-1774 | BOOT | BOOT | `__init` boot cmdline adjuster; erroneously called post-boot without `!from_acpi` guard at `mwait-idle.c:1891` (`LEAD X44-0326-03`, dom0 only). |
| `mwait_idle_state_table_from_acpi` | 1776-1826 | BOOT | **D0** | Called solely post-boot from dom0 `XENPF_set_processor_pminfo` -> `set_cx_pminfo` -> `mwait_idle_init(true)` -> `mwait_idle_probe(true)`. |
| `mwait_idle_probe` | 1828-1894 | BOOT | **D0** | Called at boot (`cpuidle_presmp_init`) and post-boot from dom0 `XENPF_set_processor_pminfo` -> `set_cx_pminfo` -> `mwait_idle_init(true)`. |
| `mwait_idle_cpu_tweak` | 1896-1924 | BOOT | **D0** | Called at boot and post-boot via `mwait_idle_resume` (`XENPF_enter_acpi_sleep`) and `mwait_idle_cpu_init` (dom0 hotplug / `set_cx_pminfo`). |
| `mwait_idle_cpu_init` | 1926-2013 | BOOT | **D0** | CPU notifier callback invoked at boot and post-boot via dom0 `set_cx_pminfo`, S3 resume (`XENPF_enter_acpi_sleep`), and CPU hotplug/core-parking (`XSM_PRIV`). |
| `mwait_idle_init` | 2015-2045 | BOOT | **D0** | Called at boot (`cpuidle_presmp_init`) and post-boot from dom0 `XENPF_set_processor_pminfo` -> `set_cx_pminfo` (`from_acpi=true`). |
| `mwait_idle_resume` | 2047-2053 | BOOT | **D0** | Called solely post-boot on S3 resume via dom0 `XENPF_enter_acpi_sleep` -> `enter_state()` (`power.c:303`). |
| `mwait_pc10_supported` | 2056-2070 | BOOT | BOOT | `__init`; called exclusively by `__init init_hpet()` (`xen/arch/x86/time.c:560`) during boot clocksource setup. |
