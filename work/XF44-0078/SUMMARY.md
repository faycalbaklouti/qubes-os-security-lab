# Summary: XF44-0078 (`X44-0078`)

- Chunk: `X44-0078` | tree `r44` | class `G` | `xen/arch/x86/x86_emulate/x86_emulate.c:1236-8401` (7,166 lines)
- Function counts (`LEDGER.tsv`): 1 function total — 0 clean, 1 lead, 0 unreachable, 0 not-built (`ledger_check.py`: `OK X44-0078 rows=1`).
- Case-group counts (`CASES.tsv`): 273 contiguous case groups covering lines `1236-8401` — 259 clean, 14 lead rows (mapping to 12 distinct defects).
- Scope note correction: `scope.tsv` describes `xen/arch/x86/x86_emulate/x86_emulate.c` as reached by HVM and PVH qubes. Direct callers also include PV64 stub domains and PV64 dom0 via `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1393`), `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287`), and `mmio_ro_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:408,412`), in addition to `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`).

## Leads by Confidence / Priority

### High defect, high/medium trigger (security-relevant or high-impact)
1. `X44-0078-01` (`x86_emulate.c:7367`, `defect: high`, `trigger: medium`, unfixed in upstream 4.23, `r44`, `r43`): `vcvtps2ph` (`0x0f3a 0x1d`, VEX & EVEX) omits `get_fpu()`, bypassing `ops->get_fpu == NULL` in PV64 `ptwr_do_page_fault()` and skipping `CR0.TS`/`CR0.EM`/`CR4.OSXSAVE`/`XCR0` checks. Executing `stmxcsr` (in `invoke_stub` `pre`, outside `_ASM_EXTABLE`) or `ldmxcsr` (`7378`) in Ring 0 while physical `CR0.TS == 1` triggers an unhandled `#NM` -> `fatal_trap()` host panic.
2. `X44-0078-03` (`x86_emulate.c:7208`, `defect: high`, `trigger: high`, unfixed in upstream 4.23, `r44`, `r43`): `pextrb`/`pextrw`/`vpextrb`/`vpextrw` write 1-2 bytes into `&dst.val` using write-only `"=m" (dst.val)` without zeroing `dst.val`, then copy 4 bytes to `*dst.reg` for `OP_REG`, exposing stale GPR upper bytes or (if compiler DSE eliminates the prior store due to `"=m"`) 2-3 bytes of uninitialized Xen stack memory.
3. `X44-0078-04` (`x86_emulate.c:8213`, `defect: high`, `trigger: high`, unfixed in upstream 4.23, `r44`, `r43`): Masked EVEX memory broadcasts (`evex.brs && evex.opmsk`) overwrite `op_bytes = elem_bytes` before computing `full = ~0ULL >> (64 - op_bytes / elem_bytes)` and `op_mask &= full`, discarding mask bits above bit 0, skipping `ops->read()` when bit 0 is clear, suppressing `#PF`, and broadcasting `0xaa` sentinel bytes into active vector lanes.
4. `X44-0078-11` (`x86_emulate.c:6189`, `defect: high`, `trigger: medium`, fixed in upstream 4.23 `cf90c8a48a`, still present in `r44` and `r43`): `vpexpand*`/`vpcompress*` with zero `op_mask` set `op_bytes = 0`, hitting `EXPECT(op_bytes)` at `8169` (`ASSERT_UNREACHABLE()` host panic in debug builds; `X86EMUL_UNHANDLEABLE` in Qubes release builds).

### High defect, low trigger
5. `X44-0078-02` (`x86_emulate.c:8392`, `defect: high`, `trigger: low`, unfixed in upstream 4.23, `r44`, `r43`): `emulation_stub_failure` passes local `stub.func` (`NULL` when dispatched via `X86EMUL_stub_failure` from `x86emul_fpu()` or `x86_emul_rmw()`) to `gprintk(XENLOG_INFO, "  stub: %15ph\n", stub.func)`. `vprintk_common()` calls `vsnprintf()` before checking `guest_loglvl`, and `vsprintf.c:377` dereferences `NULL` with `console_lock` held -> host panic on any non-`#MF`/`#XM` stub exception from those helpers.
6. `X44-0078-06` (`x86_emulate.c:6797`, `defect: high`, `trigger: low`, unfixed in upstream 4.23, `r44`, `r43`): `vsm3msg1`/`vsm3msg2` (`0x0f38 0xda`, `simd_other`) never set `op_bytes = 16`, unconditionally failing `EXPECT(op_bytes)` at `8169` (`ASSERT_UNREACHABLE()` in debug builds; `X86EMUL_UNHANDLEABLE` in release builds).

### Medium defect
7. `X44-0078-05` (`x86_emulate.c:6203`, `defect: medium`, `trigger: medium`, unfixed in upstream 4.23, `r44`, `r43`): 16-bit word VBMI2 shifts `vpshldvw`/`vpshrdvw` (`0f38 0x70/72`) and `vpshldw`/`vpshrdw` (`0f3a 0x70/72`) omit `evex.brs` rejection on memory operands, passing invalid broadcast encodings into the host stub (`#UD` in stub -> `emulation_stub_failure` console warning).
8. `X44-0078-09` (`x86_emulate.c:3177`, `defect: medium`, `trigger: medium`, unfixed in upstream 4.23, `r44`, `r43`): 64-bit `sysret` copies `_regs.r11` into `_regs.eflags` without masking reserved MBZ bits (`3, 5, 15, 22..31`) or setting `X86_EFLAGS_MBS`, leading to Intel VMX VM-entry failure (self-DoS of the guest).
9. `X44-0078-07` (`x86_emulate.c:7895`, `defect: medium`, `trigger: low`, unfixed in upstream 4.23 and `r44`; not in `r43`): `vbitrev` (`Map6 0x81`, `AVX512_BMM`) leaves `elem_bytes = 4` instead of `1` while allowing masked memory fault suppression, dropping upper mask bits and miscomputing offset/length.
10. `X44-0078-08` (`x86_emulate.c:3223`, `defect: medium`, `trigger: low`, unfixed in upstream 4.23, `r44`, `r43`): `femms` (`0x0f 0x0e`) executes raw host `asm volatile("femms")` without `get_fpu(X86EMUL_FPU_mmx)`, skipping guest `CR0.EM`/`CR0.TS` checks (requires legacy 3DNow! CPU).

### Low defect (functional emulation bugs)
11. `X44-0078-10` (`x86_emulate.c:5923`, `defect: low`, `trigger: high`, unfixed in upstream 4.23, `r44`, `r43`): VEX/EVEX `vmovntdqa` rewrites `b = 0x6f` while keeping `ext = ext_0f38`, bypassing the mandatory alignment `#GP(0)` check at `8195`.
12. `X44-0078-12` (`x86_emulate.c:2464`, `defect: low`, `trigger: medium`, fixed in upstream 4.23 `4c1aba82cf`, still present in `r44` and `r43`): `aam` overwrites `_regs.al` before computing `_regs.ah = _regs.al / n`, always setting `AH = 0`.

## Model Record
- All steps in this lane (sequential source audit of `x86_emulate.c:1236-8401`, caller/helper/decode/r43/upstream-4.23 verification, `CASES.tsv`, `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
