# Class Check for Chunk X43-0115 (`xen/common/efi/boot.c:1-1260`, tree `r43`)

No functions were moved to another class. All 37 functions in `X43-0115` remain class `BOOT`.

## Justification

1. **All 37 functions are `__init` and freed before guests run:**
   - `xen/common/efi/efi-common.mk:1` builds `boot.c` as `boot.init.o`. Every function in lines 1-1260 carries `__init`, placing its code in `.init.text`, which `xen/arch/x86/setup.c:755` unmaps and frees after boot initialization completes.
2. **Call graph is strictly pre-`__start_xen()` UEFI boot:**
   - 36 of the 37 functions are `static __init` and callable only inside `xen/common/efi/boot.c` (and `xen/arch/x86/efi/efi-boot.h`, which `boot.c:703` `#include`s).
   - The sole non-static function in lines 1-1260 is `blexit()` (`void __init noreturn`, line 705), whose only external callers are `ebmalloc()` (`xen/common/efi/ebmalloc.c:35`, `__init`) and `pe_find_section()` (`xen/common/efi/pe.c:147`, `__init`), both reached only from `efi_start()` / `efi_multiboot2()`.
   - The only top-level entry points reaching any function in this chunk are:
     - `efi_start()` (`xen/arch/x86/xen.lds.S:19`, `ENTRY(efi_start)` — UEFI PE loader entry), and
     - `efi_multiboot2()` (`xen/arch/x86/boot/head.S:357` — GRUB2 Multiboot2 UEFI early x86 boot).
   - Both run during UEFI firmware boot before `__start_xen()`, before dom0 is constructed, and before any HVM/PVH qube, stub domain, or driver domain exists.
3. **Runtime consumers of initialized EFI globals are dom0-only:**
   - Persistent globals populated by `efi_init()`, `efi_tables()`, `setup_efi_pci()`, `efi_variables()`, `efi_get_apple_properties()`, and `efi_exit_boot()` (`efi_ct`, `efi_rs`, `efi_memmap`, `efi_fw_vendor`, `efi_pci_roms`, `efi_boot_max_var_*`, `efi_apple_properties_*`) are read post-boot only by `efi_get_info()` and `efi_runtime_call()` in `xen/common/efi/runtime.c`.
   - Those runtime functions are called solely from `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:427, 453`), which enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at line 229. Under Qubes defaults (`CONFIG_XSM` is not set), `xen/include/xsm/dummy.h:611` maps `XSM_PRIV` to dom0-only (`is_control_domain`).

Class changes: 0.
