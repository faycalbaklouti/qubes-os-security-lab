# Findings for X44-0366

All 61 functions in chunk X44-0366 (`xen/common/zstd/huf_decompress.c`, `xen/common/zstd/mem.h`, `xen/common/zstd/zstd_common.c`) remain class `BOOT` (compiled only into `common/unzstd.o` / `unzstd.init.o` for boot-time dom0 kernel decompression, freed after boot). No security leads were found: no HVM or PVH qube, stub domain, or driver domain can reach this code under Qubes OS defaults.

Two low-severity `code-note` leads (not security) were identified in the 4-stream Huffman decoders.

## LEAD X44-0366-01 | xen/common/zstd/huf_decompress.c:273 | code-note: HUF_decompress4X2_usingDTable_internal lacks dstSize < 6 check and writes past dst + dstSize for dstSize in {1, 2, 5}

Type: `code-note` (not security; boot-only trusted dom0 kernel decompression, masked in Xen's sole caller by fixed-size `dctx->litBuffer`).

Path from entry point to line:
1. `xen/arch/x86/setup.c:2212` `create_dom0()`
2. `xen/arch/x86/dom0_build.c:630` `construct_dom0()` -> `xen/arch/x86/pv/dom0_build.c:429` `dom0_construct_pv()` or `xen/arch/x86/hvm/dom0_build.c:667` `pvh_load_kernel()`
3. `xen/arch/x86/bzimage.c:130` `bzimage_parse()` -> `xen/common/decompress.c:35` `decompress()` -> `xen/common/unzstd.c:145` `unzstd()` -> `xen/common/unzstd.c:105` `decompress_single()`
4. `xen/common/zstd/decompress.c:1727` `ZSTD_decompressDCtx()` -> `ZSTD_decompressMultiFrame()` -> `ZSTD_decompressFrame()` -> `ZSTD_decompressBlock_internal()` -> `xen/common/zstd/decompress.c:442` `ZSTD_decodeLiteralsBlock()`
5. On a compressed block with `litEncType == set_repeat` (after an earlier compressed literals block built an X2 table so `dctx->litEntropy == 1` and `dtd.tableType == 0`) and `lhlCode` in `{1, 2, 3}` (`singleStream == 0`): `xen/common/zstd/decompress.c:495` calls `HUF_decompress4X_usingDTable(dctx->litBuffer, litSize, istart + lhSize, litCSize, dctx->HUFptr)`
6. `xen/common/zstd/huf_decompress.c:849` `HUF_decompress4X_usingDTable()` dispatches to `xen/common/zstd/huf_decompress.c:244` `HUF_decompress4X2_usingDTable_internal()`.

What goes wrong:
`HUF_decompress4X2_usingDTable_internal` checks `cSrcSize < 10` (line 247) and `length4 > cSrcSize` (line 282), but never checks `dstSize < 6`. It splits the output buffer into four segments with ceiling division (`xen/common/zstd/huf_decompress.c:272-276`):

```c
const size_t segmentSize = (dstSize + 3) / 4;
BYTE *const opStart2 = ostart + segmentSize;
BYTE *const opStart3 = opStart2 + segmentSize;
BYTE *const opStart4 = opStart3 + segmentSize;
```

For `dstSize` in `{1, 2, 5}`, `3 * segmentSize > dstSize`, so `opStart4 > oend` (and for `dstSize == 1`, `opStart3 > oend` as well):
- `dstSize == 1`: `segmentSize == 1`, `opStart2 == ostart + 1`, `opStart3 == ostart + 2`, `opStart4 == ostart + 3`, `oend == ostart + 1`. Lines 338-339 call `HUF_decodeStreamX2(op2, &bitD2, opStart3, ...)` and `HUF_decodeStreamX2(op3, &bitD3, opStart4, ...)`, writing `ostart[1]` and `ostart[2]` (2 bytes past `dst + dstSize`).
- `dstSize == 2`: `segmentSize == 1`, `opStart3 == ostart + 2`, `opStart4 == ostart + 3`, `oend == ostart + 2`. Line 339 writes `ostart[2]` (1 byte past `dst + dstSize`).
- `dstSize == 5`: `segmentSize == 2`, `opStart3 == ostart + 4`, `opStart4 == ostart + 6`, `oend == ostart + 5`. Line 339 writes `ostart[4..5]` (1 byte past `dst + dstSize`).

Because `ZSTD_decodeLiteralsBlock` on the `set_repeat` path only checks `litSize <= ZSTD_BLOCKSIZE_ABSOLUTEMAX` and `litCSize + lhSize <= srcSize` (it does not check `litSize >= 6` or `litCSize < litSize`), a malformed zstd block with `litSize` in `{1, 2, 5}` and `litCSize >= 10` triggers this write past `dst + dstSize`. In Xen's sole caller (`ZSTD_decodeLiteralsBlock`), `dst` is `dctx->litBuffer` (`BYTE litBuffer[ZSTD_BLOCKSIZE_ABSOLUTEMAX + WILDCOPY_OVERLENGTH]`, 131,080 bytes at `xen/common/zstd/decompress.c:97`), and line 506 immediately zeroes 8 bytes at `dctx->litBuffer + dctx->litSize`, so the 1-2 byte overshoot does not escape `dctx->litBuffer` in Xen's current build. It remains a genuine `dstSize` bound violation in `HUF_decompress4X2_usingDTable_internal` (and its exported wrapper `HUF_decompress4X2_usingDTable`) that upstream zstd fixed by rejecting `dstSize < 6`.

Preconditions under Qubes defaults:
- `CONFIG_X86=y` (default in Qubes `xen/.config`, builds `unzstd.init.o`).
- Requires a malformed ZSTD-compressed dom0 kernel image loaded at boot (`bi->mods[0]`). Dom0 kernel images are trusted in the Qubes threat model; no HVM/PVH qube, stub domain, or driver domain can supply input to `unzstd()`.
- `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c` is gated on `CONFIG_LIBXC_MINIOS=y` (off in Qubes; Qubes uses Linux PV64 stubdoms and boots qubes from dom0-supplied kernels).

Duplicate search:
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical (`sha256` `0b4cd4ca773f3d984ccb8c63d75b84b9f96f344228810a17c1e533b5a9f4b225`); `git log -L 270,285:xen/common/zstd/huf_decompress.c` shows only initial import commit `d6627cf1b6` ("x86/Dom0: support zstd compressed kernels").
- `r43`: byte-identical to `r44`.
- `xsa-history.tsv`: no XSAs touch `xen/common/zstd/huf_decompress.c`.
- Tracker (`/srv/qubes-lab/tracker/advisories`, `docs`, `README.md`): no mention of `huf_decompress` or `HUF_decompress4X2_usingDTable_internal`.

Variants checked:
- `xenidx.py similar r44:xen/common/zstd/huf_decompress.c:HUF_decompress4X2_usingDTable_internal -k 10` returned `HUF_decompress4X4_usingDTable_internal` as rank 2 (score 0.9783), which has the exact same bug (reported as `X44-0366-02` below). The 1-stream variants (`HUF_decompress1X2_usingDTable_internal`, `HUF_decompress1X4_usingDTable_internal`) do not split `dst` into four segments and do not have this bug. `HUF_decompress4X_hufOnly_wksp` enforces `cSrcSize < dstSize`, so via that path `dstSize > cSrcSize >= 12`.
- `xenidx.py query --tree r44 "four stream huffman decompression segment size exceeds destination buffer end" -k 10` returned no other 4-stream splitters outside `huf_decompress.c`.

Ratings:
- `defect: low` - real 1-2 byte write past `dst + dstSize` inside `HUF_decompress4X2_usingDTable_internal` for `dstSize in {1, 2, 5}`, but Xen's sole caller passes the fixed 131,080-byte `dctx->litBuffer` and immediately overwrites the trailing 8 bytes with zeroes, preventing actual out-of-object memory corruption in Xen today.
- `trigger under Qubes defaults: low` - BOOT-only `.init.text` code that only decompresses the trusted dom0 kernel at hypervisor boot; unreachable from any untrusted guest, stub domain, or driver domain.

## LEAD X44-0366-02 | xen/common/zstd/huf_decompress.c:733 | code-note: HUF_decompress4X4_usingDTable_internal lacks dstSize < 6 check and writes past dst + dstSize for dstSize in {1, 2, 5}

Type: `code-note` (not security; boot-only trusted dom0 kernel decompression, masked in Xen's sole caller by fixed-size `dctx->litBuffer`).

Path from entry point to line:
1. `xen/arch/x86/setup.c:2212` `create_dom0()`
2. `xen/arch/x86/dom0_build.c:630` `construct_dom0()` -> `xen/arch/x86/pv/dom0_build.c:429` `dom0_construct_pv()` or `xen/arch/x86/hvm/dom0_build.c:667` `pvh_load_kernel()`
3. `xen/arch/x86/bzimage.c:130` `bzimage_parse()` -> `xen/common/decompress.c:35` `decompress()` -> `xen/common/unzstd.c:145` `unzstd()` -> `xen/common/unzstd.c:105` `decompress_single()`
4. `xen/common/zstd/decompress.c:1727` `ZSTD_decompressDCtx()` -> `ZSTD_decompressMultiFrame()` -> `ZSTD_decompressFrame()` -> `ZSTD_decompressBlock_internal()` -> `xen/common/zstd/decompress.c:442` `ZSTD_decodeLiteralsBlock()`
5. On a compressed block with `litEncType == set_repeat` (after an earlier compressed literals block built an X4 table so `dctx->litEntropy == 1` and `dtd.tableType == 1`) and `lhlCode` in `{1, 2, 3}` (`singleStream == 0`): `xen/common/zstd/decompress.c:495` calls `HUF_decompress4X_usingDTable(dctx->litBuffer, litSize, istart + lhSize, litCSize, dctx->HUFptr)`
6. `xen/common/zstd/huf_decompress.c:849` `HUF_decompress4X_usingDTable()` dispatches to `xen/common/zstd/huf_decompress.c:705` `HUF_decompress4X4_usingDTable_internal()`.

What goes wrong:
Like `HUF_decompress4X2_usingDTable_internal`, `HUF_decompress4X4_usingDTable_internal` checks `cSrcSize < 10` (line 707) and `length4 > cSrcSize` (line 744), but omits a `dstSize < 6` check before computing (`xen/common/zstd/huf_decompress.c:732-736`):

```c
size_t const segmentSize = (dstSize + 3) / 4;
BYTE *const opStart2 = ostart + segmentSize;
BYTE *const opStart3 = opStart2 + segmentSize;
BYTE *const opStart4 = opStart3 + segmentSize;
```

For `dstSize` in `{1, 2, 5}`, `opStart4 > oend` (and `opStart3 > oend` when `dstSize == 1`), so lines 800-801 (`HUF_decodeStreamX4(op2, &bitD2, opStart3, ...)` and `HUF_decodeStreamX4(op3, &bitD3, opStart4, ...)`) write 1-2 bytes past `dst + dstSize` (`ostart[1..2]` for `dstSize == 1`, `ostart[2]` for `dstSize == 2`, `ostart[5]` for `dstSize == 5`). For `dstSize >= 6` (and `{0, 3, 4}`), all main-loop and tail writes stay strictly within `[ostart, oend)` (verified algebraically and exhaustively over `0..131072`: `op3` can advance at most twice as fast as `op4`, giving `op3_last + 7 <= oend + (dstSize - 4 * segmentSize) - 9 <= oend - 9`).

As in `X44-0366-01`, Xen's sole caller `ZSTD_decodeLiteralsBlock` passes `dctx->litBuffer` (131,080 bytes) and zeroes 8 bytes at `dctx->litBuffer + dctx->litSize` at `decompress.c:506`, so the write stays within `dctx->litBuffer` in Xen's current build.

Preconditions under Qubes defaults:
- `CONFIG_X86=y` (default in Qubes `xen/.config`).
- Requires a malformed ZSTD-compressed dom0 kernel image at boot; unreachable by any untrusted guest, stub domain, or driver domain.

Duplicate search:
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical (`git log -L 730,745:xen/common/zstd/huf_decompress.c` shows only initial import commit `d6627cf1b6`).
- `r43`: byte-identical to `r44`.
- `xsa-history.tsv`: no XSAs touch `xen/common/zstd/huf_decompress.c`.
- Tracker (`/srv/qubes-lab/tracker/advisories`, `docs`, `README.md`): no mention.

Variants checked:
- Sibling `HUF_decompress4X2_usingDTable_internal` (`X44-0366-01`). All other `HUF_*` functions in `huf_decompress.c` were audited and do not have this issue.

Ratings:
- `defect: low` - real 1-2 byte write past `dst + dstSize` inside `HUF_decompress4X4_usingDTable_internal` for `dstSize in {1, 2, 5}`, masked in Xen's sole caller by the fixed 131,080-byte `dctx->litBuffer` and trailing zero-fill.
- `trigger under Qubes defaults: low` - BOOT-only `.init.text` code for trusted dom0 kernel decompression; not reachable from guests.

## Additional dead-code observation (not a lead)

`ZSTD_stackAllocAll()` (`xen/common/zstd/zstd_common.c:50-55`) computes `*size = (BYTE const *)stack->end - (BYTE *)ZSTD_PTR_ALIGN(stack->ptr)` without checking `ZSTD_PTR_ALIGN(stack->ptr) <= stack->end`. If `ZSTD_PTR_ALIGN(stack->ptr) > stack->end` (for instance after a failed `ZSTD_stackAlloc`, which leaves `stack->ptr > stack->end`, or with an unaligned `stack->end`), `*size` underflows to near `SIZE_MAX`, and `stack_push(stack, *size)` wraps `ptr + *size` back to `stack->end`, returning an out-of-bounds pointer with a huge `*size`. This is recorded only as an observation because `ZSTD_stackAllocAll()` has zero callers anywhere in Xen or tools (dead outline code in `unzstd.init.o`).
