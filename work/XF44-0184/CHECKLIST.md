# Bug-Class Checklist — X44-0184

Chunk: `X44-0184` (`r44`, 247 lines, 8 chunk functions + top-level asm `arch_generic_hweightl`)
Files:
- `xen/arch/x86/lib/clear-page.S:1-60`
- `xen/arch/x86/lib/copy-page.S:1-62`
- `xen/arch/x86/lib/generic-hweightl.c:1-75`
- `xen/arch/x86/lib/memcpy.S:1-20`
- `xen/arch/x86/lib/memset.S:1-30`

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `xen/arch/x86/lib/clear-page.S`:
  - `clear_page_sse2` (lines 8-22): constant `PAGE_SIZE/32` (128) in `%ecx`, 4x8-byte `movnti` stores per iteration, `add $32, %rdi`, `sub $1, %ecx; jnz 0b` covers exact `[pg, pg + 4096)`.
  - `clear_page_clzero` (lines 24-39) and boot patcher `early_cpu_init()` (`xen/arch/x86/cpu/common.c:350-381`): `size = ((ebx >> 8) & 0xff) * 8` capped at `128`, requires `size && !(size & (size - 1))` (power of two in `{8, 16, 32, 64, 128}`), patches 4-byte count `PAGE_SIZE / size` (`32..512`) at `clear_page_clzero_post_count[-1]` and signed `int8_t` step `-size` (`-8..-128`, including `-128 = 0x80` where `sub $-128, %rax` adds `+128`) at `clear_page_clzero_post_neg_size[-1]`; otherwise clears `X86_FEATURE_CLZERO`.
  - `clear_page_hot` (lines 45-60): constant `PAGE_SIZE/8` (`512`) for `rep stosq` and `PAGE_SIZE` (`4096`) for ERMS `rep stosb`; 32-bit `mov` zero-extends `%rcx` and `xor %eax, %eax` zero-extends `%rax`.
- Checked `xen/arch/x86/lib/copy-page.S`:
  - `copy_page_cold` (lines 16-47): constant `PAGE_SIZE/(4*8)-3 = 125` in `%ecx`. Pre-loop loads block 0 and prefetches `src+64`; loop `0:` runs 125 iterations (`ecx: 125 -> 0`), copying blocks 0..124 and prefetching `src+96..src+4064` (never past `src+4095`); at `ecx=0` (even parity, `PF=1`), `jg 0b` falls through and `jpe 1b` jumps to `1:` (skipping `prefetchnta`) for block 125 (`ecx: 0 -> -1`, `0xff` has `PF=1`) and again for block 126 (`ecx: -1 -> -2`, `0xfe` has `PF=0`), then exits to epilogue storing block 127. Total is 128 x 32B = 4096B exact with no off-by-one.
  - `copy_page_hot` (lines 49-62): constant `PAGE_SIZE/8` (`rep movsq`) and `PAGE_SIZE` (`rep movsb`); zero callers in `r44`.
- Checked `xen/arch/x86/lib/generic-hweightl.c`:
  - `arch_generic_hweightl` (lines 21-61): constant-time 64-bit SWAR popcount (`0x5555...`, `0x3333...`, `0x0f0f...`, `imul 0x0101...`, logical `shr $56`). Checked all masks, shifts, and boundary values (`0`, `1`, `1|(1UL<<63)`, `-1UL`, plus 10,000 random 64-bit values).
  - `test_arch_generic_hweightl` (lines 64-74): `#ifdef CONFIG_SELF_TESTS` (disabled in Qubes `xen/.config`).
- Checked `xen/arch/x86/lib/memcpy.S` (lines 3-20):
  - Full 64-bit `size_t n` (`%rdx` -> `%rcx`). Non-ERMS path: `and $7, %edx` (zero-extends `%rdx` to `0..7`), `shr $3, %rcx` (unsigned 64-bit), `rep movsq` leaves `%rcx == 0`, `or %edx, %ecx` zero-extends `%rcx` to `n & 7`, `jz 1f`, `rep movsb`. ERMS (`X86_FEATURE_XEN_REP_MOVSB`) path: `rep movsb` on full 64-bit `%rcx`. Checked `n = 0`, `1..7`, `8`, and `n >= 4 GiB`. Caller enforces object bounds.
- Checked `xen/arch/x86/lib/memset.S` (lines 3-30):
  - Full 64-bit `size_t n` (`%rdx` -> `%rcx`) and `int c` (`%esi`). Non-ERMS path: `movzbl %sil, %esi` converts `c` to `uint8_t` (handling negative `c` such as `-1` and `c > 255`) and zero-extends `%rsi` before multiplying by `0x0101010101010101`, then `rep stosq` and tail `rep stosb` via `or %edx, %ecx`. ERMS path: `mov %esi, %eax`, `rep stosb` uses `%al`. Checked `n = 0` and `n >= 4 GiB`. Caller enforces object bounds.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all five files (`clear-page.S`, `copy-page.S`, `generic-hweightl.c`, `memcpy.S`, `memset.S`): none index arrays or tables by guest-controlled values. All operations are fixed-length page loops, branchless register arithmetic (`arch_generic_hweightl`), or linear `rep movs*`/`rep stos*` over caller-provided buffers.
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles (`copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`)
- Checked all five files: none access guest virtual addresses or `guest_handle`s (those live in `copy-guest.S` / `copy-unsafe.S`, outside this chunk).
- Checked `copy_page_cold` (`copy-page.S:16-47`) and `memcpy` (`memcpy.S:3-20`): every byte of `src` is read once; no double-read of mapped guest pages.
- Checked `clear_page_cold`, `clear_page_hot`, `memset`: write-only operations on Xen-mapped VAs.
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked all five files: all routines are stateless leaf functions that acquire no locks and retain no pointers across calls.
- Checked boot-time self-modification/patching lifetimes:
  - `clear_page_clzero_post_count` / `clear_page_clzero_post_neg_size` (`clear-page.S:28,33`) live in `.altinstr_replacement` (`xen/arch/x86/xen.lds.S:199`, inside `.init`), patched only by `__init early_cpu_init()` (`setup.c:1246`, `microcode/core.c:907` inside early boot microcode load) on BSP before `alternative_instructions()` (`setup.c:2104`) and before `.init` is freed.
  - `memcpy` (`memcpy.S:6-13`) is invoked by `text_poke()` (`xen/arch/x86/alternative.c:206`) to patch its own `ALTERNATIVE` at offsets `[6, 13)` while executing instructions at offsets `[13, 27)` single-threaded pre-SMP during boot, followed by serializing `mov %0, %%cr2`.
- Leads produced: none.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grants)
- Checked all five files: none manipulate page, domain, or grant reference counts. Verified representative guest-reachable callers (`xen/common/memory.c:2037-2053`, `xen/common/page_alloc.c:796-809`, `xen/arch/x86/hvm/viridian/viridian.c:1047-1078`, `xen/arch/x86/hvm/ioreq.c:174-203`, `xen/arch/x86/mm.c:3915-3933`, `xen/common/grant_table.c:2385-2404`) acquire/validate page references and map pages before calling into this chunk.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all five files: no error return paths or exception-table fixups exist in these leaf routines.
- Checked store ordering: `clear_page_cold` (`clear-page.S:20,37`) and `copy_page_cold` (`copy-page.S:45`) execute `sfence` before `RET` so weakly-ordered `movnti` and `clzero` stores are ordered before callers expose or reuse the page.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all five files: `clear_page_cold`, `clear_page_hot`, `copy_page_cold`, `copy_page_hot` operate on exactly one 4 KiB page (`PAGE_SIZE`); `arch_generic_hweightl` is straight-line (~20 instructions); `memcpy` and `memset` lengths are bounded by callers and `rep movs*`/`rep stos*` are hardware-interruptible between iterations. No continuation state is held here.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `clear-page.S`, `copy-page.S`, `memcpy.S`, `memset.S`: none contain assertions, `BUG`, `domain_crash`, or `panic`.
- Checked `generic-hweightl.c:64-74`: `test_arch_generic_hweightl` invokes `RUNTIME_CHECK()` (which calls `panic()` on mismatch in `xen/include/xen/self-tests.h:42`), guarded by `#ifdef CONFIG_SELF_TESTS` (disabled in Qubes `xen/.config` where `CONFIG_DEBUG` is unset) and marked `__init __constructor` (boot-only even when enabled).
- Leads produced: none.

## i. Uninitialized data copied to a guest (padding, partial structures)
- Checked `clear_page_cold` (SSE2: `128 * 32 = 4096`; CLZERO: `(PAGE_SIZE / size) * size = 4096`) and `clear_page_hot` (`512 * 8 = 4096`; `4096 * 1 = 4096`): zero all 4096 bytes with no gaps.
- Checked `copy_page_cold` (`copy-page.S:16-47`): copies all 4096 bytes of `src` to `dst`, including safe behavior when `dst == src` (each iteration writes block `k-1` and reads block `k`).
- Checked `memcpy.S` and `memset.S`: both copy/fill all `n` bytes including tail `n & 7` when `n` is not 8-byte aligned. None copy stack structs or padding.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs; ABI, DF, IBT, and SHSTK invariants
- Checked 32-bit compat: hypervisor x86 library is 64-bit only (`CONFIG_PV32` is unset in Qubes `xen/.config`).
- Checked Direction Flag (`EFLAGS.DF = 0`) invariant required by `rep stos*`/`rep movs*` in `clear_page_hot`, `copy_page_hot`, `memcpy`, `memset`: `SAVE_ALL` (`xen/arch/x86/include/asm/asm_defns.h:224`) runs `cld`, VMEXIT resets host RFLAGS (`0x2`), SYSCALL masks DF via `MSR_SYSCALL_MASK`, and the only two `std` sites in `xen/arch/x86/` (`string.c:22`, `traps.c:410`) immediately execute `cld` (with `_ASM_EXTABLE` to `cld` at `traps.c:413`).
- Checked register preservation and calling conventions:
  - `clear_page_cold`, `clear_page_hot`, `copy_page_cold`, `copy_page_hot`, `memcpy`, `memset` only clobber x86-64 SysV caller-saved registers; `memcpy` returns `dest` (`%rax`), `memset` returns `s` (`%rax`).
  - `arch_generic_hweightl` (`generic-hweightl.c:21-61`) is called via `alternative_io("call arch_generic_hweightl", ...)` (`asm/bitops.h:504-508`) with input `"D" (x)` and output `"=&a" (r) ASM_CALL_CONSTRAINT`; it saves/restores `%rdi` and `%rdx` on the stack (`-mno-red-zone`), modifies only `%rax` and flags (`cc` implicitly clobbered), and preserves all other registers.
- Checked `memmove()` forward-copy dependency (`xen/arch/x86/string.c:17-19`): `memcpy.S` operates strictly forward on both `rep movsq`+`rep movsb` and ERMS `rep movsb`, which preserves architectural semantics for overlapping `dest < src` including `src - dest < 8`.
- Checked `CONFIG_XEN_IBT=y` and CET Shadow Stack: grepped all references across `r44/xen/` and confirmed none of the symbols in this chunk are ever invoked via indirect function pointer (omitting `ENDBR64` is intentional); all stack pushes/pops are balanced (`0` net delta) so CET-SS `ret` inside `__x86_return_thunk` stays aligned.
- Leads produced: none.

## k. XSM checks
- Checked all five files: low-level architecture memory/bitops primitives; authorization and XSM checks are performed by callers (hypercall and emulation entry points) before invoking page or memory copy/clear routines.
- Leads produced: none.

## l. Chunk XSA history (`XSA-469` / CVE-2024-28956 — Indirect Target Selection)
- Checked `xsa-history.tsv` and upstream commit `afcb4a06c740` ("x86/thunk: Build Xen with Return Thunks", XSA-469) along with the other XSA-469 commits (`d293cc9da9`, `c0db07031a`, `2eb1132f79`, `f6042f38e6`, `ef30ffe0a0`).
- Verified `CONFIG_RETURN_THUNK=y` is active in the Qubes `r44` build (defaults to `CONFIG_INDIRECT_THUNK=y` in `xen/common/Kconfig:234-237`; confirmed by `arch/x86/indirect-thunk.o` in `meta/r44/build/objects.tsv:135` and exact compiled symbol sizes in `meta/r44/build/asm-functions.tsv:189-195`: `clear_page_cold`=43B, `clear_page_hot`=15B, `copy_page_cold`=103B, `copy_page_hot`=13B, `memcpy`=27B, `memset`=48B).
- Verified every return site in all five files uses `RET` (`jmp __x86_return_thunk` in `asm/asm-defns.h:53`) or `#ifdef CONFIG_RETURN_THUNK jmp __x86_return_thunk`:
  - `clear-page.S`: lines 21 (`clear_page_sse2`), 38 (`clear_page_clzero`), 59 (`clear_page_hot`).
  - `copy-page.S`: lines 46 (`copy_page_cold`), 61 (`copy_page_hot`).
  - `generic-hweightl.c`: lines 54-58 (`arch_generic_hweightl`).
  - `memcpy.S`: lines 13 (`XEN_REP_MOVSB` alternative), 19 (default path).
  - `memset.S`: lines 16 (`memset` macro), 24 (`memset_erms` alternative).
- Verified `_apply_alternatives()` (`xen/arch/x86/alternative.c:351-360`) relocates every `jmp __x86_return_thunk` placed inside `.altinstr_replacement`:
  - `clear_page_clzero`: `repl_len=28 > 5`, first byte `0x48` (not `0xe8`/`0xe9`), `buf[23]=0xe9`, target `__x86_return_thunk`, fits within `orig_len=43`.
  - `memcpy` (`XEN_REP_MOVSB`): `repl_len=7 > 5`, first byte `0xf3`, `buf[2]=0xe9`, target `__x86_return_thunk`, exact match `orig_len=7`.
  - `memset_erms`: `repl_len=15 > 5`, first byte `0x89`, `buf[10]=0xe9`, target `__x86_return_thunk`, fits within `orig_len=45`.
- Verified zero raw `ret` instructions (under `CONFIG_RETURN_THUNK=y`) and zero indirect calls or jumps remain anywhere in the five files.
- Leads produced: none.
