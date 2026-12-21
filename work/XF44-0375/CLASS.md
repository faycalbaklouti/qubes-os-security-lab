# Class Verification: Chunk X44-0375

- **Chunk:** `X44-0375` (`r44`)
- **Assigned class:** `BOOT`
- **Verified class:** `BOOT`
- **Class changes:** `0` functions moved to another class.

## Summary

No function in `xen/drivers/acpi/utilities/utglobal.c:1-207` or `xen/drivers/acpi/utilities/utmisc.c:1-181` is reachable by an HVM qube, a PVH qube, a PV64 stub domain, a PCI-passthrough driver domain, or post-boot `dom0` toolstack operations.

## Per-Function Reachability Check

1. `xen/drivers/acpi/utilities/utglobal.c:69-88` — `acpi_format_exception` (`built=yes`, `__init`)
   - Placed in `.init.text` (`const char *__init acpi_format_exception(acpi_status status)`).
   - On x86, called exclusively from `erst_init()` (`xen/drivers/acpi/apei/erst.c:797`, `__init`) and `acpi_hest_init()` (`xen/drivers/acpi/apei/hest.c:185`, `__init`), both invoked only from `acpi_boot_init()` (`xen/arch/x86/acpi/boot.c:758,760`, `__init`) -> `__start_xen()` (`xen/arch/x86/setup.c:1993`). (ARM-only callers in `xen/arch/arm/` are not built on x86.)
   - Freed by `free_init_memory()` before `dom0` or any unprivileged domain executes. Remains `BOOT`.

2. `xen/drivers/acpi/utilities/utglobal.c:195-205` — `acpi_ut_get_region_name` (`built=no`)
   - Guarded by `#ifdef ACPI_DEBUG_OUTPUT` (`utglobal.c:168`). `ACPI_DEBUG_OUTPUT` is only defined in `xen/include/acpi/platform/acenv.h` under standalone ACPICA user-space macros (`ACPI_ASL_COMPILER`, `ACPI_DASM_APP`, `ACPI_FULL_DEBUG`, `ACPI_EXEC_APP`), none of which are defined in the Xen hypervisor build.
   - Its only textual references (`xen/drivers/acpi/hwregs.c:617,685`) sit inside `ACPI_DEBUG_PRINT(...)`, which expands to `do { } while(0)` when `ACPI_DEBUG_OUTPUT` is undefined (`xen/include/acpi/acmacros.h:632`). Not compiled into `xen-syms`. Remains `BOOT` (`not-built`).

3. `xen/drivers/acpi/utilities/utmisc.c:66-123` — `acpi_ut_validate_exception` (`built=yes`, `__init`)
   - `utmisc.c` is built as `obj-bin-y += utmisc.init.o` (`xen/drivers/acpi/utilities/Makefile:2`), where the build rule enforces zero non-init `.text`/`.data`/`.bss` sections and renames `.rodata*` to `.init.rodata*`.
   - Called solely from `acpi_format_exception()` (`utglobal.c:75`, `__init`). Freed before any domain runs. Remains `BOOT`.

4. `xen/drivers/acpi/utilities/utmisc.c:140-150` — `acpi_ut_error` (`built=yes`, `__init`)
   - Invoked solely through `#define ACPI_ERROR(plist) acpi_ut_error plist` (`xen/include/acpi/acmacros.h:442`).
   - Every caller in `xen/` is `__init`: `acpi_format_exception()` (`utglobal.c:80`), `acpi_tb_validate_fadt()` (`tbfadt.c:447,474`), `acpi_tb_resize_root_table_list()` (`tbinstal.c:117,128`), `acpi_tb_install_table()` (`tbutils.c:251,267`), `acpi_tb_parse_root_table()` (`tbutils.c:439`), and `acpi_find_root_pointer()` (`tbxfroot.c:134,159,191,217`), all reached only during `__start_xen()` early ACPI table initialization. Remains `BOOT`.

5. `xen/drivers/acpi/utilities/utmisc.c:153-164` — `acpi_ut_warning` (`built=yes`, `__init`)
   - Invoked solely through `#define ACPI_WARNING(plist) acpi_ut_warning plist` (`xen/include/acpi/acmacros.h:441`).
   - Every caller in `xen/` is `__init`: `acpi_tb_create_local_fadt()` (`tbfadt.c:237`), `acpi_tb_validate_fadt()` (`tbfadt.c:461`), `acpi_tb_verify_checksum()` (`tbutils.c:189`), `acpi_tb_get_root_table_entry()` (`tbutils.c:335`), and `acpi_tb_parse_root_table()` (`tbutils.c:420,482`), all reached only during `__start_xen()` early ACPI table parsing and verification (including boot-time `dom0` MADT construction in `pvh_setup_acpi_madt()` at `arch/x86/hvm/dom0_build.c:918`, also `__init`). Remains `BOOT`.

6. `xen/drivers/acpi/utilities/utmisc.c:167-181` — `acpi_ut_info` (`built=yes`, `__init`)
   - Invoked solely through `#define ACPI_INFO(plist) acpi_ut_info plist` (`xen/include/acpi/acmacros.h:440`).
   - Called only from `acpi_tb_print_table_header()` (`tbutils.c:133,140,153`, `__init`) during `__start_xen()` -> `acpi_boot_table_init()`. Remains `BOOT`.

## Non-Function Globals in `utglobal.c`

- `DEFINE_ACPI_GLOBALS` (`utglobal.c:44`) instantiates:
  - `acpi_gbl_exception_names_{env,pgm,tbl,aml,ctrl}[]` (`xen/include/acpi/acexcep.h:192-299`), marked `__initdata` and read only by `acpi_ut_validate_exception()` (`__init`).
  - `acpi_gbl_root_table_list`, `acpi_gbl_FADT`, `acpi_gbl_xpm1a_enable`, `acpi_gbl_xpm1b_enable`, and `acpi_gbl_reduced_hardware` (`xen/include/acpi/acglobal.h:73-86`), populated from firmware FADT/RSDT/XSDT tables during `__init` boot parsing (`tbfadt.c`, `tbutils.c`, `tbxface.c`).
  - `acpi_gbl_bit_register_info[ACPI_NUM_BITREG]` (`utglobal.c:96-166`, 22 static entries matching `ACPI_BITREG_MAX + 1 == 0x16`), read at runtime only by `acpi_hw_get_bit_register_info()` (`xen/drivers/acpi/hwregs.c:67-78`, bounds-checked via `if (register_id > ACPI_BITREG_MAX) return NULL;` and called with compile-time `ACPI_BITREG_*` constants from `xen/arch/x86/acpi/cpu_idle.c`).
- None of these globals exposes any function in `X44-0375` to guest or post-boot execution.
