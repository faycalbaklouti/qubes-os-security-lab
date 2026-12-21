# Class check for X44-0349 (`xen/common/efi/boot.c:1-1428`)

No class changes (`0` functions moved). All 41 functions in chunk `X44-0349` remain class `BOOT`.

## Justification

- Every function in `xen/common/efi/boot.c:1-1428` is annotated `__init` (`.init.text` is freed after boot before any guest runs). Forty are `static`; the sole non-static function, `blexit()` (`boot.c:802`), is `void __init noreturn` and called only from early EFI boot routines (`boot.c`, `xen/arch/x86/efi/efi-boot.h`, `xen/common/efi/ebmalloc.c:35`, `xen/common/efi/pe.c:93`).
- All 41 functions are reachable solely through two early UEFI boot entry points: `efi_start()` (`xen/arch/x86/xen.lds.S:22`, `boot.c:1431`) and `efi_multiboot2()` (`xen/arch/x86/efi/efi-boot.h:824`, called by `efi_multiboot2_prelude()` in `xen/arch/x86/efi/mbi2.c:63`).
- Inputs come exclusively from UEFI firmware tables/protocols, boot media configuration/images, or bootloader command-line data, all trusted under the threat model.
- Globals populated here and later queried at runtime (`efi_pci_roms`, `efi_boot_max_var_*`, `efi_apple_properties_*` via `efi_get_info()` in `xen/common/efi/runtime.c:217`) are exposed only through `do_platform_op(XENPF_firmware_info)` gated by `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:254`, dom0 only under Qubes defaults).
