# XV-R05 variant search

None of the five leads is refuted, so each got a variant search in r44. For each lead I ran `xenidx.py similar` on the function that holds the defect, with `-k 15`. That is `mbi2_reloc` for -01, -02 and -03, which share one output, `alloc_mem` for -04 and `mbi_reloc` for -05. I also ran two `query` runs per lead that describe the pattern in words. The 15 outputs and the query texts are in `variant-search/` (`<lead>.similar.tsv`, `<lead>.q1.tsv`, `<lead>.q2.tsv`, `QUERIES.txt`). I read every hit that handles bootloader or firmware data, and checked the r43 copies of the new locations.

Two new locations came out of this, V-R05-01 and V-R05-02. Both are code-notes for the same reason as the leads: only the bootloader supplies the values, before any domain exists.

## LEAD V-R05-01 | xen/arch/x86/boot/head.S:468 | the BIOS Multiboot2 tag walk in `__start` advances by each tag's own size without checking it, so a tag of size 0 hangs the boot before `reloc()` runs

VERDICT V-R05-01: code-note

On a BIOS Multiboot2 boot, `__start` walks the tags to find `BASIC_MEMINFO`, `EFI32`, `EFI64` and `END` (head.S:437-471). It stops when the tag's offset is no longer below `total_size` (head.S:442-447) and otherwise adds `MB2_tag_size` plus 7 and masks to 8 (head.S:466-471). Nothing checks that the size covers the 8-byte header or stays inside `total_size`. A size of 0 (or 0xFFFFFFF9 to 0xFFFFFFFF) never advances, so the boot hangs here. A short `BASIC_MEMINFO` tag gives a garbage `mem_lower`, which the placement code ignores below 256 KiB and otherwise compares with the BIOS data area value, taking the smaller (head.S:473-505). This walk runs before `reloc()`, so on BIOS boots it is the first place a 0-size tag stops the boot (X44-0319R-02 (b)).

Reach: bootloader data only, at boot. r43 has the same BIOS walk (r43 head.S:515-544). Its EFI Multiboot2 walk is assembly with the same weak check (r43 head.S:252-300), written before `47990ecef2` moved that walk to C with size checks. Newer code: the walk is unchanged in dev-qubes, whose head.S differs from r44 only in section directives, and in upstream staging, which also moves the trampoline into its own `.init.trampoline` section. Earlier reports: V-042-01 mentions head.S:466-471 in passing (R/XV-042/VARIANTS.md:17). XF44-0318, the lane for head.S, has no lead for it.

## LEAD V-R05-02 | xen/arch/x86/efi/mbi2.c:39 | `efi_multiboot2_prelude()` reads the 8-byte pointer of `EFI64` and `EFI64_IH` tags after checking only the 8-byte header, and passes the `CMDLINE` string on without checking that it ends inside its tag

VERDICT V-R05-02: code-note

The prelude's walk itself is checked (mbi2.c:25-30): the header must fit, `size` must be at least 8, and the tag must end inside `total_size`. The cases still read fields that a short tag doesn't hold. `EFI64` and `EFI64_IH` read `pointer` at offset 8 (mbi2.c:38-44, multiboot2.h:217-227) from a tag that may be only 8 bytes. `CMDLINE` keeps a pointer to the string (mbi2.c:46-48), and `efi_multiboot2()` scans it as a C string for `vga=` (mbi2.c:63, xen/arch/x86/efi/efi-boot.h:853-857), with no check that a NUL comes before the tag ends. The walk also stops at a bad tag instead of rejecting the structure, which is what leaves `reloc()` to walk the rest of it on EFI boots (X44-0319R-02 (b)). Effect: a garbage EFI system table or image handle pointer, so the boot crashes in the first EFI call, or a string scan past the tag.

Reach: EFI Multiboot2 boots only, on bootloader data. Newer code: dev-qubes `04d4312440` changes only the pointer arithmetic type for MISRA rule 18.2, and upstream staging matches dev-qubes. r43 has no mbi2.c; see V-R05-01 for its EFI walk. Earlier reports: XF44-0330, the lane for mbi2.c, marks the function unreachable and has no lead for it. XF44-0319-R names both gaps in its notes without a lead.

## Hits checked, nothing new

- `mbi_reloc`, `mbi2_reloc`, `alloc_mem`, `copy_mem`, `copy_string`, `zero_mem`, `reloc` (reloc.c): the leads themselves and their neighbours.
- `pvh_info_reloc` (reloc.c:110-138): it has the same 32-bit `nr_modules * sizeof(struct hvm_modlist_entry)` product (reloc.c:126), but it is not built. `CONFIG_PVH_GUEST` depends on `CONFIG_XEN_GUEST` (xen/arch/x86/Kconfig:279-282), which is off (xen/.config:37), so `reloc()` falls through to `return NULL` (reloc.c:362-369).
- `multiboot_fill_boot_info()` (setup.c:305-363): it stores the uncapped module count. This is X44-0339-01.
- `__start_xen()` memory-map loop (setup.c:1361-1393): it advances by each entry's own `size` field, but it also stops after `ARRAY_SIZE(e820_raw.map)` entries (setup.c:1364-1365), so it can't hang. An entry that straddles the end is read up to 20 bytes past `memmap_length`. On Multiboot2 boots `reloc()` writes size 20 into every entry (reloc.c:270-271). Only bootloader data reaches it, and it runs only when the BIOS E820 copy is empty (setup.c:1355-1360). No lead.
- `efi_arch_process_memory_map`, `efi_arch_handle_module`, `place_string`, `efi_arch_relocate_image`, `relocate_trampoline` (efi-boot.h): EFI loader code working on firmware data, in X44-0330's chunk. `place_string()` sizes its copy with `strlen()` and allocates with `ebmalloc()`, which checks its limit (ebmalloc.c:34-35).
- `copy_e820_map()` and `add_memory_region()` (e820.c): they walk a count of firmware e820 entries and reject 64-bit overflow (e820.c:306-339).
- `bzimage_check`, `output_length`, `bzimage_headroom` (bzimage.c): they parse the dom0 kernel image header, which is trusted and not this pattern.
- `strlen` (boot/cmdline.c:54-61): it scans the command line that `copy_string()` copied, which ends in a NUL by construction.
- `get_string` (tools/xenstored/core.c:1023-1035): it bounds the scan with `memchr()` over `data->used`.
- `reloc_trampoline32` (reloc-trampoline.c:13-38): it applies Xen's own relocation tables.
- The generic allocators and parsers among the query hits (xmalloc_tlsf, vmap, xvmalloc, talloc, the libxl allocators, the zstd, xz, unlzo and unlzma decoders, libelf, the IOMMU ACPI parsers, vmx/hpet/save helpers, bitops): unrelated to the bootloader structures, and in other chunks.
