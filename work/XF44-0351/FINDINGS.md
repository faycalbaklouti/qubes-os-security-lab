# Findings - X44-0351

No guest-, stub-domain-, or driver-domain-reachable security vulnerabilities were found in chunk `X44-0351` (`xen/common/efi/ebmalloc.c:1-74`, `xen/common/efi/efi.h:1-79`, `xen/common/efi/pe.c:1-102`, tree `r44`, 6 functions). Four functions remain `BOOT` (`__init`, discarded after boot) and two functions (`efi_boot_mem_unused`, `efi_memory_descriptor_len`) move `BOOT` -> `D0` because they have dom0-only post-boot `do_platform_op()` callers behind `xsm_platform_op(XSM_PRIV)`.

Two boot/firmware-only integer-wraparound memory-safety defects were found and are recorded below as `code-note` leads (not security issues under the Qubes OS threat model, where firmware, the bootloader, and dom0 are trusted).

---

## LEAD X44-0351-01 | xen/common/efi/ebmalloc.c:32 | code-note: ebmalloc() unsigned 64-bit wraparound in ROUNDUP(size) and ebmalloc_allocated addition bypasses static buffer limit

- **Category:** `code-note` (not security under the Qubes OS threat model; `BOOT`-only `__init` allocator running before `ExitBootServices()` on trusted bootloader/firmware inputs).
- **Path:**
  1. Direct UEFI boot: UEFI firmware -> `efi_start()` (`xen/common/efi/boot.c:1431,1728`) -> `efi_exit_boot()` (`boot.c:1353,1363`) -> `efi_arch_allocate_mmap_buffer()` (`xen/arch/x86/efi/efi-boot.h:224,226`) -> `ebmalloc(map_size)` (`xen/common/efi/ebmalloc.c:28-38`).
  2. Multiboot2 UEFI boot: `__efi64_mb2_start` (`xen/arch/x86/boot/head.S:275`) -> `efi_multiboot2_prelude()` (`xen/arch/x86/efi/mbi2.c:10,63`) -> `efi_multiboot2()` (`efi-boot.h:824,918`) -> `efi_exit_boot()` (`boot.c:1363`) -> `efi_arch_allocate_mmap_buffer()` -> `ebmalloc()`.
  3. Direct UEFI command-line / module string path: `efi_start()` -> `efi_arch_handle_cmdline()` (`efi-boot.h:329,332`) / `efi_arch_handle_module()` (`efi-boot.h:737,738`) -> `place_string()` (`efi-boot.h:122,132`) -> `ebmalloc(len1 + len2)`.
- **Defect description:**
  ```c
  /* xen/common/efi/ebmalloc.c:28-38 */
  void __init *ebmalloc(size_t size)
  {
      void *ptr = ebmalloc_mem + ebmalloc_allocated;

      ebmalloc_allocated += ROUNDUP(size, sizeof(void *));

      if ( ebmalloc_allocated > sizeof(ebmalloc_mem) )
          blexit(L"Out of static memory\r\n");

      return ptr;
  }
  ```
  `ebmalloc()` updates `ebmalloc_allocated` before comparing against `sizeof(ebmalloc_mem)` (1 MiB on x86_64) without checking for 64-bit unsigned wraparound in either step:
  1. `ROUNDUP(size, sizeof(void *))` (`((size) + 7) & ~7UL`, `xen/include/xen/macros.h:4`) wraps to `0` for `size > SIZE_MAX - 7`, leaving `ebmalloc_allocated` unchanged (`<= sizeof(ebmalloc_mem)`).
  2. `ebmalloc_allocated += ROUNDUP(size, sizeof(void *))` wraps modulo `2^64` when `ROUNDUP(size, 8) > ULONG_MAX - ebmalloc_allocated`; whenever the wrapped value is `<= sizeof(ebmalloc_mem)`, line 34 does not call `blexit()`, `ebmalloc()` returns a pointer inside the 1 MiB static BSS buffer `ebmalloc_mem` for an out-of-bounds allocation, and if the wrapped value is smaller than the prior offset, subsequent allocations overlap already-allocated memory.
  In `efi_exit_boot()` (`xen/common/efi/boot.c:1360-1363`), `info_size` and `efi_mdesc_size` come directly from UEFI `efi_bs->GetMemoryMap()` without checking return status or overflow on `info_size += 8 * efi_mdesc_size`, and the returned buffer is passed back to `GetMemoryMap()` with `efi_memmap_size = info_size`.
- **Preconditions (with Qubes defaults):**
  - Requires UEFI boot (`XEN_BUILD_EFI=y`, enabled in Qubes `r44`/`r43` builds) and a corrupt/malformed firmware `GetMemoryMap()` returning an extreme `info_size` or `efi_mdesc_size` near `2^64` (the `place_string()` caller cannot supply a `~2^64`-byte string in physical RAM).
  - Unreachable by any HVM/PVH qube, stub domain, or PCI driver domain; `.init.text` is freed before dom0 or any guest runs.
- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes` / 4.23-unstable): `xen/common/efi/ebmalloc.c` is byte-identical to `r44`. Last commit touching `ebmalloc()` in `git log -L 28,38:xen/common/efi/ebmalloc.c` is `8856a914bf` (2020-08-27, splitting `ebmalloc.c` out of `boot.c`). Note that upstream `xen-devel` archives in the tracker reference an unmerged patch series `[PATCH v5 3/3] x86/EFI: replace ebmalloc()` (Nov 2026) intending to remove `ebmalloc()` entirely.
  - `r43` (`/srv/lanes/xenwave/trees/r43/xen/common/efi/ebmalloc.c`): byte-identical to `r44`.
  - `xsa-history.tsv`: no XSAs touch `xen/common/efi/ebmalloc.c` (`-`).
  - Tracker (`/srv/qubes-lab/tracker`): no prior advisory, issue, or lead reports this wraparound in `ebmalloc()`.
- **Variant check (`xenidx.py`):**
  - Checked `similar r44:xen/common/efi/ebmalloc.c:ebmalloc` and query `"static bump allocator adding rounded up size before checking buffer limit"`. Top allocator hits checked: `xen/common/xmalloc_tlsf.c:_xmalloc()` (`:619-623`) explicitly guards alignment-padding wraparound with `if ( size < align - MEM_ALIGN ) return NULL;`.
- **Ratings:**
  - `defect: low` — genuine unsigned integer wraparound bypassing an allocator's bounds check, but requires an allocation size near `2^64` bytes.
  - `trigger under Qubes defaults: low` — `__init` boot/firmware-only path before `ExitBootServices()`, unreachable by any untrusted domain and implausible on working UEFI firmware.

---

## LEAD X44-0351-02 | xen/common/efi/pe.c:93 | code-note: pe_find_section() 32-bit unsigned overflow in sect->virtual_size + sect->rva bypasses image_size bounds check

- **Category:** `code-note` (not security under the Qubes OS threat model; `BOOT`-only `__init` PE parser invoked exclusively during `efi_start()` on Xen's own loaded `xen.efi` image).
- **Path:**
  1. Direct UEFI boot (`xen.efi` entry point `ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:22`): UEFI firmware -> `efi_start()` (`xen/common/efi/boot.c:1431`, obtaining `loaded_image` via `LOADED_IMAGE_PROTOCOL` at `:1459`) -> `read_section(loaded_image, ...)` (`boot.c:918`, called at `boot.c:1547` for `L"config"`, `:1605` for `L"kernel"`, `:1618` for `L"ramdisk"`, `:1629` for `L"xsm"`, and via `efi_arch_cfg_file_late()` at `xen/arch/x86/efi/efi-boot.h:301` <- `boot.c:1672` for `L"ucode"`) -> `pe_find_section(image->ImageBase, image->ImageSize, name, &file->size)` (`xen/common/efi/pe.c:55-102`).
- **Defect description:**
  ```c
  /* xen/common/efi/pe.c:93-99 */
  if ( image_size < sect->virtual_size + sect->rva )
      blexit(L"PE invalid section size + address");

  if ( size_out )
      *size_out = sect->virtual_size;

  return image + sect->rva;
  ```
  In `struct section_header` (`xen/include/efi/pe.h:223-226`), both `virtual_size` and `rva` have type `uint32_t`. The addition `sect->virtual_size + sect->rva` is evaluated in 32-bit unsigned arithmetic and wraps modulo `2^32` before widening to `UINTN` (`uint64_t`) for the comparison against `image_size`.
  When a PE section header has `sect->virtual_size + sect->rva >= 2^32` with the wrapped 32-bit sum `<= image_size`, the bounds check at line 93 is bypassed without calling `blexit()`. `pe_find_section()` writes the large 32-bit `sect->virtual_size` to `*size_out` and returns `image + sect->rva`, which can point outside `[image, image + image_size)` or extend past the end of `image`. Immediately afterward, `read_section()` (`xen/common/efi/boot.c:928-947`) reads `file->str[file->size - 1]` and copies `file->size` bytes via `memcpy()` for `.config` (`:931,941`), or passes the out-of-bounds pointer and size to `pre_parse(&cfg)` / `handle_file_info()` / boot module loading.
  (By contrast, `offset` in lines 66-83 has 64-bit type `UINTN`, so `mz->peaddr + sizeof(*pe) + pe->opt_hdr_size + pe->sections * sizeof(*sect)` is bounded by ~4.3 GiB and cannot wrap `UINTN` on x86_64.)
- **Preconditions (with Qubes defaults):**
  - Requires direct UEFI boot of `xen.efi` (`XEN_BUILD_EFI=y`, `efi_start()`) with a malformed PE section table inside `xen.efi` itself (GRUB Multiboot2 UEFI boot enters `efi_multiboot2()` and does not call `read_section()` or `pe_find_section()`).
  - Unreachable by any HVM/PVH qube, stub domain, or PCI driver domain; `pe.init.o` is freed after boot, and `xen.efi` / UEFI firmware are trusted under the Qubes OS threat model.
- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes` / 4.23-unstable): `xen/common/efi/pe.c` is byte-identical to `r44`; `git log -L 55,102:xen/common/efi/pe.c` shows commits `f7f42accbb` (2024-09-23, switching to generic `efi/pe.h` structs), `4cd66fb56d` (2024-04-16, magic checks), and `8a71d50ed4` (2020-10-02, initial import from systemd-boot), none fixing the 32-bit wrap at line 93.
  - `r43` (`/srv/lanes/xenwave/trees/r43/xen/common/efi/pe.c:146`): same defect (`if ( image_size < sect->VirtualSize + sect->VirtualAddress )` on `UINT32` fields).
  - `xsa-history.tsv`: no XSAs touch `xen/common/efi/pe.c` (`-`).
  - Tracker (`/srv/qubes-lab/tracker`): no prior advisory, issue, or lead mentions `pe_find_section`.
- **Variant check (`xenidx.py`):**
  - Checked `similar r44:xen/common/efi/pe.c:pe_find_section` and query `"32-bit unsigned offset plus size addition wrapping before bounds check against image or buffer size"`. Checked hits: `xen/arch/x86/hvm/dm.c:_raw_copy_from_guest_buf_offset()` (`:35-37`) properly guards `(offset_bytes + dst_bytes) < offset_bytes`; `xen/common/libelf/libelf-tools.c:elf_access_ok()` (`:55-66`) delegates to `elf_ptrval_in_range()` (64-bit range helper); `xen/common/efi/pe.c:pe_name_compare()` (`:34-53`) is bounded to 8 bytes with no overflow.
- **Ratings:**
  - `defect: medium` — clear 32-bit unsigned integer overflow in a bounds check that directly returns an out-of-bounds pointer and length to `read_section()`, which reads and copies the returned range.
  - `trigger under Qubes defaults: low` — boot-only `__init` code parsing Xen's own trusted `xen.efi` binary before `ExitBootServices()`, unreachable by any untrusted guest, stub domain, or driver domain.
