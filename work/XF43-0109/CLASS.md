# Class Changes for Chunk X43-0109

Chunk: `X43-0109` (`r43`, `xen/arch/x86/include/asm/mach-generic/mach_apic.h:1-77`)
Setup class: `BOOT`
Class changes: `2` (`BOOT -> D0`: 2; moved to `G`: 0)

## Reclassified functions

### 1. `apic_id_registered` (`mach_apic.h:51-55`): `BOOT` -> `D0`
Not guest-reachable (`G`), but reachable post-boot from dom0 (not strictly boot-only):
- `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:228`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain(current->domain)`):
  - `XENPF_cpu_online` (`platform_hypercall.c:686`) -> `cpu_up_helper()` (`xen/arch/x86/smp.c:419`) -> `cpu_up()` (`xen/common/cpu.c:150`) -> `__cpu_up()` (`xen/arch/x86/smpboot.c:1393`) -> `do_boot_cpu()` -> AP SIPI -> `start_secondary()` (`smpboot.c:316`) -> `smp_callin()` (`smpboot.c:189`) -> `setup_local_APIC(false)` (`xen/arch/x86/apic.c:497`) -> `apic_id_registered()`.
  - `XENPF_core_parking` / `XEN_CORE_PARKING_SET` (`platform_hypercall.c:735`) -> `core_parking_helper()` -> `xen/common/core_parking.c:200` -> `cpu_up()` -> ... -> `apic_id_registered()`.
  - `XENPF_enter_acpi_sleep` (`platform_hypercall.c:460`) -> `acpi_enter_sleep()` -> `enter_state()` (`xen/arch/x86/acpi/power.c:327`) -> `enable_nonboot_cpus()` (`xen/common/cpu.c:234`) -> `cpu_up()` -> ... -> `apic_id_registered()`.
- `do_sysctl()` (`xen/common/sysctl.c:44`, gated by `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain(current->domain)`):
  - `XEN_SYSCTL_cpu_hotplug` (`XEN_SYSCTL_CPU_HOTPLUG_ONLINE` and `XEN_SYSCTL_CPU_HOTPLUG_SMT_ENABLE`, `xen/arch/x86/sysctl.c:67, 126`) -> `cpu_up_helper()` -> `cpu_up()` -> ... -> `apic_id_registered()`.
- Note: `pv_shim_cpu_up()` (`xen/common/domain.c:1871`) is compiled out because `CONFIG_PV_SHIM` is not set in `xen/.config`.

### 2. `set_apicid` (`mach_apic.h:72-75`): `BOOT` -> `D0`
Not guest-reachable (`G`), but reachable post-boot from dom0 (not strictly boot-only):
- `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:228`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain(current->domain)`):
  - `XENPF_cpu_hotadd` (`platform_hypercall.c:718`) -> `cpu_add()` (`xen/arch/x86/smpboot.c:1351`) -> `mp_register_lapic()` (`xen/arch/x86/mpparse.c:817`) -> `MP_processor_info_x()` (`xen/arch/x86/mpparse.c:164`) -> `set_apicid(apicid, &phys_cpu_present_map)`.

## Functions remaining `BOOT` (5)
- `enable_apic_mode` (`mach_apic.h:27-31`): called only from `__init connect_bsp_APIC()` (`xen/arch/x86/apic.c:232`).
- `multi_timer_check` (`mach_apic.h:37-40`): called only from `__init setup_IO_APIC_irqs()` (`xen/arch/x86/io_apic.c:1091`).
- `ioapic_phys_id_map` (`mach_apic.h:57-60`): called only from `__init setup_ioapic_ids_from_mpc()` (`io_apic.c:1474`) and `__init io_apic_get_unique_id()` (`io_apic.c:2221`).
- `check_apicid_used` (`mach_apic.h:62-65`): called only from `__init setup_ioapic_ids_from_mpc()` (`io_apic.c:1503`) and `__init io_apic_get_unique_id()` (`io_apic.c:2237, 2240`).
- `check_apicid_present` (`mach_apic.h:67-70`): called only from `__init smp_prepare_cpus()` (`xen/arch/x86/smpboot.c:1214`).

## Non-function preprocessor macros note
Lines 10-25 define preprocessor macros (`INT_DELIVERY_MODE`, `INT_DEST_MODE`, `TARGET_CPUS`, `init_apic_ldr`, `cpu_mask_to_apicid`, `vector_allocation_cpumask`) that are expanded inside G-class files (`xen/arch/x86/irq.c` and `xen/arch/x86/msi.c`). They are not functions in `chunks/X43-0109.tsv`, were reviewed in full, contain no defects, and were moved to `xen/arch/x86/include/asm/genapic.h` in upstream commit `5eb9c14324`.
