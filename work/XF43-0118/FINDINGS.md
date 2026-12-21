No leads

## Review summary

Chunk `X43-0118` covers `xen/include/xen/byteorder/little_endian.h:1-102` (12 `static inline` pointer byteorder helpers plus endianness and byte-swap wrapper macros) in `r43` (Xen 4.19.6-9).

1. **Class check (no attacker reachability):** None of the 12 functions can be reached by an HVM/PVH qube, a stub domain, or a driver domain under Qubes OS defaults.
   - Eleven functions (`built=no` in `chunks/X43-0118.tsv`, absent from `meta/r43/build/dwarf-functions.tsv`) are not compiled into `xen-syms`: nine have zero callers anywhere in `r43/xen`, and the remaining three (`__le16_to_cpup`, `__be32_to_cpup`, `__be16_to_cpup`) have callers only in inactive `#else` branches of `#ifdef __XEN__` (`xen/common/lz4/defs.h:21`, `xen/common/unlzo.c:42,47`) or in `xen/common/device_tree.c` (`NB`, `CONFIG_HAS_DEVICE_TREE` unset on x86).
   - The sole compiled function, `__le32_to_cpup` (lines 51-54, `built=yes`, `meta/r43/build/dwarf-functions.tsv:10367`), is inlined only into `xen/common/unxz.init.o` through `get_le32()` (`xen/common/xz/private.h:31`) -> `le32_to_cpup` (`xen/include/xen/byteorder/generic.h:46`). Its sole call path is `__start_xen()` (`xen/arch/x86/setup.c:2035`) -> `create_dom0()` (`setup.c:959`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:631,633`) -> `dom0_construct_pv()` (`xen/arch/x86/pv/dom0_build.c:419`) or `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:664`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:131`) -> `decompress()` (`xen/common/decompress.c:23`) -> `unxz()` (`xen/common/unxz.c:160`) -> `dec_stream_header()` / `dec_stream_footer()` / `dec_block_header()` (`xen/common/xz/dec_stream.c:393,427,435,459`). Every function on this path is `__init`, reads only the bootloader-supplied dom0 kernel image, and is freed in `init_done()` (`setup.c:734`) before dom0 or any guest starts.

2. **Full-range memory-safety check (`code-note` pass on lines 1-102):** No clear memory-safety bugs were found.
   - All four compiled call sites of `__le32_to_cpup` in `xen/common/xz/dec_stream.c` (lines 393, 427, 435, 459) read 4-byte-aligned offsets strictly inside `s->temp.buf[1024]` (`HEADER_MAGIC_SIZE + 2 == 8`, `0`, `4`, and `s->temp.size` in `[4..1020]` a multiple of 4 after `s->temp.size -= 4` from `((uint32_t)b->in[b->in_pos] + 1) * 4` in `[8..1024]`), with `s != NULL` checked at `xen/common/unxz.c:179`.
   - Lines 69, 77, and 85 (`__be64_to_cpup`, `__be32_to_cpup`, `__be16_to_cpup`, all `not-built`) cast `const __beN *p` to `(__uN *)p`, dropping `const`, before calling `__swab{64,32,16}p(const __uN *x)`. Because `__swab*p` takes a `const` pointer and only reads `*x`, this is a type-qualifier nit rather than a memory-safety defect; upstream Xen cleaned it up in commits `61ea18e39a`, `60db1b1ccd`, and `cdbaca6faa` (31 Oct 2024).
   - Non-function macros in lines 14-37 and 87-98 are properly parenthesized identity casts, `__swab*` wrappers, or `do {} while (0)` little-endian in-situ no-ops with no defects.

3. **Duplicate and upstream check:**
   - `xsa-history.tsv` records no XSAs touching `xen/include/xen/byteorder/little_endian.h`.
   - `xen/include/xen/byteorder/little_endian.h` is absent from `r44` (Xen 4.22.0) and removed in newest upstream `QubesOS/xen` (HEAD `119f9b8f47`) by commit `de68c123ff73` ("xen: Remove old byteorder infrastructure"), superseded by compiler-builtin common byteorder headers (`f6784ea2f967`).
   - `/srv/qubes-lab/tracker` contains no prior findings or leads for `little_endian.h`.
