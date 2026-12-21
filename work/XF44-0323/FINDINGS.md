# Findings: X44-0323

No leads.

All 24 functions across `xen/arch/x86/cpu/common.c:1-923` (22 functions) and `xen/arch/x86/cpu/hygon.c:1-98` (2 functions) were reviewed in source order and swept across bug classes (a) through (l). Twenty-one functions run only during host boot, secondary CPU bringup, dom0 CPU hotplug, or dom0 S3 resume, with no guest-reachable entry points or untrusted inputs. Of the three functions that execute post-boot:

- `x86_match_cpu()` (`common.c:897-923`) runs at most once post-boot from `errata_c6_workaround()` in the idle loop over static read-only kernel errata tables and `boot_cpu_data`, with no guest input.
- `ctxt_switch_levelling()` (`common.c:152-196`) and `set_cpuid_faulting()` (`common.c:138-150`) are reached from `context_switch()`, HVM `guest_wrmsr()` on `MSR_INTEL_MISC_FEATURES_ENABLES`, and PV `write_cr()` on CR4. Untrusted PV domains (including PV64 stub domains) always have hardware CPUID faulting forced on; HVM/PVH guests control only their own 1-bit `misc_features_enables.cpuid_faulting` setting (validated in `xen/arch/x86/msr.c:524-528`), which is isolated per vCPU across context switches and safely synchronized across S3 resume via `freeze_domains()` and `recheck_cpu_features()`.

Neither file accesses guest memory, takes guest-controlled sizes or indices, manipulates reference counts, or contains guest-reachable `ASSERT`/`BUG`/`panic` paths. All historical XSA fixes touching these files (XSA-44, XSA-173, XSA-244, XSA-254, XSA-260, XSA-297, XSA-407) remain intact.

One minor cross-file emulation discrepancy was observed outside this chunk: on AMD hosts with `X86_FEATURE_CPUID_USER_DIS` (`cpu_has_cpuid_faulting == false`), `xen/arch/x86/msr.c:532` gates its `ctxt_switch_levelling(v)` call on `cpu_has_cpuid_faulting` only, so an HVM/PVH guest clearing `MSR_INTEL_MISC_FEATURES_ENABLES` does not update `MSR_K8_HWCR.CPUID_USER_DIS` until its next context switch. That affects only the writing guest itself and has no cross-domain or host security impact.
