# Findings - Chunk X43-0089

No leads.

## Why No Leads Were Filed

1. Class check (all 2 functions remain D0):
   Neither `___arch__swab32` (`xen/arch/x86/include/asm/byteorder.h:7-11`) nor `___arch__swab64` (`xen/arch/x86/include/asm/byteorder.h:13-24`) is reachable from an HVM or PVH qube, a PV stub domain, or a PCI driver domain under Qubes OS defaults, either directly or through data dom0 forwards. All 5 built compile-unit uses in `r43` are boot-only `.init` dom0 kernel loaders (`xen/common/libelf/libelf-tools.c`, `xen/common/unlzo.c`) or dom0/boot AMD microcode digest verification (`xen/lib/sha2-256.c` via `do_platform_op(XENPF_microcode_update)`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain()`).

2. Memory-safety and correctness check (0 `code-note` leads):
   Both functions perform pure register-only byte swaps with no memory accesses, pointer dereferences, integer arithmetic, locks, refcounts, or assertions:
   - `___arch__swab32` (`lines 7-11`) runs `asm("bswap %0" : "=r" (x) : "0" (x))` on a 32-bit unsigned `__u32` (`uint32_t`). `bswap` reverses the 4 bytes of the 32-bit GPR, does not modify `EFLAGS`, and satisfies `__attribute_const__`.
   - `___arch__swab64` (`lines 13-24`) packs `__u64 val` into `union { struct { __u32 a, b; } s; __u64 u; } v` (zero padding, 8 bytes, well-defined under Xen's `-std=gnu99 -fno-strict-aliasing` in `Config.mk:174,176`) and executes `asm("bswapl %0 ; bswapl %1 ; xchgl %0,%1" : "=r" (v.s.a), "=r" (v.s.b) : "0" (v.s.a), "1" (v.s.b))`. The two `"=r"` outputs occupy distinct 32-bit GPRs tied to inputs `"0"` and `"1"`, neither `bswapl` nor register-register `xchgl` alters `EFLAGS` or asserts `LOCK#`, and both halves are read back through `return v.u`.
   - The wrapper macros `__arch__swab64(x)` and `__arch__swab32(x)` (`lines 29-30`) evaluate their argument once.

3. Duplicate, XSA, and upstream check:
   - `xsa-history.tsv` lists no XSAs touching `xen/arch/x86/include/asm/byteorder.h`.
   - The public tracker (`/srv/qubes-lab/tracker`) has no security leads or advisories against `___arch__swab32`, `___arch__swab64`, or `xen/arch/x86/include/asm/byteorder.h`.
   - In `r44` (Xen 4.22.0) and newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`), the file was removed as part of a byteorder cleanup (`0d87ca0237` "x86: modernize swab64()", `958581014b` "xen/arch: Switch to new byteorder infrastructure", and `209ab249bd` "x86: Drop asm/byteorder.h", all non-security cleanups with no functional change).
