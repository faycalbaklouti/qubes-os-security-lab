# Class changes for X44-0328

Setup class: `BOOT` (`xen/arch/x86/desc.c:1-108`, 0 functions; `xen/arch/x86/dmi_scan.c:1-807`, 19 functions).

**Class changes:** `0` (no function moved to `G` or `D0`).

## Verification summary

1. **`xen/arch/x86/desc.c` (0 functions):**
   - Contains only static/global descriptor data: `boot_gdt[]` (`.data.page_aligned`, used on CPU 0 as `per_cpu(gdt, 0)` and copied as the per-CPU GDT template for APs in `cpu_smpboot_alloc()` at `xen/arch/x86/smpboot.c:1090`), `boot_compat_gdt[]` (compiled out under Qubes `# CONFIG_PV32 is not set`), and `const struct desc_ptr boot_gdtr` (loaded during CPU bringup/S3 wakeup in `x86_64.S:6`, `efi-boot.h:266`, `wakeup_prot.S:47`).
   - Although `boot_gdt` stays live as CPU 0's reserved GDT frame (`per_cpu(gdt_l1e, 0)` mapped supervisor-only via `__PAGE_HYPERVISOR_RW` into PV guest slot 14 at `xen/arch/x86/domain.c:2069`), `desc.c` defines zero functions and accepts no guest-controlled inputs. Remains `BOOT`.

2. **`xen/arch/x86/dmi_scan.c` (19 functions — all remain `BOOT`):**
   - Built as `arch/x86/dmi_scan.init.o` (`init-y`): every one of the 19 functions carries `__init`, all static state (`efi_*`, `instance`, `dmi_ident[]`, `dmi_blacklist[]`) is in `.init.data` / `.init.rodata`, and the Xen build enforces via `objdump -h` that `.text`, `.data`, and `.bss` sizes are `0x0`. All `.init` pages are zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:832-860`) before dom0 unpauses or any guest runs.
   - All 6 external entry points in `xen/include/xen/dmi.h` are called solely from boot-only `__init` paths:
     - `dmi_efi_get_table` (`231-256`): `efi_tables()` (`xen/common/efi/boot.c:1173`) <- `efi_start()` / `efi_multiboot2()` (pre-boot UEFI physical mode).
     - `dmi_get_table` (`258-317`): `reserve_dmi_region()` (`xen/arch/x86/e820.c:485`) <- `machine_specific_memory_setup()` <- `init_e820()` <- `__start_xen()` (`setup.c:1476`).
     - `dmi_scan_machine` (`689-696`): `__start_xen()` (`xen/arch/x86/setup.c:1961`).
     - `dmi_check_system` (`707-729`): `dmi_scan_machine()` (`dmi_scan.c:693`), `probe_bigsmp()` (`genapic/bigsmp.c:43` <- `generic_apic_probe()` at `setup.c:1991`), `check_enable_amd_mmconf_dmi()` (`mmconf-fam10h.c:199` <- `init_amd()` guarded by `c == &boot_cpu_data` <- `identify_cpu(&boot_cpu_data)` at `setup.c:2050`), and `__initcall` hooks `check_port80()` (`hvm/quirks.c:74`), `ioport_quirks_init()` (`ioport_emulate.c:96`), `reboot_init()` (`shutdown.c:518`) via `do_initcalls()` (`setup.c:2173`).
     - `dmi_get_date` (`749-799`): `acpi_mcfg_check_entry()` (`acpi_mmcfg.c:59`) and `pci_mmcfg_reject_broken()` (`mmconfig-shared.c:380`) <- `acpi_mmcfg_init()` <- `pci_setup()` (`setup.c:1978`).
     - `dmi_end_boot` (`801-807`): `__start_xen()` (`xen/arch/x86/setup.c:2225`).
   - All 13 `static __init` functions (`bt_ioremap`, `bt_iounmap`, `dmi_string`, `dmi_table`, `dmi_checksum`, `_dmi_iterate`, `dmi_iterate`, `dmi_efi_iterate`, `dmi_save_ident`, `ich10_bios_quirk`, `dmi_disable_acpi`, `force_acpi_ht`, `dmi_decode`) are invoked solely from those 6 boot-only entry points (directly or via `dmi_decode` / `dmi_blacklist[]` function pointers).
   - No HVM/PVH qube, stub domain, driver domain, or runtime dom0 path can reach any function in this chunk.
