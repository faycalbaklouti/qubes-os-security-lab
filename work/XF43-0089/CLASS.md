# Class Review - Chunk X43-0089

Chunk: `X43-0089` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`, initial class `D0`, `xen/arch/x86/include/asm/byteorder.h:1-36`, 2 functions, both `built=yes`).

Summary: 0 functions moved to another class. Both `___arch__swab32` and `___arch__swab64` remain `D0`.

## Functions Moved to Another Class

None.

## Verification That Both Functions Remain D0

`xen/arch/x86/include/asm/byteorder.h` defines `___arch__swab32` (`lines 7-11`) and `___arch__swab64` (`lines 13-24`), wrapped by `__arch__swab32` / `__arch__swab64` (`lines 29-30`) and reached through `<xen/byteorder/swab.h>`, `<xen/byteorder/little_endian.h>`, `<xen/byteorder/generic.h>`, `<xen/unaligned.h>`, and `xen/common/libelf/libelf-private.h` (`bswap_32` / `bswap_64` under `#ifdef __XEN__`).

Both `meta/r43/build/dwarf-functions.tsv` (lines 3120-3124) and a source-wide search of `trees/r43/xen/` show exactly 5 built compile-unit uses across 3 files (matching `scope.tsv`: BOOT 3, D0 2):

1. `xen/lib/sha2-256.c` (D0 / BOOT) - calls `___arch__swab32` via `get_unaligned_be32` (`line 85`) and `put_unaligned_be32` (`line 204`), and `___arch__swab64` via `put_unaligned_be64` (`line 199`):
   - The sole caller of `sha2_256_digest()` in the built hypervisor is `xen/arch/x86/cpu/microcode/amd.c:check_digest()` (`line 144`), called only from `cpu_request_microcode()` (`amd.c:504`). (`test_sha2_256()` at `sha2-256.c:246-253` is `__init __constructor` under `#ifdef CONFIG_SELF_TESTS`, which is unset in Qubes `xen/.config`.)
   - `ucode_ops.cpu_request_microcode` has two call sites in `xen/arch/x86/cpu/microcode/core.c`:
     - Boot only: `early_microcode_update_cpu()` (`line 850`, `__init`) <- `early_microcode_init()` (`line 914`, `__init`).
     - Runtime (dom0 only): `parse_blob()` (`line 252`) <- `microcode_update_helper()` (`line 607`) <- `microcode_update()` (`line 743`) <- `do_platform_op()` case `XENPF_microcode_update` (`xen/arch/x86/platform_hypercall.c:308-314`).
   - `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:228-230` before dispatching any command. Under Qubes OS defaults (`CONFIG_XSM` is unset), `xen/include/xsm/dummy.h:611-615` inlines `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:96-99`), which requires `is_control_domain(src)` and rejects HVM/PVH qubes, PV stub domains, and PCI driver domains with `-EPERM`. Microcode blobs are supplied by dom0, not forwarded from untrusted guests.

2. `xen/common/libelf/libelf-tools.c` (BOOT) - calls `___arch__swab32` (`line 112`, `bswap_32`) and `___arch__swab64` (`line 115`, `bswap_64`) in `elf_access_unsigned()`:
   - `xen/common/libelf/Makefile` renames all sections of `libelf.o` to `.init.*`, so this code exists only during boot and is freed afterwards.
   - Its only x86 callers are `__init` dom0 kernel builders: `xen/arch/x86/pv/dom0_build.c:dom0_construct()` (`lines 357, 422-436, 824`) and `xen/arch/x86/hvm/dom0_build.c:pvh_load_kernel()` (`lines 644, 670-700`).
   - Userspace `tools/` builds of `libelf` compile the `#else /* !__XEN__ */` branch of `libelf-private.h` and never include `xen/arch/x86/include/asm/byteorder.h`.

3. `xen/common/unlzo.c` (BOOT) - calls `___arch__swab32` via local `get_unaligned_be32()` (`line 47`, `be32_to_cpup`), invoked in `parse_header()` (`line 88`) and `unlzo()` (`lines 182, 203`):
   - Compiled as `unlzo.init.o` (`xen/common/Makefile:62`) with `__init`, called only via `decompress()` (`xen/common/decompress.c:29`, `__init`) <- `bzimage_parse()` (`xen/arch/x86/bzimage.c:131`, `__init`) <- dom0 kernel loading at boot.

## Other Includers Verified Not To Call `___arch__swab32` or `___arch__swab64`

- G-class files including `<asm/byteorder.h>` or `<xen/unaligned.h>` (`xen/common/bitmap.c`, `xen/include/xen/bitmap.h`, `xen/arch/x86/include/asm/msi.h`, `xen/lib/xxhash64.c`, `xen/lib/xxhash32.c`): use only `__LITTLE_ENDIAN`/`__BIG_ENDIAN` preprocessor checks or little-endian no-ops (`get_unaligned_le32`/`get_unaligned_le64`), never big-endian byte-swaps.
- `xen/drivers/char/ehci-dbgp.c` (D0): uses only `cpu_to_le16` (no-op on little-endian x86).
- `xen/common/xz/dec_bcj.c` (BOOT): `get_unaligned_be32`/`put_unaligned_be32` (`lines 166, 172, 322, 329`) are under `#ifdef XZ_DEC_POWERPC` and `#ifdef XZ_DEC_SPARC`; on x86 `xen/common/unxz.c:104-118` defines only `XZ_DEC_X86`, and `unxz.init.o` is boot-only.
- `xen/common/zstd/mem.h` (BOOT): `ZSTD_readBE32`/`ZSTD_writeBE32`/`ZSTD_readBE64`/`ZSTD_writeBE64` (`lines 115-121`) have no callers, and `unzstd.init.o` is boot-only.
- `xen/common/lzo.c` and `xen/common/lz4/` (BOOT): no big-endian byte-swap uses.
- `xen/lib/find-next-bit.c` (NB), `xen/lib/divmod.c` (NB), `xen/common/device_tree.c` (NB, `CONFIG_HAS_DEVICE_TREE` unset), and `xen/xsm/flask/` (NB, `CONFIG_XSM_FLASK` unset): not compiled or not linked in the Qubes x86 build (`find-next-bit.c` swab helpers are also `#ifdef __BIG_ENDIAN`).
