# Independent Hostile Review: Xen 4.19.6-7 Post-Saturation Patches `0001`–`0011` (`p1-xen-419`)

Reviewer: gemini/gemini-4-carbon

| Field | Detail |
|---|---|
| **Reviewer** | `gemini/gemini-4-carbon` |
| **Date** | 2026-12-09 (UTC) |
| **Scope** | `/srv/qubes-lab/tracker/patches/verified/post-saturation/p1-xen-419/0001..0011*.patch` (completing the missing `gemini-4-carbon` half of the dual hostile review of `P1`; earlier `verify-carbon-p1.md` was authored by `gemini-4-neon#xhigh`), full 18-patch stack assembly (`0001`–`0018`), neighboring Xen 4.19 decompressors (`unxz.c`, `unzstd.c`, `unlzo.c`), and `claude-fable-5-2` follow-ups `F1`/`F2` on `0007` (`bunzip2.c`) |
| **Integrity** | `sha256sum -c SHA256SUMS.txt` passes (`18/18 OK`) |
| **Isolated workspace** | `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-p1-and-p3/` |
| **Verdict on published `0001`–`0011`** | **11 of 11 PASS (0 NEEDS-CHANGE, 0 WITHDRAW)** — dual `claude-fable-5-2` + `gemini-4-carbon` hostile review of `P1` (`0001`–`0018`) is now complete |
| **Candidate follow-up patch** | `patches/p1-candidates/0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch` (SHA-256 `e8b51594edd9b32da6f826007939041340f3dd7157133b6615081b95b3d3b467`): optional 7-line hardening commit eliminating both `F1` (`bunzip2` shift >= 32 UB on truncated Huffman streams) and `F2` (`1 << 31` signed shift UB on valid bzip2 streams), proven pre-fix UBSan FAIL -> post-fix `18/18` ASan+UBSan PASS + Xen hypervisor `-Werror` build PASS |

---

## 1. Executive Summary in Plain English

In the post-saturation verification ledger (`post-saturation/README.md`, Table 2), `P1` (`0001`–`0011`) was the sole remaining lane in the repository without a completed `gemini-4-carbon` review because the 5 December `verify-carbon-p1.md` run was headed by `gemini-4-neon#xhigh`. This report provides an independent, from-scratch `gemini-4-carbon` hostile code, build, binary disassembly, and ASan/UBSan/LSan review of `p1-xen-419/0001`–`0011`.

1. **All 11 published patches (`0001`–`0011`) PASS as published.** Every patch applies cleanly with `git am --whitespace=error` atop `xen-4.19.6` + Qubes `qubes-vmm-xen` `v4.19.6-7` (`80` spec patches including `0510-xsa543.patch`) + `30` prior verified Xen 4.19 patches, reproducing the exact published final tree `36d4e227fb5b03334de409a07ce13dfbf70a0aa4` at `0018`. No patch introduces a memory-safety flaw, lock-ordering bug, resource leak, or functional regression.
2. **Additional race vector uncovered in `0001` (`vpic.c`) — already closed by `0001`.** While auditing `struct hvm_hw_vpic` (`xen/include/public/arch-x86/hvm/save.h:294`) and the pre-fix `objdump -d` of `vpic_intercept_pic_io()`, we found that `int_output:1` (bit 7) shares the **exact same storage byte** (`offset +0x25`) as `poll:1` (bit 1) and `special_mask_mode:1` (bit 5). Consequently, pre-`0001` did not even require a concurrent OCW3 `special_mask_mode` write to crash Xen at `BUG_ON(irq < 0)`: if `int_output` was `1` when vCPU0 loaded the byte unlocked, and vCPU1 concurrently masked the pending IRQ via OCW1 (`imr`) or completed an EOI under `vpic_lock()` (legitimately clearing `int_output = 0`), vCPU0's unlocked `and $0xfd, %eax; mov %al, 0x25(...)` wrote `int_output = 1` back into the vPIC while no IRQ remained deliverable, causing the immediately following `vpic_intack()` to hit `BUG_ON(irq < 0)` and halt the physical host. Taking `vpic_lock(vpic)` in `0001` closes both the OCW3 `special_mask_mode` window and this wider OCW1/OCW2 `int_output` clobber window.
3. **32-bit / MiniOS build and runtime gap (`F6`) on `0011` (`unlz4.c` / `lz4/decompress.c`) closed.** `claude-fable-5-2` noted it had not compiled or tested the 32-bit (`LZ4_ARCH64 == 0`, `STEPSIZE == 4`) / MiniOS paths of `0011`. We compiled `unlz4.c` under `gcc -m32 -ffreestanding -D__MINIOS__ -Wall -Werror` in both strict-alignment and `CONFIG_HAVE_EFFICIENT_UNALIGNED_ACCESS` modes (`rc=0`, `0` warnings) and ran all 7 valid + adversarial LZ4 test vectors against a `LZ4_ARCH64 == 0` ASan+UBSan binary (`7/7` CLEAN PASS, including an 8 MiB+ two-chunk frame).
4. **`F1` and `F2` in `bunzip2.c` (`0007`) independently reproduced under UBSan and eliminated in candidate patch `0019`.**
   - On published `0007`, truncated streams no longer read past the end of the input buffer (`0` ASan errors), and invalid streams are rejected (`RETVAL_DATA_ERROR = -5`). However, because the fallback `get_bits()` call inside `get_next_block()`'s inline Huffman loop returns `0` on EOF without advancing while `got_huff_bits:` still adds `hufGroup->maxLen - i` phantom bits back to `bd->inbufBitCount`, crafting a truncated stream that switches from a 20-bit group to a 2-bit group drives `bd->inbufBitCount` to `32` or `36` and triggers UBSan `shift exponent 32/36 is too large for 32-bit type 'unsigned int'` at `bunzip2.c:395:22` (`F1`).
   - In addition, pre-existing upstream code at `bunzip2.c:136:29` evaluates signed `(1 << bd->inbufBitCount)` when `inbufBitCount == 31` during 32-bit `headerCRC` / `totalCRC` reads whenever a block ends at bit offset `1 mod 8`, triggering UBSan `left shift of 1 by 31 places cannot be represented in type 'int'` even on **100% valid 1-block and 2-block bzip2 streams** (`F2`), alongside a latent `1 << bits_wanted` when `bits_wanted == 32` and `inbufBitCount == 32`.
   - Neither `F1` nor `F2` causes out-of-bounds memory access or accepts corrupt output, so published `0007` remains **PASS**. For completeness, we authored, exported, and proved `patches/p1-candidates/0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch` (`18/18` decompressor sanitizer tests CLEAN with `0` ASan and `0` UBSan reports, plus full Xen hypervisor `-Werror` build `rc=0`).
5. **Threat-model placement confirmed (`02-outside-threat-model-worth-fixing`).** None of `0001`–`0011` crosses the Qubes Security Bulletin (QSB) bar or has a live Qubes OS 4.3.2 `dom0` demonstration (`0001`–`0003` are availability / console-rate-limit issues excluded by Qubes's DoS policy; `0004` has no demonstrated security impact; `0005`–`0009` and `0011` run only on dom0's trusted boot images in Qubes; `0010` fixes lifecycle edge cases of this project's own `11327` `xenstored` patch).

---

## 2. Evidence Tiers (Kept Strictly Distinct)

Per workspace rules, different observation tiers are never conflated:

| Tier | What was performed in this review | Log / Artifact |
|---|---|---|
| **Full-stack `git am` assembly** | Fresh unpack of `xen-4.19.6.tar.gz`, all `80` Qubes `v4.19.6-7` patches in `xen.spec.in` order, `30` prior verified Xen 4.19 patches (`git am --whitespace=error`), and `18` `p1-xen-419` patches (`git am --whitespace=error`), `git diff --check` clean | `tests/assemble_xen.sh`, `logs/01-assemble-xen.log` |
| **Full Xen hypervisor `-Werror` builds** | 5 complete x86_64 hypervisor builds (`xen-syms` / `xen.gz`) with Qubes R4.3 `v4.19.6-7:config` and `-Werror`: `p1-base` (`pre`), `p1-0011` (`post0011`), `p1-0018` (`post0018`), `p1-0018` with `CONFIG_DEBUG=y` (`post0018-debug`), and `p1-0019` (`post0019`) | `logs/xen-{pre,post0011,post0018,post0018-debug,post0019}-build.log` |
| **`tools/xenstored` `-Werror` builds + 32-bit `-m32` LZ4 compile** | Full compile + link of all 11 `tools/xenstored/*.c` units at `p1-0010` and `p1-0018` in both default and `-DNO_LIVE_UPDATE` variants (`-Wall -Werror`, `0` warnings); 32-bit `gcc -m32 -ffreestanding -D__MINIOS__ -Wall -Werror -c` compile of `unlz4.c` (strict-alignment & fast-unaligned) | `tests/shim32.h` |
| **Binary `objdump` / ELF relocation inspection** | Instruction-level before/after comparison of `vpic.o` (`0001`), `compat/memory.o` (`0002`), `xenoprof.o` (`0003`), and `vpt.o` (`0004`) | `logs/disasm-{pre,post0011,post0018,post0018-debug}-{vpic,vpt,compat-memory,xenoprof}.txt` |
| **Real-object `xenstored` ASan+UBSan test (`0010`)** | Linked all 11 real unmodified `tools/xenstored/*.o` objects with `-fsanitize=address,undefined` and `-Wl,--wrap` hypervisor stubs; drove `do_introduce()`, `do_set_target()`, `delay_request()`, pending `ref_list` `XS_WATCH_EVENT`, `do_release()` (`disconnect_domain()`), and watcher output flush on `p1-0009` (pre-`0010`) vs `p1-0010` and `p1-0018` | `tests/t_p1_0010_xenstored.c`, `logs/p1-0010-xenstored-pre-post.log` |
| **Source-bound ASan+UBSan decompressor harness (`0005`–`0009`, `0011`, `0019`)** | Compiled unmodified Xen `unlzma.c`, `bunzip2.c`, and `unlz4.c` (`lz4/decompress.c`) with exact-sized heap allocations under `-fsanitize=address,undefined -fno-sanitize-recover=all` across 18 valid + crafted vectors on 4 builds (`decomp-pre`, `decomp-post`, `decomp-post0019`, `decomp-post0019-lz4arch32`) | `tests/t_p1_decompressors.c`, `tests/run_p1_decomp_suite.py`, `logs/p1-decomp-all-4-builds.log` |
| **Source-bound model + UBSan array-bounds test (`0001`, `0004`)** | Exact `struct hvm_hw_vpic` bitfield race interleaving proof (`0001`) and `struct hvm_domain` `vpic[2]` array-bounds UBSan proof (`0004`) compiled with `-Wall -Wextra -Werror -fsanitize=address,undefined` | `tests/t_p1_vpic_vpt.c`, `logs/p1-0001-0004-post.log`, `logs/p1-0004-pre-ubsan.log` |

*Not performed:* No live test on Qubes OS 4.3.2 `dom0` and no nested-Xen VM boot was run in this session (`dom0` was untouched per brief).

---

## 3. Patch-by-Patch Hostile Audit (`0001`–`0011`)

| Patch | File(s) Touched | Evidence | Verdict | Technical Summary |
|---|---|---|---|---|
| `0001` | `xen/arch/x86/hvm/vpic.c` | Source, `-Werror` build, `objdump -d`, race model | **PASS** | Serializes `vpic->poll` test-and-clear and `isr`/`irr`/`imr` reads under `vpic_lock(vpic)` (`d->arch.hvm.irq_lock`), dropping the lock before `vpic_intack(vpic)` |
| `0002` | `xen/common/compat/memory.c` | Source, `-Werror` build, `objdump` | **PASS** | Converts `XENMEM_exchange` translation error `printk()` to `gprintk(XENLOG_INFO, ...)`, preventing unprivileged 32-bit/compat HVM & PVH guests from flooding the Xen console |
| `0003` | `xen/common/xenoprof.c` | Source, `-Werror` build, `objdump -r` | **PASS** | Converts `xenoprof_reset_buf()` NULL-buffer `printk()` to `gdprintk(XENLOG_DEBUG, ...)` (XSA-152 class; compiled out in release builds, `printk` relocations `4 -> 3`) |
| `0004` | `xen/arch/x86/hvm/vpt.c` | Source, `-Werror` build, `objdump -d`, UBSan | **PASS** | Rejects non-`PTSRC_isa` timers on `hvm_intsrc_pic` before indexing `vpic[isa_irq >> 3]`, eliminating OOB index `2` into `vioapic` for non-legacy HPET GSIs `20..23` |
| `0005` | `xen/common/unlzma.c` | Source, upstream diff, ASan/UBSan | **PASS** | Exact cherry-pick of upstream `5b1185cf2602`; fixes signed `long long` left-shift UB in `read_int()` (`decomp-pre` UBSan FAIL -> `decomp-post` PASS) |
| `0006` | `xen/common/unlzma.c` | Source, ASan/UBSan | **PASS** | Validates `offs <= dict_size && offs <= get_pos(wr)` in `copy_byte()` and literal-after-match `peek_old_byte()`; closes heap OOB read in both buffer and `flush` modes |
| `0007` | `xen/common/bunzip2.c` | Source, ASan/UBSan | **PASS** | Sets `bd->inbufCount = bd->inbufPos` after failed `fill()`, stopping OOB reads past `inbuf` on truncated bzip2 streams (`decomp-pre` ASan FAIL -> `decomp-post` ASan PASS; non-blocking `F1` shift UB addressed in candidate `0019`) |
| `0008` | `xen/common/bunzip2.c` | Source, ASan/UBSan | **PASS** | Rejects `runPos > dbufSize` before `t += (runPos << nextSym)` can overflow signed `int` and write billions of bytes past `dbuf[]`; valid runs up to full block size unaffected |
| `0009` | `xen/common/bunzip2.c` | Source, ASan/UBSan | **PASS** | Fixes off-by-one `j >= groupCount` -> `j + 1 >= groupCount` in unary MTF selector loop, preventing `mtfSymbol[groupCount]` stack residue from indexing `bd->groups[]` up to ~300 KiB OOB (`decomp-pre` ASan SEGV -> `decomp-post` PASS) |
| `0010` | `tools/xenstored/domain.c` | Source, `-Werror` build, real-object ASan/UBSan | **PASS** | Detaches `conn->ref_list` (`on_ref_list = false`), frees `conn->delayed`, and calls `conn_free_target(conn)` in `disconnect_domain()` before `talloc_free(domain)` (`p1-0009` `fails=4` -> `p1-0010` & `p1-0018` `fails=0`) |
| `0011` | `xen/common/lz4/decompress.c`, `unlz4.c`, `lz4.h` | Source, `-Werror` 64-bit & `-m32` builds, ASan/UBSan | **PASS** | Bounds all input reads, 8-byte wild copies, length extensions, zero-byte chunk error return, `INT_MAX` casts, and multi-chunk / total output accounting in both 64-bit (`LZ4_ARCH64=1`) and 32-bit (`LZ4_ARCH64=0`) modes |

### 3.1 Detailed Audit Notes on Individual Patches & Neighboring Code

#### `0001` — `xen/arch/x86/hvm/vpic.c`: Lock ordering, disassembly, and `int_output` shared-byte discovery
- **Lock hierarchy safety:** `vpic_lock(vpic)` acquires `&vpic_domain(vpic)->arch.hvm.irq_lock` (choosing the master vPIC's container offset via `vpic->is_master`, which is constant after `vpic_init()`). `vpic_ioport_read()` has a single caller (`vpic_intercept_pic_io()`), entered from HVM port-I/O emulation with no spinlocks held. On the `vpic->poll` branch, `vpic_unlock(vpic)` is called **before** `vpic_intack(vpic)` (which acquires `vpic_lock(vpic)` internally), so self-deadlock is impossible.
- **Disassembly verification (`logs/disasm-pre-vpic.txt` vs `logs/disasm-post0011-vpic.txt`):**
  - Pre-fix (`vpic_intercept_pic_io+0x63`): `movzbl 0x25(%r13,%r14,8),%eax` loads the bitfield byte containing `{readsel_isr:1, poll:1, auto_eoi:1, rotate_on_auto_eoi:1, special_fully_nested_mode:1, special_mask_mode:1, is_master:1, int_output:1}` without acquiring `irq_lock`. On an I/O read (`jne 690`) with `poll == 1` (`jne 760`), `and $0xfffffffd,%eax; mov %al,0x25(%r13,%r14,8)` overwrites **all 8 bits** unlocked before `call 460 <vpic_intack>`.
  - Post-fix (`vpic_intercept_pic_io+0x148`): `_spin_lock` (`call 69b; lfence`) executes first; `movzbl 0x25(%rbp,%r15,8),%edx` reloads the bitfield byte inside the lock; `mov %al,0x25(%rbp,%r15,8)` clears `poll` before `_spin_unlock` (`call 7a1`); and `call 460 <vpic_intack>` runs after unlock.
- **Wider race trigger verified (`tests/t_p1_vpic_vpt.c`):** Because `int_output:1` is bit 7 of byte `+0x25`, any concurrent vCPU masking the pending IRQ via OCW1 (`port 0x21`) or issuing EOI via OCW2 under `vpic_lock()` clears `int_output = 0`, only for vCPU0's unlocked `poll = 0` store to restore `int_output = 1` with zero deliverable IRQs, hitting `BUG_ON(irq < 0)` in `vpic_intack()` (`0001_vpic_poll_race: pre_bug_on=1 post_bug_on=0`).

#### `0002` & `0003` — Console flood rate-limiting (`compat/memory.c`, `xenoprof.c`)
- **`0002`:** In `compat_memory_op()`, `XENMEM_exchange` with `nr_extents == 0`, `nr_exchanged == 0`, `in.extent_order == 0`, `out.extent_order == 10` passes every check ahead of `end_extent == 0` without holding memory or privileges, and is reachable from any HVM or PVH guest kernel via a 32-bit compatibility hypercall (`int $0x82` / `vmcall` from a 32-bit code segment; commit text saying "every guest" is slightly imprecise for pure 64-bit PV guests without compat hypercalls, which is non-blocking). Switching `printk(...)` to `gprintk(XENLOG_INFO, ...)` prepends `XENLOG_GUEST`, suppressing the message by default under release `guest_loglvl=none/warning` and rate-limiting it when guest info logging is enabled.
- **`0003`:** `do_xenoprof_op(XENOPROF_enable_virq)` is allowed for non-profiler PV domains (`xenoprof.c:830`), calling `xenoprof_reset_buf(current->domain)` when `d->xenoprof == NULL`. Replacing `printk()` with `gdprintk(XENLOG_DEBUG, "%pd: no xenoprof buffer to reset\n", d)` removes the call completely from release hypervisor builds (`objdump -r` on `xenoprof.o`: `printk` relocations drop from `4` in `bld-pre` to `3` in `bld-post0011`, while appearing in `bld-post0018-debug`).

#### `0004` — `xen/arch/x86/hvm/vpt.c`: `pt_irq_vector()` `vpic[]` array bounds
- In `struct hvm_domain` (`xen/arch/x86/include/asm/hvm/domain.h:72`), `struct hvm_hw_vpic vpic[2]` is followed immediately by `struct hvm_vioapic **vioapic`. When `hpet_set_timer()` creates a non-legacy IO-APIC HPET timer (`PTSRC_ioapic`, `irq` in `20..23`) and any PIC interrupt later fires `pt_intr_post(v, vec, hvm_intsrc_pic)`, `pt_irq_vector()` previously evaluated `vpic[20 >> 3].irq_base` (`vpic[2].irq_base`), reading out of bounds into the `vioapic` pointer (`logs/p1-0004-pre-ubsan.log`: `runtime error: index 2 out of bounds for type 'hvm_hw_vpic [2]'`).
- With `if ( pt->source != PTSRC_isa ) return -1;`, only `PTSRC_isa` timers reach `vpic[isa_irq >> 3]`, and `create_periodic_time()` (`vpt.c:501`) enforces `irq < NR_ISAIRQS (16)` for `PTSRC_isa`, bounding `isa_irq >> 3` strictly to `{0, 1}`. Returning `-1` never matches `int vector` (`0..255`) in `pt_intr_post()`.

#### `0005`–`0009` & `0011` — Boot decompressors (`unlzma.c`, `bunzip2.c`, `unlz4.c`, `lz4/decompress.c`) and check of `unxz.c`, `unzstd.c`, `unlzo.c`
- **`0005` & `0006` (`unlzma.c`):** `0005` matches upstream `5b1185cf2602` byte for byte. In `0006`, `dist_ok(wr, offs)` enforces `offs <= wr->header->dict_size && offs <= get_pos(wr)` at the only two call sites that read historical output (`copy_byte()` and literal-after-match `process_bit0()`). `offs == 0` cannot reach `peek_old_byte()` because `rep0..rep3` initialize to `1` and newly decoded `pos_slot` distances add `+1` after checking `rep0 == 0xffffffff` (end-of-stream marker). Both direct-buffer mode (`buffer[-1]`) and `flush` mode (`dst_size < dict_size`) were confirmed pre-fix ASan `heap-buffer-overflow` -> post-fix clean `-1` return.
- **`0007`, `0008`, `0009` (`bunzip2.c`):**
  - `0007`: Setting `bd->inbufCount = bd->inbufPos` when `bd->fill()` returns `<= 0` restores the `inbufPos == inbufCount` invariant so neither `get_bits()` nor `get_next_block()`'s inline byte reader ever advances `inbufPos` past the end of `inbuf`. (See Section 4 below for `F1` and `F2`.)
  - `0008`: In valid bzip2 blocks (`dbufSize` in `100,000..900,000`), each run symbol adds `runPos` (`RUNA`) or `2 * runPos` (`RUNB`) to `t` and doubles `runPos`. Rejecting `runPos > dbufSize` limits `runPos` to at most `524,288` (`900k` block) and `t` to at most `2 * 1,048,575 < 2.1e6 << INT_MAX`, after which `if (dbufCount + t >= dbufSize)` safely rejects any run exceeding remaining block space without signed overflow.
  - `0009`: `mtfSymbol[]` initializes only indices `0 .. groupCount - 1` (`2 <= groupCount <= 6`). Changing `if (j >= groupCount)` to `if (j + 1 >= groupCount)` inside `for (j = 0; get_bits(bd, 1); j++)` rejects `j == groupCount` before `uc = mtfSymbol[j]`. Using a two-block stream whose first block is a genuine `libbz2` block over all 256 byte values (leaving `mtfSymbol[2] > 6` on the stack) and whose second block sends `groupCount = 2` with unary selector `110` (`j == 2`), `decomp-pre` crashes with `AddressSanitizer:DEADLYSIGNAL` while `decomp-post` cleanly returns `RETVAL_DATA_ERROR (-5)`.
- **`0011` (`lz4/decompress.c`, `unlz4.c`, `lz4.h`):**
  - Every pointer check in `lz4_uncompress()` was rewritten in overflow-free `(size_t)(iend - ip)` and `(size_t)(oend - op)` subtraction form: literal token fetch (`ip >= iend`), literal `0xFF` run extension (`ip >= iend` and `length > (size_t)(oend - op)` preventing 32-bit `size_t` wrap), literal copy (`length > (size_t)(oend - op) || length > (size_t)(iend - ip)`), final-literal fast exit (`(size_t)(oend - cpy) < COPYLENGTH` requiring `cpy == oend` and guarding `if (length) memcpy(...)` against 0-length NULL UB), non-final literal `LZ4_WILDCOPY` read-ahead (`(size_t)(iend - ip) - length < COPYLENGTH`, which also guarantees `>= 2` bytes for `get_unaligned_le16(ip)` match offset!), match offset (`!offset || offset > (size_t)(cpy - dest)`), match-length `0xFF` extension (`ip >= iend` and `length > (size_t)(oend - op)`), match total output check (`length > (size_t)(oend - op) + (STEPSIZE - 4)` after the initial `STEPSIZE`-byte copy, which is safe because the earlier `(size_t)(oend - cpy) >= COPYLENGTH (8)` guarantee ensured at least `8 >= STEPSIZE` bytes were available for that initial copy!), and `LZ4_SECURECOPY` tail guard in both `#if LZ4_ARCH64` (`STEPSIZE = 8`) and `#else` (`STEPSIZE = 4`) branches (`if ((size_t)(oend - op) > COPYLENGTH) LZ4_SECURECOPY(...)`).
  - `_output_error:` now returns `ip > source ? -(int)(ip - source) : -1`, closing the `ip == source` zero-byte chunk false-success bug.
  - `unlz4()` now enforces `!last_chunk`, exact `chunksize == in_chunk` consumption, and `out_len == 0` at EOF when `!fill`.
  - Verified both 32-bit compilation (`gcc -m32 -ffreestanding -D__MINIOS__ -Wall -Werror -c`, strict-alignment and fast-unaligned) and 32-bit `LZ4_ARCH64 == 0` runtime ASan/UBSan execution (`decomp-post0019-lz4arch32`).
- **Audit of neighboring Xen 4.19 decompressors (`unxz.c`, `unzstd.c`, `unlzo.c`):**
  - `unxz.c` and `unzstd.c` pass explicit `in_size`/`out_size` bounds (`struct xz_buf` / `ZSTD_inBuffer` & `ZSTD_outBuffer`) into upstream XZ Embedded and Zstandard decoders that check input and output bounds on every slice.
  - `unlzo.c` checks `in_len < HEADER_SIZE_MIN`, `end - parse < 8 + 1 + 4`, `end - parse < l + 4`, `in_len < 4`, `dst_len > LZO_BLOCK_SIZE`, `in_len < 8`, and `src_len <= 0 || src_len > dst_len || src_len > in_len` before calling `lzo1x_decompress_safe(in_buf, src_len, out_buf, &tmp)`. One minor observation (not a bug in Qubes's in-memory boot path, where `fill == NULL`): `unlzo.c`'s unused streaming `fill != NULL` path (`parse_header(input, ...)` on line 172 when `input == NULL`) would dereference `NULL` if `unlzo` were ever called in streaming mode, and like `unlzma`/`bunzip2` (`F3`), direct-memory `unlzo` trusts the caller's pre-sized `output` buffer. Neither affects Qubes OS, where hypervisor decompressors run solely on dom0's trusted kernel/initramfs buffers in memory mode (`input != NULL, fill == NULL`).

#### `0010` — `tools/xenstored/domain.c`: `disconnect_domain()` lifecycle & interaction with `11327`, `0017`, `0018`
- **Why `0010` is needed:** Patch `11327-xen-419-xenstored-domain-uaf.patch` introduced `disconnect_domain()` so `do_release()` and `check_domain()` unlink `conn` from `talloc_autofree_context()` instead of calling `talloc_free(conn)` directly when a stubdomain holds a `talloc_reference()` on the guest connection via `XS_SET_TARGET`. In that target-pinned state, `conn` outlives `struct domain` (`conn->domain = NULL, conn->is_ignored = true`), so `destroy_conn()` does **not** run at `disconnect_domain()` time.
- **Invariants verified in `0010` (and full `0010` + `0017` + `0018` stack):**
  1. `ignore_connection(conn, 0)` runs **before** `talloc_free(domain)`, so watch/transaction/buffer accounting decrements still resolve `domain` in `domhash` without firing `corrupt()`.
  2. `conn->ref_list` entries (detached `talloc_steal(NULL, out)` requests awaiting watcher delivery) are unlinked and have `req->on_ref_list = false` cleared, matching `destroy_conn()`. When watchers subsequently drain their `XS_WATCH_EVENT` packets (`core.c:224`), `domain_outstanding_dec()` is skipped for the already-freed domain while `talloc_free(req)` still frees the request cleanly with zero leak.
  3. `conn->delayed` requests are freed (`0010` frees them in `disconnect_domain()`; `0017` hoists that loop into `ignore_connection()` so all `ignore_connection()` callers benefit; `0018` calls `lu_abort_for_conn(conn)` immediately beforehand so `lu_status->in` never dangles).
  4. `conn_free_target(conn)` drops any downstream `conn->target` reference held by the disconnecting domain immediately rather than pinning it until the outer stubdomain exits.
- **Note for upstream submission:** As Fable noted (`F5`), `0010`'s `Fixes: fd30823a` trailer references the local stack commit hash of `11327-xen-419-xenstored-domain-uaf.patch`; if submitted upstream to `xen-devel`, `11327`, `0010`, `0017` (part 3), and `0018` should be squashed into one cohesive `xenstored` connection-lifecycle series.
- **Real-object ASan+UBSan verification (`logs/p1-0010-xenstored-pre-post.log`):**
  ```text
  === Running t_p1_0010_xenstored on p1-0009 (0a0e81b) ===
  after do_release(2): c2->is_ignored=1 c2->domain=(nil) c2->target=0x512000000690 delayed_empty=0 ref_list_empty=0
  FAIL [target]: c2->target still pinned (0x512000000690)
  FAIL [delayed]: c2->delayed still non-empty on domain-less ignored connection
  FAIL [ref_list]: c2->ref_list still non-empty after disconnect_domain
  after draining watcher XS_WATCH_EVENT: corrupt_hits=1 msg='Missing domain 2'
  FAIL [accounting]: draining watch event triggered corrupt('Missing domain 2')
  VERDICT: FAIL (fails=4)
  TAG=p1-0009 RC=1

  === Running t_p1_0010_xenstored on p1-0010 (8e139d3) ===
  after do_release(2): c2->is_ignored=1 c2->domain=(nil) c2->target=(nil) delayed_empty=1 ref_list_empty=1
  after draining watcher XS_WATCH_EVENT: corrupt_hits=0 msg=''
  VERDICT: PASS (fails=0)
  TAG=p1-0010 RC=0

  === Running t_p1_0010_xenstored on p1-0018 (fa09cb7) ===
  after do_release(2): c2->is_ignored=1 c2->domain=(nil) c2->target=(nil) delayed_empty=1 ref_list_empty=1
  after draining watcher XS_WATCH_EVENT: corrupt_hits=0 msg=''
  VERDICT: PASS (fails=0)
  TAG=p1-0018 RC=0
  ```

---

## 4. Verification of `F1` & `F2` (`0007` `bunzip2.c`) and Candidate Patch `0019`

We independently reproduced both `claude-fable-5-2`'s `F1` finding and the pre-existing `F2` shift UB on unmodified `xen/common/bunzip2.c`, and tested our candidate fixup `patches/p1-candidates/0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch` (`SHA-256: e8b51594edd9b32da6f826007939041340f3dd7157133b6615081b95b3d3b467`):

1. **`F1` (`bunzip2.c:395:22`, truncated stream shift by 32 or 36 bits after `0007`):**
   - Mechanism: When `bd->inbufBitCount < hufGroup->maxLen` and `bd->inbufPos == bd->inbufCount`, `get_next_block()` calls `j = get_bits(bd, hufGroup->maxLen); goto got_huff_bits;`. At EOF, `get_bits()` sets `bd->io_error = RETVAL_UNEXPECTED_INPUT_EOF` and returns `0` **without modifying `bd->inbufBitCount`**. `got_huff_bits:` decodes `j = 0` as a `minLen`-bit symbol (`i = 1`) and executes `bd->inbufBitCount += (hufGroup->maxLen - i)` (`+19` when `maxLen = 20, minLen = 1`). When symbol #51 switches to Group 1 (`maxLen = 2`), `bd->inbufBitCount -= 2` leaves `inbufBitCount` at `36` (6 zero bytes) or `32` (8 zero bytes), and `bd->inbufBits >> bd->inbufBitCount` triggers C undefined behavior.
   - Impact on published `0007`: Non-blocking. No out-of-bounds memory read or write occurs (ASan is completely clean) and `bunzip2()` still rejects the stream with `RETVAL_DATA_ERROR (-5)`.
2. **`F2` (`bunzip2.c:136:29`, signed `1 << 31` UB on valid bzip2 streams, plus `bits_wanted == 32` mask):**
   - Mechanism: Whenever a bzip2 block ends with `7` bits remaining in `bd->inbufBits`, reading the next 48-bit magic leaves `7` bits (`7 -> 15 -> 23 -> 31 - 24 = 7`), and reading the 32-bit `headerCRC` or `totalCRC` advances `inbufBitCount` through `7 -> 15 -> 23 -> 31 < 32`, entering `if (bd->inbufBitCount >= 24)` with `inbufBitCount == 31` and evaluating signed `(1 << 31)`!
3. **Pre/Post Sanitizer Matrix (`logs/p1-decomp-all-4-builds.log`):**

```text
Build                      | 0005 shift | 0006 OOB (x2) | 0007 trunc | F1 (sh32/36) | F2 (valid bz2) | 0008 run | 0009 sel  | 0011 LZ4 (x5) | Valid (x5)
---------------------------+------------+---------------+------------+--------------+----------------+----------+-----------+---------------+-----------
decomp-pre (p1-base)       | UBSan FAIL | ASan FAIL     | ASan FAIL  | ASan/UB FAIL | UBSan FAIL     | UB/ASan  | ASan SEGV | 4 ASan + 1 ok | 3/5 (F2)
decomp-post (published)    | CLEAN PASS | CLEAN PASS    | CLEAN PASS | UBSan FAIL   | UBSan FAIL     | CLEAN    | CLEAN     | 5/5 CLEAN     | 3/5 (F2)
decomp-post0019 (with 0019)| CLEAN PASS | CLEAN PASS    | CLEAN (-3) | CLEAN (-3)   | CLEAN PASS     | CLEAN    | CLEAN     | 5/5 CLEAN     | 5/5 EXACT
decomp-post0019-lz4arch32  | CLEAN PASS | CLEAN PASS    | CLEAN (-3) | CLEAN (-3)   | CLEAN PASS     | CLEAN    | CLEAN     | 5/5 CLEAN     | 5/5 EXACT
```

---

## 5. Sign-Off

- **Published `p1-xen-419/0001`–`0011` verdict:** **11 / 11 PASS** (`0` regressions, `0` blocking defects; safe to keep published as-is).
- **Dual review status for `P1` (`0001`–`0018`):** With `claude-fable-5-2`'s `19/19 PASS` (`fable-5-2-p1-xen-419-review.md`), `gemini-4-carbon`'s prior `PASS` on `0012`–`0018` (`verify-carbon-p1b.md` + `cross-signoff-rounds-1-2-3.md`), and this independent `gemini-4-carbon` `11/11 PASS` on `0001`–`0011`, **the required dual `claude-fable-5-2` + `gemini-4-carbon` hostile review of `P1` is now 100% complete.**
- **Optional hardening candidate:** `patches/p1-candidates/0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch` is verified and ready if the maintainer wishes to eliminate the non-blocking `F1`/`F2` UBSan shifts in `bunzip2.c`.

Reviewer: `gemini/gemini-4-carbon`
2026-12-09
