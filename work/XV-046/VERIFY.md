VERDICT X44-0355-01: duplicate tracker:patches/verified/post-saturation/p1-xen-419/0011-lz4-bound-input-reads-and-output-chunks-in-the-hyper.patch
VERDICT X44-0355-02: duplicate tracker:patches/verified/saturation/s1-xen-boot/0010-tools-libs-guest-xen-lz4-verify-LZ4-output-length-an.patch
VERDICT X44-0357-01: duplicate tracker:patches/verified/saturation/s1-xen-boot/0014-libelf-xen-unlz4-fix-unaligned-loads-header-overflow.patch
VERDICT X44-0357-02: duplicate tracker:patches/verified/post-saturation/p1-xen-419/0011-lz4-bound-input-reads-and-output-chunks-in-the-hyper.patch
VERDICT X44-0357-03: duplicate tracker:patches/verified/post-saturation/p1-xen-419/0006-unlzma-reject-match-distances-reaching-beyond-the-st.patch
VERDICT X44-0357-04: refuted
VERDICT X44-0357-05: duplicate tracker:verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md:191 (finding F3)
VERDICT X44-0358-01: refuted

# XV-046: second review of the leads of XF44-0355 to XF44-0364

The eight leads come from three of the ten lanes: XF44-0355 (2), XF44-0357 (5) and XF44-0358 (1). The other seven lanes (XF44-0356, XF44-0359 to XF44-0364) reported no lead. All eight leads are in the boot-time decompressors. Six are real defects that only the trusted dom0 kernel image can trigger, and the tracker already records each of them, so they are duplicates. Each would be a code-note on its own. The other two are refuted: the code they describe can't be reached with values that cause a wrong access.

Sources: r44 and r43 are `/srv/lanes/xenwave/trees/{r44,r43}` on aws2. The newest code is `aws:/srv/qubes-lab/repos/xen`, branch dev-qubes at 119f9b8f47 (22 Nov 2026). The tracker is `aws:/srv/qubes-lab/tracker` at 6d30ee71f. Line numbers are r44 unless marked otherwise.

## Reach, shared by all eight leads

- **Caller:** `decompress()` (xen/common/decompress.c:11-38) has one caller in the r44 hypervisor, `bzimage_parse()` (xen/arch/x86/bzimage.c:129-130). It dispatches on the first bytes of the image and passes a caller buffer, with fill, flush and posp NULL.
- **When it runs:** `bzimage_parse()` is called only while Xen builds dom0, from `dom0_construct()` (xen/arch/x86/pv/dom0_build.c:429) and `pvh_load_kernel()` (xen/arch/x86/hvm/dom0_build.c:667).
- **Input and output:** the input is the dom0 kernel module that the boot loader gave Xen. The output is the headroom that `bzimage_headroom()` (bzimage.c:73-104, called at setup.c:1520-1521) reserved in front of the module. Its size is the 32-bit trailer value plus the input length for non-gzip formats, rounded up to a page (bzimage.c:94-101; setup.c:1602 relocates headroom plus module).
- **Build:** xen/common/Makefile:67 builds decompress, bunzip2, unxz, unlzma, lzo, unlzo, unlz4 and unzstd as `.init.o` objects (xen/Rules.mk:133), and bzimage.c is `bzimage.init.o` (xen/arch/x86/Makefile:18). `init_done()` (setup.c:832, 853-865) frees the init sections before dom0 runs.
- **Who can reach it:** no hypercall, MMIO or I/O access, MSR, event channel, grant or xenstore path reaches this code. So no HVM or PVH qube, stub domain or driver domain can choose any of its input, and the XSM policy plays no part, because no other domain exists yet. The dom0 kernel and the boot loader are trusted under the Qubes threat model.
- **dom0 tools in r44:** libxenguest decodes guest kernels with the system libraries (tools/libs/guest/xg_dom_bzimageloader.c; LZ4 through `LZ4_decompress_safe()` at :697). The `xg_dom_decompress_unsafe*.c` wrappers that include these hypervisor files are built only with `CONFIG_LIBXC_MINIOS=y` (tools/libs/guest/Makefile.common:58-66), which only MiniOS stub domains use. Qubes uses Linux stub domains.
- **dom0 tools in r43:** the LZ4 decoder is the exception (see X44-0355-02 and VARIANTS.md). Under Qubes defaults the toolstack decodes only kernels that dom0 supplies.

## Newer code and the other tree

- **dev-qubes:** 119f9b8f47 has byte-identical copies of xen/common/lz4/decompress.c, lz4/defs.h, unlz4.c, unlzma.c, unlzo.c, decompress.c and xen/arch/x86/bzimage.c. The diff against r44 is empty for each.
- **r43:** lz4/decompress.c, unlz4.c and decompress.c are identical to r44. Its unlzma.c differs only in the signedness of `read_int()` (line 33), and its unlzo.c only in the non-Xen `get_unaligned_*` helpers and one include, which moves its lines up by 7.
- **XSAs:** xsa-history.tsv lists no XSA for any of these decompressor files. bzimage.c has XSA-55, in `elf_is_elfbinary()`.
- **Tracker patches:** none of the patches below is in r43, r44 or dev-qubes. The p1-xen-419 and s1-xen-boot series were written for Xen 4.19. Advisory 45 (line 135) records 0006 to 0009 as held until the decompressor series is synced with Linux.

## X44-0355-01 | xen/common/lz4/decompress.c:63

- **Code:** the Xen and MiniOS build of the LZ4 decoder, `lz4_uncompress()` (decompress.c:49-166), gets the source pointer, the destination and the output size, but no input size and no input end pointer. Every input read runs without a bound: the token (:63), the literal-length extension bytes (:68-70), the literal copy (`memcpy()` at :84; `LZ4_WILDCOPY()` at :90, which also reads up to 7 bytes ahead), the 16-bit offset (:95) and the match-length extension loop (:105-107). The loop ends only when the output is complete or an output check fails.
- **Callers:** `lz4_decompress()` (:305-319) passes only `actual_dest_len` (:311), and xen/include/xen/lz4.h:63 documents `*src_len` as an output (input bytes consumed). On the Xen path (input given, fill NULL), `unlz4()` takes the chunk size from the stream (unlz4.c:97) and compares it with the remaining input only after decoding (`size -= chunksize` at :143, `size < 0` at :147).
- **Defect:** a chunk that needs more input than the stream holds makes the decoder read into the next chunk, or past the end of the module for the last chunk.
- **Reach:** boot only, on the trusted dom0 kernel module (shared reach above).
- **Effect:** reads past the end of the compressed dom0 kernel module during boot. The output writes stay inside `[dest, dest + dest_len)`. The result is a wrong image, or a page fault and failed boot if the read reaches unmapped memory. Standalone verdict: code-note.
- **Newer code:** unchanged in dev-qubes; the same code is in r43.
- **Earlier reports:**
  - Tracker patch p1-xen-419/0011 passes `*src_len` into `lz4_uncompress()` and bounds every input read against it.
  - advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md:78 describes it.
  - advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md:61 names "the remaining over-read of the input in `lz4_uncompress()`".

## X44-0355-02 | xen/common/lz4/decompress.c:99

- **Code:** after the literal copy, `op == cpy`, and the match start is `ref = cpy - offset` (`LZ4_READ_LITTLEENDIAN_16()`, lz4/defs.h:161, used at :95). The only check is `ref < dest` (:99), so an offset of 0 passes with `ref == op`.
- **What the copy does:** the short-distance path (:111-126) copies `op[0..3]` from `ref[0..3]`, which is the same memory, and `PUT4()` copies the next 4 bytes onto themselves. After that `op - ref == 4`, and the rest of the match repeats those bytes.
- **Defect:** LZ4 defines offset 0 as invalid, but the decoder doesn't reject it. The output gets 8 bytes that the decoder never wrote (whatever the destination memory held before), repeated for the match length. The writes stay inside `[dest, oend)`, because `op <= oend - COPYLENGTH` at this point.
- **Sibling function:** the `#else` sibling `lz4_uncompress_unknownoutputsize()` (:170-299) has the same single check (:224-226). In r44 it is not built (the hypervisor and MiniOS take the `#if` branch, and r44 libxenguest uses the system liblz4). In r43 it is built into dom0's libxenguest: VARIANTS.md V-046-01.
- **Reach:** boot only, on the trusted dom0 kernel module.
- **Effect:** an invalid stream decodes "successfully" into a dom0 kernel image that contains stale bytes from the headroom memory, instead of failing. Nothing crosses a boundary: the input and the result both belong to the trusted boot. Standalone verdict: code-note.
- **Newer code:** unchanged in dev-qubes; the same code is in r43.
- **Earlier reports:**
  - Tracker patch s1-xen-boot/0010 rejects `offset == 0` in both `lz4_uncompress()` and `lz4_uncompress_unknownoutputsize()`.
  - Its review, verification/verified-patches/saturation/reviews/16-opus-review-s1b-xen-15patches.md:172, records "Match offset 0: accepted with wrong output → rejected".
  - Advisory 37 (line 61) covers the series.

## X44-0357-01 | xen/common/unlz4.c:38

- **Code:** `unlz4()` computes `int size = in_len -= 4;` (unlz4.c:37) and reads the 32-bit uncompressed size at `input + in_len` (:39) before it checks `input` or `in_len`.
- **Short input:** `decompress()` calls `unlz4()` as soon as `len >= 2` and the first two bytes are 02 21 (decompress.c:31-32). A 2- or 3-byte input wraps the unsigned `in_len` to 0xfffffffe or 0xffffffff, so the size read lands about 4 GiB past the module.
- **Unchecked reads:** the magic check reads 4 bytes at `inp` (:80), and the chunk loop reads a 4-byte chunk size at `inp` (:97), with no check that 4 bytes remain. The stream's chunk size isn't compared with the remaining input before the decoder runs (:124); that comparison happens only afterwards, at :143-147.
- **Not reachable:** the `input == NULL` case the lane mentions (fill-only streaming) can't happen. Every built caller passes the input buffer with fill NULL (decompress.c:32), and the MiniOS wrapper is not built.
- **Reach:** boot only, on the trusted dom0 kernel module.
- **Effect:** with `in_len` 2 or 3, a read about 4 GiB past the module, which is a page fault at boot or a garbage size. With short or truncated streams, chunk headers and data are read past the end of the module, followed by an error after the first decode. The output written in between goes into the headroom, with `dest_len` capped at 8 MiB and at the trailer value. `bzimage_parse()` reads the trailer of such a short image at `image + len - 4` even before this (bzimage.c:13, 127), and lane XF44-0321 recorded that as lead X44-0321-01. Standalone verdict: code-note.
- **Newer code:** unchanged in dev-qubes; the same code is in r43.
- **Earlier reports:**
  - Tracker patch s1-xen-boot/0014 makes `unlz4()` check `input != NULL` and `in_len >= 8` before the subtraction and the trailer read, the remaining input before each chunk header, and the declared chunk size.
  - verification/verified-patches/saturation/coverage-ledgers/s1b-xen-deep-subsystems-coverage.md:79 records it as defect S1B-12.
  - Advisory 37 (line 61) covers the series.

## X44-0357-02 | xen/common/unlz4.c:119

- **Code:** on the Xen and MiniOS path, the remaining output size `out_len` comes from the stream's trailer (:39). A full 8 MiB chunk decrements it (:119-121). A shorter chunk only sets `dest_len = out_len` (:122-123) and leaves `out_len` as it was.
- **Defect:** if more chunks follow (`size > 0` at :145), each one decodes another `out_len` bytes, and `outp` advances by `dest_len` each time (:139), past the total the trailer announced. `lz4_uncompress()` writes exactly `dest_len` bytes for a chunk it accepts, so k extra chunks write k times `out_len` extra bytes.
- **Reach:** boot only, on the trusted dom0 kernel module.
- **Effect:** writes past the decompressed size that `bzimage_headroom()` reserved. The headroom is the trailer value plus the input length (bzimage.c:94-101), so the first extra bytes fill the unused rest of the headroom, then overwrite the compressed module being decoded, then the memory after the module. This is boot-time memory corruption on a malformed trusted image. Standalone verdict: code-note.
- **Newer code:** unchanged in dev-qubes; the same code is in r43.
- **Earlier reports:**
  - Tracker patch p1-xen-419/0011 records that `unlz4()` "did not zero out_len or stop after the final chunk when out_len < uncomp_chunksize (allowing extra chunks to overflow the output buffer)".
  - Advisory 45, line 78, calls it "an LZ4 multi-chunk write overflow".

## X44-0357-03 | xen/common/unlzma.c:292

- **Code:** `peek_old_byte()` (unlzma.c:292-308) reads an earlier output byte at distance `offs`. Only a newly decoded match distance is checked, against `dict_size` and the bytes written so far (`process_bit1()`, :517-521). Three paths use `cst->rep0` to `rep3` unchecked:
  - the short rep (`copy_byte()` at :416);
  - the long reps (`copy_bytes()` at :526, after :421-442);
  - the literal after a match (`process_bit0()`, :353-354).
- **Defect:** `unlzma()` sets all four distances to 1 (:562), so a stream whose first symbol is a rep match reads at distance 1 before anything has been written. In the mode Xen uses (flush NULL, caller buffer), `pos = buffer_pos - offs` becomes -1 as `int32_t` (:296-300), and the decoder reads `output[-1]`.
- **Only this case:** later in a stream every rep distance is either 1 or a value that passed the check at an earlier, smaller position, so position 0 is the only reachable bad distance.
- **Flush mode:** in flush mode, a buffer of `MIN(dst_size, dict_size)` bytes (:607-608) is indexed up to `dict_size - 1` (:301-306). That mode is reached only through the MiniOS wrapper with a flush callback, which is not built.
- **Reach:** boot only, on the trusted dom0 kernel module (buffer mode). Flush mode is not built.
- **Effect:** a one-byte read just before the output buffer, that is before the headroom region, and the byte is copied into the output. Standalone verdict: code-note.
- **Newer code:** unchanged in dev-qubes; the same code is in r43.
- **Earlier reports:**
  - Tracker patch p1-xen-419/0006 adds a distance check at `copy_byte()` and at the literal-after-match read, for both modes.
  - It was reviewed in verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md:84.
  - Advisory 45 (line 78) covers it.

## X44-0357-04 | xen/common/unlzma.c:85

- **Code:** `rc_read()` (unlzma.c:85-92) calls `rc->fill()`. With no fill callback that is `nofill()` (:79-82, chosen in `rc_init()` at :99-102), which returns -1. `rc_read()` then calls `rc->error("unexpected EOF")`, which in Xen only prints (decompress.c:6-9), and sets `ptr = buffer` and `buffer_end = buffer - 1`.
- **What happens next:** the callers read one byte at `ptr` straight away: the header loop (:572-576), `rc_init_code()` (:116-120) and `rc_do_normalize()` (:127-130). That byte is `buffer[0]`, which is inside the input, because `decompress()` requires at least 2 bytes for this format (decompress.c:25). The next read finds `ptr >= buffer_end` and calls `rc_read()` again, so every read after the end of the input returns `buffer[0]`. The main loop checks `rc.buffer_size <= 0` after each symbol (:641-642) and returns -1.
- **Why refuted:** the out-of-bounds read in the lead needs `in_len == 0`, which `decompress()` never passes.
  - With every reachable length, the reads after the end of the input stay on `buffer[0]`.
  - `buffer_end` is only stored and compared, never dereferenced.
  - Decoding stops with an error at the end of the symbol in progress.
- **What remains:** what remains is a pointer value outside the array that nothing dereferences, and a truncated stream that fails one symbol late. The bytes that last symbol writes stay below `dst_size` (at most 273) and add nothing to X44-0357-05. A 13- to 17-byte stream whose header says `dst_size` 0 returns success with no output. That outcome comes from the header's size field, not from this EOF path, and the dom0 build then fails on the empty image anyway.
- **Newer code:** unchanged in dev-qubes; the same code is in r43.
- **Earlier reports:** none in the tracker (searched for `rc_read`, `unexpected EOF`, `buffer_end` and `nofill`).

## X44-0357-05 | xen/common/unlzma.c:310

- **Code:** in buffer mode, `unlzma()` has no size for the caller's buffer (signature at :531-535; `wr.buffer = output` at :604-605). The main loop runs until `get_pos()` reaches `header.dst_size` (:623), a 64-bit value taken from the stream header (:572-576, :599); all ones means "unknown, stop at the end marker". `write_byte()` (:310-321) stores `wr->buffer[buffer_pos++]` with no other bound, and `copy_bytes()` (:329-339) also stops only at `dst_size`.
- **Defect:** the amount written is whatever the stream says, while the space was sized from the bzImage trailer (bzimage.c:94-101).
- **Secondary points:** the lead's two secondary points matter only in flush mode, which is not built: `copy_bytes()` compares `buffer_pos` instead of `get_pos()`, and `bufsize` is a signed int (:275, :607).
- **Reach:** boot only, on the trusted dom0 kernel module.
- **Effect:** a stream that decodes to more than the trailer value writes past the headroom, into the compressed module and the memory after it, at boot. Standalone verdict: code-note.
- **The interface:** none of the in-memory decompressors receives an output size, and `bzimage_parse()` doesn't pass one:
  - `decompress()` takes none (decompress.c:11-38);
  - `unxz()` sets `out_size` to `SIZE_MAX` (unxz.c:184-186);
  - `unzstd()` sets the end of the address space (unzstd.c:166);
  - `bunzip2()` and `unlzo()` write with no total bound.

  Lane XF44-0321 recorded the caller side as lead X44-0321-04 (bzimage.c:129).
- **Newer code:** unchanged in dev-qubes; the same code is in r43.
- **Earlier reports:**
  - Fable review finding F3 (verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md:191) says "`unlzma()` and `bunzip2()` have no output-size parameter in the in-memory mode Xen uses; they trust that the caller's buffer is large enough", shown with valid streams and a small buffer in a harness.
  - patches/verified/post-saturation/p1-xen-419/README.md:27 says the same.
  - No patch exists for it.

## X44-0358-01 | xen/common/unlzo.c:173

- **Code:** when `input` is NULL, `unlzo()` allocates `in_buf` (:158-164) and fills it with `fill()` (:170-171), but then parses the header from `input` instead of `in_buf` (:173). It also ignores the byte counts `fill()` returns (:171, :245), so `in_len` never describes `in_buf`. In that mode `parse_header()` would dereference NULL (:70, :84-85) as soon as `in_len >= HEADER_SIZE_MIN`.
- **Why refuted:** that branch needs `input == NULL` together with a fill callback and a position pointer (:150-157), and no built caller passes those:
  - `decompress()` passes the input buffer, with fill, flush and posp NULL (decompress.c:29).
  - The only other caller, `xc_dom_decompress_unsafe()` (tools/libs/guest/xg_dom_decompress_unsafe.c:38), also passes the blob with fill and posp NULL, and it is built only for MiniOS.
- **The path Xen uses:** with the input given and fill NULL, `parse_header()` gets the real buffer and length, and its reads are bounded (:80, :106, :116). The block loop checks `in_len` before each read (:185, :206, :214). The streaming branch is wrong, but nothing can run it.
- **Other tree:** r43 has the same code at unlzo.c:166.
- **Earlier reports:** the tracker's Gemini Carbon review already notes this unused branch (verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md:96).
