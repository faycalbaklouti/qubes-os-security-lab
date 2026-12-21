# Class Check — X44-0363 (`xen/common/zstd/decompress.c:1-1500`)

**Class changes:** 0 (all 30 functions remain class `BOOT`).

## Justification

1. **Hypervisor build and section placement:**
   - `xen/common/zstd/decompress.c` is included exclusively by `xen/common/unzstd.c:62`.
   - `xen/common/Makefile:67` compiles `unzstd.init.o` as an `.init.o` object (`CFLAGS-y += -DINIT_SECTIONS_ONLY`, `xen/Rules.mk:133`), placing all compiled functions and data in `.init` sections.
   - `init_done()` (`xen/arch/x86/setup.c:832-875`) clears, unmaps, and frees all `.init` pages before normal runtime begins, so none of this code remains mapped after boot.
   - Five functions in lines 1-1500 (`ZSTD_copyDCtx`, `ZSTD_isFrame`, `ZSTD_getFrameContentSize`, `ZSTD_findDecompressedSize`, `ZSTD_decompressBlock`) are wrapped in `#ifdef BUILD_DEAD_CODE` and are not compiled (`built=no`).

2. **Hypervisor call chain (trusted dom0 boot kernel only):**
   - `unzstd()` (`xen/common/unzstd.c:145`) is called only by `decompress()` (`xen/common/decompress.c:35`, `__init`), with `fill = NULL` and `flush = NULL`.
   - `decompress()` is called only by `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`, `__init`).
   - `bzimage_parse()` is called only by `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:667`, `__init`) and `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:429`, `__init`), reached only via `create_dom0()` -> `construct_dom0()` during Xen startup on the trusted dom0 kernel boot module.
   - No hypercall, trap, device-model request, xenstore entry, or guest-controlled buffer reaches any function in this chunk.

3. **Tools tree check (`tools/libs/guest/`):**
   - `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` includes `../../xen/common/unzstd.c`, but `tools/libs/guest/Makefile.common:58-66` compiles it only under `ifeq ($(CONFIG_LIBXC_MINIOS),y)` (Mini-OS stubdom builds).
   - Dom0 `libxenguest.so` does not compile `xg_dom_decompress_unsafe_zstd.c` (it links system `libzstd` in `xg_dom_bzimageloader.c` when `HAVE_ZSTD` is set, and under Qubes OS `libxenguest` only loads dom0-supplied kernels).
