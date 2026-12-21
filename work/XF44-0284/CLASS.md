# Class Check for X44-0284 (r44)

**Class changes:** 0 (all 16 functions remain class `D0`).

Every caller of all 16 functions across both `xen/` and `tools/` in `r44` was traced under Qubes OS defaults (`CONFIG_XSM=n`, `CONFIG_PV=y`, `CONFIG_PV32=n`, `CONFIG_HVM=y`, `CONFIG_XEN_GUEST=n`):

- **Hypervisor `domctl` paths (`x86_cpuid_copy_from_buffer`, `x86_msr_copy_from_buffer`, `copy_leaf_to_buffer`, `x86_cpuid_copy_to_buffer`, `copy_msr_to_buffer`, `x86_msr_copy_to_buffer`, `zero_leaves`, `x86_cpu_policy_clear_out_of_range_leaves`, `x86_cpu_policies_are_compatible`, `x86_cpu_policy_recalc_synth`, `x86_cpuid_lookup_vendor`, `x86_cpu_policy_to_featureset`, `x86_cpu_featureset_to_policy`, `x86_cpu_policy_lookup_deep_deps`):**
  - Reached via `XEN_DOMCTL_get_cpu_policy` (`xen/arch/x86/domctl.c:1388-1408`), `XEN_DOMCTL_set_cpu_policy` (`domctl.c:1410-1428` -> `update_domain_cpu_policy` at `domctl.c:44-104`), and `XEN_DOMCTL_createdomain` (`xen/common/domctl.c:684` -> `arch_domain_create` -> `init_domain_cpu_policy` -> `recalculate_cpuid_policy`).
  - None of these sub-ops is in the pre-XSM dispatch switch of `do_domctl()` (`xen/common/domctl.c:520-548`). All reach `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550`.
  - Under `CONFIG_XSM=n`, `xsm_default_action(XSM_PRIV, current->domain, d)` (`xen/include/xsm/dummy.h:97-100`) permits only `is_control_domain(current->domain)` (dom0). Stub domains (`src->target == target`, `XSM_DM_PRIV`), HVM/PVH qubes, and PCI driver domains (`sys-net`, `sys-usb`) are rejected with `-EPERM`.
  - `switch_compat()` (`xen/arch/x86/pv/domain.c:293`) is not built (`CONFIG_PV32` is not set) and would also be `XSM_PRIV`/boot-only.

- **Hypervisor `sysctl` paths (`x86_cpuid_copy_to_buffer`, `copy_leaf_to_buffer`, `x86_msr_copy_to_buffer`, `copy_msr_to_buffer`, `x86_cpu_policy_to_featureset`):**
  - Reached via `XEN_SYSCTL_get_cpu_featureset` (`xen/arch/x86/sysctl.c:329`) and `XEN_SYSCTL_get_cpu_policy` (`sysctl.c:385,401`).
  - `do_sysctl()` enforces `xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:45`, which requires `is_control_domain(current->domain)` (dom0 only).

- **Hypervisor `platform_op` and boot paths (`x86_cpu_policy_fill_native`, `x86_cpu_policy_recalc_synth`, `x86_cpuid_lookup_vendor`, `x86_cpuid_vendor_to_str`, `x86_cpu_policy_to_featureset`, `x86_cpu_featureset_to_policy`, `x86_cpu_policy_lookup_deep_deps`):**
  - Boot-time `__init` callers (`__start_xen`, `early_cpu_init`, `setup_clear_cpu_cap`, `calculate_host_cpu_policy`, `init_guest_cpu_policies`, `init_dom0_cpuid_policy`, `smp_prepare_cpus`) run before any guest starts.
  - Runtime callers (`microcode_update` -> `calculate_raw_cpu_policy` -> `x86_cpu_policy_fill_native` via `XENPF_microcode_update`/`XENPF_microcode_update2`; CPU bringup/S3 resume `do_boot_cpu`/`recheck_cpu_features` -> `identify_cpu`/`print_cpu_info` via `XENPF_cpu_online`/`XENPF_enter_acpi_sleep`) are all gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254` (dom0 only).
  - `early_hypercall_setup()` (`xen/arch/x86/guest/xen/xen.c:59`) is not built (`CONFIG_XEN_GUEST` is not set).

- **Dom0 toolstack (`libxenguest`) compilation (`tools/libs/guest/Makefile.common:36-39`):**
  - `tools/libs/guest/xg_cpuid_x86.c` is called by `libxl__cpuid_legacy()` (`tools/libs/light/libxl_cpuid.c:518`, using trusted dom0 `libxl_domain_build_info` and Xen sysctl/domctl output), `tools/misc/xen-cpuid.c` (dom0 CLI), and `xg_sr_common_x86.c` (migration save/restore, unused in Qubes OS). No guest-controlled xenstore key, stubdom request, or guest buffer flows into these functions.

- **Guest trap / emulation / `dm_op` / `hvm_op` paths:**
  - Verified by full-tree grep across `xen/`: `guest_cpuid()`, `guest_rdmsr()`, `guest_wrmsr()`, `do_dm_op()`, and `do_hvm_op()` do not invoke any of the 16 functions in `xen/arch/x86/lib/cpu-policy/`.
