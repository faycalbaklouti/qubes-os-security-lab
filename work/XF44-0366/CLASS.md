# Class Check for X44-0366

No class changes. All 61 functions in chunk X44-0366 (`xen/common/zstd/huf_decompress.c`, `xen/common/zstd/mem.h`, `xen/common/zstd/zstd_common.c`) remain class `BOOT`.

## Justification

1. **Hypervisor build and section placement**:
   - `xen/common/Makefile:67` compiles `unzstd.init.o` under `obj-bin-$(CONFIG_X86)`, and `xen/Rules.mk:133` passes `-DINIT_SECTIONS_ONLY` for all `*.init.o` objects.
   - `xen/common/unzstd.c:58-62` directly includes `zstd/huf_decompress.c` and `zstd/zstd_common.c` (and transitively `zstd/mem.h`). `meta/r44/build/built-files.tsv` and `dwarf-functions.tsv` confirm that all three chunk files are compiled exclusively into `common/unzstd.o`: all 28 functions in `huf_decompress.c` and all 6 functions in `zstd_common.c` carry `__init` (or are inlined into `__init` functions in `unzstd.init.o`), 8 helpers in `mem.h` are inlined exclusively into `common/unzstd.o`, and the remaining 19 `static inline` helpers in `mem.h` are not built.
   - All `.init` code is discarded after Xen finishes booting dom0.

2. **Hypervisor call graph**:
   - The only caller of `unzstd()` in `xen/` is `xen/common/decompress.c:35` (`decompress()`, `__init`).
   - The only caller of `decompress()` in `xen/` is `xen/arch/x86/bzimage.c:130` (`bzimage_parse()`, `__init`).
   - The only callers of `bzimage_parse()` in `xen/` are `xen/arch/x86/pv/dom0_build.c:429` (`dom0_construct_pv()`, `__init`) and `xen/arch/x86/hvm/dom0_build.c:667` (`pvh_load_kernel()`, called by `dom0_construct_pvh()`, `__init`), reached solely via `construct_dom0()` (`xen/arch/x86/dom0_build.c:630`) <- `create_dom0()` (`xen/arch/x86/setup.c:2212`) on the multiboot dom0 kernel module (`bi->mods[0]`).
   - Neither dom0less nor Hyperlaunch domU boot paths exist in Qubes' x86 configuration (`xen/.config`).

3. **Tools inclusion check**:
   - `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` includes `../../xen/common/unzstd.c`, which transitively pulls in these three files.
   - `tools/libs/guest/Makefile.common:58-66` builds `xg_dom_decompress_unsafe_zstd.o` only when `CONFIG_LIBXC_MINIOS=y` (`stubdom/Makefile:292`, Mini-OS stubdoms such as pvgrub).
   - Under Qubes OS defaults, Mini-OS stubdoms are not built (HVM qubes use Linux PV64 stub domains), dom0's `libxenguest.so` builds `xg_dom_bzimageloader.c` against system `libzstd` instead, and Qubes boots qubes from dom0-supplied kernels while in-VM kernels are loaded inside the qube by GRUB.

No hypercall, XSM policy path, xenstore entry, device model request, or guest-controlled buffer reaches any function in X44-0366.
