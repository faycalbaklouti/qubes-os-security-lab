# Bug-Class Checklist — Chunk X44-0032 (`xen/arch/x86/hvm/emulate.c:1474-2946`)

## Scope Reachability Check

`scope.tsv` describes `xen/arch/x86/hvm/emulate.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). That is accurate for the core emulation callbacks (`hvm_emulate_ops`, `_hvm_emulate_one`, `hvm_emulate_one`, `hvm_emulate_init_once`), with three refinements within lines 1474-2946:

- The 12 `CONFIG_VM_EVENT` functions (`hvm_emulate_one_vm_event`, the 10 `hvmemul_*_discard` callbacks, and `hvmemul_rep_outs_set_context`) are built (`CONFIG_VM_EVENT=y` selected by `CONFIG_MEM_ACCESS=y`), but require an active monitor ring enabled via `XEN_DOMCTL_vm_event_op` (`XSM_PRIV` in `xen/include/xsm/dummy.h:151-175`), which Qubes OS does not enable for guests, stub domains, or driver domains.
- `hvmemul_cache_op` (2441-2511) exits early unless `cache_flush_permitted(current->domain)` is true (`xen/arch/x86/include/asm/iocap.h:22-23`), so its flush paths are reachable only by driver domains with passed-through PCI/IOMEM/IOPORT resources (`sys-net`, `sys-usb`) or dom0, not ordinary HVM/PVH AppVMs.
- `hvmemul_vmfunc` (2678-2694) reaches `vmx_vcpu_emulate_vmfunc` only when `altp2m_active(d)` is enabled and `!cpu_has_vmx_vmfunc`; altp2m is off by default under Qubes.

---

## Bug-Class Pass (a-l)

### a. Sizes, counts, and indices from a guest
- Checked `bytes`, `bytes_per_rep`, `*reps`, `seg`/`idx`, `reg`, and `insn_buf_bytes` across every function in lines 1474-2946:
  - `hvmemul_write` (1494-1516), `hvmemul_rmw` (1538-1565), `hvmemul_blk` (1592-1609), `hvmemul_cmpxchg` (1739-1805): `bytes` is validated against `sizeof(data)` (1564) or restricted to `{1,2,4,8,16}` (1762-1805); `hvmemul_map_linear_addr` checks `nr_frames <= ARRAY_SIZE(hvmemul_ctxt->mfn)` (700).
  - `hvmemul_rep_ins` (1841-1860), `hvmemul_rep_outs` (1923-1942), `hvmemul_rep_movs` (1965-2060), `hvmemul_rep_stos` (2130-2206): `*reps` is clipped to `<= 4096` in `hvmemul_virtual_to_linear` (962, 980) and `hvmemul_linear_to_phys` (870), capping `bytes = *reps * bytes_per_rep` at `32768` bytes (`4096 * 8`) for `xvmalloc_array`. Overlap arithmetic in `hvmemul_rep_movs` (2038-2054) was checked for both `df == 0` and `df == 1` and cannot overflow `paddr_t`.
  - `hvmemul_rep_stos` (2114-2239) when invoked by `x86emul_0f01` for `CLZERO` (`xen/arch/x86/x86_emulate/0f01.c:236`): `CLZERO` does not run `truncate_ea_and_reps()` and does not depend on `EFLAGS.DF`, but `hvmemul_rep_stos` (2129) and its helpers `hvmemul_virtual_to_linear` (987-998) and `hvmemul_linear_to_phys` (880) unconditionally honor guest `EFLAGS.DF`, causing `offset - (reps - 1) * bytes_per_rep` underflow when `RAX == 0` and `DF == 1`, tripping `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` (993) and reversing `gpa` subtraction (2204) / MMIO `df` (2236).
  - `hvmemul_write_segment` (2265-2272): unsigned `idx = seg` checked against `ARRAY_SIZE(hvmemul_ctxt->seg_reg)` (10).
  - `_hvm_emulate_one` (2782-2784): `BUILD_BUG_ON(sizeof(hvio->mmio_insn) < sizeof(hvmemul_ctxt->insn_buf))`; `insn_buf_bytes` bounded to `<= 16` in `hvmemul_insn_fetch` (1456-1464) and `hvm_emulate_init_per_insn` (2970-2995).
- Leads produced: **X44-0032-01**.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every `[...]` array access in lines 1474-2946 against Xen's `nospec` usage in `xen/arch/x86/hvm/`:
  - Constant indices: `seg_reg[x86_seg_ss]` (1491, 1545, 1602, 1746, 1847, 1929, 1977, 2147, 2472), `guest_cr[2]` (2351), `fpu_ctxt->x[FPU_WORD_SIZE_OFFSET]` (2581, 2593, 2601).
  - `hvmemul_write_segment` (2270): `hvmemul_ctxt->seg_reg[idx] = *reg` where `idx` comes from `x86_emulate` (`seg <= 5` for user segments via `is_x86_user_segment` or hardcoded system segments `x86_seg_cs/ss/gs/gdtr/idtr/ldtr/tr`), bounded to `< 10` at 2267 and writing (not reading a secret to guest).
  - `hvmemul_read_cr` (2311-2326): `val = curr->arch.hvm.guest_cr[reg];` at line 2317 uses guest-controlled `reg` (`modrm_reg` from `MOV CRn, r/m`, values `0..15` or up to `23` with `LOCK` + `CR8_LEGACY` in `decode.c:782-787`) directly as an array index into `guest_cr[5]` without `array_access_nospec()` / `array_index_nospec()`, whereas `hvm_mov_from_cr()` in `xen/arch/x86/hvm/hvm.c:2237` explicitly uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)` (added by commit `f178a00c3017`).
- Leads produced: **X44-0032-02**.

### c. Guest memory read twice (double fetch), unchecked guest handles, use-after-check
- Checked all guest memory access paths: `hvmemul_write` (1499-1518), `hvmemul_rmw` (1548-1571), `hvmemul_blk` (1605-1612), `hvmemul_cmpxchg` (1749-1807), `hvmemul_rep_ins` (1855-1860), `hvmemul_rep_outs` (1937-1942), `hvmemul_rep_movs` (1980-2088), `hvmemul_rep_stos` (2136-2237), `hvmemul_cache_op` (2475-2494).
- None of the functions use raw `copy_from_guest` / `__copy_from_guest` handles; all guest accesses go through `hvmemul_map_linear_addr`, `linear_read`/`linear_write`, `hvm_copy_{from,to}_guest_phys`, or `hvmemul_do_{pio,mmio}_{addr,buffer}`.
- `hvmemul_rep_ins`/`rep_outs`/`rep_movs`/`rep_stos` call unlocked `get_gfn_query_unlocked` for fast-path p2m type dispatch, but every subsequent actual memory access re-verifies and pins pages via `hvmemul_acquire_page` -> `check_get_page_from_gfn` or `hvm_copy_{from,to}_guest_phys` -> `hvm_translate_get_page` -> `get_page_from_gfn`, preventing TOCTOU host memory corruption.
- `hvmemul_rep_movs` disables the emulation cache around `hvm_copy_from_guest_phys` (2075-2083) and copies into a private `xvmalloc_array` buffer before `hvm_copy_to_guest_phys`.
- `_hvm_emulate_one` (2746-2752, 2783-2784) preserves instruction bytes in `hvio->mmio_insn` and keeps the emulation read cache active across IOREQ replay to prevent guest double-fetch races on re-execution.
- Leads produced: none.

### d. Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked all shared state and lock interactions in lines 1474-2946:
  - All emulation functions execute synchronously on `current` (`curr = current`), operating on `current`'s per-vCPU `hvm_io`, `io`, `arch.hvm`, `xsave_area`, and stack-allocated `hvm_emulate_ctxt`.
  - No explicit spinlocks or RCU read locks are acquired directly in this chunk; underlying P2M lookups (`hvmemul_map_linear_addr`, `hvm_copy_*`, `hvmemul_acquire_page`) use `p2m_read_lock` / `get_page_from_gfn` internally.
  - `get_gfn_query_unlocked` calls (1855, 1937, 2016-2017, 2157) read only a `p2m_type_t` hint; actual accesses re-acquire pages with references.
  - Checked `hvmemul_rep_movs` / `hvmemul_rep_stos` temporary buffer lifetimes (`xvmalloc_array` / `xvfree`): no UAF or double-free.
  - Checked XSA-491 (`g2m_ioport` list locking): `g2m_ioport` is no longer cached in `hvio` or touched in this chunk.
- Leads produced: none.

### e. Reference counts and resource leaks/underflows on error paths
- Checked every `hvmemul_map_linear_addr` / `hvmemul_unmap_linear_addr` pair and heap allocation across lines 1474-2946:
  - `hvmemul_write` (1501, 1518): unmapped on the sole non-error/non-NULL path.
  - `hvmemul_rmw` (1550, 1558): unmapped immediately after `x86_emul_rmw` regardless of `rc`.
  - `hvmemul_blk` (1605, 1612): unmapped immediately after `x86_emul_blk` regardless of `rc`.
  - `hvmemul_cmpxchg` (1751, 1807): unmapped after switch regardless of `rc` (including `UNHANDLEABLE` and `CMPXCHG_FAILED`).
  - `hvmemul_cache_op` (2475, 2490, 2494): unmapped on both `cpu_has_clflush` and fallback paths; `IS_ERR_OR_NULL` returns/breaks without unmapping (and `hvmemul_map_linear_addr` already releases partial refs on error).
  - `hvmemul_rep_movs` (2057, 2067, 2089): `buf` freed on both `set_context` error return and normal completion.
  - `hvmemul_rep_stos` (2169, 2198, 2208-2209): `buf` freed on invalid `bytes_per_rep` error and after `hvm_copy_to_guest_phys` when `buf != p_data`.
  - `hvmemul_get_fpu` / `hvmemul_put_fpu`: `VCPU_MAP_XSAVE_AREA` / `VCPU_UNMAP_XSAVE_AREA` paired (except unreachable `default:` at 2604-2606 in `hvmemul_put_fpu`, where `VCPU_UNMAP_XSAVE_AREA` is currently a no-op and `hvm_guest_x86_mode` returns only the 5 handled modes).
- Leads produced: none.

### f. Error paths that leave state half-updated
- Checked every non-`X86EMUL_OKAY` return path in lines 1474-2946:
  - `hvmemul_cache_op` (2465-2470): when `hvmemul_virtual_to_linear()` fails with `X86EMUL_EXCEPTION`, it has already called `x86_emul_hw_exception()` (`emulate.c:1027`), setting `ctxt->event_pending = true` and populating `ctxt->event`. Line 2469 executes `if ( rc != X86EMUL_OKAY ) break;` and returns `X86EMUL_OKAY` at line 2510, leaving `ctxt->event_pending == true` while reporting instruction success (contrast line 2476-2477 which returns `X86EMUL_EXCEPTION` on `#PF`, and `hvmemul_tlb_op` line 2647 which calls `x86_emul_reset_event(ctxt)`). On debug builds this trips `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` (`x86_emulate.c:8692`); on release builds it silently drops `#GP/#SS` and leaves `ctxt->event_pending` stale in `vmx_realmode`'s multi-instruction loop.
  - `hvmemul_write_cr` (2350-2353): `case 2` updates `curr->arch.hvm.guest_cr[2]` without calling `hvm_update_guest_cr(curr, 2)` (guest-only SVM defect already fixed upstream in commit `e4d90abb26`, no host impact).
  - `hvmemul_get_fpu` (2530-2540): checks `(fpu_ctxt->fcw & 0x3f) != 0x3f` without checking `xstate_bv & X86_XCR0_X87`, which with `XSAVEOPT`/`XSAVES` init optimization after guest `FNINIT` can reload the same vCPU's prior `FCW` (guest-only FPU state quirk, no host impact).
  - `_hvm_emulate_one` (2763-2790): clears `mmio_cache_count`, `mmio_insn_bytes`, `mmio_access`, and disables cache whenever completion is `VIO_no_completion` or `VIO_pio_completion`.
- Leads produced: **X44-0032-03**.

### g. Hypercall continuations and preemption
- No hypercall handlers or continuations reside in lines 1474-2946.
- Checked loop bounds and preemption:
  - `hvmemul_rep_outs_set_context` (1882-1897) checks `hypercall_preempt_check()` on each iteration after the first (1887) and is unreachable under Qubes defaults.
  - `hvmemul_rep_ins`/`rep_outs`/`rep_movs`/`rep_stos` bound `*reps <= 4096` (`hvmemul_virtual_to_linear:980`, `hvmemul_linear_to_phys:870`), limiting single-call work to at most 32 KiB.
  - `hvmemul_rep_stos` allocation retry loop (2166-2173) halves `*reps` per iteration (`<= 12` iterations).
- Leads produced: none.

### h. Checks that exist only as `ASSERT()`, and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Audited every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, and `domain_crash` in lines 1474-2946 and direct callees:
  - `hvmemul_cmpxchg` (1802 `ASSERT_UNREACHABLE`): unreachable because `x86_emulate` passes `bytes` in `{1,2,4,8,16}` and falls back to `X86EMUL_UNHANDLEABLE`.
  - `hvmemul_rep_outs_set_context` (1874 `ASSERT(bytes_per_rep <= 4)`): `OUTS` has `bytes_per_rep` in `{1,2,4}`, and function is unreachable under Qubes defaults.
  - `hvmemul_rep_movs` (2098) and `hvmemul_rep_stos` (2197, 2218): `hvm_copy_*_phys` cannot return `HVMTRANS_need_retry` (linear-only in `__hvm_copy:3371`), and `STOS`/`CLZERO` pass `bytes_per_rep` in `{1,2,4,8}`.
  - `hvmemul_rep_stos` -> `hvmemul_virtual_to_linear` (993 `ASSERT(offset >= ((reps - 1) * bytes_per_rep))`): guest-reachable on debug builds via `CLZERO` with `EFLAGS.DF=1` and `RAX=0` on AMD hosts (compiled out on Qubes release builds, where it causes backward zeroing / address underflow instead).
  - `hvmemul_cache_op` (2463 `ASSERT(!is_x86_system_segment(seg))`): `0fae.c` only passes data/override user segment. However, line 2469-2470 reaches `x86_emulate.c:8692` `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` on debug builds when `hvmemul_virtual_to_linear` fails with `X86EMUL_EXCEPTION` (compiled out on Qubes release builds).
  - `hvmemul_get_fpu` (2539 `ASSERT(fcw == fpu_ctxt->fcw)`): only reached if both hardware `fcw` and `fpu_ctxt->fcw` have unmasked bits, which implies `XINUSE[0] == 1` and `XSAVEOPT` saved the live value (or `XMODIFIED[0] == 0` so they match).
  - `hvmemul_put_fpu` (2563, 2605): `put_fpu` never passes both `aux != NULL` and `backout != none`, and `hvm_guest_x86_mode` returns only the 5 handled modes.
  - `_hvm_emulate_one` (2748, 2752, 2788) and `hvm_emulate_one_vm_event` (2884): cache/ioreq state invariants maintained by `_hvm_emulate_one` and `hvmemul_cancel`.
- Leads produced: **X44-0032-01**, **X44-0032-03**.

### i. Data copied to a guest that wasn't fully initialised
- Checked every buffer and scalar written to guest memory or registers in lines 1474-2946:
  - `hvmemul_rmw` (1562): `unsigned long data = 0;` prefilled before `linear_read`.
  - `hvmemul_cmpxchg` (1766): `unsigned long old = 0, new = 0, cur;` prefilled before `memcpy`; `p_old` updated only for `bytes`.
  - `hvmemul_rep_outs_set_context` (1885): `uint32_t data = 0;` prefilled before partial `memcpy`.
  - `hvmemul_read_io` (2286): `*val = 0;` prefilled before `set_context_data` or `hvmemul_do_pio_buffer`.
  - `hvmemul_read_io_discard` (1686-1693): does not write `*val`, but `x86_emulate.c:1272` zero-initializes `dst.val`, and function is unreachable under Qubes defaults.
  - `hvmemul_read_cr` (2309-2330): `val` written on every non-default case before `*pval = val`.
  - `hvmemul_rep_movs` (2061-2088): `buf` completely filled by `set_context_data` (zero-pads tail) or `hvm_copy_from_guest_phys` (copied to guest only if `rc == HVMTRANS_okay`).
  - `hvmemul_rep_stos` (2178-2206): `rep stos{b,w,l,q}` fills all `bytes` of `buf` before `hvm_copy_to_guest_phys`.
  - `hvm_emulate_init_once` (2935): zeroes entire `hvmemul_ctxt`.
- Leads produced: none.

### j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- File is HVM/PVH-only (`CONFIG_HVM=y`); PV64 stub domains do not execute `hvm/emulate.c`.
- All functions act exclusively on `current` (`curr = current`), with no cross-vCPU state mutations.
- 16/32/64-bit guest modes are handled via `ctxt->addr_size`, `hvmemul_virtual_to_linear`, and `hvm_guest_x86_mode(curr)`.
- Checked VMX vs SVM behavior: `hvmemul_write_cr` `case 2` omits `hvm_update_guest_cr(curr, 2)` on AMD SVM (guest-only bug fixed upstream in `e4d90abb26`), `hvmemul_vmfunc` safely handles SVM's `NULL` hook (2684), and `CLZERO` in `hvmemul_rep_stos` is AMD-specific (`X86_FEATURE_CLZERO`).
- Leads produced: **X44-0032-01** (AMD `CLZERO` path).

### k. XSM checks
- Emulation callbacks execute on behalf of `current` against its own domain only; no cross-domain operations occur here.
- `hvmemul_cache_op` (2451) enforces `cache_flush_permitted(current->domain)` (`iocap.h:22-23`), restricting cache flush instructions to domains with assigned PCI/IOMEM/IOPORT access (driver domains such as `sys-net`/`sys-usb` and dom0).
- `vm_event` emulation paths (`hvm_emulate_one_vm_event`, `hvmemul_*_discard`, `hvmemul_rep_outs_set_context`) require an active monitor ring created by `XEN_DOMCTL_vm_event_op`, gated by `XSM_PRIV` (dom0-only under Qubes's dummy XSM policy).
- Leads produced: none.

### l. Chunk's own XSA history
Checked all five XSAs from `xsa-history.tsv` for `xen/arch/x86/hvm/emulate.c` and searched lines 1474-2946 for incomplete fixes or sibling variants:
- **XSA-190 (`3ab81e01104d`)** — *x86emul: honor guest CR0.TS and CR0.EM*: checks remain intact in `x86emul_get_fpu()` (`x86_emulate.c:393-421`), which `hvmemul_get_fpu` (2513-2546) relies on; `hvmemul_get_fpu` itself only runs save/FCW restore after `x86emul_get_fpu` calls it, and `x86emul_get_fpu` checks `CR4.OSFXSR`/`OSXSAVE` and `CR0.EM`/`TS` before any FPU execution.
- **XSA-203 (`74dcd0ce6f4f`)** — *add missing NULL check before using VMFUNC hook*: NULL check at `hvmemul_vmfunc` line 2684 is intact. Audited all other `hvm_funcs.*` / indirect calls in the chunk: `hvmemul_validate` (1821) checks `!hvmemul_ctxt->validate`, while `wbinvd_intercept` (2498), `set_interrupt_shadow` (2816), and `get_interrupt_shadow` (2938) are unconditionally populated in both `vmx_function_table` and `svm_function_table`.
- **XSA-239 (`0d4732ac29b6`)** — *prefill partially used variable on emulation paths*: checked all partial-width buffers/variables in the chunk (`data` in `hvmemul_rmw:1562`, `old`/`new` in `hvmemul_cmpxchg:1766`, `data` in `hvmemul_rep_outs_set_context:1885`, `*val` in `hvmemul_read_io:2286`); all are zero-initialized.
- **XSA-491 (`7787f8e9396d`)** — *add locking to I/O port translation list traversal*: touched `hvmemul_cancel` (outside this chunk's range); no unlocked `g2m_ioport` pointer or list traversal exists in lines 1474-2946.
- **XSA-510 (`62aff073266b`)** — *cope with internal handlers returning `X86EMUL_RETRY`*: touched `hvmemul_do_io` (line 311, outside this chunk's range). Checked every return-code `switch` in lines 1474-2946 (`hvmemul_rep_movs:2091`, `hvmemul_rep_stos:2211`, `_hvm_emulate_one:2770`, `hvm_emulate_one_vm_event:2901`, `hvmemul_cache_op:2469/2476`): no guest-reachable `BUG()` on unhandled `X86EMUL_RETRY`, though `hvmemul_cache_op:2469` mishandles `X86EMUL_EXCEPTION` from `hvmemul_virtual_to_linear` (captured in **X44-0032-03**).
- Leads produced: **X44-0032-03** (return-code mishandling class related to XSA-510).
