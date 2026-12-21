# Findings: Chunk X44-0362 (`xen/common/zstd/bitstream.h:1-380`)

No leads.

## Reachability and class check

All 18 functions in `xen/common/zstd/bitstream.h` remain in class `BOOT` (0 class changes). No untrusted HVM or PVH qube, PV stub domain, or driver domain can reach any function in this file under Qubes OS defaults:

- The 9 compiled functions (`built=yes`) are inlined only into `xen/common/unzstd.c` (`common/unzstd.o` -> `common/unzstd.init.o`, `xen/common/Makefile:67`). `xen/Rules.mk:133,260-277` compiles `*.init.o` with `-DINIT_SECTIONS_ONLY` and rejects non-empty `.text`/`.data`/`.bss` sections, so all code resides in `.init.text`, which `init_done()` (`xen/arch/x86/setup.c:832,853-864`) unmaps and frees before dom0 or any guest executes.
- The sole call chain in `xen/` runs during host boot on the bootloader-provided dom0 kernel module (`bi->mods[0]`): `__start_xen()` (`xen/arch/x86/setup.c:2212`) -> `create_dom0()` (`setup.c:1037,1122`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:630,643,645`) -> `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:358,429`) or `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:646,667`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:106,130`) -> `decompress()` (`xen/common/decompress.c:11,35`) -> `unzstd()` (`xen/common/unzstd.c:145`).
- The remaining 9 functions (`built=no`: 6 `BIT_*CStream` / `BIT_addBits*` / `BIT_flushBits*` encoder functions and 3 `BIT_get*Bits` helpers) are unused `static inline` functions omitted from `xen-syms`.
- Outside `xen/`, `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` includes `../../xen/common/unzstd.c` only under `CONFIG_LIBXC_MINIOS=y` (`tools/libs/guest/Makefile.common:58-65`, Mini-OS stubdom builds). Dom0 `libxenguest` in Qubes OS does not compile `xg_dom_decompress_unsafe_zstd.o` (absent from `meta/r44/tools/cus.tsv`), uses system `<zstd.h>` in `xg_dom_bzimageloader.c`, and boots qubes with dom0-supplied kernels while in-VM kernels are loaded inside the qube by GRUB.

## Memory-safety audit (no `code-note` leads)

All 9 compiled decoding functions and all 9 unbuilt encoder/helper functions were reviewed line by line along with their caller invariants in `entropy_common.c`, `fse.h`, `fse_decompress.c`, `huf_decompress.c`, and `decompress.c`. No clear memory-safety bug was found:

- `BIT_highbit32` (line 148): uses `31 - __builtin_clz(val)`, which requires `val != 0`. Every caller guards `val != 0`: `BIT_initDStream` checks `lastByte ?` (`bitstream.h:252,277`), `HUF_readStats_wksp` checks `weightTotal == 0` and computes `rest = (1 << tableLog) - weightTotal >= 1` (`entropy_common.c:214-228`), and `FSE_buildDTable_wksp` populates `tableDecode` only with symbols whose `symbolNext[s]` starts at `>= 1` (`fse_decompress.c:109-149`).
- `BIT_initDStream` (lines 239-285): rejects `srcSize < 1` with `ERROR(srcSize_wrong)` and `lastByte == 0` with `ERROR(GENERIC)`. When `srcSize >= 8` (on x86_64), reads 8 bytes at `srcBuffer + srcSize - 8` via unaligned `ZSTD_readLEST`; when `1 <= srcSize <= 7`, reads exact bytes `[0..srcSize-1]` via the switch fallthrough and sets `ptr = start`. All 13 call sites check the error return before using `bitD`.
- `BIT_lookBits` (lines 300-304) and `BIT_lookBitsFast` (lines 308-312): mask both shift counts with `bitMask` (`63` on x86_64), preventing undefined shift counts even if `bitsConsumed >= 64`. `BIT_lookBits` handles `nbBits == 0` via the split `>> 1`. `BIT_lookBitsFast` requires `nbBits >= 1`, which all callers uphold (`dtLog >= 1` in `HUF_readStats_wksp`, `nbBits >= 1` under `fastMode` in `FSE_buildDTable_wksp`, non-zero extra-bit entries for `ofCode > 0`, `mlCode > 31`, and `llCode > 15` in `ZSTD_decodeSequence*`).
- `BIT_skipBits` (line 314), `BIT_readBits` (lines 321-326), `BIT_readBitsFast` (lines 330-335): update `bitsConsumed` without memory access. Callers check `BIT_reloadDStream` overflow (`bitsConsumed > 64`) or terminate within a single `<= 128 KiB` ZSTD block (`<= 12` bits per output byte), so 32-bit `unsigned bitsConsumed` cannot wrap.
- `BIT_reloadDStream` (lines 342-370): returns `BIT_DStream_overflow` if `bitsConsumed > 64`. When `ptr == start` (including all `srcSize <= 8` streams), returns `endOfBuffer` or `completed` without reading memory. When `ptr >= start + 8`, `nbBytes <= 8` keeps `ptr >= start` and `ptr + 8 <= start + srcSize`. When `start < ptr < start + 8` (reachable only when `srcSize > 8`), clamps `nbBytes` to `ptr - start` before subtracting so `ZSTD_readLEST(bitD->ptr)` reads 8 bytes strictly within `[start, start + srcSize)`. Note: line 362 evaluates `bitD->ptr - nbBytes < bitD->start` (and unbuilt `BIT_initCStream` at line 168 computes `startPtr + dstCapacity - sizeof(bitC->ptr)` before the capacity check), which is strict-ISO-C pointer-before-object arithmetic, but neither dereferences out-of-bounds memory and Xen kernel addresses are far above address zero; this is not a memory-safety bug.
- `BIT_endOfDStream` (lines 375-378): pure read-only comparison of `ptr == start` and `bitsConsumed == sizeof(bitContainer) * 8`.

## Duplicate, upstream, and XSA history checks

- `xsa-history.tsv` (line 475): no historical XSAs touch `xen/common/zstd/bitstream.h`.
- `r43` vs `r44`: byte-for-byte identical (`r43-delta.tsv` line 444: 0% diff).
- Newest upstream tree (`QubesOS/xen` `dev-qubes` at `119f9b8f47`): byte-for-byte identical to `r44`; git history has only the initial import (`d6627cf1b6 x86/Dom0: support zstd compressed kernels`).
- Tracker (`/srv/qubes-lab/tracker/`): no prior advisories or findings against `xen/common/zstd/bitstream.h`.
