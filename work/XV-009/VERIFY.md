VERDICT X44-0078-01: duplicate XSA-542 (CVE-2026-142563; staging 6cae305818, stable-4.19 4f277b418b; tracker 11327-06 / XEN-419-W22-04)
VERDICT X44-0078-02: needs-lab
VERDICT X44-0078-03: needs-lab
VERDICT X44-0078-04: code-note
VERDICT X44-0078-05: code-note
VERDICT X44-0078-06: code-note
VERDICT X44-0078-07: code-note
VERDICT X44-0078-08: duplicate tracker advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md (patch 0006; upstream staging 867580e850)
VERDICT X44-0078-09: code-note
VERDICT X44-0078-10: code-note
VERDICT X44-0078-11: code-note
VERDICT X44-0078-12: code-note
VERDICT X44-0079-01: duplicate X44-0078-02
VERDICT X44-0270-01: duplicate XV-003 V-003-03 (variant of XF44-0026 X44-0026-01)
VERDICT X44-0322-01: needs-lab

Six lanes raised no leads (no `## LEAD` lines in `FINDINGS.md`): `XF44-0080` (`X44-0080`), `XF44-0081` (`X44-0081`), `XF44-0082` (`X44-0082`), `XF44-0083` (`X44-0083`), `XF44-0269` (`X44-0269`), and `XF44-0274` (`X44-0274`).

# XV-009: independent review of the leads from XF44-0078..0083, 0269, 0270, 0274, and 0322

Reviewer model note: All ten finder lanes (`XF44-0078`..`0083`, `XF44-0269`, `XF44-0270`, `XF44-0274`, `XF44-0322`) ran on `ai-gateway/gemini/gemini-4-neon` for every assistant message. This verifier lane started on `anthropic/claude-opus-5-5` (setup, transcript model audit, and initial inspection of `X44-0078-01` FPU/CR0.TS paths) until Anthropic cyber safeguards stopped the turn; refusal fallback then completed the source review of all 15 leads, variant searches, clean-row spot checks, ledger checks, and deliverables on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`). Because the fallback ran on the same model family as the finders, any lead forwarded to lab runs, patches, or upstream reports still needs cross-family sign-off. Source review only; no tests or demonstration code were written or run.

Trees checked: `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches), `/srv/lanes/xenwave/trees/r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, 84 patches), and `QubesOS/xen` `dev-qubes` `119f9b8f47` on `aws`. Line numbers refer to `r44` unless stated otherwise.

## Qubes configuration baseline used for reachability

- `trees/r44/xen/.config` and `trees/r43/xen/.config` (identical): `CONFIG_HVM=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_HVM_FEP is not set`, `CONFIG_CORE_PARKING=y`, `CONFIG_SPECULATIVE_HARDEN_{ARRAY,BRANCH,GUEST_ACCESS,LOCK}=y`, `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`), `# CONFIG_DEBUG is not set` (`NDEBUG` defined), `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`.
- Default Qubes domains: AppVMs are PVH (2 vCPUs); `sys-net`, `sys-usb`, and HVM qubes run HVM (2 vCPUs) with a PV64 Linux stub domain (1 vCPU); `qubes-vmm-xen/xen.spec.in` adds `smt=off` to boot entries; `qubes-core-admin/templates/libvirt/xen.xml` uses `<cpu mode='host-passthrough'>` with `vmx`/`svm` disabled and `invtsc` required.

---

## X44-0078-01 | xen/arch/x86/x86_emulate/x86_emulate.c:7367 | vcvtps2ph executes stmxcsr/stub/ldmxcsr without get_fpu()

VERDICT X44-0078-01: duplicate XSA-542 (CVE-2026-142563; staging 6cae305818, stable-4.19 4f277b418b; tracker 11327-06 / XEN-419-W22-04)

- **Reach:** Both HVM/PVH guests (via `_hvm_emulate_one()` -> `x86_emulate()`) and PV64 domains (via `pv_ro_page_fault()` -> `ptwr_do_page_fault()` -> `x86_emulate(ctxt, &ptwr_emulate_ops)` at `xen/arch/x86/pv/ro-page-fault.c:268-288`, where `ptwr_emulate_ops.validate` is `pv_emul_is_mem_write()`, `ext0f3a_table[0x1d].to_mem == 1` sets `DstMem`, and `ptwr_emulate_ops.get_fpu` is `NULL`). `F16C` (`cpufeatureset.h:141`, `/*A */`) and `AVX512F` (`cpufeatureset.h:204`, `/*A */`) are exposed to both PV and HVM/PVH domains by default when present on the host.
- **Defect:** `case X86EMUL_OPC_VEX_66(0x0f3a, 0x1d)` and `case X86EMUL_OPC_EVEX_66(0x0f3a, 0x1d)` (`x86_emulate.c:7292-7385`) never call `get_fpu()`, skipping `x86emul_get_fpu()` (`345-426`), its `fail_if(!ops->get_fpu)` check (`353`), and guest `XCR0`/`CR4.OSXSAVE`/`CR0.EM`/`CR0.TS` validation. Line `7367` runs `invoke_stub("stmxcsr %[mxcsr]", ...)` where `stmxcsr` sits in the `pre` string before `INDIRECT_CALL` (`private.h:722-732`) outside `_ASM_EXTABLE(.Lret%=, .Lfix%=)`.
- **Effect:** In `r44`, Xen removed lazy FPU switching for HVM/PVH (`i387.c:185` executes `stts()` only for `is_pv_vcpu(v) && (v->arch.pv.ctrlreg[0] & X86_CR0_TS)`), so HVM/PVH runs with physical `CR0.TS == 0` (hitting `#UD` in the stub if guest `XCR0` lacks `YMM`/`ZMM`, or violating guest `CR0.TS`/`CR0.EM` isolation). For PV64, `do_fpu_taskswitch(1)` (`pv/misc-hypercalls.c:33-41`) and `vcpu_restore_fpu()` (`i387.c:185-186`) leave physical `CR0.TS == 1` across `do_page_fault()` -> `ptwr_do_page_fault()`; if a concurrent writer (another PV64 vCPU or an HVM domain sharing a foreign/grant-mapped code page with its PV64 stubdom) replaces a faulting integer PTE write with `vcvtps2ph` before `ptwr_emulated_insn_fetch()`, `stmxcsr` raises Ring-0 `#NM` with no extable entry -> `do_device_not_available()` (`traps.c:2032-2044`) calls `fatal_trap()` (host panic).
- **Newer code and earlier reports:** Still unpatched in `r43` (`x86_emulate.c:7397-7485`), `r44` (`7292-7385`), and `dev-qubes` `119f9b8f47` (`7356-7440`), because those trees predate or do not yet apply XSA-542. Already fixed upstream by **XSA-542 (`CVE-2026-142563`)** on 3 December 2026 (`xen.git` `staging` `6cae305818`, `stable-4.19` `4f277b418b`) and already recorded in our tracker under `11327-06` / `XEN-419-W22-04` (`advisories/retracted/RETRACTED-00f-HIGH-xen-ring-minus-1-guest-host-panics.md`, `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md`, `verification/adversarial-review/fourth-pass/w2-2-xen-pv-hvm-emul-result.json:142-168`).

---

## X44-0078-02 | xen/arch/x86/x86_emulate/x86_emulate.c:8392 | emulation_stub_failure formats NULL stub.func with %15ph when reached from x86emul_fpu or x86_emul_rmw

VERDICT X44-0078-02: needs-lab

- **Reach:** HVM and PVH guests reach `x86emul_fpu()` (`x86_emulate.c:2071-2076` -> `fpu.c:78-489`) and `x86_emul_rmw()` (`x86_emulate.c:8128-8138` -> `hvmemul_rmw()` -> `x86_emul_rmw()` at `x86_emulate.c:8488-8515,8615-8616`). PV64 callers cannot reach either helper (`ptwr_emulate_ops` and `priv_op_ops` leave `.get_fpu` and `.rmw` `NULL`). Reaching `x86_emulate.c:8392` requires a hardware exception other than `#MF` (`8379`) or `#XM` (`8381`) inside a stub invoked by `x86emul_fpu()` or `x86_emul_rmw()`.
- **Defect:** `x86_emulate()` initializes its local `struct x86_emulate_stub stub = {};` (`1275`, so `stub.func == NULL`). Neither legacy FPU instructions (`0x9b, 0xd8..0xdf`) nor VEX `cmp<cc>xadd` set `evex.opmsk`, so `x86_emulate()` never populates its own `stub`. Both `x86emul_fpu()` (`fpu.c:92,486-487`) and `x86_emul_rmw()` (`x86_emulate.c:8490,8615-8616`) allocate separate local `stub` variables, omit `put_stub(stub)` on `emulation_stub_failure:`, and return `X86EMUL_stub_failure`. Back in `x86_emulate()` (`8114-8115`, `8136-8137`), `emulation_stub_failure:` (`8387-8392`) executes `gprintk(XENLOG_INFO, "  stub: %"__stringify(MAX_INST_LEN)"ph\n", stub.func)` with `stub.func == NULL`. `vprintk_common()` (`xen/drivers/char/console.c:1013-1017`) disables IRQs, acquires `console_lock`, and runs `vsnprintf()` unconditionally *before* `printk_prefix_check()` filters `guest_loglvl`; `pointer()` `case 'h':` (`xen/common/vsprintf.c:337-377`) dereferences `hex_buffer[i]` with no NULL check.
- **Effect:** Any non-`#MF`/non-`#XM` stub exception returned by `x86emul_fpu()` or `x86_emul_rmw()` causes an immediate Ring-0 NULL-pointer dereference (`FATAL PAGE FAULT` at `CR2 = 0` with IRQs off and `console_lock` held), panicking the host instead of injecting `#UD` or calling `domain_crash()`. (The omitted `put_stub(stub)` on `#MF` in `fpu.c:486` does not leak a mapcache slot in HVM/PVH because `map_domain_page()` returns directmap VA for non-PV vCPUs and in `NDEBUG` builds at `domain_page.c:72-78`, making `unmap_domain_page()` return early at `176`.)
- **Trigger uncertainty (why `needs-lab`):** Source inspection found no guest-triggerable non-`#MF` exception in `x86emul_fpu()` on standard x86-64 CPUs (all emitted x87 opcodes are valid x87 encodings on Xen stack buffers with physical `CR0.TS == 0`; `#MF` exits at `8379`). For `rmw_cmpccxadd`, `X86_FEATURE_CMPCCXADD` is marked opt-in `/*a */` (`cpufeatureset.h:308`, off in Xen `hvm_def_cpu_policy`), and standard VEX rules ignore `s->vex.x == 0` copied at `8497` when `ModRM=0x11` has no SIB byte; firmware-enabled `MSR_TEST_CTRL.SPLITLOCK_DETECT` (`#AC` on a 64-byte cache-line-straddling guest RAM address) would trigger `8392`, though non-stub `COND_LOCK`/`xchg` paths in `x86_emul_rmw()` would already take an unhandled Ring-0 `#AC`.
- **Newer code and earlier reports:** Unfixed in `r44` (`8392`), `dev-qubes` `119f9b8f47` (`8456`), and `r43` (`8477`, `x86emul_fpu()` only; `r43` lacks `rmw_cmpccxadd`). No XSA covers it; tracker `w2-2-xen-pv-hvm-emul-result.json:196` noted only the skipped `put_stub(stub)` in `fpu.c:481`, missing the NULL dereference at `8392`. Sibling wave lanes `XF44-0075` (`X44-0075-03`) and `XF44-0079` (`X44-0079-01`) report the `fpu.c:486` and `x86_emul_rmw:8615` callers of this same sink.
- **What a lab check should observe:** Verify under Qubes libvirt (`<cpu mode='host-passthrough'>`) whether `vcpu_has_cmpccxadd()` is exposed on a `CMPCCXADD`-capable Intel host, and whether executing `rmw_cmpccxadd` with `s->vex.x == 0` (from a SIB-encoded guest instruction using index `r8..r15`) or with `MSR_TEST_CTRL.SPLITLOCK_DETECT=1` on a cache-line-straddling address raises a stub exception leading to `exception <nr> ... in emulation stub` followed by `FATAL PAGE FAULT` at `CR2=0` in `pointer()` (`vsprintf.c:377`).

---

## X44-0078-03 | xen/arch/x86/x86_emulate/x86_emulate.c:7208 | pextrb/pextrw/vpextrb/vpextrw write 1-2 bytes via write-only "=m" (dst.val) without zeroing dst.val before 4-byte GPR writeback

VERDICT X44-0078-03: needs-lab

- **Reach:** Any default 2-vCPU HVM or PVH qube on an `SSE4.1` (`cpufeatureset.h:131`, `/*A */`), `AVX`, or `AVX512BW` host reaching `x86_emulate()` with register-destination `pextrb`/`pextrw`/`vpextrb`/`vpextrw` (`0x0f3a 0x14/0x15` or `EVEX 0x0f 0xc5`, `x86_emulate.c:7179-7243`), e.g. via a 2-vCPU instruction-rewrite race on an MMIO exit (`hvmemul_validate` imposes no opcode restriction on MMIO emulation). No XSM privilege required.
- **Defect:** `dst` is zero-initialized at `1272` (`struct operand dst = { .reg = PTR_POISON };`), and for `dst.type == OP_REG`, operand decode at `1452` (`DstReg` for `EVEX 0x0f 0xc5`) or `1506` (`DstMem` for `0x0f3a 0x14/0x15`, where `ext0f3a_table[0x14..0x15].simd_size == simd_none`) loads `dst.val` from the guest's old GPR (`*(uint32_t *)dst.reg` or `*(uint64_t *)dst.reg`). At `pextr:` (`7188-7215`), `dst.val` is never zeroed before `invoke_stub("", "", "=m" (dst.val) : "a" (&dst.val))` (`7208`). The stub runs `pextrb` (1-byte store) or `pextrw` (2-byte store) to `(%rax)` (`&dst.val`), leaving bytes `1..3` (or `2..3`) untouched, while line `7212` sets `dst.bytes = 4` so line `8312` writes `*dst.reg = (uint32_t)dst.val`.
- **Effect:** Two distinct effects: (1) architecturally, upper bytes `1..3` / `2..3` of the destination GPR are not zero-extended as required by x86; (2) because line `7208` uses write-only `"=m" (dst.val)` instead of `"+m" (dst.val)`, the compiler is permitted to treat all 8 bytes of `dst.val` as overwritten without being read and dead-store-eliminate the earlier initialization/load of `dst.val` on the `pextr:` path, which would expose 2-3 bytes of uninitialized Xen Ring-0 stack memory to the unprivileged guest in `*dst.reg`. Whether GCC 14 `-O2` in the shipped Qubes build actually eliminates the prior store or leaves the guest's old GPR value in `dst.val` cannot be proved from C source alone.
- **Newer code and earlier reports:** Unfixed identically in `r43` (`x86_emulate.c:7293-7320`), `r44` (`7188-7215`), and `dev-qubes` `119f9b8f47` (`7252-7279`). No XSA or prior tracker entry covers it.
- **What a lab check should observe:** Inspect the compiled Qubes `xen-syms` disassembly of `x86_emulate()` around `pextr:` (`7208`) to determine whether the `dst.val` stack slot is initialized on the path to `7208` or holds dead/uninitialized Xen stack bytes, and verify in an isolated HVM/PVH test emulating `pextrb $0, %xmm0, %eax` with pre-populated `%eax = 0xffffffff` whether bits `31:8` return stale guest GPR bits or hypervisor stack bytes instead of `0`.

---

## X44-0078-04 | xen/arch/x86/x86_emulate/x86_emulate.c:8213 | Masked EVEX memory broadcast overwrites op_bytes before op_mask masking

VERDICT X44-0078-04: code-note

- **Reach:** Any HVM or PVH qube on an `AVX512F` host (`cpufeatureset.h:204`, `/*A */`) emulating an EVEX memory-broadcast instruction with non-zero opmask (`evex.brs == 1 && evex.opmsk != 0`) on MMIO or log-dirty memory (`x86_emulate.c:8209-8233`).
- **Defect:** Line `8210-8214` (`if ( evex.brs ) op_bytes = elem_bytes;`) executes before line `8215-8220` (`full = ~0ULL >> (64 - op_bytes / elem_bytes); op_mask &= full;`). Consequently `op_bytes / elem_bytes` is always `1`, `full` is `1`, and `op_mask &= 1` discards all mask bits above bit 0.
- **Effect:** Whenever bit 0 of `%k<n>` is `0` and any bit `>= 1` is `1`, `fault_suppression` jumps to `simd_no_mem:` (`8223-8224`), skipping `ops->read()` and executing the stub against `mmvalp`, which was deterministically filled with `0xaa` at line `1320` (`memset(mmvalp, 0xaa, sizeof(*mmvalp))`). No uninitialized Xen stack memory is leaked, and no host crash occurs; the defect corrupts only the calling guest's own vector register with `0xaa` fill bytes and suppresses `#PF` on the guest's memory operand.
- **Newer code and earlier reports:** Present identically in `r43` (`8295-8312`), `r44` (`8209-8225`), and `dev-qubes` `119f9b8f47` (`8273-8289`). No XSA or tracker entry.

---

## X44-0078-05 | xen/arch/x86/x86_emulate/x86_emulate.c:6203 | vpshldvw/vpshrdvw and vpshldw/vpshrdw fail to reject evex.brs on memory operands

VERDICT X44-0078-05: code-note

- **Reach:** Any 2-vCPU HVM or PVH qube on an `AVX512_VBMI2` host (`cpufeatureset.h:227`, `/*A */`) reaching `x86_emulate()` via an MMIO SMC race on `EVEX.66.0F38.W1 70/72` (`6201-6209`) or `EVEX.66.0F3A.W1 70/72` (`7654-7662`).
- **Defect:** 16-bit word VBMI2 concatenate shifts (`vpshldvw`/`vpshrdvw`/`vpshldw`/`vpshrdw`) do not support EVEX memory broadcast (`evex.brs == 1` is `#UD` on hardware). Neither case rejects `evex.brs`, and their fallthrough targets `avx512f_no_sae:` (`3547`) and `avx512f_imm8_no_sae:` (`5440`) only reject `ea.type != OP_MEM && evex.brs`.
- **Effect:** For `ea.type == OP_MEM && evex.brs == 1`, `x86_emulate()` initializes its local `stub` (`init_evex(stub)`, so `stub.func != NULL`), reads 2 bytes (`op_bytes = elem_bytes = 2`), and executes the invalid EVEX instruction in the stub (`8297`). The host CPU raises `#UD`, caught cleanly by `invoke_stub`'s extable -> `emulation_stub_failure:` (`8387-8394`), which emits rate-limited `gprintk` (`XENLOG_GUEST`, `lib.h:89-90`) console warnings and injects `#UD` into the calling guest before `done:` cleans up FPU and stub state. No crash, leak, or cross-domain impact.
- **Newer code and earlier reports:** Present identically in `r43` (`6193-6201`, `7759-7767`), `r44` (`6201-6209`, `7654-7662`), and `dev-qubes` `119f9b8f47` (`6255-6263`, `7718-7726`). No XSA or tracker entry.

---

## X44-0078-06 | xen/arch/x86/x86_emulate/x86_emulate.c:6797 | vsm3msg1/vsm3msg2 leave op_bytes=0 and fail EXPECT(op_bytes)

VERDICT X44-0078-06: code-note

- **Reach:** Any HVM or PVH qube on an `SM3`-capable host (`cpufeatureset.h:303`, `/*A */`) emulating `vsm3msg1` (`VEX.NP.0F38 0xda`) or `vsm3msg2` (`VEX.66.0F38 0xda`) on an MMIO operand (`6797-6801`).
- **Defect:** `ext0f38_table[0xda]` (`decode.c:441`) has `.simd_size = simd_other`, so `decode_0f38()` / `x86emul_decode()` (`decode.c:953,1922`) set `op_bytes = 0`. Unlike `vsm4key4`/`vsm4rnds4` directly below (`6807`: `op_bytes = 16 << vex.l;`), lines `6797-6801` jump to `simd_0f_ymm:` without assigning `op_bytes = 16`, unconditionally hitting `EXPECT(op_bytes)` at line `8169`.
- **Effect:** `EXPECT(p)` (`private.h:467-474`) runs `ASSERT_UNREACHABLE(); goto unhandleable;`. Under Qubes defaults (`# CONFIG_DEBUG is not set`, `NDEBUG` defined), `ASSERT_UNREACHABLE()` is compiled out and `x86_emulate()` returns `X86EMUL_UNHANDLEABLE`, affecting only the calling guest (in debug builds with `CONFIG_DEBUG=y`, it panics the host via `ASSERT_UNREACHABLE()`).
- **Newer code and earlier reports:** Present identically in `r43` (`6912-6916`), `r44` (`6797-6801`), and `dev-qubes` `119f9b8f47` (`6861-6865`). No XSA or tracker entry.

---

## X44-0078-07 | xen/arch/x86/x86_emulate/x86_emulate.c:7895 | vbitrev leaves elem_bytes=4 instead of 1 with masked memory fault suppression

VERDICT X44-0078-07: code-note

- **Reach:** Requires a host CPU with AMD `AVX512_BMM` and non-default guest CPU policy exposing `AVX512_BMM` (`cpufeatureset.h:336` marks it opt-in `/*a */`, not exposed by default), emulating `EVEX.NP.MAP6.W0 81` (`7895-7900`) with `evex.opmsk != 0` on a memory operand.
- **Defect:** `VBITREVB` operates on 1-byte elements, but `decode.c:1577` sets `s->fp16 = true` only for `evex.pfx == vex_66`, so line `1313` leaves `elem_bytes = 2 << (1 + 0) = 4`. Lines `7895-7900` permit `evex.opmsk != 0` without overriding `elem_bytes = 1`.
- **Effect:** At `8218-8231`, `op_mask` is truncated to `op_bytes / 4` (4/8/16 bits instead of 16/32/64) and `first_byte`/`op_bytes` are multiplied by 4. Because `op_mask` is masked by `full` (max bit `(orig_op_bytes / 4) - 1`), `first_byte + op_bytes` never exceeds `orig_op_bytes <= 64 == sizeof(*mmvalp)`, so `(void *)mmvalp + first_byte` never overflows the stack buffer. Only the calling guest's memory access range and vector result are corrupted (or `0xaa` fill bytes from `1320` are used when low mask bits are zero).
- **Newer code and earlier reports:** Present in `r44` (`7895-7900`) and `dev-qubes` `119f9b8f47` (`7959-7964`); absent in `r43` (added in Xen 4.22). No XSA or tracker entry.

---

## X44-0078-08 | xen/arch/x86/x86_emulate/x86_emulate.c:3223 | femms executes raw host asm without get_fpu(X86EMUL_FPU_mmx)

VERDICT X44-0078-08: duplicate tracker advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md (patch 0006; upstream staging 867580e850)

- **Reach:** HVM/PVH guests only (`ptwr_emulate_ops` and `priv_op_ops` reject `0x0f 0x0e`), on legacy pre-Bulldozer AMD CPUs supporting `3DNOW` (`cpufeatureset.h:154`, `/*A */`; absent on all Intel and AMD Zen CPUs).
- **Defect:** `case X86EMUL_OPC(0x0f, 0x0e)` (`3221-3224`) runs `asm volatile ( "femms" );` without calling `get_fpu(X86EMUL_FPU_mmx)` (unlike `emms` at `4810` and `3DNow!` at `3234`).
- **Effect:** Skips guest `CR0.EM`/`CR0.TS` checks (`#UD`/`#NM`). In `r44`, HVM/PVH eager FPU keeps physical `CR0.TS == 0` (`i387.c:185`), so it cannot trigger Ring-0 `#NM` there (unlike `r43` on legacy AMD hosts with lazy FPU).
- **Newer code and earlier reports:** Present in `r43` (`3186-3189`), `r44` (`3221-3224`), and `dev-qubes` `119f9b8f47` (`3273-3276`). Already recorded in our tracker in `advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md` (patch `0006` / `saturation/s1-xen-boot/0006`) and fixed upstream in `xen.git` `staging` commit `867580e850` ("x86emul: add get_fpu() to FEMMS handling", 9 December 2026, non-XSA; see `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md`).

---

## X44-0078-09 | xen/arch/x86/x86_emulate/x86_emulate.c:3177 | 64-bit sysret copies r11 to eflags without masking reserved MBZ bits or setting X86_EFLAGS_MBS

VERDICT X44-0078-09: code-note

- **Reach:** Any 2-vCPU 64-bit HVM or PVH qube (`SYSCALL` is `/*A */`, `cpufeatureset.h:146`) racing an MMIO exit at CPL 0 with 64-bit `sysret` (`0x48 0x0f 0x07`, `3117-3193`).
- **Defect:** Line `3177` assigns `_regs.eflags = _regs.r11 & ~(X86_EFLAGS_RF | X86_EFLAGS_VM);`, omitting `EFLAGS_MODIFIABLE` masking of reserved MBZ bits (`3, 5, 15, 22..31`) and `| X86_EFLAGS_MBS` (unlike `popf` at `2156-2158` and `iret` at `2439-2441`).
- **Effect:** On Intel VMX, `vmx.c:5030` writes `regs->rflags | X86_EFLAGS_MBS` to `GUEST_RFLAGS` without masking reserved MBZ bits, causing `EXIT_REASON_INVALID_GUEST_STATE` -> `vmx_failed_vmentry()` (`vmx.c:3961-4011`) -> `domain_crash(curr->domain)`. Effect stays strictly within the calling guest domain (self-crash); zero host or cross-domain impact.
- **Newer code and earlier reports:** Present identically in `r43` (`3142`), `r44` (`3177`), and `dev-qubes` `119f9b8f47` (`3229`). No XSA or tracker entry.

---

## X44-0078-10 | xen/arch/x86/x86_emulate/x86_emulate.c:5923 | VEX/EVEX vmovntdqa rewrites b=0x6f while keeping ext=ext_0f38, skipping alignment #GP(0)

VERDICT X44-0078-10: code-note

- **Reach:** Any HVM or PVH qube on an `AVX`/`AVX2`/`AVX512F` host (`/*A */`) emulating unaligned VEX or EVEX `vmovntdqa` (`5919-5941`).
- **Defect:** Lines `5923,5928` (VEX) and `5939-5940` (EVEX) rewrite `b = 0x6f` and `vex.opcx`/`evex.opcx = vex_0f` to reuse `movdqa`/`vmovdqa`, but leave `ext` (`state->ext`) as `ext_0f38`. In the common alignment check (`8188-8207`), line `8191` takes the `:` branch (`ext != ext_0f38 || b != 0x2a`), which evaluates `true` because `b == 0x6f != 0x2a`, setting `mxcsr = MXCSR_MM` and skipping `is_aligned()` (`8204-8207`).
- **Effect:** Unaligned VEX/EVEX `vmovntdqa` succeeds instead of raising `#GP(0)` to the guest. Because `mmvalp` is 64-byte aligned (`1276: DECLARE_ALIGNED(mmval_t, mmval)`), the host `vmovdqa`/`vmovdqa32` stub does not fault. Functional guest emulation inaccuracy only; zero host impact.
- **Newer code and earlier reports:** Present identically in `r43` (`5901-5923`, `8274-8293`), `r44` (`5919-5941`, `8188-8207`), and `dev-qubes` `119f9b8f47` (`5971-5993`, `8253-8267`). No XSA or tracker entry.

---

## X44-0078-11 | xen/arch/x86/x86_emulate/x86_emulate.c:6189 | vpexpand/vpcompress with zero op_mask set op_bytes=0 and fail EXPECT(op_bytes)

VERDICT X44-0078-11: code-note

- **Reach:** Any HVM or PVH qube on an `AVX512F`/`AVX512_VBMI2` host (`/*A */`) emulating `v{,p}{expand,compress}*` (`6165-6193`) with a zero opmask register (`%k<n> == 0`, `evex.opmsk != 0`) on an MMIO operand.
- **Defect:** When `n = hweight64(op_mask)` is `0`, line `6189` sets `op_bytes = n * elem_bytes` (`0`) unconditionally, hitting `EXPECT(op_bytes)` at line `8169`.
- **Effect:** Under Qubes release builds (`# CONFIG_DEBUG is not set`, `NDEBUG`), `EXPECT()` (`private.h:467-474`) jumps to `unhandleable:` and returns `X86EMUL_UNHANDLEABLE` (affecting only the calling guest; `CONFIG_DEBUG=y` builds hit `ASSERT_UNREACHABLE()`).
- **Newer code and earlier reports:** Present in `r43` (`6180-6185`) and `r44` (`6187-6191`), but **already fixed in `dev-qubes` `119f9b8f47`** (`6240-6246`) by upstream commit `cf90c8a48af2` ("x86emul: V{,P}{COMPRESS,EXPAND}* can (wrongly) trigger assertion", 20 July 2026). No XSA or tracker entry.

---

## X44-0078-12 | xen/arch/x86/x86_emulate/x86_emulate.c:2464 | aam overwrites _regs.al before dividing to compute _regs.ah

VERDICT X44-0078-12: code-note

- **Reach:** Any 16-bit or 32-bit HVM guest (e.g., real-mode BIOS or 32-bit HVM qube; `#UD` in 64-bit mode via `not_64bit`) emulating `aam` (`0xd4`, `2456-2471`).
- **Defect:** Line `2464` executes `_regs.al = _regs.al % n;` before line `2465` executes `_regs.ah = _regs.al / n;`, so `_regs.ah` is always computed from a remainder `< n` and yields `0`.
- **Effect:** Pure functional arithmetic bug inside the calling guest; zero host or cross-domain impact.
- **Newer code and earlier reports:** Present in `r43` (`2458-2459`) and `r44` (`2464-2465`), but **already fixed in `dev-qubes` `119f9b8f47`** (`2515-2516`) by upstream commit `4c1aba82cff9` ("x86emul: Fix AAM emulation AH output", 24 September 2026). No XSA or tracker entry.

---

## X44-0079-01 | xen/arch/x86/x86_emulate/x86_emulate.c:8615 | rmw_cmpccxadd stub-failure path skips put_stub() and returns into x86_emulate() with NULL stub.func

VERDICT X44-0079-01: duplicate X44-0078-02

- **Reach, defect, and effect:** This is the `x86_emul_rmw()` half (`8488-8515, 8615-8616`) of the exact same Ring-0 NULL-pointer dereference defect recorded in `X44-0078-02` (`x86_emulate.c:8392`, `needs-lab`). On an exception inside `rmw_cmpccxadd`'s `invoke_stub()`, `x86_emul_rmw()` jumps to `emulation_stub_failure:` (`8615`), returns `X86EMUL_stub_failure` without calling `put_stub(stub)` (a no-op on HVM/PVH directmap per `domain_page.c:72-78,176`), and `x86_emulate()` (`8136-8137 -> 8392`) dereferences its own `NULL` `stub.func` in `gprintk("%15ph")` -> `vsprintf.c:377`. Marking `duplicate X44-0078-02` avoids double-counting the same sink while preserving the `rmw_cmpccxadd` trigger analysis in `X44-0078-02`.
- **Newer code and earlier reports:** Present in `r44` (`8615-8616`) and `dev-qubes` `119f9b8f47` (`8679-8680`); **absent in `r43`** (which predates commit `3d65f1c072` adding `rmw_cmpccxadd`).

---

## X44-0270-01 | xen/arch/x86/cpu/mcheck/mce_intel.c:1010 | Missing array_index_nospec() in vmce_intel_wrmsr() and vmce_intel_rdmsr()

VERDICT X44-0270-01: duplicate XV-003 V-003-03 (variant of XF44-0026 X44-0026-01)

- **Reach, defect, and effect:** On Intel hosts, any HVM, PVH, or PV64 stub-domain guest executing `WRMSR` or `RDMSR` for `0x280..0x29f` (`MSR_IA32_MCx_CTL2(0..31)`) reaches `vmce_wrmsr()`/`vmce_rdmsr()` -> `mce_vendor_bank_msr()` (`mce.h:142-144`) -> `bank_mce_{wr,rd}msr()` -> `vmce_intel_{wr,rd}msr()` (`mce_intel.c:1006-1049`). Both functions compute `bank = msr - MSR_IA32_MC0_CTL2` (`0..31`), check `if ( bank < GUEST_MC_BANK_NUM )` (`2`) without `array_index_nospec()`, and index `v->arch.vmce.bank[bank].mci_ctl2`, despite `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Architecturally bounded (no architectural OOB). Note for completeness: `XV-003` (`V-003-03`) assumed the speculative access stayed inside `struct vcpu`, whereas `bank` in `2..31` indexes `+88..+1016` bytes past `&v->arch.vmce.bank[0]`, which with `# CONFIG_SHADOW_PAGING is not set` may extend past `struct vcpu` into adjacent heap memory (still requiring double branch misprediction across `mce_vendor_bank_msr` and `bank < 2` plus an unverified downstream transient gadget).
- **Newer code and earlier reports:** Identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. Already verified and recorded verbatim at `xen/arch/x86/cpu/mcheck/mce_intel.c:1010` in **`XV-003/VARIANTS.md` (`V-003-03`, `code-note`)** as a variant of `XF44-0026` (`X44-0026-01`).

---

## X44-0322-01 | xen/arch/x86/cpu/amd.c:700 | amd_init_ssbd() writes core-shared MSR_AMD64_LS_CFG without ssbd_ls_cfg lock or count check during runtime CPU online

VERDICT X44-0322-01: needs-lab

- **Reach:** Two concurrent paths on SMT siblings of the same physical core on AMD Family 17h Zen 1/Zen+ (or Hygon Family 18h via `hygon.c:40`, `V-009-02`) lacking `X86_FEATURE_AMD_SSBD` (`MSR_SPEC_CTRL.SSBD`), with default `opt_ssbd == false`:
  1. An untrusted HVM or PVH qube on sibling 0 controls `MSR_VIRT_SPEC_CTRL` bit 2 (`SPEC_CTRL_SSBD`, `msr.c:635-657`) -> `amd_set_legacy_ssbd()` (`amd.c:784-804`) -> `core_set_legacy_ssbd()` (`amd.c:758-782`), which serializes access to core-shared `MSR_AMD64_LS_CFG` bit 10 via `ssbd_ls_cfg[core].lock` and `status->count` and asserts `BUG_ON(!set_legacy_ssbd(c, enable))` (`amd.c:780`).
  2. Dom0 initiates runtime CPU online of sibling 1 via `XENPF_cpu_online` (`platform_hypercall.c:734-752` -> `cpu_up_helper` at `smp.c:421-442`), `XEN_SYSCTL_cpu_hotplug` (`sysctl.c:126,150`), or `XENPF_core_parking` (`core_parking.c:201`). Under Qubes defaults, `smt=off` is passed on the Xen command line and those hypercalls require `XSM_PRIV` (dom0), so sibling 1 is offline during normal unattended operation; however, `cpu_up_helper()` (`smp.c:424-439`) runs `cpu_up(cpu)` to completion *before* checking `!opt_smt` and re-offlining the sibling with `-EPERM`, and `cpu_up()` (`xen/common/cpu.c:151-180`) does not pause domains before `start_secondary()` -> `identify_cpu()` -> `init_amd()` (`amd.c:1113`) -> `amd_init_ssbd()` (`amd.c:700`).
- **Defect:** `amd_init_ssbd()` (`amd.c:685-706`) calls `set_legacy_ssbd(c, opt_ssbd)` directly without locking `ssbd_ls_cfg[core].lock` and without checking `status->count`, and `init_amd()` calls it at line `1113` before `amd_get_topology()` at line `1221` computes `phys_proc_id`/`cpu_core_id`. `set_legacy_ssbd()` (`amd.c:667-679`) does an unlocked RMW of `MSR_AMD64_LS_CFG` followed by a read-back verification `(val & mask) != (enable * mask)`.
- **Effect:** (1) Deterministic loss of hardware SSBD and refcount desync: if sibling 0 has `SSBD=1` (`status->count == 1`), sibling 1's `amd_init_ssbd()` clears `MSR_AMD64_LS_CFG[10]` to `0` while `status->count` remains `1` and `per_cpu(legacy_ssbd, sib0)` stays `true` (so subsequent SSBD requests on either sibling skip setting the hardware bit until `count` drops to `0`). (2) Host crash via `BUG_ON` or `panic`: if the guest on sibling 0 toggles `MSR_VIRT_SPEC_CTRL.SSBD` concurrently with sibling 1's `amd_init_ssbd()`, the read-back check in `set_legacy_ssbd()` fails on sibling 0 (`BUG_ON(!set_legacy_ssbd(c, enable))` at `amd.c:780`) or on sibling 1 (`panic("CPU feature mismatch: no legacy SSBD\n")` at `amd.c:703`).
- **Newer code and earlier reports:** Identical in `r43` (`amd.c:688-839`), `r44` (`653-804`), and `dev-qubes` `119f9b8f47` (`685-706`). `XSA-431` (`eda98ea870`) added `this_cpu(legacy_ssbd)` but did not touch `amd_init_ssbd()`. No XSA or prior tracker entry covers this race.
- **What a lab check should observe:** On an AMD Family 17h Zen 1/Zen+ host lacking `AMD_SSBD` (`opt_ssbd=0`) with an HVM/PVH guest on thread 0 of core K setting `MSR_VIRT_SPEC_CTRL = SPEC_CTRL_SSBD`, have dom0 online thread 1 of core K (via `XENPF_cpu_online` or `xen-hptool smt-enable`) and observe `MSR_AMD64_LS_CFG[10]` cleared to `0` while `status->count == 1`; repeating while the guest alternates `MSR_VIRT_SPEC_CTRL` between `0` and `SPEC_CTRL_SSBD` should trigger the `BUG_ON` at `amd.c:780` or `panic("CPU feature mismatch: no legacy SSBD\n")` at `amd.c:703`.
