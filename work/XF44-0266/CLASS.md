# Class Check — X44-0266

No class changes (`0` functions moved to class `G`). All 17 functions across `xen/arch/x86/cpu/mcheck/amd_nonfatal.c` (3), `barrier.c` (5), `intel-nonfatal.c` (3), `mcaction.c` (2), and `mce-apei.c` (4) in tree `r44` remain non-G (`D0` chunk: 12 dom0/hardware/unused functions, 2 `__init` boot-only functions inside the `D0` files, and 3 `#ifndef NDEBUG` functions not compiled under Qubes release `xen/.config`).

## Reachability verification

Every direct and indirect entry point into the 5 files was traced under Qubes OS defaults (PVH AppVMs, PV64 stub domains, PCI-passthrough driver domains, `# CONFIG_XSM is not set` dummy policy, `# CONFIG_DEBUG is not set`, `# CONFIG_PV32 is not set`):

- **Non-fatal MCE pollers (`amd_nonfatal.c`, `intel-nonfatal.c`):** `amd_nonfatal_mcheck_init()` and `intel_nonfatal_mcheck_init()` are `__init` functions invoked once at Xen boot from `__initcall(init_nonfatal_mce_checker)` (`xen/arch/x86/cpu/mcheck/non-fatal.c:12-48`). They arm an internal CPU 0 timer (`mce_amd_work_fn` / `mce_work_fn`), which invokes `mce_amd_checkregs` / `mce_checkregs` via `on_each_cpu()`. Both read only hardware MCA MSRs or dom0-interposed MSRs (`intpose_add()` is reachable only via `do_mca(XEN_MC_msrinject)`). Guest MSR writes go through `vmce_wrmsr()` (`vmce.c:302`), which updates only per-vCPU virtual MCE state and never touches hardware MCA MSRs or `intpose`.
- **`do_mca()` hypercall gate:** `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337`) is PV-only (`#ifdef CONFIG_PV`, `hypercall-defs.c:294`) and checks `xsm_do_mca(XSM_PRIV)` at `mce.c:1362` before `copy_from_guest()` at `mce.c:1366`. With `CONFIG_XSM` disabled, `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:613-616`) restricts all `do_mca` sub-operations (`XEN_MC_fetch`, `XEN_MC_physcpuinfo`, `XEN_MC_msrinject`, `XEN_MC_mceinject`, `XEN_MC_inject_v2`) to dom0 (`is_control_domain`).
- **Hardware `#MC` and softirq barriers (`barrier.c`, `mcaction.c`, `mce-apei.c`):**
  - `mce_barrier_init`, `mce_barrier_dec`, and `mce_barrier` have zero callers in tree `r44`.
  - `mce_barrier_enter` and `mce_barrier_exit` are called only by `mcheck_cmn_handler()` (`mce.c:497-538`) and `mce_softirq()` (`mce.c:1838-1884`, `MACHINE_CHECK_SOFTIRQ` raised solely by `mcheck_cmn_handler()` at `mce.c:540`).
  - `mc_memerr_dhandler()` (and its helper `mci_action_add_pageoffline()`) is called only from `intel_memerr_dhandler()` (`mce_intel.c:274`) <- `intel_srar_dhandler()` / `intel_srao_dhandler()` (`mce_intel.c:307,332`) <- `mce_action()` <- `mce_delayed_action()` <- `mce_softirq()`.
  - `apei_write_mce()` is called only from `x86_mcinfo_apei_save()` (`mce.c:890`) <- `x86_mcinfo_dump()` (`mce.c:940`) when `is_mc_panic` is true (`mc_panic()` at `mce.c:1706` or `mce_delayed_action()` `MCER_RESET` panic at `mce.c:1802`).
  - `apei_read_mce`, `apei_check_mce`, and `apei_clear_mce` are inside `#ifndef NDEBUG` (`mce-apei.c:91`) and are not built under Qubes release config (`# CONFIG_DEBUG is not set` -> `#define NDEBUG` in `xen/include/xen/config.h:89`).
  - Untrusted guests cannot inject host `#MC`: Xen's IDT gate for `X86_EXC_MC` (`entry_MC`, vector `0x12`) has `DPL0` (`xen/arch/x86/include/asm/gen-idt.h:57`), so a PV64 stub domain executing `int $0x12` takes `#GP`; in HVM/PVH (VMX/SVM), `int $0x12` is delivered through the guest IDT without triggering `EXIT_REASON_EXCEPTION_NMI` / `VMEXIT_EXCEPTION_MC`, so `do_machine_check()` runs only on real hardware `#MC` or dom0 `do_mca` injection (`x86_mc_mceinject` executing `int $0x12` in ring 0).
  - Although `mc_memerr_dhandler()` reads `d->vcpu[mc_vcpuid]->arch.vmce.mcg_ext_ctl & MCG_EXT_CTL_LMCE_EN` (`mcaction.c:106-107`), a guest can write `MSR_IA32_MCG_EXT_CTL` (`vmce.c:334-338`) only when the toolstack explicitly opts into `XEN_HVM_MCA_CAP_LMCE` (off by default in Qubes), and even then can only toggle 1 bit (`0` or `1`) selecting local vs broadcast vMCE delivery after a real hardware LMCE has already occurred; the guest cannot trigger `#MC` or control the faulting physical address.

## Per-function class table

| File | Function | Lines | Initial class | Final class | Justification |
|---|---|---:|---|---|---|
| `xen/arch/x86/cpu/mcheck/amd_nonfatal.c` | `mce_amd_checkregs` | 70-109 | D0 | D0 | Called via `on_each_cpu` from CPU 0 polling timer `mce_amd_work_fn` (`amd_nonfatal.c:120`); reads only hardware or dom0-interposed MCA MSRs. |
| `xen/arch/x86/cpu/mcheck/amd_nonfatal.c` | `mce_amd_work_fn` | 118-190 | D0 | D0 | CPU 0 timer callback registered at boot (`amd_nonfatal.c:232`); no guest path. |
| `xen/arch/x86/cpu/mcheck/amd_nonfatal.c` | `amd_nonfatal_mcheck_init` | 192-234 | D0 | D0 (boot only) | `__init` function called once at boot by `__initcall(init_nonfatal_mce_checker)` (`non-fatal.c:31`); non-G. |
| `xen/arch/x86/cpu/mcheck/barrier.c` | `mce_barrier_init` | 5-10 | D0 | D0 | Zero callers in tree `r44`; all MCE barriers use `DEFINE_MCE_BARRIER`. |
| `xen/arch/x86/cpu/mcheck/barrier.c` | `mce_barrier_dec` | 12-17 | D0 | D0 | Zero callers in tree `r44`. |
| `xen/arch/x86/cpu/mcheck/barrier.c` | `mce_barrier_enter` | 19-35 | D0 | D0 | Called only from `mcheck_cmn_handler` (`mce.c:497,505,531`), `mce_softirq` (`mce.c:1838,1853`), and unused `mce_barrier` (`barrier.c:57`); hardware `#MC` / dom0 `do_mca` only. |
| `xen/arch/x86/cpu/mcheck/barrier.c` | `mce_barrier_exit` | 37-53 | D0 | D0 | Called only from `mcheck_cmn_handler` (`mce.c:500,528,538`), `mce_softirq` (`mce.c:1856,1884`), and unused `mce_barrier` (`barrier.c:58`); hardware `#MC` / dom0 `do_mca` only. |
| `xen/arch/x86/cpu/mcheck/barrier.c` | `mce_barrier` | 55-59 | D0 | D0 | Zero callers in tree `r44`. |
| `xen/arch/x86/cpu/mcheck/intel-nonfatal.c` | `mce_checkregs` | 22-60 | D0 | D0 | Called via `on_each_cpu` from CPU 0 polling timer `mce_work_fn` (`intel-nonfatal.c:64`); reads only hardware or dom0-interposed MCA MSRs. |
| `xen/arch/x86/cpu/mcheck/intel-nonfatal.c` | `mce_work_fn` | 62-80 | D0 | D0 | CPU 0 timer callback registered at boot (`intel-nonfatal.c:84`); no guest path. |
| `xen/arch/x86/cpu/mcheck/intel-nonfatal.c` | `intel_nonfatal_mcheck_init` | 82-86 | D0 | D0 (boot only) | `__init` function called once at boot by `__initcall(init_nonfatal_mce_checker)` (`non-fatal.c:37`); non-G. |
| `xen/arch/x86/cpu/mcheck/mcaction.c` | `mci_action_add_pageoffline` | 8-28 | D0 | D0 | Static helper called only by `mc_memerr_dhandler` (`mcaction.c:61`); hardware `#MC` / dom0 `do_mca` only. |
| `xen/arch/x86/cpu/mcheck/mcaction.c` | `mc_memerr_dhandler` | 31-146 | D0 | D0 | Called only via `intel_memerr_dhandler` (`mce_intel.c:274`) from `mce_softirq`; hardware `#MC` or dom0 `XSM_PRIV` `do_mca` only (`code-note` lead filed, not security). |
| `xen/arch/x86/cpu/mcheck/mce-apei.c` | `apei_write_mce` | 56-89 | D0 | D0 | Called only by `x86_mcinfo_apei_save` (`mce.c:890`) during fatal MCE panic (`is_mc_panic`); hardware `#MC` / dom0 `do_mca` only. |
| `xen/arch/x86/cpu/mcheck/mce-apei.c` | `apei_read_mce` | 93-116 | D0 | D0 (not-built) | Guarded by `#ifndef NDEBUG` (`mce-apei.c:91`); not built under Qubes release config and zero callers. |
| `xen/arch/x86/cpu/mcheck/mce-apei.c` | `apei_check_mce` | 119-122 | D0 | D0 (not-built) | Guarded by `#ifndef NDEBUG` (`mce-apei.c:91`); not built under Qubes release config and zero callers. |
| `xen/arch/x86/cpu/mcheck/mce-apei.c` | `apei_clear_mce` | 124-127 | D0 | D0 (not-built) | Guarded by `#ifndef NDEBUG` (`mce-apei.c:91`); not built under Qubes release config and zero callers. |
