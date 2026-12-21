# Class Verification: Chunk X43-0118

- **Chunk:** `X43-0118` (`r43`, Xen 4.19.6-9)
- **File:** `xen/include/xen/byteorder/little_endian.h:1-102`
- **Setup class:** `BOOT` (`scope.tsv`: `inline functions used by 1 compile-unit uses (BOOT 1), e.g. xen/common/unxz.c`)
- **Class changes:** `0` (no function moved out of `BOOT`)

## Summary

No function in `xen/include/xen/byteorder/little_endian.h:1-102` is moved to `G` or `D0`. All 12 `static inline` functions are either not compiled into `xen-syms` (`11` functions, `built=no`) or compiled solely into `xen/common/unxz.init.o` (`1` function, `__le32_to_cpup`, `built=yes`), which runs only during boot-time dom0 kernel decompression before dom0 or any untrusted domain starts and is discarded in `init_done()`.

## Per-function class check

| Function | Lines | `built` | Setup class | Final class | Justification / caller evidence |
|---|---:|---|---|---|---|
| `__cpu_to_le64p` | 39-42 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:43` (`cpu_to_le64p`); zero callers in `r43/xen` or `r43/tools`. |
| `__le64_to_cpup` | 43-46 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:44` (`le64_to_cpup`); zero callers in `r43/xen` or `r43/tools`. |
| `__cpu_to_le32p` | 47-50 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:45` (`cpu_to_le32p`); zero callers in `r43/xen` or `r43/tools`. |
| `__le32_to_cpup` | 51-54 | yes | BOOT | BOOT (`unreachable`) | Sole DWARF entry (`meta/r43/build/dwarf-functions.tsv:10367`) is in `xen/common/unxz.c` (`unxz.init.o`). Reached only via `__start_xen()` (`xen/arch/x86/setup.c:2035`) -> `create_dom0()` (`setup.c:959`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:631,633`) -> `dom0_construct_pv()` (`xen/arch/x86/pv/dom0_build.c:419`) / `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:664`) -> `bzimage_parse()` (`xen/arch/x86/bzimage.c:131`) -> `decompress()` (`xen/common/decompress.c:23`) -> `unxz()` (`xen/common/unxz.c:160`) -> `dec_stream_header`/`dec_stream_footer`/`dec_block_header` (`xen/common/xz/dec_stream.c:393,427,435,459`) -> `get_le32()` (`xen/common/xz/private.h:31`) -> `le32_to_cpup` (`generic.h:46`). Entire path is `__init` and freed in `init_done()` (`setup.c:734`). |
| `__cpu_to_le16p` | 55-58 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:47` (`cpu_to_le16p`); zero callers in `r43/xen` or `r43/tools`. |
| `__le16_to_cpup` | 59-62 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:48` (`le16_to_cpup`); sole `r43/xen` reference (`xen/common/lz4/defs.h:21`) is in the `#else` branch of `#ifdef __XEN__` (inactive in Xen builds). `tools/libs/guest/xg_dom_decompress_lz4.c:20` defines its own separate function. |
| `__cpu_to_be64p` | 63-66 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:49` (`cpu_to_be64p`); zero callers in `r43/xen` or `r43/tools`. |
| `__be64_to_cpup` | 67-70 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:50` (`be64_to_cpup`); zero callers in `r43/xen` or `r43/tools`. |
| `__cpu_to_be32p` | 71-74 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:51` (`cpu_to_be32p`); zero callers in `r43/xen` or `r43/tools`. |
| `__be32_to_cpup` | 75-78 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:52` (`be32_to_cpup`); `r43/xen` callers are `xen/common/device_tree.c` (`NB`, `CONFIG_HAS_DEVICE_TREE` unset on x86) and `xen/common/unlzo.c:47` (inactive `#else` branch of `#ifdef __XEN__`). `tools/libs/guest/xg_dom_decompress_unsafe_lzo1x.c:30` defines its own separate function. |
| `__cpu_to_be16p` | 79-82 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:53` (`cpu_to_be16p`); zero callers in `r43/xen` or `r43/tools`. |
| `__be16_to_cpup` | 83-86 | no | BOOT | BOOT (`not-built`) | Aliased by `generic.h:54` (`be16_to_cpup`); sole `r43/xen` caller (`xen/common/unlzo.c:42`) is in the inactive `#else` branch of `#ifdef __XEN__`. `tools/libs/guest/xg_dom_decompress_unsafe_lzo1x.c:19` defines its own separate function. |

## Additional include and macro checks

- **`tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:35`** directly includes `../../xen/include/xen/byteorder/little_endian.h`, together with `unaligned.h`, `xxhash64.c`, and `unzstd.c`. None of those files call any of the 12 `__*p` functions (only the non-pointer macros via `unaligned.h`), and `tools/libs/guest/` decompressors are outside the Qubes attack surface (`tools-selection.tsv`: Qubes boots qubes from dom0-supplied kernels).
- **Non-function macros (lines 4-9, 14-37, 87-98):** `<asm/byteorder.h>` (which includes `little_endian.h`) is included by `bitmap.h`/`bitmap.c`/`msi.h` (for `__LITTLE_ENDIAN` / `__LITTLE_ENDIAN_BITFIELD`), `libelf-private.h` (for `swab*`), `ehci-dbgp.c` (D0, `cpu_to_le16`), and `xen/include/xen/unaligned.h` (used in DWARF by boot decompressors, D0 `sha2-256.c`, and `xen/lib/xxhash64.c`, which itself is only called by boot-only `xen/common/zstd/decompress.c`). None of those expand any of the 12 functions in `X43-0118`, and all macros in lines 14-37 and 87-98 are clean identity casts, `__swab*` wrappers, or `do {} while (0)` no-ops.
