# Findings - Chunk X44-0327

No leads.

## Review Basis

Chunk `X44-0327` covers `xen/arch/x86/cpu/shanghai.c:1-20` in tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; identical in `r43` and newest upstream `/srv/qubes-lab/repos/xen`, with no Qubes patches and no entries in `xsa-history.tsv`). It defines one function, `init_shanghai()` (lines 6-16), and one init-only descriptor, `const struct cpu_dev __initconst_cf_clobber shanghai_cpu_dev` (lines 18-20).

1. **No attacker reachability under Qubes defaults:** `init_shanghai()` is `static`, assigned only to `shanghai_cpu_dev.c_init` (`shanghai.c:19`), copied into `static struct cpu_dev __ro_after_init actual_cpu` only in `__init early_cpu_init()` (`xen/arch/x86/cpu/common.c:335`), and invoked only via `alternative_vcall(actual_cpu.c_init, c)` in `identify_cpu()` (`common.c:575`). All callers of `identify_cpu()` are BSP/AP boot (`setup.c:2050,2150`) or dom0-only runtime paths (`XENPF_enter_acpi_sleep`, `XENPF_cpu_online`, `XENPF_core_parking`, `XEN_SYSCTL_cpu_hotplug`) gated by `xsm_platform_op(XSM_PRIV, ...)` (`platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV, ...)` (`common/sysctl.c:45`). Under Qubes defaults (`CONFIG_XSM` unset, `xen/include/xsm/dummy.h:97-100`), `XSM_PRIV` allows only `is_control_domain(current->domain)` (dom0). `pv_shim_cpu_up()` (`xen/common/domain.c:2173`) is compiled out because `CONFIG_PV_SHIM` is not set (`xen/arch/x86/include/asm/pv/shim.h:18`). No guest, stub domain, or driver domain controls execution of `init_shanghai()` or any input field of `c`.

2. **No memory-safety or lifetime defect (even for dom0/boot):**
   - `c` is non-NULL at every `identify_cpu()` call site (`&boot_cpu_data`, `&cpu_data[id]`, or stack-local `&c` in `recheck_cpu_features()`) and was already zeroed and populated from hardware CPUID/MSR reads in `identify_cpu()`.
   - `cpu_has(c, X86_FEATURE_ITSC)` (`shanghai.c:8`) reads word 7 (`FEATURESET_e7d`, bit 8) of `c->x86_capability[NCAPINTS]`, which is zeroed by `reset_cpuinfo(c, false)` (`common.c:445`) before optional CPUID `0x80000007` population (`common.c:525`).
   - `__set_bit()` (`shanghai.c:10-12`) sets three compile-time synthetic capability bits (`X86_FEATURE_CONSTANT_TSC` = `X86_SYNTH(0)`, `X86_FEATURE_NONSTOP_TSC` = `X86_SYNTH(1)`, `X86_FEATURE_TSC_RELIABLE` = `X86_SYNTH(4)`), all strictly within `c->x86_capability[NCAPINTS]` (`NCAPINTS = FSCAPINTS + X86_NR_SYNTH + X86_NR_BUG`) on a non-shared `cpuinfo_x86` instance.
   - `init_intel_cacheinfo(c)` (`shanghai.c:15`, defined in `xen/arch/x86/cpu/intel_cacheinfo.c:119`) is non-`__init`, checks `c->cpuid_level > 3` before querying deterministic cache parameters via `cpuid(4)`, and explicitly skips the legacy `cpuid(2)` descriptor loop for `X86_VENDOR_SHANGHAI` (`intel_cacheinfo.c:172`).
   - `shanghai_cpu_dev` is `__initconst_cf_clobber` and copied by value into `__ro_after_init actual_cpu` during `__init early_cpu_init()`; `init_shanghai()` itself is NOT marked `__init`, so runtime calls during dom0 S3 resume or CPU hotplug do not jump into freed `.init.text`.
