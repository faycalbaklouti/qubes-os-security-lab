# Class Check: X44-0265

Class changes: 0 (no functions moved to class G).

Chunk `X44-0265` (`xen/arch/x86/cpu-policy.c:1-1131`, 25 functions, tree `r44`) was classed `D0` by the setup lane. Every function was traced to all direct and transitive callers under Qubes OS defaults (`CONFIG_XSM` disabled so `xen/include/xsm/dummy.h` applies; `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32` off, `CONFIG_SHADOW_PAGING` off; PVH AppVMs, PV64 stub domains, PCI-passthrough driver domains).

## Reachability summary

- 17 functions are `__init` boot-only code (freed after boot), invoked only by boot command-line parsing (`custom_param` via `cmdline_parse`), early CPU identification (`identify_cpu(&boot_cpu_data)` / `setup_{clear,force}_cpu_cap`), `init_guest_cpu_policies`, or `create_dom0` -> `init_dom0_cpuid_policy`. They remain inside this `D0`-classed file with no escalation to `G`.
- 1 function (`build_assertions`, `built=no`) is an unreferenced `__init __maybe_unused` compile-time `BUILD_BUG_ON` container omitted from `xen-syms`.
- 7 functions are runtime-reachable only from dom0 (and during boot):
  - `calculate_raw_cpu_policy`: called by `__start_xen` (`xen/arch/x86/setup.c:2048`) and `ucode_update_hcall_cont` (`xen/arch/x86/cpu/microcode/core.c:611`) via `do_platform_op` (`XENPF_microcode_update` / `XENPF_microcode_update2`, `xen/arch/x86/platform_hypercall.c:343,357`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254` -> `xen/include/xsm/dummy.h:606` -> `is_control_domain`).
  - `init_domain_cpu_policy`: called by `arch_domain_create` (`xen/arch/x86/domain.c:881`) <- `domain_create` (`xen/common/domain.c:1034`, skipped for system domains at line 1003) via `create_dom0` (`setup.c:1076`) or `do_domctl(XEN_DOMCTL_createdomain)` (`xen/common/domctl.c:684`), gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550` -> `xen/include/xsm/dummy.h:151,172` -> `is_control_domain`).
  - `recalculate_cpuid_policy` and its four `static` helpers (`zero_leaves`, `sanitise_featureset`, `recalculate_xstate`, `recalculate_misc`): reached at runtime only via `init_domain_cpu_policy` or `update_domain_cpu_policy` (`xen/arch/x86/domctl.c:87` <- `arch_do_domctl(XEN_DOMCTL_set_cpu_policy)`, `domctl.c:1423`), gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`), `domctl_lock_acquire()` (`domctl.c:590`), `domain_pause(d)`, and `!d->creation_finished` (`arch/x86/domctl.c:1417-1420`). `switch_compat` (`xen/arch/x86/pv/domain.c:293`) is compiled out under `# CONFIG_PV32 is not set` (and even if enabled is gated by `xsm_domctl(XSM_PRIV)` or boot `dom0_build.c:455`).
- Indirect dom0 data-flow check: `XSM_PRIV` in `dummy.h:99-101` allows only `is_control_domain(src)` (stub domains have `XSM_DM_PRIV` via `src->target == target`, which does not pass `XSM_PRIV`; driver domains also fail `XSM_PRIV`). In the toolstack, `XEN_DOMCTL_set_cpu_policy` is invoked only from dom0 `libxl__cpuid_legacy` (`tools/libs/light/libxl_cpuid.c:518`) -> `xc_cpuid_apply_policy` using trusted dom0 domain configuration (`libxl_domain_build_info`), or `xg_sr_common_x86.c:167` on dom0 restore streams (`libxl-save-helper`, unused in Qubes). Neither guest xenstore keys, stubdom QEMU (`libxl_dm.c`, `stubdom/`), nor driver domains supply input to any function in this file.

## Per-function verification

| Function | Lines | Setup class | Verified class | Caller path and gate |
|---|---:|---|---|---|
| `parse_cpuid` | 56-117 | D0 | D0 / BOOT-only (no escalation) | `__init always_inline`; called only by `parse_xen_cpuid` (130) and `parse_dom0_cpuid` (148) <- `cmdline_parse` (`setup.c:1217`). |
| `_parse_xen_cpuid` | 119-126 | D0 | D0 / BOOT-only (no escalation) | `__init`; callback passed to `parse_cpuid` in `parse_xen_cpuid` (130). |
| `parse_xen_cpuid` | 128-131 | D0 | D0 / BOOT-only (no escalation) | `__init`; `custom_param("cpuid")` (132) <- `cmdline_parse` (`setup.c:1217`). |
| `_parse_dom0_cpuid` | 138-142 | D0 | D0 / BOOT-only (no escalation) | `__init`; callback passed to `parse_cpuid` in `parse_dom0_cpuid` (148). |
| `parse_dom0_cpuid` | 144-149 | D0 | D0 / BOOT-only (no escalation) | `__init`; `custom_param("dom0-cpuid")` (150) <- `cmdline_parse` (`setup.c:1217`). |
| `zero_leaves` | 153-157 | D0 | D0 (unchanged) | `static`; called only by `recalculate_misc` (304, 306, 321) and `recalculate_cpuid_policy` (1054) (boot or `xsm_domctl(XSM_PRIV)`). |
| `sanitise_featureset` | 159-192 | D0 | D0 (unchanged) | `static`; called only by `__init` guest policy builders and `recalculate_cpuid_policy` (1017) (boot or `xsm_domctl(XSM_PRIV)`). |
| `recalculate_xstate` | 194-254 | D0 | D0 (unchanged) | `static`; called only by `__init` host/guest policy builders and `recalculate_cpuid_policy` (1039) (boot or `xsm_domctl(XSM_PRIV)`). |
| `recalculate_misc` | 260-336 | D0 | D0 (unchanged) | `static`; called only by `__init` max-policy builders and `recalculate_cpuid_policy` (1040) (boot or `xsm_domctl(XSM_PRIV)`). |
| `calculate_raw_cpu_policy` | 338-360 | D0 | D0 (unchanged) | Called only by `__start_xen` (`setup.c:2048`) and `ucode_update_hcall_cont` (`microcode/core.c:611`) <- `do_platform_op` behind `xsm_platform_op(XSM_PRIV)` (`platform_hypercall.c:254`). |
| `calculate_host_cpu_policy` | 362-405 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `__init` `setup_{clear,force}_cpu_cap` (`common.c:70,84,102`) and `identify_cpu(&boot_cpu_data)` (`common.c:598` <- `setup.c:2050`). |
| `guest_common_max_leaves` | 413-418 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `calculate_{pv,hvm}_max_policy` <- `init_guest_cpu_policies` <- `__start_xen` (`setup.c:2181`). |
| `guest_common_default_leaves` | 421-426 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `calculate_{pv,hvm}_def_policy` <- `init_guest_cpu_policies` <- `__start_xen` (`setup.c:2181`). |
| `guest_common_max_feature_adjustments` | 428-520 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `calculate_{pv,hvm}_max_policy` <- `init_guest_cpu_policies` <- `__start_xen` (`setup.c:2181`). |
| `guest_common_default_feature_adjustments` | 522-614 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `calculate_{pv,hvm}_def_policy` <- `init_guest_cpu_policies` <- `__start_xen` (`setup.c:2181`). |
| `guest_common_feature_adjustments` | 616-638 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `calculate_{pv,hvm}_{max,def}_policy` <- `init_guest_cpu_policies` <- `__start_xen` (`setup.c:2181`). |
| `calculate_pv_max_policy` | 640-702 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `init_guest_cpu_policies` (916) <- `__start_xen` (`setup.c:2181`). |
| `calculate_pv_def_policy` | 704-740 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `init_guest_cpu_policies` (917) <- `__start_xen` (`setup.c:2181`). |
| `calculate_hvm_max_policy` | 742-861 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `init_guest_cpu_policies` (922) <- `__start_xen` (`setup.c:2181`). |
| `calculate_hvm_def_policy` | 863-910 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only by `init_guest_cpu_policies` (923) <- `__start_xen` (`setup.c:2181`). |
| `init_guest_cpu_policies` | 912-925 | D0 | D0 / BOOT-only (no escalation) | `__init`; called once at boot by `__start_xen` (`setup.c:2181`). |
| `init_domain_cpu_policy` | 927-948 | D0 | D0 (unchanged) | Called only by `arch_domain_create` (`domain.c:881`) <- `create_dom0` (`setup.c:1076`) or `do_domctl(XEN_DOMCTL_createdomain)` behind `xsm_domctl(XSM_PRIV)` (`common/domctl.c:550`). |
| `recalculate_cpuid_policy` | 950-1068 | D0 | D0 (unchanged) | Called only by `init_dom0_cpuid_policy` (boot), `init_domain_cpu_policy` (boot/`createdomain`), `update_domain_cpu_policy` (`XEN_DOMCTL_set_cpu_policy` behind `xsm_domctl(XSM_PRIV)`), and `switch_compat` (compiled out under `# CONFIG_PV32 is not set`). |
| `init_dom0_cpuid_policy` | 1074-1110 | D0 | D0 / BOOT-only (no escalation) | `__init`; called only at boot by `create_dom0` (`setup.c:1081`). |
| `build_assertions` | 1112-1131 | D0 | not-built (`built=no`) | `static __init __maybe_unused`; unreferenced compile-time `BUILD_BUG_ON` assertions omitted from `xen-syms`. |
