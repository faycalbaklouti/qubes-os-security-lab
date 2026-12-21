# Findings - Chunk X44-0319 (Redo: XF44-0319-R)

All 14 functions in chunk `X44-0319` (`xen/arch/x86/boot/reloc.c:1-381`, `xen/arch/x86/boot/trampoline.S:1-283`) remain `BOOT` class: none is reachable by an HVM/PVH qube, a stub domain, or a driver domain under Qubes OS defaults. Under METHOD step 3, all leads below are `code-note` memory-safety defects in early-boot bootloader-parsing code (not security issues under the Qubes threat model, where the bootloader and firmware are trusted).

---

## LEAD X44-0319R-01 | xen/arch/x86/boot/reloc.c:258 | code-note: mbi2_reloc unsigned integer underflow on truncated MMAP tag causes out-of-bounds read and write

- **Classification:** `code-note` (not security; boot only, trusted bootloader input).
- **Path:**
  - Legacy BIOS Multiboot2 entry: `xen/arch/x86/boot/head.S:59` (`start`) -> `head.S:334` (`__start`) -> `head.S:441` (`.Lmultiboot2_proto`) -> `head.S:474` (`trampoline_bios_setup`) -> `head.S:507` (`trampoline_setup`) -> `head.S:517` (`call reloc`) -> `xen/arch/x86/boot/reloc.c:361` (`mbi2_reloc`) -> `reloc.c:252-279` (`case MULTIBOOT2_TAG_TYPE_MMAP`).
  - UEFI64 Multiboot2 entry: `xen/arch/x86/boot/head.S:225` (`__efi64_mb2_start`) -> `head.S:275` (`efi_multiboot2_prelude`, `xen/arch/x86/efi/mbi2.c:10`) -> `head.S:292` (`x86_32_switch`) -> `head.S:507` (`trampoline_setup`) -> `head.S:517` (`call reloc`) -> `reloc.c:361` (`mbi2_reloc`) -> `reloc.c:252-279`.
- **Defect (plain code terms):**
  In `mbi2_reloc()`, the `MULTIBOOT2_TAG_TYPE_MMAP` handler validates `entry_size >= sizeof(*mmap_src)` (24 bytes), but never checks that `tag->size >= sizeof(multiboot2_tag_mmap_t)` (16 bytes) or that `tag->size` stays within the remaining bytes of `mbi_fix->total_size`:
  ```c
        case MULTIBOOT2_TAG_TYPE_MMAP:
            if ( get_mb2_data(tag, mmap, entry_size) < sizeof(*mmap_src) )
                break;

            mbi_out->flags |= MBI_MEMMAP;
            mbi_out->mmap_length = get_mb2_data(tag, mmap, size);
            mbi_out->mmap_length -= sizeof(multiboot2_tag_mmap_t);
            mbi_out->mmap_length /= get_mb2_data(tag, mmap, entry_size);
            mbi_out->mmap_length *= sizeof(*mmap_dst);

            mbi_out->mmap_addr = alloc_mem(mbi_out->mmap_length, ctx);
  ```
  `mbi_out->mmap_length` is `uint32_t`, `sizeof(multiboot2_tag_mmap_t)` is 16, and `sizeof(*mmap_src) == sizeof(*mmap_dst) == 24`. If a Multiboot2 MMAP tag has `tag->size < 16` (for example `tag->size == 12` with `entry_size == 24`, or `tag->size == 8` with adjacent bytes `>= 24`), line 258 underflows `mbi_out->mmap_length` to `0xfffffff0..0xffffffff` (e.g., `0xfffffffc` for `size == 12`). Line 259 divides by `entry_size` (yielding up to `178,956,970` entries for `entry_size == 24`) and line 260 multiplies by 24 (`mbi_out->mmap_length = 0xfffffff0`, ~4 GiB). `alloc_mem(0xfffffff0, ctx)` wraps `ctx->ptr` forward by `+16` bytes into previously allocated structures / the boot stack, and the copy loop at lines 267-279 reads ~4 GiB past `mmap_src` and overwrites ~4 GiB of physical memory via `mmap_dst[i]`. Even when `tag->size >= 16`, omitting an upper check against `mbi_fix->total_size - ((uint32_t)tag - mbi_in)` allows reading past the MBI2 buffer and writing past the trampoline heap. Note that on the UEFI64+MB2 path, `efi_multiboot2_prelude()` (`xen/arch/x86/efi/mbi2.c:25-30`) enforces `tag->size >= 8` and `tag + tag->size <= total_size`, but still allows `tag->size` in `8..15`, so the underflow at `reloc.c:258` still occurs on both BIOS MB2 and UEFI64 MB2 boot paths.
- **Preconditions and Qubes defaults:**
  - Requires Multiboot2 boot (`MULTIBOOT2_BOOTLOADER_MAGIC`, used by Qubes OS UEFI GRUB2 and BIOS MB2 boots) with a malformed MMAP tag (`tag->size < 16` or `tag->size` exceeding remaining `total_size`).
  - No optional Kconfig feature is required; `reloc.c` is always built into `built-in-32.o` (`xen/arch/x86/boot/Makefile:6`).
  - Under the Qubes threat model, the bootloader and firmware are trusted; no HVM/PVH qube, stub domain, or driver domain can reach `reloc()`.
- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes` 4.23-unstable): `xen/arch/x86/boot/reloc.c` is byte-identical to `r44` (`sha256: c677f771d77d229e015f67a0f70736a74bb1f53c73c148bd2dbb4be7338f358c`). `git log -L 252,280:xen/arch/x86/boot/reloc.c` shows this code dates back to `aea7cd8c0b` ("x86: add multiboot2 protocol support") and has not been fixed.
  - `r43` (Xen 4.19.6-9): identical `MULTIBOOT2_TAG_TYPE_MMAP` arithmetic at `reloc.c:254-282`.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/boot/reloc.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no existing advisory or finding covers `mbi2_reloc` MMAP underflow.
- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/boot/reloc.c:mbi2_reloc` and `xenidx.py query --tree r44 "multiboot2 tag iteration size bounds check mmap entry_size"`: checked `xen/arch/x86/efi/mbi2.c:efi_multiboot2_prelude` (does not parse MMAP tags), `xen/arch/x86/boot/head.S:__start` (only reads `BASIC_MEMINFO`), `xen/arch/x86/boot/reloc.c:mbi_reloc` (copies raw `mmap_length` directly, covered by LEAD-04/05), and `xen/arch/x86/setup.c:multiboot_fill_boot_info`.
- **Ratings:**
  - `defect: high` - deterministic 32-bit unsigned integer underflow directly producing an ~4 GiB out-of-bounds read and physical-memory overwrite.
  - `trigger under Qubes defaults: low` - runs once during early boot on trusted GRUB2/Multiboot2 data before dom0 or any guest exists; standard GRUB2 produces valid MMAP tags with `tag->size >= 16`.

---

## LEAD X44-0319R-02 | xen/arch/x86/boot/reloc.c:204 | code-note: mbi2_reloc missing tag header, size, and payload bounds checks cause OOB reads, unbounded string copy, and infinite loop

- **Classification:** `code-note` (not security; boot only, trusted bootloader input).
- **Path:**
  - Same early-boot paths as LEAD-01: `xen/arch/x86/boot/head.S:517` (`call reloc`) -> `xen/arch/x86/boot/reloc.c:361` (`mbi2_reloc`) -> `reloc.c:204-211` (first tag loop) and `reloc.c:229-337` (second tag loop and `switch (tag->type)`).
- **Defect (plain code terms):**
  Both Multiboot2 tag-scanning loops in `mbi2_reloc()` check only `(uint32_t)tag - mbi_in < mbi_fix->total_size` and advance unconditionally with `ROUNDUP((uint32_t)tag + tag->size, MULTIBOOT2_TAG_ALIGN)`:
  ```c
    /* Get the number of modules. */
    for ( tag = _p(ptr); (uint32_t)tag - mbi_in < mbi_fix->total_size;
          tag = _p(ROUNDUP((uint32_t)tag + tag->size, MULTIBOOT2_TAG_ALIGN)) )
    {
        if ( tag->type == MULTIBOOT2_TAG_TYPE_MODULE )
            ++mbi_out->mods_count;
        else if ( tag->type == MULTIBOOT2_TAG_TYPE_END )
            break;
    }
  ```
  The same loop header repeats at lines 229-230. Unlike `efi_multiboot2_prelude()` (`xen/arch/x86/efi/mbi2.c:25-30`, hardened in commit `47990ecef286`), `mbi2_reloc()` lacks four bounds validations:
  1. **Tag header OOB read:** `(uint32_t)tag - mbi_in < mbi_fix->total_size` does not verify that `sizeof(*tag)` (8 bytes) fits before `mbi_in + mbi_fix->total_size`; if fewer than 8 bytes remain, reading `tag->type`/`tag->size` reads past the MBI2 buffer.
  2. **Infinite loop and 32-bit wrap-around on `tag->size`:** `tag->size` is never checked to satisfy `tag->size >= sizeof(*tag)` and `tag->size <= mbi_fix->total_size - ((uint32_t)tag - mbi_in)`. If `tag->size == 0` (or `0xfffffff9..0xffffffff`), `ROUNDUP((uint32_t)tag + tag->size, 8)` equals `(uint32_t)tag` (infinite loop; in loop 1 on a MODULE tag, `mbi_out->mods_count` increments without bound). If `(uint32_t)tag + tag->size` wraps 32-bit arithmetic backwards into `[mbi_in, mbi_in + total_size)`, the loop revisits earlier tags indefinitely or reads outside the intended tag sequence.
  3. **Per-tag fixed struct OOB reads:** None of the `switch` cases checks `tag->size` against the required tag structure size before dereferencing fields:
     - `MULTIBOOT2_TAG_TYPE_VBE` (`reloc.c:295-320`, compiled because `CONFIG_VIDEO=y` in Qubes): casts `tag` to `multiboot2_tag_vbe_t` (784 bytes) and reads `vbe_control_info` (+16..+35), `vbe_mode_info` (+528..+571), and `vbe_interface_{seg,off}` (+10..+13) without checking `tag->size >= sizeof(multiboot2_tag_vbe_t)`.
     - `MULTIBOOT2_TAG_TYPE_FRAMEBUFFER` (`reloc.c:322-328`, `CONFIG_VIDEO=y`): reads `framebuffer_type` at offset +25 without checking `tag->size >= 26`.
     - `MULTIBOOT2_TAG_TYPE_BASIC_MEMINFO` (`reloc.c:246-250`): reads `mem_lower`/`mem_upper` (+8..+15) without checking `tag->size >= sizeof(multiboot2_tag_basic_meminfo_t)` (16).
     - `MULTIBOOT2_TAG_TYPE_MODULE` (`reloc.c:282-292`): reads `mod_start`/`mod_end` (+8..+15) without checking `tag->size >= sizeof(multiboot2_tag_module_t)` (16).
  4. **Unbounded string reads on MB2 string/module tags:** `MULTIBOOT2_TAG_TYPE_BOOT_LOADER_NAME` (`reloc.c:237`), `MULTIBOOT2_TAG_TYPE_CMDLINE` (`reloc.c:243`), and `MULTIBOOT2_TAG_TYPE_MODULE` (`reloc.c:289`) pass `get_mb2_string(...)` directly to `copy_string(ptr, ctx)` (`reloc.c:97-108`) without checking that `tag->size > header_size` or that a NUL terminator exists within `tag->size`. A truncated or non-NUL-terminated tag causes `copy_string()` to scan past the end of the tag and MBI2 structure until an arbitrary zero byte in physical memory, and copy those out-of-bounds bytes into the trampoline heap.
- **Preconditions and Qubes defaults:**
  - Requires Multiboot2 boot with truncated, zero-sized, wrapping, or non-NUL-terminated tags.
  - `CONFIG_VIDEO=y` in Qubes `xen/.config`, so the `VBE` and `FRAMEBUFFER` cases are compiled in.
  - On UEFI64+MB2 boot, `efi_multiboot2_prelude()` already checks `tag->size >= 8` and `tag + tag->size <= total_size` before `reloc()` runs (blocking items 1 and 2 on UEFI64+MB2, but NOT items 3 and 4, because `efi_multiboot2_prelude()` does not check per-tag struct sizes or string NUL termination). On legacy BIOS MB2 boot, all four defects apply.
  - Boot-only on trusted bootloader input; no guest reach.
- **Duplicate search:**
  - Newest upstream Xen (`119f9b8f47`): `reloc.c` is byte-identical to `r44`. Upstream commit `47990ecef286` ("x86/boot: Improve MBI2 structure check") added tag-header and `tag->size` bounds checks to `xen/arch/x86/efi/mbi2.c` only and did not update `xen/arch/x86/boot/reloc.c`.
  - `r43`: same unvalidated loops and tag handlers at `reloc.c:206-341`.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding for `mbi2_reloc`.
- **Variants checked:**
  - `xen/arch/x86/boot/head.S:441-471` (`.Lmultiboot2_proto` / `.Lmb2_tsize` / `.Lmb2_next_tag`, outside this chunk): has the same unvalidated `tag->size` advance on BIOS MB2 boot.
  - `xen/arch/x86/efi/mbi2.c:10-66` (`efi_multiboot2_prelude`, outside this chunk): validates `tag->size >= sizeof(*tag)` and `tag + tag->size <= total_size`, but still omits per-tag struct sizes for `EFI64`/`EFI64_IH` (16 bytes) and `CMDLINE` NUL termination.
- **Ratings:**
  - `defect: medium` - missing tag-length and string-termination bounds checks cause out-of-bounds reads (up to 572+ bytes in `VBE` and unbounded scans in `copy_string`), unbounded trampoline-heap copies, and infinite-loop hangs.
  - `trigger under Qubes defaults: low` - early-boot only on trusted bootloader output; standard GRUB2 generates spec-compliant NUL-terminated tags.

---

## LEAD X44-0319R-03 | xen/arch/x86/boot/reloc.c:220 | code-note: mbi2_reloc 32-bit overflow in module-array allocation size causes undersized allocation and OOB writes

- **Classification:** `code-note` (not security; boot only, trusted bootloader input).
- **Path:**
  - `xen/arch/x86/boot/head.S:517` (`call reloc`) -> `xen/arch/x86/boot/reloc.c:361` (`mbi2_reloc`) -> `reloc.c:204-211` (counts `mbi_out->mods_count`) -> `reloc.c:220-222` (allocates `mbi_out_mods`) -> `reloc.c:282-292` (writes `mbi_out_mods[mod_idx]`).
- **Defect (plain code terms):**
  In `mbi2_reloc()`, the first pass counts `MULTIBOOT2_TAG_TYPE_MODULE` tags into `uint32_t mbi_out->mods_count` with no upper bound, and then allocates the relocated `module_t` array in 32-bit arithmetic (`-m32`, `sizeof(*mbi_out_mods) == 16`):
  ```c
    if ( mbi_out->mods_count )
    {
        mbi_out->flags |= MBI_MODULES;
        /*
         * We have to allocate one more module slot here. At some point
         * __start_xen() may put Xen image placement into it.
         */
        mbi_out->mods_addr = alloc_mem((mbi_out->mods_count + 1) *
                                       sizeof(*mbi_out_mods), ctx);
        mbi_out_mods = _p(mbi_out->mods_addr);
    }
  ```
  If `mbi_out->mods_count >= 0x0fffffffU`, `(mbi_out->mods_count + 1) * sizeof(*mbi_out_mods)` overflows 32-bit unsigned multiplication (for example, `mods_count == 0x0fffffffU` yields `0` bytes), causing `alloc_mem()` to allocate an undersized or zero-byte buffer. In the second pass (`reloc.c:282-292`), the bounds guard checks only `if ( mod_idx >= mbi_out->mods_count ) break;` against the un-truncated `mods_count`, so writing `mbi_out_mods[mod_idx]` overwrites memory out of bounds past the allocation (into `mbi_out`, the boot stack, and higher physical memory).
- **Preconditions and Qubes defaults:**
  - Requires Multiboot2 boot with `>= 0x0fffffff` module tags (possible with 8-byte tags in a >2 GiB malformed MBI2 buffer, or via backward-wrapping `tag->size` in LEAD-02). Note that even much smaller module counts (~3,500 modules) exhaust the ~50 KiB trampoline heap via LEAD-04 before 32-bit overflow is reached.
  - Boot-only on trusted bootloader input; no guest reach.
- **Duplicate search:**
  - Newest upstream Xen (`119f9b8f47`): byte-identical `reloc.c`; unfixed since `4c5f9dbebc` (2018).
  - `r43`: identical expression at `reloc.c:222-223`.
  - `xsa-history.tsv`: none.
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0339/FINDINGS.md:47` notes that `reloc.c` does not cap `mbi->mods_count` to `MAX_NR_BOOTMODS` in the context of `setup.c`, but does not report the 32-bit multiplication overflow in `mbi2_reloc` itself.
- **Variants checked:**
  - `mbi_reloc()` (`reloc.c:155`, reported as LEAD-05) and `pvh_info_reloc()` (`reloc.c:126`, `not-built` in Qubes because `CONFIG_XEN_GUEST` / `CONFIG_PVH_GUEST` is disabled).
- **Ratings:**
  - `defect: medium` - clear 32-bit allocation-size multiplication overflow leading to out-of-bounds heap writes.
  - `trigger under Qubes defaults: low` - boot-only on trusted Multiboot2 input, and requires an unrealistically large or malformed module tag sequence.

---

## LEAD X44-0319R-04 | xen/arch/x86/boot/reloc.c:75 | code-note: alloc_mem downward trampoline-heap allocator lacks lower-bound check and wraps to zero on ROUNDUP overflow

- **Classification:** `code-note` (not security; boot only, trusted bootloader input).
- **Path:**
  - `xen/arch/x86/boot/head.S:517` (`call reloc`) -> `xen/arch/x86/boot/reloc.c:352` (`memctx ctx = { trampoline_phys + TRAMPOLINE_HEAP_END };`) -> `mbi_reloc`/`mbi2_reloc`/`copy_mem`/`copy_string` -> `xen/arch/x86/boot/reloc.c:73-76` (`alloc_mem`).
- **Defect (plain code terms):**
  `alloc_mem()` implements a downward bump allocator inside the 64 KiB low-memory trampoline region (`TRAMPOLINE_HEAP_END = 60 KiB`), with `memctx` storing only `uint32_t ptr` and no lower bound:
  ```c
  static uint32_t alloc_mem(uint32_t bytes, memctx *ctx)
  {
      return ctx->ptr -= ROUNDUP(bytes, 16);
  }
  ```
  Two memory-safety defects exist directly in `alloc_mem()`:
  1. **No trampoline-heap lower-bound check:** The trampoline image (`trampoline_end - trampoline_start`, plus 1 KiB VESA scratch space) occupies the bottom of `[trampoline_phys, trampoline_phys + TRAMPOLINE_HEAP_END]`, leaving ~50 KiB of heap space (`xen.lds.S:436` only asserts at link time that at least `MBI_SPACE_MIN = 8 KiB` remains). `alloc_mem()` never checks whether `ctx->ptr` drops below `trampoline_phys + (trampoline_end - trampoline_start)` or below `trampoline_phys`. If cumulative relocated metadata (command lines, module table, or a large memory map) exceeds the remaining heap, `alloc_mem()` silently writes into `[trampoline_phys, trampoline_phys + (trampoline_end - trampoline_start))` - which `head.S:708` (`rep movsl`) immediately overwrites when copying the trampoline image, corrupting the relocated MBI structures - or writes below `trampoline_phys` into arbitrary low physical memory (or wraps 32-bit `ctx->ptr` past 0).
  2. **32-bit `ROUNDUP(bytes, 16)` wrap-to-zero overflow:** `ROUNDUP(x, 16)` expands to `(((x) + 15) & ~15)` (`xen/include/xen/macros.h:4`). For any `bytes` in `[0xfffffff1U, 0xffffffffU]`, `(bytes + 15)` overflows `uint32_t` to `0..14`, so `ROUNDUP(bytes, 16)` evaluates to `0`. `alloc_mem()` returns `ctx->ptr` unchanged (0 bytes reserved), while callers such as `copy_mem()` (`reloc.c:88-92`) then write `bytes` bytes upwards past `ctx->ptr` into previously allocated structures, the 4 KiB boot stack, and physical memory.
- **Preconditions and Qubes defaults:**
  - Always compiled and executed on every BIOS MB1/MB2 and UEFI64 MB2 boot (`head.S:517`).
  - Lower-bound collision can occur even with non-malicious firmware/bootloader data if the relocated memory map, command lines, and module descriptors exceed the remaining trampoline heap (~50 KiB); `ROUNDUP` wrap-to-zero requires a caller passing `bytes > 0xfffffff0U` (e.g., `mbi_reloc` with huge `mmap_length` at `reloc.c:167`).
  - Boot-only on trusted bootloader/firmware metadata; no guest reach.
- **Duplicate search:**
  - Newest upstream Xen (`119f9b8f47`): byte-identical `reloc.c`; `git log -L 73,76:xen/arch/x86/boot/reloc.c` shows `alloc_mem` has never had a lower-bound or overflow check.
  - `r43`: identical formula (`return alloc -= ALIGN_UP(bytes, 16);`) at `reloc.c:77`.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding for `alloc_mem`.
- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/boot/reloc.c:mbi_reloc`: checked `copy_mem` (`reloc.c:84-95`, relies on `alloc_mem`) and `efi/efi-boot.h:efi_arch_allocate_mmap_buffer` (uses `ebmalloc`, outside this chunk).
- **Ratings:**
  - `defect: high` - complete absence of heap-bounds checking and `ROUNDUP` overflow protection in the early-boot allocator, allowing silent trampoline/MBI corruption or arbitrary low-memory overwrite.
  - `trigger under Qubes defaults: low` - typical Qubes OS boot metadata is well below the ~50 KiB trampoline heap, and bootloader/firmware input is trusted.

---

## LEAD X44-0319R-05 | xen/arch/x86/boot/reloc.c:155 | code-note: mbi_reloc 32-bit multiplication overflow in mods_count * sizeof(module_t) and signed loop index cause OOB read/write

- **Classification:** `code-note` (not security; boot only, trusted bootloader input).
- **Path:**
  - `xen/arch/x86/boot/head.S:59` (`start`) -> `head.S:334` (`__start`) -> `head.S:434` (`MULTIBOOT_BOOTLOADER_MAGIC`) -> `head.S:474` (`trampoline_bios_setup`) -> `head.S:507` (`trampoline_setup`) -> `head.S:517` (`call reloc`) -> `xen/arch/x86/boot/reloc.c:358` (`mbi_reloc`) -> `reloc.c:150-164`.
- **Defect (plain code terms):**
  In `mbi_reloc()`, `mbi_out->mods_count` (`uint32_t`) is multiplied by `sizeof(module_t)` (16 bytes, 32-bit `size_t` under `-m32`) without overflow checking, and the subsequent loop iterates with a signed `int i` (`reloc.c:142`):
  ```c
    int i;
    ...
    if ( mbi_out->flags & MBI_MODULES )
    {
        module_t *mods;

        mbi_out->mods_addr = copy_mem(mbi_out->mods_addr,
                                      mbi_out->mods_count * sizeof(module_t), ctx);

        mods = _p(mbi_out->mods_addr);

        for ( i = 0; i < mbi_out->mods_count; i++ )
        {
            if ( mods[i].string )
                mods[i].string = copy_string(mods[i].string, ctx);
        }
    }
  ```
  If `mbi_out->mods_count >= 0x10000000U`, `mbi_out->mods_count * sizeof(module_t)` overflows 32-bit unsigned arithmetic and wraps to a small byte count (0 bytes at `0x10000000U`), so `copy_mem()` allocates and copies a truncated buffer. The loop at line 159 compares signed `int i` (promoted to `uint32_t`) against the un-truncated `mbi_out->mods_count`, reading and overwriting `mods[i].string` far out of bounds past the allocation into prior allocations (`cmdline`, `mbi_out`) and the boot stack; if `mods_count > INT_MAX`, `i++` also triggers signed integer overflow UB. Separately, line 167 passes `mbi_out->mmap_length` directly to `copy_mem()` with no upper bound (feeding LEAD-04's `alloc_mem` underflow / `ROUNDUP` wrap).
- **Preconditions and Qubes defaults:**
  - Requires legacy BIOS Multiboot1 boot (`MULTIBOOT_BOOTLOADER_MAGIC`) with a malformed `mods_count >= 0x10000000U` (modern Qubes UEFI installs boot via Multiboot2/EFI, not Multiboot1).
  - Always compiled into `built-in-32.o`; boot-only on trusted bootloader input, no guest reach.
- **Duplicate search:**
  - Newest upstream Xen (`119f9b8f47`): byte-identical `reloc.c`; unfixed since `7d69fb522f`.
  - `r43`: identical code at `reloc.c:156-165`.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior XSA or finding for `mbi_reloc` multiplication overflow.
- **Variants checked:**
  - `pvh_info_reloc()` (`reloc.c:110-138`): has the same 32-bit multiplication overflow in `out->nr_modules * sizeof(struct hvm_modlist_entry)` (`reloc.c:126`, overflows for `nr_modules >= 0x08000000U`) and unconditionally reads `sizeof(*out)` (56 bytes) even for version 0 `hvm_start_info` (40 bytes). Marked `not-built` in `LEDGER.tsv` because `CONFIG_PVH_GUEST` depends on `CONFIG_XEN_GUEST`, which is not set in Qubes `r44` `xen/.config`.
  - `mbi2_reloc()` (`reloc.c:220`): reported separately as LEAD-03.
- **Ratings:**
  - `defect: medium` - clear 32-bit allocation-size multiplication overflow and signed loop index leading to out-of-bounds reads and writes.
  - `trigger under Qubes defaults: low` - boot-only on trusted Multiboot1 bootloader output, and UEFI Qubes systems use Multiboot2 rather than Multiboot1.
