# XV-050: second review of XF43-0118 (chunk X43-0118)

No VERDICT lines: FINDINGS.md of XF43-0118 has no `## LEAD` line (it opens with "No leads"), so there is no lead to judge. The sections below show what I checked to make sure the chunk has no missed lead.

Chunk X43-0118 is r43 (Xen 4.19.6 with the qubes-vmm-xen release4.3 queue, rel 9), class BOOT, `xen/include/xen/byteorder/little_endian.h:1-102`, 12 functions. The file has no copy in r44 (`r43-delta.tsv`: "absent from r44"). Paths are in `/srv/lanes/xenwave/trees/r43/` unless a line says otherwise.

## 1. What the code does

The 12 functions are one-statement helpers that read a 16-, 32- or 64-bit value through a pointer. The six little-endian ones (lines 39-62) return `*p` with a cast. The six big-endian ones (63-86) return `__swabNNp(p)`. The macros at 14-37 are casts and byte-swap wrappers. The in-place macros at 87-98 expand to an empty statement for little endian and to `__swabNNs()` for big endian. Nothing here indexes an array, takes a length, locks or allocates. The only thing that can go wrong is the read through the caller's pointer, so the question is who calls these helpers and with which pointers.

## 2. What the build compiled

`meta/r43/build/dwarf-functions.tsv:10367` is the only entry for this file: `__le32_to_cpup`, kind `inline`, compile unit `xen/common/unxz.c`. The other 11 helpers have no compiled instance in `xen-syms`, which matches `built=no` in `chunks/X43-0118.tsv`.

## 3. Callers of the 11 helpers that aren't compiled

I searched `xen/` and `tools/` for the 24 names, with and without the leading `__`, outside the byteorder headers themselves:

- `be32_to_cpup()` has 22 uses in `xen/common/device_tree.c`. `scope.tsv` makes that file NB ("not compiled: CONFIG_HAS_DEVICE_TREE is not set in the Qubes config"), and `xen/.config` has no `CONFIG_HAS_DEVICE_TREE` line.
- `le16_to_cpup()` at `xen/common/lz4/defs.h:21`, `be16_to_cpup()` and `be32_to_cpup()` at `xen/common/unlzo.c:42,47`, and `le32_to_cpup()` at `xen/common/xz/private.h:21` each sit in the `#else` branch of `#ifdef __XEN__` (`defs.h:14-24`, `unlzo.c:35-50`, `private.h:13-29`). The hypervisor build skips those branches.
- `tools/libs/guest/xg_dom_decompress_unsafe_xz.c:31`, `xg_dom_decompress_unsafe_lzo1x.c:19,30` and `xg_dom_decompress_lz4.c:20` define local functions with these names and don't use this header's helpers. `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:35` includes the header directly but calls none of the 12. `tools/libs/guest/Makefile.common:56-63` builds it only with `CONFIG_LIBXC_MINIOS=y`, so the dom0 tools build doesn't compile it (it has no row in `tools-selection.tsv`).

There is no other caller, so the 11 `not-built` rows are right.

## 4. The one compiled helper, `__le32_to_cpup()` (lines 51-54)

Callers. In the hypervisor build its only user is the `get_le32()` macro at `xen/common/xz/private.h:31`, which is outside the `#ifdef`. `get_le32()` is used at `xen/common/xz/dec_stream.c:393`, `427`, `435` and `459`. `dec_stream.c` is compiled only as part of `unxz.c` (`meta/r43/build/built-files.tsv:628`).

Reach. `xen/common/Makefile:62` builds `unxz` as `unxz.init.o`. The `.init.o` rule (`xen/Rules.mk:258-273`) stops the build when the object has a non-empty `.text`, `.data` or `.bss`, so no out-of-line copy of the helper can end up in runtime code. `unxz()` (`unxz.c:160`), `decompress()` (`decompress.c:11`) and `bzimage_parse()` (`xen/arch/x86/bzimage.c:107`) are `__init`. `bzimage.c:131` is the only call of `decompress()`, and it runs on dom0's kernel image while Xen builds dom0. `init_done()` (`xen/arch/x86/setup.c:734`) clears and frees the init sections (`setup.c:755-772`) before any other domain exists. So no HVM or PVH qube, stub domain or driver domain can reach the helper. Its only input is the dom0 kernel that the bootloader loaded, which is trusted.

Correctness at the four call sites. `temp.buf` is `uint8_t buf[1024]` (`dec_stream.c:128`).

- Line 393 reads bytes 8 to 11 of the 12-byte stream header (`HEADER_MAGIC_SIZE` is 6 and `STREAM_HEADER_SIZE` is 12, `xen/common/xz/stream.h:22,19`).
- Lines 427 and 435 read bytes 0 to 3 and 4 to 7 of the 12-byte stream footer.
- Line 459 reads 4 bytes at offset `temp.size`, after `temp.size -= 4` at line 457. `temp.size` comes from `block_header.size = (b->in[b->in_pos] + 1) * 4` (`dec_stream.c:604-607`), and a zero byte goes to the index instead (594-598). So the size is 8 to 1024 before the subtraction, and the read ends at byte 1023 at most.

No call site reads outside the buffer, and x86 allows unaligned reads, so alignment doesn't matter here. The NULL check of the decoder state is at `unxz.c:181`. The finder's notes say 179, which is the allocation line; this changes nothing.

So the `unreachable` row is right. It gives the reason the D0 and BOOT finder brief expects ("boot only", `/srv/lanes/xenwave/orchestrator/samples/XF44-0257.prompt.md:47`).

## 5. The finder's remark about lines 69, 77 and 85 (not a lead)

`__be64_to_cpup()`, `__be32_to_cpup()` and `__be16_to_cpup()` cast their `const` pointer to a non-const one before they call `__swabNNp()`. Those callees take a `const` pointer and only read through it (`xen/include/xen/byteorder/swab.h:130-133`, `143-146` and `163-166`, which expand to `__arch__swabNN(*(x))` at `swab.h:82-89`). Nothing is written through the pointer, so the cast is not a defect, and none of the three helpers is compiled. Upstream changed these casts to `const uintNN_t *` in 61ea18e39a, 60db1b1ccd and cdbaca6faa (31 Oct 2024). The r43 copy doesn't have that change.

## Newer code and earlier reports

- dev-qubes (`/srv/qubes-lab/repos/xen` on the lab host, `119f9b8f47`, 2026-11-22) no longer has the file. de68c123ff ("xen: Remove old byteorder infrastructure", 2025-04-18) deleted it after f6784ea2f9 ("xen: Implement common byte{order,swap}.h"). r44 doesn't have it either: `trees/r44` has no `xen/include/xen/byteorder/` directory.
- `xsa-history.tsv` lists no XSA for this file.
- No finding, advisory or queue item names this file or its helpers. The tracker matches are:
  - the wave's own input files, mirrored under `work/XEN-WAVE-SETUP-20261219/`;
  - the finder files of XF43-0096 (`swab.h`) and XF43-0089 (`asm/byteorder.h`), which name this header only as a user of their functions;
  - EXP-U56's diff stat (`src/numstat-xen.txt`, "0 102" for this file), which `earlier-reviews.tsv` lists as the earlier review;
  - a Linux kbuild log.

  Under R, only XF43-0118's own FINDINGS.md names the file, and nothing under JUDGE-QUEUE does.
