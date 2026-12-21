# XV-008S: second review of the leads in chunks X44-0068 to X44-0077

VERDICT X44-0069-01: duplicate X44-0060-02 (XV-007 code-note; my reading: code-note)
VERDICT X44-0070-01: code-note
VERDICT X44-0072-01: duplicate X44-0031-04 (XV-004 code-note; my reading: code-note)
VERDICT X44-0072-02: code-note
VERDICT X44-0072-03: duplicate upstream 55c49b1e98 (stable-4.22 2c73a56c35; my reading: code-note)
VERDICT X44-0072-04: code-note
VERDICT X44-0072-05: duplicate upstream 66fa78f377 (stable-4.22 3e0ea3be41; my reading: refuted under Qubes defaults, code-note where MOVDIRI is enabled)
VERDICT X44-0073-01: duplicate XSA-551 (tracker item 11327-05)
VERDICT X44-0073-02: code-note
VERDICT X44-0073-03: duplicate X44-0072-02 (my reading: code-note)
VERDICT X44-0073-04: duplicate upstream 7d48ef45b6 (stable-4.22 739dd1b824, in RELEASE-4.22.1; my reading: code-note)
VERDICT X44-0073-05: code-note
VERDICT X44-0074-01: duplicate XSA-551 (tracker item 11327-05)
VERDICT X44-0074-02: code-note
VERDICT X44-0074-03: duplicate upstream c6b07445df (stable-4.22 3cdeaada2b; my reading: code-note)
VERDICT X44-0075-01: needs-lab
VERDICT X44-0075-02: duplicate upstream ec134dbd15 (stable-4.22 4b2d6c7159; my reading: code-note)
VERDICT X44-0075-03: duplicate X44-0078-02 (XV-009 needs-lab, XV-009B code-note; my reading: code-note)
VERDICT X44-0075-04: code-note
VERDICT X44-0075-05: code-note
VERDICT X44-0077-01: duplicate X44-0075-01 (my reading: needs-lab)

I checked each lead from the code of r44 (Xen 4.22.0 with the qubes-vmm-xen `main` queue) and compared r43 (Xen 4.19.6 with `release4.3`), dev-qubes (QubesOS/xen, head 119f9b8f47, committed 22 Nov 2026) and upstream xen.git (staging at 4d908c5ec8 of 18 Dec 2026, plus stable-4.22 and stable-4.19). Line numbers are r44's unless another tree is named.

The Qubes hypervisor build has `CONFIG_DEBUG`, `CONFIG_HVM_FEP`, `CONFIG_PV32` and `CONFIG_SHADOW_PAGING` off and `CONFIG_XEN_IBT` on (xen/.config:23-30 and 140), so ASSERTs are not in the shipped binary. Qubes runs its qubes as PVH or HVM domains, and the device model of each HVM qube runs in a 64-bit PV Linux stub domain. dom0 is also PV but trusted, so a PV-only path matters only for a compromised stub domain.

"duplicate upstream <commit>" means upstream already changed the code in a commit that r44 doesn't have. "my reading" gives the class I would give the lead on its own.

## X44-0069-01 | xen/arch/x86/include/asm/hvm/vmx/vmx.h:476 | the per-address VPID flush passes the vCPU VPID to INVVPID even when that VPID is 0

Verdict: duplicate X44-0060-02 (XV-007 code-note; my reading: code-note).

Defect: `vmx_invlpg()` (vmx.c:3253-3257) checks only the host capability `cpu_has_vmx_vpid`, not whether this vCPU has a VPID. `vpid_sync_vcpu_gva()` (vmx.h:455-477) then issues INVVPID type 0 or 1 with `v->arch.hvm.n1asid.asid`. Both types fail with VMfail when the VPID is 0, and `__invvpid()` turns a VMfail into `BUG()` (vmx.h:444-445).

Reach: the call chain is `hvmemul_invlpg()` (emulate.c:2652/2666) or `vmx_invlpg_intercept()` (vmx.c:3247-3251), then `paging_invlpg()` (mm.c:6580-6593, which drops non-canonical addresses first), `hap_invlpg()` (hap.c:708-719, always returns 1) and `hvm_invlpg()`. The VPID is 0 only when the ASID code is off (asid.c:17-18 and 57: `asid=0` on the Xen command line, or a CPU with at most one ASID), or before the vCPU's first VM entry: `construct_vmcs()` strips `SECONDARY_EXEC_ENABLE_VPID` (vmcs.c:1135-1138) and `vmx_vmenter_helper()` assigns the ASID and turns VPID on (vmx.c:4947-4974). Emulation before the first entry happens only in `vmx_realmode()`, which needs a CPU without unrestricted-guest support or `unrestricted_guest=0` (vmcs.c:40-41). Under Qubes defaults every vCPU that reaches the emulator already has a VPID of at least 1, so no guest can supply the 0.

Effect: with `asid=0`, or the real-mode case above, an emulated INVLPG in an HVM guest would reach `BUG()` and stop the host. Under defaults, none.

Newer code: dev-qubes (head 119f9b8f47, 2026-11-22) has the same code (vmx.h:478). No XSA covers it.

Earlier reports: the same defect, seen from its only caller, is X44-0060-02 (vmx.c:3255; XV-007 code-note). The r43 copy is X43-0024-01 (XV-029: duplicate of X44-0060-02). I agree with code-note: the code is wrong, and the value becomes reachable only after the host administrator sets a non-default boot option.

## X44-0070-01 | xen/arch/x86/include/asm/msr.h:149 | the per-CPU TSC_AUX write cache is never re-synced after S3 or CPU re-onlining

Verdict: code-note.

Defect: `wrmsr_tsc_aux()` (msr.h:149-158) skips the WRMSR when `this_cpu(tsc_aux)` already holds the value. Every TSC_AUX write goes through it (domain.c:2026, vmx.c:750, svm.c:916, msr.c:632), and nothing resets the cache. The S3 resume path re-syncs the EFER, SPEC_CTRL and PKRS caches on purpose (acpi/power.c:251-292), but not this one, while S3 resets the MSR to 0 and per-CPU areas survive suspend. On AMD and Hygon, `park_offline_cpus` isn't forced on (cpu/common.c:435-436), so an offlined CPU gets a fresh per-CPU area with a cache of 0, while INIT leaves the MSR at its last value.

Reach: only dom0 can create the mismatch, by suspending the host or by offlining and re-onlining a CPU. No guest can.

Effect: after resume, a vCPU whose TSC_AUX equals the stale cache runs with the MSR at 0, so RDTSCP and RDPID return 0 (for example a wrong CPU number from a Linux guest's `getcpu()`). After an AMD re-online, a vCPU whose TSC_AUX is 0 reads the previous occupant's value. The window closes when a vCPU with another value is switched in on that CPU. Xen itself doesn't use the TSC_AUX result.

Newer code: dev-qubes has the same cache (msr.h:149-158). No XSA covers it.

Earlier reports: none for r44. The r43 copy is X43-0025-01 (XV-029: duplicate of this lead, code-note; its V-029-01 lists two more caches with the same gap).

## X44-0072-01 | xen/arch/x86/x86_emulate/0f01.c:236 | emulated CLZERO clears its line through rep_stos, which follows the guest DF flag

Verdict: duplicate X44-0031-04 (XV-004 code-note; my reading: code-note).

Defect: the CLZERO case (0f01.c:222-246) aligns the base and calls `ops->rep_stos()` with 8 repetitions of 8 bytes. CLZERO always clears upward, but `hvmemul_rep_stos()` (emulate.c:2129) and `hvmemul_virtual_to_linear()` (emulate.c:987-1001) follow `EFLAGS.DF`. With DF=1 the store covers base-56 to base+7 instead of base to base+63, and a base of 0 fails `ASSERT(offset >= (reps - 1) * bytes_per_rep)` at emulate.c:993.

Reach: any HVM or PVH guest on an AMD host. CLZERO is on by default (cpufeatureset.h:253, `A`), and the guest picks DF and an address that exits to the emulator, such as an emulated MMIO page.

Effect: the shipped build has `CONFIG_DEBUG` off (xen/.config:140), so the ASSERT isn't compiled in. Release builds zero the wrong 64 bytes in the guest's own address space (each page still goes through the guest's own page-table permissions), or crash that same guest when an MMIO retry no longer matches. Nothing outside the guest changes.

Newer code: the same in dev-qubes and upstream staging (0f01.c:237 there).

Earlier reports: X44-0031-04 (XV-004 code-note) and X44-0032-01 (XV-004 duplicate of it). r43 copies: X43-0014-03 and X43-0015-01 (XV-028 duplicates of X44-0031-04).

## X44-0072-02 | xen/arch/x86/x86_emulate/0fae.c:190 | 64-bit WRFSBASE and WRGSBASE are emulated as 32-bit, and WRGSBASE zero-extends its source register

Verdict: code-note.

Defect: `decode_twobyte()` (decode.c:826-842) adds the prefix to the opcode but applies the `{,v}ldmxcsr` and `{,v}stmxcsr` settings of /2 and /3 to every prefix, so the F3 forms WRFSBASE and WRGSBASE get `op_bytes = 4` even with REX.W. `x86emul_0fae()` then takes the 32-bit branch (0fae.c:190-197) and drops the upper half of the new base. For /3 the `DstMem | SrcImplicit | Mov` descriptor also makes the source register a 4-byte destination (x86_emulate.c:1497-1507), and the OP_REG writeback (x86_emulate.c:8312) zero-extends it, clearing the upper half of that register.

Reach: HVM and PVH guests run these register-only instructions natively once CR4.FSGSBASE is set. The emulator decodes them only in cases the guest sets up against itself, such as instruction bytes changed after an exit that leads to emulation. `CONFIG_HVM_FEP` is off (xen/.config:30), and the PV emulators don't take these opcodes.

Effect: a wrong FS or GS base and one clobbered register in the same guest. No Xen state is involved.

Newer code: the same in dev-qubes and upstream staging (decode.c:842-858 there), and in r43.

Earlier reports: none outside these lanes. X44-0073-03 is the same defect seen at the decoder.

## X44-0072-03 | xen/arch/x86/x86_emulate/0fc7.c:37 | emulated RDRAND and RDSEED report success but write no register

Verdict: duplicate upstream 55c49b1e98 (stable-4.22 2c73a56c35; my reading: code-note).

Defect: both cases copy `s->ea` into `*dst` (0fc7.c:37 and 79). For the 0F C7 register forms `ea.bytes` stays 0, because the decode table entry uses ImplicitOps, so the OP_REG writeback (x86_emulate.c:8308-8314) writes nothing while CF=1 reports success (0fc7.c:55-57). RDPID in the same function sets `dst->bytes = 4` (0fc7.c:73).

Reach: RDRAND and RDSEED run natively in HVM and PVH guests (the VMX code sets no RDRAND or RDSEED exiting control), so the emulator sees them only in cases the guest sets up against itself, as for X44-0072-02.

Effect: the guest's register keeps its old value although CF says a random value was returned. This stays inside the calling vCPU.

Newer code: upstream fixed it in 55c49b1e98 ("x86emul: make RDRAND/RDSEED actually write their destination", staging, 2026-12-10), backported as 2c73a56c35 to stable-4.22. dev-qubes and the qubes-vmm-xen queue (main 9b0525d) don't have it. r43 has the same code, and stable-4.19 has no backport.

Earlier reports: none in other lanes.

## X44-0072-04 | xen/arch/x86/x86_emulate/blk.c:257 | emulated FXRSTOR writes the guest image into the vCPU's own save area before the MXCSR check

Verdict: code-note.

Defect: `blk_fxrstor` (blk.c:255-287) uses `FXSAVE_AREA`, which is `&current->arch.xsave_area->fpu_sse` (blk.c:14), as its buffer. It copies the guest's image there (blk.c:276-278) before checking MXCSR (blk.c:280). When that check raises #GP, the registers keep the old state but the save area holds the rejected image. XSAVEOPT and XSAVES may later skip writing x87/SSE state that wasn't modified since the last XRSTOR from that area, so the next restore can load the rejected image. `xrstor()` recovers from the resulting fault by resetting state (xstate.c:403-408). `blk_fxsave` (blk.c:289-310) also uses that area when the operand is shorter than 512 bytes, leaving the live state there in the 32- or 64-bit layout the guest chose.

Reach: any HVM or PVH guest, with FXRSTOR on a memory operand that exits to the emulator, such as an emulated MMIO page.

Effect: that vCPU's x87/SSE state later becomes the rejected image, or is reset to defaults. The area belongs to the vCPU and Xen handles the fault, so nothing outside the guest is affected.

Newer code: the same in dev-qubes and upstream staging.

Earlier reports: none in other lanes.

## X44-0072-05 | xen/arch/x86/x86_emulate/blk.c:358 | MOVDIRI in 16-bit code reaches blk_movdir with a 2-byte size it has no case for

Verdict: duplicate upstream 66fa78f377 (stable-4.22 3e0ea3be41; my reading: refuted under Qubes defaults, code-note where MOVDIRI is enabled).

Defect: `decode_0f38()` leaves `op_bytes` at 2 for 0F38 F9 in 16-bit code. MOVDIRI has no 16-bit form, since 66 doesn't change the size of this NP encoding, and `blk_movdir` handles only 4, 8 and 64 bytes, so 2 reaches `ASSERT_UNREACHABLE()` and `X86EMUL_UNHANDLEABLE` at blk.c:357-359.

Reach: `host_and_vcpu_must_have(movdiri)` (x86_emulate.c:7060) raises #UD first unless the guest's policy has MOVDIRI. That feature is opt-in only (cpufeatureset.h:240, lower-case `a`). The Qubes libvirt template (core-admin templates/libvirt/xen.xml:24-33) passes host-passthrough with only vmx, svm, rdrand and invtsc changed, so Qubes guests don't get it.

Effect: where a toolstack enables MOVDIRI, release builds fail the emulation, and a failed MMIO emulation ends in a #GP injected into the same guest. The ASSERT is debug-only, and Qubes builds have `CONFIG_DEBUG` off.

Newer code: upstream fixed it in 66fa78f377 ("x86emul: ADCX/ADOX/MOVDIRI don't permit 16-bit operand size", staging, 2026-12-07), backported as 3e0ea3be41 to stable-4.22. Neither dev-qubes nor the qubes-vmm-xen queue has it.

Earlier reports: none in other lanes.

## X44-0073-01 | xen/arch/x86/x86_emulate/decode.c:783 | the PV software-interrupt emulation decodes with a NULL CPU policy, and the LOCK MOV CR check reads through it

Verdict: duplicate XSA-551 (tracker item 11327-05).

Defect: `pv_emulate_sw_interrupt()` sets only `regs` and `lma` in its emulation context (r44 emul-priv-op.c:1445-1448), so `ctxt->cpu_policy`, which `ctxt->cpuid` aliases (x86_emulate.h:551-552), is NULL and `addr_size` is 0. `x86_decode_insn()` then decodes the bytes it fetches from the guest, and for LOCK 0F 20/22 `decode_twobyte()` evaluates `vcpu_has_cr8_legacy()` (decode.c:783, private.h:559), which reads `ctxt->cpuid->extd`. The instruction is checked for `INT $imm8` only after the decode (emul-priv-op.c:1468).

Reach: `do_general_protection()` calls it for a #GP raised by `INT n` when the vector is allowed by the guest's own trap table (traps.c:1441-1451). Only PV guests get there, and, as the XSA text says, only when the guest has registered a trap table entry other than INT $0x80. Qubes has no PV qubes by default, but the Linux device-model stubdomains are PV, so a compromised stubdomain kernel could reach it.

Effect: a read through a NULL pointer in Xen. Per the XSA-551 text this is a clean host crash on SMAP hardware; without SMAP the read comes from the guest's own page at 0 and the later INT check rejects the instruction.

Newer code: fixed upstream by XSA-551 (2bd1a40c2a34, 23 Nov 2026, "x86/pv: Always provide addr_size and policy for emulation"; stable-4.22 0de4c39a86, stable-4.19 43da705865), which also adds ASSERTs for both fields in `x86emul_decode()`. Neither r44 nor r43 has it: their patch queues (meta/r44 and meta/r43 patches.tsv) have no XSA-551 patch, and r43 has the same context setup (emul-priv-op.c:1414-1421). The qubes-vmm-xen `main` and `release4.3` branches don't carry it either.

Earlier reports: the tracker maps XSA-551 to item 11327-05 of qubes-issues#11327 and lists it in advisories/WORKAROUNDS.md:272 and in the R4.3 XSA table (NOT-INCLUDED, DoS only). X44-0074-01 is the same defect seen at the address-size line.

## X44-0073-02 | xen/arch/x86/x86_emulate/decode.c:926 | emulated CRC32 with a byte source (F2 0F 38 F0) computes over 4 or 8 bytes and decodes its destination as a byte register

Verdict: code-note.

Defect: `decode_0f38()` marks F2 0F 38 F0 as `ByteOp` (decode.c:925-929), which makes the source 1 byte, as intended, but also sends the destination through the byte-register path of DstReg (x86_emulate.c:1440-1445). That path loads only the low 8 bits of the 32- or 64-bit accumulator and, without REX, maps register numbers 4-7 to AH, CH, DH and BH. The execute case (x86_emulate.c:6864-6891) then sets `dst.bytes` to 4 or 8 but keeps that `dst.reg` and `dst.val`, and it switches on `op_bytes`, which `ByteOp` never sets to 1, so the `crc32b` branch at 6870 can't run: the byte is fed to `crc32l`, `crc32w` or `crc32q` as a zero-extended 2-, 4- or 8-byte value. The OP_REG writeback (x86_emulate.c:8312-8313) stores 8 bytes through `dst.reg`; for AH..BH that is one byte into the register field, so it changes bytes 1-7 of RAX, RCX, RDX or RBX and byte 0 of the next field in `struct cpu_user_regs` (RCX, RDX, RSI or R11, cpu-user-regs.h:19-27).

Reach: any HVM or PVH guest whose CRC32 with a byte memory operand needs emulation, for example one that points at an emulated MMIO page. SSE4.2 is on by default (cpufeatureset.h:132, `A`). The PV emulators' validate hooks don't accept this opcode.

Effect: a wrong CRC value in the guest's register and, for the AH..BH encodings, one byte of a neighbouring guest register changed. All writes go to the emulator's local copy of the guest registers (`_regs`, x86_emulate.c:1261), which is copied back to the vCPU (8362), so nothing outside the calling vCPU's register state changes.

Newer code: the same in upstream staging (decode.c:948-952, x86_emulate.c:6882-6909), dev-qubes (decode.c:945-947) and r43 (decode.c:929).

Earlier reports: none in other lanes or the tracker.

## X44-0073-03 | xen/arch/x86/x86_emulate/decode.c:826 | the 0F AE decode sets the LDMXCSR/STMXCSR operand size for /2 and /3 under every prefix, including the F3 forms WRFSBASE and WRGSBASE

Verdict: duplicate X44-0072-02 (my reading: code-note).

This is the defect of X44-0072-02 seen at the decoder. `decode_twobyte()` adds the prefix to `ctxt->opcode` (decode.c:827) but then applies the `{,v}ldmxcsr` and `{,v}stmxcsr` descriptor and `op_bytes = 4` to /2 and /3 whatever the prefix is (decode.c:829-841). For F3 0F AE /2 and /3 with REX.W, `x86emul_0fae()` therefore takes its 32-bit branch (0fae.c:190-197), and for /3 the 4-byte DstMem register operand is written back zero-extended (x86_emulate.c:8312). Skipping the canonical check on that branch is not a separate problem, because a zero-extended 32-bit value is always canonical.

Reach and effect: as for X44-0072-02: only instruction streams the guest sets up against itself reach the emulator with these register-only forms, and the result is a wrong FS or GS base and one clobbered register in the same guest.

Newer code: unchanged in upstream staging (decode.c:842-858), dev-qubes and r43.

Earlier reports: X44-0072-02.

## X44-0073-04 | xen/arch/x86/x86_emulate/decode.c:783 | LOCK MOV CR adds 8 to every control-register number instead of turning only CR0 into CR8

Verdict: duplicate upstream 7d48ef45b6 (stable-4.22 739dd1b824, in RELEASE-4.22.1; my reading: code-note).

Defect: with LOCK and the CR8_LEGACY feature, `decode_twobyte()` adds 8 to `modrm_reg` and clears the LOCK flag for any register number (decode.c:782-787). AMD documents only LOCK MOV CR0 as MOV CR8. For CR1-CR7 (and CR8-CR15 with REX.R) the LOCK form should raise #UD, which `generate_exception_if(s->lock_prefix, X86_EXC_UD)` a few lines later would do, but the decoder instead produces CR9 to CR23.

Reach: HVM guests only (CR8_LEGACY is `S`, cpufeatureset.h:161, and present only on AMD hardware), in guest ring 0 (x86_emulate.c:3557). MOV CR is normally handled from the VM-exit information, so the emulator sees it only for instruction streams the guest sets up against itself.

Effect: the shifted numbers reach `read_cr`/`write_cr` (x86_emulate.c:3565 and 3573). `hvmemul_read_cr()` and `hvmemul_write_cr()` accept only 0, 2, 3, 4 and 8 and return X86EMUL_UNHANDLEABLE for everything else (emulate.c:2311-2325 and 2344 onward), the same result as any undefined CR number. So the only change is that the guest gets the caller's unhandleable result instead of #UD, and no extra control register becomes reachable.

Newer code: upstream 7d48ef45b6 ("x86/emul: Adjust handling of CR8_LEGACY", staging 10 Jul 2026) requires `modrm_reg == 0` and sets it to 8. It was backported as 739dd1b824 to stable-4.22 in RELEASE-4.22.1, not in 4.22.0, so r44 (4.22.0 plus the Qubes queue) and r43 (decode.c:781) still have the old code. dev-qubes already has the fix (decode.c:795-797).

Earlier reports: none in other lanes or the tracker.

## X44-0073-05 | xen/arch/x86/x86_emulate/decode.c:48 | the debug-build check for an unreleased decode state can never fire, because the decoder clears the state first

Verdict: code-note.

Defect: `x86_decode_insn()` calls `x86emul_decode()` (decode.c:38), which clears the whole per-CPU state with `memset()` (decode.c:1015), and only then checks `s->caller` to report a state that a previous caller didn't release (decode.c:48-53). The check therefore always sees NULL. To work, it would have to run before the decode.

Reach: every caller of `x86_decode_insn()` (PV software-interrupt and call-gate emulation, emul-priv-op.c:1460 and emul-gate-op.c:205, and the SVM instruction-length helpers, svm/emulate.c:76 and 121), but the block is compiled only when `NDEBUG` is not defined (decode.c:42).

Effect: debug builds lose a diagnostic. The shipped Qubes build has `CONFIG_DEBUG` off, so the code isn't there, and no state, lock or memory is affected in either build.

Newer code: the same check, now under `CONFIG_DEBUG`, in upstream staging (decode.c:42-55) and in r43 (decode.c:50).

Earlier reports: none.

## X44-0074-01 | xen/arch/x86/x86_emulate/decode.c:1021 | the PV software-interrupt emulation passes address size 0 to the decoder, so operand and address sizes start at 0

Verdict: duplicate XSA-551 (tracker item 11327-05).

Defect: `x86emul_decode()` derives the default operand and address sizes from `ctxt->addr_size / 8` (decode.c:1021-1022). `pv_emulate_sw_interrupt()` never sets `addr_size` or `cpu_policy` (emul-priv-op.c:1445-1448), so both sizes start at 0. The XSA-551 text says this truncates %rip before the fetch, which lets the decoder read a different instruction than the one that faulted, and that instruction can then hit a feature check through the NULL policy pointer (see X44-0073-01).

Reach: as for X44-0073-01: a PV guest kernel that registered a trap table entry other than INT $0x80. Under Qubes defaults that is only a compromised Linux device-model stubdomain.

Effect: as for X44-0073-01: a host crash on SMAP hardware, otherwise a read from the guest's own page at 0 followed by the INT check rejecting the instruction.

Newer code: XSA-551 (2bd1a40c2a34) sets `addr_size` from the CS descriptor and ASSERTs it in `x86emul_decode()`. It is missing from r44 and r43 and from both qubes-vmm-xen branches, as described under X44-0073-01.

Earlier reports: XSA-551, tracker item 11327-05. Same defect as X44-0073-01.

## X44-0074-02 | xen/arch/x86/x86_emulate/decode.c:1136 | the decoder doesn't reject a LOCK prefix in front of a VEX, XOP or EVEX prefix

Verdict: code-note.

Defect: at the VEX, XOP and EVEX entry, `x86emul_decode()` raises #UD for a REX or 66/F2/F3 prefix but not for LOCK (decode.c:1136). Hardware raises #UD for LOCK before such a prefix without touching memory. Here the LOCK flag survives into `x86_emulate()`. Non-SIMD VEX forms with a memory source, such as the BMI1/BMI2 instructions ANDN, BEXTR or SHLX, read that source (x86_emulate.c:1350-1368) before the DstReg setup raises #UD for LOCK (x86_emulate.c:1438). For VEX CMPccXADD with a memory destination, neither the DstMem setup (x86_emulate.c:1490-1524, no `Mov`, and `ops->rmw` exists for HVM) nor the execute case (x86_emulate.c:6830-6837) nor `rmw_cmpccxadd` (x86_emulate.c:8488-8515) looks at LOCK, so the instruction completes instead of raising #UD.

Reach: HVM and PVH guests, for a memory access that goes through the emulator, such as an emulated MMIO page. BMI1 and BMI2 are on by default (cpufeatureset.h:191 and 196, `A`). CMPccXADD is opt-in (cpufeatureset.h:308, `a`), so Qubes guests don't have it and get #UD from `host_and_vcpu_must_have(cmpccxadd)`.

Effect: one read of the guest's own memory or emulated MMIO before the #UD, which the guest could also do with a valid instruction, and, only where a toolstack exposes CMPccXADD, a LOCK CMPccXADD that completes. Both stay inside the calling guest.

Newer code: the same check in upstream staging (decode.c:1170), dev-qubes and r43 (decode.c:1136).

Earlier reports: none in other lanes or the tracker.

## X44-0074-03 | xen/arch/x86/x86_emulate/decode.c:1185 | outside 64-bit mode the decoder accepts EVEX with V' clear and passes it to the 64-bit stub, where it names vector registers 16-23

Verdict: duplicate upstream c6b07445df (stable-4.22 3cdeaada2b; my reading: code-note).

Defect: in 32- and 16-bit mode, EVEX.V' clear (Xen's `evex.RX`) must raise #UD. `x86emul_decode()` forces `evex.R` there but neither checks nor forces `RX` (decode.c:1185-1186), and `copy_EVEX()` forces only the top bit of `vvvv` (x86_emulate.c:99-106). The stub runs in 64-bit mode, so the cleared bit makes its `vvvv` operand one of zmm16-23.

Reach: HVM and PVH guests running 32- or 16-bit code with AVX-512 state enabled, for an EVEX instruction whose memory operand goes through the emulator. AVX512F is on by default where the host has it (cpufeatureset.h:204, `A`), and `x86emul_get_fpu(X86EMUL_FPU_zmm)` requires the guest's own XCR0 to enable ZMM, HI_ZMM and OPMASK state (x86_emulate.c:365-368).

Effect: the stub reads or writes the guest's own zmm16-23, which 32-bit code can't name, instead of raising #UD. Those registers belong to the same vCPU's loaded state, so nothing outside the guest changes.

Newer code: upstream c6b07445df ("x86emul: reject clear EVEX.V' outside of 64-bit mode", staging 9 Dec 2026) adds the #UD and forces the bit in `copy_EVEX()`. Backports from 10 Dec: 3cdeaada2b (stable-4.22), d5d43219cb (stable-4.21), e79b547afd (stable-4.20), none for stable-4.19. r44, r43 (decode.c:1186) and dev-qubes (decode.c:1206) don't have it.

Earlier reports: none in other lanes or the tracker.

## X44-0075-01 | xen/arch/x86/x86_emulate/private.h:768 | an x87 instruction emulated with an ops table that has no FPU hooks ends in a call through the NULL ops->put_fpu

Verdict: needs-lab.

Defect: the `get_fpu()` macro stores the type in `fpu_type` before `x86emul_get_fpu()` runs (private.h:766-770), and `x86emul_get_fpu()` fails at once when `ops->get_fpu` is NULL (x86_emulate.c:353). Its own check that `put_fpu` exists runs only after a successful `get_fpu` hook (x86_emulate.c:390). The failure goes back through `dispatch_from_helper` (x86_emulate.c:8104-8125) to `done:`, which calls `put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, ...)` (x86_emulate.c:8372). With `fpu_type == X86EMUL_FPU_fpu`, `insn_bytes == 0` and `fpu_ctrl` false, `put_fpu()` takes its second branch and calls `ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux)` without checking the pointer (x86_emulate.c:437-493). Only the third branch checks it (x86_emulate.c:495). Every D8-DF case calls `get_fpu(X86EMUL_FPU_fpu)` before anything sets `fpu_ctrl` (fpu.c:130-132 for D9, setters at fpu.c:201-430).

Reach: the only ops tables with FPU hooks are the two HVM ones (emulate.c:2721-2722 and 2859-2860). `ptwr_emulate_ops` has neither (ro-page-fault.c:259-265), and its validate hook `pv_emul_is_mem_write()` accepts x87 stores such as FST/FSTP m32fp, FIST, FSTP m80fp and FNSTSW m16 as memory writes (util.c:194-238). D8-DF use implicit operands (decode.c:168-172), so nothing is read or written before `x86emul_fpu()` (x86_emulate.c:2072-2076). `pv_ro_page_fault()` sets `cpu_policy` (ro-page-fault.c:430), so `host_and_vcpu_must_have(fpu)` passes. The path runs for a write fault from PV guest kernel mode on a present read-only mapping when the guest has the writable-pagetables assist on (traps.c:1707-1722), which a PV64 guest may turn on itself (domain.h:782-797), and when the page is one of the guest's own L1 page tables (ro-page-fault.c:278-287). So a 64-bit PV guest kernel that stores with an x87 instruction to one of its own page-table pages reaches the NULL call. Under Qubes defaults the PV64 domains are the Linux stub domains of HVM qubes (xenwave README, "Qubes defaults"). Code there needs kernel mode, because a user-mode fault doesn't take this path. The read-only MMIO tables have the same gap but only serve the hardware domain (ro-page-fault.c:439-440). The PV priv-op and software-interrupt paths don't execute x87 instructions.

Effect: Xen makes an indirect call to address 0 while the PV guest's page tables are loaded. With SMEP, which Xen turns on by default where the CPU has it (setup.c:2055-2067), the instruction fetch from the guest's page faults in Xen and the host should stop with a fatal page fault. On CPUs with CET-IBT, which this build enables (CONFIG_XEN_IBT=y, xen/.config:27), a call to a target without ENDBR64 faults as well. That matches what the XSA-551 text gives for its NULL data pointer on a PV path (a clean crash on SMAP hardware). Without SMEP the fetch would use whatever the PV guest maps at address 0. Only a test can show which of these happens on a given host.

Test to run (described only): on a throwaway nested Xen host, never a shared lab dom0, let a 64-bit PV guest kernel enable VMASST_TYPE_writable_pagetables and execute `fstps` (D9 /3) to a kernel virtual address that maps one of its own L1 page-table pages read-only. If the defect is real, the Xen console shows a fatal page fault in hypervisor context with a faulting address and RIP of 0, and a call trace through `x86_emulate()`, `ptwr_do_page_fault()`, `pv_ro_page_fault()` and `fixup_page_fault()`. If it isn't, Xen keeps running and the guest receives the #PF back from the failed emulation.

Newer code: the same code in dev-qubes (x86_emulate.c:543-545), upstream staging as of 2026-12-18 (x86_emulate.c:537-539), stable-4.22 (496-498) and stable-4.19 (491-493), and in r43 (x86_emulate.c:491-493, ro-page-fault.c:258-264). No upstream commit since 2025 changes `put_fpu()`, and no XSA in xsa-history.tsv covers it. Related but separate fixes: XSA-542 (VCVTPS2PH missing `get_fpu()`) and the FEMMS `get_fpu()` fix 8d6db324a9.

Earlier reports: none. Tracker issue qubes-issues#11327 covers XSA-551 (item 11327-05) and XSA-542 (item 11327-06), not this call. X44-0077-01 is the same defect seen at `put_fpu()`.

## X44-0075-02 | xen/arch/x86/x86_emulate/fpu.c:434 | emulated FNSTSW AX (DF E0) runs FBLD on the emulator's operand buffer instead of storing the status word

Verdict: duplicate upstream ec134dbd15 (stable-4.22 4b2d6c7159; my reading: code-note).

Defect: the DF E0 case builds its stub with `emulate_fpu_insn_memdst(b, s->modrm_reg & 7, dst->val)` (fpu.c:428-435). With `b` = 0xDF and `modrm_reg` = 4 that is DF /4 with a (%rax) operand, FBLD m80bcd, not the memory form of FNSTSW (DD /7). FBLD reads 10 bytes at `&dst->val`, which are `dst->val` and the low 2 bytes of `dst->orig_val` (private.h:99-107). Both are still 0: `dst` is zero-initialised (x86_emulate.c:1272), and DF has implicit operands (decode.c:172), so the DstImplicit setup only sets `dst.type` (x86_emulate.c:1425-1435). FBLD pushes that value onto the guest's x87 stack, and the OP_REG writeback stores `dst->val`, still 0, into AX (x86_emulate.c:8311).

Reach: HVM and PVH guests, only when the emulator decodes this register-only instruction, so for instruction streams the guest sets up against itself (as for X44-0072-02). The PV emulators don't accept x87 register forms.

Effect: AX reads 0 instead of the status word, and the guest's x87 stack gets one extra entry, or a stack fault if it was full. The 10-byte read stays inside `dst`, which holds no Xen data at that point, so only the calling vCPU's own state changes.

Newer code: upstream ec134dbd15 ("x86emul: correct FNSTSW %ax", staging 10 Dec 2026) uses DD /7 and adds a test; backported as 4b2d6c7159 to stable-4.22, with no stable-4.19 backport. r44, r43 (fpu.c:426-431) and dev-qubes (fpu.c:429-434) have the old code.

Earlier reports: none in other lanes or the tracker.

## X44-0075-03 | xen/arch/x86/x86_emulate/fpu.c:486 | when an x87 stub faults, x86emul_fpu() returns without releasing its stub, and the caller then logs its own, unset stub pointer

Verdict: duplicate X44-0078-02 (XV-009 needs-lab, XV-009B code-note; my reading: code-note).

Defect: `x86emul_fpu()` uses its own local stub (fpu.c:92). Its `emulation_stub_failure` label returns `X86EMUL_stub_failure` without `put_stub()` (fpu.c:486-487), while the normal exit does it (fpu.c:481-483). `x86_emulate()` then jumps to its own `emulation_stub_failure` (x86_emulate.c:8104-8116). For #MF and #XM it raises the exception (8379-8386). For any other trap it logs `stub.func` with `%15ph` (8391-8392), but that is `x86_emulate()`'s local stub (1275), which x87 instructions never fill, so the pointer is NULL. Xen's `%ph` reads the bytes without a NULL check (vsprintf.c:337-383), and `vprintk_common()` formats before it checks the log level (console.c:1017 and 1025).

Reach: an x87 stub fault other than #MF. `x86emul_fpu()` puts only valid x87 register forms into stubs and raises #UD itself for reserved forms (fpu.c:171 and the matching `default:` cases), it calls `get_fpu()` first so CR0.TS is clear, and memory forms point at Xen's own operand buffers. I found no guest-chosen value that makes an x87 stub fault with anything but #MF, which leaves at 8379-8380.

Effect: the skipped `put_stub()` has no effect in a release build: `map_domain_page()` returns the directmap address for this page (domain_page.c:71-78) and `unmap_domain_page()` ignores such addresses (domain_page.c:176-177). A NULL read in the log line would be a fatal page fault in Xen, but nothing found reaches it from this caller.

Newer code: the same in upstream staging, dev-qubes and r43.

Earlier reports: X44-0078-02 is the same NULL log pointer seen at x86_emulate.c:8392 (XV-009 needs-lab, XV-009B code-note), and XV-009's V-009-01 names this fpu.c location. The tracker's earlier emulation review noted only the skipped `put_stub()`, as a debug-only mapcache leak (verification/adversarial-review/fourth-pass/w2-2-xen-pv-hvm-emul-result.json:197).

## X44-0075-04 | xen/arch/x86/x86_emulate/fpu.c:295 | FSTP m80fp and FBSTP write guest memory themselves without marking the destination as memory, so a failed write doesn't roll back the x87 pop

Verdict: code-note.

Defect: the 10-byte stores (DB /7 FSTP m80fp, and DF /6 FBSTP, which jumps to the same label at fpu.c:464-465) run the stub into `mmvalp` and then call `ops->write()` inside `x86emul_fpu()` (fpu.c:294-302). Unlike the 2-, 4- and 8-byte stores (`*dst = s->ea` at fpu.c:179, 214 and 361), they leave `dst->type` at OP_NONE. `x86_emulate()` decides whether to roll back the FPU registers with `put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, ...)` (x86_emulate.c:8372), and only that `failed_late` case asks `hvmemul_put_fpu()` to reload the state latched by `get_fpu()` (x86_emulate.c:435-436, emulate.c:2617-2618). So when the write returns X86EMUL_EXCEPTION or X86EMUL_RETRY, the stack pop done by the stub stays.

Reach: HVM and PVH guests, FSTP m80fp or FBSTP to memory that goes through the emulator, such as an emulated MMIO page, or a 10-byte operand whose write faults.

Effect: after a #PF on the write, the guest re-executes the instruction on a stack that was already popped, so it stores the next register and pops again. After X86EMUL_RETRY for MMIO, the re-run computes different data, and the I/O replay check can crash the same guest when the data no longer matches. Only the guest's own x87 state and memory are affected.

Newer code: the same in upstream staging (fpu.c:293-301), dev-qubes and r43.

Earlier reports: none in other lanes or the tracker.

## X44-0075-05 | xen/arch/x86/x86_emulate/fpu.c:28 | the FNSTSW that decides whether to suppress an x87 store is a non-volatile asm with no inputs, so the compiler may move it away from the stub it checks

Verdict: code-note.

Defect: `fpu_check_write()` reads the status word with `asm ( "fnstsw %0" : "=am" (fsw) )` (fpu.c:24-31). The asm isn't `volatile` and has no inputs, no memory operand and no link to the stub `asm volatile` it must follow (`invoke_stub()`, private.h:718-739). GCC treats such an asm as a value that never changes, so it may move it, merge it, or reuse an earlier result. Its result decides whether a store goes to guest memory after the stub (fpu.c:225-226, 298-301 and 395-396), and it is only right if it runs after the stub.

Reach: HVM and PVH guests, any non-control x87 store through the emulator, such as FST or FISTP to an emulated MMIO page.

Effect: if the compiler placed the read before the stub, a store whose stub raised an unmasked x87 exception would still be written to the guest's memory, where hardware writes nothing, or a valid store could be dropped. The data and the target address are the guest's own, so nothing outside the guest changes. Whether the shipped build moved the asm is visible only in the compiled `x86emul_fpu()`. The C source allows it, but the current single use after the stub at each site gives GCC no reason to.

Newer code: the same in upstream staging, dev-qubes and r43.

Earlier reports: none in other lanes or the tracker.

## X44-0077-01 | xen/arch/x86/x86_emulate/x86_emulate.c:493 | put_fpu() calls ops->put_fpu without a NULL check after a failed get_fpu(X86EMUL_FPU_fpu)

Verdict: duplicate X44-0075-01 (my reading: needs-lab).

This is the same defect as X44-0075-01, seen at the call site: `put_fpu()` branch 2 (x86_emulate.c:437-493) calls `ops->put_fpu` unchecked, and it runs after `get_fpu(X86EMUL_FPU_fpu)` has failed because `ops->get_fpu` is NULL, with `fpu_type` already set (private.h:766-770). The reach (an x87 store by a PV64 guest kernel to its own page-table page, through `ptwr_emulate_ops`), the effect, the test to run and the newer-code facts are in X44-0075-01. Earlier reports: none besides X44-0075-01.
