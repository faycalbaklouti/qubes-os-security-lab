# Class Check — Chunk X44-0355 (`xen/common/lz4/decompress.c:1-340`)

No class changes (0 functions moved). All four functions in `xen/common/lz4/decompress.c` remain in class `BOOT`.

## Verification per function

1. **`lz4_uncompress` (`xen/common/lz4/decompress.c:49-166`, `built=yes`) — stays `BOOT`**
   - Included by `xen/common/unlz4.c:13` under `#if defined(__XEN__) || defined(__MINIOS__)` and compiled into `common/unlz4.init.o` (`xen/common/Makefile:67`) with `__init`.
   - Sole call chain in `xen/`: `__start_xen()` (`xen/arch/x86/setup.c:2212`) -> `create_dom0(bi)` (`setup.c:1037,1122`) -> `construct_dom0(bd)` (`xen/arch/x86/dom0_build.c:630,643,645`) -> `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:646,667`) or `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:358,429`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:106,130`) -> `decompress()` (`xen/common/decompress.c:11,32`) -> `unlz4()` (`xen/common/unlz4.c:25,124`) -> `lz4_decompress()` (`xen/common/lz4/decompress.c:305,311`) -> `lz4_uncompress()`.
   - Operates only on the host bootloader's dom0 kernel boot module (`bi->mods[0]`). No hypercall, stub domain, driver domain, or runtime path reaches it, and `init_done()` (`xen/arch/x86/setup.c:832,853-865`) frees and unmaps `__init_begin..__init_end` before dom0 or any guest runs.
   - Outside `xen/`: in `r44`, `tools/libs/guest/xg_dom_decompress_unsafe_lz4.c:33` includes `../../xen/common/unlz4.c` only when `CONFIG_LIBXC_MINIOS=y` (`tools/libs/guest/Makefile.common:58-65`, MiniOS stubdom builds; removed in upstream Xen commit `487f7e945a`). Linux dom0 `libxenguest.so` in `r44` uses system `<lz4.h>` (`LZ4_decompress_safe`) in `tools/libs/guest/xg_dom_bzimageloader.c:625-752`, and Qubes boots qubes from dom0-supplied kernels while in-VM kernels are loaded inside the qube by GRUB/pvgrub2.

2. **`lz4_uncompress_unknownoutputsize` (`xen/common/lz4/decompress.c:170-299`, `built=no`) — stays `BOOT` (`not-built`)**
   - Inside `#else /* defined(__XEN__) || defined(__MINIOS__) */`. Not compiled in the `r44` hypervisor (`__XEN__` defined), not compiled in MiniOS `libxenguest` (`__MINIOS__` defined), and not compiled in `r44` Linux `libxenguest.so` (uses system `liblz4`).

3. **`lz4_decompress` (`xen/common/lz4/decompress.c:305-319`, `built=yes`) — stays `BOOT`**
   - Same `__init` boot-only dom0 kernel decompression path and `init_done()` unmapping as `lz4_uncompress()`.

4. **`lz4_decompress_unknownoutputsize` (`xen/common/lz4/decompress.c:323-338`, `built=no`) — stays `BOOT` (`not-built`)**
   - Inside `#else /* defined(__XEN__) || defined(__MINIOS__) */`. Same non-compiled status in `r44` as `lz4_uncompress_unknownoutputsize()`.
