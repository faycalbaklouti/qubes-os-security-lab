# Class Changes — X43-0105 (`xen/arch/x86/cpu/mwait-idle.c:1478-1930`, tree `r43`)

Initial chunk class: `BOOT`.
Class changes: 4 functions moved from `BOOT` to `D0`. 0 functions moved to `G`.

## Why no function in X43-0105 is `G`-class

Under Qubes OS 4.3 defaults (`CONFIG_XSM=n`, `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32=n`, `CONFIG_PV_SHIM` disabled):

- All runtime hypercall entry points reaching functions in this chunk pass through either `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:181`, `xsm_platform_op(XSM_PRIV, op->cmd)`) or `do_sysctl()` (`xen/common/sysctl.c:42`, `xsm_sysctl(XSM_PRIV, op)`).
- With `CONFIG_XSM=n`, `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:89-99`) permits only `is_control_domain(src)` (`d->is_privileged`, set via `CDF_privileged` exclusively for `dom0` and `DOMID_IDLE`, `xen/arch/x86/setup.c:923`). HVM/PVH qubes, PV stub domains, and PCI driver domains receive `-EPERM`.
- Dom0's `XENPF_set_processor_pminfo` (`XEN_PM_CX`) supplies host firmware ACPI `_CST`/FADT C-state tables, not guest-controlled data.
- `cpuidle_presmp_init()` (`presmp_initcall`) and `init_hpet()` (`init_platform_timer`) execute only during Xen host boot before dom0 starts.

## Functions moved from `BOOT` to `D0` (4)

### 1. `mwait_idle_state_table_from_acpi` (`xen/arch/x86/cpu/mwait-idle.c:1624-1674`): `BOOT` -> `D0`

Never runs at boot. Added by Qubes patch `0627-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` and invoked exclusively from the dom0 runtime hypercall path:
- `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:541`) / `compat_platform_op()` (`xen/arch/x86/x86_64/cpu_idle.c:110`) -> `XENPF_set_processor_pminfo` (`XEN_PM_CX`)
- -> `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1398`, `cpu_id == 0 && pm_idle_save == NULL`)
- -> `mwait_idle_init(&cpu_nfb, true)` (`xen/arch/x86/cpu/mwait-idle.c:1895`)
- -> `mwait_idle_probe(true)` (`xen/arch/x86/cpu/mwait-idle.c:1691`)
- -> `mwait_idle_state_table_from_acpi()`.

### 2. `mwait_idle_probe` (`xen/arch/x86/cpu/mwait-idle.c:1676-1777`): `BOOT` -> `D0`

Runs both at boot (`cpuidle_presmp_init` -> `mwait_idle_init(&cpu_nfb, false)`) and at runtime via the dom0 hypercall path added by Qubes patch `0627`:
- `do_platform_op()` / `compat_platform_op()` -> `XENPF_set_processor_pminfo` (`XEN_PM_CX`)
- -> `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1398`)
- -> `mwait_idle_init(&cpu_nfb, true)` (`xen/arch/x86/cpu/mwait-idle.c:1895`)
- -> `mwait_idle_probe(true)`.

### 3. `mwait_idle_cpu_init` (`xen/arch/x86/cpu/mwait-idle.c:1779-1881`): `BOOT` -> `D0`

Installed into `cpu_nfb.notifier_call` by `mwait_idle_init()` (`mwait-idle.c:1906`) and registered with `register_cpu_notifier(&cpu_nfb)` (`xen/arch/x86/acpi/cpu_idle.c:1719`). Reachable at runtime by dom0 via:
- `XENPF_set_processor_pminfo` (`XEN_PM_CX`) -> `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1404-1405`, direct `CPU_UP_PREPARE`/`CPU_ONLINE` loop across `for_each_present_cpu`)
- `cpu_up()` (`xen/common/cpu.c:150`) -> `cpu_notifier_call_chain()`, triggered by dom0 `XENPF_cpu_online` (`platform_hypercall.c:686`), `XENPF_core_parking` (`platform_hypercall.c:740`), `XEN_SYSCTL_set_smt` (`arch/x86/sysctl.c:67,126`), and S3 resume `XENPF_enter_acpi_sleep` (`acpi/power.c:327` -> `enable_nonboot_cpus`).

### 4. `mwait_idle_init` (`xen/arch/x86/cpu/mwait-idle.c:1883-1913`): `BOOT` -> `D0`

Runs both at boot (`cpuidle_presmp_init`, `cpu_idle.c:1716`, `from_acpi=false`) and at runtime via the dom0 hypercall path added by Qubes patch `0627`:
- `do_platform_op()` / `compat_platform_op()` -> `XENPF_set_processor_pminfo` (`XEN_PM_CX`)
- -> `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1398`)
- -> `mwait_idle_init(&cpu_nfb, true)`.

## Functions remaining `BOOT` (6)

- `sklh_idle_state_table_update` (`1485-1514`): `__init`, only via `mwait_idle_state_table_update` <- `mwait_idle_probe(false)` <- `cpuidle_presmp_init`.
- `skx_idle_state_table_update` (`1520-1544`): `__init`, only via `mwait_idle_state_table_update` <- `mwait_idle_probe(false)` <- `cpuidle_presmp_init`.
- `adl_idle_state_table_update` (`1549-1568`): `__init`, only via `mwait_idle_state_table_update` <- `mwait_idle_probe(false)` <- `cpuidle_presmp_init`.
- `spr_idle_state_table_update` (`1573-1589`): `__init`, only via `mwait_idle_state_table_update` <- `mwait_idle_probe(false)` <- `cpuidle_presmp_init`.
- `mwait_idle_state_table_update` (`1596-1622`): `__init`, guarded by `if (!from_acpi)` in `mwait_idle_probe` (`1773`), reachable only from `cpuidle_presmp_init`.
- `mwait_pc10_supported` (`1916-1930`): `__init`, only called from `__init init_hpet()` (`xen/arch/x86/time.c:558`) <- `__init init_platform_timer()` (`time.c:1035`).
