# Findings - X43-0056 (`xen/arch/x86/string.c:1-68`, tree `r43`)

No leads.

## Why the bug-class pass found nothing

All three functions in `xen/arch/x86/string.c` (`memcpy`, `memset`, `memmove`) are minimal x86-64 inline-assembly primitives providing out-of-line symbols for compiler-emitted calls and direct hypervisor calls:

- **`memcpy` (lines 10-23):** Splits unsigned `size_t n` into `n / BYTES_PER_LONG` (`n >> 3`, full 64-bit `rcx`) for `rep movsq` and `n % BYTES_PER_LONG` (`0..7`) moved via `mov %k4, %k3` (zero-extending to 64-bit `rcx`) for `rep movsb`. Output earlyclobbers (`"=&c"`, `"=&D"`, `"=&S"`) prevent `%4` from aliasing `rcx`/`rdi`/`rsi` and preserve `dest` for return; `"memory"` clobber prevents reordering. Safe for `n == 0` (zero iterations, no dereferences) and for forward overlapping copies (`dest < src`, including `1 <= src - dest < 8`) as relied on by `memmove`.
- **`memset` (lines 25-36):** Uses `rep stosb` with full 64-bit `size_t n` in `rcx`, fill byte `al` from `int c`, earlyclobbers on `rcx` and `rdi` preserving `s` for return, and a `"memory"` clobber. Safe for all `size_t n` including `0`.
- **`memmove` (lines 38-58):** Returns early on `unlikely(!n)` (line 42) so `n - 1 + ptr` (line 54) cannot underflow. For `dest < src` (line 45), explicitly calls parenthesized `(memcpy)(dest, src, n)` (line 47) rather than `__builtin_memcpy`, preserving forward-copy semantics on overlap. For `dest >= src`, executes `std; rep movsb; cld` from `n - 1 + src` to `n - 1 + dest` with earlyclobbers and `"memory"` clobber. Nested interrupts, NMIs, MCEs, `#DB`, `#DF`, and exceptions during `DF = 1` are protected because every Xen entry path in `xen/arch/x86/x86_64/entry.S` executes `SAVE_ALL` (`xen/arch/x86/include/asm/asm_defns.h:226`), which runs `cld` before any string instruction or C call, and `IRETQ` restores `DF = 1` to finish `rep movsb` and clear `DF`.

None of the functions touch `__user` pointers, guest handles, locks, refcounts, `ASSERT`/`BUG_ON`, or XSM state, and none are invoked indirectly (compatible with `CONFIG_XEN_IBT=y`). All three are reachable under Qubes OS defaults from untrusted HVM, PVH, PV64 stub, and driver domains (`scope.tsv` class `G` is accurate), and callers are responsible for validating buffer bounds and pointers before invoking these standard C primitives.

## Comparison with `r44` and upstream history

`r43` differs from `r44` solely because upstream Xen 4.21/4.22 commits `eabcdd0faa` ("x86: re-work memset()") and `d6397bd0e1` ("x86: re-work memcpy()") moved `memset` and `memcpy` into `xen/arch/x86/lib/memset.S` and `xen/arch/x86/lib/memcpy.S` to add ERMS alternatives patching (performance optimization, not a bug fix). `memmove` in `r43` is identical to `r44` (`xen/arch/x86/string.c:10-30`). Prior bug fixes in upstream history (`503ddff720` earlyclobber constraints, `4a1d823f70` `n == 0` guard in `memmove`, `7b93d92a35` parenthesized `(memcpy)` call in `memmove`) are all present in `r43`, and `xsa-history.tsv` records no XSAs for this file.
