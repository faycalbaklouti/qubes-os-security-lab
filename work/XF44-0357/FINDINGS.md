# Findings — X44-0357

No guest-reachable security vulnerabilities were found in chunk `X44-0357`.

Class verification moved `xen/common/pdx.c:__mfn_valid` from `BOOT` to `G` (reachable from PV stubdomains, HVM/PVH qubes, and driver domains via the `mfn_valid()` macro in `xen/arch/x86/include/asm/page.h:263`) and moved six runtime dom0-only functions (`set_pdx_range`, offset-compression `pdx_is_region_compressible`, `init_percpu_area`, `_free_percpu_area`, `free_percpu_area`, `cpu_percpu_callback`) from `BOOT` to `D0` (see `CLASS.md`).

Auditing `__mfn_valid` against bug classes `a`–`l` (`XEN-FINDER.template.md` METHOD step 4) found no security defect:
- **(a) Sizes/counts/indices:** `mfn >= max_page` runs first; `PFN_TBL_IDX(mfn)` unconditionally masks `(mfn >> pfn_index_shift) & 63` matching `pfn_bases[64]`, with `pfn_index_shift < 52 < 64`; `base == ~0UL` (unpopulated slot) short-circuits `mfn < base` for all `mfn != ~0UL` and is already rejected by `mfn >= max_page` for `mfn == ~0UL`; populated `base + pdx_region_size` cannot overflow 64-bit `unsigned long`, and all passing MFNs satisfy `pfn_to_pdx(mfn) < max_pdx <= FRAMETABLE_NR`, keeping `pfn_to_pdx(mfn) / PDX_GROUP_COUNT` within `pdx_group_valid[]`.
- **(b) Speculative array indexing:** `PFN_TBL_IDX(mfn)` is masked to `[0, 63]` by compile-time constant `PDX_TBL_MASK`, and `evaluate_nospec(invalid)` inserts `lfence` (`CONFIG_SPECULATIVE_HARDEN_BRANCH=y` in `r44`) before `pfn_to_pdx(mfn)` and `test_bit(..., pdx_group_valid)`.
- **(c)–(k) Guest memory, locking, refcounts, error paths, continuations, ASSERT/BUG, infoleaks, compat, XSM:** No guest-memory accesses, loops, refcounts, allocations, or `ASSERT`/`BUG` calls; PDX lookup tables are `__ro_after_init` and `max_page`/`pdx_group_valid` extend monotonically after `extend_frame_table()` in `memory_add()`.
- **(l) XSA history:** `xsa-history.tsv` lists no XSAs for any of the four files in this chunk.

Five clear boot-only memory-safety defects in `xen/common/unlz4.c` (2) and `xen/common/unlzma.c` (3) are recorded below as `code-note` leads (not security issues under the Qubes OS threat model, as both files are `.init.o` boot decompressors that see only the trusted dom0 kernel image and are unmapped after boot).

---

## LEAD X44-0357-01 | xen/common/unlz4.c:38 | code-note: short or NULL input underflow and unchecked input reads in unlz4

**Classification:** `code-note` (not security; boot-only dom0 kernel decompressor, unmapped after boot).

**Path:**
- Xen boot: `pv/hvm dom0_build` (`xen/arch/x86/pv/dom0_build.c:429`, `xen/arch/x86/hvm/dom0_build.c:667`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) -> `decompress()` (`xen/common/decompress.c:31-32`, dispatches when `len >= 2 && !memcmp(inbuf, "\x02\x21", 2)`) -> `unlz4(inbuf, len, NULL, NULL, outbuf, NULL, error)` (`xen/common/unlz4.c:25`).
- MiniOS stubdom tools only (not built on Linux dom0): `tools/libs/guest/xg_dom_decompress_unsafe_lz4.c:38` -> `xc_dom_decompress_unsafe(unlz4, ...)` (gated by `CONFIG_LIBXC_MINIOS=y` in `tools/libs/guest/Makefile.common:58-66`).

**Defect description:**
`unlz4()` subtracts `4` from `unsigned int in_len` and reads the trailing 32-bit uncompressed length at `input + in_len` before checking either `input != NULL` or `in_len >= 4`:

```c
/* xen/common/unlz4.c:38-41 */
	int size = in_len -= 4;
#if defined(__XEN__) || defined(__MINIOS__)
	size_t out_len = get_unaligned_le32(input + in_len);
#endif
```

Because `xen/common/decompress.c:31` calls `unlz4()` whenever `len >= 2` and the first two bytes are `\x02\x21`, a 2- or 3-byte input underflows `in_len` to `0xfffffffe`/`0xffffffff` and reads roughly 4 GiB past `input`. Likewise, calling the documented `fill`-only interface with `input == NULL` (handled later at lines 59-73) dereferences `NULL + in_len` at line 40.

Further down, the header and chunk loop never verify `size >= 4` before reading 4-byte headers or skipping repeated magic values, and invoke `lz4_decompress(inp, &chunksize, outp, dest_len)` (`unlz4.c:124`) with no input-end bound (`xen/common/lz4/decompress.c:49-166` ignores the incoming `chunksize` and reads `*ip++` unchecked); `size < 0` is only checked after `lz4_decompress` returns (`unlz4.c:140-146`):

```c
/* xen/common/unlz4.c:82-105 */
	chunksize = get_unaligned_le32(inp);
	if (chunksize == ARCHIVE_MAGICNUMBER) {
		inp += 4;
		size -= 4;
...
	for (;;) {
		if (fill)
			fill(inp, 4);
		chunksize = get_unaligned_le32(inp);
		if (chunksize == ARCHIVE_MAGICNUMBER) {
			inp += 4;
			size -= 4;
			if (posp)
				*posp += 4;
			continue;
		}
		inp += 4;
		size -= 4;
```

In addition, `int size = in_len -= 4` narrows `unsigned int` to signed `int`.

**Preconditions (Qubes defaults):**
- Requires a malformed or truncated LZ4-compressed dom0 kernel image loaded by the bootloader at Xen boot (dom0 and bootloader are trusted under the Qubes threat model; `unlz4.init.o` is freed after boot).
- Linux dom0 `libxenguest` uses system `liblz4` (`HAVE_LZ4`) rather than `xg_dom_decompress_unsafe_lz4.c`, and Qubes defaults use PV64 Linux stub domains (not MiniOS) and dom0-supplied kernels.

**Duplicate search:**
- **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`):** `xen/common/unlz4.c` is byte-for-byte identical to `r44` (`sha256 1c3c173c0c3a9dd6fe9e0ccfccc488e3194054a2277a07c3ab6fb4d492213729`). Still present upstream.
- **`r43` comparison:** `xen/common/unlz4.c` in `r43` is byte-for-byte identical to `r44`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/common/unlz4.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Previously documented as non-security boot-hardening in Advisory 37 (`advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md`) and Advisory 45 (`45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`, patches `0006`–`0009` and `0011` for `r43`).
- **Variants (`xenidx.py`):** `similar r44:xen/common/unlz4.c:unlz4` and `query "decompressor reads input or writes output buffer without checking length"` also highlight `xen/common/lz4/decompress.c:lz4_uncompress`, `xen/common/unlzma.c:unlzma`, `xen/common/unlzo.c:unlzo`, and `xen/common/bunzip2.c:read_bunzip` (all `__init` boot decompressors; `unlzma.c` is covered in leads `03`–`05` below, others belong to separate chunks).

**Ratings:**
- `defect: high` — Deterministic out-of-bounds read / wild pointer dereference on short or truncated LZ4 streams.
- `trigger under Qubes defaults: low` — Only reachable at boot on a trusted dom0 kernel image (`unlz4.init.o` is unmapped after boot); no guest, stub domain, or driver domain can reach it.

---

## LEAD X44-0357-02 | xen/common/unlz4.c:119 | code-note: missing out_len decrement in unlz4 final-chunk branch causes multi-chunk output buffer overflow

**Classification:** `code-note` (not security; boot-only dom0 kernel decompressor, unmapped after boot).

**Path:**
- Xen boot: `pv/hvm dom0_build` (`xen/arch/x86/pv/dom0_build.c:429`, `xen/arch/x86/hvm/dom0_build.c:667`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) -> `decompress()` (`xen/common/decompress.c:32`) -> `unlz4()` (`xen/common/unlz4.c:119-136`).

**Defect description:**
On the `__XEN__` / `__MINIOS__` path, `unlz4()` tracks the remaining uncompressed output length in `out_len`, but omits `out_len -= dest_len` (or `out_len = 0`) in the `else` branch when `out_len < uncomp_chunksize` (8 MiB):

```c
/* xen/common/unlz4.c:118-137 */
#if defined(__XEN__) || defined(__MINIOS__)
		if (out_len >= uncomp_chunksize) {
			dest_len = uncomp_chunksize;
			out_len -= dest_len;
		} else
			dest_len = out_len;
		ret = lz4_decompress(inp, &chunksize, outp, dest_len);
#else
...
#endif
		if (ret < 0) {
			error("Decoding failed");
			goto exit_2;
		}

		ret = -1;
		if (flush && flush(outp, dest_len) != dest_len)
			goto exit_2;
		if (output)
			outp += dest_len;
```

If an LZ4 archive contains more than one chunk and `out_len < 8 MiB` (or after the final `< 8 MiB` chunk of a larger archive if additional input bytes remain so `size > 0` at line 142), the next loop iteration reuses the same non-zero `out_len` as `dest_len`, decompresses another `out_len` bytes into `outp`, and advances `outp += dest_len`. When `output != NULL` (as in Xen's `bzimage_parse`, where `bzimage_headroom()` sizes the output region from the single 32-bit trailing length), each extra chunk writes `out_len` bytes past the end of the output buffer.

**Preconditions (Qubes defaults):**
- Requires a malformed multi-chunk LZ4-compressed dom0 kernel image loaded at Xen boot (`unlz4.init.o` is freed after boot; dom0 kernel is trusted).
- MiniOS `xg_dom_decompress_unsafe_lz4.c` is not built in Linux dom0 `libxenguest` and Qubes uses PV64 Linux stub domains.

**Duplicate search:**
- **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`):** Identical to `r44`; still present upstream.
- **`r43` comparison:** Identical to `r44`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/common/unlz4.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Previously noted in Advisory 45 (`45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`, "an LZ4 multi-chunk write overflow" in boot-time decompressors).

**Ratings:**
- `defect: high` — Direct multi-chunk output buffer write overflow in `unlz4()` when `output != NULL`.
- `trigger under Qubes defaults: low` — Only reachable at boot on a trusted dom0 kernel image; unreachable from any guest, stub domain, or driver domain.

---

## LEAD X44-0357-03 | xen/common/unlzma.c:292 | code-note: missing IS_REP distance validation and dict_size/bufsize mismatch cause out-of-bounds read in peek_old_byte

**Classification:** `code-note` (not security; boot-only dom0 kernel decompressor, unmapped after boot).

**Path:**
- Xen boot (`!wr->flush`): `pv/hvm dom0_build` (`xen/arch/x86/pv/dom0_build.c:429`, `xen/arch/x86/hvm/dom0_build.c:667`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) -> `decompress()` (`xen/common/decompress.c:25-26`) -> `unlzma()` (`xen/common/unlzma.c:531`) -> `process_bit1()` (`:385`, `IS_REP` branch `:402-443`) -> `copy_byte()` / `copy_bytes()` (`:415,:526`) -> `peek_old_byte()` (`:292`).
- MiniOS tools only (`wr->flush != NULL`, `output == NULL`): `tools/libs/guest/xg_dom_decompress_unsafe_lzma.c:13` -> `xc_dom_decompress_unsafe(unlzma, ...)` (gated by `CONFIG_LIBXC_MINIOS=y`).

**Defect description:**
Two distance/buffer-indexing defects in `process_bit1()`, `unlzma()`, and `peek_old_byte()` allow out-of-bounds reads from `wr->buffer`:

1. **Missing `IS_REP` distance check (`!wr->flush` underflow):** `unlzma()` initializes `cst.rep0 = cst.rep1 = cst.rep2 = cst.rep3 = 1` (`unlzma.c:562`). While the new-match branch of `process_bit1()` checks `cst->rep0 > wr->header->dict_size || cst->rep0 > get_pos(wr)` (`:519-521`), the `IS_REP` branch (`:402-443`) performs no validation before invoking `copy_byte(wr, cst->rep0)` (`:415`) or `copy_bytes(wr, cst->rep0, len)` (`:526`). If an LZMA stream emits a repeat match before any literal (at `wr->buffer_pos == 0`, `cst->rep0 == 1`), `peek_old_byte()` computes signed `int32_t pos = 0 - 1 = -1` and reads `wr->buffer[-1]` before the start of the output buffer (and for `wr->buffer_pos >= 2 GiB`, `int32_t pos` truncates and wraps negative):

```c
/* xen/common/unlzma.c:292-308 */
static inline uint8_t __init peek_old_byte(struct writer *wr,
					   uint32_t offs)
{
	if (!wr->flush) {
		int32_t pos;
		while (offs > wr->header->dict_size)
			offs -= wr->header->dict_size;
		pos = wr->buffer_pos - offs;
		return wr->buffer[pos];
	} else {
		uint32_t pos = wr->buffer_pos - offs;
		while (pos >= wr->header->dict_size)
			pos += wr->header->dict_size;
		return wr->buffer[pos];
	}
}
```

2. **`wr->bufsize` vs `header->dict_size` mismatch (`wr->flush != NULL` heap OOB read):** When `output == NULL`, `unlzma()` allocates `wr.buffer` with size `wr.bufsize = MIN(header.dst_size, header.dict_size)` (`unlzma.c:610-611`). When `header.dst_size < header.dict_size`, `wr.buffer` is smaller than `header.dict_size`, yet `peek_old_byte()` wraps `pos` modulo `wr->header->dict_size` (`:302-305`). An `offs > wr->buffer_pos` (such as an initial `IS_REP` match) wraps `pos` to `header.dict_size - 1 >= wr.bufsize`, reading out of bounds past the heap allocation.

**Preconditions (Qubes defaults):**
- Requires a malformed LZMA-compressed dom0 kernel image loaded at Xen boot (`unlzma.init.o` is freed after boot; dom0 kernel is trusted).
- Linux dom0 `libxenguest` uses system `liblzma` (`HAVE_LZMA`) instead of `xg_dom_decompress_unsafe_lzma.c`, and Qubes boots qubes from dom0-supplied kernels using PV64 Linux stub domains.

**Duplicate search:**
- **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`):** `xen/common/unlzma.c` is byte-for-byte identical to `r44` (`sha256 f471ce7d3cc770df96ce6d7cdce1dc8b07ca8a51e9e5beed9bd2a0fb4973d006`). Still present upstream.
- **`r43` comparison:** Identical code in `peek_old_byte()`, `process_bit1()`, and `unlzma()` (`r43` differs only in `read_int` return signedness).
- **`xsa-history.tsv`:** No XSAs listed for `xen/common/unlzma.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Previously covered as non-security boot-decompressor hardening in Advisory 45 (`45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`, patches `0006`–`0009`).
- **Variants (`xenidx.py`):** `similar r44:xen/common/unlzma.c:peek_old_byte` returned `xen/common/xz/dec_lzma2.c:dict_get` (different chunk; XZ checks `dist > b->limit` in `dict_repeat`).

**Ratings:**
- `defect: high` — Deterministic buffer underflow (`wr->buffer[-1]`) on `!wr->flush` and heap OOB read up to `dict_size - 1` on `wr->flush` for malformed LZMA streams.
- `trigger under Qubes defaults: low` — Boot-only on trusted dom0 kernel image; unreachable from any guest, stub domain, or driver domain.

---

## LEAD X44-0357-04 | xen/common/unlzma.c:85 | code-note: rc_read sets buffer_end before buffer on EOF and callers continue reading without checking buffer_size

**Classification:** `code-note` (not security; boot-only dom0 kernel decompressor, unmapped after boot).

**Path:**
- Xen boot: `pv/hvm dom0_build` -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) -> `decompress()` (`xen/common/decompress.c:25-26`, dispatches when `len >= 2 && !memcmp(inbuf, "\135\000", 2)`) -> `unlzma()` (`xen/common/unlzma.c:571-575`, `:625`) / `rc_init_code()` (`:112-121`) / `rc_do_normalize()` (`:125-131`) -> `rc_read()` (`:85-92`).

**Defect description:**
`rc_read()` invokes `rc->fill()` (which is `nofill()` returning `-1` whenever `fill == NULL`, as passed by `xen/common/decompress.c:26`), calls the non-fatal `rc->error("unexpected EOF")` callback (`decompress.c:6-9` only calls `printk()` and returns), and then unconditionally computes `rc->buffer_end = rc->buffer + rc->buffer_size`:

```c
/* xen/common/unlzma.c:85-92 */
static void __init rc_read(struct rc *rc)
{
	rc->buffer_size = rc->fill((char *)rc->buffer, LZMA_IOBUF_SIZE);
	if (rc->buffer_size <= 0)
		rc->error("unexpected EOF");
	rc->ptr = rc->buffer;
	rc->buffer_end = rc->buffer + rc->buffer_size;
}
```

When `rc->buffer_size == -1`, `rc->buffer + (-1)` forms an out-of-bounds pointer before `rc->buffer` (undefined behavior in C), and because `rc_read()` returns `void`, its callers immediately dereference `*rc->ptr++` without checking `rc->buffer_size <= 0`:
- `unlzma()` header loop (`:571-575`): on a truncated 2–12 byte input (which passes `decompress.c:25`'s `len >= 2` check), `rc_read()` sets `buffer_size = -1` and `unlzma()` never checks `rc.buffer_size <= 0` after the header loop or `rc_init_code()`, proceeding to parse repeated `rc.buffer[0]` bytes as `header.dict_size` and `header.dst_size` and entering the decode loop; if called with `in_len == 0`, `*rc.ptr++` reads out of bounds at `rc.buffer[0]`.
- `rc_init_code()` (`:115-120`) and `rc_do_normalize()` (`:127-130`): both dereference `*rc->ptr++` unconditionally after `rc_read(rc)`, and the outer `if (rc.buffer_size <= 0) goto exit_3;` check in `unlzma()` (`:647`) only runs after a full `process_bit0`/`process_bit1` symbol completes.
- Additionally, `rc_init()` (`:95-110`) takes `int buffer_size` while `unlzma()` accepts `unsigned int in_len`, so `in_len > INT_MAX` narrows to a negative `buffer_size` and sets `buffer_end < buffer`.

**Preconditions (Qubes defaults):**
- Requires a truncated LZMA-compressed dom0 kernel image loaded at Xen boot (`unlzma.init.o` is freed after boot; dom0 kernel is trusted).
- Linux dom0 `libxenguest` uses system `liblzma`; MiniOS unsafe decompressors are not built on Linux dom0.

**Duplicate search:**
- **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`):** Identical to `r44`; still present upstream.
- **`r43` comparison:** Identical code in `r43`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/common/unlzma.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Previously covered as non-security boot-decompressor hardening in Advisory 45 (`45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`).

**Ratings:**
- `defect: medium` — Pointer-underflow UB (`rc->buffer - 1`), OOB read on 0-length input, and continued decoding on corrupted header fields after EOF.
- `trigger under Qubes defaults: low` — Boot-only on trusted dom0 kernel image; unreachable from any guest, stub domain, or driver domain.

---

## LEAD X44-0357-05 | xen/common/unlzma.c:310 | code-note: unlzma and write_byte trust header.dst_size without an output buffer capacity bound, allowing writes past output

**Classification:** `code-note` (not security; boot-only dom0 kernel decompressor, unmapped after boot).

**Path:**
- Xen boot: `pv/hvm dom0_build` -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`, passes `image_base` allocated via `bzimage_headroom()` from the trailing 32-bit `output_length` at `bzimage.c:12-15`) -> `decompress()` (`xen/common/decompress.c:26`) -> `unlzma()` (`xen/common/unlzma.c:605-652`) -> `process_bit0()` / `process_bit1()` -> `copy_bytes()` (`:329-339`) -> `write_byte()` (`:310-321`).

**Defect description:**
`unlzma()` accepts no output-buffer length parameter when `output != NULL`. It loops using the 64-bit `header.dst_size` read directly from the LZMA stream header (`unlzma.c:631`, which is `UINT64_MAX` in standard unknown-size LZMA streams), and `write_byte()` writes `wr->buffer[wr->buffer_pos++]` with no capacity check against the caller's output buffer:

```c
/* xen/common/unlzma.c:310-321 */
static inline int __init write_byte(struct writer *wr, uint8_t byte)
{
	wr->buffer[wr->buffer_pos++] = wr->previous_byte = byte;
	if (wr->flush && wr->buffer_pos == wr->header->dict_size) {
		wr->buffer_pos = 0;
		wr->global_pos += wr->header->dict_size;
		if (wr->flush((char *)wr->buffer, wr->header->dict_size)
				!= wr->header->dict_size)
			return -1;
	}
	return 0;
}
```

When `header.dst_size` exceeds the size allocated by `bzimage_headroom()` (which reads the last 4 bytes of the compressed image rather than the LZMA header), `write_byte()` writes past the end of `output` without bound.

Two secondary output-bound defects in the same write path:
- `copy_bytes()` (`unlzma.c:336`) terminates on `wr->buffer_pos < wr->header->dst_size` instead of `get_pos(wr) < wr->header->dst_size`; on the `wr->flush != NULL` path after `wr->buffer_pos` resets to `0`, a match can emit up to 273 bytes beyond `header.dst_size`.
- `struct writer::bufsize` (`unlzma.c:274`) is a signed `int` assigned `MIN(header.dst_size, header.dict_size)` (`:610`), causing signed truncation if both exceed `0x7fffffff` (passing a sign-extended negative `size_t` to `large_malloc`).

**Preconditions (Qubes defaults):**
- Requires a malformed LZMA-compressed dom0 kernel image loaded at Xen boot (`unlzma.init.o` is freed after boot; dom0 kernel is trusted).
- Linux dom0 `libxenguest` uses system `liblzma`; MiniOS unsafe decompressors are not built on Linux dom0.

**Duplicate search:**
- **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`):** Identical to `r44`; still present upstream.
- **`r43` comparison:** Identical code in `r43`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/common/unlzma.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Previously covered as non-security boot-decompressor hardening in Advisory 45 (`45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`).

**Ratings:**
- `defect: high` — Unbounded out-of-bounds write past the caller-supplied `output` buffer when `header.dst_size` exceeds allocated output space.
- `trigger under Qubes defaults: low` — Boot-only on trusted dom0 kernel image; unreachable from any guest, stub domain, or driver domain.
