# XV-009B variants

One new location came out of the variant search: the BCD adjust instructions next to the AAM lead (X44-0078-12).

For each lead I ran one `xenidx.py similar` on the function that holds it and two `xenidx.py query` runs on r44 that describe the code pattern. The commands and the top 10 hits of each run are in `xenidx-runs.txt`. The index ranks whole functions, and 12 of the leads sit inside `x86_emulate()`, one function of about 7,000 lines. So for those I also grepped `x86_emulate.c` and its helpers for the pattern itself. The table at the end lists what each search covered.

## LEAD V-009B-01 | xen/arch/x86/x86_emulate/x86_emulate.c:1675 | aaa/aas test all of AL against 9 instead of its low nibble, and don't carry or borrow into AH
VERDICT V-009B-01: code-note

`x86_emulate.c:1672-1682` adjusts when `_regs.al > 9` or AF is set. The SDM and the AMD APM both make the decision on the low nibble, `(AL & 0x0f) > 9`. So for AL 0x10-0x19 with AF clear, the emulator adds 6 to AL and 1 to AH and sets CF and AF, while the CPU leaves AH alone and clears CF. The adjustment is also done on AL and AH separately. The SDM's `AX = AX + 106H` for AAA carries into AH when AL is 0xfa or more, and AAS borrows from AH when AL is below 6. DAA and DAS (`1647-1670`) keep a copy of the old AL and follow the pseudocode.

AAA and AAS are invalid in 64-bit mode and have no memory operand, so a natively executed one never exits to Xen. `x86_emulate()` gets one only when a guest in 16- or 32-bit mode rewrites its own code bytes between another exit and the emulator's fetch. The effect is a wrong AX and wrong flags in that guest. The code is the same in r43 and in dev-qubes `119f9b8f47`; the AAM fix `4c1aba82cf` there didn't touch it.

## Searches with no new location

| Lead | What I checked beyond the index | Result |
|---|---|---|
| X44-0078-01, -08 (FPU use without `get_fpu()`) | Top hits are the FPU hooks themselves (`hvmemul_get_fpu`, `x86emul_get_fpu`, `put_fpu`, `i387.c`) and `x86emul_fpu()`, which calls `get_fpu()` before every stub. A grep of every inline `asm` in `x86_emulate.c`, `0f01.c`, `0fae.c`, `0fc7.c` and `blk.c` finds FPU or SIMD instructions only in femms (`3223`, the lead) and in vzeroall/vzeroupper (`4780-4798`), which runs `get_fpu(X86EMUL_FPU_ymm)` first (`4769`). | none |
| X44-0078-02 (NULL buffer for `%ph`) | Top hits are the `%ph` code in `vsprintf.c` and the stub setup functions. The other `%*ph` users print arrays or code addresses that can't be NULL: `hvm_dump_emulation_state()` (`hvm/emulate.c:3050`), the stub self-test (`extable.c:204`), livepatch (`livepatch.c:512`) and the AMD microcode digest (`microcode/amd.c:149`). | none |
| X44-0078-03 (stub stores fewer bytes than the writeback) | Stub outputs into `dst.val` or `src.val`: only `7208` is a write-only `"=m" (dst.val)`. `4442` and `4479` (vmovw) use `"+m" (src.val)` on a zero-initialised `src`. | none |
| X44-0078-04 (mask trimmed after broadcast) | The embedded broadcast is handled only in the SIMD tail (`8210-8220`). Explicit broadcasts fold the mask first (`avx512_broadcast`, `5843-5857`), which shows what the tail is missing. The masked store in vcvtps2ph (`7333-7344`) has no broadcast. | none |
| X44-0078-05 (EVEX.b allowed for word elements) | Every byte- or word-element EVEX case rejects `evex.brs` itself (`4353`, `4385`, `5539`, `5764`, `5808`, `6065`, `6153`, `6175`, `6231`, `6238`, `6782`, `7396`), because `avx512f_no_sae` (`3545-3549`) and `avx512f_imm8_no_sae` (`5438-5442`) allow it for memory operands. The only two that don't are 0f38 0x70/0x72 and 0f3a 0x70/0x72, both already in the lead. | none |
| X44-0078-06 (`op_bytes` left at 0) | All 36 `simd_other` entries of `ext0f38_table` and `ext0f3a_table` checked: every VEX or EVEX case that reaches the SIMD tail sets `op_bytes`, except 0f38 0xda (the lead). Gathers, scatters and vcvtps2ph don't use the tail, and the opmask cases set `op_bytes = 1` (`4009`, `7490`). | none |
| X44-0078-07 (element size of byte instructions) | Byte-element EVEX cases set `elem_bytes` or switch fault suppression off (`4331`, `6232`). Only map-6 0x81 keeps the default of 4 with fault suppression on. | none |
| X44-0078-09 (RFLAGS from a guest register) | `_regs.eflags` assignments in `x86_emulate.c`: popf (`2157-2158`), sahf (`2165`) and iret (`2440`) mask and set the fixed bit; syscall and sysenter only clear bits. 64-bit sysret (`3177`) is the only unmasked load. | none |
| X44-0078-10 (opcode rewritten before a check keyed on it) | `b = ` rewrites: `5923` (VEX vmovntdqa) and `5939` (EVEX vmovntdqa) are both in the lead. `7236` (EVEX 0f c5 to 0f3a 0x15) takes the `pextr` path, which has no alignment check. | none |
| X44-0078-11 (operand size 0 from an empty mask) | `op_bytes = n * elem_bytes` exists only at `6189`. | none |
| X44-0078-12 (AAM order) | Hits are division helpers (`div_dbl`, `idiv_dbl`, `time.c`, `muldiv64`), which are fine. The BCD group gave V-009B-01 above. | V-009B-01 |
| X44-0079-01 (stub mapping kept on failure) | Only `fpu.c:486` and `x86_emulate.c:8615` return `X86EMUL_stub_failure`, and both are already reported (X44-0075-03 and this lead). | none |
| X44-0270-01 (MSR index without a speculation barrier) | `bank_mce_rdmsr()` and `bank_mce_wrmsr()` are X44-0026-01. `vmce_amd_*()` index nothing. Viridian SINTx uses `array_access_nospec()` (`synic.c:152-154`, `262-264`). The MTRR write path (`hvm/mtrr.c:442-468`) lacks the clamp that the read path has (`hvm.c:3612`), but X44-0041-02 and XV-004's X44-0037-02 already cover it. | none new |
| X44-0322-01 (core-shared MSR written without the core lock) | `similar` returns the rest of the same SSBD code (`amd_set_legacy_ssbd`, `set_legacy_ssbd`, `amd_setup_legacy_ssbd`, `core_set_legacy_ssbd`). The other AMD bring-up writes (DE_CFG2 chicken bit, Zenbleed DE_CFG, BP_CFG) have no runtime toggle with a per-core count that they could break. | none |
