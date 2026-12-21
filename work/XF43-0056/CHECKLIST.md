# Checklist - X43-0056 (`xen/arch/x86/string.c:1-68`, tree `r43`)

Reachability check against `scope.tsv`: `scope.tsv` assigns `xen/arch/x86/string.c` to class `G` with the core-services note ("core services every hypercall and exit path uses..."). Tracing callers via `xenidx.py callers` and `grep` in `r43` confirms all three functions (`memcpy` with 195 `xen/` call sites plus compiler-emitted copies, `memset` with 164 `xen/` call sites plus compiler-emitted zero-fills, and `memmove` with 28 `xen/` call sites including HVM/PVH WRMSR paths into `xen/arch/x86/hvm/vmx/vmcs.c:1543,1614`, driver/stubdom PIRQ unbind in `xen/arch/x86/irq.c:1760`, and console scrolling in `xen/drivers/video/lfb.c:71` / `vga.c:184`) are reachable by untrusted HVM, PVH, PV64 stub domains, and driver domains under Qubes OS defaults. `meta/r43/build/built-files.tsv` confirms `arch/x86/string.o` is compiled and linked while `xen/lib/{memcpy,memset,memmove}.c` are not linked.

## Bug-class pass

### a. Sizes, counts, and indices from a guest
- Checked `memcpy` (`xen/arch/x86/string.c:10-23`): `n` is unsigned 64-bit `size_t`; `BYTES_PER_LONG` is `8` (`xen/arch/x86/include/asm/config.h:9,13`) and `__OS` is `"q"` (`config.h:283`). `n / BYTES_PER_LONG` is loaded into 64-bit `rcx` (`rep movsq`) and `n % BYTES_PER_LONG` (range `0..7`) is moved with 32-bit `mov %k4, %k3` into `ecx`, zero-extending to 64-bit `rcx` (`rep movsb`). No signedness, truncation, or overflow occurs across `[0, SIZE_MAX]`, and `n == 0` performs zero memory accesses. Earlyclobbers `"=&c"`, `"=&D"`, `"=&S"` prevent `%4` from aliasing `rcx`, `rdi`, or `rsi`, and input `"1" (dest)` preserves `dest` for return.
- Checked `memset` (`xen/arch/x86/string.c:25-36`): full 64-bit `size_t n` is loaded directly into `rcx` (`rep stosb`), and `c` is loaded into `eax` with `stosb` writing `al` (`(unsigned char)c`). Earlyclobbers `"=&c"`, `"=&D"` preserve `s` for return; `n == 0` performs zero memory accesses.
- Checked `memmove` (`xen/arch/x86/string.c:38-58`): `if ( unlikely(!n) ) return dest;` at line 42 guards against `n - 1` pointer underflow at line 54. For `dest < src` (line 45), parenthesized `(memcpy)(dest, src, n)` at line 47 bypasses `__builtin_memcpy` (`xen/include/xen/string.h:73`) and copies forwards with `rep movsq` + `rep movsb`, which never overwrites unread source bytes even when `1 <= src - dest < 8`. For `dest >= src` and `n > 0` (lines 49-55), `n` is loaded into 64-bit `rcx`, `src + (n - 1)` into `rsi`, and `dest + (n - 1)` into `rdi` for backward `rep movsb`. Callers remain responsible for validating buffer bounds per the C library contract.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `xen/arch/x86/string.c:1-68`: none of `memcpy`, `memset`, or `memmove` perform indexed table lookups or conditional array indexing on guest-controlled indices.
- Leads: none.

### c. Double fetches and guest-handle copy helpers
- Checked `xen/arch/x86/string.c:1-68` and cross-checked `xen/arch/x86/usercopy.c`, `xen/arch/x86/include/asm/uaccess.h`, and `stac()` call sites across `xen/arch/x86/`: none of the three functions read `__user` pointers, dereference guest handles, use `copy_from_guest`/`copy_to_guest`, or run inside `stac()`/`clac()`. (`usercopy.c:138` calls `memset(to, 0, n)` only on the hypervisor destination buffer `to`.)
- Leads: none.

### d. Locking, RCU, and teardown races
- Checked `xen/arch/x86/string.c:1-68`: all three functions are stateless leaf routines with no global/static mutable state, no locks, no RCU critical sections, and no shared pointers retained across calls. Checked Direction Flag (`DF`) concurrency/reentrancy around `memmove` lines 50-52 (`std; rep movsb; cld`): every Xen trap, interrupt, NMI, MCE, `#DB`, `#DF`, syscall, and VM-exit entry path (`xen/arch/x86/x86_64/entry.S`, `hvm/vmx/entry.S`, `hvm/svm/entry.S`, `x86_64/compat/entry.S`) invokes `SAVE_ALL` (`xen/arch/x86/include/asm/asm_defns.h:226`), which executes `cld` before any string instruction or C handler; `IRETQ` restores `DF=1` to finish the interrupted `rep movsb` and execute `cld`. Checked all other `std`/`cld` sites in `r43/xen/arch/x86/`: only `xen/arch/x86/traps.c:154-156`, which pairs `std` with `_ASM_EXTABLE(1b, 2b)` jumping to `2: cld;`.
- Leads: none.

### e. Reference counts
- Checked `xen/arch/x86/string.c:1-68`: no domain, page, vCPU, or grant reference counts are acquired or released.
- Leads: none.

### f. Error paths leaving half-updated state
- Checked `xen/arch/x86/string.c:1-68`: none of the three functions have error return paths or exception-table fixups (only the early return on `!n` at line 42 before any memory access).
- Leads: none.

### g. Hypercall continuations and preemption
- Checked `xen/arch/x86/string.c:1-68`: no hypercall continuations or internal loops with guest-controlled iteration bounds outside the caller-provided `size_t n`. Checked guest-reachable `memmove` callers (`vmx_add_msr` / `vmx_del_msr` in `xen/arch/x86/hvm/vmx/vmcs.c:1543,1614` bounded by `PAGE_SIZE`; `__pirq_guest_unbind` in `xen/arch/x86/irq.c:1760` bounded by `action->nr_guests`; console scroll in `lfb.c`/`vga.c` taking the forward `(memcpy)` branch).
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked `xen/arch/x86/string.c:1-68`: contains no `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` statements.
- Leads: none.

### i. Uninitialised data copied to guests
- Checked `xen/arch/x86/string.c:1-68`: none of the functions allocate or copy structures directly to guests; `memcpy` and `memmove` copy exact caller-specified byte counts (`8 * (n / 8) + (n % 8) == n`, or `n` bytes), and `memset` overwrites all `n` bytes with `(unsigned char)c`.
- Leads: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state
- Checked `xen/arch/x86/string.c:1-68`, `xen/arch/x86/include/asm/config.h`, `xen/arch/x86/arch.mk`, and `xen/.config`: `CONFIG_PV32` is disabled under Qubes defaults and the hypervisor runs strictly in 64-bit long mode (`__OS = "q"`, `BYTES_PER_LONG = 8`, `sizeof(long) == sizeof(size_t) == sizeof(void *) == 8`). No PV/HVM/PVH branching or cross-vCPU state access exists in this file. Checked `CONFIG_XEN_IBT=y`: grepped `r43/xen/` and confirmed no function pointers to `memcpy`, `memset`, or `memmove` are taken for indirect calls.
- Leads: none.

### k. XSM checks
- Checked `xen/arch/x86/string.c:1-68`: low-level memory primitives with no privileged operations or XSM hooks.
- Leads: none.

### l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv:343`: no XSAs have touched `xen/arch/x86/string.c` (`-`). Also reviewed upstream git history of `xen/arch/x86/string.c` in `/srv/qubes-lab/repos/xen` for historical non-XSA bug fixes: earlyclobber constraints (`503ddff720`), `n == 0` guard in `memmove` (`4a1d823f70`), and parenthesized `(memcpy)` forwarding in `memmove` (`7b93d92a35`) are all present intact in `r43`.
- Leads: none.
