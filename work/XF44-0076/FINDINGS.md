# Findings — X44-0076 (`util-xen.c:1-238`, `util.c:1-286`)

No leads.

## Why the bug-class pass found nothing

All 15 functions in `xen/arch/x86/x86_emulate/util-xen.c` (lines 1-238) and `xen/arch/x86/x86_emulate/util.c` (lines 1-286) were audited line by line in source order and across all 12 bug classes (a)-(l) in `CHECKLIST.md`:

- 1 function (`x86_emulate_free_state`) is compiled out in Qubes release builds (`CONFIG_DEBUG` is not set, so `NDEBUG` is defined).
- 3 functions (`x86_insn_opsize`, `x86_insn_operand_ea`, `x86_insn_immediate`) have zero callers in the Qubes build because their sole caller (`xen/arch/x86/pv/emul-gate-op.c:pv_emulate_gate_op`) requires `CONFIG_PV32=y`, which is disabled in Qubes `xen/.config`.
- The remaining 11 reachable functions are small, stateless, O(1) instruction metadata accessors, allow-list predicates, or thin `current`-vCPU wrappers (`x86_insn_modrm`, `x86_insn_is_portio`, `x86_insn_is_cr_access`, `x86emul_read_xcr`, `x86emul_write_xcr`, `x86emul_read_dr`, `x86emul_write_dr`, `x86emul_cpuid`, `x86_insn_length`, `x86_insn_is_mem_access`, `x86_insn_is_mem_write`).
- None access guest memory, hold locks, manipulate reference counts, perform loops/continuations, touch other vCPUs, or expose uninitialized memory.
- Every guest-controlled input is strictly bounded: `x86_insn_modrm` rejects `modrm_mod > 3`; `x86emul_read_xcr` allows only `XCR0` and policy-gated `XCR1` (with host `CR4.OSXSAVE` permanently enabled when `cpu_has_xsave` and eager FPU/XCR0 context switching); `x86emul_write_xcr` restricts writes to `XCR0` and delegates validation to `handle_xsetbv()`; `x86emul_read_dr` bounds `reg` to `0..7` with `array_access_nospec()` on `curr->arch.dr[0..3]` and `CR4.DE` checks on `4/5`; `x86emul_write_dr` delegates to `set_debugreg()`; `x86emul_cpuid` delegates to `guest_cpuid()`; and `x86_insn_length` returns `s->ip - ctxt->regs->r(ip)` bounded to `1..15` by `decode.c:616-620`.
- For `x86_insn_is_mem_access` and `x86_insn_is_mem_write`, cross-checking every opcode against `decode.c`, `x86_emulate.c`, `0f01.c`, `0fae.c`, `0fc7.c`, `fpu.c`, `blk.c`, `hvm/emulate.c`, and `pv/ro-page-fault.c` confirmed no security-relevant misclassification: no memory-writing `ops->blk` instruction is misclassified as read-only (preventing missing `PFEC_write_access` in `hvmemul_blk`), and minor non-security quirks (omitting real-mode `IRET` `0xcf` in `x86_insn_is_mem_access`, or returning `true` in `x86_insn_is_mem_write` on invalid register-mode `mod==3` encodings of `ARPL`, `MOVDIR64B`/`ENQCMD`/`ENQCMDS`, and `Grp5 /3`) only result in guest `#GP`/`#UD` with zero host or cross-domain impact.
- Both files are byte-identical across `r44`, `r43`, and current upstream `QubesOS/xen` (`dev-qubes`).
