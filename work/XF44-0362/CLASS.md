# Class Check: Chunk X44-0362 (`xen/common/zstd/bitstream.h:1-380`)

No class changes (0 functions moved). All 18 functions in `xen/common/zstd/bitstream.h` remain in class `BOOT`.

## Summary of reachability proof

`xen/common/zstd/bitstream.h` is included only by `xen/common/zstd/fse.h:223`, `xen/common/zstd/fse_decompress.c:48`, and `xen/common/zstd/huf_decompress.c:48`. In the hypervisor build, those files are compiled solely through `#include` in `xen/common/unzstd.c:58-62` as `xen/common/unzstd.init.o` (`xen/common/Makefile:67`). `xen/Rules.mk:133,260-277` compiles `*.init.o` with `-DINIT_SECTIONS_ONLY` and fails the build if `.text`, `.data`, or `.bss` has non-zero size, ensuring all compiled code lives in `.init.text`.

The single entry point `unzstd()` (`xen/common/unzstd.c:145`) is reached only during host boot when decompressing the trusted dom0 kernel boot module (`bi->mods[0]`):

1. `__start_xen()` (`xen/arch/x86/setup.c:2212`) -> `create_dom0(bi)` (`setup.c:1037,1122`)
2. `construct_dom0(bd)` (`xen/arch/x86/dom0_build.c:630,643,645`) -> `dom0_construct_pvh(bd)` or `dom0_construct_pv(bd)`
3. `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:646,667`) or `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:358,429`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:106,130`)
4. `decompress()` (`xen/common/decompress.c:11,35`) -> `unzstd()` (`xen/common/unzstd.c:145`)

Before dom0 or any guest runs, `init_done()` (`xen/arch/x86/setup.c:832,853-864`) unmaps and frees `__init_begin..__init_end`, removing `unzstd.init.o` from memory. No hypercall, stub domain, driver domain, xenstore value, or guest-controlled buffer reaches this code.

Outside `xen/`, `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` includes `../../xen/common/unzstd.c` only when `CONFIG_LIBXC_MINIOS=y` (`tools/libs/guest/Makefile.common:58-65`, used only by `stubdom/Makefile:292` for Mini-OS stubdomains). Qubes OS does not compile `xg_dom_decompress_unsafe_zstd.o` in dom0 `libxenguest` (`meta/r44/tools/cus.tsv` has no `xg_dom_decompress*` entries; `xg_dom_bzimageloader.c` uses system `<zstd.h>`), uses Linux PV64 stubdomains, and boots qubes from dom0-supplied kernels while in-VM kernels are loaded inside the qube by GRUB.

## Per-function class status

### Compiled boot-only functions (`built=yes`, 9 functions, all stay `BOOT` / `unreachable`)

1. `BIT_highbit32` (`bitstream.h:148`) — inlined into `common/unzstd.o` via `BIT_initDStream`, `HUF_readStats_wksp`, and `FSE_buildDTable_wksp`.
2. `BIT_initDStream` (`bitstream.h:239-285`) — inlined into `common/unzstd.o` via `ZSTD_decompressSequences*`, `FSE_decompress_usingDTable_generic`, and `HUF_decompress*`.
3. `BIT_lookBits` (`bitstream.h:300-304`) — inlined into `common/unzstd.o` via `BIT_readBits`.
4. `BIT_lookBitsFast` (`bitstream.h:308-312`) — inlined into `common/unzstd.o` via `BIT_readBitsFast` and `HUF_decode*SymbolX*`.
5. `BIT_skipBits` (`bitstream.h:314`) — inlined into `common/unzstd.o` via `BIT_readBits`, `BIT_readBitsFast`, and `HUF_decode*SymbolX*`.
6. `BIT_readBits` (`bitstream.h:321-326`) — inlined into `common/unzstd.o` via `FSE_initDState`, `FSE_updateState`, and `FSE_decodeSymbol`.
7. `BIT_readBitsFast` (`bitstream.h:330-335`) — inlined into `common/unzstd.o` via `ZSTD_decodeSequence*` and `FSE_decodeSymbolFast`.
8. `BIT_reloadDStream` (`bitstream.h:342-370`) — inlined into `common/unzstd.o` via `ZSTD_decodeSequence*`, `ZSTD_decompressSequences*`, `FSE_initDState`, `FSE_decompress_usingDTable_generic`, and `HUF_decode*`/`HUF_decompress*`.
9. `BIT_endOfDStream` (`bitstream.h:375-378`) — inlined into `common/unzstd.o` via `HUF_decompress*`.

### Unbuilt `static inline` functions (`built=no`, 9 functions, all stay `BOOT` / `not-built`)

10. `BIT_initCStream` (`bitstream.h:162-172`) — unused encoder API; not compiled into `xen-syms`.
11. `BIT_addBits` (`bitstream.h:177-181`) — unused encoder API; referenced only by unbuilt `FSE_encodeSymbol`/`FSE_flushCState`.
12. `BIT_addBitsFast` (`bitstream.h:185-189`) — unused encoder API; referenced only by unbuilt `BIT_closeCStream`.
13. `BIT_flushBitsFast` (`bitstream.h:193-200`) — unused encoder API; zero callers.
14. `BIT_flushBits` (`bitstream.h:205-214`) — unused encoder API; referenced only by unbuilt `BIT_closeCStream` and `FSE_flushCState`.
15. `BIT_closeCStream` (`bitstream.h:219-228`) — unused encoder API; zero callers.
16. `BIT_getUpperBits` (`bitstream.h:287`) — unused bit-extraction helper; zero callers.
17. `BIT_getMiddleBits` (`bitstream.h:289`) — unused bit-extraction helper; zero callers.
18. `BIT_getLowerBits` (`bitstream.h:291`) — unused bit-extraction helper; zero callers.
