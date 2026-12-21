# Class Check for Chunk X44-0271

Chunk `X44-0271` (`r44`, 23 functions across 4 files) was classed `D0` by the setup lane.

## Summary

- Functions moved to `G`: 0
- Functions moved from `D0` to `BOOT`: 2
- Functions kept in `D0`: 21

## Reachability Verification (Why 0 Functions Move to G)

Under Qubes OS defaults (`CONFIG_PV=y`, `CONFIG_HVM=y`, `# CONFIG_PV32 is not set`, `# CONFIG_XSM is not set`):

1. `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337`): exposed only in the PV hypercall table (`xen/include/hypercall-defs.c:294`, so HVM/PVH qubes cannot invoke it, though PV64 stub domains can reach the hypercall entry). Its first action is `xsm_do_mca(XSM_PRIV)` at `mce.c:1362`, before `copy_from_guest()` at `mce.c:1366`. Under the dummy XSM policy (`xen/include/xsm/dummy.h:613-617,98`), `XSM_PRIV` permits only `is_control_domain(current->domain)` (`d->is_privileged` in `xen/include/xen/sched.h:1164`), rejecting PV64 stub domains and driver domains with `-EPERM` before any argument is read. Neither dom0's toolstack (`tools/libs/ctrl/xc_misc.c`, `tools/misc/xen-mceinj.c`) nor Linux `drivers/xen/mcelog.c` forwards guest, xenstore, or device-model inputs to `do_mca()`.
2. Hardware `#MC`, `MACHINE_CHECK_SOFTIRQ`, CMCI, and non-fatal polling paths: `entry_MC` (IDT vector `0x12`) has `DPL0` (`xen/arch/x86/include/asm/gen-idt.h:57`), so PV guests cannot invoke it via software `INT $0x12`. FRED (`traps.c:2308,2619`), VMX (`vmx.c:4228,4239`), and SVM (`svm.c:2761`) dispatch `do_machine_check()` only on hardware machine-check exceptions. `mcheck_cmn_handler()`, `mce_softirq()`, `cmci_interrupt()`, `cmci_discover()`, `mce_amd_checkregs()`, and `mce_checkregs()` read host MCA MSRs (or dom0-injected `intpose_arr`) and internal hypervisor state with no guest-controlled input.
3. `xen/arch/x86/cpu/mcheck/x86_mca.h`: although `mce_intel.c` was re-classed `G` because of `vmce_intel_rdmsr()`/`vmce_intel_wrmsr()`, neither `vmce.c` nor `vmce_intel_*`/`vmce_amd_*` calls `mcabanks_clear()`, `mcabanks_set()`, or `mcabanks_test()`. Every caller of those three inline helpers is in host MCE/CMCI init, logout, bank clearing, or CPU hotplug teardown (`mce.c:301,364,549,633,667` and `mce_intel.c:501,514,528,530,546,627,632`).

## Class Changes (D0 -> BOOT)

### 1. `xen/arch/x86/cpu/mcheck/mctelem.c:mctelem_init` (lines 333-362)

- Previous class: `D0`
- New class: `BOOT`
- Justification path: `void __init mctelem_init(unsigned int datasz)` is placed in `.init.text` and freed after boot. Its sole caller is `mcheck_init(struct cpuinfo_x86 *c, bool bsp)` at `xen/arch/x86/cpu/mcheck/mce.c:796`, guarded by `if ( bsp )`, reached only once during BSP bringup via `identify_cpu(&boot_cpu_data)` -> `mcheck_init(c, true)` (`xen/arch/x86/cpu/common.c:643`). (The file `mctelem.c` stays `D0` overall because its remaining 17 functions run at runtime.)

### 2. `xen/arch/x86/cpu/mcheck/non-fatal.c:init_nonfatal_mce_checker` (lines 12-47)

- Previous class: `D0`
- New class: `BOOT`
- Justification path: `static int __init cf_check init_nonfatal_mce_checker(void)` is registered solely via `__initcall(init_nonfatal_mce_checker)` (`xen/arch/x86/cpu/mcheck/non-fatal.c:48`), invoked once at boot by `do_initcalls()`, and freed with `.init.text`. Because `init_nonfatal_mce_checker` is the only function in `non-fatal.c` (runtime polling callbacks live in `amd_nonfatal.c` and `intel-nonfatal.c`), both the function and the file are strictly `BOOT`.
