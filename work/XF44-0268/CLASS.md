# Class Check — X44-0268

No class changes (`0` functions moved to class `G`). All 8 functions in `xen/arch/x86/cpu/mcheck/mce.c:1262-1910` (tree `r44`) remain non-G (`D0` chunk: 7 dom0 or host hardware `#MC` functions and 1 `__init` boot-only function `mce_handler_init` inside the `D0` file).

## Reachability verification under Qubes OS defaults

Under Qubes OS `r44` defaults (`xen/.config`: `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `CONFIG_HVM=y`, `# CONFIG_XSM is not set`; AppVMs run PVH, HVM qubes use PV64 stub domains, driver domains such as `sys-net` and `sys-usb` have PCI passthrough without `CDF_privileged`):

1. **`do_mca()` (`__HYPERVISOR_mca`, `mce.c:1337-1667`):**
   - `xen/include/hypercall-defs.c:294` exposes `mca` only on the PV hypercall tables (`pv32` / `pv64`; `hvm32` and `hvm64` entries are `-`), so HVM and PVH guests receive `-ENOSYS` before entering `do_mca()`.
   - PV64 stub domains can reach the entry of `do_mca()`, whose very first statement at `mce.c:1362` calls `xsm_do_mca(XSM_PRIV)` before `copy_from_guest(op, u_xen_mc, 1)` (`mce.c:1366`).
   - With `CONFIG_XSM` disabled, `xsm_do_mca()` (`xen/include/xsm/dummy.h:613-617`) evaluates `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`), which checks `is_control_domain(current->domain)` -> `evaluate_nospec(d->is_privileged)` (`xen/include/xen/sched.h:1164-1169`).
   - `d->is_privileged` is set only from `CDF_privileged` (`xen/common/domain.c:911`), which on x86 is granted exclusively to dom0 (`xen/arch/x86/setup.c:1077`) and `DOMID_IDLE` (`xen/common/sched/core.c:3082`). PV64 stub domains and driver domains are rejected with `-EPERM` before any guest memory is read.
   - Even if XSM/FLASK were enabled, `flask_do_mca()` (`xen/xsm/flask/hooks.c:1628-1631`) requires `XEN__MCA_OP`.
   - Dom0 callers: in Xen `tools/`, `xc_mca_op()` / `xc_mca_op_inject_v2()` (`tools/libs/ctrl/xc_misc.c:385-448`) are used only by the manual root diagnostic tool `tools/misc/xen-mceinj.c`. In dom0 Linux (`drivers/xen/mcelog.c`), the kernel only queries `XEN_MC_physcpuinfo` using its own CPU count and fetches/acks Xen-produced telemetry via `XEN_MC_fetch`. Neither path forwards untrusted guest, xenstore, or device-model inputs into `do_mca()`.

2. **Host hardware `#MC` / softirq / panic path (`x86_mcinfo_dump_panic`, `mc_panic_dump`, `mc_panic`, `mce_action`, `mce_delayed_action`, `mce_softirq`):**
   - All six functions are reachable only from `mcheck_cmn_handler()` (`mce.c:440`) <- `do_machine_check()` (`mce.c:98`) or from `MACHINE_CHECK_SOFTIRQ` raised solely at `mce.c:540`.
   - `do_machine_check()` is entered only from:
     - hardware `#MC` vector `0x12` in IDT mode (`entry_MC` with `DPL0` in `xen/arch/x86/include/asm/gen-idt.h:57` -> `xen/arch/x86/x86_64/entry.S:1222`, so ring-3 PV `INT $0x12` raises `#GP`, not `entry_MC`);
     - hardware `#MC` in FRED mode (`X86_ET_HW_EXC` vector `X86_EXC_MC` in `xen/arch/x86/traps.c:2308,2619`, while `INT $0x12` arrives as `X86_ET_SW_INT`);
     - VMX VM-exit on hardware `#MC` (`EXIT_REASON_EXCEPTION_NMI` with `vector == X86_EXC_MC` at `xen/arch/x86/hvm/vmx/vmx.c:4228` and `EXIT_REASON_MCE_DURING_VMENTRY` at `vmx.c:4239`; on Intel VT-x the exception bitmap intercepts hardware exceptions, not guest software `INT $0x12`);
     - software `int $0x12` in `x86_mc_mceinject()` (`mce.c:1260`), invoked only by dom0-gated `do_mca(XEN_MC_mceinject / XEN_MC_inject_v2)`.
   - Guest vMCE MSR handlers (`vmce.c`, `mce_intel.c`, `mce_amd.c`) do not call any function in this chunk, and none of the six functions consume guest-controlled buffers or hypercall arguments.

3. **BSP boot initialization (`mce_handler_init`, `mce.c:1902-1910`):**
   - Marked `void __init` (discarded after boot) and called once on the BSP only from `amd_mcheck_init()` (`mce_amd.c:300`) or `intel_mcheck_init()` (`mce_intel.c:992`) via `mcheck_init(c, true)` (`mce.c:760,766`) <- `identify_cpu()` (`xen/arch/x86/cpu/common.c:643`). Strictly boot-only (`BOOT` within a `D0` file).

## Per-function class table

| Function | Lines | Initial class | Verified class | Reachability path and gate |
|---|---:|---|---|---|
| `do_mca` | 1337-1667 | D0 | D0 | PV-only hypercall (`hypercall-defs.c:294`); `xsm_do_mca(XSM_PRIV)` at `mce.c:1362` restricts to dom0 (`is_control_domain`) before `copy_from_guest()`. |
| `x86_mcinfo_dump_panic` | 1673-1681 | D0 | D0 | Callback from `mc_panic_dump()` (`mce.c:1690`) <- `mc_panic()` (`mce.c:1706`) <- `mcheck_cmn_handler()` (`mce.c:514,523`); hardware `#MC` or dom0 `do_mca` inject only. |
| `mc_panic_dump` | 1684-1693 | D0 | D0 | Called only from `mc_panic()` (`mce.c:1706`) <- `mcheck_cmn_handler()`; hardware `#MC` or dom0 `do_mca` inject only. |
| `mc_panic` | 1695-1708 | D0 | D0 | Called only from `mcheck_cmn_handler()` (`mce.c:514,523`) <- `do_machine_check()`; hardware `#MC` or dom0 `do_mca` inject only. |
| `mce_action` | 1727-1783 | D0 | D0 | Called only from `mce_urgent_action()` (`mce.c:436`) and `mce_delayed_action()` (`mce.c:1795`); hardware `#MC` or dom0 `do_mca` inject only. |
| `mce_delayed_action` | 1790-1823 | D0 | D0 | Callback from `mce_softirq()` (`mce.c:1871,1874`) <- `raise_softirq(MACHINE_CHECK_SOFTIRQ)` (`mce.c:540`); hardware `#MC` or dom0 `do_mca` inject only. |
| `mce_softirq` | 1826-1885 | D0 | D0 | `MACHINE_CHECK_SOFTIRQ` handler registered in `mce_handler_init()` (`mce.c:1909`), raised only in `mcheck_cmn_handler()` (`mce.c:540`); hardware `#MC` or dom0 `do_mca` inject only. |
| `mce_handler_init` | 1902-1910 | D0 | D0 (boot-only `__init`) | Called once on BSP boot from `amd_mcheck_init()` (`mce_amd.c:300`) / `intel_mcheck_init()` (`mce_intel.c:992`) <- `mcheck_init(c, true)` <- `identify_cpu()` (`cpu/common.c:643`). |
