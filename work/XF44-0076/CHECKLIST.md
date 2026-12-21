# Bug-Class Checklist — X44-0076 (`util-xen.c:1-238`, `util.c:1-286`)

Chunk: `X44-0076` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; identical to `r43` and current upstream `QubesOS/xen` `dev-qubes`) | Scope: 15 functions across `xen/arch/x86/x86_emulate/util-xen.c` (12) and `xen/arch/x86/x86_emulate/util.c` (3).

Note on `scope.tsv` reachability: `scope.tsv` describes both files as HVM/PVH emulation and VM exit handling. In addition to HVM/PVH guests, PV64 guests (PV stub domains and dom0) directly reach `x86_insn_modrm`, `x86emul_write_xcr`, `x86emul_read_dr`, `x86emul_write_dr`, `x86emul_cpuid`, `x86_insn_length`, and `x86_insn_is_mem_write` via `pv/emul-priv-op.c`, `pv/misc-hypercalls.c`, and `pv/ro-page-fault.c`. Conversely, `x86_insn_opsize`, `x86_insn_operand_ea`, and `x86_insn_immediate` are only called from `pv/emul-gate-op.c` (`CONFIG_PV32` disabled in Qubes `xen/.config`) and are unreachable under Qubes defaults, and `x86_emulate_free_state` is compiled out under `NDEBUG` (`CONFIG_DEBUG` not set).

## (a) Sizes, counts, and indices from a guest
- Checked `x86_insn_opsize` (`util-xen.c:24-29`): `s->op_bytes << 3` (unreachable; `op_bytes` in `{1,2,4,8}`).
- Checked `x86_insn_modrm` (`util-xen.c:31-51`): `s->modrm_mod` is `uint8_t`, explicitly checked for `> 3` before returning (`-EINVAL` and `~0U` out-params).
- Checked `x86_insn_immediate` (`util-xen.c:99-113`): `nr` switched on `{0, 1}` with default `0` (unreachable).
- Checked `x86emul_read_xcr` (`util-xen.c:115-136`): `reg` (`unsigned int`, from guest `regs->ecx`) switched strictly on `0` and `1`; `1` gated on `current->domain->arch.cpuid->xstate.xgetbv1`; all other values inject `#GP(0)`.
- Checked `x86emul_write_xcr` (`util-xen.c:139-158`): `reg` switched strictly on `0`; `val` delegated to `handle_xsetbv()` (`xstate.c:965-1025`).
- Checked `x86emul_read_dr` (`util-xen.c:163-204`): `reg` (`unsigned int`, including negative `int` from `do_get_debugreg()` converted to large unsigned) switched strictly on `0..7`; `0..3` bounds-checked against `curr->arch.dr[4]`; all other values return `X86EMUL_EXCEPTION`.
- Checked `x86emul_write_dr` (`util-xen.c:206-227`): `reg` and `val` passed to `set_debugreg()` (`pv/misc-hypercalls.c:57-155`).
- Checked `x86_insn_length` (`util.c:11-17`): unsigned modular subtraction `s->ip - ctxt->regs->r(ip)`. Verified in `decode.c:616-620` that `s->ip` starts at `ctxt->regs->r(ip)` and increments without 16/32-bit truncation while enforcing `(uint8_t)(s->ip - ctxt->regs->r(ip)) <= MAX_INST_LEN` (15), so wraparound near `ULONG_MAX` produces the exact 1..15 byte length.
- Leads produced: none.

## (b) Guest-controlled array indices without nospec hardening
- Audited every array access in both files. The only array indexing in the chunk is `curr->arch.dr[reg]` in `x86emul_read_dr` (`util-xen.c:174`), which already uses `array_access_nospec(curr->arch.dr, reg)` with `<xen/nospec.h>` (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y`).
- All other functions use switch statements on opcode/register/immediate indices without indexing arrays.
- Leads produced: none.

## (c) Double fetch / guest memory access / guest handles
- Neither `util-xen.c` nor `util.c` accesses guest memory directly or uses `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`.
- All instruction bytes are fetched once during `x86_decode_insn` / `x86emul_decode` prior to invoking these utilities.
- Checked `x86_insn_is_mem_access` (`util.c:25-108`) and `x86_insn_is_mem_write` (`util.c:117-286`) against `decode.c`, `x86_emulate.c`, `0f01.c`, `0fae.c`, `0fc7.c`, `fpu.c`, `blk.c`, `hvm/emulate.c`, and `pv/ro-page-fault.c` to verify no instruction that writes memory is misclassified as read-only (which would omit `PFEC_write_access` in `hvmemul_blk` at `hvm/emulate.c:1597`). All `ops->blk` writers (`FNSTENV`, `FNSAVE`, `FXSAVE`, `MOVDIR64B`, `ENQCMD`, `ENQCMDS`, `MOVDIRI`) return `true` from `x86_insn_is_mem_write`, and all `ops->blk` readers (`FLDENV`, `FRSTOR`, `FXRSTOR`) return `false`. Minor over-classification on invalid register encodings (`ARPL` with `mod==3` under 32-bit mode, `MOVDIR64B`/`ENQCMD`/`ENQCMDS` with `mod==3`, and `Grp5 /3` with `mod==3`) cannot bypass write checks because `x86_emulate.c` rejects them with `#UD` before any memory op.
- Leads produced: none.

## (d) Locking, RCU, teardown races, and use-after-free
- All 15 functions run synchronously in `current` vCPU context on either stack-local `struct x86_emulate_state` (inside `x86_emulate`) or per-CPU `this_cpu(state)` (inside `x86_decode_insn`, with no preemption/re-entry across the decode/query/free sequence).
- `x86emul_read_xcr`, `x86emul_write_xcr`, `x86emul_read_dr`, `x86emul_write_dr`, and `x86emul_cpuid` read only `current` and `current->domain->arch.cpuid` / `cpu_policy` (immutable for running vCPUs). No locks are taken or dropped, and no cross-vCPU or teardown race exists.
- Leads produced: none.

## (e) Reference counts
- No page, domain, or grant reference counts are acquired or released in `util-xen.c` or `util.c`, nor in their immediate callees (`xgetbv`, `handle_xsetbv`, `set_debugreg`, `guest_cpuid`).
- Leads produced: none.

## (f) Error paths leaving state half-updated
- Checked every error/exception path:
  - `x86_insn_modrm` (`util-xen.c:36-43`): initializes `*rm = ~0U` and `*reg = ~0U` on `-EINVAL` so callers never consume uninitialized stack outputs.
  - `x86emul_read_xcr` (`util-xen.c:118-131`): injects `#GP(0)` and returns `X86EMUL_EXCEPTION` without modifying `*val` or hardware state; caller `hvmemul_read_xcr` checks `rc == X86EMUL_OKAY` before tracing `*val`.
  - `x86emul_write_xcr` (`util-xen.c:142-155`): on invalid `reg` or failed `handle_xsetbv`, injects `#GP(0)` (when `ctxt != NULL`) and returns `X86EMUL_EXCEPTION`; `handle_xsetbv` validates `new_bv` before writing `XCR0` or updating `curr->arch.xcr0{,_accum}`.
  - `x86emul_read_dr` (`util-xen.c:170-201`): on `#UD` / invalid `reg`, leaves `*val` untouched and returns `X86EMUL_EXCEPTION`; `do_get_debugreg` checks `res == X86EMUL_OKAY` before returning `u.ret`.
  - `x86emul_write_dr` (`util-xen.c:214-226`): delegates atomically to `set_debugreg()` and translates non-zero error codes to `#UD` or `#GP(0)`.
- Leads produced: none.

## (g) Hypercall continuations and preemption
- None of the 15 functions contain loops, recursion, or hypercall continuations; all execute in bounded O(1) time.
- Leads produced: none.

## (h) ASSERT-only checks, BUG/BUG_ON, domain_crash, panic paths
- Checked `check_state(s)` (`private.h:348-353`): compiles to `ASSERT(s->caller)` in debug builds and a no-op under `NDEBUG`; only verifies internal caller hygiene, not guest input.
- Checked `ASSERT(is_pv_vcpu(curr))` in `x86emul_read_dr` (`util-xen.c:169`) and `x86emul_write_dr` (`util-xen.c:212`): verified all call paths are strictly PV-only (`do_get_debugreg` is registered only in PV hypercall columns in `hypercall-defs.c:242`; `priv_op_ops` is only used from `pv_emulate_privileged_op`). HVM/PVH guests cannot reach either function.
- Checked `xgetbv(reg)` in `x86emul_read_xcr` (`util-xen.c:133`): bare inline asm without `_ASM_EXTABLE`, so a hardware `#UD` or `#GP` inside Xen would panic the host. Verified both fault conditions are prevented: `reg` is restricted to `1` and gated by `current->domain->arch.cpuid->xstate.xgetbv1` (bounded by host `X86_FEATURE_XGETBV1` via CPUID policy, which depends on `XSAVE` in `gen-cpuid.py:262`), and Xen sets `CR4.OSXSAVE` in `xstate.c:902` and never clears it on the host (`pv_make_cr4` keeps `X86_CR4_OSXSAVE` from `mmu_cr4_features` whenever `cpu_has_xsave`).
- Checked `handle_xsetbv()` called by `x86emul_write_xcr`: `domain_crash()` is only reachable if domain CPUID policy exceeds host `xfeature_mask` or hardware rejects an already-validated `new_bv` via extable-protected `set_xcr0()`, neither of which is guest-triggerable under valid CPUID policy.
- No `BUG()`, `BUG_ON()`, or `panic()` exists in either file (`private.h:24` even `#undef BUG`).
- Leads produced: none.

## (i) Uninitialized data copied to a guest
- Checked all output parameters:
  - `x86_insn_modrm`: always writes `*rm` and `*reg` when non-NULL (even on `-EINVAL`), and caller never copies them to guest.
  - `x86emul_read_xcr`: writes full `uint64_t *val` on `X86EMUL_OKAY` (`current->arch.xcr0` or `xgetbv(1)`).
  - `x86emul_read_dr`: writes full `unsigned long *val` on `X86EMUL_OKAY` from `curr->arch.dr[0..3]`, `curr->arch.dr6`, or `curr->arch.dr7 | curr->arch.pv.dr7_emul`.
  - `x86emul_cpuid`: `guest_cpuid()` initializes `*res = EMPTY_LEAF` at `cpuid.c:178` before filling fields.
- No struct padding or uninitialized stack/heap memory is returned to a guest.
- Leads produced: none.

## (j) 32-bit compat translation, PV/HVM/PVH differences, other vCPU state
- Checked `CONFIG_PV32`: disabled in Qubes `xen/.config`, making `x86_insn_opsize`, `x86_insn_operand_ea`, and `x86_insn_immediate` unreachable (sole caller `pv/emul-gate-op.c` is not compiled).
- Checked 32-bit/16-bit HVM compat/real-mode emulation:
  - `x86_insn_length`: `decode.c:616-620` does not truncate `s->ip`, so `s->ip - ctxt->regs->r(ip)` is valid across 16/32/64-bit modes.
  - `x86_insn_is_mem_access` and `x86_insn_is_mem_write`: guard 32-bit-only opcodes via `if ( mode_64bit() && s->not_64bit ) return false;` (`util.c:28,120`) and handle `0x63` (`ARPL` vs `MOVSXD`) with `return !mode_64bit();` (`util.c:137`).
- Checked PV vs HVM/PVH differences:
  - `x86emul_read_xcr` is HVM/PVH-only (`hvmemul_read_xcr`); `x86emul_write_xcr` and `x86emul_cpuid` are shared by HVM/PVH and PV64; `x86emul_read_dr` and `x86emul_write_dr` are PV-only (`#ifdef CONFIG_PV` and `ASSERT(is_pv_vcpu(curr))`).
  - `x86_insn_is_cr_access` is SVM-only (`svm.c:2887`), while `x86_insn_is_portio` is used by both VMX and SVM string I/O exits.
- No function reads or modifies another vCPU's state; all operate strictly on `current`.
- Leads produced: none.

## (k) XSM checks
- None of the 15 functions implement privileged cross-domain or host control operations; all operate exclusively on the calling vCPU's own architectural emulation state (`XCR0`, `DR0..DR7`, `CPUID`, decoded instruction metadata). No XSM hook is missing or applicable here.
- Leads produced: none.

## (l) Chunk's XSA history and sibling `x86_emulate/` XSAs
- `xsa-history.tsv` lists no XSAs directly touching `util-xen.c` or `util.c` (both were split out from `x86_emulate.c` in commit `de7d113212`).
- Cross-checked sibling `x86_emulate/` XSA bug classes against this chunk:
  - Prefix / encoding confusion (`XSA-200`, `CMPXCHG{8,16}B` prefixes; `XSA-191`/`XSA-195`): verified `decode.c` prefix bit insertion in `ctxt->opcode` (`X86EMUL_OPC_PFX_MASK`) matches every `case` in `x86_insn_is_portio`, `x86_insn_is_cr_access`, `x86_insn_is_mem_access`, and `x86_insn_is_mem_write`. Specifically confirmed `0x0f 0x01` and `0x0f 0xc7` never carry prefix bits in `ctxt->opcode`, whereas `0x0f 0xae` and `0x0f38 0xf8/0xf9` do, and `util.c` matches the exact prefixed `X86EMUL_OPC_*` constants used by `x86_emulate.c`.
  - Register-vs-memory operand confusion (`216c297656` "don't assume a memory operand"): verified `x86_insn_modrm`, `x86_insn_is_mem_access`, and `x86_insn_is_mem_write` check `s->ea.type == OP_MEM` / `s->modrm_mod != 3` (with explicit exceptions only for `MASKMOV*`, `Grp5`, and `CLZERO`).
  - Speculative execution hardening (`XSA-375`, `XSA-254` family): verified `x86emul_read_dr` uses `array_access_nospec(curr->arch.dr, reg)`.
  - `XSA-469` / `XSA-470` / `XSA-542` / `XSA-551` (stub ret / extable / FPU / decode): do not apply to `util-xen.c` or `util.c` (no stubs, no FPU ops, no decode loops).
- Leads produced: none.
