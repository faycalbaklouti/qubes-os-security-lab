# Reachability Class Check — X43-0110

Chunk `X43-0110` (`r43`, Xen 4.19.6 + qubes-vmm-xen `release4.3` queue rel 9, `xen/arch/x86/percpu.c:1-112`, 6 compiled functions) was initially classed `BOOT` by the setup lane.

Class verification under Qubes OS defaults (`CONFIG_XSM` unset so `xen/include/xsm/dummy.h` governs hypercalls; `CONFIG_PV_SHIM` unset so `pv_shim` expands to `0` in `xen/arch/x86/include/asm/pv/shim.h:19`; AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough):
- **0 functions moved to `G`:** No HVM/PVH qube, stub domain, or driver domain can reach any function in `xen/arch/x86/percpu.c`, directly or through data dom0 passes on.
- **4 functions moved `BOOT -> D0`:** `init_percpu_area`, `_free_percpu_area`, `free_percpu_area`, `cpu_percpu_callback` (all four execute at runtime via dom0-only physical CPU hotplug, core parking, and ACPI S3 suspend/resume hypercalls, in addition to SMP boot).
- **2 functions stay in `BOOT`:** `percpu_init_areas` (`__init`, called once from `__start_xen` at `xen/arch/x86/setup.c:994`) and `percpu_presmp_init` (`__init` `presmp_initcall`, called once from `do_presmp_initcalls` at `xen/arch/x86/setup.c:1964`).

## Why No Function Moves to `G`

Every runtime path into `xen/arch/x86/percpu.c` goes through `cpu_chain` notifier dispatches in `xen/common/cpu.c` (`cpu_up`, `cpu_down`, `enable_nonboot_cpus`):
1. `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:218`) enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `:229`, which under `!CONFIG_XSM` (`xen/include/xsm/dummy.h:99,611`) requires `is_control_domain(current->domain)` (dom0 only) before reaching `XENPF_cpu_online` (`:686`), `XENPF_cpu_offline` (`:713`), `XENPF_core_parking` (`:740`), or `XENPF_enter_acpi_sleep` (`:460`).
2. `do_sysctl()` (`xen/common/sysctl.c:31`) enforces `xsm_sysctl(XSM_PRIV, op)` at `:44`, which under `!CONFIG_XSM` (`xen/include/xsm/dummy.h:99,175`) requires `is_control_domain(current->domain)` (dom0 only) before reaching `arch_do_sysctl()` `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:67-68,115-131`).
3. `common_vcpu_op()` (`xen/common/domain.c:1870,1907`) only routes `VCPUOP_up`/`VCPUOP_down` to `pv_shim_cpu_up()`/`pv_shim_cpu_down()` when `pv_shim` is non-zero; in Qubes `r43` `xen/.config`, `CONFIG_PV_SHIM` is not set, so `pv_shim` is constant `0` (`xen/arch/x86/include/asm/pv/shim.h:19`).
4. `CPU_REMOVE` has no emitter anywhere in the `r43` tree.
5. None of the dom0 physical CPU hotplug, core parking, or S3 suspend/resume hypercalls forward guest-controlled xenstore, device-model, or guest buffer values into `xen/arch/x86/percpu.c`.

## Functions Moved to Another Class (4)

### 1. `xen/arch/x86/percpu.c:init_percpu_area` (lines 26-40) — `BOOT -> D0`
- **Path:** `cpu_percpu_callback()` (`xen/arch/x86/percpu.c:75`, `CPU_UP_PREPARE`) <- `cpu_notifier_call_chain()` (`xen/common/cpu.c:165`) <- `cpu_up()` (`common/cpu.c:150`) <-
  - `do_platform_op()` (`XSM_PRIV`, `xen/arch/x86/platform_hypercall.c:229`): `XENPF_cpu_online` (`:686` -> `cpu_up_helper`), `XENPF_core_parking` (`:740` -> `core_parking_helper` -> `xen/common/core_parking.c:201`), `XENPF_enter_acpi_sleep` (`:460` -> `acpi_enter_sleep` -> `enter_state` -> `enable_nonboot_cpus` -> `common/cpu.c:234`);
  - `do_sysctl()` (`XSM_PRIV`, `xen/common/sysctl.c:44`) -> `arch_do_sysctl()` `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:67,126` -> `cpu_up_helper` / `smt_up_down_helper`);
  - Boot: `__start_xen()` (`xen/arch/x86/setup.c:1985`).

### 2. `xen/arch/x86/percpu.c:_free_percpu_area` (lines 48-56) — `BOOT -> D0`
- **Path:** RCU callback queued via `call_rcu(&info->rcu, _free_percpu_area)` in `free_percpu_area()` (`xen/arch/x86/percpu.c:63`) and invoked from `rcu_do_batch()` (`xen/common/rcupdate.c:307`) following any runtime `free_percpu_area()` call listed below.

### 3. `xen/arch/x86/percpu.c:free_percpu_area` (lines 58-64) — `BOOT -> D0`
- **Path:** `cpu_percpu_callback()` (`xen/arch/x86/percpu.c:81,85` on `CPU_UP_CANCELED`, `CPU_DEAD`, `CPU_RESUME_FAILED`, `CPU_REMOVE`) <- `cpu_notifier_call_chain()` <-
  - `cpu_down()` (`xen/common/cpu.c:137`) from `do_platform_op()` `XENPF_cpu_offline` (`platform_hypercall.c:713`), `XENPF_core_parking` (`platform_hypercall.c:740` -> `core_parking.c:186,206`), `do_sysctl()` `XEN_SYSCTL_cpu_hotplug` (`OFFLINE`/`SMT_DISABLE`, `arch/x86/sysctl.c:68,131`), or boot `__start_xen()` (`setup.c:1993`);
  - `cpu_up()` failure rollback `CPU_UP_CANCELED` (`common/cpu.c:181`) from the runtime dom0 `cpu_up()` callers above;
  - `enable_nonboot_cpus()` `CPU_RESUME_FAILED` (`common/cpu.c:245`) from `do_platform_op()` `XENPF_enter_acpi_sleep` (`platform_hypercall.c:460`).

### 4. `xen/arch/x86/percpu.c:cpu_percpu_callback` (lines 66-90) — `BOOT -> D0`
- **Path:** Registered once at boot via `register_cpu_notifier(&cpu_percpu_nfb)` (`xen/arch/x86/percpu.c:99`, priority 100) and invoked at runtime on every `cpu_chain` notification from `cpu_up()`, `cpu_down()`, and `enable_nonboot_cpus()` (`xen/common/cpu.c:137,165,181,245`) via the dom0 `XSM_PRIV` hypercalls listed above.
