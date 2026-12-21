# Class Check for Chunk X44-0278

Chunk `X44-0278` (`r44`, 26 functions across 3 files: `xen/arch/x86/hvm/monitor.c:1-383`, `xen/arch/x86/hvm/save.c:1-478`, `xen/arch/x86/hvm/vm_event.c:1-141`) was classed `D0` by the setup lane.

## Summary

- Functions moved to `G`: 0
- Functions moved from `D0` to `BOOT`: 1
- Functions kept in `D0`: 25

## Reachability Verification (Why 0 Functions Move to G)

Under Qubes OS defaults (`CONFIG_HVM=y`, `CONFIG_VM_EVENT=y`, `CONFIG_ALTP2M=y`, `# CONFIG_XSM is not set`, `# CONFIG_MEM_SHARING is not set`, `# CONFIG_MEM_PAGING is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_PV32 is not set`):

1. **`xen/arch/x86/hvm/monitor.c` (12 functions) and `xen/arch/x86/hvm/vm_event.c` (2 functions) — stay `D0`:**
   - Every external entry point into `monitor.c` and `vm_event.c` is gated by `vm_event_is_enabled(v)` (`xen/arch/x86/include/asm/vm_event.h:50`: `IS_ENABLED(CONFIG_VM_EVENT) && v->arch.vm_event != NULL`), verified across all call sites:
     - `hvm_monitor_cr`: `hvm_handle_xsetbv` (`hvm.c:2103`), `hvm_set_cr0` (`hvm.c:2274,2293`), `hvm_set_cr3` (`hvm.c:2411,2420`), `hvm_set_cr4` (`hvm.c:2468,2504`), `vmx_cr_access` (`vmx.c:3294`).
     - `hvm_monitor_emul_unimplemented`: `hvm_emulate_one_vm_event` (`emulate.c:2912`), called only from `hvm_vm_event_do_resume` (`hvm/vm_event.c:91`, gated at `hvm.c:536`) and `p2m_mem_access_check` (`mm/mem_access.c:207,212`, gated by `vm_event_check_ring(d->vm_event_monitor)` and `inguest_pagefault_disabled`).
     - `hvm_monitor_msr`: `hvm_msr_write_intercept` (`hvm.c:3651-3652`, gated by `vm_event_is_enabled(v)` and `monitored_msr()`).
     - `hvm_monitor_descriptor_access`: `hvm_descriptor_access_intercept` (`hvm.c:3820-3821`).
     - `hvm_monitor_debug` and static `gfn_of_rip`: `vmx_vmexit_handler` (`vmx.c:4438,4460,4788`) and `svm_vmexit_handler` (`svm.c:2677,2708`). `fast_single_step.enabled` is set only by `hvm_fast_singlestep` (`hvm.c:5256`) via `vm_event_toggle_singlestep` (`x86/vm_event.c:76`) from a `vm_event` response.
     - `hvm_monitor_cpuid`: `hvm_vmexit_cpuid` (`hvm.c:3517`).
     - `hvm_monitor_interrupt`: `hvm_do_resume` (`hvm.c:550-551`).
     - `hvm_monitor_check_p2m`: `hvmemul_map_linear_addr` (`emulate.c:773-774`) and `__hvm_copy` (`hvm.c:3370-3372`), both gated by `vm_event_is_enabled` and `arch.vm_event->send_event` (set only in `p2m_mem_access_check` at `mm/mem_access.c:207-211`).
     - `hvm_monitor_vmexit`: `vmx_vmexit_handler` (`vmx.c:4282-4283`).
     - `hvm_monitor_io`: `vmx_vmexit_handler` (`vmx.c:4725`) and `svm_vmexit_handler` (`svm.c:2858`).
     - `set_npt_base`: static helper called only by the above `hvm_monitor_*` functions.
     - `hvm_vm_event_do_resume` and static `hvm_vm_event_set_registers`: `hvm_do_resume` (`hvm.c:536-537`).
   - `v->arch.vm_event` is allocated only in `vm_event_init_domain()` (`xen/arch/x86/vm_event.c:35`), called solely from `vm_event_enable()` (`xen/common/vm_event.c:76`) inside `vm_event_domctl()` (`XEN_DOMCTL_vm_event_op`, `XEN_VM_EVENT_ENABLE`). All monitor enable flags are set only by `monitor_domctl()` (`XEN_DOMCTL_monitor_op`).
   - In `do_domctl()` (`xen/common/domctl.c:550`), both `XEN_DOMCTL_vm_event_op` (except `XEN_VM_EVENT_GET_VERSION`, which only returns a constant) and `XEN_DOMCTL_monitor_op` pass through `xsm_domctl(XSM_PRIV, d, op)`. With `CONFIG_XSM` disabled, `xsm_default_action(XSM_PRIV, current->domain, d)` (`xen/include/xsm/dummy.h:97-100,173`) permits only dom0 (`is_control_domain(current->domain)`).
   - Although `XENMEM_access_op` (`mem_access_memop()`, `xen/common/mem_access.c:50`) uses `xsm_mem_access(XSM_DM_PRIV, d)` (allowing a stub domain to call it on its target HVM domain), line 55 immediately rejects calls with `-ENODEV` whenever `!vm_event_check_ring(d->vm_event_monitor)`.
   - Qubes OS never sets up a `vm_event` or monitor ring for any qube, so no guest, stub domain, or driver domain can reach any function in `monitor.c` or `vm_event.c`.

2. **`xen/arch/x86/hvm/save.c` (11 runtime functions) — stay `D0`:**
   - The runtime entry points `hvm_save_size()`, `hvm_save()`, `hvm_save_one()`, and `hvm_load()` (and their static/internal helpers `arch_hvm_save`, `arch_hvm_check`, `arch_hvm_load`, `_hvm_init_entry`, `_hvm_write_entry`, `_hvm_check_entry`, `_hvm_read_entry`) are called only from `arch_do_domctl()` (`xen/arch/x86/domctl.c:455-541`) for `XEN_DOMCTL_sethvmcontext`, `XEN_DOMCTL_gethvmcontext`, and `XEN_DOMCTL_gethvmcontext_partial`.
   - `hvm_copy_context_and_params()` (`xen/arch/x86/hvm/hvm.c:5422`) is compiled only under `CONFIG_MEM_SHARING`, which is not set in Qubes `xen/.config`.
   - All three domctls require `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`), restricting them to dom0 only under the dummy XSM policy (rejecting HVM/PVH guests, PV64 stub domains, and driver domains with `-EPERM`).
   - Dom0 toolstack callers (`tools/libs/guest/xg_dom_x86.c:vcpu_hvm()` during PVH/HVM domain creation) read only trusted dom0 kernel/hvmloader binaries and run before the guest executes; Qubes does not expose save/restore streams from untrusted domains to `XEN_DOMCTL_sethvmcontext`.

## Class Changes (D0 -> BOOT)

### 1. `xen/arch/x86/hvm/save.c:hvm_register_savevm` (lines 85-102)

- **Previous class:** `D0`
- **New class:** `BOOT`
- **Justification path:** `void __init hvm_register_savevm(...)` is placed in `.init.text` and discarded after hypervisor boot. Its only callers are `__initcall` registration wrappers expanded by `HVM_REGISTER_SAVE_RESTORE(...)` (`xen/arch/x86/include/asm/hvm/save.h:126-139`) across x86 HVM device files (`vmce.c`, `hvm.c`, `pmtimer.c`, `irq.c`, `viridian.c`, `vpic.c`, `mtrr.c`, `hpet.c`, `rtc.c`, `vioapic.c`, `vlapic.c`, `emul-i8254.c`) and the `__initcall` function `hvm_register_CPU_save_and_restore()` (`xen/arch/x86/hvm/hvm.c:1582-1604`), all invoked once during boot by `do_initcalls()`. (The file `save.c` stays `D0` overall because its remaining 11 functions run via dom0 domctls at runtime.)
