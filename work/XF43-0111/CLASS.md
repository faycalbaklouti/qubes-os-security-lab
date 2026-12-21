# Class check for chunk X43-0111

Chunk: `X43-0111` (`xen/arch/x86/spec_ctrl.c:1-1473`, tree `r43`, 15 functions)
Assigned class: `BOOT`
Class changes: 0 (all 15 functions remain `BOOT`)

No function in this chunk was moved to another class.

## Verification summary

- All 15 functions in `xen/arch/x86/spec_ctrl.c:1-1473` are `static __init` (built into `.init.text`, which `init_done()` at `xen/arch/x86/setup.c:734-771` zeroes, unmaps, and frees before dom0 or any guest runs).
- `parse_spec_ctrl`, `parse_xpti`, and `parse_pv_l1tf` are registered exclusively with `custom_param()` in `.init.setup` (`__setup_start`..`__setup_end`), invoked only once at boot by `parse_params()` <- `_cmdline_parse()` <- `cmdline_parse()` (`xen/common/kernel.c:205-229`) <- `__start_xen()` (`xen/arch/x86/setup.c:1039`). None is registered as a runtime/hypfs parameter.
- `check_smt_enabled` (2004), `retpoline_calculations` (2032), `rsb_is_full_width` (2219), `srso_calculations` (2269), `ibpb_calculations` (2271), `div_calculations` (2273), `should_use_eager_fpu` (2277), `xpti_init_default` (2292), `l1tf_calculations` (2294), `mds_calculations` (2392), and `print_details` (2550) are called only from `void __init init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:1998`) <- `__start_xen()` (`xen/arch/x86/setup.c:1923`).
- `has_div_vuln` is called only from `div_calculations()` (`xen/arch/x86/spec_ctrl.c:1123`).
- No HVM/PVH guest, PV stub domain, driver domain, or post-boot dom0 path can reach any of these 15 functions or supply data to them.
