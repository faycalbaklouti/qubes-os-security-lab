# Class changes for X44-0324

Setup class: `BOOT` (`xen/arch/x86/cpu/intel.c:1-676`, `xen/arch/x86/cpu/intel_cacheinfo.c:1-265`).

1. `xen/arch/x86/cpu/intel.c:intel_ctxt_switch_masking` (207-247): `BOOT` -> `G`
   - Justification: On Intel CPUs without CPUID faulting where masking MSRs are probed (`intel_init_levelling`, `intel.c:309`), `ctxt_switch_masking` points to `intel_ctxt_switch_masking`. Under Qubes defaults, a PV64 stub domain can reach it with a guest-controlled bit via `MOV CR4` -> `#GP` -> `pv_emulate_privileged_op` -> `x86_emulate` -> `write_cr` case 4 (`xen/arch/x86/pv/emul-priv-op.c:843-846`, setting `curr->arch.pv.ctrlreg[4]` through `pv_fixup_guest_cr4`) -> `ctxt_switch_levelling(curr)` (`xen/arch/x86/cpu/common.c:152,195`) -> `alternative_vcall(ctxt_switch_masking, curr)` -> `intel_ctxt_switch_masking(curr)`. Lines 229-231 read `next->arch.pv.ctrlreg[4] & X86_CR4_OSXSAVE` to clear bit 27 of the value written to `msr_basic`. Also invoked on vCPU context switches (`xen/arch/x86/domain.c:2213`) and dom0 microcode updates (`xen/arch/x86/cpu/microcode/core.c:609,614`). Reviewed against checklist items a-l; verdict `clean`.

2. `xen/arch/x86/cpu/intel_cacheinfo.c:cpuid4_cache_lookup` (83-102): `BOOT` -> `D0`
   - Justification: Reached at runtime by dom0 via `do_sysctl` (`xen/common/sysctl.c:45`, gated by `xsm_sysctl(XSM_PRIV, op)`) -> `arch_do_sysctl` (`xen/arch/x86/sysctl.c:186-202`, `XEN_SYSCTL_psr_cmt_op` / `XEN_SYSCTL_PSR_CMT_get_l3_cache_size`) -> `l3_cache_get` (`xen/arch/x86/sysctl.c:45`) -> `cpuid4_cache_lookup(3, &info)`, in addition to boot/resume calls from `init_intel_cacheinfo`. Not reachable by guests, stub domains, or driver domains under Qubes defaults (`CONFIG_XSM` off); verdict `unreachable`.

The remaining 20 functions remain `BOOT` (BSP/AP bringup, early init, and dom0-only S3 resume or CPU hotplug paths with no guest-controlled input).
