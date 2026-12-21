VERDICT X44-0078-01: duplicate XSA-542 (tracker 11327-06 in advisories/retracted/RETRACTED-00f item 4 and advisories/WORKAROUNDS.md 0D; neither the r44 nor the r43 tree carries xsa542.patch)
VERDICT X44-0078-02: code-note
VERDICT X44-0078-03: code-note
VERDICT X44-0078-04: code-note
VERDICT X44-0078-05: code-note
VERDICT X44-0078-06: code-note
VERDICT X44-0078-07: code-note
VERDICT X44-0078-08: duplicate tracker advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md item 0006 (S1B-03; my reading for r44: code-note)
VERDICT X44-0078-09: code-note
VERDICT X44-0078-10: code-note
VERDICT X44-0078-11: code-note (fixed upstream by cf90c8a48a, in dev-qubes; r44 and r43 lack it)
VERDICT X44-0078-12: code-note (fixed upstream by 4c1aba82cf, in dev-qubes; r44 and r43 lack it)
VERDICT X44-0079-01: duplicate X44-0078-02 (same NULL stub pointer, reached from the rmw helper that X44-0078-02 names; my reading: code-note)
VERDICT X44-0270-01: duplicate V-003-03 (XV-003 VARIANTS.md, code-note; also listed under X44-0026-01 in XF44-0026; my reading: code-note)
VERDICT X44-0322-01: code-note

# XV-009B: second review of the leads in X44-0078, -0079, -0080, -0081, -0082, -0083, -0269, -0270, -0274 and -0322

None of the 15 leads needs a lab test. Under Qubes defaults, every defect either stays inside the guest that triggers it or is reachable only through a dom0 action or a non-default CPUID policy. Two of them are already public upstream: XSA-542 for vcvtps2ph, and Jan Beulich's femms fix `867580e` (recorded in tracker advisory 37). Neither fix is in the r44 or r43 tree.

This is source review only, with no tests. Line numbers are r44 (Xen 4.22.0 with the qubes-vmm-xen `main` queue) unless marked otherwise. Newer code is `/srv/qubes-lab/repos/xen` on the lab host at dev-qubes `119f9b8f47` (22 Nov 2026), which is older than XSA-542 (3 Dec). Six of the ten lanes (XF44-0080, -0081, -0082, -0083, -0269, -0274) reported no lead. Their ledgers are covered in SPOTCHECK.tsv and SUMMARY.md.

Two facts of r44 decide several reach questions. First, FPU state is switched fully eagerly; `i387.c` and `spec_ctrl.c` have no lazy mode left. Hardware CR0.TS is set in Xen only for a PV vCPU whose own virtual TS is set (`i387.c:184-186`, `pv/misc-hypercalls.c:37-41`). Second, `hvmemul_get_fpu()` (`hvm/emulate.c:2513-2546`) accepts every type and does real work only for x87. r43 (4.19.6) still has lazy switching (`spec_ctrl.c:64`, `i387.c:311`), which matters for femms.

## X44-0078-01 | x86_emulate.c:7292-7385 | vcvtps2ph runs its stub without get_fpu()

The VEX and EVEX vcvtps2ph case is the only SIMD case that runs its stub without `get_fpu()`. So none of the checks in `x86emul_get_fpu()` (`345-426`) run: the missing-hook check, XCR0, CR4.OSXSAVE, CR0.EM and CR0.TS.

HVM and PVH: host TS is clear and the stub works on the guest's own live registers. The guest sees the instruction emulated where its own CR0.TS or CR4.OSXSAVE would have raised #NM or #UD. If its XCR0 lacks the YMM or ZMM state, the stub raises #UD, and `emulation_stub_failure` passes that on as #UD (`8393-8394`). Guest-internal.

PV: ptwr and mmio_ro emulation (`pv/ro-page-fault.c:259-265`, `374-386`) have no `get_fpu` hook, so every other SIMD store is refused there and the #PF goes back to the guest. vcvtps2ph with a memory destination passes `pv_emul_is_mem_write()` (decode.c:479 and 1799, util.c:117-127) and runs. When the vCPU has set its virtual CR0.TS, the `stmxcsr` that `invoke_stub()` runs before the stub call (`7367`) sits outside the stub's exception-table entry (`private.h:718-739`). That #NM in hypervisor mode has no fixup and ends in `fatal_trap()` (`traps.c:2026-2045`). Hardware raises #NM before the write fault when the guest itself executes vcvtps2ph with TS set, so this path needs the bytes at RIP to change between the fault and the emulator's fetch. The Qubes PV domains are dom0 and single-vCPU stub domains (`tools/libs/light/libxl_dm.c:2085`).

Newer code and earlier reports: XSA-542 (CVE-2026-142563, "x86: VCVTPS2PH used by a guest to crash Xen", 3 Dec 2026) adds `get_fpu(X86EMUL_FPU_zmm)` and `get_fpu(X86EMUL_FPU_ymm)` at exactly these two branches. That also closes the PV path, because `x86emul_get_fpu()` fails on the missing hook before `stmxcsr`. dev-qubes still lacks the call (`7356`), and so does r43 (`7397`). Neither `meta/r44/patches.tsv` nor `meta/r43/patches.tsv` lists xsa542. The tracker already has it as 11327-06 and in WORKAROUNDS 0D, which says Qubes OS 4.3 hadn't shipped the fix on 15 Dec.

## X44-0078-02 | x86_emulate.c:8391-8392 | the stub-failure log prints a NULL stub pointer when a helper's stub faulted

`emulation_stub_failure` prints `stub.func` with `%15ph`. That is `x86_emulate()`'s own local `stub` (`1275`): `func` aliases `addr` (`x86_emulate.h:661-672`), and only `get_stub()` sets it (`private.h:688-702`). When the jump comes from a helper (`dispatch_from_helper` at `8104-8116` for `x86emul_fpu()`, or `ops->rmw` at `8133-8137`), the helper used its own local stub (`fpu.c:92`, `8490`). So `x86_emulate()`'s `stub.addr` is still 0 unless the EVEX opmask fetch (`1390-1411`) ran, and it can't for x87 or VEX cmpccxadd. The `%ph` code (`vsprintf.c:337-383`) reads `hex_buffer[0..14]` without a NULL check, and `vprintk_common()` formats before it checks the log level (`console.c:1017`, `1025`). Xen would take a page fault on address 0.

Reach: only stub faults other than #MF and #XM get past `8379-8386`. `fpu.c` puts only valid x87 register forms into stubs and rejects reserved forms with #UD before any stub (`fpu.c:171`, `247`, `276`, `350`, `417`, `448`). It calls `get_fpu()` first and points memory forms at Xen's own buffers, so the realistic stub fault there is #MF, which leaves at `8379-8380`. The rmw path needs CMPCCXADD, which is max-policy only (`cpufeatureset.h:308`, `a`). A default guest gets #UD from `host_and_vcpu_must_have()` before any stub. So no value a guest can choose under Qubes defaults reaches the NULL read. It takes a toolstack decision to expose CMPCCXADD, and then a fault inside that stub, which I found no way to cause.

Side defect: `fpu.c:486-487` and `8615-8616` return without `put_stub()`. In a release build `map_domain_page()` of the directmap stub page takes no mapcache slot (`domain_page.c:71-78`), so nothing leaks. The same in r43 and dev-qubes (`8442-8456`). Earlier report: X44-0075-03 (XF44-0075) is the same defect seen from `fpu.c`, and XV-008 recorded it as a duplicate of this lead.

## X44-0078-03 | x86_emulate.c:7208 | pextrb/pextrw to a register keep stale upper bits

0f3a 0x14-0x17 are `simd_none` and `to_mem` (`decode.c:471-474`, `1799`), so the DstMem setup (`1490-1509`) runs for a register destination and loads the old register into `dst.val`. `op_bytes` is 4, because `decode.c:1843-1850` keeps a mandatory 66 prefix from shrinking it, or 8 with REX.W or VEX.W. The stub then stores 1 byte (pextrb) or 2 bytes (pextrw) at `&dst.val`, and `dst.bytes = 4` (`7212`) writes back `(uint32_t)dst.val`. Bits 8-31 (pextrb) or 16-31 (pextrw) keep the old register's bits instead of being zero. EVEX 0f c5 (`7232-7240`) gets the same result through DstReg (`1448-1453`).

Reach: the register forms have no memory operand, so native execution never exits to the emulator. Only a guest that rewrites its own code bytes between an MMIO exit and the fetch gets here. That race works on Intel. With AMD decode assists, Xen mostly uses the bytes the CPU fetched (`svm.c:2977`, `hvm/emulate.c:2976`). The effect is a wrong value in that guest's register. The reviewer's idea that `"=m"` lets GCC drop the earlier store, leaking Xen stack bytes, would need the store at `1504-1507` to be dead. It isn't: every other opcode path reads it. The same in r43 (`7293`) and dev-qubes (`7252`).

## X44-0078-04 | x86_emulate.c:8213 | a masked embedded broadcast with mask bit 0 clear skips the memory read

With EVEX.b on a memory source, the SIMD tail sets `op_bytes = elem_bytes` (`8213`) before it computes `full = ~0ULL >> (64 - op_bytes / elem_bytes)` (`8218`). So `full` is 1, and `op_mask &= full` keeps only mask bit 0. With fault suppression on (set at `1410` whenever the opmask was fetched), a mask with bit 0 clear and some higher bit set becomes 0, and the code goes to `simd_no_mem` (`8223-8224`). The element is never read, and the stub (`8297`) broadcasts the 0xaa fill from `1320` into the lanes the guest's mask selects. Explicit broadcasts fold the mask first for exactly this reason (`avx512_broadcast`, `5843-5857`: "A source element gets read whenever any of its respective destination elements' mask bits is set").

Reach: native, no race. The CPU reads the element for any set lane, so an AVX-512 instruction with `{1toN}` and such a mask on an MMIO address exits to the emulator. The effect is wrong values in that guest's register, plus a skipped read of its own MMIO. The same in r43 (`8298`) and dev-qubes (`8276`).

## X44-0078-05 | x86_emulate.c:6203 | word-element VBMI2 shifts accept EVEX.b on a memory operand

vpshldvw and vpshrdvw (0f38 0x70/0x72, `6201-6209`) and vpshldw and vpshrdw (0f3a 0x70/0x72, `7654-7662`) reject only `!evex.w`. They then go to `avx512f_no_sae` (`3545-3549`) or `avx512f_imm8_no_sae` (`5438-5442`), which reject EVEX.b only for register operands. Word-element forms have no broadcast, and every other byte- or word-element case rejects `evex.brs` itself (see VARIANTS.md). The stub then holds an encoding the CPU rejects with #UD. The stub fixup leads to `emulation_stub_failure`, two `gprintk` lines and #UD for the guest (`8387-8394`). Before that, the tail reads `elem_bytes` bytes of the guest's MMIO operand (`8213`, `8250`).

Reach: native execution raises #UD before any memory access, so only a guest racing its own code bytes gets here. The effect is a spurious read of its own MMIO and two guest log lines; the guest still gets #UD. The same in r43 (`6193`) and dev-qubes (`6255`).

## X44-0078-06 | x86_emulate.c:6797 | vsm3msg1/vsm3msg2 never set op_bytes, so emulating them always fails

`6797-6801` goes to `simd_0f_ymm` without setting `op_bytes`. 0f38 0xda is `simd_other` (`decode.c:441`), and both `decode_0f38()` and the operand-size switch leave `op_bytes` at 0 for it (`decode.c:909`, `1921-1922`). The sm4 cases next to it set `op_bytes = 16 << vex.l` (`6807`), as every other case that reaches the tail does (VARIANTS.md). So `EXPECT(op_bytes)` at `8169` fails every time. In a release build `ASSERT_UNREACHABLE()` does nothing and the code goes to `unhandleable`. For an MMIO operand `handle_mmio()` then fails, and the guest gets #GP(0) instead of the result. A debug build would stop on the assertion, but Qubes ships release builds. SM3 is a default feature (`cpufeatureset.h:303`, `A`), but only recent Intel CPUs have it. Guest-internal. The same in r43 (`6912`) and dev-qubes (`6861`).

## X44-0078-07 | x86_emulate.c:7895 | vbitrev masks with a 4-byte element size although it works on bytes

vbitrev (EVEX map 6 0x81, `7895-7900`) allows an opmask. But `elem_bytes` stays `2 << (!fp16 + evex.w)`, which is 4 (`1313`): there is no 66 prefix, so `fp16` is false (`decode.c:1576-1578`). The instruction works on bytes; the emulator's own test table lists it with element size b (`tools/tests/x86_emulator/evex-disp8.c:693`). The tail (`8215-8232`) then trims a zmm mask to 16 bits and turns mask bit n into byte 4n of the operand. So masked forms read the wrong bytes and leave the 0xaa fill in lanes the mask selects.

Reach: AVX512_BMM is max-policy only (`cpufeatureset.h:336`, `a`), and 0x80/0x81 check only `vcpu_must_have()`, so a default guest gets #UD. Only a toolstack decision to expose the feature opens the path. The effect is a wrong result in that guest's register. Not in r43. The same in dev-qubes (`7959`).

## X44-0078-08 | x86_emulate.c:3221-3224 | femms runs as inline asm without get_fpu()

femms checks `host_and_vcpu_must_have(3dnow)` and then runs `asm volatile ("femms")` in Xen, with no `get_fpu(X86EMUL_FPU_mmx)` as 0f 0f has (`3234`). So the guest's CR0.EM (#UD) and CR0.TS (#NM) are never checked.

Reach in r44: 3DNow! exists only on old AMD cores, so on current hardware `host_and_vcpu_must_have()` raises #UD. femms has no memory operand. PV ptwr and mmio_ro emulation reject it in `pv_emul_is_mem_write()`, and HVM sees it only through a self-modifying-code race. With fully eager switching, host TS is clear for HVM, so femms just clears the guest's own x87 tag word. Guest-internal.

Earlier report and newer code: tracker advisory 37, item 0006 (S1B-03), covers the r43 case, where lazy FPU switching on AMD can leave host TS set and femms can crash Xen. It records Jan Beulich's fix `867580e` on Xen staging, dated 9 Dec, after the dev-qubes head, and its backports to 4.20 and 4.22. The r44 tree (4.22.0) doesn't have it.

## X44-0078-09 | x86_emulate.c:3177 | 64-bit SYSRET keeps reserved RFLAGS bits from R11

The emulator sets `eflags = r11 & ~(RF | VM)`. The CPU uses `(R11 & 0x3C7FD7) | 2`, which clears reserved bits 3, 5, 15 and 22-63 and sets bit 1. So the emulated RFLAGS can carry reserved bits from the guest's own R11.

Reach: SYSRET is CPL0-only (`3128`) and has no memory operand. It runs natively without a VM exit, so `x86_emulate()` sees it only when a guest kernel rewrites its own code bytes during another exit. PV guests don't reach it: ptwr's validator rejects it, and PV kernels return through the iret hypercall. On Intel a bad RFLAGS makes the next VM entry fail, and Xen crashes that domain. The effect stays in the guest that executed it. The same in r43 (`3142`) and dev-qubes (`3229`).

## X44-0078-10 | x86_emulate.c:5923 | VEX/EVEX vmovntdqa lose their alignment check

The VEX case (`5918-5932`) sets `b = 0x6f` and `vex.opcx = vex_0f`, and the EVEX case (`5934-5941`) sets `b = 0x6f` and `evex.opcx = vex_0f`. Both leave `ext = ext_0f38` and go to the movdqa code. The alignment test in the SIMD tail (`8188-8201`) names vmovntdqa as ext_0f38 with b 0x2a (`8195`), which no longer matches. So `mxcsr` becomes `MXCSR_MM`, and the #GP(0) for a misaligned operand (`8204-8207`) is skipped. The legacy movntdqa is still checked, because it takes the non-VEX branch (`8197`) with `ext != ext_0f`.

Reach: native execution faults on the misalignment before the access, so only a racing guest reaches it. The effect is that a misaligned read of the guest's own MMIO succeeds instead of raising #GP. The same in r43 (`5901`, `8281`) and dev-qubes (`5971`, `8259`).

## X44-0078-11 | x86_emulate.c:6189 | vpexpand/vpcompress with an all-zero mask fail as unhandleable

With fault suppression and a mask that is 0 within the vector length, `n` is 0 and `op_bytes = n * elem_bytes` (`6189`) is 0. `EXPECT(op_bytes)` at `8169` then sends the instruction to `unhandleable`, and an MMIO caller turns that into #GP for the guest. The CPU makes no memory access for an all-zero mask, so no MMIO exit happens natively; only a racing guest gets here. The effect is #GP for the guest instead of a no-op. Upstream `cf90c8a48a` (Jan Beulich, 20 Jul 2026) sets `op_bytes` only when `n` is non-zero (dev-qubes `6217`). r44 and r43 (`6157`) lack it.

## X44-0078-12 | x86_emulate.c:2464 | AAM always produces AH = 0

`2464-2465` computes `al = al % n` before `ah = al / n`, so AH is `(al % n) / n`, which is always 0. AAM is invalid in 64-bit mode and has no memory operand, so only a guest racing its own code bytes gets here. The effect is a wrong AH and flags in that guest. Upstream `4c1aba82cf` (Teddy Astie, 25 Sep 2026) swaps the two lines (dev-qubes `2506-2516`). r44 and r43 (`2450`) lack it. Its BCD neighbours gave V-009B-01.

## X44-0079-01 | x86_emulate.c:8615 | the cmpccxadd stub failure path reaches the same NULL print

`8488-8515` maps its own stub, and on a stub fault the code returns `X86EMUL_stub_failure` from `8615-8616` without `put_stub()`. `x86_emulate()` then goes from `8136-8137` to `emulation_stub_failure`, with its own `stub.addr` still 0, since cmpccxadd is VEX-encoded and has no opmask fetch. That is the defect of X44-0078-02, whose header names this path. The analysis there applies. CMPCCXADD is max-policy only, so a default guest gets #UD first. The missing `put_stub()` takes no mapcache slot in a release build. I found no fault the stub can raise: its memory operand is Xen's own mapping of the guest page, or the on-stack copy in `hvmemul_rmw()` for MMIO.

## X44-0270-01 | mce_intel.c:1010 | vMCE CTL2 bank index without a speculation barrier

`vmce_intel_wrmsr()` and `vmce_intel_rdmsr()` (`mce_intel.c:1006-1049`) index `v->arch.vmce.bank[]` with `msr - MSR_IA32_MC0_CTL2` after a plain `bank < GUEST_MC_BANK_NUM` (2) test, without `array_index_nospec()`. Every HVM or PVH guest and every PV stub domain reaches them on Intel hosts with RDMSR or WRMSR of 0x280-0x29f. The path is `msr.c:219-222` and `539-542`, then `vmce_rdmsr()`/`vmce_wrmsr()`, then `bank_mce_rdmsr()`/`bank_mce_wrmsr()` (`vmce.c:92-145`). Architecturally the index is bounded. Under speculation, once the 0x280-0x29f dispatch has resolved, `bank` is 2-31 and the load stays inside the vCPU's own structure. The write side is only a speculative store, and neither function has a second load that depends on the value read. This is a Spectre-v1 hardening note, the same as XV-003's V-003-03 and the variant list of X44-0026-01. The code is identical in r43 and dev-qubes.

## X44-0322-01 | amd.c:700 | CPU bring-up rewrites the core-shared LS_CFG bit without the per-core lock or count

`amd_init_ssbd()` (`amd.c:685-706`) runs on every CPU bring-up (`init_amd()`, `1113`). On family 17h and 18h CPUs without AMD_SSBD or VIRT_SSBD (Zen 1, Zen+ and Hygon), it calls `set_legacy_ssbd()` (`653-683`). That is an unlocked read-modify-write of `MSR_AMD64_LS_CFG`, which both threads of a core share, followed by a read-back check. The runtime path `core_set_legacy_ssbd()` (`758-782`) counts the siblings that want SSBD, under `ssbd_ls_cfg[core].lock`.

If a sibling comes online while the other thread runs a guest that set VIRT_SPEC_CTRL.SSBD, that guest loses its SSBD until it next toggles it. The bring-up clears the shared bit (`opt_ssbd` is off by default) without touching the count. A toggle that interleaves with the bring-up can also fail either read-back: the `BUG_ON` at `780` or the `panic()` at `703`.

Reach: only dom0 brings CPUs online (`XENPF_cpu_online`, the sysctl CPU hotplug or SMT-enable operations, or core parking). Qubes boots with `smt=off` and doesn't do that at run time. A guest can only toggle its own SSBD. So this is code-note: dom0-triggered, on Zen 1, Zen+ and Hygon hosts. The code is identical in r43 and dev-qubes. Earlier record: X43-0102-01 (XF43-0102) is the r43 copy of this code; XV-029 recorded it as a duplicate of this lead.
