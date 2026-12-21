# Findings for X43-0106 (`xen/arch/x86/efi/efi-boot.h:1-924`)

All 26 functions in this chunk are `__init` early UEFI boot code (`BOOT` class; 0 functions moved to `G` or `D0`). No function in this chunk is reachable by an HVM/PVH qube, a stub domain, or a driver domain under Qubes OS defaults. One latent memory-safety bug in `edd_put_string()` is recorded below as a non-security `code-note`.

## LEAD X43-0106-01 | xen/arch/x86/efi/efi-boot.h:25 | code-note: edd_put_string() underflows size_t n to SIZE_MAX on exact-length input and under-pads by one byte

- **Kind:** `code-note` (not a security issue under the Qubes OS threat model; boot-only `__init` code with compile-time literal inputs).
- **Call path:**
  - Native UEFI PE loader: UEFI firmware -> `efi_start()` (`xen/common/efi/boot.c:1263`, `ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:19`) -> `efi_arch_edd()` (`xen/common/efi/boot.c:1545`) -> `edd_put_string()` (`xen/arch/x86/efi/efi-boot.h:418,429,436,441,446,451,454`) -> `xen/arch/x86/efi/efi-boot.h:25-31`.
  - Multiboot2 UEFI loader: GRUB2 -> `.Lefi_multiboot2_proto` (`xen/arch/x86/boot/head.S:357`) -> `efi_multiboot2()` (`xen/arch/x86/efi/efi-boot.h:901`) -> `efi_arch_edd()` -> `edd_put_string()` (`xen/arch/x86/efi/efi-boot.h:25-31`).
- **Defect (plain code terms):**
  ```c
  static void __init edd_put_string(u8 *dst, size_t n, const char *src)
  {
      while ( n-- && *src )
         *dst++ = *src++;
      if ( *src )
         PrintErrMesg(L"Internal error populating EDD info",
                      EFI_BUFFER_TOO_SMALL);
      while ( n-- )
         *dst++ = ' ';
  }
  #define edd_put_string(d, s) edd_put_string(d, ARRAY_SIZE(d), s)
  ```
  1. **Unbounded out-of-bounds write when `strlen(src) == n`:** After copying all `n` characters, `n` is `0` and `*src` is `'\0'`. The next evaluation of `while ( n-- && *src )` tests `n == 0` (terminating the loop) while post-decrementing unsigned `size_t n` to `SIZE_MAX`. Because `*src` is `'\0'`, the `if ( *src )` guard does not abort, and `while ( n-- ) *dst++ = ' ';` then writes `' '` past the end of `dst` for `SIZE_MAX` iterations.
  2. **Off-by-one under-padding when `strlen(src) < n`:** On the terminating check when `*src == '\0'`, `n--` still decrements `n` by 1. The padding loop therefore writes one space too few, leaving the final byte of `dst` zero (from `.bss`/trampoline zero-fill) instead of `' '` (e.g., `"PCI\0"` instead of `"PCI "` and `"ATAPI  \0"` instead of `"ATAPI   "`).
- **Preconditions (with Qubes defaults):**
  - Boot-only `__init` code executed once during UEFI boot before `__start_xen()`, dom0, or any guest exists; `.init` code is zeroed and unmapped in `init_done()` (`xen/arch/x86/setup.c:755-773`).
  - No optional Kconfig guards `edd_put_string()` or `efi_arch_edd()` (`built=yes` in `r43` and `r44`); UEFI boot via GRUB2 Multiboot2 (`efi_multiboot2`) is standard on Qubes OS 4.3 hardware.
  - All 7 callers in `efi_arch_edd()` pass compile-time string literals strictly shorter than `dst`: `"PCI"` (3 bytes) into `host_bus_type[4]`, and `"ATAPI"`, `"SCSI"`, `"FIBRE"`, `"1394"`, `"USB"`, `"I2O"` (3-5 bytes) into `interface_type[8]`. No current caller passes a string of length `== n`, so the `SIZE_MAX` out-of-bounds write is latent and does not trigger with the current call sites; only the off-by-one trailing NUL occurs on UEFI boot.
  - Neither dom0 nor any HVM/PVH qube, stub domain, or driver domain can reach `edd_put_string()` or control its inputs.
- **Duplicate search:**
  - Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` / 4.23-unstable): **already fixed upstream** in commit `a6bc1a68b0d00d656cf42aabb4d619c95b38fa90` ("x86/EFI: fix padding of EDD strings", 2026-11-10), which changes the copy loop to `for ( ; n && *src; --n )` and notes both the off-by-one padding and the `SIZE_MAX` wraparound on exact-length input.
  - `r44` (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/efi/efi-boot.h:31-40`, Xen 4.22.0-1): **still unfixed** (same `while ( n-- && *src )` loop).
  - `xsa-history.tsv`: no XSAs touch `xen/arch/x86/efi/efi-boot.h`.
  - Public tracker (`/srv/qubes-lab/tracker`): no existing entry for `edd_put_string` or `efi-boot.h`.
- **Variants checked:**
  - `xenidx.py similar r43:xen/arch/x86/efi/efi-boot.h:edd_put_string -k 10` (`place_string`, `wstrcpy`, `reloc.c:copy_string`, `s2w`, etc.) and `xenidx.py query --tree r43 "copy string with while n-- loop then pad remaining bytes with spaces" -k 10` (`reloc.c:copy_string`, `strlcpy.c:strlcpy`, `vsprintf.c:string`): verified none of those reuse a post-decremented counter in a second padding loop.
  - `grep -rnE 'while\s*\([^)]*--[^)]*&&'` across `xen/arch/x86/efi` and `xen/common/efi`: only hit is `efi-boot.h:25`.
- **Ratings:**
  - `defect: low` — clear latent memory-safety bug (unsigned `size_t` underflow to `SIZE_MAX` causing an unbounded OOB write on exact-length input) plus active off-by-one trailing-NUL padding in `boot_edd_info`, confined to `__init` boot code and already fixed upstream in `a6bc1a68b0`.
  - `trigger under Qubes defaults: low` — unreachable by any attacker domain (`__init` boot-only), and no existing caller passes `strlen(src) == n`, so the OOB write cannot trigger under Qubes defaults (only the benign off-by-one trailing NUL in `boot_edd_info` occurs).

## Non-lead boot-only code observations

The following minor non-memory-safety issues in `r43` `xen/arch/x86/efi/efi-boot.h` are noted for completeness and do not meet the lead bar (all are `__init` boot-only and do not cause OOB memory access):

1. `efi_arch_handle_module()` (`efi-boot.h:736`): `mb_modules[mbi.mods_count].mod_end = file->size;` silently truncates 64-bit `UINTN file->size` to 32-bit `u32` for modules >= 4 GiB. Fixed upstream in `f19e7f471e` ("x86/EFI: guard against oversized modules", 2026-11-09); unfixed in `r43` and `r44`. In `xen/arch/x86/setup.c`, `mod_end` is used only as a size bound (so truncation shrinks the range rather than reading/writing OOB), and FAT32 EFI System Partitions cannot store files >= 4 GiB.
2. `efi_arch_edd()` (`efi-boot.h:365,383,477,488`): when more than `EDD_INFO_MAX` (6) non-removable whole-disk `EFI_BLOCK_IO` handles exist, `boot_edd_info + boot_edd_info_nr` computes an out-of-bounds pointer value (never dereferenced because lines 374, 396, 415, and 423 guard dereferences); `u8 boot_edd_info_nr` wraps modulo 256 at 256 disks (overwriting slots `0..5` in bounds); and `sig->device = 0x80 + boot_edd_info_nr` at line 477 is off by 1 relative to `info->device` at line 376 because line 383 increments `boot_edd_info_nr` first.
3. `place_string()` (`efi-boot.h:129,150`): if called with an empty string `""` (e.g., an empty `options=` line in `xen.cfg`) when `*addr` is already non-zero, `*addr` is overwritten with `0`, dropping earlier command-line options.
4. `efi_arch_handle_cmdline()` (`efi-boot.h:324`) and `efi_arch_handle_module()` (`efi-boot.h:722`): the return value of `w2s()` is ignored on non-ASCII `CHAR16` characters (`> 0x7f`), leaving partially converted UTF-16 text (in `efi_arch_handle_module`, the original `CHAR16` `0x0000` terminator remains inside the copied buffer, so `strlen` in `place_string()` stays in bounds).
5. `efi_arch_cfg_file_late()` (`efi-boot.h:300`): loading `ucode` from an embedded PE section via `read_section()` returns before calling `microcode_set_module(mbi.mods_count)` (unlike the `read_file()` branch at line 308).
