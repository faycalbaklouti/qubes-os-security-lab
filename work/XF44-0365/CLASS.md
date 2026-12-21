# Reachability Class Check — X44-0365

No functions in chunk `X44-0365` were moved to another class (`0` class changes). All 25 functions across the four files remain class `BOOT` (19 compiled into `xen/common/unzstd.init.o` as `unreachable` from untrusted domains at runtime, and 6 unused static/inline header functions omitted from the binary as `not-built`).

## Build and Call-Chain Verification

1. **Hypervisor build (`xen/common/unzstd.init.o`):**
   - `xen/common/unzstd.c:58-59` directly `#include`s `zstd/entropy_common.c` and `zstd/fse_decompress.c` (which in turn `#include` `error_private.h` and `fse.h`).
   - `xen/common/Makefile:67` compiles `unzstd.c` only into `unzstd.init.o` (`obj-bin-$(CONFIG_X86) += ... unzstd.init.o`).
   - `xen/Rules.mk:133,276` builds `%.init.o` with `-DINIT_SECTIONS_ONLY` and renames its sections into `.init.*`, which Xen frees after boot (`free_init_memory()`).
   - Every symbol in `xen/common/unzstd.c` is `__init`. Its sole caller in `xen/` is `decompress()` (`xen/common/decompress.c:35`), whose sole caller is `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`), called only from `dom0_construct_pv()` (`xen/arch/x86/pv/dom0_build.c:429`) and `dom0_construct_pvh()` (`xen/arch/x86/hvm/dom0_build.c:667`) <- `construct_dom0()` (`xen/arch/x86/dom0_build.c:643,645`) <- `create_dom0()` (`xen/arch/x86/setup.c:1122`) <- `__start_xen()`.
   - Only the boot-time dom0 kernel image loaded by the bootloader/firmware reaches this path; both firmware and dom0 are trusted under the Qubes OS threat model, and no HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain exists yet or can invoke `.init.text`.

2. **Tools reference check (`tools/libs/guest/xg_dom_decompress_unsafe_zstd.c`):**
   - `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` has `#include "../../xen/common/unzstd.c"`, but `tools/libs/guest/Makefile.common:58-66` compiles `xg_dom_decompress_unsafe_*.o` only under `ifeq ($(CONFIG_LIBXC_MINIOS),y)` (Mini-OS/pvgrub builds, not built or shipped in Qubes).
   - The dom0 `libxenguest.so` build compiles `xg_dom_bzimageloader.c` instead (using system `libzstd` when `HAVE_ZSTD` is set, and itself excluded in `tools-selection.tsv` because Qubes boots qubes from dom0-supplied kernels or in-VM GRUB). Verified in `meta/r44/tools/dwarf-functions.tsv` and `meta/r44/build/built-files.tsv`: `common/unzstd.o` is the only compile unit using any file in `xen/common/zstd/`.

## Per-File Summary

- `xen/common/zstd/entropy_common.c:1-243` (5 functions: `FSE_versionNumber`, `FSE_isError`, `HUF_isError`, `FSE_readNCount`, `HUF_readStats_wksp`) — remains `BOOT` (`5` `unreachable`, boot only).
- `xen/common/zstd/error_private.h:1-105` (4 functions: `ERR_isError`, `ERR_getErrorCode`, `ZSTD_isError`, `ZSTD_getErrorCode`) — remains `BOOT` (`3` `unreachable`, boot only; `1` `not-built`: unused static helper `ERR_getErrorCode`).
- `xen/common/zstd/fse.h:1-570` (10 functions: `FSE_initCState`, `FSE_initCState2`, `FSE_encodeSymbol`, `FSE_flushCState`, `FSE_initDState`, `FSE_peekSymbol`, `FSE_updateState`, `FSE_decodeSymbol`, `FSE_decodeSymbolFast`, `FSE_endOfDState`) — remains `BOOT` (`5` `unreachable`, boot only; `5` `not-built`: four compression-only `static inline` helpers and unused `FSE_endOfDState`).
- `xen/common/zstd/fse_decompress.c:1-322` (6 functions: `FSE_buildDTable_wksp`, `FSE_buildDTable_rle`, `FSE_buildDTable_raw`, `FSE_decompress_usingDTable_generic`, `FSE_decompress_usingDTable`, `FSE_decompress_wksp`) — remains `BOOT` (`6` `unreachable`, boot only).
