# Bug-Class Audit Checklist: X44-0072 (r44)

Scope:
- `xen/arch/x86/x86_emulate/0f01.c:1-358` (`x86emul_0f01`)
- `xen/arch/x86/x86_emulate/0fae.c:1-213` (`x86emul_0fae`)
- `xen/arch/x86/x86_emulate/0fc7.c:1-193` (`x86emul_0fc7`)
- `xen/arch/x86/x86_emulate/blk.c:1-371` (`x86_emul_blk`)

Reachability check against `scope.tsv`:
- `scope.tsv` notes HVM and PVH reachability for all four files.
- `blk.c` (`x86_emul_blk`) matches that note: its sole caller is `hvmemul_blk` (`xen/arch/x86/hvm/emulate.c:1611`), and all PV `x86_emulate_ops` tables leave `.blk = NULL`.
- `0f01.c`, `0fae.c`, and `0fc7.c` are also reachable from PV64 stub domains under Qubes defaults:
  - `0f01.c` via `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1287-1301, 1393` for `xsetbv` and `rdtscp`) and `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287, 408, 412` via `x86_insn_is_mem_write()` for `clzero`, `sgdt`, `sidt`, `smsw`, with the latter three failing on NULL `read_segment`/`read_cr`).
  - `0fae.c` via `pv_ro_page_fault()` for `fxsave` and `stmxcsr` (both immediately fail on NULL `ops->blk` / `ops->get_fpu`).
  - `0fc7.c` via `pv_ro_page_fault()` (`ptwr_emulate_ops`) for `cmpxchg8b` on read-only L1 pagetable pages (`cmpxchg16b` is rejected by `bytes > sizeof(new)` at `ro-page-fault.c:242`).

## a. Sizes, counts, and indices from a guest
- `0f01.c:226-254` (`clzero`): checked `ad_bytes` masking of `base`, `limit = ctxt->cpuid->basic.clflush_size * 8` (`uint8_t` -> 0..2040, power-of-2 and `>= sizeof(long)` gate constrains `limit` to 8..1024 so `base &= ~(limit - 1)` cannot wrap across a 16/32/64-bit boundary when advancing forward), `nr_reps = limit / sizeof(zero)`, and interaction with `ops->rep_stos()` when guest `EFLAGS.DF = 1` (`hvmemul_virtual_to_linear` subtracts `(reps - 1) * bytes_per_rep` without prior clipping). Produced **X44-0072-01**.
- `0f01.c:263-335` (`sgdt`/`sidt`/`lgdt`/`lidt`/`smsw`/`lmsw`): checked 2/4/8-byte operand widths, `truncate_ea(s->ea.mem.off + 2)` wrapping, 16-bit `sreg.base &= 0xffffff` masking, and `smsw` setting `s->desc |= Mov` at `0f01.c:309` (cached local `d` in `x86_emulate.c:1311, 8317` ignores `s->desc`, though `cr0` always has `X86_CR0_ET` set so `dst.val != dst.orig_val`).
- `0fae.c:43-76` (`fxsave`/`fxrstor`): checked `s->op_bytes` calculation (`512`, `288` in 32-bit, `160` on AMD `!CR4.OSFXSR` or 64-bit ring-0 `EFER.FFXSE`) against `bytes = sizeof(struct x86_fxsr)` (`512`) passed to `ops->blk()`.
- `0fae.c:164-202` (`rd{f,g}sbase`/`wr{f,g}sbase`): checked interaction with `decode_twobyte()` (`xen/arch/x86/x86_emulate/decode.c:826-842`), which unconditionally overwrites `s->op_bytes = 4` for `0F AE /2` and `/3` even with `F3` prefix and `REX.W`, making `s->op_bytes == 8` at `0fae.c:190` always false and leaving `dst->bytes = 4` / `dst->type = OP_REG` for `wrgsbase`. Produced **X44-0072-02**.
- `0fc7.c:34-100` (`rdrand`/`rdseed`/`rdpid`): checked `s->op_bytes` (`2`, `4`, `8`) and `dst->bytes` initialization (`decode.c:291, 1015` leaves `s->ea.bytes == 0`; `rdpid` sets `dst->bytes = 4` at `0fc7.c:73`, while `rdrand` at `0fc7.c:37` and `rdseed` at `0fc7.c:79` never set `dst->bytes`). Produced **X44-0072-03**.
- `0fc7.c:113-186` (`cmpxchg8b`/`cmpxchg16b`): checked `s->op_bytes` (`8` vs `16`), `mmvalp` layout (`ymm[0..1]` for `old`, `ymm[2..3]` for `aux`, total 32 of 64 bytes), and `16`-byte alignment check (`is_aligned`).
- `blk.c:47-68` (`blk_enqcmd`), `blk.c:72-248` (`blk_fld`/`blk_fst`), `blk.c:255-311` (`blk_fxrstor`/`blk_fxsave`): checked all `bytes` cases (`64`, `14`/`28`/`94`/`108`, `512`) and `min(s->op_bytes, offsetof(struct x86_fxsr, rsvd))` copy bound against caller sizes (`fpu.c:196, 378`, `0fae.c:74`, `x86_emulate.c:7021, 7053`).
- `blk.c:315-361` (`blk_movdir`): checked `bytes` passed from `x86_emulate.c:7064` (`movdiri` `0F 38 F9`) when `ctxt->addr_size == 16` (`s->op_bytes == 2` is not promoted to `4` by `decode.c:912, 1848`), hitting `default` at `blk.c:357-359`. Produced **X44-0072-05**.

## b. Guest-controlled array indices without nospec barriers
- Checked all four files (`0f01.c`, `0fae.c`, `0fc7.c`, `blk.c`) for array indexing using guest-controlled values: none of the four functions index arrays directly with guest-controlled values.
- `0fae.c:179` calls `decode_gpr(regs, s->modrm_rm)` (`x86_emulate.c:1119-1155`, which masks `modrm_reg` / uses a switch or power-of-2 mask with nospec comment).
- All dispatch in the chunk uses `switch` statements over bounded `uint8_t`/enum fields (`s->modrm`, `s->modrm_reg & 7`, `s->vex.pfx`, `s->op_bytes`, `s->blk`, `bytes`).
- Leads produced: none.

## c. Double fetch and guest memory access helpers
- Checked all guest memory accesses in `0f01.c` (`ops->read`/`read_ulong`/`ops->write`/`ops->rep_stos` at lines 236, 249, 277-280, 290-293, 328), `0fae.c` (`ops->blk` at line 73, `src->val` already fetched once by `x86_emulate.c:1366`), `0fc7.c` (`ops->read` at line 131 into `mmvalp` then atomic `ops->cmpxchg` at line 172), and `blk.c` (`ptr` mapped guest memory).
- `blk.c:108-139` (`blk_fld` 16-bit `FLDENV`/`FRSTOR`): dereferences `const struct x87_env16 *env = ptr` directly from live mapped guest RAM, reading `env->mode.real.fip_lo` twice (`blk.c:126, 127`) and `env->mode.real.fdp_lo` twice (`blk.c:129, 130`). A concurrent guest vCPU write can produce torn `fip`/`fcs` or `fdp`/`fds` fields in the guest's own x87 state, with no effect on Xen control flow or bounds.
- `blk.c:276-280` (`blk_fxrstor`): copies `ptr` once into `fxsr` before checking `fxsr->mxcsr & ~mxcsr_mask` (avoiding a TOCTOU on `mxcsr` before host `fxrstor`), but `fxsr` aliases `current->arch.xsave_area->fpu_sse`. Produced **X44-0072-04**.
- None of the four files call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` directly.

## d. Locking, RCU, races with vCPU/domain teardown, use after free
- Checked all four functions for lock acquisition, RCU usage, and cross-vCPU/domain pointers: all four execute synchronously on `current` inside a VM exit or trap handler, operating only on stack locals (`_regs`, `state`, `dst`, `src`, `mmvalp`, `fpstate`), `ctxt`, and `current->arch.xsave_area`.
- Checked `blk.c:14` (`FXSAVE_AREA` = `&current->arch.xsave_area->fpu_sse`): accessed only for `current` while running (where `VCPU_MAP_XSAVE_AREA(current)` is an identity macro and `current->arch.xsave_area` cannot be freed until `vcpu_destroy_fpu` after vCPU teardown).
- Checked coherence between `blk.c:257-310` (`blk_fxrstor`/`blk_fxsave`) and hardware `XSAVEOPT`/`XSAVES` save/restore on context switch (`domain.c:2112, 2136`): in-place writes to `current->arch.xsave_area->fpu_sse` without subsequent `fxrstor`/`xrstor` persist across `XSAVEOPT`/`XSAVES` context switch out. Produced **X44-0072-04**.

## e. Reference counts
- Checked all four files for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant map references: none are called directly in `0f01.c`, `0fae.c`, `0fc7.c`, or `blk.c`.
- Checked `hvmemul_blk()` (`hvm/emulate.c:1605-1612`) surrounding `x86_emul_blk()`: every `hvmemul_map_linear_addr()` page reference acquired before calling `x86_emul_blk()` is unconditionally released by `hvmemul_unmap_linear_addr()` regardless of the return code from `x86_emul_blk()`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `0f01.c:196-209` (`swapgs`): checked write failure handling (`ASSERT_UNREACHABLE()`, reset event, inject `#DF(0)`). Both `MSR_GS_BASE` and `MSR_SHADOW_GS_BASE` values come from `read_msr` (always canonical) and `write_msr` is called with `explicit = false` (no `vm_event` deferral), so failure cannot occur.
- `0f01.c:232-255` (`clzero`): checked partial `ops->rep_stos()` completion followed by `while (limit)` `ops->write()` returning `X86EMUL_RETRY` (replay re-runs `ops->rep_stos` from the original `base`, mismatching `vio->req` in `hvmemul_do_io:251-259`), and checked fallback `ops->write()` loop exhausting `hvio->mmio_cache[3]` on the 4th write after 3 writes already completed. Produced **X44-0072-01**.
- `0f01.c:277-281` (`sgdt`/`sidt`): two separate `ops->write()` calls (`limit` then `base`); if the second faults on a page boundary, the 2-byte limit was already written to guest memory (guest-only).
- `0fae.c:39-76` (`fxsave`/`fxrstor`): checked `get_fpu(X86EMUL_FPU_fpu)` before `ops->blk()`; on `ops->blk()` error, `x86_emulate.c:8372` calls `put_fpu(fpu_type, false, ...)` which does not restore `xsave_area` because `s->fpu_ctrl = true`. Combined with `blk_fxrstor` overwriting `current->arch.xsave_area->fpu_sse` before `blk.c:280`'s `#GP(0)` check, `xsave_area->fpu_sse` is left overwritten with invalid `mxcsr` and zeroed `FPU_WORD_SIZE_OFFSET`. Produced **X44-0072-04**.
- `0fae.c:187-201` (`wrgsbase`): does not clear `dst->type` (set to `OP_REG` by `decode.c:838` + `x86_emulate.c:1498`), so post-emulation writeback zeroes the upper 32 bits of the guest source register. Produced **X44-0072-02**.
- `0fc7.c:131-186` (`cmpxchg8b`/`cmpxchg16b`): on `ops->read()` or `ops->cmpxchg()` non-retry error, jumps to `done:` leaving shadow `_regs` uncommitted.

## g. Hypercall continuations and preemption
- None of the four functions are hypercall handlers or use continuations.
- Checked all loops for guest-controlled unbounded work: the only loop in the chunk is `while (limit)` in `0f01.c:247-254` (`clzero`), where `limit = ctxt->cpuid->basic.clflush_size * 8` (`clflush_size` is `uint8_t`, power-of-2 check limits `limit <= 1024`, so at most `1024 / 8 = 128` iterations of 8-byte writes).
- Leads produced: none.

## h. `ASSERT()`, `ASSERT_UNREACHABLE()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT`/`ASSERT_UNREACHABLE` in the chunk and in direct callees reachable from it:
  - `0f01.c:206` (`swapgs` `ASSERT_UNREACHABLE()`): unreachable (both MSRs are canonical and `explicit = false`).
  - `0f01.c:236` (`clzero` -> `hvmemul_rep_stos` -> `hvmemul_virtual_to_linear` at `hvm/emulate.c:993`): guest-reachable `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` when `EFLAGS.DF = 1` and `base < limit - 8`, plus guest-reachable `domain_crash(currd)` at `hvm/emulate.c:259` on MMIO page offset 0 replay. Produced **X44-0072-01**.
  - `0f01.c:265, 286, 338` (`ASSERT(s->ea.type == OP_MEM)`): enforced by `GRP7_MEM` (`modrm_mod` in 0..2).
  - `0fae.c:205` (`ASSERT_UNREACHABLE()`): unreachable from `x86_emulate.c:5172-5178` (only `none`, `66`, `F3`, and `VEX` encodings dispatch to `x86emul_0fae`).
  - `blk.c:48, 51, 345` (`blk_enqcmd` / `movdir64b`): `bytes == 64` and `is_aligned(..., 64)` enforced at `x86_emulate.c:7014, 7021, 7033, 7053`.
  - `blk.c:73, 149, 163, 242` (`blk_fld`/`blk_fst`): `data == NULL` and `bytes` in `{14, 28, 94, 108}` enforced by `fpu.c:195-198, 377-380`.
  - `blk.c:259-261, 293-295` (`blk_fxrstor`/`blk_fxsave`): `data == NULL`, `bytes == 512`, `s->op_bytes <= 512` enforced by `0fae.c:43-74`.
  - `blk.c:358` (`blk_movdir` `default: ASSERT_UNREACHABLE()`): guest-reachable with `bytes == 2` from 16-bit `MOVDIRI` (`0F 38 F9` without `0x66`). Produced **X44-0072-05**.
  - `blk.c:364` (`default: ASSERT_UNREACHABLE()`): unreachable because every `ops->blk` caller sets `s->blk` to one of the six enum values.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist directly in the four chunk files.

## i. Uninitialized data copied to a guest
- `0f01.c:277-280` (`sgdt`/`sidt`): `sreg` populated by `ops->read_segment` before writing 2-byte `limit` and 4/8-byte `base`.
- `0f01.c:316` (`smsw`): `dst->val` populated by `ops->read_cr(0)`.
- `0fae.c:97` (`stmxcsr`/`vstmxcsr`): `stmxcsr` writes 4 bytes into `dst->val`, `dst->bytes = 4`.
- `0fae.c:185` (`rd{f,g}sbase`): `sreg.base` populated by `ops->read_segment`.
- `0fc7.c:41-52, 83-94` (`rdrand`/`rdseed`): hardware writes `dst->val` (though writeback is skipped due to `dst->bytes == 0`, see **X44-0072-03**).
- `0fc7.c:131, 151-152`: `old` populated from guest memory by `ops->read` (or updated by `ops->cmpxchg`) before copying to `rAX`/`rDX`.
- `blk.c:166, 205-234` (`blk_fst`): `memset(&fpstate, 0, sizeof(fpstate))` clears stack buffer before `fnsave`/`fnstenv`; 16-bit prot writes all 7 fields of `struct x87_env16` (14 bytes, no padding); 16-bit real uses designated initializer `struct x87_env16 env = { ... }` which zeroes unnamed bitfield bits before `memcpy`.
- `blk.c:297-310` (`blk_fxsave`): `memset(fxsr, 0, s->op_bytes)` clears `s->op_bytes` bytes before `fxsave` when `s->op_bytes < 512`; when `s->op_bytes == 512`, `fxsave` writes directly to `ptr` (leaving guest's own bytes 416..511 untouched).
- `blk.c:105-146` (`blk_fld` 16-bit): stack `fpstate` has uninitialized `:16`/`:5` padding bits in `struct x87_env32`, but is only read by hardware `fldenv`/`frstor` (which ignores reserved bits) and never copied back to the guest.
- Leads produced: none.

## j. 32-bit compat translation, 16-bit mode, PV vs HVM/PVH, other vCPUs
- Checked 16-bit, 32-bit compat, and 64-bit modes across all four files:
  - `0f01.c:226-227` (`clzero`): `ad_bytes` 8/4/2 selects `rAX`/`EAX`/`AX`; `ops->rep_stos` DF=1 bug affects 16/32/64-bit modes (**X44-0072-01**). Checked PV `ptwr_emulated_write` path for `clzero`: `ptwr_emulated_update()` (`ro-page-fault.c:86`) rejects writes outside the `%cr2` page or unaligned, cleanly returning `X86EMUL_UNHANDLEABLE`.
  - `0f01.c:270-276, 293-299` (`sgdt`/`sidt`/`lgdt`/`lidt`): 16-bit/32-bit/64-bit `op_bytes` and 24-bit base masking checked.
  - `0fae.c:43-65` (`fxsave`/`fxrstor`): 32-bit mode sets `s->op_bytes = offsetof(struct x86_fxsr, xmm[8])` (288), triggering `blk_fxsave`'s in-place `FXSAVE_AREA` clobber (`blk.c:297-309`, **X44-0072-04**).
  - `0fae.c:180-201` (`wrfsbase`/`wrgsbase`): 64-bit mode broken by `decode.c:834, 839` forcing `s->op_bytes = 4` (**X44-0072-02**).
  - `0fc7.c:38-54, 80-96` (`rdrand`/`rdseed`): 16/32/64-bit modes all skip writeback due to `dst->bytes == 0` (**X44-0072-03**). PV64 `ptwr_emulated_cmpxchg` rejects 16-byte `cmpxchg16b` cleanly (`ro-page-fault.c:242`).
  - `blk.c:315-361` (`blk_movdir`): 16-bit mode `MOVDIRI` (`0F 38 F9`) passes `bytes = 2` -> `ASSERT_UNREACHABLE()` (**X44-0072-05**).
  - Note minor guest-only architectural inaccuracies (not security defects): `0f01.c:102` (`xtest`) sets `ZF` without clearing `CF/OF/SF/PF/AF`; `0f01.c:214` (`rdtscp`) relies on `read_msr(MSR_TSC_AUX)` which checks `!rdtscp && !rdpid` and raises `#GP(0)` instead of `#UD` when `!rdtscp`; `0fc7.c:147-154` (`cmpxchg8b`/`16b`) skips writeback on compare failure so read-only pages do not fault; `0fae.c:86,96` (`vldmxcsr`/`vstmxcsr`) requires `XCR0.YMM` via `X86EMUL_FPU_ymm` rather than only `XCR0.SSE`.

## k. XSM checks
- Checked all privileged/sensitive operations in the four files: `wrmsrns`, `xsetbv`, `swapgs`, `lgdt`, `lidt`, `lmsw`, `invlpg`, `invlpga`, `clac`, `stac`, `vmfunc`, `clwb`, `clflush`, `clflushopt`, `enqcmds`.
- None perform cross-domain operations or bypass XSM; privilege boundaries are enforced by `mode_ring0()` / `umip_active()` / `CR4.*` / `vcpu_must_have()` and by the underlying `ops->*` callbacks (e.g., `hvmemul_cache_op` checks `cache_flush_permitted(current->domain)` at `hvm/emulate.c:2451`, `hvmemul_write_msr` delegates to `hvm_msr_write_intercept()`).
- Leads produced: none.

## l. Chunk XSA history and sibling XSA patterns
- `xsa-history.tsv` lists no XSAs touching `0f01.c`, `0fae.c`, `0fc7.c`, or `blk.c` directly (all four were split out of `x86_emulate.c`).
- Checked sibling `x86_emulate/` XSA classes listed in `xsa-history.tsv` (e.g., `x86_emulate.c` XSA-105/106/110/123/186/190/191/195/196/200/204/254/375/469/470/542/551; `fpu.c` XSA-469; `private.h` XSA-470; `decode.c` XSA-551):
  - Missing privilege/mode/canonicality/alignment checks (XSA-105/106/110/190/191/195/196): checked every instruction in `0f01.c`, `0fae.c`, `0fc7.c`, `blk.c`. Found skipped canonicality check on 64-bit `wrfsbase`/`wrgsbase` due to `decode.c:834, 839` (**X44-0072-02**).
  - FPU/MXCSR/stub exception handling (XSA-200/204/375/469/470): checked `ldmxcsr`, `fxrstor`, `fxsave`, `fldenv`, `frstor`, `fnstenv`, `fnsave`, `get_fpu`/`put_fpu` interactions. Found in-place `FXSAVE_AREA` corruption before `#GP` check in `blk_fxrstor`/`blk_fxsave` (**X44-0072-04**).
  - Operand size / decode mismatch causing `ASSERT` or bad writeback (XSA-542/551): checked `decode.c` interactions with all four helper files. Found `clzero` `DF=1` `ASSERT` (**X44-0072-01**), `wrfsbase`/`wrgsbase` `op_bytes`/`DstMem` clobber (**X44-0072-02**), `rdrand`/`rdseed` `dst->bytes == 0` (**X44-0072-03**), and 16-bit `MOVDIRI` `bytes == 2` `ASSERT_UNREACHABLE()` (**X44-0072-05**).
