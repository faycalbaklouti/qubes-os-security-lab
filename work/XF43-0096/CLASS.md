# Class Check: X43-0096 (`xen/include/xen/byteorder/swab.h:1-183`)

**Setup class:** `D0`
**Class changes:** `0` (no function moved to `G`; file-level `D0` classification stands under the header highest-class rule)

## Summary

None of the 9 functions in `xen/include/xen/byteorder/swab.h` is reachable by an HVM/PVH qube, a PV64 stub domain, or a driver domain under Qubes OS 4.3 defaults (`CONFIG_XSM` unset, dummy policy in `xen/include/xsm/dummy.h`).

## Per-Function Reachability Verification

| Function | Lines | Built | Verified Reachability | Justification / Call Paths |
|---|---:|---|---|---|
| `__fswab16` | 126-129 | yes | BOOT (within D0 header) | Compiled only into `xen/common/libelf/libelf-tools.c:109` (`elf_access_unsigned` via `bswap_16` -> `swab16`) and `xen/common/unlzo.c:84` (`parse_header` via `get_unaligned_be16` -> `be16_to_cpu`). Both are called exclusively from `__init` dom0 boot paths (`construct_dom0` -> `dom0_construct_pv`/`dom0_construct_pvh` and `bzimage_parse` -> `decompress` -> `unlzo`). Not reached at runtime by dom0 or any guest. |
| `__swab16p` | 130-133 | no | Not built (`built=no`) | Referenced only by `little_endian.h:81,85` (`__cpu_to_be16p`/`__be16_to_cpup`). The only x86-tree caller (`unlzo.c:42`) is in the `#else` branch of `#ifdef __XEN__`. |
| `__swab16s` | 134-137 | no | Not built (`built=no`) | Referenced only by macro aliases in `little_endian.h:97-98`, `big_endian.h:91-92`, and `swab.h:179`; zero call sites in `r43/xen`. |
| `__fswab32` | 139-142 | yes | D0 (plus BOOT) | Compiled into `libelf-tools.c:112` (BOOT), `unlzo.c:88,182,203` (BOOT), and `xen/lib/sha2-256.c:85,204` (`sha2_256_transform`/`sha2_256_final` via `get_unaligned_be32`/`put_unaligned_be32`). `sha2_256_digest()` is called only from `xen/arch/x86/cpu/microcode/amd.c:144` (`check_digest`), reached at boot via `__init` early microcode loading (`microcode/core.c:788,850`) and at runtime via `do_platform_op`/`compat_platform_op` `XENPF_microcode_update` (`xen/arch/x86/platform_hypercall.c:314`). Line 229 enforces `xsm_platform_op(XSM_PRIV, op->cmd)` before the command switch, which under dummy XSM (`xen/include/xsm/dummy.h:99,614`) requires `is_control_domain(current->domain)` (dom0 only). (`test_sha2_256` is gated by `#ifdef CONFIG_SELF_TESTS`, unset in Qubes `.config`, and is `__init __constructor`.) |
| `__swab32p` | 143-146 | no | Not built (`built=no`) | Referenced only by `little_endian.h:73,77` and `find-next-bit.c:173`. Callers are `xen/common/device_tree.c` (`CONFIG_HAS_DEVICE_TREE` unset on x86), `unlzo.c:47` (inactive `!__XEN__` branch), and `xen/lib/find-next-bit.c:173` (inactive `#ifdef __BIG_ENDIAN` branch, file also `NB`). |
| `__swab32s` | 147-150 | no | Not built (`built=no`) | Referenced only by macro aliases in `little_endian.h:95-96`, `big_endian.h:89-90`, and `swab.h:180`; zero call sites in `r43/xen`. |
| `__fswab64` | 153-162 | yes | D0 (plus BOOT) | Compiled into `libelf-tools.c:115` (BOOT) and `xen/lib/sha2-256.c:199` (`sha2_256_final` via `put_unaligned_be64`). Same dom0-only runtime gate (`xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:229`) and `__init` boot paths as `__fswab32`. |
| `__swab64p` | 163-166 | no | Not built (`built=no`) | Referenced only by `little_endian.h:65,69` (zero x86 callers) and `xen/lib/find-next-bit.c:171` (inactive `#ifdef __BIG_ENDIAN` branch, file also `NB`). |
| `__swab64s` | 167-170 | no | Not built (`built=no`) | Referenced only by macro aliases in `little_endian.h:93-94`, `big_endian.h:87-88`, and `swab.h:181`; zero call sites in `r43/xen`. |

## Additional Non-Caller Checks

- **Dom0 tools (`r43/tools/`):** `xen/common/libelf/libelf-private.h` uses `<asm/byteorder.h>` only under `#ifdef __XEN__`; userspace tools on Linux include `<byteswap.h>` instead (line 61) and never include `xen/include/xen/byteorder/swab.h`.
- **Decompressors (`unxz.c`, `unzstd.c`):** `xen/common/unxz.c` defines only `XZ_DEC_X86` on x86 (lines 104-118), so the big-endian `bcj_powerpc`/`bcj_sparc` calls in `dec_bcj.c` are not compiled. `ZSTD_readBE*`/`ZSTD_writeBE*` in `xen/common/zstd/mem.h` have zero call sites.
- **Other `<asm/byteorder.h>` includers on x86** (`bitmap.h`, `bitmap.c`, `ehci-dbgp.c`, `lzo.c`, `lz4/defs.h`, `divmod.c`, `asm/msi.h`, and `xsm/flask/` which is `NB` since `CONFIG_XSM` is unset): use only `__LITTLE_ENDIAN` or little-endian identity macros (`le*_to_cpu`/`cpu_to_le*`), never `swab.h` functions.
