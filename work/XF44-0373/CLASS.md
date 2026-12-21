# Class Check: X44-0373

No class changes (0 of 18 functions moved). All 18 functions in chunk X44-0373 remain `BOOT`.

## Verification Summary

- `xen/drivers/acpi/tables/tbfadt.c` (5 functions: `acpi_tb_init_generic_address`, `acpi_tb_parse_fadt`, `acpi_tb_create_local_fadt`, `acpi_tb_convert_fadt`, `acpi_tb_validate_fadt`): compiled into `tbfadt.init.o` with zero runtime `.text`/`.data`/`.bss`. All functions are `__init` (or `static inline` called only from `__init` `acpi_tb_convert_fadt`), invoked solely via `acpi_boot_table_init()` -> `acpi_table_init()` -> `acpi_initialize_tables()` -> `acpi_tb_parse_root_table()` during `__start_xen()`, and freed by `init_done()` before dom0 or any guest runs.
- `xen/drivers/acpi/tables/tbinstal.c` (2 functions: `acpi_tb_verify_table`, `acpi_tb_resize_root_table_list`): compiled into `tbinstal.init.o` with zero runtime `.text`/`.data`/`.bss`. Both are `__init`, called only from `__init` table setup/lookup paths during `__start_xen()`, and freed before any domain runs.
- `xen/drivers/acpi/tables/tbxface.c` (4 functions: `acpi_allocate_root_table`, `acpi_initialize_tables`, `acpi_get_table`, `acpi_get_table_phys`): compiled into `tbxface.init.o` with zero runtime `.text`/`.data`/`.bss`. Every x86 caller (`acpi_table_init`, `acpi_table_parse`, `acpi_table_parse_entries`, `acpi_table_get_entry_madt`, `check_multiple_madt`, `pvh_setup_acpi_madt`, `erst_init`, `acpi_hest_init`, `acpi_dmar_init`, and their indirect callers in `arch/x86/setup.c`, `arch/x86/acpi/boot.c`, `arch/x86/srat.c`, `arch/x86/tboot.c`, `arch/x86/pci.c` -> `acpi_mmcfg_init`, `drivers/acpi/numa.c`, `drivers/passthrough/amd/iommu_acpi.c`, and `arch/x86/hvm/dom0_build.c`) is `__init` and runs strictly during `__start_xen()`.
- `xen/drivers/acpi/tables/tbutils.c` (7 functions): 6 functions (`acpi_tb_check_xsdt`, `acpi_tb_print_table_header`, `acpi_tb_verify_checksum`, `acpi_tb_install_table`, `acpi_tb_get_root_table_entry`, `acpi_tb_parse_root_table`) are `__init` and run only during `__start_xen()`. The 7th function, `acpi_tb_checksum`, is not annotated `__init`, so it remains in `.text`, but every caller in the x86 build is `__init`:
  - `acpi_tb_verify_checksum` (`xen/drivers/acpi/tables/tbutils.c:184`, `__init`)
  - `acpi_tb_validate_rsdp` (`xen/drivers/acpi/tables/tbxfroot.c:86,93`, `__init`)
  - `get_supported_ivhd_type` (`xen/drivers/passthrough/amd/iommu_acpi.c:1312`, `__init`)
  - `pvh_setup_acpi_madt`, `pvh_setup_acpi_xsdt`, `pvh_setup_acpi` (`xen/arch/x86/hvm/dom0_build.c:968,1156,1269,1271`, all `__init` under `dom0_construct_pvh` -> `construct_dom0` -> `create_dom0` -> `__start_xen`)

No guest, stub domain, driver domain, hypercall, xenstore value, device model request, or guest-filled buffer passed through dom0 reaches any of these 18 functions.
