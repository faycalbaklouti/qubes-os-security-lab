# Class Check - X44-0330

No class changes (`0` functions moved). All 27 functions across chunk `X44-0330` (`tree r44`) remain class `BOOT`.

## Per-file class verification

| File | Span | Functions | Setup class | Verified class | Reachability path under Qubes OS defaults |
|---|---|---:|---|---|---|
| `xen/arch/x86/efi/efi-boot.h` | 1-930 | 26 | BOOT | BOOT | Included exclusively by `xen/common/efi/boot.c:790` (compiled into `xen/arch/x86/efi/boot.init.o`). All 26 functions are marked `__init` (`.init.text`, unmapped/freed by `init_done()` at the end of `__start_xen()` before any domain executes). Twenty-five are `static __init` helpers called only from `efi_start()` (`xen/common/efi/boot.c:1431`, PE entry point `ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:22`) or from `efi_multiboot2()`. The sole non-static function `efi_multiboot2()` (`efi-boot.h:824`) is called only from `efi_multiboot2_prelude()` (`xen/arch/x86/efi/mbi2.c:63`). Outputs (`boot_edd_info`, `boot_mbr_signature`, `boot_edid_info`, `vga_console_info`, `e820_raw`, `mbi`/`mb_modules`) come strictly from UEFI firmware, the bootloader, `xen.cfg`, or build-time `.reloc`/trampoline tables; runtime exposure via `do_platform_op()` (`XENPF_firmware_info`, `XENPF_get_dom0_console` in `xen/arch/x86/platform_hypercall.c:386-468,921-933`) is gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:248`, dom0-only with `# CONFIG_XSM is not set`). |
| `xen/arch/x86/efi/mbi2.c` | 1-66 | 1 | BOOT | BOOT | Contains only `efi_multiboot2_prelude()` (`mbi2.c:10-66`), marked `asmlinkage __init` and compiled into `xen/arch/x86/efi/mbi2.init.o`. Its sole caller is `__efi64_mb2_start` (`xen/arch/x86/boot/head.S:275`), the Multiboot2 EFI64 bootloader entry point invoked once before `trampoline_setup` and `__start_xen()`. Receives only the Multiboot2 magic and `multiboot2_fixed_t` pointer from the trusted bootloader (e.g., GRUB2). |
| `xen/arch/x86/efi/relocs-dummy.S` | 1-10 | 0 | BOOT | BOOT | Link-time-only `.reloc` section placeholder and `VIRT_START`/`ALT_START` symbol definitions linked into intermediate passes of `xen.efi` (`xen/arch/x86/Makefile:173-209`, `xen/arch/x86/xen.lds.S:333-349`). Contains no executable code. |
| `xen/arch/x86/efi/relocs-empty.S` | 1-8 | 0 | BOOT | BOOT | Link-time-only empty `.reloc` section placeholder linked into the final pass of `xen.efi` (`xen/arch/x86/Makefile:200,232`) so GNU ld >= 2.46 does not mark `.reloc` discardable. Contains no executable code. |

## Verification of non-reachability

- **Direct hypercalls / traps / emulated accesses:** None. A tree-wide grep across `r44/xen/` and `xenidx.py callers` for all 27 function names confirms zero callers outside `xen/common/efi/boot.c`, `xen/arch/x86/efi/efi-boot.h`, `xen/arch/x86/efi/mbi2.c`, and `xen/arch/x86/boot/head.S:275`.
- **S3 resume / kexec / CPU hotplug:** None of the 27 functions is invoked during S3 resume, kexec, or CPU hotplug; all 27 live in `.init.text` and are discarded at the end of `__start_xen()`.
- **Indirect data from guests/stubdoms/driver domains:** None. Every input originates from UEFI firmware protocols (`EFI_BOOT_SERVICES`, `EFI_LOADED_IMAGE`, `EFI_BLOCK_IO_PROTOCOL`, `EFI_DEVICE_PATH_PROTOCOL`, `EFI_GRAPHICS_OUTPUT_PROTOCOL`, `EFI_EDID_*_PROTOCOL`), Multiboot2 bootloader tags, `xen.cfg`, host `CPUID`/`RDTSC`, or build-time `.reloc`/trampoline tables before dom0 or any guest domain exists.
