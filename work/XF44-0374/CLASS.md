# Reachability Class Check — Chunk X44-0374 (`xen/drivers/acpi/tables/tbxfroot.c:1-272`)

**Class changes:** `0` (no functions moved from `BOOT` to `G` or `D0`).

All 3 functions in chunk `X44-0374` (`xen/drivers/acpi/tables/tbxfroot.c:1-272`, tree `r44`) remain class `BOOT` under Qubes OS defaults (`# CONFIG_XSM is not set` -> dummy policy in `xen/include/xsm/dummy.h`, `CONFIG_ACPI=y`, `CONFIG_ACPI_LEGACY_TABLES_LOOKUP=y`, AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough).

## Build and Lifetime Verification

- `xen/drivers/acpi/tables/Makefile:5` builds `tbxfroot.c` exclusively as `obj-bin-y += tbxfroot.init.o`.
- Every function in `tbxfroot.c` carries `__init` (`tbxfroot.c:66,120,233`), and `xen/Rules.mk` compiles `*.init.o` with `-DINIT_SECTIONS_ONLY`, enforces empty `.text` / `.data` / `.bss` sections, and renames `.rodata*` to `.init.rodata*`.
- At the end of hypervisor bootstrap, `init_done()` (`xen/arch/x86/setup.c:832-872`) zeroes, unmaps (`destroy_xen_mappings`), and returns `.init` pages to the Xen heap (`init_xenheap_pages`), before dom0 executes in active state and before any untrusted qube, PV stub domain, or PCI-passthrough driver domain exists.

## Per-Function Class Verification

| Function | Lines | Setup Class | Final Class | Callers and Reachability Justification |
|---|---:|---|---|---|
| `acpi_tb_validate_rsdp` | 66-98 | `BOOT` | `BOOT` (unchanged) | `static __init` helper called only by `acpi_tb_scan_memory_for_rsdp()` (`tbxfroot.c:251`). Unreachable post-boot and unreachable by any guest, stub domain, or driver domain. |
| `acpi_find_root_pointer` | 120-219 | `BOOT` | `BOOT` (unchanged) | `__init` function called across the entire Xen tree exclusively by `acpi_os_get_root_pointer()` (`xen/drivers/acpi/osl.c:68`), and only when `rsdp_hint == 0`, `!efi_enabled(EFI_BOOT)`, and `IS_ENABLED(CONFIG_ACPI_LEGACY_TABLES_LOOKUP)`. Reads only trusted host BIOS memory (`0x40E` BDA EBDA segment word, 1 KiB EBDA window, and `0xE0000..0xFFFFF` upper BIOS window). |
| `acpi_tb_scan_memory_for_rsdp` | 233-272 | `BOOT` | `BOOT` (unchanged) | `static __init` helper called only by `acpi_find_root_pointer()` (`tbxfroot.c:167,200`). Unreachable post-boot and unreachable by any guest, stub domain, or driver domain. |

## Full Caller Chain to `acpi_os_get_root_pointer()`

All callers of `acpi_os_get_root_pointer()` (`xen/drivers/acpi/osl.c:50`, itself `__init`) run during `__start_xen()` prior to `init_done()`:

1. **Early host ACPI table initialization:**
   `__start_xen()` (`xen/arch/x86/setup.c:1708,1902`) -> `acpi_boot_table_init()` (`xen/arch/x86/acpi/boot.c:714,728`) -> `acpi_table_init()` (`xen/drivers/acpi/tables.c:463,467`) -> `acpi_initialize_tables()` (`xen/drivers/acpi/tables/tbxface.c:103,138`) -> `acpi_os_get_root_pointer()`.
2. **PVH dom0 ACPI table construction:**
   `__start_xen()` (`xen/arch/x86/setup.c:2212`) -> `create_dom0()` (`setup.c:1122`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:643`) -> `dom0_construct_pvh()` (`xen/arch/x86/hvm/dom0_build.c:1334,1396`) -> `pvh_setup_acpi()` (`hvm/dom0_build.c:1185,1251,1256`) and `pvh_setup_acpi_xsdt()` (`hvm/dom0_build.c:1062,1105`) -> `acpi_os_get_root_pointer()`.
3. **ARM dom0 ACPI build (`NB` on Qubes x86):**
   `xen/arch/arm/acpi/domain_build.c:220,276,461` (also `__init` dom0 construction only, and ARM does not select `CONFIG_ACPI_LEGACY_TABLES_LOOKUP`).

No hypercall, xenstore value, device-model request, or dom0 runtime buffer reaches `tbxfroot.c`.

## Moved Functions

None (`0` functions moved).
