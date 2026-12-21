# Class Review for X44-0352

No functions were moved to another class (0 class changes). All 15 functions in `xen/common/gzip/gunzip.c` (5 functions) and `xen/common/gzip/inflate.c` (10 functions) remain `BOOT`.

## Justification

1. **Build and lifetime (`.init` only):** `xen/common/gzip/Makefile` builds `obj-bin-y += gunzip.init.o` (with `-DINIT_SECTIONS_ONLY`), and `gunzip.c` includes `inflate.c` directly (`gunzip.c:72`). Every function in both files is annotated `__init`. At the end of Xen boot, `init_done()` (`xen/arch/x86/setup.c:832-870`) unpauses dom0 (`line 847`), zeroes `__init_begin..__init_end` (`lines 853-854`), destroys Xen's `.init` mappings (`line 868`), and returns the pages to the xenheap (`line 869`) before any non-dom0 domain can be created or run.
2. **All callers on Qubes x86_64 (`r44` and `r43`):**
   - `gzip_check()` is called only from `bzimage_headroom()` (`xen/arch/x86/bzimage.c:95`), which is called only from `__start_xen()` (`xen/arch/x86/setup.c:1521`) on `bi->mods[0]` (the bootloader-supplied dom0 kernel boot module), and from `perform_gunzip()` (`xen/common/gzip/gunzip.c:114`).
   - `perform_gunzip()` is called only from `bzimage_parse()` (`xen/arch/x86/bzimage.c:129`), which is called only from `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:429`) and `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:667`), via `construct_dom0()` <- `create_dom0()` <- `__start_xen()` (`xen/arch/x86/setup.c:2212`).
   - All remaining 13 functions (`error`, `get_byte`, `flush_window`, `huft_build`, `huft_free`, `inflate_codes`, `inflate_stored`, `inflate_fixed`, `inflate_dynamic`, `inflate_block`, `inflate`, `makecrc`, `gunzip`) are `static __init` helpers inside `gunzip.c` / `inflate.c` reachable solely through `perform_gunzip()`. (`xen/common/decompress.c:16` references `gunzip()` only inside `#if 0`.)
   - `xen/common/device-tree/kernel.c:58,76` is gated on `CONFIG_DEVICE_TREE_PARSE`, which is not enabled on x86_64.
3. **No toolstack or stubdom reuse:** Neither `tools/` nor `stubdom/` compiles or includes `xen/common/gzip/gunzip.c` or `xen/common/gzip/inflate.c`.
4. **No attacker-controlled path:** No hypercall, xenstore entry, device-model request, or guest-filled buffer can reach any function in this chunk.
