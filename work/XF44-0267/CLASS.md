# Class Check for X44-0267 (`xen/arch/x86/cpu/mcheck/mce.c:1-1261`)

No functions were moved to another class (`0` class changes). All 39 functions in `xen/arch/x86/cpu/mcheck/mce.c:1-1261` remain class D0 (dom0-only, host hardware MCE/CMCI/poller, or boot/hotplug/S3-resume initialization), with no path reachable from an HVM/PVH qube, a PV64 stub domain, or a driver domain with PCI passthrough under Qubes OS defaults.

## Verification of entry points

- `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337`, covering `do_mc_get_cpu_info`, `intpose_add`, `x86_mc_msrinject_verify`, `x86_mc_hwcr_wren`, `x86_mc_hwcr_wren_restore`, `x86_mc_msrinject`, and `x86_mc_mceinject`):
  - Listed in `xen/include/hypercall-defs.c:294` for PV tables only (`mca do do - - -`); HVM and PVH guests get `-ENOSYS`.
  - Executes `xsm_do_mca(XSM_PRIV)` at `mce.c:1362` before `copy_from_guest()`. Under Qubes defaults (`CONFIG_XSM` unset), `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:98`) checks `is_control_domain(src)` (`d->is_privileged`, `xen/include/xen/sched.h:1169`), which admits only dom0 and rejects PV64 stub domains (`XSM_DM_PRIV` only) with `-EPERM`.
  - Searching `tools/` confirmed that only `tools/libs/ctrl/xc_misc.c` (`xc_mca_op` / `xc_mca_op_inject_v2`) and the manual dom0 testing utility `tools/misc/xen-mceinj.c` issue `__HYPERVISOR_mca`; no toolstack path forwards guest-controlled data from xenstore, device models, or guest buffers into `do_mca()`.

- `do_machine_check()` (`xen/arch/x86/cpu/mcheck/mce.c:98`, covering `unexpected_machine_check`, `mcheck_cmn_handler`, `mcheck_mca_logout`, `mce_spin_lock`, `mce_spin_unlock`, `mce_urgent_action`, `mcheck_mca_clearbanks`, `mcabank_clear`, `mca_init_bank`, `mca_init_global`, `mcinfo_clear`, `x86_mcinfo_reserve`, `x86_mcinfo_dump`, `x86_mcinfo_apei_save`, `xen2linux_vendor`, `x86_mc_get_cpu_info`, `intpose_lookup`, and `intpose_inval`):
  - Dispatched from IDT vector `0x12` (`entry_MC` in `xen/arch/x86/x86_64/entry.S:1222,1248`), which is configured with `DPL0` (`xen/arch/x86/include/asm/gen-idt.h:57`); PV64 guests run at CPL 3 and fault with `#GP` on software `int $0x12`.
  - Under FRED (`xen/arch/x86/traps.c:2308,2619`), `do_machine_check()` is dispatched only for `X86_ET_HW_EXC` with vector `X86_EXC_MC`, not `X86_ET_SW_INT`.
  - Under VMX (`xen/arch/x86/hvm/vmx/vmx.c:4229,4239`), `do_machine_check()` runs only on hardware `#MC` VM-exits (`EXIT_REASON_EXCEPTION_NMI` with `vector == X86_EXC_MC` or `EXIT_REASON_MCE_DURING_VMENTRY`); software `int $0x12` in VMX non-root mode does not consult `EXCEPTION_BITMAP` and delivers directly to the guest IDT. Under SVM (`xen/arch/x86/hvm/svm/svm.c:2761`), `VMEXIT_EXCEPTION_MC` calls `svm_vmexit_mce_intercept()`, not `do_machine_check()`.
  - Host MCE telemetry reads host hardware MCA MSRs (or dom0-interposed entries via `do_mca`), and `regs` is used only for `guest_mode(regs)` in `mce_urgent_action()`.

- Guest vMCE paths (`vmce.c`, `vmce_intel_rdmsr`/`vmce_intel_wrmsr` in `mce_intel.c`, `vmce_amd_rdmsr`/`vmce_amd_wrmsr` in `mce_amd.c`):
  - Verified by `xenidx.py callers` and tree-wide `grep` that zero functions in `mce.c:1-1261` are called from guest MSR emulation or `vmce.c`.

- Boot, CPU hotplug, and S3 resume paths (`mce_set_verbosity`, `mcheck_init`, `mca_cap_init`, `mcabanks_alloc`, `mcabanks_free`, `mce_available`, `mce_firstbank`, `show_mca_info`, `set_poll_bankmask`, `cpu_bank_free`, `cpu_bank_alloc`, `cpu_callback`, and `intpose_init`):
  - `mce_set_verbosity` (`__init` `custom_param`) and `intpose_init` (one-time `done++` guard on BSP) execute at boot only; the remaining functions execute at boot (`__start_xen` -> `identify_cpu`), dom0-privileged CPU hotplug (`cpu_callback` / `smp_store_cpu_info` via `XENPF_cpu_{online,offline}`), or dom0-privileged ACPI S3 resume (`enter_state` via `XENPF_enter_acpi_sleep`, gated by `xsm_platform_op(XSM_PRIV)`).
