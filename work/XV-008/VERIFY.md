VERDICT X44-0069-01: duplicate X44-0060-02
VERDICT X44-0070-01: code-note
VERDICT X44-0072-01: duplicate X44-0031-04
VERDICT X44-0072-02: code-note
VERDICT X44-0072-03: code-note
VERDICT X44-0072-04: code-note
VERDICT X44-0072-05: code-note
VERDICT X44-0073-01: duplicate XSA-551 (CVE-2026-142568; staging 2bd1a40c2a, stable-4.19 43da705865; tracker 11327-05; also X44-0087-01)
VERDICT X44-0073-02: code-note
VERDICT X44-0073-03: duplicate X44-0072-02
VERDICT X44-0073-04: code-note
VERDICT X44-0073-05: code-note
VERDICT X44-0074-01: duplicate XSA-551 (CVE-2026-142568; same defect as X44-0073-01)
VERDICT X44-0074-02: code-note
VERDICT X44-0074-03: code-note
VERDICT X44-0075-01: needs-lab
VERDICT X44-0075-02: code-note
VERDICT X44-0075-03: duplicate X44-0078-02
VERDICT X44-0075-04: code-note
VERDICT X44-0075-05: code-note
VERDICT X44-0077-01: duplicate X44-0075-01

# XV-008: second-family review of the leads from XF44-0068 to XF44-0077

Reviewer: Claude Opus 5.5 (direct Anthropic route, then the ai-gateway-anthropic route after a retry-engine switch; no Gemini or GPT turn in this session). The finder lanes ran on Gemini 4 Neon. Only the `## LEAD` header lines of FINDINGS.md were used as pointers; every statement below comes from reading the code.

Trees: r44 = `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 with the qubes-vmm-xen `main` queue), r43 = `/srv/lanes/xenwave/trees/r43` (Xen 4.19.6, `release4.3` queue). Newer upstream = QubesOS/xen `dev-qubes` 119f9b8f47 (2026-11-22) on the lab host. Line numbers are r44 unless marked. Shipped build facts used throughout: `# CONFIG_DEBUG is not set` (xen/.config:140), `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_HVM_FEP is not set` (xen/.config:22-30). Under Qubes defaults the guest-reachable domain types are PVH AppVMs, HVM qubes (sys-net, sys-usb), and their PV64 stub domains.

No test was run (brief: code review only). Where a test would decide, the expected observation is described.

## X44-0069-01 | xen/arch/x86/include/asm/hvm/vmx/vmx.h:476

Defect: `vpid_sync_vcpu_gva()` (vmx.h:455-477) picks INVVPID type individual-address or single-context and passes `v->arch.hvm.n1asid.asid` without checking for 0. Both types fail with VMfail when the VPID is 0, and `__invvpid()` turns VMfail into `BUG()` (vmx.h:436, 445). The only caller is `vmx_invlpg()` (vmx.c:3253-3257), which checks only `cpu_has_vmx_vpid`.

Reach: the ASID is 0 in two cases. `hvm_asid_handle_vmenter()` sets it to 0 when ASIDs are disabled (asid.c:111-112, 137-138), which happens with the `asid=0` boot option (asid.c:17-18, 57). It is also 0 for a vCPU that has never been through `vmx_vmenter_helper()`, because the field starts zeroed and is only assigned there. The second case matters only where emulation runs before a vCPU's first VM entry. `entry.S:97-108` branches to `vmx_realmode()` before `vmx_vmenter_helper()` when `vmx_emulate` is set or a real-mode vCPU has non-representable segments. `vmx_realmode` is only set when the CPU lacks unrestricted guest (vmx.c:1735-1750), and the `unrestricted_guest=0` boot option forces that too (vmcs.c:40-41). On such hosts a guest can start a never-run vCPU into this state through INIT-SIPI. For PVH there is no VM86 TSS, so TR is never representable (vmx.c:1320-1340); an HVM guest can zero `HVM_PARAM_VM86_TSS_SIZED` itself (hvm.c:4141-4152), and injecting an NMI or interrupt into a real-mode vCPU also sets `vmx_emulate` (vmx.c:2019-2022). The vCPU's first emulated instruction can then be INVLPG (0f01.c:337-344 -> hvmemul_tlb_op, emulate.c:2633-2653 -> paging_invlpg, mm.c:6580-6593 -> hap_invlpg returns 1, hap.c:708-719 -> vmx_invlpg). INVLPG is excluded from the MMIO path (util.c:51-52), so that route only matters for INVPCID, and by then the vCPU has an ASID. On CPUs with unrestricted guest (Intel from Westmere on), which covers practically all Qubes 4.3 hardware, a guest cannot reach the zero-ASID state.

Effect: host `BUG()` (crash), only with `asid=0`, `unrestricted_guest=0`, or a CPU without unrestricted guest (Intel Nehalem class).

Newer code and other tree: unchanged in dev-qubes (vmx.h:478) and r43 (vmx.h:547). No XSA in xsa-history.tsv for vmx.h covers it.

Earlier reports: X44-0060-02 (XF44-0060, vmx.c:3255) is the same defect seen from `vmx_invlpg()`, and XV-007 rated it code-note. XV-007's own note says its pass ran on Gemini 4 Neon, so this is the first other-family reading. I agree with code-note under Qubes defaults. Whoever acts on X44-0060-02 should know the zero-ASID case is guest-reachable on CPUs without unrestricted guest. A throwaway nested lab booted with `unrestricted_guest=0` would show `Xen BUG at ... vmx.h:445` when a fresh vCPU's first emulated real-mode instruction is INVLPG.

## X44-0070-01 | xen/arch/x86/include/asm/msr.h:149

Defect: `wrmsr_tsc_aux()` (msr.h:146-158) skips the WRMSR when the per-CPU copy `tsc_aux` (msr.c:31) already holds the value. Nothing resynchronises that copy with the hardware MSR. Per-CPU areas are kept across S3 (xen/common/percpu.c:34-35, 87-88), while the MSR itself does not survive suspend. After a CPU offline/online without parking, the area is freshly zeroed (percpu.c:42) but INIT/SIPI leaves the MSR's last value in place. The other lazily written per-CPU MSR copies are re-established on resume and AP start (`wrpkrs_and_cache(0)` at power.c:292 and smpboot.c:355, `this_cpu(xss) = ~0` at xstate.c:913); `tsc_aux` has no equivalent.

Reach: the stale state needs S3 or CPU hotplug, both dom0 actions. Writers of the value are guest WRMSR (msr.c:624-633) and the context-switch paths (vmx.c:749-750, svm.c:915-916, domain.c:2025-2026).

Effect: after resume, a vCPU whose TSC_AUX equals the stale copy reads 0 through RDTSCP/RDPID (a Linux guest's `getcpu()` then reports the wrong CPU). After hotplug, a vCPU with TSC_AUX 0 reads the value the previous vCPU on that CPU left behind, which is that vCPU's CPU/node number: low-value data, no effect on Xen.

Newer code and other tree: same in dev-qubes and r43 (msr.h:282-291). No earlier report found (no lane record mentions `wrmsr_tsc_aux`).

## X44-0072-01 | xen/arch/x86/x86_emulate/0f01.c:236

Same defect as X44-0031-04 and X44-0032-01, which XV-004 rated code-note. My reading: CLZERO emulation (0f01.c:220-256) calls `ops->rep_stos()` with the guest's EFLAGS unchanged. `hvmemul_rep_stos()` honours DF (emulate.c:987-1001, 2202-2204, 2234-2237), so with DF=1 the 8 stores go downwards from the line base and zero `[base-56, base+8)` of the guest's own memory, or send a backwards write to its own device model. CLZERO still counts the whole line as done (0f01.c:238-242). The `ASSERT` at emulate.c:993 is compiled out in the shipped build. A guest reaches it through the MMIO path (CLZERO is accepted at util.c:102-104), and the effect stays inside that guest. Unchanged in r43 (0f01.c:235) and dev-qubes.

## X44-0072-02 | xen/arch/x86/x86_emulate/0fae.c:190

Defect: `decode_twobyte()` sets `op_bytes = 4` for every 0F AE /2 and /3, whatever the prefix and ModRM mode (decode.c:826-842). For F3 0F AE /2 and /3 with mod=3 (WRFSBASE, WRGSBASE) this overrides REX.W. Nothing restores the size later, because the table entry is `simd_none` (decode.c:268, 1841-1851). `x86emul_0fae()` then takes the 32-bit branch (0fae.c:190-197): a 64-bit base is truncated and the canonical check is skipped. For /3 the forced `DstMem | SrcImplicit | Mov` descriptor yields a 4-byte register destination (x86_emulate.c:1490-1508) that `x86emul_0fae()` never clears, so the writeback zero-extends it and clears the upper half of the source register (x86_emulate.c:8312). The emulator test suite has no functional WRFSBASE test (predicates.c:625-628 only).

Reach: the register form is not accepted by the MMIO path (util.c:64-107), FEP is off, and Qubes does not use vm_event emulation. What remains is real-mode or `vmx_emulate` emulation on CPUs without unrestricted guest, after a switch to 64-bit mode with a CS/SS RPL left non-zero.

Effect: the guest's own FS/GS base and register come out wrong. Truncation can only make a canonical value, so the VMCS never gets a bad base. code-note. Unchanged in r43 and dev-qubes (decode.c:844-847).

## X44-0072-03 | xen/arch/x86/x86_emulate/0fc7.c:37

Defect: RDRAND and RDSEED copy the decoded operand (`*dst = s->ea`, 0fc7.c:37 and 79) without setting its size. `x86emul_decode()` zeroes the state (decode.c:1015). Because 0F C7 is `ImplicitOps` (decode.c:291), the generic operand setup that fills `ea.bytes` (x86_emulate.c:1353, 1497) never runs. With `dst->bytes == 0`, the register writeback switch (x86_emulate.c:8308-8314) writes nothing, while CF=1 reports success (0fc7.c:55-57, 97-99). RDPID in the same function sets `dst->bytes = 4` (0fc7.c:73), and every other `*dst = s->ea` site sets the size right after the copy (0f01.c:310-314, fpu.c:179-180, 214-215, 361-362; x86_emulate.c:1776-1777, 5027-5032).

Reach: RDRAND/RDSEED have no memory form and are not intercepted. Only FEP (off), vm_event, or real-mode emulation on CPUs without unrestricted guest reach this code.

Effect: the guest's own destination register keeps its old value while it believes it got random data. code-note. Same in r43; dev-qubes changed only the feature check to `vcpu_must_have(rdrand)` and still copies `s->ea` without a size.

## X44-0072-04 | xen/arch/x86/x86_emulate/blk.c:257

Defect: `blk_fxrstor` copies the guest's 512-byte image into the current vCPU's own save area (`FXSAVE_AREA`, blk.c:14; copy at blk.c:276-278) and only then checks MXCSR (blk.c:280). On #GP the registers are unchanged but the save area holds the rejected image. If the next XSAVEOPT/XSAVES skips the unmodified x87/SSE components, the vCPU later gets that image back. A bad MXCSR in it makes `xrstor()` fault and run its staged recovery (xstate.c:408-497): clearing the components, then resetting all state, and `domain_crash()` of the same guest only after a third fault. The recovery warnings are debug-build only (xstate.c:451-462).

Reach: any HVM/PVH guest whose FXRSTOR is emulated (MMIO operand).

Effect: the guest's own FPU/SSE state is corrupted or reset, with no effect on Xen or other domains. code-note. Same in r43 (blk.c:289) and dev-qubes.

## X44-0072-05 | xen/arch/x86/x86_emulate/blk.c:358

Defect: MOVDIRI emulation passes `op_bytes` to `blk_movdir` (x86_emulate.c:7059-7068). In 16-bit code that is 2, and the size switch only handles 4, 8 and 64 (blk.c:315-360). The result is `ASSERT_UNREACHABLE()` in debug builds and `X86EMUL_UNHANDLEABLE` in the shipped release build.

Reach: MOVDIRI is max-policy only (`/*a`, cpufeatureset.h:240) and the Qubes libvirt template enables no such flag, so `host_and_vcpu_must_have(movdiri)` raises #UD for Qubes guests.

Effect: even when enabled by the toolstack, the release build fails only the guest's own instruction. code-note.

## X44-0073-01 | xen/arch/x86/x86_emulate/decode.c:783

Same defect as XSA-551 (CVE-2026-142568). `pv_emulate_sw_interrupt()` sets only `regs` and `lma` in its context (emul-priv-op.c:1441-1460), so `cpu_policy` is NULL and `addr_size` is 0. With size 0, `x86emul_decode()` computes zero operand and address sizes (decode.c:1021-1022), and `insn_fetch()` truncates the fetch address to 32 bits (emul-priv-op.c:599-603). Bytes placed at the truncated address can make `decode_twobyte()` evaluate `vcpu_has_cr8_legacy()` (decode.c:783), which reads through the NULL policy. Any PV64 guest can do this; under Qubes defaults those are the stub domains.

The upstream fix (staging 2bd1a40c2a, stable-4.19 43da705865) is in neither Qubes queue: qubes-vmm-xen `main` 9b0525df4bcc carries only `0500-xsa515.patch`, and `release4.3` 60777e871b5a stops at `0514-xsa552-4.19-2.patch`. It is not in dev-qubes 119f9b8f47 either (same initializer at emul-priv-op.c:1448). The tracker already records our patch `11327-05` as superseded by XSA-551 (work/N1-xen-fresh/xsa-mapping.md:16, TRACKER-CORRECTIONS-PENDING.md:92), and X44-0087-01 in this wave reports the same.

## X44-0073-02 | xen/arch/x86/x86_emulate/decode.c:926

Defect: for F2 0F 38 F0 (CRC32 with a byte source) `decode_0f38()` adds `ByteOp` (decode.c:925-929) but leaves `op_bytes` at 4, 2 or 8. `ByteOp` only drives `ea.bytes` and `dst.bytes` (x86_emulate.c:1353, 1497) and never `op_bytes`, so the execution switch (x86_emulate.c:6864-6890) never reaches its `case 1` and runs crc32w/l/q on a zero-extended byte. The byte destination setup (x86_emulate.c:1440-1445) also loaded just one byte of the accumulator and, without REX, chose AH/CH/DH/BH for register numbers 4-7. Line 6867 then widens `dst.bytes` to 4 or 8, so the writeback stores 8 bytes at byte offset 1 of rax/rcx/rdx/rbx inside the emulator's `_regs` copy. That spills one byte into the next field (rcx, rdx, rsi or r11; layout in xen-x86_64.h:165-180) but stays inside the structure.

Reach: any HVM/PVH guest executing CRC32B with an MMIO memory operand.

Effect: a wrong CRC and corrupted register values in the guest itself. code-note. Same in r43 (decode.c:930) and dev-qubes (decode.c:946).

## X44-0073-03 | xen/arch/x86/x86_emulate/decode.c:826

The same defect as X44-0072-02, described from the decoder side. Nothing to add.

## X44-0073-04 | xen/arch/x86/x86_emulate/decode.c:783

Defect: under LOCK with CR8_LEGACY, the decoder adds 8 to any control register number (decode.c:782-787). So LOCK MOV CR2/CR3/CR4 become CR10/11/12, and `read_cr`/`write_cr` reject them as unhandleable instead of the decoder raising #UD. CR8_LEGACY is an HVM-only feature (`/*S`, cpufeatureset.h:161).

Effect: the wrong exception for the guest's own invalid instruction, on AMD HVM guests when MOV CR goes through the emulator. code-note.

Newer code: already fixed upstream by 7d48ef45b6 "x86/emul: Adjust handling of CR8_LEGACY" (Andrew Cooper, 2026-07-10), which is in dev-qubes (decode.c:794-799 now requires `modrm_reg == 0` and sets 8). r44 (decode.c:785) and r43 (decode.c:781) still add 8.

## X44-0073-05 | xen/arch/x86/x86_emulate/decode.c:48

Defect: the debug-build check for an unreleased emulation state (decode.c:42-55) reads `s->caller` after `x86emul_decode()` has zeroed the whole state (decode.c:1015), so it can never fire.

Effect: none in the shipped release build; the debug diagnostic is lost. code-note. Same in r43 and dev-qubes.

## X44-0074-01 | xen/arch/x86/x86_emulate/decode.c:1021

The same XSA-551 defect as X44-0073-01: the zero `addr_size` and NULL `cpu_policy` come from `pv_emulate_sw_interrupt()`, and this lead points at where the decoder consumes them. Same fix and status.

## X44-0074-02 | xen/arch/x86/x86_emulate/decode.c:1136

Defect: before a VEX, XOP or EVEX prefix the decoder rejects REX and 66/F2/F3 (decode.c:1136) but not LOCK, which the architecture also rejects there. Later checks refuse LOCK for register and SIMD destinations (x86_emulate.c:1438, 1494, 1501, 1513), but only after the source memory operand has been read (x86_emulate.c:1350-1368). A LOCK-prefixed VEX read-modify-write form such as CMPccXADD can go ahead.

Effect: an instruction that should raise #UD first reads the guest's own memory or MMIO, or a LOCK CMPccXADD runs (CMPccXADD is max-policy only, cpufeatureset.h:308). code-note. Same in r43 and dev-qubes (decode.c:1156).

## X44-0074-03 | xen/arch/x86/x86_emulate/decode.c:1185

Defect: outside 64-bit mode the decoder forces EVEX.R' (`evex.R`, decode.c:1185-1186), and `copy_EVEX()` forces bit 3 of vvvv (x86_emulate.c:99-106), but neither forces EVEX.V' (`evex.RX`, private.h:245). A 32-bit guest's three-operand EVEX instruction with V'=0 therefore makes the 64-bit host stub read ZMM16-23 as its second source.

Effect: the hardware registers at that point hold the current vCPU's own state. `x86emul_get_fpu()` refuses EVEX unless the guest's XCR0 has ZMM, HI_ZMM and OPMASK (x86_emulate.c:365-368), so restore covers those registers. The guest sees its own upper registers, which it should not reach in 32-bit mode. code-note. Same in r43 and dev-qubes (x86_emulate.c:149-156).

## X44-0075-01 | xen/arch/x86/x86_emulate/private.h:768

Defect, end to end:
- The `get_fpu()` macro stores the requested type in the caller's `fpu_type` before calling `x86emul_get_fpu()` (private.h:766-770). In fpu.c, `fpu_type` aliases `x86_emulate()`'s local variable (fpu.c:86).
- `x86emul_get_fpu()` fails first on a NULL `ops->get_fpu` (x86_emulate.c:353). The check written for exactly this case, `fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu)` (x86_emulate.c:390), runs only after `ops->get_fpu` succeeded.
- `x86emul_fpu()`'s exit path does not reset the type (fpu.c:481-483), and `x86_emulate()` ends with `put_fpu(fpu_type, ...)` (x86_emulate.c:8371-8372).
- In `put_fpu()`, `type == X86EMUL_FPU_fpu` with `fpu_ctrl` false calls `ops->put_fpu` with no NULL check (x86_emulate.c:437-493). `fpu_ctrl` is only set in switch arms that run after a successful `get_fpu()` (fpu.c:201-212, 272, 383-386, 430).

Reach: `ptwr_emulate_ops` (ro-page-fault.c:259-265) has no `get_fpu`, `put_fpu` or `read_segment`, and its filter `pv_emul_is_mem_write()` accepts x87 stores: FST/FSTP m32fp, FNSTENV, FNSTCW, FIST/FISTP/FISTTP, FSTP m80fp, FST/FSTP m64fp, FNSAVE, FNSTSW m16 and FBSTP (util.c:194-238). The path runs when a PV guest in kernel mode writes through a read-only mapping of one of its own L1 page-table pages with the writable-pagetables assist enabled (traps.c:1707-1722 -> `pv_ro_page_fault()`, ro-page-fault.c:415-444 -> `ptwr_do_page_fault()`, ro-page-fault.c:268-288). A PV64 kernel can enable that assist itself. The other x86_emulate callers are not exposed: the HVM ops tables have both FPU hooks (emulate.c:2721-2722, 2859-2860), and the PV privileged-op filter admits no x87 opcode (emul-priv-op.c:1257-1305). Under Qubes defaults the PV64 domains are the stub domains of HVM qubes (plus dom0), so the attacker would be a stub domain kernel, for example after an HVM qube compromised its device model and then the stub domain kernel.

Effect: Xen makes an indirect call to address 0 in ring 0. On CPUs with SMEP the instruction fetch faults inside Xen: a fatal page fault and a host crash, which counts as host DoS under the Qubes threat model. On CPUs without SMEP the fetch would come from whatever the PV kernel mapped at virtual address 0. That case was not evaluated and must not be claimed without a test.

Newer code and other tree: identical in r43 (private.h:751-755; x86_emulate.c:351, 388, 491; same `ptwr_emulate_ops`; util.c:194) and in dev-qubes 119f9b8f47 (private.h:747-751; x86_emulate.c:403, 440, 543; same `ptwr_emulate_ops`). xsa-history.tsv lists no XSA for this path (XSA-551 changes context setup, not the FPU hooks).

Earlier reports: none. The tracker, the JUDGE-QUEUE and the lane records were searched for `put_fpu` and `ptwr_emulate_ops`. EXP-U4 `work/EXP-U4/covered-clean.md:28` lists `ptwr_emulate_ops` among the ops tables it audited as clean, and XV-009 `VERIFY.md:47` states that PV64 callers cannot reach `x86emul_fpu()`; both are contradicted by this chain.

What a test should observe: in a throwaway nested lab running the r43 or r44 release build, a PV64 guest kernel (an XTF pv64 test is enough) enables `VMASST_TYPE_writable_pagetables` and executes `fsts (%reg)`, with the register pointing into one of its own L1 page-table pages through their normal read-only mapping. Expected on unpatched Xen: a Xen console `FATAL PAGE FAULT` (or `#PF` in hypervisor context) with RIP 0000000000000000 inside the emulator call chain, then a host reboot. Expected on a fixed build: Xen keeps running and the guest gets the store emulated or an exception reflected to it. A second run with `fnstcw (%reg)` covers the FPU-control path. Record whether the CPU has SMEP, and do not draw the no-SMEP conclusion from a SMEP host.

## X44-0075-02 | xen/arch/x86/x86_emulate/fpu.c:434

Defect: for FNSTSW AX (DF E0), the stub is built from opcode DF and ModRM `(4 << 3)` = 0x20 (fpu.c:33-42, 428-435). That encodes FBLD m80dec [rax], not a status-word store, with rax pointing at `dst->val`. The stub therefore reads 10 bytes from the emulator's own `struct operand` (`val`, then the first two bytes of `orig_val`, private.h:99-117), pushes the decoded value onto the guest's x87 stack, and AX receives `dst->val`, which is 0 from `x86_emulate()`'s initializer, instead of FSW. No FNSTSW test exists in tools/tests/x86_emulator.

Reach: the register form is not accepted by the MMIO path, so in practice this is real-mode emulation on CPUs without unrestricted guest (BIOS-style FPU probes use FNSTSW AX), FEP, or vm_event.

Effect: a wrong AX and a corrupted x87 stack in the guest. The read stays inside the emulator's operand structure. code-note. Same in r43 (fpu.c:426) and dev-qubes (fpu.c:429).

## X44-0075-03 | xen/arch/x86/x86_emulate/fpu.c:486

Same defect as X44-0078-02, which XV-009 rated needs-lab; X44-0079-01 is the same again for `x86_emul_rmw()`. My reading: `x86emul_fpu()` returns `X86EMUL_stub_failure` (fpu.c:486-487) without `put_stub(stub)` (private.h:704-710). `x86_emulate()` then prints its own local `stub.func` (x86_emulate.c:8378-8392), which is NULL for the FPU and RMW helpers. Only a stub exception other than #MF or #XM reaches that print (x86_emulate.c:8379-8386). Nothing to add to the X44-0078-02 record.

## X44-0075-04 | xen/arch/x86/x86_emulate/fpu.c:295

Defect: the 80-bit stores (FSTP m80fp, FBSTP) write through `ops->write()` inside `x86emul_fpu()` (fpu.c:294-302) and leave `dst->type` as it was (OP_NONE). The 16-, 32- and 64-bit stores instead copy `s->ea` into `dst` and let the writeback store (fpu.c:179-181, 214-216, 361-363). `put_fpu()` restores the latched FPU state only when `insn_bytes > 0 && dst.type == OP_MEM` (x86_emulate.c:8372, 435-436), so that backout never happens when the 80-bit write returns RETRY or an exception.

Effect: a retried FSTP m80 to MMIO pops the x87 stack twice in the guest itself. code-note. Same in r43 (fpu.c:294) and dev-qubes.

## X44-0075-05 | xen/arch/x86/x86_emulate/fpu.c:28

Defect: `fpu_check_write()` reads FSW with `asm ( "fnstsw %0" : "=am" (fsw) )`, which has no `volatile` and no inputs (fpu.c:24-31). The compiler may treat it as a pure expression and merge or move it relative to the stub calls. In the one release build available (EXP-U67 stable-4.22 xen-syms), `objdump` of `x86emul_fpu` shows the `fnstsw` after the stub call, so this is latent only.

Effect if it ever moved: the decision to suppress a faulting store would use a stale FSW, which is the guest's own emulation accuracy. code-note. Same in r43 and dev-qubes. Variant V-008-04 lists the other non-volatile FPU-status reads.

## X44-0077-01 | xen/arch/x86/x86_emulate/x86_emulate.c:493

The same NULL `ops->put_fpu` call as X44-0075-01, pointed at the call site instead of the macro. Same reach, effect and test.
