# Class check for X43-0087 (`xen/arch/x86/cpu-policy.c:1-1139`)

**Class changes: 0**

Chunk `X43-0087` (`xen/arch/x86/cpu-policy.c`, tree `r43`) remains classed **D0**. No function in this chunk moves to **G** (none is reachable by an HVM/PVH qube, PV stub domain, or driver domain, either directly or via guest-controlled data passed through dom0).

## Verified entry paths

- **Runtime `domctl` paths (D0, dom0 only):**
  - `XEN_DOMCTL_createdomain` (`xen/common/domctl.c:674`) -> `domain_create()` -> `arch_domain_create()` (`xen/arch/x86/domain.c:849`) -> `init_domain_cpu_policy()` -> `recalculate_cpuid_policy()` -> `sanitise_featureset()`, `recalculate_xstate()`, `recalculate_misc()`, `zero_leaves()`.
  - `XEN_DOMCTL_set_cpu_policy` (`xen/arch/x86/domctl.c:1326`) -> `update_domain_cpu_policy()` (`domctl.c:83`) -> `recalculate_cpuid_policy()` -> `sanitise_featureset()`, `recalculate_xstate()`, `recalculate_misc()`, `zero_leaves()`.
  - Both sub-ops pass through `xsm_domctl(XSM_OTHER, d, op)` (`xen/common/domctl.c:571`) -> default case in `xen/include/xsm/dummy.h:169` -> `xsm_default_action(XSM_PRIV, current->domain, d)` (`dummy.h:97-100`), which requires `is_control_domain(current->domain)` (dom0 only; stub domains with `XSM_DM_PRIV`, driver domains, and guests receive `-EPERM`).
  - `tools/libs/light/libxl_cpuid.c:libxl__cpuid_legacy()` -> `tools/libs/guest/xg_cpuid_x86.c:xc_cpuid_apply_policy()` -> `XEN_DOMCTL_set_cpu_policy` reads only trusted dom0 domain configuration (`libxl_domain_build_info`) and Xen sysctl policy/featureset queries. No xenstore data written by a guest, device model request, or guest buffer enters these functions.
  - `switch_compat()` (`xen/arch/x86/pv/domain.c:284`) also calls `recalculate_cpuid_policy()`, but `CONFIG_PV32` is disabled in Qubes `r43` (`xen/.config`), so it is compiled out (and even when enabled requires `XEN_DOMCTL_set_address_size` behind `XSM_PRIV`).
- **Runtime `platform_op` path (D0, dom0 only):**
  - `XENPF_microcode_update` (`xen/arch/x86/platform_hypercall.c:314`) -> `microcode_update()` -> `microcode_update_helper()` (`xen/arch/x86/cpu/microcode/core.c:695`) -> `calculate_raw_cpu_policy()`.
  - Gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:229`, `xen/include/xsm/dummy.h:611`), requiring `is_control_domain(current->domain)` (dom0 only).
- **Boot-only `__init` paths (17 functions, `.init.text` freed after boot):**
  - `parse_cpuid`, `_parse_xen_cpuid`, `parse_xen_cpuid`, `_parse_dom0_cpuid`, `parse_dom0_cpuid`: `custom_param("cpuid", ...)` and `custom_param("dom0-cpuid", ...)` called only from `cmdline_parse()` (`xen/common/kernel.c:207`) during `__start_xen()` (`xen/arch/x86/setup.c:1039`).
  - `calculate_host_policy`, `guest_common_max_leaves`, `guest_common_default_leaves`, `guest_common_max_feature_adjustments`, `guest_common_default_feature_adjustments`, `guest_common_feature_adjustments`, `calculate_pv_max_policy`, `calculate_pv_def_policy`, `calculate_hvm_max_policy`, `calculate_hvm_def_policy`, `init_guest_cpu_policies`: called only from `__start_xen()` (`xen/arch/x86/setup.c:2016`).
  - `init_dom0_cpuid_policy`: called only from `create_dom0()` (`xen/arch/x86/setup.c:927`).
- **Not built (1 function):**
  - `build_assertions` (lines 1120-1139): `static __init __maybe_unused`, compile-time `BUILD_BUG_ON` assertions only, never called or emitted in `xen-syms` (`built=no`).
