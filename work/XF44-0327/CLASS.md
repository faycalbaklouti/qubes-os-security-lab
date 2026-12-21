# Reachability Class Check - X44-0327

No functions in chunk `X44-0327` were moved to another class. The single function in `xen/arch/x86/cpu/shanghai.c` remains class `BOOT` under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_PV_SHIM` unset, AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough).

## Per-file verification

### `xen/arch/x86/cpu/shanghai.c` (1 function - remains BOOT)
- `init_shanghai` (lines 6-16), plus `const struct cpu_dev __initconst_cf_clobber shanghai_cpu_dev` (lines 18-20).
- **Binding:** `init_shanghai` is `static` and referenced solely as `shanghai_cpu_dev.c_init` (`shanghai.c:19`). `shanghai_cpu_dev` is copied into `static struct cpu_dev __ro_after_init actual_cpu` (`xen/arch/x86/cpu/common.c:110`) only inside `void __init early_cpu_init(bool verbose)` (`common.c:335`) when hardware `cpuid(0)` identifies `X86_VENDOR_SHANGHAI`. `early_cpu_init()` is `__init`, called only during early BSP boot from `xen/arch/x86/setup.c:1246` and `xen/arch/x86/cpu/microcode/core.c:907` (early microcode load).
- **Direct invocation:** `actual_cpu.c_init` is called only once in the tree, at `xen/arch/x86/cpu/common.c:574-575` inside `identify_cpu(struct cpuinfo_x86 *c)`.
- **All callers of `identify_cpu()` on x86:**
  1. `xen/arch/x86/setup.c:2050`: `identify_cpu(&boot_cpu_data)` during `__start_xen()` (BSP boot).
  2. `xen/arch/x86/smpboot.c:110`: `smp_store_cpu_info(id)` <- `smp_callin()` (`smpboot.c:207`) <- `start_secondary()` (`smpboot.c:329`) <- `__cpu_up()` (`smpboot.c:1405`) <- `cpu_up()` (`xen/common/cpu.c:151`), reached from:
     - SMP boot bringup (`xen/arch/x86/setup.c:2150`);
     - S3 resume AP bringup (`enable_nonboot_cpus()` in `xen/common/cpu.c:235` <- `enter_state()` in `xen/arch/x86/acpi/power.c:307` <- `acpi_enter_sleep()` <- `XENPF_enter_acpi_sleep` in `xen/arch/x86/platform_hypercall.c:501`);
     - CPU online (`XENPF_cpu_online` in `platform_hypercall.c:734` -> `cpu_up_helper()` in `xen/arch/x86/smp.c:421`; `XEN_SYSCTL_cpu_hotplug` in `xen/arch/x86/sysctl.c:67,126` -> `smt_up_down_helper()` / `cpu_up_helper()`);
     - Core parking unpark (`XENPF_core_parking` in `platform_hypercall.c:795` -> `core_parking_helper()` in `xen/common/core_parking.c:201`).
     - Note: `VCPUOP_up` (`xen/common/domain.c:2173`) calls `pv_shim_cpu_up()` only when `pv_shim` is true; under Qubes defaults `CONFIG_PV_SHIM` is not set in `xen/.config`, so `pv_shim` is macro `0` (`xen/arch/x86/include/asm/pv/shim.h:18`) and `pv_shim_cpu_up()` is compiled out.
  3. `xen/arch/x86/cpuid.c:23`: `recheck_cpu_features(cpu)`, called only during ACPI S3 resume from `enter_state()` (`xen/arch/x86/acpi/power.c:270`) and `smp_store_cpu_info()` (`xen/arch/x86/smpboot.c:111`).
- **Privilege gates on post-boot paths:** Every post-boot hypercall path (`XENPF_enter_acpi_sleep`, `XENPF_cpu_online`, `XENPF_core_parking` via `do_platform_op`, and `XEN_SYSCTL_cpu_hotplug` via `do_sysctl`) checks `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`) before reaching `identify_cpu()`. With `CONFIG_XSM` unset (`xen/.config:83`), `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97-100`) permits only `is_control_domain(current->domain)` (dom0), blocking HVM/PVH guests, PV stub domains, and PCI driver domains with `-EPERM`.
- **Inputs:** On both boot and dom0-only runtime paths, `init_shanghai(c)` operates solely on Xen's own `struct cpuinfo_x86` (`&boot_cpu_data`, `&cpu_data[id]`, or stack-local `c`) populated directly from hardware `cpuid` instructions and `MSR_ARCH_CAPABILITIES`. No attacker-controlled or dom0-supplied data reaches `init_shanghai()`.

## Class changes

None (0 functions moved).
