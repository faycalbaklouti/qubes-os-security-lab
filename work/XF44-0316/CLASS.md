# Class Check - X44-0316

- **Chunk:** `X44-0316` (`r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `BOOT`)
- **Files:** `xen/arch/x86/acpi/boot.c:1-765` (19 functions), `xen/arch/x86/acpi/lib.c:1-149` (5 functions), `xen/arch/x86/acpi/wakeup_prot.S:1-149` (2 functions)
- **Class changes:** `7` functions moved from `BOOT` to `D0` (`0` functions moved to `G`; `19` functions remain `BOOT`).

No function in chunk `X44-0316` is reachable by an untrusted attacker under the Qubes OS threat model (HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain), either directly or through data dom0/toolstack passes on. However, all 5 functions in `xen/arch/x86/acpi/lib.c` and both functions in `xen/arch/x86/acpi/wakeup_prot.S` execute post-boot at runtime (via dom0 `do_platform_op`/`compat_platform_op`, dom0 `do_vcpu_op`/`compat_vcpu_op`, or runtime ACPI power/idle paths matching the `D0` class used for `xen/arch/x86/acpi/power.c`, `xen/arch/x86/acpi/cpu_idle.c`, and `xen/drivers/cpufreq/cpufreq.c`), so those 7 functions are moved from `BOOT` to `D0`.

## Privilege gates verified (why 0 functions move to G)

1. **`do_platform_op` / `compat_platform_op` (`xen/arch/x86/platform_hypercall.c:242-256`, `xen/arch/x86/x86_64/platform_hypercall.c:51`):**
   - Immediately after copying the top-level `xen_platform_op` header and checking `XENPF_INTERFACE_VERSION`, line 254 enforces `xsm_platform_op(XSM_PRIV, op->cmd)`.
   - Under Qubes OS defaults (`# CONFIG_XSM is not set` in `xen/.config`), `xsm_platform_op()` (`xen/include/xsm/dummy.h:606-610`) calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`), which permits only `is_control_domain(current->domain)` (`evaluate_nospec(d->is_privileged)` at `xen/include/xen/sched.h:1164-1170`).
   - All HVM/PVH qubes, PV64 stub domains, and PCI-passthrough driver domains (`sys-net`, `sys-usb`) fail with `-EPERM` before `XENPF_enter_acpi_sleep` (`:502`), `XENPF_set_processor_pminfo` / `XEN_PM_PDC` (`:607`), or `XENPF_get_cpuinfo` (`:654`) is reached.
   - Grep across `tools/` confirms zero toolstack (`libxl`, `xenstored`, `qemu`) references to `XENPF_get_cpuinfo`, `XENPF_set_processor_pminfo`, `XEN_PM_PDC`, `XENPF_enter_acpi_sleep`, or `VCPUOP_get_physid`; these hypercalls are invoked solely by the dom0 Linux kernel for host CPU/ACPI power management.

2. **`do_vcpu_op(VCPUOP_get_physid)` / `compat_vcpu_op` (`xen/arch/x86/domain.c:1733-1751`, `xen/arch/x86/x86_64/domain.c:117-120`):**
   - Line 1738 enforces `if ( !is_hwdom_pinned_vcpu(v) ) break;`, where `is_hwdom_pinned_vcpu(v)` (`xen/include/xen/sched.h:1234-1238`) requires `is_hardware_domain(v->domain)` (`evaluate_nospec(d == hardware_domain)` at `sched.h:1155-1161`).
   - On Qubes OS, only dom0 is `hardware_domain`. No unprivileged qube, stub domain, or driver domain can pass this check.

3. **Runtime ACPI memory register helpers (`acpi_os_map_memory` / `acpi_os_unmap_memory`):**
   - Post-boot (`system_state >= SYS_STATE_boot`), `__acpi_map_table()` and `__acpi_unmap_table()` are reached via `acpi_os_map_memory()` / `acpi_os_unmap_memory()` (`xen/drivers/acpi/osl.c:83,99`) <- `acpi_os_read_memory()` / `acpi_os_write_memory()` (`osl.c:146,168,176,195`) <- `acpi_hw_low_level_read()` / `acpi_hw_low_level_write()` (`xen/drivers/acpi/hwregs.c:598,667`) from:
     - `acpi_hw_register_read()` / `acpi_hw_register_write()` <- `acpi_enter_sleep_state()` / `acpi_get_wake_status()` (`xen/arch/x86/acpi/power.c:391,397,477,482,485`) <- dom0 `XENPF_enter_acpi_sleep`;
     - `acpi_reboot()` (`xen/drivers/acpi/reboot.c:34`);
     - `acpi_get_register()` / `acpi_set_register()` <- `acpi_processor_idle()` (`xen/arch/x86/acpi/cpu_idle.c:552,554,835,854,1170`, hardware C-state idle path).
   - Every physical address and width (`8`/`16`/`32` bits -> `1`/`2`/`4` bytes) comes strictly from firmware ACPI FADT tables parsed at boot (`acpi_gbl_FADT` / `acpi_sinfo`), with zero guest-controlled inputs or state.

4. **`xen/arch/x86/acpi/boot.c` remains strictly `BOOT`:**
   - All 19 functions in `boot.c` carry `__init`, are invoked solely from `__start_xen()` (`xen/arch/x86/setup.c:1708,1902,1993`) during early boot on firmware ACPI tables before any domain is created, and have their `.init.text` freed before guests run.

## Functions moved to another class (`BOOT` -> `D0`, 7 functions)

| File | Function | Lines | Initial | Final | Path justifying move |
|---|---|---:|---|---|---|
| `xen/arch/x86/acpi/lib.c` | `__acpi_map_table` | 43-74 | `BOOT` | `D0` | Runs at early boot (`bt_ioremap`, boot ACPI table parsing) and post-boot via `acpi_os_map_memory` (`drivers/acpi/osl.c:83`) <- `acpi_os_{read,write}_memory` <- `acpi_hw_low_level_{read,write}` from dom0 `XENPF_enter_acpi_sleep` (`power.c`), `acpi_reboot` (`reboot.c`), and `acpi_processor_idle` (`cpu_idle.c`) on firmware FADT GAS addresses. |
| `xen/arch/x86/acpi/lib.c` | `__acpi_unmap_table` | 76-88 | `BOOT` | `D0` | Runs at early boot and post-boot via `acpi_os_unmap_memory` (`drivers/acpi/osl.c:99`) on the same runtime dom0/hardware ACPI register paths as `__acpi_map_table`. |
| `xen/arch/x86/acpi/lib.c` | `acpi_get_processor_id` | 90-102 | `BOOT` | `D0` | Runtime-only dom0 hypercall helper called by `do_platform_op`/`compat_platform_op` `XENPF_get_cpuinfo` (`arch/x86/platform_hypercall.c:654`, behind `xsm_platform_op(XSM_PRIV)`) and `do_vcpu_op`/`compat_vcpu_op` `VCPUOP_get_physid` (`arch/x86/domain.c:1743`, behind `is_hwdom_pinned_vcpu(v)`). |
| `xen/arch/x86/acpi/lib.c` | `get_mwait_ecx` | 104-107 | `BOOT` | `D0` | Runtime-only IPI callback invoked via `on_selected_cpus()` from `arch_acpi_set_pdc_bits` (`lib.c:140`) <- `acpi_set_pdc_bits` (`drivers/cpufreq/cpufreq.c:706`) <- dom0 `do_platform_op`/`compat_platform_op` `XENPF_set_processor_pminfo` `XEN_PM_PDC` (`platform_hypercall.c:607`, behind `xsm_platform_op(XSM_PRIV)`). |
| `xen/arch/x86/acpi/lib.c` | `arch_acpi_set_pdc_bits` | 109-149 | `BOOT` | `D0` | Runtime-only dom0 hypercall helper called by `acpi_set_pdc_bits` (`drivers/cpufreq/cpufreq.c:706`) <- dom0 `do_platform_op`/`compat_platform_op` `XENPF_set_processor_pminfo` `XEN_PM_PDC` (`platform_hypercall.c:607`, behind `xsm_platform_op(XSM_PRIV)`). |
| `xen/arch/x86/acpi/wakeup_prot.S` | `do_suspend_lowlevel` | 11-137 | `BOOT` | `D0` | Runtime-only ACPI S3 suspend entry called by `enter_state(ACPI_STATE_S3)` (`arch/x86/acpi/power.c:237`) <- `enter_state_helper` (`power.c:323`) <- `acpi_enter_sleep` (`power.c:381`) <- dom0 `do_platform_op`/`compat_platform_op` `XENPF_enter_acpi_sleep` (`platform_hypercall.c:502`, behind `xsm_platform_op(XSM_PRIV)`). |
| `xen/arch/x86/acpi/wakeup_prot.S` | `s3_resume` | 47-137 | `BOOT` | `D0` | Runtime-only ACPI S3 resume entry jumped to from `wakeup_64` (`arch/x86/boot/wakeup.S:174-175`), returning to `enter_state()` (`power.c:237`) during the dom0 `XENPF_enter_acpi_sleep` S3 suspend/resume cycle. |

## Functions remaining `BOOT` (19 functions, unchanged)

All 19 functions in `xen/arch/x86/acpi/boot.c` (`acpi_parse_madt`, `acpi_is_processor_usable`, `acpi_parse_x2apic`, `acpi_parse_lapic`, `acpi_parse_lapic_addr_ovr`, `acpi_parse_x2apic_nmi`, `acpi_parse_lapic_nmi`, `acpi_parse_ioapic`, `acpi_parse_int_src_ovr`, `acpi_parse_nmi_src`, `acpi_parse_hpet`, `acpi_invalidate_bgrt`, `acpi_fadt_parse_sleep_info`, `acpi_parse_fadt`, `acpi_parse_madt_lapic_entries`, `acpi_parse_madt_ioapic_entries`, `acpi_process_madt`, `acpi_boot_table_init`, `acpi_boot_init`) are `__init` boot-only functions called exclusively from `__start_xen()` (`xen/arch/x86/setup.c:1708,1902,1993`) on firmware ACPI tables.
