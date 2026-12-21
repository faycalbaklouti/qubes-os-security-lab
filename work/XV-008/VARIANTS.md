# XV-008: similar code for the leads that were not refuted

No lead was refuted, so all 21 got one `xenidx.py similar` run on the lead's function and two `query` runs that describe the code pattern in other words. That is 63 runs in one process (index model Qwen/Qwen3-Embedding-0.6B, revision 97b0c614be4d77ee51c0cef4e5f07c00f9eb65b3, top 15 hits each; raw output in `xenidx-runs.txt`). I read the plausible top hits in the code and added direct greps for the exact construct, since the index only sees direct calls. New locations come first; then, per lead, what was checked and found to be clean or already covered.

## LEAD V-008-01 | xen/arch/x86/hvm/emulate.c:2880 | r43 only: hvm_emulate_one_mmio() emulates with two ops tables that have no FPU hooks, so an x87 store to a sub-page read-only MMIO page reaches the NULL put_fpu call of X44-0075-01

VERDICT V-008-01: code-note

In r43, `hvm_emulate_one_mmio()` (emulate.c:2872-2919) uses `hvm_ro_emulate_ops_mmio` or `hvm_intercept_ops_mmcfg` (emulate.c:2874-2885). Neither has `get_fpu` or `put_fpu`, and its filter `x86_insn_is_mem_write` admits x87 stores. An x87 store therefore takes the same path as in X44-0075-01: `x86emul_get_fpu()` fails, then `put_fpu()` calls the NULL `ops->put_fpu`.

The hardware domain reaches this function by design. A domU reaches it only through `subpage_mmio_write_accept()` (hvm.c:2024-2026, mm.c:5210-5230), which needs a page registered by `subpage_mmio_ro_add()`. The only caller is Xen's XHCI debug console (xhci-dbc.c:1230), which leaves the controller assignable only in its shared mode. Under Qubes defaults (no XHCI debug console) no domU reaches it. With the debug console in shared mode, the HVM qube that owns the controller (sys-usb) could crash the host this way.

r44 moved sub-page handling to an ordinary MMIO handler (hvm/mmio.c:13-76) that runs under `hvm_emulate_ops` with both FPU hooks, so r44 is not affected. The fix for X44-0075-01 in `put_fpu()` or `x86emul_get_fpu()` would cover this path too.

## LEAD V-008-02 | xen/arch/x86/mm/shadow/hvm.c:302 | hvm_shadow_emulator_ops has no FPU hooks and no instruction filter, so a shadow-paging guest's x87 store to a write-protected page table would reach the same NULL put_fpu call

VERDICT V-008-02: refuted (not built for Qubes: `# CONFIG_SHADOW_PAGING is not set`, xen/.config:28)

The table (shadow/hvm.c:302-308) sets only read, insn_fetch, write, cmpxchg and read_segment. Shadow-mode emulation runs `x86_emulate()` without a filter (shadow/multi.c:2719, 2812), so in builds with shadow paging, an HVM guest's x87 store to a shadowed page-table page would make the same NULL call. Shadow paging is the upstream default, so whoever reports X44-0075-01 upstream should mention this path; Qubes is not affected.

## LEAD V-008-03 | xen/arch/x86/pv/ro-page-fault.c:374 | mmio_ro_emulate_ops and mmcfg_intercept_ops have no FPU hooks, so an x87 store to a read-only MMIO or MMCFG page reaches the same NULL put_fpu call

VERDICT V-008-03: code-note (only the hardware domain reaches `mmio_ro_do_page_fault()`: ro-page-fault.c:439-442)

Both tables (ro-page-fault.c:374-386) use `pv_emul_is_mem_write` as filter and have no FPU hooks. `pv_ro_page_fault()` takes this path only when `is_hardware_domain(currd)` and the frame is in `mmio_ro_ranges`. Under Qubes defaults that is dom0 alone, which is trusted. Same code in r43 and dev-qubes.

## LEAD V-008-04 | xen/arch/x86/hvm/emulate.c:2535 | hvmemul_get_fpu() reads the FPU control word with a non-volatile asm that has an output and no inputs, the pattern of X44-0075-05

VERDICT V-008-04: code-note

`asm ( "fnstcw %0" : "=m" (fcw) )` (emulate.c:2535) depends on hardware state the compiler cannot see. It runs right after `save_fpu_enable()`, and its result decides whether to reload FCW or (debug builds only) assert equality. If a compiler ever moved it, the guest's own FPU control word could be left wrong; Xen itself is not affected. A grep for non-volatile `asm ( "f...` under xen/arch/x86 found only three more. blk.c:168 and 170 (`fnsave`/`fnstenv`) have a `"+m"` operand on a buffer written just before. xstate.c:878 is a boot-time `fxsave` probe of `mxcsr_mask` that no guest reaches. The `fldcw` at emulate.c:2537 has no outputs, so the compiler already treats it as volatile.

## Checked, nothing new

- X44-0069-01: `similar` listed `__invvpid`, `vmx_invlpg`, `vpid_sync_all` and `nvmx_handle_invvpid`. `vpid_sync_all()` uses the all-context type, where the VPID is ignored. `nvmx_handle_invvpid()` needs nested HVM, which Qubes doesn't enable. The SVM side (`svm_invlpg` and the ASID helpers in the query hits) only forces a new ASID and issues no instruction that can fail on ASID 0.
- X44-0070-01: the other per-CPU write-skipping MSR copies found by grep (`this_cpu(pkrs)` in prot-key.h:65-77, `this_cpu(xss)` in xstate.c:87-91) are re-established on resume and AP start (power.c:292, smpboot.c:355, xstate.c:913). The query hits (`mca_rdmsr`, `vpmu_do_msr`, `viridian_time_wrmsr`) keep no such copy.
- X44-0072-01: hits were `hvmemul_rep_stos`, `hvmemul_rep_stos_discard` and the string-I/O helpers. In those, DF is architectural, so CLZERO is the only caller that should not pass DF through.
- X44-0072-02 / X44-0073-03: the other prefix-sensitive decode cases in the hits (`decode_0f38`, `decode_0f3a`, Grp9 in `x86emul_0fc7`) merge the prefix into the opcode before setting sizes. Only 0F AE forces a size through a shared ModRM.reg switch.
- X44-0072-03: grep of every `*dst = s->ea` / `dst = ea` copy (0f01.c:314, 0fc7.c:37/71/79, fpu.c:179/214/361, x86_emulate.c:1498/1776/5020). All but RDRAND and RDSEED set the size, so there is no further site.
- X44-0072-04: `blk_fxsave` (blk.c:289-311) also writes into the vCPU save area for the short forms (32-bit mode, AMD fast FXSAVE), but it writes the current hardware state there, so the only difference from a normal save is the FIP/FDP layout, which stays within the guest's own state. `fpu_fxrstor()` and `xrstor()` in the hits are the restore paths that already recover from a bad image. FNSAVE/FNSTENV (`blk_fst`, blk.c:162-170) save into a local buffer first.
- X44-0072-05: the other size switches with an unreachable default in the emulator (`hvmemul_rep_stos` CASE list, RMW helpers) take sizes the decoder already limits to 1/2/4/8.
- X44-0073-01 / X44-0074-01: `pv_emulate_privileged_op()` and `pv_ro_page_fault()` set `cpu_policy` and `addr_size` (emul-priv-op.c:1372 and 1391, ro-page-fault.c:419-430). The XSA-551 fix also covers their L+D/B code-segment case and the PV32-only gate path, so nothing remains outside the XSA.
- X44-0073-02: other `ByteOp | DstReg` instructions with a wider destination, MOVZX and MOVSX, recompute the destination register explicitly. Only CRC32B misses it.
- X44-0073-04: MOV DR rejects LOCK outright (decode.c:789-791). The register-index helpers in the query hits (`vmx_get_reg`, `svm_get_reg`, `pv_get_reg`) are not fed by this decode.
- X44-0073-05: no other state check runs after `x86emul_decode()`'s memset.
- X44-0074-02: the same line covers VEX (C4/C5), XOP (8F) and EVEX (62). No separate decode site exists.
- X44-0074-03: `copy_VEX()` (x86_emulate.c:67-78) forces vvvv bit 3 the same way, and VEX has no V' bit, so only EVEX is affected.
- X44-0075-01 / X44-0077-01: every `struct x86_emulate_ops` table under xen/arch/x86 was listed. The ones without FPU hooks are `ptwr_emulate_ops` (the lead), V-008-01, V-008-02 and V-008-03, plus the decode-only table in `x86_decode_insn()`, which never executes. `priv_op_ops` admits no x87 opcode (emul-priv-op.c:1257-1305).
- X44-0075-02: every other `emulate_fpu_insn_memdst()` use targets a real memory form (D9 /7 FNSTCW, DD /7 FNSTSW m16 and the store cases), whose ModRM reg field is the right opcode extension. Only the register-form DF E0 reuses it wrongly.
- X44-0075-03: `x86_emul_rmw()` is X44-0079-01 (same as X44-0078-02).
- X44-0075-04: FNSAVE/FNSTENV go through `hvmemul_blk()`, which maps the guest page before the helper runs and returns UNHANDLEABLE for anything it cannot map (emulate.c:1605-1611). They are never retried after executing, so only the 80-bit `ops->write()` path lacks backout.
