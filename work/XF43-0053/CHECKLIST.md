# Bug-Class Checklist — Chunk X43-0053 (r43)

Files covered:
- `xen/arch/x86/clear_page.S:1-22` (`clear_page_sse2`, lines 9-21)
- `xen/arch/x86/copy_page.S:1-47` (`copy_page_sse2`, lines 17-46)

## a. Sizes, counts and indices from a guest
- Checked `xen/arch/x86/clear_page.S:9-18`: loop counter `%ecx` is loaded from the compile-time constant `$PAGE_SIZE/32` (`4096/32 = 128`, `PAGE_SIZE` defined as `1 << 12` in `xen/include/xen/page-size.h:11`). Each iteration writes 32 bytes (`movnti %rax` at offsets `0`, `8`, `16`, `24` from `%rdi`), adds `32` to `%rdi`, decrements `%ecx` by `1`, and loops via `jnz 0b`. Total coverage is exact `[%rdi, %rdi + 4096)` with no guest-controlled size, count, or index.
- Checked `xen/arch/x86/copy_page.S:10,17-44`: `WORD_SIZE` is `8`, `4*WORD_SIZE` is `32`, and `%ecx` starts at `$PAGE_SIZE/(4*WORD_SIZE)-3` (`128 - 3 = 125`). Prologue (`lines 19-23`) prefetches `src+64` and loads bytes `[0, 32)`. Loop (`lines 25-38`) runs 127 iterations (`%ecx` decrements from `125` down to `-2`): for iterations 0..124 (`dec %ecx` result `124..0`), `jg 0b` takes 124 back-edges to `0:` (`prefetchnta 96(src)` reaches max offset `3968 + 96 = 4064`, staying inside the 4096-byte page); when `dec %ecx` produces `0` (`ZF=1, PF=1`), `jg` falls through and `jpe 1b` skips `prefetchnta` for iteration 125 (`0 -> -1`, low byte `0xff`, even parity `PF=1`) and iteration 126 (`-1 -> -2`, low byte `0xfe`, odd parity `PF=0`), then falls through to the epilogue (`lines 40-43`) which stores the final 32 bytes to `dst+4064..4095`. No instruction between `dec %ecx` (`line 29`) and `jg`/`jpe` (`lines 37-38`) alters EFLAGS (`movnti`, `mov`, and `lea` preserve flags). Total bytes read and written are exact `[src, src+4096)` and `[dst, dst+4096)` with no guest-controlled length or offset.
- Leads: none

## b. Guest-controlled array indices without speculation barriers
- Checked `xen/arch/x86/clear_page.S:8-22` and `xen/arch/x86/copy_page.S:16-47`: neither function performs array indexing on guest-controlled indices or branches on guest-controlled values. All branches (`jnz 0b` at `clear_page.S:18`; `jg 0b` and `jpe 1b` at `copy_page.S:37-38`) depend exclusively on the fixed compile-time loop counter `%ecx`. In `copy_page.S`, even on a mispredicted final `jpe 1b` back-edge, speculative loads into `%r8-%r11` are never used as addresses, indices, or branch targets.
- Checked `RET` macro expansion (`xen/arch/x86/include/asm/asm-defns.h:61-65`, `xen/common/Kconfig:133-136`, `xen/arch/x86/indirect-thunk.S:70-87`): both `clear_page.S:21` and `copy_page.S:46` use `RET`, which compiles to `jmp __x86_return_thunk` in the Qubes `r43` build (verified via compiled symbol sizes in `meta/r43/build/asm-functions.tsv`: 43 bytes for `clear_page_sse2` = 38B body + 5B jump; 103 bytes for `copy_page_sse2` = 98B body + 5B jump). Neither function is called indirectly (`xen/arch/x86/include/asm/page.h:235-239`), so `ENDBR64` is not required under `CONFIG_XEN_IBT=y`.
- Leads: none

## c. Guest memory double fetch and guest handle copies
- Checked `xen/arch/x86/clear_page.S:1-22` and `xen/arch/x86/copy_page.S:1-47`: neither file reads or writes guest virtual addresses via `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest handles, and neither toggles SMAP (`stac`/`clac`). Both operate strictly on Xen kernel virtual addresses mapped by trusted callers (`map_domain_page()`, `__map_domain_page_global()`, `alloc_xenheap_page()`, or `vmalloc_type()`).
- Checked `xen/arch/x86/copy_page.S:19-44` for self-copy / aliasing (`dst == src`): because the prologue loads `[0, 32)` before the loop and each iteration `k` writes `[32*k, 32*k+32)` while reading `[32*(k+1), 32*(k+1)+32)`, reads always stay 32 bytes ahead of writes and each source qword is read once without corruption when `dst == src`.
- Leads: none

## d. Locking, RCU, races, and teardown
- Checked `xen/arch/x86/clear_page.S:1-22` and `xen/arch/x86/copy_page.S:1-47`: neither function acquires, releases, or depends on internal locks or RCU critical sections; both are stateless leaf assembly helpers using zero stack space.
- Checked memory ordering of non-temporal stores (`movnti`) in `clear_page.S:12-20` and `copy_page.S:27-45`: both execute `sfence` immediately before `RET`, ordering all 4096 bytes of non-temporal writes to be globally visible before any subsequent store by the caller (lock release, PTE/EPT/NPT publication, page-list insertion, or reference drop).
- Checked callers (`xen/arch/x86/mm.c:3864-3936`, `xen/common/memory.c:1880-1896`, `xen/common/grant_table.c:680,1824,1940,1950,2395,3338`, `xen/arch/x86/hvm/viridian/viridian.c:1047-1078`, `xen/arch/x86/hvm/ioreq.c:171-199`, `xen/drivers/passthrough/vtd/iommu.c:262`, `xen/drivers/passthrough/x86/iommu.c:661`): callers hold page references/types or page/grant locks across the `clear_page()`/`copy_page()` call and IOMMU callers invoke `iommu_sync_cache()` afterwards.
- Leads: none

## e. Reference counts
- Checked `xen/arch/x86/clear_page.S:1-22` and `xen/arch/x86/copy_page.S:1-47`: neither function manipulates page, domain, or grant reference counts.
- Checked guest-reachable caller refcount lifetimes around the call sites: `MMUEXT_CLEAR_PAGE` (`xen/arch/x86/mm.c:3865-3886`) holds page ref + `PGT_writable_page` across `clear_domain_page()` and releases via `put_page_and_type()`; `MMUEXT_COPY_PAGE` (`xen/arch/x86/mm.c:3893-3934`) holds page ref on `src_page` and page ref + `PGT_writable_page` on `dst_page` across `copy_domain_page()`; `viridian_map_guest_page()` (`xen/arch/x86/hvm/viridian/viridian.c:1055-1073`) holds ref + writable type before mapping and clearing.
- Leads: none

## f. Error paths leaving state half-updated
- Checked `xen/arch/x86/clear_page.S:8-22` and `xen/arch/x86/copy_page.S:16-47`: neither function has error branches or exception-table entries (`_ASM_EXTABLE`); both unconditionally zero or copy all 4096 bytes of caller-validated Xen-mapped RAM pages and return `void`.
- Checked System V AMD64 ABI register preservation: `clear_page_sse2` clobbers only `%rcx`, `%rax`, `%rdi`, and EFLAGS; `copy_page_sse2` clobbers only `%rcx`, `%rsi`, `%rdi`, `%r8-%r11`, and EFLAGS. Neither touches callee-saved registers, `%rsp`, or XMM/FPU/MMX state (`movnti`, `prefetchnta`, and `sfence` do not access XMM registers or trigger `#NM`/`#UD` on `CR0.TS`/`CR0.EM`).
- Leads: none

## g. Hypercall continuations and preemption
- Checked `xen/arch/x86/clear_page.S:8-22` and `xen/arch/x86/copy_page.S:16-47`: each invocation processes a fixed single `PAGE_SIZE` (4096 bytes; 128 iterations of 32 bytes) with no variable-length loop and no continuation state.
- Checked multi-page hypercall callers (`do_mmuext_op` at `xen/arch/x86/mm.c:3516` and `gnttab_transfer` at `xen/common/grant_table.c:2302`): both call `hypercall_preempt_check()` per operation in their outer loops.
- Leads: none

## h. Debug-only ASSERT(), BUG(), BUG_ON(), domain_crash(), panic()
- Checked `xen/arch/x86/clear_page.S:1-22` and `xen/arch/x86/copy_page.S:1-47`: neither file contains `ASSERT`, `BUG`, `BUG_ON`, `BUILD_BUG_ON`, `domain_crash`, or `panic` paths.
- Checked `scrub_one_page()` (`xen/common/page_alloc.c:2638-2651`): under the Qubes release build (`CONFIG_DEBUG` not set, so `NDEBUG` is defined), `scrub_one_page()` calls `clear_domain_page()` -> `clear_page_sse2()`, zeroing all 4096 bytes.
- Leads: none

## i. Uninitialised data copied to a guest
- Checked `xen/arch/x86/clear_page.S:10-20`: `%rax` is zeroed via `xor %eax, %eax` before the loop and all 512 qwords (4096 bytes) of the target page are overwritten with `0`, leaving no uninitialised bytes or padding.
- Checked `xen/arch/x86/copy_page.S:20-44`: `tmp1_reg..tmp4_reg` (`%r8-%r11`) are loaded from `(src_reg)..24(src_reg)` before the first `movnti` store, and all 512 qwords of `dst` are written from the corresponding 512 qwords of `src`. Residual values left in `%r8-%r11` at `RET` are overwritten by `RESTORE_ALL` (`xen/arch/x86/include/asm/asm_defns.h:284-315`) before returning to any guest.
- Leads: none

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked `xen/arch/x86/clear_page.S:1-22` and `xen/arch/x86/copy_page.S:1-47`: both are 64-bit-only x86_64 hypervisor helpers (`CONFIG_PV32` is disabled in Qubes `xen/.config`). Neither inspects guest register width, guest mode, or other vCPU state.
- Checked domain-type reachability across PV, HVM, and PVH callers: `do_mmuext_op` (`xen/arch/x86/mm.c:3528-3542`) restricts `MMUEXT_CLEAR_PAGE` and `MMUEXT_COPY_PAGE` to PV domains (including Qubes PV64 stub domains) and returns `-EOPNOTSUPP` to HVM/PVH domains; HVM/PVH domains reach `clear_page_sse2` via `grant_table_op`, page scrubbing (`scrub_one_page`), HAP/IOMMU page-table allocation, and Viridian/ioreq paths, and reach `copy_page_sse2` via `GNTTABOP_transfer` (`grant_table.c:2395`, `opt_grant_transfer` defaults to `true` because `CONFIG_PV=y`) or nested VMX (`vvmx.c:1578`, disabled by default).
- Checked concurrent modification by another vCPU: `movnti` on `clear_page_sse2` and `copy_page_sse2` maintains x86 cache coherency across CPUs and finishes with `sfence`; concurrent writes by another guest vCPU to guest-owned pages in `MMUEXT_CLEAR_PAGE`/`MMUEXT_COPY_PAGE` can only tear that guest's own page contents and cannot fault or access outside the validated page.
- Leads: none

## k. XSM checks
- Checked `xen/arch/x86/clear_page.S:1-22` and `xen/arch/x86/copy_page.S:1-47`: low-level memory primitives perform no privilege decisions or XSM checks directly.
- Checked caller XSM gating: `do_mmuext_op()` invokes `xsm_mmuext_op(XSM_TARGET, currd, pg_owner)` (`xen/arch/x86/mm.c:3507`) before the operation loop (`MMUEXT_CLEAR_PAGE` and `MMUEXT_COPY_PAGE`), and `gnttab_transfer()` operates under grant-table entry checks (`gnttab_prepare_for_transfer()` at `xen/common/grant_table.c:2219`, `xsm_grant_transfer()`). Under Qubes defaults (`CONFIG_XSM` disabled, dummy policy), stub domains and driver domains can only target domains permitted by the caller's XSM/target checks.
- Leads: none

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: lists `-` for both `xen/arch/x86/clear_page.S` and `xen/arch/x86/copy_page.S`.
- Cross-checked upstream git history in `/srv/qubes-lab/repos/xen`: commit `afcb4a06c740` ("x86/thunk: Build Xen with Return Thunks", XSA-469 / CVE-2024-28956, `xsa469-4.19-06.patch`) touched both `xen/arch/x86/clear_page.S` and `xen/arch/x86/copy_page.S`, adding `#include <asm/asm_defns.h>` and converting `ret` to `RET`.
- Checked completeness of the XSA-469 fix in `r43`: both `xen/arch/x86/clear_page.S:5,21` and `xen/arch/x86/copy_page.S:5,46` have `#include <asm/asm_defns.h>` and `RET`; there are no remaining bare `ret` instructions or indirect branches in either file; `CONFIG_INDIRECT_THUNK=y` (`xen/.config`) enables `CONFIG_RETURN_THUNK` (`xen/common/Kconfig:133-136`) with gcc 14.3.1, and `meta/r43/build/asm-functions.tsv` confirms the compiled sizes (43B and 103B) include the 5-byte `jmp __x86_return_thunk`.
- Leads: none
