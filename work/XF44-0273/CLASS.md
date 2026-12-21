# Class Check - X44-0273

No class changes (0 functions moved to class `G`). All 37 functions in `xen/arch/x86/cpu/microcode/core.c:1-961` (24 functions) and `xen/arch/x86/cpu/microcode/intel.c:1-427` (13 functions) in tree `r44` remain outside guest reach (`D0`: dom0-only or boot-only).

## Verification summary

Under Qubes OS defaults (`# CONFIG_XSM is not set`, `CONFIG_PV_SHIM` not built, AppVMs are PVH, HVM qubes use PV64 stub domains, driver domains have PCI passthrough without `is_privileged`), every entry point into `microcode/core.c` and `microcode/intel.c` is restricted to Xen host boot or dom0 (`is_control_domain`):

1. **Runtime late microcode update hypercall (`ucode_update_hcall`, `core.c:634`):**
   - Invoked solely from `do_platform_op()` and `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:343, 357`, `xen/arch/x86/x86_64/platform_hypercall.c:12`) for `XENPF_microcode_update` and `XENPF_microcode_update2`.
   - Both native and compat paths enforce `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254` before entering the command `switch`. With `CONFIG_XSM` disabled, `xsm_platform_op()` executes `xsm_default_action(XSM_PRIV, current->domain, NULL)` -> `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:97-100`, `xen/include/xen/sched.h:1165-1171`), rejecting every HVM/PVH qube, stub domain, and driver domain with `-EPERM`.
   - In `tools/`, the only caller of `XENPF_microcode_update2` is `xc_microcode_update()` (`tools/libs/ctrl/xc_misc.c:207`), invoked solely by the dom0 admin CLI `tools/misc/xen-ucode.c:176` reading a local dom0 file. No toolstack daemon, xenstore watcher, or device model forwards guest-controlled data to it.
2. **AP bringup and S3 resume (`microcode_update_one`, `core.c:669`):**
   - Called solely from `start_secondary()` (`xen/arch/x86/smpboot.c:368`) and `enter_state()` (`xen/arch/x86/acpi/power.c:266`).
   - Runtime CPU online (`XENPF_cpu_online` at `platform_hypercall.c:734-753` and `XEN_SYSCTL_cpu_hotplug` at `xen/arch/x86/sysctl.c:116-150`) and S3 suspend (`XENPF_enter_acpi_sleep` at `platform_hypercall.c:501-502`) are gated by `xsm_platform_op(XSM_PRIV)` (`platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV)` (`xen/common/sysctl.c:45`), both requiring `is_control_domain`. `pv/shim.c` (`pv_shim_cpu_up`) is not built (`CONFIG_PV_SHIM` not set in Qubes config).
3. **Boot, EFI, and command-line init paths (`early_microcode_init`, `early_microcode_load`, `microcode_init_cache`, `microcode_set_module`, `parse_ucode`, `ucode_parse`, `ucode_probe_intel`, `can_load_microcode`):**
   - All marked `__init` (discarded after boot) and called solely from `__start_xen()` (`xen/arch/x86/setup.c:1247, 2129`), `efi_arch_cfg_file_late()` (`xen/arch/x86/efi/efi-boot.h:311`), or `custom_param("ucode", parse_ucode)`.
4. **Guest MSR accesses (`xen/arch/x86/msr.c:181-194, 456-486`):**
   - Guest reads of `MSR_IA32_UCODE_REV`/`MSR_AMD_PATCHLEVEL` execute `rdmsr_safe()` directly; guest writes of `MSR_IA32_UCODE_WRITE`/`MSR_AMD_PATCHLOADER` are ignored (HVM) or inject `#GP` (PV). None invoke any function in `microcode/core.c` or `microcode/intel.c`.

## Per-function class verification

| File | Function | Lines | Initial class | Final class | Reachability |
|---|---|---:|---|---|---|
| `xen/arch/x86/cpu/microcode/core.c` | `microcode_set_module` | 112-117 | D0 | D0 | boot only (`efi_arch_cfg_file_late`) |
| `xen/arch/x86/cpu/microcode/core.c` | `parse_ucode` | 119-172 | D0 | D0 | boot only (`custom_param("ucode")`) |
| `xen/arch/x86/cpu/microcode/core.c` | `ucode_parse_dup` | 179-182 | D0 | D0 | dom0/boot only (`ucode_update_hcall_cont`, `microcode_init_cache`) |
| `xen/arch/x86/cpu/microcode/core.c` | `ucode_parse` | 185-188 | D0 | D0 | boot only (`early_microcode_load`) |
| `xen/arch/x86/cpu/microcode/core.c` | `ucode_load` | 191-194 | D0 | D0 | dom0/boot only (`ucode_update_hcall_cont`, `microcode_update_one`, `early_microcode_load`) |
| `xen/arch/x86/cpu/microcode/core.c` | `is_cpu_primary` | 217-228 | D0 | D0 | dom0 only (`ucode_update_hcall_cont` late update path) |
| `xen/arch/x86/cpu/microcode/core.c` | `wait_for_condition` | 231-246 | D0 | D0 | dom0 only (`control_thread_fn`) |
| `xen/arch/x86/cpu/microcode/core.c` | `wait_cpu_callin` | 248-251 | D0 | D0 | dom0 only (`control_thread_fn`) |
| `xen/arch/x86/cpu/microcode/core.c` | `wait_cpu_callout` | 253-256 | D0 | D0 | dom0 only (`control_thread_fn`) |
| `xen/arch/x86/cpu/microcode/core.c` | `wait_for_state` | 258-270 | D0 | D0 | dom0 only (late update worker functions) |
| `xen/arch/x86/cpu/microcode/core.c` | `set_state` | 272-275 | D0 | D0 | dom0 only (`control_thread_fn`) |
| `xen/arch/x86/cpu/microcode/core.c` | `secondary_nmi_work` | 277-284 | D0 | D0 | dom0 only (`microcode_nmi_callback`) |
| `xen/arch/x86/cpu/microcode/core.c` | `primary_thread_work` | 286-302 | D0 | D0 | dom0 only (`microcode_nmi_callback`, `primary_thread_fn`) |
| `xen/arch/x86/cpu/microcode/core.c` | `microcode_nmi_callback` | 304-331 | D0 | D0 | dom0 only (installed by `control_thread_fn` inside `stop_machine_run`) |
| `xen/arch/x86/cpu/microcode/core.c` | `secondary_thread_fn` | 333-351 | D0 | D0 | dom0 only (`do_microcode_update`) |
| `xen/arch/x86/cpu/microcode/core.c` | `primary_thread_fn` | 353-373 | D0 | D0 | dom0 only (`do_microcode_update`) |
| `xen/arch/x86/cpu/microcode/core.c` | `control_thread_fn` | 375-458 | D0 | D0 | dom0 only (`do_microcode_update`) |
| `xen/arch/x86/cpu/microcode/core.c` | `do_microcode_update` | 460-481 | D0 | D0 | dom0 only (`stop_machine_run` from `ucode_update_hcall_cont`) |
| `xen/arch/x86/cpu/microcode/core.c` | `ucode_update_hcall_cont` | 489-631 | D0 | D0 | dom0 only (`ucode_update_hcall` -> `continue_hypercall_on_cpu`) |
| `xen/arch/x86/cpu/microcode/core.c` | `ucode_update_hcall` | 634-665 | D0 | D0 | dom0 only (`do_platform_op`/`compat_platform_op` after `xsm_platform_op(XSM_PRIV)`) |
| `xen/arch/x86/cpu/microcode/core.c` | `microcode_update_one` | 669-691 | D0 | D0 | dom0/boot only (`start_secondary`, `enter_state`, both behind `XSM_PRIV` at runtime) |
| `xen/arch/x86/cpu/microcode/core.c` | `microcode_init_cache` | 701-755 | D0 | D0 | boot only (`presmp_initcall` from `__start_xen`) |
| `xen/arch/x86/cpu/microcode/core.c` | `early_microcode_load` | 765-913 | D0 | D0 | boot only (`early_microcode_init`) |
| `xen/arch/x86/cpu/microcode/core.c` | `early_microcode_init` | 915-961 | D0 | D0 | boot only (`__start_xen`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `get_datasize` | 77-80 | D0 | D0 | dom0/boot only (`microcode_sanity_check`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `get_totalsize` | 82-85 | D0 | D0 | dom0/boot only (`microcode_sanity_check`, `intel_ucode_parse`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `get_ext_sigtable` | 93-100 | D0 | D0 | dom0/boot only (`microcode_fits_cpu`; `code-note` lead `X44-0273-01`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `signature_matches` | 114-121 | D0 | D0 | dom0/boot only (`microcode_fits_cpu`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `collect_cpu_info` | 123-145 | D0 | D0 | dom0/boot only (`early_microcode_init`, `microcode_update_one`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `microcode_sanity_check` | 152-230 | D0 | D0 | dom0/boot only (`intel_ucode_parse`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `compare_revisions` | 236-252 | D0 | D0 | dom0/boot only (`intel_compare`, `intel_ucode_load`, `intel_ucode_parse`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `microcode_fits_cpu` | 255-274 | D0 | D0 | dom0/boot only (`intel_ucode_parse`, `intel_ucode_load`, `intel_compare`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `intel_compare` | 276-287 | D0 | D0 | dom0 only (`ucode_update_hcall_cont`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `intel_ucode_load` | 289-334 | D0 | D0 | dom0/boot only (`ucode_load`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `intel_ucode_parse` | 336-392 | D0 | D0 | dom0/boot only (`ucode_parse_dup`, `ucode_parse`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `can_load_microcode` | 394-405 | D0 | D0 | boot only (`ucode_probe_intel`) |
| `xen/arch/x86/cpu/microcode/intel.c` | `ucode_probe_intel` | 418-427 | D0 | D0 | boot only (`early_microcode_init`) |
