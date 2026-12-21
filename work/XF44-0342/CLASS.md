# Reachability Class Check — X44-0342

No functions in chunk `X44-0342` were moved to another class. All 15 functions in `xen/arch/x86/spec_ctrl.c:1-1450` remain class `BOOT` under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_LIVEPATCH` unset, AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough).

## Per-group verification

### Boot command-line parsers (3 functions — remains BOOT)
- `parse_spec_ctrl` (`spec_ctrl.c:89-378`), `parse_xpti` (`:403-443`), `parse_pv_l1tf` (`:449-487`).
- All three are `static int __init cf_check` and registered solely with `custom_param(...)` (`:379`, `:444`, `:488`), which places their descriptors in `.init.setup` (`__setup_start..__setup_end`, `xen/include/xen/param.h:47-52`). None uses `custom_runtime_param()` or `custom_runtime_only_param()` (`.data.paramhypfs`), so `XEN_SYSCTL_set_parameter` and hypfs writes cannot invoke them.
- Call chain: `__start_xen()` (`xen/arch/x86/setup.c:1217`) -> `cmdline_parse(bi->cmdline)` (`xen/common/kernel.c:218`) -> `_cmdline_parse()` (`:208`) -> `parse_params(cmdline, __setup_start, __setup_end)` (`:70`).
- Runs once during early BSP boot on the Xen bootloader command line (trusted under the Qubes OS threat model), before dom0 creation (`setup.c:2212`) and before `init_done()` (`setup.c:847-868`) unpauses dom0 and zeroes, unmaps, and frees `__init_begin..__init_end`.

### Boot-time speculation mitigation calculation and reporting helpers (12 functions — remains BOOT)
- `xpti_init_default` (`spec_ctrl.c:384-401`), `print_details` (`:490-683`), `check_smt_enabled` (`:685-723`), `retpoline_calculations` (`:729-924`), `rsb_is_full_width` (`:932-953`), `srso_calculations` (`:958-1012`), `has_div_vuln` (`:1024-1033`), `div_calculations` (`:1035-1050`), `ibpb_calculations` (`:1052-1139`), `l1tf_calculations` (`:1142-1279`), `mds_calculations` (`:1282-1373`), `rfds_calculations` (`:1393-1450`).
- All 12 are `static ... __init`. Eleven are called exclusively by `init_speculation_mitigations()` (`spec_ctrl.c:1877, 1905, 2092, 2142, 2144, 2146, 2161, 2163, 2258, 2259, 2417`), and `has_div_vuln()` is called exclusively by `div_calculations()` (`:1037`).
- `init_speculation_mitigations()` is itself `void __init` (`spec_ctrl.c:1871`), called solely by `__start_xen()` (`xen/arch/x86/setup.c:2088`), before `init_idle_domain()` (`:2090`), `create_dom0()` (`:2212`), and `init_done()` (`:847-868`).
- Inputs come solely from hardware CPUID leaves, hardware MSRs (`MSR_ARCH_CAPABILITIES`, `MSR_INTEL_CORE_THREAD_COUNT`, `MSR_PRED_CMD`), firmware ACPI/MP/E820/SRAT/EFI boot tables, and Xen's boot command-line globals. No hypercall, xenstore entry, stub-domain request, driver-domain DMA/MMIO path, or runtime S3/hotplug/late-microcode path can reach any of these 15 functions.
