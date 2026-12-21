# Class Check for Chunk X43-0098

No functions moved to another class (0 class changes). All 16 functions across `xen/lib/x86/cpuid.c`, `xen/lib/x86/msr.c`, and `xen/lib/x86/policy.c` remain **D0** (dom0, toolstack, boot, or hardware only).

## Verification Summary

Checked every direct and transitive caller of all 16 functions across the full `r43` tree (`xen/` and `tools/`) using `xenidx.py callers` and full-tree `rg`, and verified XSM access checks under Qubes OS 4.3 defaults (`CONFIG_XSM` not set, `CONFIG_PV32` not set, `CONFIG_XEN_GUEST` not set):

1. **Hypervisor `domctl` paths (`xen/arch/x86/domctl.c`):**
   - `XEN_DOMCTL_get_cpu_policy` -> `x86_cpuid_copy_to_buffer`, `copy_leaf_to_buffer`, `x86_msr_copy_to_buffer`, `copy_msr_to_buffer`.
   - `XEN_DOMCTL_set_cpu_policy` -> `update_domain_cpu_policy` -> `x86_cpuid_copy_from_buffer`, `x86_msr_copy_from_buffer`, `x86_cpu_policy_clear_out_of_range_leaves`, `zero_leaves`, `x86_cpu_policies_are_compatible`, `x86_cpu_policy_recalc_synth`, and (via `recalculate_cpuid_policy`) `x86_cpuid_lookup_vendor`, `x86_cpu_policy_to_featureset`, `x86_cpu_featureset_to_policy`, `x86_cpu_policy_lookup_deep_deps`.
   - `XEN_DOMCTL_createdomain` -> `domain_create` -> `arch_domain_create` -> `init_domain_cpu_policy` -> `recalculate_cpuid_policy`.
   - None of these sub-ops bypass the main XSM check in `do_domctl()` (`xen/common/domctl.c:568`). With `CONFIG_XSM` disabled, `xsm_domctl()` (`xen/include/xsm/dummy.h:151-172`) falls through to `xsm_default_action(XSM_PRIV, current->domain, d)`, which requires `is_control_domain(current->domain)`. HVM/PVH qubes, PV stub domains (`XSM_DM_PRIV` only), xenstore domains (`XSM_XS_PRIV` only), and driver domains all fail with `-EPERM`.

2. **Hypervisor `sysctl` paths (`xen/arch/x86/sysctl.c`):**
   - `XEN_SYSCTL_get_cpu_featureset` -> `x86_cpu_policy_to_featureset`.
   - `XEN_SYSCTL_get_cpu_policy` -> `x86_cpuid_copy_to_buffer`, `copy_leaf_to_buffer`, `x86_msr_copy_to_buffer`, `copy_msr_to_buffer`.
   - Gated at `xen/common/sysctl.c:41` by `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain(current->domain)` (dom0 only).

3. **Hypervisor `platform_op` path (`xen/arch/x86/platform_hypercall.c`):**
   - `XENPF_microcode_update` -> `microcode_update` -> `calculate_raw_cpu_policy` -> `x86_cpu_policy_fill_native` -> `x86_cpu_policy_recalc_synth` -> `x86_cpuid_lookup_vendor`.
   - Gated at `xen/arch/x86/platform_hypercall.c:229` by `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain(current->domain)` (dom0 only).

4. **Boot, S3 resume, and CPU bringup/hotplug paths:**
   - `early_cpu_init()`, `init_guest_cpu_policies()`, `init_dom0_cpuid_policy()`, `setup_clear_cpu_cap()`, and `smp_prepare_cpus()` are `__init` (boot only).
   - `identify_cpu()` -> `generic_identify()` (`x86_cpuid_lookup_vendor`) and `print_cpu_info()` (`x86_cpuid_vendor_to_str`) run only on host CPU boot, S3 resume (`recheck_cpu_features`), or dom0-initiated CPU hotplug, reading native hardware CPUID.

5. **Disabled configurations:**
   - `switch_compat()` (`xen/arch/x86/pv/domain.c:284`) is guarded by `#ifdef CONFIG_PV32` (disabled in Qubes `xen/.config`, and dom0-only `XEN_DOMCTL_set_address_size` anyway).
   - `xen/arch/x86/guest/xen/xen.c:59` is guarded by `CONFIG_XEN_GUEST` (disabled in Qubes `xen/.config`).

6. **Userspace toolstack (`tools/libs/guest/xg_cpuid_x86.c`):**
   - Compiled into `libxenguest` and called by `tools/libs/light/libxl_cpuid.c` (`libxl__cpuid_legacy`, domain creation in dom0 from dom0-supplied configuration), `tools/misc/xen-cpuid.c` (dom0 CLI), `tools/libs/guest/xg_sr_common_x86.c` (save/restore, unused in Qubes), and unit tests/fuzzers. No guest-controlled xenstore values or stubdom/driver-domain inputs reach these functions under Qubes defaults.
