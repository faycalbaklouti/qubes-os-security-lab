# XV-008S similar-code check

For every lead that wasn't refuted (all 21), I ran `xenidx.py similar` on the function that holds the lead and two `xenidx.py query` runs that describe its pattern, on r44 with `-k 12`. Leads that name the same function share its `similar` run. The 63 searches and their output are in `variant-searches/jobs.json` and `variant-searches/results.json`. I read the top hits and, where the index only returned the emulator's own large functions, grepped those functions for the same construct. Four locations are new; the others are listed below with the record that already covers them, or with the reason they are fine.

## LEAD V-008S-01 | xen/arch/x86/x86_emulate/x86_emulate.c:5378 | MOVNTI and MOVD in 16-bit code are emulated with a 2-byte operand

VERDICT V-008S-01: duplicate upstream 2cf865c367 and 84fa4675ed (staging only; my reading: code-note)

Same class as X44-0072-05: an operand size of 2 reaches an instruction that has no 16-bit form. MOVNTI (NP 0F C3) always stores 32 or 64 bits, and MOVD (0F 6E/7E) always moves 32 bits, but in 16-bit code without 66 the decoder leaves `op_bytes` at 2. For MOVNTI the DstMem|SrcReg setup then makes `src.bytes` and `dst.bytes` 2, and the execute case copies `src.val` as is (x86_emulate.c:5378-5384). For MOVD, `decode_twobyte()` only folds the prefix into the opcode (decode.c:772 and 801-812), and the table entries are `simd_none` (decode.c:243 and 253), so the generic operand setup sizes the memory operand from `op_bytes` (x86_emulate.c:1353 and 1497).

Reach: HVM guests running 16-bit code (real mode or 16-bit protected mode) whose MOVNTI or MOVD memory operand goes through the emulator.

Effect: a 2-byte store or load where hardware does 4 bytes, in the guest's own memory or emulated MMIO. Nothing outside the guest is involved.

Newer code: upstream fixed this in 2cf865c367 ("x86emul: MOVNTI / MOVD in 16-bit mode", staging 9 Dec 2026) and 84fa4675ed ("x86emul: MOVNTI in 16-bit mode (take 2)", 14 Dec 2026), which moves the MOVNTI part from `op_bytes` to `dst.bytes`. Neither is on a stable branch yet, and r44, r43 and dev-qubes have the old code. r44 also lacks the related 24e562a98d ("x86/emul: Reject MOVNTI without a memory operand", staging 24 Nov 2026, stable-4.22 8611b2114e), so the register form of MOVNTI, which hardware rejects with #UD, runs as a register move there. That is also confined to the guest.

## LEAD V-008S-02 | xen/arch/x86/x86_emulate/x86_emulate.c:8203 | the MXCSR read that decides whether a misaligned SIMD access faults is a non-volatile asm with no inputs

VERDICT V-008S-02: code-note

Same pattern as X44-0075-05. On hosts with misaligned-SSE support, `x86_emulate()` reads MXCSR with `asm ( "stmxcsr %0" : "=m" (mxcsr) )` to check the MM bit before raising #GP for a misaligned SIMD memory operand (x86_emulate.c:8202-8207). The value must come from the guest's MXCSR, which is loaded by the earlier `get_fpu()` call through the ops table. The asm isn't `volatile` and has no inputs, so GCC may treat it as constant and move it, for example above that call, where it would read Xen's own MXCSR.

Reach: HVM and PVH guests on AMD hosts with misaligned-SSE support, for a misaligned SIMD memory operand that goes through the emulator.

Effect: if the read were moved, the alignment check would use the wrong MM bit, so the guest would get #GP for an access its MXCSR allows, or no #GP where it expects one. Only the calling guest is affected. Whether the shipped build moved it is visible only in the compiled `x86_emulate()`.

Newer code: the same in upstream staging (x86_emulate.c:8227), dev-qubes and r43.

## LEAD V-008S-03 | xen/arch/x86/pv/ro-page-fault.c:374 | the read-only MMIO and MMCFG emulation tables have no FPU hooks either, so an x87 store there ends in the same NULL put_fpu call

VERDICT V-008S-03: code-note

Same defect as X44-0075-01, through the other two PV ops tables. `mmio_ro_emulate_ops` and `mmcfg_intercept_ops` (ro-page-fault.c:374-386) have no `get_fpu` or `put_fpu`, and their validate hook `pv_emul_is_mem_write()` accepts x87 stores (util.c:194-238). An x87 store emulated through them fails `get_fpu()` after `fpu_type` is set and ends in the unchecked `ops->put_fpu` call in `put_fpu()` (x86_emulate.c:437-493).

Reach: only the hardware domain. `fixup_page_fault()` takes the read-only MMIO path only for it (traps.c:1719-1720), and `pv_ro_page_fault()` checks it again (ro-page-fault.c:439-440). Under Qubes that is dom0, which is trusted.

Effect: the same NULL call as X44-0075-01, but only dom0 can make it.

Newer code: the same in upstream staging, dev-qubes and r43.

## LEAD V-008S-04 | xen/arch/x86/x86_emulate/x86_emulate.c:1366 | a LOCK prefix on a non-VEX instruction with a memory source and a register destination is rejected only after the memory read

VERDICT V-008S-04: code-note

The premature-read half of X44-0074-02 is not limited to VEX. The decoder checks LOCK only for MOV CR and MOV DR (decode.c:783-791). In `x86_emulate()` the source operand is read (x86_emulate.c:1350-1368) before the destination setup raises #UD for LOCK with a register destination (x86_emulate.c:1438). So LOCK with an instruction such as ADD r32, m32 (03 /r, decode.c:63) reads its memory operand, which may be emulated MMIO, and only then raises #UD. Hardware raises #UD without accessing memory.

Reach: HVM and PVH guests, for a memory source that goes through the emulator.

Effect: one read of the guest's own memory or emulated MMIO before the #UD. The guest can make the same read without LOCK, so nothing outside the guest changes.

Newer code: the same in upstream staging, dev-qubes and r43.

## Checked and already recorded

These hits share a lead's pattern and already have an earlier record, so I add no new LEAD for them.

- X44-0069-01 pattern: `svm_invlpga_intercept()` (svm.c:2287-2294) passes `n1asid.asid`, which can be 0 only in the same non-default cases. XV-007 V-007-03, code-note.
- X44-0070-01 pattern: the CPUID-masking caches in `amd_ctxt_switch_masking()` (amd.c:191-203) and `intel_ctxt_switch_masking()` (intel.c:233-244), and the PSR_ASSOC cache in `psr_ctxt_switch_to()` (psr.c:808-812), skip the write against per-CPU values that S3 doesn't reset. The r44 resume path resets only EFER, SPEC_CTRL and PKRS (acpi/power.c:251-252, 278-279 and 292). XV-029 V-029-01 (r43, code-note); r44 has the same code.
- X44-0073-01 and X44-0074-01 pattern: `pv_emulate_privileged_op()` sets `cpu_policy` (emul-priv-op.c:1372) but derives `addr_size` from a CS check that XSA-551 tightens, and `pv_ro_page_fault()` assumes 64-bit code for every PV64 guest (ro-page-fault.c:419). Both are part of the XSA-551 fix 2bd1a40c2a34. `pv_emulate_gate_op()` is PV32 only, and `CONFIG_PV32` is off in the Qubes build.
- X44-0075-03 pattern: `x86_emul_rmw()` returns from its `emulation_stub_failure` label without `put_stub()` as well (x86_emulate.c:8488-8515 and 8615-8616), and the caller then logs its own unset stub. X44-0079-01 (XV-009 and XV-009B: duplicate of X44-0078-02).

## Checked with no new defect

- X44-0069-01: `nvmx_handle_invvpid()` (vvmx.c:2040-2064) issues no INVVPID and only flushes the nested ASID, and nested HVM is off under Qubes. `vpid_sync_all()` (vmx.h:479-482) uses the all-context type, which needs no VPID. `__invept()` gets the domain's EPTP, not a guest value.
- X44-0072-01: `ops->rep_stos` and `ops->rep_movs` have no other caller besides STOS and MOVS themselves (x86_emulate.c:2181-2228), which follow DF by definition.
- X44-0072-02 and X44-0073-03: the other `op_bytes` settings in `decode_twobyte()` are MOV CR/DR (decode.c:792) and the lead. RDFSBASE and RDGSBASE (/0 and /1) keep REX.W and set `dst->bytes` (0fae.c:180-185).
- X44-0072-03: the other helpers that copy the ModRM operand into `dst` set its size: SMSW (0f01.c:306-314), RDPID (0fc7.c:71-73) and the x87 stores (fpu.c:179-180, 214-215 and 361-362).
- X44-0072-04: `FXSAVE_AREA` (blk.c:14) is the only emulator use of the vCPU's save area.
- X44-0073-02: the other ByteOp sources with a wider register destination are MOVZX and MOVSX, which decode `dst.reg` again (x86_emulate.c:5247-5252 and 5306-5311). PINSRB sets ByteOp only for its memory form (decode.c:979-985).
- X44-0073-04: the PV CR hooks never see the +8, because CR8_LEGACY is an HVM-only feature (`S`).
- X44-0073-05: `x86_emulate()` sets and clears `state.caller` around `validate` in matching pairs (x86_emulate.c:1297-1303).
- X44-0074-03: outside 64-bit mode the decoder forces VEX.B (decode.c:1172) and EVEX.R' (1185-1186), and R and X are 1 by encoding there (the ModRM.mod check at 1131). Only V' is missing, which is the lead.
- X44-0075-02: every other `emulate_fpu_insn_memdst()` and `emulate_fpu_insn_memsrc()` call in `x86emul_fpu()` is a memory form whose opcode and ModRM.reg are those of the memory instruction.
- X44-0075-04: FLDENV, FRSTOR, FNSTENV and FNSAVE go through `ops->blk`, and `hvmemul_blk()` maps the guest memory before `x86_emul_blk()` runs the FPU instruction (emulate.c:1605-1611), so no write can fail after the FPU state changed.
- X44-0075-05: the FNSAVE and FNSTENV asms in `x86_emul_blk()` (blk.c:168-170) aren't volatile either, but they read and write the buffer they fill (`+m`) and follow no stub in that function.
