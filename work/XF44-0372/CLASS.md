# Class Changes - X44-0372

The setup lane classed all three files in chunk `X44-0372` (`xen/drivers/acpi/numa.c`, `xen/drivers/acpi/osl.c`, `xen/drivers/acpi/tables.c`) as `BOOT`. Tracing every direct, macro-expanded, and transitive caller across `r44` confirms:

- **0 functions move to `G`.** No function in chunk `X44-0372` is reachable by an untrusted HVM or PVH qube, a PV stub domain, or a PCI-passthrough driver domain under Qubes OS defaults (`# CONFIG_XSM is not set`, so `XSM_PRIV` in `xen/include/xsm/dummy.h:97-100` restricts hypercall callers to `is_control_domain(current->domain)`, i.e., dom0 only).
- **6 functions in `xen/drivers/acpi/osl.c` move from `BOOT` to `D0`.** They are non-`__init` runtime helpers called directly by `D0`-class power-management, idle, cpufreq, reboot, and MCE/ERST code (`xen/drivers/acpi/hwregs.c`, `xen/drivers/acpi/reboot.c`, `xen/arch/x86/acpi/cpu_idle.c`, `xen/arch/x86/acpi/power.c`, `xen/arch/x86/acpi/cpufreq/acpi.c`, and `xen/drivers/acpi/apei/apei-io.c` from `xen/arch/x86/cpu/mcheck/mce-apei.c`).
- **22 functions remain `BOOT`** (all 8 in `numa.c`, 4 `__init` functions in `osl.c`, and all 10 in `tables.c`).

## Moved `BOOT` -> `D0` (6 functions)

1. **`xen/drivers/acpi/osl.c:acpi_os_map_memory` (lines 76-95)**
   - **Paths:**
     - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, `xsm_platform_op(XSM_PRIV, op->cmd)` -> dom0 only) -> `XENPF_enter_acpi_sleep` (`:502`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330`) -> `enter_state()` -> `acpi_enter_sleep_state()` / `acpi_get_wake_status()` -> `acpi_hw_register_{read,write}()` -> `acpi_hw_low_level_{read,write}()` (`xen/drivers/acpi/hwregs.c:598,667`) -> `acpi_os_{read,write}_memory()` (`osl.c:146,176`) -> `acpi_os_map_memory()`.
     - `do_platform_op()` (`XSM_PRIV`) -> `XENPF_set_processor_pminfo(XEN_PM_CX)` (`platform_hypercall.c:590`) -> `set_cx_pminfo()` -> `set_cx()` -> `check_cx()` (`xen/arch/x86/acpi/cpu_idle.c:1170`) -> `acpi_set_register()` -> `acpi_hw_register_{read,write}()` -> `acpi_hw_low_level_{read,write}()` -> `acpi_os_{read,write}_memory()` -> `acpi_os_map_memory()`.
     - Xen idle loop `acpi_processor_idle()` (`xen/arch/x86/acpi/cpu_idle.c:552,554,835,854`) -> `acpi_{get,set}_register()` -> `acpi_hw_register_{read,write}()` -> `acpi_hw_low_level_{read,write}()` -> `acpi_os_{read,write}_memory()` -> `acpi_os_map_memory()`.
     - `machine_restart()` (`xen/arch/x86/shutdown.c:614`, via dom0 `hwdom_shutdown`, keyhandler `reboot_machine`, or `panic()`) -> `acpi_reboot()` (`xen/drivers/acpi/reboot.c:34`) -> `acpi_hw_low_level_write()` -> `acpi_os_write_memory()` -> `acpi_os_map_memory()`.
   - **Why `D0`, not `G`:** Runtime callers are either gated by `XSM_PRIV` (dom0 only) or run in Xen's idle/reboot paths on firmware FADT register addresses with no guest-controlled inputs. (Also called at boot from `acpi_tb_*`, `acpi_fadt_parse_sleep_info`, and `pvh_setup_acpi*`.)

2. **`xen/drivers/acpi/osl.c:acpi_os_unmap_memory` (lines 97-104)**
   - **Paths:** Exact runtime callers paired with `acpi_os_map_memory()` via `acpi_os_read_memory()` (`osl.c:168`) and `acpi_os_write_memory()` (`osl.c:195`) from `acpi_hw_low_level_{read,write}()` (`hwregs.c:598,667`), reached by `do_platform_op()` (`XSM_PRIV`: `XENPF_enter_acpi_sleep`, `XENPF_set_processor_pminfo`), `acpi_processor_idle()`, and `acpi_reboot()`.
   - **Why `D0`, not `G`:** Same dom0/idle/reboot runtime paths with firmware FADT addresses and no guest-controlled input.

3. **`xen/drivers/acpi/osl.c:acpi_os_read_port` (lines 106-125)**
   - **Paths:**
     - `do_sysctl(XEN_SYSCTL_pm_op)` (`xen/common/sysctl.c:177`, `xsm_sysctl(XSM_PRIV, op)` -> dom0 only) -> `do_pm_op()`, `do_platform_op(XENPF_set_processor_pminfo)` (`XSM_PRIV`) -> `set_px_pminfo()`, and Xen's internal ondemand cpufreq governor timer (`cpufreq_ondemand.c`) -> `acpi_cpufreq_target()` / `get_cur_freq_on_cpu()` (`xen/arch/x86/acpi/cpufreq/acpi.c:218,316`) -> `get_cur_val()` -> `drv_read()` -> `do_drv_read()` (`acpi.c:109`) -> `acpi_os_read_port()`.
     - `do_platform_op()` (`XSM_PRIV`: `XENPF_enter_acpi_sleep`, `XENPF_set_processor_pminfo(XEN_PM_CX)`) and `acpi_processor_idle()` -> `acpi_hw_register_read()` / `acpi_hw_low_level_read()` (`hwregs.c:364,604`) -> `acpi_os_read_port()`.
     - Hardware MCE handler `mce.c:890` -> `apei_write_mce()` (`mce-apei.c:88`) -> `erst_write()` (and boot `erst_init()`) -> `apei_exec_*` -> `apei_read()` (`xen/drivers/acpi/apei/apei-io.c:303`) -> `acpi_os_read_port()`.
   - **Why `D0`, not `G`:** Every hypercall path enforces `XSM_PRIV` (dom0 only); cpufreq timer, idle loop, and MCE/ERST paths use exclusively dom0-configured (`set_px_pminfo`) or firmware (FADT/ERST) I/O port addresses and bit widths.

4. **`xen/drivers/acpi/osl.c:acpi_os_write_port` (lines 127-140)**
   - **Paths:**
     - `do_sysctl(XEN_SYSCTL_pm_op)` (`XSM_PRIV`), `set_px_pminfo()` (`XSM_PRIV`), and Xen's cpufreq governor timer -> `acpi_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/acpi.c:314`) -> `drv_write()` -> `do_drv_write()` (`acpi.c:132`) -> `acpi_os_write_port()`.
     - `do_platform_op()` (`XSM_PRIV`: `XENPF_enter_acpi_sleep`, `XENPF_set_processor_pminfo(XEN_PM_CX)`), `acpi_processor_idle()`, and `machine_restart()` -> `acpi_reboot()` -> `acpi_hw_register_write()` / `acpi_hw_low_level_write()` (`hwregs.c:532,673`) -> `acpi_os_write_port()`.
     - Hardware MCE (`mce.c:890 -> apei_write_mce -> erst_write`) and boot `erst_init()` -> `apei_write()` (`xen/drivers/acpi/apei/apei-io.c:322`) -> `acpi_os_write_port()`.
   - **Why `D0`, not `G`:** All ports, widths, and values originate from dom0 (`XSM_PRIV`) or firmware FADT/ERST; no guest controls any input.

5. **`xen/drivers/acpi/osl.c:acpi_os_read_memory` (lines 143-171)**
   - **Paths:** Sole direct caller is `acpi_hw_low_level_read()` (`xen/drivers/acpi/hwregs.c:598`) <- `acpi_hw_register_read()` <- `acpi_processor_idle()` (`cpu_idle.c:552,554,835,854`), `set_cx_pminfo()` (`platform_hypercall.c:590`, `XSM_PRIV`), and `acpi_enter_sleep()` (`platform_hypercall.c:502`, `XSM_PRIV`).
   - **Why `D0`, not `G`:** Runtime `D0` path matching `hwregs.c`, `cpu_idle.c`, and `power.c`; uses only firmware FADT register addresses behind `XSM_PRIV` or the idle loop.

6. **`xen/drivers/acpi/osl.c:acpi_os_write_memory` (lines 174-198)**
   - **Paths:** Sole direct caller is `acpi_hw_low_level_write()` (`xen/drivers/acpi/hwregs.c:667`) <- `acpi_hw_register_write()` / `acpi_reboot()` (`reboot.c:34`) <- `acpi_processor_idle()`, `set_cx_pminfo()` (`XSM_PRIV`), `acpi_enter_sleep()` (`XSM_PRIV`), and `machine_restart()`.
   - **Why `D0`, not `G`:** Runtime `D0` path matching `hwregs.c`, `reboot.c`, `cpu_idle.c`, and `power.c`; uses only firmware FADT register addresses with no guest-controlled input.

## Unchanged (`BOOT`, 22 functions)

- **`xen/drivers/acpi/numa.c` (8 functions):** `acpi_table_print_srat_entry`, `acpi_parse_slit`, `acpi_parse_x2apic_affinity`, `acpi_parse_processor_affinity`, `acpi_parse_memory_affinity`, `acpi_parse_srat`, `acpi_table_parse_srat`, `acpi_numa_init`. All 8 are `__init` (freed after boot) and called solely from `__start_xen()` (`xen/arch/x86/setup.c:1711,1904`) on firmware SRAT/SLIT tables.
- **`xen/drivers/acpi/osl.c` (4 `__init` functions):** `acpi_os_get_root_pointer`, `acpi_os_alloc_memory`, `acpi_os_zalloc_memory`, `acpi_os_free_memory`. All 4 are `__init` and invoked only during boot (`acpi_boot_table_init` in `SYS_STATE_early_boot` via `ACPI_ALLOCATE_ZEROED`/`ACPI_FREE`, and `pvh_setup_acpi*` during `create_dom0`).
- **`xen/drivers/acpi/tables.c` (10 functions):** `acpi_table_print_madt_entry`, `acpi_get_entry`, `acpi_table_get_entry_madt`, `acpi_parse_entries`, `acpi_table_parse_entries`, `acpi_table_parse_madt`, `acpi_table_parse`, `check_multiple_madt`, `acpi_table_init`, `acpi_parse_apic_instance`. All 10 are `__init` and invoked only during boot (`__start_xen`, `acpi_boot_table_init`, `acpi_numa_init`, `acpi_boot_init`, `pci_setup`, boot IOMMU ACPI init including `iov_enable_xt` guarded by `system_state < SYS_STATE_active`, PVH dom0 ACPI build, or boot `custom_param`); `acpi_table_get_entry_madt` and `acpi_get_entry` have zero callers on x86. Note that `acpi_table_parse` is called by `amd_iommu_*_acpi` in `G`-classed IOMMU files, but every one of those callers is `__init` or boot-only (`system_state < SYS_STATE_active`).
