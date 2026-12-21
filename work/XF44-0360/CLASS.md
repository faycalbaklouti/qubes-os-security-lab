# Class Check for X44-0360 (`xen/common/xz/dec_lzma2.c:1-1192`)

Class changes: 0 (all 30 functions remain class `BOOT`).

## Verification of Hypervisor Reachability

`xen/common/xz/dec_lzma2.c` is not compiled as a standalone object. It is included once by `xen/common/unxz.c:146` with `#define XZ_EXTERN static` (`xen/common/unxz.c:107`), and `xen/common/Makefile:67` builds `unxz.init.o` into `.init.text`. All 30 functions in `dec_lzma2.c` are `static` / `always_inline` and marked `__init` (verified in `meta/r44/build/built-files.tsv` and `meta/r44/build/dwarf-functions.tsv`).

Every entry point in `dec_lzma2.c` (`xz_dec_lzma2_create`, `xz_dec_lzma2_reset`, `xz_dec_lzma2_run`, `xz_dec_lzma2_end`) has only one hypervisor call chain:

1. `xen/arch/x86/setup.c:2212` `__start_xen()` -> `create_dom0()`
2. `xen/arch/x86/setup.c:1122` `create_dom0()` -> `construct_dom0()`
3. `xen/arch/x86/dom0_build.c:643,645` `construct_dom0()` -> `dom0_construct_pvh()` or `dom0_construct_pv()`
4. `xen/arch/x86/hvm/dom0_build.c:667` / `xen/arch/x86/pv/dom0_build.c:429` -> `bzimage_parse()`
5. `xen/arch/x86/bzimage.c:130` `bzimage_parse()` -> `decompress()`
6. `xen/common/decompress.c:23` `decompress()` -> `unxz()` (with `fill == NULL && flush == NULL`, single-call mode `XZ_SINGLE`)
7. `xen/common/unxz.c:177,207,256,293` -> `xz_dec_init()` / `xz_dec_run()` / `xz_dec_end()` (`xen/common/xz/dec_stream.c`)
8. `dec_stream.c:812,533,230,831` and `dec_bcj.c:454,499` -> `xz_dec_lzma2_{create,reset,run,end}()`

Immediately after unpausing dom0, `init_done()` (`xen/arch/x86/setup.c:838-870`) zeros and frees all `.init` code and data (`__init_begin`..`__init_end`) before any guest domain can be created or execute. Only the host bootloader's trusted dom0 kernel image is ever passed to `unxz()`.

## Verification of Tools Tree Reuse

`tools/libs/guest/xg_dom_decompress_unsafe_xz.c:40` contains `#include "../../xen/common/unxz.c"`, which would pull `dec_lzma2.c` into `libxenguest` in multi-call (`XZ_DYNALLOC`) mode. However:

- `tools/libs/guest/Makefile.common:58-66` compiles `xg_dom_decompress_unsafe_xz.o` only under `ifeq ($(CONFIG_LIBXC_MINIOS),y)` (Mini-OS stubdomains built via `stubdom/Makefile:292`).
- In the dom0 tools build (`meta/r44/tools/cus.tsv`, `tools-selection.tsv`), `xg_dom_decompress_unsafe_xz.c` is not built at all; dom0 `libxenguest` uses system `liblzma` (`HAVE_LZMA` in `tools/libs/guest/xg_dom_bzimageloader.c`), and Qubes OS runs Linux stubdomains rather than Mini-OS pvgrub.

No attacker-controlled path from an HVM/PVH qube, stub domain, or driver domain reaches `xen/common/xz/dec_lzma2.c` under Qubes OS defaults.
