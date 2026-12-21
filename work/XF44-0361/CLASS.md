# Class check for X44-0361

No class changes (0 functions moved). All 21 functions in `xen/common/xz/dec_stream.c:1-837` (15 functions) and `xen/common/xz/lzma2.h:1-204` (6 functions) remain class `BOOT`.

## Justification

1. **Hypervisor build and section placement (`common/unxz.init.o`)**:
   - `xen/common/Makefile:67` builds `unxz.init.o` via `obj-bin-$(CONFIG_X86)`, applying `-DINIT_SECTIONS_ONLY` (`xen/Rules.mk:133`).
   - `xen/common/unxz.c:100` sets `#define XZ_EXTERN static` and includes `xz/dec_stream.c` (`unxz.c:145`) and `xz/dec_lzma2.c` (`unxz.c:146`, which includes `lzma2.h` at `dec_lzma2.c:12`). All 21 functions have internal linkage and `__init` section placement.
   - `XZ_DEC_ANY_CHECK` is never defined in Xen, so `check_skip` (`dec_stream.c:370-383`) is not built (`built=no`).

2. **Exclusive boot-time caller chain**:
   - `__start_xen()` (`xen/arch/x86/setup.c:2212`) -> `create_dom0()` (`setup.c:1122`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:643,645`) -> `dom0_construct_pvh()` / `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:1382,667`) or `dom0_construct_pv()` / `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:1086,429`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) -> `decompress()` (`xen/common/decompress.c:23`) -> `unxz()` (`xen/common/unxz.c:160`).
   - The sole input is the boot-time dom0 kernel module. Immediately after unpausing dom0, `init_done()` (`xen/arch/x86/setup.c:832-870`) zeros, unmaps, and frees all `.init` pages to xenheap before any unprivileged qube, stub domain, or driver domain starts.

3. **Tools reference checked and excluded under Qubes defaults**:
   - `tools/libs/guest/xg_dom_decompress_unsafe_xz.c:40` includes `../../xen/common/unxz.c` only when `CONFIG_LIBXC_MINIOS=y` (`tools/libs/guest/Makefile.common:58-66`). Qubes dom0 `libxenguest` builds without `CONFIG_LIBXC_MINIOS` (absent from `meta/r44/tools/cus.tsv`), uses system `liblzma` in `xg_dom_bzimageloader.c:156-288`, boots qubes from dom0-supplied kernels or in-guest GRUB, and uses Linux PV64 stub domains rather than Mini-OS.
