# Findings for Chunk X44-0358

All four files in chunk `X44-0358` (`xen/common/unlzo.c`, `xen/common/unxz.c`, `xen/common/unzstd.c`, `xen/common/warning.c`) remain **BOOT** class. None of the 10 functions is reachable by an HVM/PVH qube, a stub domain, or a driver domain under Qubes OS defaults. There are **no security leads**. One clear memory-safety defect in an unused streaming-input branch of `unlzo()` is recorded below as a **`code-note`** lead.

## LEAD X44-0358-01 | xen/common/unlzo.c:173 | code-note: unlzo() passes NULL input instead of in_buf to parse_header() and ignores fill() return value in streaming mode

- **Classification:** `code-note` (not security).
- **Path:**
  - Hypervisor boot path (only built path in Xen): `xen/arch/x86/setup.c:2212` (`create_dom0()`) -> `xen/arch/x86/pv/dom0_build.c:429` (`dom0_construct()`) or `xen/arch/x86/hvm/dom0_build.c:667` (`pvh_load_kernel()`) -> `xen/arch/x86/bzimage.c:130` (`bzimage_parse()`) -> `xen/common/decompress.c:29` (`decompress()`) -> `xen/common/unlzo.c:124` (`unlzo()`).
  - Mini-OS tools path (not built in Qubes dom0 `libxenguest`): `tools/libs/guest/xg_dom_decompress_unsafe_lzo1x.c:43` (`xc_try_lzo1x_decode()`) -> `tools/libs/guest/xg_dom_decompress_unsafe.c:36` (`xc_dom_decompress_unsafe()`) -> `unlzo()`.
  - Neither path passes `fill != NULL`; both pass a non-NULL `input` buffer and `fill = NULL`.
- **Defect (plain code terms):**
  In `xen/common/unlzo.c:150-178`, `unlzo()` explicitly implements a streaming-input mode when `input == NULL`, `fill != NULL`, and `posp != NULL`: it allocates `in_buf` (`lzo1x_worst_compress(LZO_BLOCK_SIZE)` = 278,595 bytes) at line 159 and populates it with `fill(in_buf, lzo1x_worst_compress(LZO_BLOCK_SIZE))` at line 171. Line 173 then passes `input` (which is guaranteed `NULL` on that branch) instead of `in_buf` to `parse_header(input, &skip, in_len)`:
  ```c
  158 	} else {
  159 		in_buf = malloc(lzo1x_worst_compress(LZO_BLOCK_SIZE));
  160 		if (!in_buf) {
  161 			error("Could not allocate input buffer");
  162 			goto exit_1;
  163 		}
  164 	}
  165 	in_buf_save = in_buf;
  166
  167 	if (posp)
  168 		*posp = 0;
  169
  170 	if (fill)
  171 		fill(in_buf, lzo1x_worst_compress(LZO_BLOCK_SIZE));
  172
  173 	if (!parse_header(input, &skip, in_len)) {
  174 		error("invalid header");
  175 		goto exit_2;
  176 	}
  ```
  When `in_len >= HEADER_SIZE_MIN` (33), `parse_header()` immediately dereferences `NULL` at `xen/common/unlzo.c:83` (`*parse++`). In addition, both calls to `fill()` (lines 171 and 247) discard the return value and never update `in_len`, so even if `in_buf` were passed instead of `input`, `in_len` would not bound the bytes actually placed in `in_buf` (failing immediately if `in_len < 33`, or permitting reads past the allocated `in_buf` if `in_len > lzo1x_worst_compress(LZO_BLOCK_SIZE)`).
- **Preconditions under Qubes defaults:**
  - Reachability to `unlzo()` itself is strictly boot-only in Xen: `xen/common/Makefile:67` compiles `unlzo.init.o` with `-DINIT_SECTIONS_ONLY` (`xen/Rules.mk:133,273`), and `xen/arch/x86/setup.c:852-867` (`init_done()`) zeros, unmaps, and frees all `.init.*` pages immediately after unpausing dom0. Only the trusted dom0 kernel boot module (`bi->mods[0]`) is ever passed to `decompress()`.
  - In `tools/libs/guest/Makefile.common:58-66`, `xg_dom_decompress_unsafe_lzo1x.o` is built only under `ifeq ($(CONFIG_LIBXC_MINIOS),y)` (Mini-OS stubdoms; Qubes default: disabled/not built in dom0 `libxenguest`, which uses system `liblzo2` via `xg_dom_bzimageloader.c` under `#ifndef __MINIOS__` and loads dom0-supplied kernels).
  - Even at boot or in Mini-OS, no caller in the Xen tree calls `unlzo()` with `fill != NULL` (`xen/common/decompress.c:29` and `tools/libs/guest/xg_dom_decompress_unsafe.c:36` both pass `fill = NULL` and a non-NULL `input`). Triggering this defect requires a caller to use the streaming `fill != NULL` API.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `xen/common/unlzo.c` is byte-identical to `r44`. `git log -L 150,178:xen/common/unlzo.c` shows only `d371fcc85b` ("x86: allow LZO compressed bzImage to be used as Dom0 kernel") and `e774c4ed45` ("Decompressors: check input size in unlzo.c"); `314dbb3238` ("unlzo: fix input buffer free") fixed `free(in_buf_save)` on the same `!input` path, leaving line 173 unfixed.
  - Other tree (`r43`): identical bug at `xen/common/unlzo.c:166` (7-line offset from the shorter `get_unaligned_be*` helpers in `r43`).
  - `xsa-history.tsv`: no XSAs for `xen/common/unlzo.c` (`-`).
  - Tracker (`/srv/qubes-lab/tracker`): no existing advisory, finding, or issue for `unlzo` (only build logs and `XF44-0209/LEDGER.tsv` referencing `xen/include/xen/unaligned.h`).
- **Variants checked:**
  - `xenidx.py similar r44:xen/common/unlzo.c:unlzo` and `xenidx.py query --tree r44 "decompressor fill callback allocates buffer but parses NULL input pointer"`: inspected `unlz4.c:77-80` (passes `inp` correctly, not `input`), `unxz.c:194-250` (allocates `in` when `in == NULL` and passes `b.in = in`; note that an invalid `in == NULL && fill == NULL && flush == NULL` call would skip `if (must_free_in) free(in)` in the `else` branch, though passing neither `in` nor `fill` violates the API contract), `unzstd.c:182-200` (updates `in_buf = in_allocated` before `fill(in_buf, ...)` and checks `(int)in_len < 0`), `unlzma.c:79-92` (`rc_read` checks `rc->buffer_size <= 0`), and `bunzip2.c:114-126` (checks `bd->inbufCount <= 0`). None of the sibling decompressors in `X44-0358` repeats the `NULL input` pass-through bug.
- **Ratings:**
  - `defect: medium` — unambiguous NULL pointer dereference (`parse_header(NULL, ...)`) and discarded `fill()` byte count in an explicitly implemented streaming branch of `unlzo()`.
  - `trigger under Qubes defaults: low` — unreachable from any guest, stub domain, or driver domain (`.init.o` freed before dom0 unpauses; Mini-OS tools wrapper not built in Qubes), and not reached even by Xen boot or existing tools callers because all callers pass `fill = NULL`.

## Summary of Remaining Functions (Bug-Class Review)

All other 9 functions in `X44-0358` (`get_unaligned_be16`, `get_unaligned_be32`, `parse_header`, `unxz`, `handle_zstd_error`, `decompress_single`, `unzstd`, `warning_add`, `warning_print`) were reviewed line by line across bug classes (a)-(l) with no memory-safety defects found:
- `xen/common/unlzo.c`: `get_unaligned_be16` and `get_unaligned_be32` are not compiled in Xen (`#ifndef __XEN__`). `parse_header()` safely bounds all pointer advances (`in_len < HEADER_SIZE_MIN` = 33, `end - parse < 13`, `end - parse < l + 4`). On the active `input != NULL, fill == NULL` path in `unlzo()`, all input length subtractions are guarded (`in_len < 4`, `in_len < 8`, `src_len <= 0 || src_len > dst_len || src_len > in_len`), `dst_len <= LZO_BLOCK_SIZE`, and `lzo1x_decompress_safe()` error codes (`-1..-10`) do not truncate to `LZO_E_OK` (`0`) in `u8 r`. (Lack of an explicit `out_len` parameter when `output != NULL` is shared across the Linux-derived `decompress_fn` boot API and relies on the trusted dom0 bzImage trailer length used by `bzimage_headroom()`.)
- `xen/common/unxz.c`: `unxz()` validates all allocations (`s`, `b.out`, `in`), checks negative `fill()` returns and short `flush()` writes, and unwinds every allocation on error paths.
- `xen/common/unzstd.c`: `handle_zstd_error()` maps error codes to static strings; `decompress_single()` and `unzstd()` rely on `ZSTD_initStack()` safely rejecting `workspace == NULL` (`xen/common/zstd/zstd_common.c:39`), guard `out_len = ULONG_MAX - (unsigned long)out_buf` against end-address wrap, cap `params.windowSize <= ZSTD_WINDOWSIZE_MAX` (128 MiB), check every `ZSTD_*` error and `flush()` write, and free all allocations on exit.
- `xen/common/warning.c`: `warning_add()` bounds-checks `nr_warnings >= WARNING_ARRAY_SIZE` (20) before indexing `warnings[]` and receives only static literals or `static const char __initconst` strings from single-threaded BSP boot callers (`init_amd` is strictly gated on `c == &boot_cpu_data`; `stub_selftest` is disabled by `!CONFIG_SELF_TESTS` in Qubes `xen/.config`). `warning_print()` returns early when `!nr_warnings`, loops `i < nr_warnings`, prints with format-safe `printk("%s", warnings[i])`, and calls `process_pending_softirqs()` per warning and every 10 ms during the 3 s delay (confirming the XSA-273/XSA-297 watchdog fix commit `6bd1b4d35c05` is complete).
