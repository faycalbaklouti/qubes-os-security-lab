# Findings — Chunk X44-0355 (`xen/common/lz4/decompress.c:1-340`)

Both leads below are marked `code-note` (not security under the Qubes OS threat model). All four functions in `xen/common/lz4/decompress.c` stay in class `BOOT`: the two compiled functions (`lz4_uncompress`, `lz4_decompress`) are `__init` boot-time dom0 kernel decompression code unmapped by `init_done()` before dom0 or any guest runs, and the two `*_unknownoutputsize` functions are not compiled in `r44`.

## LEAD X44-0355-01 | xen/common/lz4/decompress.c:63 | code-note: unbounded input reads in lz4_uncompress() because lz4_decompress() discards *src_len

- **Classification:** `code-note` (not security — boot-only `__init` code reading the trusted host-bootloader dom0 kernel module; no untrusted guest, stub domain, or driver domain can reach it).
- **Path:**
  1. `xen/arch/x86/setup.c:2212` (`__start_xen()`) calls `create_dom0(bi)`.
  2. `xen/arch/x86/setup.c:1122` (`create_dom0()`) calls `construct_dom0(bd)` on the bootloader-supplied dom0 kernel module (`bi->mods[0]`).
  3. `xen/arch/x86/dom0_build.c:643,645` (`construct_dom0()`) calls `dom0_construct_pvh(bd)` or `dom0_construct_pv(bd)`.
  4. `xen/arch/x86/hvm/dom0_build.c:667` (`pvh_load_kernel()`) or `xen/arch/x86/pv/dom0_build.c:429` (`dom0_construct()`) calls `bzimage_parse(image_base, &image_start, &image_len)`.
  5. `xen/arch/x86/bzimage.c:130` (`bzimage_parse()`) calls `decompress(*image_start, orig_image_len, image_base)`.
  6. `xen/common/decompress.c:32` (`decompress()`) dispatches on magic `\x02\x21` to `unlz4(inbuf, len, NULL, NULL, outbuf, NULL, error)`.
  7. `xen/common/unlz4.c:124` (`unlz4()`) calls `lz4_decompress(inp, &chunksize, outp, dest_len)` (under `#if defined(__XEN__) || defined(__MINIOS__)`).
  8. `xen/common/lz4/decompress.c:311` (`lz4_decompress()`) ignores `*src_len` on entry and calls `lz4_uncompress(src, dest, actual_dest_len)`.
  9. `xen/common/lz4/decompress.c:63,68-70,84,90,95,105-107` (`lz4_uncompress()`) reads from `ip` without any upper bound on the input buffer.
  10. `xen/arch/x86/setup.c:832,853-865` (`init_done()`) frees and unmaps `__init_begin..__init_end` (including `common/unlz4.init.o`) before dom0 or any guest runs.
- **Defect (plain code terms):**
  `lz4_decompress()` (`xen/common/lz4/decompress.c:305-319`) receives `size_t *src_len` initialized by `unlz4()` to the 32-bit chunk length `chunksize`, yet never passes `*src_len` into `lz4_uncompress()` (`decompress.c:49-166`). `lz4_uncompress()` accepts only `(source, dest, osize)` and has no input-end pointer (`iend`), so every read through `ip` can read arbitrarily past the end of the compressed input buffer whenever a chunk is truncated, malformed, or shorter than needed to produce `osize` bytes:
  ```c
  /* xen/common/lz4/decompress.c:311 */
  input_len = lz4_uncompress(src, dest, actual_dest_len);
  ```
  ```c
  /* xen/common/lz4/decompress.c:63-108 */
  token = *ip++;
  length = (token >> ML_BITS);
  if (length == RUN_MASK) {
      size_t len;
      len = *ip++;
      for (; len == 255; length += 255)
          len = *ip++;
      length += len;
  }
  ...
  memcpy(op, ip, length);         /* line 84: unbounded read of length bytes from ip */
  ...
  LZ4_WILDCOPY(ip, op, cpy);      /* line 90: 8-byte wild copy read-ahead from ip */
  ...
  LZ4_READ_LITTLEENDIAN_16(ref, cpy, ip); /* line 95: 2-byte read from ip */
  ...
  if (length == ML_MASK) {
      for (; *ip == 255; length += 255)   /* lines 105-107: unbounded 0xff scan */
          ip++;
      length += *ip++;
  }
  ```
  Related code-quality / UB issues in the same call pair:
  - `lz4_decompress()` (`decompress.c:311`) silently narrows `size_t actual_dest_len` to `int osize` without checking `actual_dest_len <= INT_MAX` (cannot trigger through `unlz4()`, which caps `dest_len` at `8 MiB`, but is an unchecked narrowing in the public `__init` API).
  - `lz4_uncompress()` forms `oend - COPYLENGTH` (`decompress.c:76,131`) before `dest` when `osize < COPYLENGTH` (8) and computes `op + length` (`decompress.c:75,130`) before checking remaining output space (C pointer arithmetic UB, and on 32-bit builds `size_t length` can wrap during long `0xff` runs).
  - `xen/common/lz4/defs.h:42-55` defines `U16_S`/`U32_S`/`U64_S` without `__packed` under `CONFIG_HAVE_EFFICIENT_UNALIGNED_ACCESS=1` (`xen/arch/x86/include/asm/config.h:14`), causing unaligned struct pointer dereferences in `PUT4`/`PUT8` (C alignment UB, though tolerated by x86_64 GCC with `-mno-sse`).
- **Preconditions (with Qubes defaults):**
  - `CONFIG_X86=y` (default in Qubes `xen/.config`; `xen/common/Makefile:67` compiles `common/unlz4.init.o`), `__XEN__` defined, `LZ4_ARCH64=1`, `CONFIG_HAVE_EFFICIENT_UNALIGNED_ACCESS=1`.
  - `CONFIG_XSM=n` (default dummy policy; irrelevant because the code runs during host boot before any domain starts), `CONFIG_PV32=n`, `CONFIG_SHADOW_PAGING=n`.
  - Requires a malformed or truncated LZ4-compressed (`\x02\x21`) dom0 kernel image provided by the host bootloader as `bi->mods[0]`. Dom0 and the host bootloader are trusted under the Qubes threat model.
  - In `r44`, Linux dom0 `libxenguest.so` does not compile `xen/common/lz4/decompress.c` (`tools/libs/guest/xg_dom_bzimageloader.c:625-752` uses system `<lz4.h>` `LZ4_decompress_safe`, and `xg_dom_decompress_unsafe_lz4.c` is only compiled when `CONFIG_LIBXC_MINIOS=y` per `tools/libs/guest/Makefile.common:58-65`). Qubes also boots qubes from dom0-supplied kernels (in-VM kernels are loaded inside the qube by GRUB/pvgrub2).
- **Duplicate search:**
  - **Newest upstream tree** (`/srv/qubes-lab/repos/xen`, `dev-qubes` at `119f9b8f47`): `xen/common/lz4/decompress.c` is byte-identical to `r44` (`diff -u` empty); last commit touching `xen/common/lz4/decompress.c` is `d9b1620aa4` (`unlz4: replace INIT`). Still unfixed upstream. (Commit `38492dc098` switched `tools/libs/guest` to system `liblz4`, and `487f7e945a` removed MiniOS parts from `libxenguest`.)
  - **`xsa-history.tsv`:** `-` (no XSAs recorded for `xen/common/lz4/decompress.c` or `xen/common/unlz4.c`).
  - **Other tree (`r43`, Xen 4.19.6 + Qubes `release4.3` rel 9):** `xen/common/lz4/decompress.c` is byte-identical (`r43-delta.tsv`: 0 changed lines).
  - **Public tracker (`/srv/qubes-lab/tracker`):** Already covered as non-security outside-threat-model hardening in `advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md` and `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`, with verified patch `patches/verified/post-saturation/p1-xen-419/0011-lz4-bound-input-reads-and-output-chunks-in-the-hyper.patch`.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/lz4/decompress.c:lz4_uncompress` top hits: `lz4_uncompress_unknownoutputsize` (same file, lines 170–299, `not-built` in `r44`, checks `iend` in its main loop and literal/match loops, though it has pointer-underflow UB at `:201-202` and accepts truncated matchlength at `:236-242` and `src_len > INT_MAX` narrowing at `:329`), `lz4_decompress` (covered here), `xen/common/unlz4.c:unlz4` (chunk `X44-0357`, caller of `lz4_decompress`), `xen/common/lzo.c:lzo1x_decompress_safe`, `xen/common/unlzo.c:unlzo`, `xen/common/xz/dec_lzma2.c:dict_uncompressed`, `xen/common/zstd/decompress.c:ZSTD_execSequence` (all separate BOOT chunks).
  - `xenidx.py query --tree r44 "decompressor reads compressed input buffer without checking input end bound"` top hits: `xen/common/decompress.c:decompress`, `xen/common/lz4/decompress.c:lz4_decompress`, `xen/common/unzstd.c:decompress_single`, `xen/common/bunzip2.c:read_bunzip`, `xen/common/unlzo.c:unlzo`, `xen/common/xz/dec_stream.c:dec_block` (other boot decompressors in separate BOOT chunks).
- **Ratings:**
  - `defect: high` — unconditional out-of-bounds read past the input buffer on any truncated or malformed LZ4 stream because `lz4_uncompress()` takes no input length and `lz4_decompress()` drops `*src_len`.
  - `trigger under Qubes defaults: low` — boot-only `__init` code run solely on the trusted dom0 kernel boot module (`bi->mods[0]`) and unmapped in `init_done()` before dom0 or any guest starts; unreachable from any HVM/PVH qube, stub domain, or driver domain.

## LEAD X44-0355-02 | xen/common/lz4/decompress.c:99 | code-note: lz4_uncompress() accepts zero match offset and reads uninitialized destination memory

- **Classification:** `code-note` (not security — boot-only `__init` code on the trusted dom0 kernel module; no untrusted domain can reach it).
- **Path:**
  Same boot-only call chain as `X44-0355-01`: `__start_xen()` (`xen/arch/x86/setup.c:2212`) -> `create_dom0()` (`setup.c:1122`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:643,645`) -> `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:667`) / `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:429`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) -> `decompress()` (`xen/common/decompress.c:32`) -> `unlz4()` (`xen/common/unlz4.c:124`) -> `lz4_decompress()` (`xen/common/lz4/decompress.c:311`) -> `lz4_uncompress()` (`xen/common/lz4/decompress.c:95-126`).
- **Defect (plain code terms):**
  After reading the 16-bit little-endian match offset (`LZ4_READ_LITTLEENDIAN_16(ref, cpy, ip)` sets `ref = cpy - get_unaligned_le16(ip)`), `lz4_uncompress()` checks only `ref < dest` and never rejects `offset == 0` (`ref == cpy`, i.e. `ref == op`):
  ```c
  /* xen/common/lz4/decompress.c:95-100 */
  LZ4_READ_LITTLEENDIAN_16(ref, cpy, ip);
  ip += 2;

  /* Error: offset create reference outside destination buffer */
  if (unlikely(ref < (BYTE *const) dest))
      goto _output_error;
  ```
  When the 16-bit offset is `0`, `ref == op >= dest`, so the check passes. Execution enters the `(op - ref) < STEPSIZE` branch (`decompress.c:111-126`) with `op - ref == 0` (`dec64table[0] == 0`, `dec32table[0] == 0`), where `op[0..3] = ref[0..3]` and `PUT4(ref, op)` read 8 uninitialized bytes from the destination buffer at `op[0..7]` and write them back, leaving `op = orig_op + 8` and `ref = orig_op + 4`; any remaining match length then replicates those uninitialized bytes across the destination buffer via `LZ4_SECURECOPY` (`decompress.c:143,157`). Output writes stay within `[dest, oend)` because `orig_op <= oend - COPYLENGTH`, but invalid LZ4 input with `offset == 0` reads and propagates uninitialized memory instead of failing.
  (The unbuilt `#else` sibling `lz4_uncompress_unknownoutputsize()` at `decompress.c:224-227` has the identical missing `ref == cpy` check.)
- **Preconditions (with Qubes defaults):**
  Same as `X44-0355-01`: `CONFIG_X86=y`, `__XEN__` defined, `LZ4_ARCH64=1`, `CONFIG_XSM=n`, `CONFIG_PV32=n`, `CONFIG_SHADOW_PAGING=n`; requires a malformed LZ4-compressed dom0 kernel boot module (`bi->mods[0]`) supplied by the trusted host bootloader containing a `0x0000` match offset.
- **Duplicate search:**
  - **Newest upstream tree** (`/srv/qubes-lab/repos/xen`, `dev-qubes` at `119f9b8f47`): byte-identical, still unfixed upstream.
  - **`xsa-history.tsv`:** `-` (no XSAs recorded for `xen/common/lz4/decompress.c` or `xen/common/unlz4.c`).
  - **Other tree (`r43`):** byte-identical (`0` changed lines).
  - **Public tracker (`/srv/qubes-lab/tracker`):** Already covered as non-security outside-threat-model hardening in `advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md` and patch `patches/verified/saturation/s1-xen-boot/0010-tools-libs-guest-xen-lz4-verify-LZ4-output-length-an.patch` (and `patches/verified/post-saturation/p1-xen-419/0011-lz4-bound-input-reads-and-output-chunks-in-the-hyper.patch`).
- **Variants (`xenidx.py`):**
  Same `xenidx.py` similar/query run as `X44-0355-01`; the direct sibling in this file is `lz4_uncompress_unknownoutputsize()` (`xen/common/lz4/decompress.c:226`), which is `not-built` in `r44`.
- **Ratings:**
  - `defect: medium` — reads and replicates uninitialized destination buffer memory on an invalid zero match offset (`ref == cpy`) instead of rejecting the stream, while remaining within `[dest, oend)`.
  - `trigger under Qubes defaults: low` — boot-only `__init` code run solely on the trusted dom0 kernel boot module (`bi->mods[0]`) and unmapped in `init_done()`; unreachable from any untrusted qube, stub domain, or driver domain.
