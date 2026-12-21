# Findings - Chunk X43-0117 (`r43`, BOOT)

No guest-, stub-domain-, or driver-domain-reachable security vulnerabilities were found in chunk `X43-0117` (`xen/common/efi/efi.h:1-74`, `xen/common/efi/pe.c:1-156`, tree `r43`, 3 functions). One function (`efi_memory_descriptor_len`) moves `BOOT` -> `D0` because it is invoked post-boot by `efi_get_info()` behind `xsm_platform_op(XSM_PRIV)` (dom0 only); two functions (`pe_name_compare`, `pe_find_section`) remain `BOOT` (`__init`, built into `pe.init.o`, freed after boot).

One clear memory-safety defect in boot-only code is recorded below as a `code-note` (not a security vulnerability under the Qubes threat model).

## LEAD X43-0117-01 | xen/common/efi/pe.c:146 | code-note: pe_find_section() 32-bit unsigned overflow in sect->VirtualSize + sect->VirtualAddress bypasses image_size bounds check

- **Classification:** `code-note` (not security; boot/firmware only, unreachable from any guest, stub domain, driver domain, or dom0 runtime).
- **Path:**
  1. Direct UEFI boot of `xen.efi` (`ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:19`): UEFI firmware invokes `efi_start()` (`xen/common/efi/boot.c:1263`).
  2. `efi_start()` obtains `loaded_image` via `LOADED_IMAGE_PROTOCOL` (`boot.c:1292-1293`) and calls `read_section(loaded_image, ...)` (`boot.c:810-825`) at `boot.c:1390` (`L"config"`), `:1446` (`L"kernel"`), `:1453` (`L"ramdisk"`), `:1463` (`L"xsm"`), and via `efi_arch_cfg_file_late()` (`xen/arch/x86/efi/efi-boot.h:300` <- `boot.c:1505`) for `L"ucode"`.
  3. `read_section()` calls `pe_find_section(image->ImageBase, image->ImageSize, name, &file->size)` (`xen/common/efi/pe.c:105-156`).
- **Defect in code:**
  ```c
  /* xen/common/efi/pe.c:70-74 */
  struct PeSectionHeader {
      CHAR8   Name[8];
      UINT32  VirtualSize;
      UINT32  VirtualAddress;
  ...
  /* xen/common/efi/pe.c:146-152 */
          if ( image_size < sect->VirtualSize + sect->VirtualAddress )
              blexit(L"PE invalid section size + address");

          if ( size_out )
              *size_out = sect->VirtualSize;

          return image + sect->VirtualAddress;
  ```
  Both `sect->VirtualSize` and `sect->VirtualAddress` are `UINT32` (`uint32_t`, `xen/arch/x86/include/asm/x86_64/efibind.h:93`). In C, `sect->VirtualSize + sect->VirtualAddress` is computed in 32-bit unsigned arithmetic (wrapping modulo `2^32`) before the result is widened to 64-bit `UINTN` (`uint64_t`) for comparison against `image_size`. If a section header has `VirtualSize + VirtualAddress >= 2^32` with the wrapped 32-bit sum `<= image_size` (for example `VirtualAddress = 0xffffffffU` and `VirtualSize = 1U`, summing to `0`), the check at line 146 does not trigger `blexit()`. `pe_find_section()` writes `sect->VirtualSize` to `*size_out` and returns `image + sect->VirtualAddress`, pointing outside `[image, image + image_size)` or extending past `image + image_size`. Immediately afterward in `r43`, `read_section()` (`boot.c:820-822`) stores `file->ptr = ptr` and `file->size = sect->VirtualSize`; for `.config`, `efi_start()` (`boot.c:1411`) calls `pre_parse(&cfg)` (`boot.c:827-853`), which reads and zeroes control/whitespace/comment bytes across `[file->str, file->str + file->size)` in out-of-bounds physical memory; for `.kernel`/`.ramdisk`/`.xsm`/`.ucode`, `handle_file_info()` (`boot.c:729-743`) passes the out-of-bounds range to `efi_arch_handle_module()`.
  - Fix in plain terms: check `sect->VirtualAddress > image_size || sect->VirtualSize > image_size - sect->VirtualAddress` (or widen at least one operand to `UINTN` on 64-bit while also guarding against overflow).
- **Preconditions (with Qubes defaults):**
  - Requires direct UEFI boot of `xen.efi` (`XEN_BUILD_EFI=y`, entering `efi_start()`) with a malformed PE section table inside `xen.efi` itself. Under Qubes OS 4.3 defaults, UEFI boots Xen through GRUB2 Multiboot2 (`efi_multiboot2()`), which does not call `efi_start()`, `read_section()`, or `pe_find_section()`.
  - `pe.c` is compiled as `pe.init.o` (`xen/common/efi/efi-common.mk:1`) and its `__init` code is freed before dom0 or any guest starts.
  - Both UEFI firmware and `xen.efi` are trusted under the Qubes threat model; no guest, stub domain, or driver domain controls `loaded_image`.
- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, `dev-qubes` / 4.23-unstable, HEAD `119f9b8f47`): `xen/common/efi/pe.c:93` has the same 32-bit unsigned overflow (`if ( image_size < sect->virtual_size + sect->rva )`, where both fields are `uint32_t` in `xen/include/efi/pe.h:278-279`). `git log -- xen/common/efi/pe.c` shows only `f7f42accbb` (2024-09-23), `4cd66fb56d` (2024-04-16), and `8a71d50ed4` (2020-10-02); none fix this check.
  - Other tree (`r44`, `/srv/lanes/xenwave/trees/r44/xen/common/efi/pe.c:93`): same defect.
  - `xsa-history.tsv`: no XSAs touch `xen/common/efi/pe.c` (`-`).
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0351/FINDINGS.md` (`LEAD X44-0351-02`) already logged the `r44` counterpart of this same `code-note`; no public advisory, issue, or PR exists for it.
- **Variants checked (`xenidx.py`):**
  - `similar r43:xen/common/efi/pe.c:pe_find_section` and `query --tree r43 "32-bit unsigned offset plus size integer overflow bypassing image size bounds check"`:
    - `xen/common/efi/pe.c:pe_name_compare()` (`:84-103`): bounded to 8 bytes, no integer overflow.
    - `xen/common/libelf/libelf-tools.c:elf_access_ok()` (`:55-66`): calls `elf_ptrval_in_range()` (`:43-53`), which uses overflow-safe subtraction `size > regionsize - (ptrval - regionp)` in 64-bit `elf_ptrval`/`size_t`.
    - `xen/arch/x86/efi/efi-boot.h:efi_arch_load_addr_check()` (`:781-789`): uses 64-bit `UINTN` (`xen_phys_start + loaded_image->ImageSize - 1`).
- **Ratings:**
  - `defect: medium` — clear 32-bit unsigned integer wraparound that defeats an explicit bounds check and leads directly to out-of-bounds memory access in `pre_parse()` / module setup when parsing a malformed PE section header.
  - `trigger under Qubes defaults: low` — `__init` boot-only code unreachable by guests, stub domains, driver domains, or dom0 runtime; not even executed on Qubes' default GRUB2 Multiboot2 UEFI boot path, and requires a corrupt/tampered trusted `xen.efi` binary.

## Bug-Class Checklist Summary (a-l)

- **a. Sizes, counts, indices, overflow, truncation:** `efi_memory_descriptor_len()` (`efi.h:56-74`, Qubes patch `0620`) validates `BUILD_BUG_ON(PADDR_BITS >= 64 || PADDR_BITS < 32)`, 4 KiB alignment, `PhysicalStart < (1ULL << 52)`, and `NumberOfPages <= (remaining_space >> 12)` so neither `NumberOfPages << 12` nor `PhysicalStart + len` can overflow `uint64_t`. `pe_name_compare()` (`pe.c:84-103`) bounds `i < sizeof(sect->Name)` (8 bytes) and stops before reading past `name`'s NUL terminator. `pe_find_section()` (`pe.c:105-156`) has 64-bit `UINTN offset` on x86_64 (cannot wrap: `dos->ExeHeader <= 0xffffffff`, `+ 24 + <=0xffff + <=65535*40 < 2^33`), but `sect->VirtualSize + sect->VirtualAddress` at line 146 wraps in `UINT32` -> `LEAD X43-0117-01`. Struct layouts in `pe.c:26-82` (`DosFileHeader` 64 B, `PeFileHeader` 20 B, `PeHeader` 24 B, `PeSectionHeader` 40 B) are naturally aligned with zero padding.
- **b. Speculative array indexing (`nospec`):** No guest-indexed array accesses in `efi.h` or `pe.c`.
- **c. Double fetch / guest copies:** None; neither file reads guest memory (`efi_memory_descriptor_len` reads boot-populated `efi_memmap`, `pe.c` reads `xen.efi`).
- **d. Locking / lifetime / UAF:** `efi_memmap` is immutable after boot and `efi_get_info()` runs under `xenpf_lock` (`platform_hypercall.c:238`); `pe.c` runs single-threaded before `ExitBootServices()` and is freed as `.init.text`.
- **e. Reference counts:** None.
- **f. Error paths leaving half-updated state:** `efi_memory_descriptor_len()` is side-effect-free; `pe_find_section()` writes `*size_out` only right before returning the matched section pointer.
- **g. Continuations / preemption:** O(1) for `efi_memory_descriptor_len()`; `pe.c` runs at boot only.
- **h. `ASSERT` / `BUG` / `panic`:** `efi_memory_descriptor_len()` uses only compile-time `BUILD_BUG_ON`; `pe_find_section()` calls `blexit()` at boot only.
- **i. Uninitialized data copied to guest:** None; `efi_memory_descriptor_len()` returns a scalar `UINT64` and `efi_get_info()` populates `info->mem` fields on match only.
- **j. 32-bit compat / PV / HVM / PVH:** `xen/common/efi/compat.c` compiles `efi_compat_get_info` (`CONFIG_PV32` is unset in Qubes `r43/xen/.config`), and `efi_memory_descriptor_len()` operates solely on internal 64-bit `EFI_MEMORY_DESCRIPTOR`.
- **k. XSM:** Runtime path `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:229`), which under Qubes default `!CONFIG_XSM` requires `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:97-100`, dom0 only).
- **l. XSA history:** `xsa-history.tsv` lists `-` for both `xen/common/efi/efi.h` and `xen/common/efi/pe.c`.
