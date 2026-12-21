# Class check for chunk X44-0287 (`xen/arch/x86/psr.c:1-1479`, tree `r44`)

Class changes: **0** (all 39 functions remain **D0**).

## Verification of reachability against the Qubes threat model

Every entry point and indirect call target in `xen/arch/x86/psr.c:1-1479` was traced to its external callers across `xen/` and `tools/` under Qubes OS defaults (`# CONFIG_XSM is not set`, dummy XSM policy in `xen/include/xsm/dummy.h`, `opt_psr == 0` with no `psr=` Xen boot parameter):

1. **Domctl entry points (`psr_alloc_rmid`, `psr_free_rmid`, `psr_get_val`, `psr_set_val` and their helpers `psr_type_to_feat_type`, `cat_check_cbm`, `l3_cat_write_msr`, `l3_cdp_write_msr`, `l2_cat_write_msr`, `mba_write_msr`, `mba_sanitize_thrtl`, `get_socket_info`, `get_cos_num`, `gather_val_array`, `skip_prior_features`, `insert_val_into_array`, `compare_val`, `find_cos`, `fits_cos_max`, `pick_avail_cos`, `get_socket_cpu`, `do_write_psr_msrs`, `write_psr_msrs`)**:
   - Reached via `arch_do_domctl()` (`xen/arch/x86/domctl.c:1281,1312`, cases `XEN_DOMCTL_psr_cmt_op` and `XEN_DOMCTL_psr_alloc`).
   - `do_domctl()` enforces `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` before reaching `arch_do_domctl()`. Under `dummy.h:97-100,151-175`, `XSM_PRIV` checks `is_control_domain(current->domain)` (dom0 only); HVM/PVH qubes, PV stub domains (`XSM_DM_PRIV` only), and driver domains receive `-EPERM`.
   - Toolstack check: `xc_psr_*` and `libxl_psr_*` are invoked only by `tools/xl/xl_psr.c` (dom0 CLI) and Go bindings; neither `libxl` domain creation, `qubes-core-admin`, xenstore watches, nor stubdom QEMU pass guest-controlled data into PSR domctls.

2. **Sysctl entry points (`psr_get_info` and its helpers `cat_get_feat_info`, `l3_cdp_get_feat_info`, `mba_get_feat_info`)**:
   - Reached via `arch_do_sysctl()` (`xen/arch/x86/sysctl.c:218`, case `XEN_SYSCTL_psr_alloc`).
   - `do_sysctl()` enforces `xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:45` (`is_control_domain(current->domain)` only).

3. **Boot and CPU hotplug functions (`parse_psr_param`, `parse_psr_bool`, `init_psr_cmt`, `cat_init_feature`, `mba_init_feature`, `get_max_cos_max`, `psr_assoc_init`, `free_socket_resources`, `psr_alloc_feat_enabled`)**:
   - Invoked only from Xen boot command-line parsing (`custom_param("psr", parse_psr_param)`), `presmp_initcall(psr_presmp_init)`, dom0 domain creation (`psr_domain_init`), or CPU hotplug callbacks (`cpu_callback` via `XEN_SYSCTL_cpu_hotplug` gated by `xsm_sysctl(XSM_PRIV)` or S3 suspend `disable_nonboot_cpus`/`enable_nonboot_cpus`).

4. **Context-switch path (`psr_ctxt_switch_to`, `psr_assoc_rmid`, `psr_assoc_cos`)**:
   - `psr_ctxt_switch_to(nd)` is invoked on every vCPU context switch from `__context_switch()` (`xen/arch/x86/domain.c:2140`), including switches to guest domains.
   - However, under Qubes defaults (`opt_psr == 0`), `psr_cmt_enabled()` is `false` and `this_cpu(psr_assoc).cos_mask` is `0`, so `psr_ctxt_switch_to()` performs no MSR writes and never calls `psr_assoc_rmid()` or `psr_assoc_cos()`.
   - Even when `psr=` is enabled on the Xen command line, every input it reads (`psr_cmt`, `rmid_mask`, `d->arch.psr_rmid`, `socket_info`, `info->dom_set`, `d->arch.psr_cos_ids[socket]`, `psra->cos_mask`, `psra->val`) is exclusively Xen- or dom0-controlled; no guest-controlled value enters this path. Consistent with `/srv/lanes/xenwave/CHANGES.md`, these functions remain D0.

5. **Guest CPUID and MSR exposure**:
   - Neither `X86_FEATURE_PQM` nor `X86_FEATURE_PQE` is exposed to guests (`xen/include/public/arch-x86/cpufeatureset.h:200,203`), and none of the PSR MSRs (`0xc81`, `0xc8d`-`0xc8f`, `0xc90`-`0xdcf`) are emulated in guest MSR handlers.
