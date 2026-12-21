No leads

## Summary

All 25 functions in `xen/arch/x86/cpu-policy.c` (lines 1-1139, tree `r43`) were checked for attacker reachability (D0/BOOT vs G class) and for clear memory-safety bugs. No lead met either reporting criterion.

1. **No attacker-reachable (G-class) path:**
   - 17 functions are marked `__init` (`.init.text`, freed after Xen boot) and execute only during `__start_xen()` (`cmdline_parse()`, `init_guest_cpu_policies()`, `create_dom0()`).
   - 1 function (`build_assertions`, lines 1120-1139) is `static __init __maybe_unused`, never called, contains only compile-time `BUILD_BUG_ON` assertions, and is not emitted in `xen-syms` (`built=no`).
   - The remaining 7 runtime functions (`zero_leaves`, `sanitise_featureset`, `recalculate_xstate`, `recalculate_misc`, `calculate_raw_cpu_policy`, `init_domain_cpu_policy`, `recalculate_cpuid_policy`) are reached at runtime only from:
     - `do_domctl()` (`XEN_DOMCTL_createdomain` via `domain_create()` -> `arch_domain_create()` -> `init_domain_cpu_policy()`, and `XEN_DOMCTL_set_cpu_policy` via `update_domain_cpu_policy()` -> `recalculate_cpuid_policy()`), both gated by `xsm_domctl(XSM_OTHER, d, op)` (`xen/common/domctl.c:571`) -> `xsm_default_action(XSM_PRIV, current->domain, d)` (`xen/include/xsm/dummy.h:169`), which requires `is_control_domain(current->domain)` (dom0 only; stub domains, driver domains, and HVM/PVH guests are rejected with `-EPERM`).
     - `do_platform_op()` (`XENPF_microcode_update` -> `microcode_update()` -> `microcode_update_helper()` -> `calculate_raw_cpu_policy()`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:229`, `xen/include/xsm/dummy.h:611`), requiring `is_control_domain(current->domain)` (dom0 only).
     - `switch_compat()` (`xen/arch/x86/pv/domain.c:284`) is compiled out because `CONFIG_PV32` is not set in Qubes `r43` (`xen/.config`), and even if enabled is behind `XEN_DOMCTL_set_address_size` (`XSM_PRIV`).
     - On the toolstack side, `libxl__cpuid_legacy()` (`tools/libs/light/libxl_cpuid.c:473`) -> `xc_cpuid_apply_policy()` (`tools/libs/guest/xg_cpuid_x86.c:577`) -> `XEN_DOMCTL_set_cpu_policy` builds domain CPU policies only from trusted dom0 domain configuration (`libxl_domain_build_info`) and Xen's `XEN_SYSCTL_get_cpu_policy`/`XEN_SYSCTL_get_cpu_featureset`. No xenstore value, device model request, or guest-filled buffer reaches `cpu-policy.c`.

2. **No clear memory-safety bugs (including dom0-only or boot-only code):**
   - `parse_cpuid()`, `_parse_xen_cpuid()`, `_parse_dom0_cpuid()`: token boundaries are constrained by `strchr(s, ',')` / `strchr(s, '\0')`; `"no-"` prefix skipping never advances past `ss`; binary search stays within `[0, ARRAY_SIZE(feature_names) - 1]`; `xen/tools/gen-cpuid.py:124-129` verifies at build time that every `feature_names[].bit < FSCAPINTS * 32`, bounding bit operations on `dom0_{enable,disable}_feat[FSCAPINTS]` and `boot_cpu_data.x86_capability[NCAPINTS]`.
   - `zero_leaves()`: lacks an internal `first <= last` check, but all four call sites in `cpu-policy.c` (`301`, `303`, `318`, `1062`) strictly satisfy `0 <= first <= last < ARRAY_SIZE`.
   - `sanitise_featureset()`: `disabled_features` is zero-initialized and padded via `ROUNDUP(FSCAPINTS, sizeof(unsigned long)/sizeof(uint32_t))` for `for_each_set_bit`; every bit set in `disabled_features` is in `deep_features[]`, guaranteeing a non-NULL `dfs` array of length `FSCAPINTS` from `x86_cpu_policy_lookup_deep_deps()`.
   - `recalculate_xstate()`: zeroes `p->xstate` first; `xstates` only sets known XCR0 bits (`< 63`); `BUILD_BUG_ON(ARRAY_SIZE(p->xstate.comp) < 63)` bounds `for_each_set_bit(i, &xstates, 63)`.
   - `recalculate_misc()` and `recalculate_cpuid_policy()`: all fixed leaf accesses (`basic.raw` `<= 0xc < 14`, `extd.raw` `<= 0x21 < 34`, `cache.raw` `< 6`) are in bounds; `maxphysaddr` is clamped to `[32|36, min(max, domain_max_paddr_bits(d))]` (preventing shift UB in `gfn_valid()` and `hvm.c`); `XEN_DOMCTL_set_cpu_policy` runs under `domctl_lock` and `domain_pause(d)` with `!d->creation_finished`.

3. **XSA history and upstream comparison:**
   - All five historical XSAs touching `xen/arch/x86/cpu-policy.c` (`XSA-435`, `XSA-452`, `XSA-456`, `XSA-471`, `XSA-525`) are present in `r43` (including `XSA-525` via Qubes patch `0505-x86-spec-ctrl-Extend-TSA-SQ-L1-mitigations-to-Zen5-C.patch`).
   - Comparison against `r44` and upstream `dev-qubes` (`/srv/qubes-lab/repos/xen` on `aws`) showed no unbackported security or memory-safety fixes in `xen/arch/x86/cpu-policy.c` (later commits are refactors, AMX/ERMS/nSVM feature additions, and clearing CR4-forwarded `OSXSAVE`/`OSPKE` in `raw_cpu_policy` which are already filtered from guest policies).
   - Note: `tracker/audit/tcb/novel-microarchitectural-flaws-qubes-xen.md` already documents Intel leaf `0x4` cache geometry passthrough; that is not a guest-reachable path into `cpu-policy.c` nor a memory-safety defect.
