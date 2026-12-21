# Findings for X44-0352 (`xen/common/gzip/gunzip.c`, `xen/common/gzip/inflate.c`)

Class check summary: all 15 functions remain `BOOT` (0 class changes; see `CLASS.md`). No untrusted qube, stub domain, or driver domain can reach any function in this chunk under Qubes OS defaults. Both leads below are `code-note` memory-safety defects in boot-only dom0 kernel decompression code, not security issues under the Qubes OS threat model.

## LEAD X44-0352-01 | xen/common/gzip/inflate.c:606 | code-note: ~2 GiB out-of-bounds read in inflate_codes when back-reference distance exceeds w

- **Category:** `code-note` (not security; boot-only dom0 kernel decompression)
- **Path:**
  - `xen/arch/x86/setup.c:2212` `__start_xen()` -> `create_dom0(bi)`
  - `xen/arch/x86/setup.c:1122` `create_dom0()` -> `construct_dom0(bd)`
  - `xen/arch/x86/dom0_build.c:643,645` `construct_dom0()` -> `dom0_construct_pvh(bd)` / `dom0_construct_pv(bd)`
  - `xen/arch/x86/pv/dom0_build.c:429` `dom0_construct()` and `xen/arch/x86/hvm/dom0_build.c:667` `pvh_load_kernel()` -> `bzimage_parse(image_base, &image_start, &image_len)`
  - `xen/arch/x86/bzimage.c:129` `bzimage_parse()` -> `perform_gunzip(image_base, *image_start, orig_image_len)`
  - `xen/common/gzip/gunzip.c:129` `perform_gunzip()` -> `gunzip(s)`
  - `xen/common/gzip/inflate.c:1164` `gunzip()` -> `inflate(s)` -> `inflate_block(s, &e)` (`1018`) -> `inflate_fixed(s)` (`994`) or `inflate_dynamic(s)` (`990`) -> `inflate_codes(s, tl, td, bl, bd)` (`756`, `937`)
  - `xen/common/gzip/inflate.c:606-618`
- **Defect:**
  `xen/common/gzip/gunzip.c:7` defines `#define WSIZE 0x80000000U` (2 GiB) so `s->window` points directly at the linear output buffer (`output`) rather than a 32 KiB circular sliding window. In `inflate_codes()`, decoded LZ77 back-reference distances (`t->v.n + ((unsigned)b & mask_bits[e])`, range 1..32768) are subtracted from `w` without checking `distance <= w`:

  ```c
  /* xen/common/gzip/gunzip.c:7 */
  #define WSIZE           0x80000000U

  /* xen/common/gzip/inflate.c:606-618 */
  d = w - t->v.n - ((unsigned)b & mask_bits[e]);
  DUMPBITS(e);
  Tracevv((stderr,"\\[%d,%d]", w-d, n));

  /* do the copy */
  do {
      n -= (e = (e = WSIZE - ((d &= WSIZE-1) > w ? d : w)) > n ? n : e);
      if (w - d >= e)         /* (this test assumes unsigned comparison) */
      {
          memcpy(s->window + w, s->window + d, e);
          w += e;
          d += e;
      }
  ```

  When the decoded distance exceeds `w` (for example, `w == 0` and distance `1`), unsigned 32-bit subtraction underflows `d` into `[0xffff8000U, 0xffffffffU]`. Masking with `WSIZE - 1` (`0x7fffffffU`) maps `d` to `[0x7fff8000U, 0x7fffffffU]` (2 GiB minus 32 KiB up to 2 GiB minus 1). Because `d > w` and unsigned `w - d >= 0x80000001U >= e`, execution enters the `memcpy` branch and reads `min(distance - w, n)` bytes from `s->window + [0x7fff8000U..0x7fffffffU]`, nearly 2 GiB past the start of the boot module's bootstrap mapping (`PAGE_ALIGN(headroom + compressed_size)`).
- **Preconditions under Qubes defaults:**
  - Qubes OS x86_64 defaults: `CONFIG_XSM` is not set, `CONFIG_PV32` is not set, `CONFIG_DEVICE_TREE_PARSE` is not set, `CONFIG_DEBUG` is not set.
  - Only runs during early Xen boot on the bootloader-supplied dom0 kernel module (`bi->mods[0]`) when compressed with gzip. `gunzip.init.o` resides in `.init.*` and is zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:847-870`) before any guest domain can exist.
  - Triggering requires a malformed or corrupted dom0 kernel gzip stream containing a back-reference distance greater than the number of bytes already emitted (`w`).
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, inspected 2026-12-21): unfixed. `git log -L 605,630:xen/common/gzip/inflate.c` shows only the 2024 `struct gunzip_state` refactor (`02e32883f3`, `461eacc76b`, `fd273a5690`); the only later commit in `xen/common/gzip/` is `aa0b5c26fe` (`process_pending_softirqs()` in `inflate()`).
  - `xsa-history.tsv`: no XSA entries for `xen/common/gzip/gunzip.c` or `xen/common/gzip/inflate.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no existing finding, advisory, or proof for `inflate_codes` or `xen/common/gzip/`.
  - Tree `r43`: identical code (`diff` between `r43` and `r44` under `xen/common/gzip/` only removes two dead `case 0: break;` lines in `gunzip()`).
- **Variants checked:**
  - `xenidx.py similar r44:xen/common/gzip/inflate.c:inflate_codes -k 10`: within this chunk, `inflate_codes` is the only function performing LZ77 back-reference copies (`inflate_stored`, `inflate_fixed`, `inflate_dynamic`, `inflate_block`, `inflate`, `huft_build`, `gunzip` do not perform back-reference copies). Other top hits (`xen/common/bunzip2.c:read_bunzip`, `get_next_block`) and `xenidx.py query` hits (`xen/common/lz4/decompress.c`, `xen/common/xz/dec_lzma2.c`, `xen/common/zstd/decompress.c`) belong to other chunks.
- **Ratings:**
  - `defect: medium` — deterministic spatial memory-safety bug (~2 GiB out-of-bounds `memcpy` read from `s->window + 0x7fff8000..0x7fffffff` on any invalid back-reference distance `> w`), leading to a boot-time page fault or copying unrelated adjacent memory into the decompressed output.
  - `trigger under Qubes defaults: low` — boot-only `__init` code executed exclusively on the trusted bootloader-supplied dom0 kernel image and discarded before any untrusted domain starts; unreachable from any HVM/PVH qube, stub domain, or driver domain.

## LEAD X44-0352-02 | xen/common/gzip/gunzip.c:109 | code-note: unbounded write past output buffer in perform_gunzip, inflate_codes, and inflate_stored

- **Category:** `code-note` (not security; boot-only dom0 kernel decompression)
- **Path:**
  - Buffer sizing: `xen/arch/x86/setup.c:1521` `__start_xen()` -> `bzimage_headroom()` (`xen/arch/x86/bzimage.c:94-103`), which sizes `headroom` from the 4-byte gzip ISIZE trailer (`*(uint32_t *)(image + image_len - 4)`), and `xen/arch/x86/setup.c:1602,1616-1619`, which reserves `PAGE_ALIGN(headroom + bm->size)` for in-place decompression (`output = image_base`, `input = image_base + headroom`).
  - Decompression: `xen/arch/x86/setup.c:2212` `__start_xen()` -> `create_dom0()` -> `construct_dom0()` -> `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:429`) or `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:667`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:129`) -> `perform_gunzip(image_base, *image_start, orig_image_len)` (`xen/common/gzip/gunzip.c:109-141`) -> `gunzip(s)` (`inflate.c:1164`) -> `inflate(s)` (`inflate.c:1018`) -> `inflate_block(s, &e)` -> `inflate_codes()` (`inflate.c:574,615,621`) and `inflate_stored()` (`inflate.c:678`).
- **Defect:**
  `perform_gunzip()` accepts no output buffer size parameter and `struct gunzip_state` carries no output capacity field:

  ```c
  /* xen/common/gzip/gunzip.c:109-125 */
  __init int perform_gunzip(char *output, char *image, unsigned long image_len)
  {
      ...
      s->window = (unsigned char *)output;
      s->inbuf = (unsigned char *)image;
      s->insize = image_len;
      s->inptr = 0;
      s->bytes_out = 0;
  ```

  Both output-writing routines (`inflate_codes()` at `inflate.c:574,615,621` and `inflate_stored()` at `inflate.c:678`) write into `s->window[w++]` / `memcpy(s->window + w, ...)` checking only `if (w == WSIZE)` where `WSIZE` is `0x80000000U` (2 GiB). If a deflate stream expands beyond the allocated buffer size (for example when the 4-byte ISIZE trailer used by `bzimage_headroom()` does not match the actual decompressed length), writes first overwrite the unread compressed input in place at `image_base + headroom` and then overflow past the end of the boot module buffer (up to 2 GiB) into adjacent boot memory or unmapped addresses. The length check `if ( orig_len != s->bytes_out )` in `gunzip()` (`inflate.c:1206-1210`) runs only after `inflate(s)` has already completed and overwritten memory out of bounds. Additionally, if output reaches `WSIZE` (2 GiB), `flush_window()` (`gunzip.c:92-93`) resets `s->wp = 0` without advancing `s->window`, wrapping writes back to `s->window[0]`.
- **Preconditions under Qubes defaults:**
  - Qubes OS x86_64 defaults: `CONFIG_XSM` is not set, `CONFIG_PV32` is not set, `CONFIG_DEVICE_TREE_PARSE` is not set, `CONFIG_DEBUG` is not set.
  - Only runs during early Xen boot on the bootloader-supplied gzip dom0 kernel image; `gunzip.init.o` is zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:847-870`) before any guest domain exists.
  - Triggering requires a corrupted or malformed dom0 kernel gzip image whose deflate payload decompresses to more bytes than the ISIZE-derived buffer (`headroom + compressed_size`). (On non-x86 `CONFIG_DEVICE_TREE_PARSE` builds, `xen/common/device-tree/kernel.c:65-76` similarly allocates `1 << get_order_from_bytes(output_size)` pages from ISIZE and calls `perform_gunzip()` with no bound.)
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, inspected 2026-12-21): unfixed. `git log -L 109,141:xen/common/gzip/gunzip.c` confirms `perform_gunzip()` still takes no output-size argument.
  - `xsa-history.tsv`: no XSA entries for `xen/common/gzip/gunzip.c` or `xen/common/gzip/inflate.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no existing finding, advisory, or proof for `perform_gunzip` or `xen/common/gzip/`.
  - Tree `r43`: identical code.
- **Variants checked:**
  - `xenidx.py similar r44:xen/common/gzip/gunzip.c:perform_gunzip -k 10` and `xenidx.py query --tree r44 "decompression writes output buffer without checking output length or back-reference distance underflow" -k 10`: within this chunk, the unchecked `s->window` write sites are `inflate_codes` (`inflate.c:574,615,621`) and `inflate_stored` (`inflate.c:678`). Outside this chunk, `xen/common/decompress.c:decompress()` (`bunzip2`, `unxz`, `unlzma`, `unlzo`, `unlz4`, `unzstd`) also lacks an `outlen` parameter (covered by other chunks).
- **Ratings:**
  - `defect: high` — clear deterministic out-of-bounds write past `output` (up to 2 GiB) whenever decompressed output exceeds the ISIZE-estimated allocation, with length validation occurring only post-hoc in `gunzip()`.
  - `trigger under Qubes defaults: low` — boot-only `__init` code executed exclusively on the trusted bootloader-supplied dom0 kernel image and discarded before any untrusted domain starts; unreachable from any HVM/PVH qube, stub domain, or driver domain.
