# XV-046: similar code for the leads that were not refuted

## What I ran

I ran one `xenidx.py similar` and two `query` runs on r44 (`-k 20`) for each lead that was not refuted (X44-0355-01, X44-0355-02, X44-0357-01, X44-0357-02, X44-0357-03 and X44-0357-05). The raw output is in `xenidx/`, and `xenidx/runs.sh` reruns it. X44-0355-01 and -02 share `similar lz4_uncompress`, X44-0357-01 and -02 share `similar unlz4`, and X44-0357-03 and -05 have their own (`peek_old_byte`, `write_byte`, plus `unlzma`).

| Lead | similar | queries |
|---|---|---|
| X44-0355-01 | `lz4_uncompress` | q01a: decoder reads input with no input end pointer; q01b: stream length advances the input pointer unchecked |
| X44-0355-02 | `lz4_uncompress` | q02a: zero back-reference distance accepted; q02b: offset checked only against the start of the output |
| X44-0357-01 | `unlz4` | q03a: trailer size subtracted from an unsigned length before a minimum check; q03b: 4-byte header read with no remaining-length check |
| X44-0357-02 | `unlz4` | q04a: remaining output not decreased for the last chunk; q04b: caller-buffer mode with no total output bound |
| X44-0357-03 | `peek_old_byte` | q05a: repeated-match distance not checked against output so far; q05b: circular index from a distance larger than the buffer |
| X44-0357-05 | `write_byte`, `unlzma` | q06a: output written up to a header size with no caller buffer size; q06b: output sized from a trailer while the decoder trusts the stream |

## What the top hits are

None of the top hits in r44 is a new instance of these defects:

- **Leads of the same lanes:** the lz4 file itself (`lz4_uncompress_unknownoutputsize`, `lz4_decompress*`), `unlz4`, and the unlzma helpers `copy_byte`, `copy_bytes`, `rc_read` and `read_int`.
- **Leads of other lanes, or already in the tracker:**
  - The output bound in `unxz`, `unzstd` and `decompress_single`, `bunzip2` and `read_bunzip`, and `unlzo`: the interface has no output size, which is lead X44-0321-04 (it names unxz.c:186 and unzstd.c:166) and Fable finding F3.
  - bzimage.c `output_length` and `bzimage_headroom`: leads X44-0321-01 and -02.
  - The bunzip2 input and run-length paths: leads X44-0348-01 to -03, and tracker patches 0007 to 0009 and 0019.
- **Decoders with the checks these leads lack:**
  - `lzo1x_decompress_safe()` checks every input read, output write and back-reference with `NEED_IP`, `NEED_OP` and `TEST_LB` (xen/common/lzo.c:93-97).
  - XZ checks distances against the bytes written (`dict_repeat()`, dec_lzma2.c:346-371), returns 0 from `dict_get()` while the dictionary is empty (:320-328), and bounds every stream read by `in_pos`/`in_size` (dec_stream.c: `dec_vli`, `check_skip`, `dec_stream_header`/`_footer`, `dec_block_header`).
  - zstd rejects match offsets before the start of the output (`ZSTD_execSequence()`, decompress.c:1046-1049), forces a decoded offset of 0 to 1 (:982, :1223), and checks each block size against the remaining input (`ZSTD_findFrameCompressedSize()`, :1554-1559).
- **Hits outside the decompressors:** these matched on words like "chunk", "offset", "length" or "distance". I read the closest ones, and each bounds its values:
  - tools/xenstored/domain.c `check_indexes`, `get_output_chunk` and `get_input_chunk` (:433-456): ring indexes are limited to the ring size;
  - xen/arch/x86/hvm/dm.c `_raw_copy_from_guest_buf_offset` (:22-41): an overflow-safe offset-plus-size check;
  - xen/arch/x86/hvm/hpet.c `hpet_check_access_length` (:138-154): alignment, and a length of at most 8.

  The rest (grant copy, cpu-policy copy, rep_outs, vmtrace, VT-d DMAR length, TLSF padding, radix tree, SRAT distance, livepatch distance) don't share the pattern, and other lanes cover them.

The two new locations below are in the r43 dom0 tools build. The index doesn't contain them, because tools-selection.tsv leaves r43 tools/libs/guest/xg_dom_decompress_lz4.c out of the wave. I found them while checking the r43 copy of the LZ4 decoder for X44-0355-02.

## LEAD V-046-01 | xen/common/lz4/decompress.c:226 | r43 dom0 libxenguest builds lz4_uncompress_unknownoutputsize(), which accepts a zero match offset
VERDICT V-046-01: duplicate tracker:patches/verified/saturation/s1-xen-boot/0010-tools-libs-guest-xen-lz4-verify-LZ4-output-length-an.patch

- **How it is built:** in r43, tools/libs/guest/xg_dom_decompress_lz4.c includes ../../xen/common/lz4/decompress.c outside MiniOS (:28-30). tools/libs/guest/Makefile.common:46 builds that object for every x86 libxenguest, without the MiniOS condition. So the `#else` branch, `lz4_uncompress_unknownoutputsize()` (decompress.c:170-299), runs in dom0.
- **Defect:** its offset check is `ref < dest` only (:224-226), so an offset of 0 copies bytes the decoder never wrote, as in X44-0355-02. The output buffer is `malloc(out_len)` (xg_dom_decompress_lz4.c:54), so those bytes come from the toolstack's heap and end up in the decoded guest kernel.
- **Reach:** `xc_try_lz4_decode()` is called from the r43 domain builder when a kernel image starts with the LZ4 magic (xg_dom_bzimageloader.c:801). Under Qubes defaults that image is a dom0 file (the VM kernel or pvgrub2), never chosen by a qube, so this is a code-note at most.
- **Newer code:** r44 and dev-qubes decode LZ4 kernels with the system liblz4 instead (xg_dom_bzimageloader.c:625-752, upstream commit 38492dc098).
- **Earlier reports:** tracker patch s1-xen-boot/0010 rejects offset 0 in this function.

## LEAD V-046-02 | tools/libs/guest/xg_dom_decompress_lz4.c:100 | r43 xc_try_lz4_decode() reports success without checking that the output buffer was filled
VERDICT V-046-02: duplicate tracker:patches/verified/saturation/s1-xen-boot/0010-tools-libs-guest-xen-lz4-verify-LZ4-output-length-an.patch

- **Defect:** in r43, `xc_try_lz4_decode()` allocates `out_len` bytes from the trailer (:48-54) and decodes chunk by chunk, with each chunk bounded by the space left (:88-90). When the input ends (`size == 0`, :100), it registers and returns all `out_len` bytes (:102-109) without checking that `outp - output == out_len`. A stream that decodes to less than the trailer says returns the uninitialised rest of the heap buffer as part of the kernel. This is the tools-side counterpart of the output accounting in X44-0357-02.
- **Reach:** the same as V-046-01: dom0-supplied kernel files only under Qubes defaults, so a code-note at most.
- **Newer code:** r44 and dev-qubes check the decoded size ("LZ4: got 0x%zx bytes instead of 0x%zx", xg_dom_bzimageloader.c:716).
- **Earlier reports:** tracker patch s1-xen-boot/0010 adds this check, and its coverage ledger (verification/verified-patches/saturation/coverage-ledgers/s1b-xen-deep-subsystems-coverage.md:79) records the uninitialised tail.
