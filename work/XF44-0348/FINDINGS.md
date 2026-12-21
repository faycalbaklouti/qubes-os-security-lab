# Findings for X44-0348 (`xen/common/bunzip2.c`, `xen/common/decompress.c`)

All 8 functions in chunk X44-0348 remain class `BOOT`: they are `__init` functions compiled only into `*.init.o` for dom0 kernel decompression during `__start_xen()` and unmapped by `init_done()` (`xen/arch/x86/setup.c:832-870`) before dom0 or any guest executes. No HVM/PVH qube, stub domain, or driver domain can reach them under Qubes OS defaults.

Accordingly, **0 security leads** exist under the Qubes OS threat model. The 3 leads below are clear memory-safety bugs in `xen/common/bunzip2.c`, reported as `code-note` (not security) per METHOD step 3.

---

## LEAD X44-0348-01 | xen/common/bunzip2.c:120 | failed refill sets inbufCount <= 0 and causes unbounded OOB read past inbuf

- **Kind**: `code-note` (not security under the Qubes OS threat model; boot-only dom0 kernel decompression).
- **Path**:
  1. `xen/arch/x86/setup.c:2212` (`__start_xen`) -> `create_dom0(bi)`
  2. `xen/arch/x86/setup.c:1122` (`create_dom0`) -> `construct_dom0(bd)`
  3. `xen/arch/x86/dom0_build.c:643,645` (`construct_dom0`) -> `dom0_construct_pvh(bd)` (`xen/arch/x86/hvm/dom0_build.c:667`, `pvh_load_kernel`) or `dom0_construct_pv(bd)` (`xen/arch/x86/pv/dom0_build.c:429`)
  4. `xen/arch/x86/bzimage.c:130` (`bzimage_parse`) -> `decompress(*image_start, orig_image_len, image_base)`
  5. `xen/common/decompress.c:20` (`decompress`) -> `bunzip2(inbuf, len, NULL, NULL, outbuf, NULL, error)`
  6. `xen/common/bunzip2.c:700,703` (`bunzip2`) -> `start_bunzip()` (`line 647` sets `bd->fill = nofill`) -> `read_bunzip()` (`line 605`) -> `get_next_block()` -> `get_bits()` (`xen/common/bunzip2.c:117-136`) and inline bit reader (`xen/common/bunzip2.c:375-382`).
- **Defect**:
  In `get_bits()` (`xen/common/bunzip2.c:117-136`), end-of-buffer detection relies on exact equality `bd->inbufPos == bd->inbufCount`, and the `if (bd->io_error)` early return is nested inside that branch:
  ```c
  117:		if (bd->inbufPos == bd->inbufCount) {
  118:			if (bd->io_error)
  119:				return 0;
  120:			bd->inbufCount = bd->fill(bd->inbuf, BZIP2_IOBUF_SIZE);
  121:			if (bd->inbufCount <= 0) {
  122:				bd->io_error = RETVAL_UNEXPECTED_INPUT_EOF;
  123:				return 0;
  124:			}
  125:			bd->inbufPos = 0;
  126:		}
  ...
  135:		bd->inbufBits = (bd->inbufBits << 8)|bd->inbuf[bd->inbufPos++];
  ```
  When the input buffer is exhausted and `bd->fill()` fails (`nofill()` returns `-1` when `fill == NULL`, or a streaming `fill()` returns `0`/`-1` on EOF/error), line 120 overwrites `bd->inbufCount` with `-1` (or `0`) while leaving `bd->inbufPos` at the end of the previous buffer (e.g. `len`). On the next call to `get_bits()` — and in the open-coded reader in `get_next_block()` at line 376 (`if (bd->inbufPos == bd->inbufCount)`) — `bd->inbufPos == bd->inbufCount` evaluates to false (`len != -1`). Both readers therefore bypass the `bd->io_error` guard and read `bd->inbuf[bd->inbufPos++]` sequentially past the end of `bd->inbuf` (even a 4-byte `"BZh1"` input immediately reads past `inbuf[3]` during `get_next_block()` lines 165-166, and a truncated block continues reading memory past `inbuf` until decoding rejects the garbage or a fault occurs).
- **Preconditions under Qubes defaults**:
  - `CONFIG_X86=y` (default in Qubes `xen/.config`).
  - `CONFIG_PV_SHIM` is off (`xen/.config`); `construct_dom0` enforces `BUG_ON(!pv_shim && d->domain_id != 0)`.
  - `CONFIG_LIBXC_MINIOS` is off (`qubes-vmm-xen/xen.spec.in` sets `%define build_stubdom 0`), so `tools/libs/guest/xg_dom_decompress_unsafe_bzip2.c` is not built in Qubes; dom0 `libxenguest.so` uses system `libbz2`.
  - Requires a truncated or corrupt bzip2-compressed dom0 kernel bzImage provided by the trusted bootloader/dom0 `/boot`. No guest, stub domain, or driver domain controls this input.
- **Duplicate search**:
  - Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47a2`): **unfixed**; `xen/common/bunzip2.c` is byte-identical to `r44` and `r43`, and lines 114-126 have been unchanged since commit `ab77e81f65` (`x86/dom0: support bzip2 and lzma compressed bzImage payloads`).
  - `xsa-history.tsv`: no XSAs touch `xen/common/bunzip2.c`.
  - Tracker (`/srv/qubes-lab/tracker`): **already tracked** as non-security boot-hardening patch `patches/verified/post-saturation/p1-xen-419/0007-bunzip2-do-not-read-past-the-end-of-the-input-after-.patch` and summarized in `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`.
- **Other tree (`r43`)**: identical code (`diff` empty).
- **Variants checked (`xenidx.py`)**: ran `xenidx.py similar r44:xen/common/bunzip2.c:get_bits -k 10` and `xenidx.py query --tree r44 "decompressor input buffer refill failure reading past end of input" -k 10`. Top hits were `xen/common/zstd/bitstream.h`, `xen/common/gzip/gunzip.c:get_byte`, `xen/common/unlzo.c:unlzo`, `xen/common/lz4/decompress.c`, and `xen/common/zstd/decompress.c`; all are outside chunk X44-0348 (covered by their own BOOT chunks). Within X44-0348, the inline reader at `xen/common/bunzip2.c:375-382` shares the same `bd->inbufPos == bd->inbufCount` predicate and is directly affected by line 120.
- **Ratings**:
  - `defect: high` — deterministic out-of-bounds read past the end of `inbuf` on any truncated bzip2 stream (as short as 4 bytes `"BZh1"`).
  - `trigger under Qubes defaults: low` — unreachable by any attacker under the Qubes OS threat model; `.init` code runs only at boot on the trusted dom0 kernel module (which on Qubes is not bzip2-compressed by default) and is unmapped in `init_done()`.
- **Confidence**: `high` — directly proven from lines 117-136 and 375-382.

---

## LEAD X44-0348-02 | xen/common/bunzip2.c:211 | off-by-one in selector MTF loop reads uninitialized stack byte and indexes bd->groups OOB

- **Kind**: `code-note` (not security under the Qubes OS threat model; boot-only dom0 kernel decompression).
- **Path**:
  1. `xen/arch/x86/setup.c:2212` (`__start_xen`) -> `create_dom0` (`setup.c:1122`) -> `construct_dom0` (`dom0_build.c:643,645`) -> `dom0_construct_pv` (`pv/dom0_build.c:429`) / `pvh_load_kernel` (`hvm/dom0_build.c:667`)
  2. `xen/arch/x86/bzimage.c:130` (`bzimage_parse`) -> `decompress` (`xen/common/decompress.c:20`) -> `bunzip2` (`xen/common/bunzip2.c:703`) -> `read_bunzip` (`xen/common/bunzip2.c:605`) -> `get_next_block` (`xen/common/bunzip2.c:206-218`, dereferenced at `xen/common/bunzip2.c:359-399` and `458-467`).
- **Defect**:
  In `get_next_block()` (`xen/common/bunzip2.c:206-218`), only the first `groupCount` entries (`0 .. groupCount - 1`, where `2 <= groupCount <= MAX_GROUPS = 6`) of stack array `mtfSymbol[256]` are initialized before decoding the unary-coded selector positions:
  ```c
  206:	for (i = 0; i < groupCount; i++)
  207:		mtfSymbol[i] = i;
  208:	for (i = 0; i < nSelectors; i++) {
  209:		/* Get next value */
  210:		for (j = 0; get_bits(bd, 1); j++)
  211:			if (j >= groupCount)
  212:				return RETVAL_DATA_ERROR;
  213:		/* Decode MTF to get the next selector */
  214:		uc = mtfSymbol[j];
  215:		for (; j; j--)
  216:			mtfSymbol[j] = mtfSymbol[j-1];
  217:		mtfSymbol[0] = selectors[i] = uc;
  218:	}
  ```
  Because `if (j >= groupCount)` is checked before `j++`, a unary run of exactly `groupCount` one-bits followed by a zero-bit exits the loop with `j == groupCount`. Line 214 then reads the uninitialized stack byte `mtfSymbol[groupCount]` (any value `0..255`) and stores it in `selectors[i]`. During symbol decoding at line 359:
  ```c
  359:			hufGroup = bd->groups+selectors[selector++];
  360:			base = hufGroup->base-1;
  361:			limit = hufGroup->limit-1;
  ```
  `bd->groups` has only `MAX_GROUPS` (`6`) elements (`sizeof(struct group_data) == 1204` bytes). If `uc >= MAX_GROUPS` (up to `255`), `hufGroup` points up to `~307 KB` past `bd->groups` / `struct bunzip_data` on the Xen heap, causing out-of-bounds heap reads at lines 375-399 (`hufGroup->maxLen`, `minLen`, `limit[i]`, `base[i]`, `permute[j]`). Furthermore, if `uc` falls in `[groupCount, MAX_GROUPS - 1]`, `bd->groups[uc]` is zero-initialized (`minLen == 0`), so line 391 (`while (j > limit[i])`) dereferences `limit[0] = hufGroup->limit[-1]` (4 bytes before `bd->groups[uc]`). If an out-of-bounds `hufGroup->permute[j]` yields a negative `int`, line 458 sets `i = nextSym - 1 < 0` and lines 459-467 (`do { mtfSymbol[i] = mtfSymbol[i-1]; } while (--i);`) perform an unbounded backwards stack out-of-bounds write.
- **Preconditions under Qubes defaults**:
  - Same as LEAD X44-0348-01 (`CONFIG_X86=y`, `CONFIG_PV_SHIM` off, `build_stubdom 0` / `CONFIG_LIBXC_MINIOS` off).
  - Requires a malformed bzip2-compressed dom0 kernel bzImage supplied by the trusted bootloader/dom0 `/boot`. Unreachable by any guest, stub domain, or driver domain.
- **Duplicate search**:
  - Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47a2`): **unfixed**; lines 206-218 have been unchanged since commit `ab77e81f65`.
  - `xsa-history.tsv`: no XSAs touch `xen/common/bunzip2.c`.
  - Tracker (`/srv/qubes-lab/tracker`): **already tracked** as non-security boot-hardening patch `patches/verified/post-saturation/p1-xen-419/0009-bunzip2-fix-off-by-one-in-the-selector-MTF-index-che.patch` and summarized in `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`.
- **Other tree (`r43`)**: identical code (`diff` empty).
- **Variants checked (`xenidx.py`)**: ran `xenidx.py similar r44:xen/common/bunzip2.c:get_next_block -k 10`. Top hits were `xen/common/gzip/inflate.c` (`inflate_codes`, `huft_build`, `inflate_dynamic`), `xen/common/xz/dec_stream.c:dec_block`, and `xen/common/zstd/huf_decompress.c`, all outside chunk X44-0348. No other MTF selector table exists in X44-0348.
- **Ratings**:
  - `defect: high` — uninitialized stack read leading directly to out-of-bounds heap pointer arithmetic/reads (up to ~307 KB past `struct bunzip_data`) and potential backwards stack OOB write on malformed block header.
  - `trigger under Qubes defaults: low` — unreachable by any attacker under the Qubes OS threat model; `.init` boot-only dom0 kernel loader, unmapped in `init_done()`.
- **Confidence**: `high` — directly proven from lines 206-218, 359-399, and 458-467.

---

## LEAD X44-0348-03 | xen/common/bunzip2.c:422 | unbounded RUNA/RUNB accumulation overflows signed int and writes past dbuf

- **Kind**: `code-note` (not security under the Qubes OS threat model; boot-only dom0 kernel decompression).
- **Path**:
  1. `xen/arch/x86/setup.c:2212` (`__start_xen`) -> `create_dom0` (`setup.c:1122`) -> `construct_dom0` (`dom0_build.c:643,645`) -> `dom0_construct_pv` (`pv/dom0_build.c:429`) / `pvh_load_kernel` (`hvm/dom0_build.c:667`)
  2. `xen/arch/x86/bzimage.c:130` (`bzimage_parse`) -> `decompress` (`xen/common/decompress.c:20`) -> `bunzip2` (`xen/common/bunzip2.c:703`) -> `read_bunzip` (`xen/common/bunzip2.c:605`) -> `get_next_block` (`xen/common/bunzip2.c:405-443`).
- **Defect**:
  In `get_next_block()` (`xen/common/bunzip2.c:405-443`), both `runPos` and `t` are signed 32-bit `int`s (`line 151-152`) and nothing bounds the number of consecutive `SYMBOL_RUNA` (`0`) / `SYMBOL_RUNB` (`1`) symbols accumulated before a non-run symbol is seen:
  ```c
  405:		if (((unsigned)nextSym) <= SYMBOL_RUNB) { /* RUNA or RUNB */
  408:			if (!runPos) {
  409:				runPos = 1;
  410:				t = 0;
  411:			}
  422:			t += (runPos << nextSym);
  423:			/* +runPos if RUNA; +2*runPos if RUNB */
  424:
  425:			runPos <<= 1;
  426:			continue;
  427:		}
  434:		if (runPos) {
  435:			runPos = 0;
  436:			if (dbufCount+t >= dbufSize)
  437:				return RETVAL_DATA_ERROR;
  438:
  439:			uc = symToByte[mtfSymbol[0]];
  440:			byteCount[uc] += t;
  441:			while (t--)
  442:				dbuf[dbufCount++] = uc;
  443:		}
  ```
  After 30-31 consecutive `RUNA`/`RUNB` symbols, `runPos << nextSym`, `t += ...`, `runPos <<= 1`, and/or `dbufCount + t` overflow signed 32-bit `int`. For example, 31 consecutive `RUNB` symbols leave `runPos = 0x80000000` (non-zero) and `t = -2` (`0xfffffffe`). When the next non-run symbol arrives, `if (runPos)` is true, and the signed comparison `dbufCount + t >= dbufSize` (`-2 >= dbufSize`, where `dbufSize` is `100000..900000`) evaluates to false. The loop `while (t--) dbuf[dbufCount++] = uc;` (lines 441-442) then executes billions of iterations (decrementing `t` across `INT_MIN` and wrapping through `INT_MAX` to `0`), writing out of bounds far past the heap-allocated `bd->dbuf` buffer. Even without wrapping `t` negative, `t = 0x7ffffffe` with `dbufCount >= 2` overflows `dbufCount + t` to negative, likewise bypassing the check and overflowing `bd->dbuf`.
- **Preconditions under Qubes defaults**:
  - Same as LEAD X44-0348-01 (`CONFIG_X86=y`, `CONFIG_PV_SHIM` off, `build_stubdom 0` / `CONFIG_LIBXC_MINIOS` off).
  - Requires a malformed bzip2-compressed dom0 kernel bzImage supplied by the trusted bootloader/dom0 `/boot`. Unreachable by any guest, stub domain, or driver domain.
- **Duplicate search**:
  - Newest upstream (`aws:/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47a2`): **unfixed**; lines 405-443 have been unchanged since commit `ab77e81f65`.
  - `xsa-history.tsv`: no XSAs touch `xen/common/bunzip2.c`.
  - Tracker (`/srv/qubes-lab/tracker`): **already tracked** as non-security boot-hardening patch `patches/verified/post-saturation/p1-xen-419/0008-bunzip2-bound-run-lengths-before-the-run-counters-ca.patch` and summarized in `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`.
- **Other tree (`r43`)**: identical code (`diff` empty).
- **Variants checked (`xenidx.py`)**: ran `xenidx.py query --tree r44 "decompressor run length signed integer overflow writing past output buffer" -k 10`. Top hits were `xen/common/lz4/decompress.c`, `xen/common/lzo.c:lzo1x_decompress_safe`, `xen/common/zstd/decompress.c`, `xen/common/unlzma.c:copy_bytes`, and `xen/common/xz/dec_lzma2.c:rc_direct`, all outside chunk X44-0348 (covered by their own BOOT chunks). No other run-length writer exists in X44-0348 (`read_bunzip()`'s RLE output loop at lines 543-591 bounds every byte written to `outbuf` with `if (gotcount >= len)` and single-byte `xcurrent` repeat counts `0..255`).
- **Ratings**:
  - `defect: high` — signed 32-bit integer overflow bypassing `dbufSize` bounds check and causing massive heap buffer overflow write past `bd->dbuf`.
  - `trigger under Qubes defaults: low` — unreachable by any attacker under the Qubes OS threat model; `.init` boot-only dom0 kernel loader, unmapped in `init_done()`.
- **Confidence**: `high` — directly proven from lines 151-152 and 405-443.

---

## Non-memory-safety notes (not reported as leads)

- `xen/common/bunzip2.c:129` (`get_bits`): `((1 << bd->inbufBitCount) - 1)` performs signed 32-bit left shift `1 << 31` (C undefined behavior) when `bd->inbufBitCount == 31` during a 32-bit read (e.g. `headerCRC` on a multi-block stream aligned at bit offset 7 mod 8). Tracked in `/srv/qubes-lab/tracker/patches/verified/post-saturation/p1-xen-419/0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch`; no out-of-bounds memory access.
- `xen/common/bunzip2.c:377,393` (`get_next_block`): the fallback `get_bits(bd, hufGroup->maxLen)` call at line 377 does not check `bd->io_error` before jumping to `got_huff_bits:`. Even if LEAD X44-0348-01 is fixed so `get_bits()` does not read OOB on EOF, `get_bits()` returns `0` without decrementing `bd->inbufBitCount`, and line 393 adds `hufGroup->maxLen - i`, allowing `bd->inbufBitCount` to reach `34..38` and trigger shift-count `>= 32` UB at line 385 on a subsequent narrow group. Also tracked in `p1-xen-419/0019`; no OOB access once LEAD X44-0348-01 is fixed.
- `xen/common/bunzip2.c:624,643` (`start_bunzip`): `unsigned int len` from `bunzip2()` is narrowed to signed `int len` / `bd->inbufCount`; only relevant if input size were `>= 2 GiB`.
- `xen/common/bunzip2.c:703-707` (`bunzip2`): when `flush == NULL` (as called by `xen/common/decompress.c:20`), `bunzip2()` has no `outlen` parameter and writes until end-of-stream per the shared `decompress_fn` contract in `xen/include/xen/decompress.h:26`, relying on `bzimage_headroom()` (`xen/arch/x86/bzimage.c:96`) to reserve enough space for the dom0 kernel.
- `xen/common/bunzip2.c:608,704` (`read_bunzip`/`bunzip2`): a 0-byte bzip2 stream (or empty block immediately before `RETVAL_LAST_BLOCK`) returns `gotcount == 0` (`RETVAL_OK`), bypassing the final `headerCRC != totalCRC` check at line 717 (integrity check quirk, not memory safety).
