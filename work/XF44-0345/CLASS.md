# Reachability Class Check - X44-0345

Setup class: `BOOT` (`xen/arch/x86/tsx.c:1-320`, tree `r44`, 2 functions, both `built=yes` under `CONFIG_INTEL=y` via `xen/arch/x86/Makefile:68` and `xen/arch/x86/Kconfig.cpu:13-15`).

No functions in chunk `X44-0345` were moved to another class. Both functions remain `BOOT` under Qubes OS defaults (`# CONFIG_XSM is not set` at `xen/.config:83`, dummy XSM policy in `xen/include/xsm/dummy.h`, AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough).

## Per-function verification

### 1. `parse_tsx` (`xen/arch/x86/tsx.c:28-38`) - remains `BOOT`
- `static int __init cf_check parse_tsx(const char *s)`, registered solely via `custom_param("tsx", parse_tsx)` at `xen/arch/x86/tsx.c:39`.
- `custom_param` places the `struct kernel_param` descriptor (`OPT_CUSTOM`) in `.init.setup` (`__setup_start..__setup_end`, `xen/include/xen/param.h:47-52`). It is not registered as a runtime or hypfs parameter (`custom_runtime_param` / `.data.paramhypfs`).
- Call path: `__start_xen()` (`xen/arch/x86/setup.c:1217`) -> `cmdline_parse(bi->cmdline)` (`xen/common/kernel.c:218`) -> `_cmdline_parse()` (`kernel.c:208`) -> `parse_params(cmdline, __setup_start, __setup_end)` (`kernel.c:70,174`).
- Runs once on the BSP during early boot on the trusted Xen bootloader command line (and optional built-in command line), before dom0 creation and before `init_done()` (`xen/arch/x86/setup.c:833-868`) zeroes, unmaps, and frees `__init_begin..__init_end`.
- No HVM/PVH qube, stub domain, driver domain, or post-boot dom0 hypercall can reach `parse_tsx` or control `s`.

### 2. `tsx_init` (`xen/arch/x86/tsx.c:41-310`) - remains `BOOT`
- `void tsx_init(void)` takes zero arguments and reads only boot-time `opt_tsx`, `boot_cpu_data`, `this_cpu(cpu_sig).rev`, and hardware MSRs (`MSR_MCU_OPT_CTRL`, `MSR_TSX_CTRL`, `MSR_TSX_FORCE_ABORT`).
- Direct callers across `r44`:
  1. `__start_xen()` (`xen/arch/x86/setup.c:2046`) - unconditional BSP early-boot call before AP startup (`setup.c:2150`) and `init_done()` (`setup.c:833`). Sets `static bool __read_mostly once = true` (`tsx.c:57`) so the one-time probe block (`tsx.c:53-227`) and its `__init` callees (`set_in_mcu_opt_ctrl`, `setup_clear_cpu_cap`, `setup_force_cpu_cap`) run strictly once during BSP boot.
  2. `init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:2382`) <- `__start_xen()` (`xen/arch/x86/setup.c:2088`) - BSP early boot only, if TAA heuristics override `opt_tsx == -1` to `0`.
  3. `start_secondary()` (`xen/arch/x86/smpboot.c:383`) <- `xen/arch/x86/boot/x86_64.S:98` (`tailcall start_secondary`) <- `__cpu_up()` <- `cpu_up()` (`xen/common/cpu.c:151`), reached from:
     - `__start_xen()` (`xen/arch/x86/setup.c:2150`) during boot AP bringup;
     - `enable_nonboot_cpus()` (`xen/common/cpu.c:235`) <- `enter_state()` (`xen/arch/x86/acpi/power.c:308`) <- `acpi_enter_sleep()` (`power.c:381`) <- `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:502`);
     - `cpu_up_helper()` (`xen/arch/x86/smp.c:421-428`) <- `do_platform_op(XENPF_cpu_online)` (`platform_hypercall.c:752`), `do_sysctl(XEN_SYSCTL_cpu_hotplug)` (`xen/common/sysctl.c:45`, `xen/arch/x86/sysctl.c:67,126`), or `pv_shim_cpu_up()` (`xen/arch/x86/pv/shim.c:866`, PV-shim guest mode only, inactive on bare-metal Qubes host Xen);
     - `core_parking_helper()` (`xen/common/core_parking.c:201`) <- `do_platform_op(XENPF_core_parking)` (`platform_hypercall.c:806`).
  4. `enter_state()` (`xen/arch/x86/acpi/power.c:268`) - BSP ACPI S3 resume path <- `enter_state_helper()` (`power.c:323`) <- `acpi_enter_sleep()` (`power.c:381`) <- `do_platform_op(XENPF_enter_acpi_sleep)` (`platform_hypercall.c:502`).
- Every post-boot caller is gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:254`; identical in `compat_platform_op` via `#include "../platform_hypercall.c"` in `xen/arch/x86/x86_64/platform_hypercall.c`) or `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`). Under Qubes defaults (`!CONFIG_XSM`), `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:81-106`) permits only `is_control_domain(current->domain)` (dom0). Neither HVM/PVH qubes, PV64 stub domains (`XSM_DM_PRIV`), nor PCI driver domains can pass `XSM_PRIV`.
- Guest reads and writes of `MSR_TSX_FORCE_ABORT`, `MSR_TSX_CTRL`, and `MSR_MCU_OPT_CTRL` unconditionally inject `#GP` in `guest_rdmsr()` (`xen/arch/x86/msr.c:136-138`) and `guest_wrmsr()` (`xen/arch/x86/msr.c:438-440`).
- Consistent with `scope.tsv` (`xen/arch/x86/smpboot.c`, `xen/arch/x86/cpu/intel.c`) and peer BOOT lanes (`XF44-0325`), CPU-init hardware MSR hooks re-invoked only on `XSM_PRIV`-gated dom0 S3 resume or CPU hotplug with zero guest/hypercall data remain `BOOT`.

## Class changes

None (0 functions moved).
