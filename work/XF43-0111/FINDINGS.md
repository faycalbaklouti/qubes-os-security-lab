No leads

Chunk X43-0111 (`xen/arch/x86/spec_ctrl.c:1-1473`, tree `r43`, 15 functions) was reviewed line by line for both reachability (class check) and memory-safety defects (`code-note` bar).

Why no leads were filed:

1. No attacker-controlled reachability (0 class changes):
   - Every function in the chunk is `static __init`, placed in `.init.text` and zeroed/unmapped/freed by `init_done()` (`xen/arch/x86/setup.c:734-771`) before dom0 or any guest domain executes.
   - `parse_spec_ctrl`, `parse_xpti`, and `parse_pv_l1tf` are registered with `custom_param()` in `.init.setup` (`__setup_start`..`__setup_end`), which is iterated only by `parse_params()` <- `_cmdline_parse()` <- `cmdline_parse()` (`xen/common/kernel.c:205-229`) from `__start_xen()` (`xen/arch/x86/setup.c:1039`) on the trusted built-in `CONFIG_CMDLINE` and bootloader command line.
   - `xpti_init_default`, `print_details`, `check_smt_enabled`, `retpoline_calculations`, `rsb_is_full_width`, `should_use_eager_fpu`, `srso_calculations`, `div_calculations`, `ibpb_calculations`, `l1tf_calculations`, and `mds_calculations` are called only from `void __init init_speculation_mitigations()` (`xen/arch/x86/spec_ctrl.c:1998`) <- `__start_xen()` (`xen/arch/x86/setup.c:1923`). `has_div_vuln` is called only from `div_calculations()` (`spec_ctrl.c:1123`).
   - All inputs come strictly from Xen's boot command line, BSP CPUID/MSR probes, ACPI-populated `x86_cpu_to_apicid[]`, and boot-time E820/SRAT/EFI `l1tf_safe_maddr` globals (trusted boot/firmware/dom0 configuration under the Qubes threat model).

2. No memory-safety defects found (`code-note` check):
   - Command-line parsers (`parse_spec_ctrl`, `parse_xpti`, `parse_pv_l1tf`): operate on the NUL-terminated 128-byte buffer `opt` in `parse_params()`; every `s += ...` advance is guarded either by `parse_boolean() == -2` (which requires `slen > nlen`, `!has_neg_prefix`, and `s[nlen] == '='`, guaranteeing `s <= ss`) or by `strncmp()` against a non-comma prefix (`bti-thunk=`, `bhb-seq=`); loop termination checks `*ss` before advancing past `ss`. (Minor non-memory-safety note: `parse_xpti` uses `strcmp(s, "default")` rather than `cmdline_strcmp`, so `default` only matches when it is the final comma-separated token.)
   - `print_details` (including Qubes release4.3 patch 506 adding `TSA_FILL_NO` at lines 516 and 543-544): all 10 `printk()` calls match format specifier counts and types (`0/0`, `27/27`, `16/16`, `0/0`, `17/17`, `4/4`, `8/8`, `7/7`, `3/3`, `2/2`), and CPUID/MSR accesses are guarded by `cpuid_level`, `extended_cpuid_level`, `max`, and `cpu_has_arch_caps`.
   - `check_smt_enabled`: checks `x86_num_siblings < 2` before subtracting 1, uses `rdmsr_safe()`, and indexes `x86_cpu_to_apicid[NR_CPUS]` via `for_each_present_cpu(cpu)` (`cpu < NR_CPUS`).
   - `l1tf_calculations`: `paddr_bits` is clamped to `<= PADDR_BITS` (52) in `xen/arch/x86/cpu/common.c:398` and `l1d_maxphysaddr` is `paddr_bits`, 44, or 46 (`< 64`), keeping all 64-bit `unsigned long` shifts in range on x86-64 hardware.
   - All remaining CPU-model calculation helpers are pure scalar switch/flag logic over `boot_cpu_data` and CPU feature flags.

3. Upstream and XSA parity cross-check:
   - Compared against `r44` and newest upstream Xen (`dev-qubes` HEAD commit `d44b131ce954`, `x86/spec-ctrl: Mitigate the new TSA-Fill variant`, which matches Qubes patch 506). No missing security or memory-safety fix was found in lines 1-1473 of `r43`.
