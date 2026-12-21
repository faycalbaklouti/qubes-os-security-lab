# Bug-Class Checklist — X44-0043

Chunk: `X44-0043` (`r44`, class `G`, 644 lines, 11 functions)
Files:
- `xen/arch/x86/hvm/svm/asid.c:1-62` (`svm_asid_init`, `svm_asid_handle_vmrun`)
- `xen/arch/x86/hvm/svm/emulate.c:1-171` (`svm_nextrip_insn_length`, `svm_get_insn_len`, `svm_get_task_switch_insn_len`)
- `xen/arch/x86/hvm/svm/entry.S:1-165` (`svm_asm_do_resume`, `arch/x86/hvm/svm/entry.o.unlikely`)
- `xen/arch/x86/hvm/svm/intr.c:1-246` (`svm_inject_nmi`, `svm_inject_extint`, `svm_enable_intr_window`, `svm_intr_assist`)

Scope note cross-check (`scope.tsv`):
- `scope.tsv` classifies all four files as `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default").
- Checked against the code: accurate at file level for AMD hosts (HVM and PVH qubes execute `svm_asid_handle_vmrun`, `svm_nextrip_insn_length`, `svm_get_insn_len`, `svm_get_task_switch_insn_len`, `svm_asm_do_resume`, `svm_inject_nmi`, `svm_inject_extint`, `svm_enable_intr_window`, and `svm_intr_assist`). At function level, `svm_asid_init` (`asid.c:14-23`) is boot/CPU-hotplug/S3-resume only (not guest-reachable) and `arch/x86/hvm/svm/entry.o.unlikely` (`entry.S:44-53`) is gated by `VCPU_nsvm_hap_enabled` (nested SVM HAP), which is unreachable under Qubes defaults (`XEN_DOMCTL_CDF_nested_virt` off). Note also that on Intel hosts, SVM is not active (`using_svm()` is false).

## a. Sizes, counts and indices from a guest
- `asid.c:16-22`: `nasids` comes from host CPUID `0x8000000a` EBX (`unsigned int`), not guest input; `hvm_asid_init` handles `nasids <= 1` by setting `data->disabled = true`.
- `asid.c:36-51`: `p_asid->asid` comes from `hvm_asid_handle_vmenter()` (`uint32_t`, bounded by `data->max_asid` or `0` when disabled); written to `u32 vmcb->_asid`. No guest-controlled size/index.
- `emulate.c:44`: `vmcb->nextrip - vmcb->rip` is unsigned 64-bit subtraction (`unsigned long`); in `svm_get_insn_len` (`emulate.c:67-70`), release (`NDEBUG`) checks `nrip_len > MAX_INST_LEN` (15) before returning `(unsigned int)nrip_len`, so wrap-around or stale values > 15 cannot truncate into a small positive length and instead fall through to decode.
- `emulate.c:80,125`: `x86_insn_length(state, &ctxt.ctxt)` returns `s->ip - ctxt->regs->r(ip)` bounded by `MAX_INST_LEN` (15) inside `x86emul_decode()` (`insn_fetch_bytes` checks `(uint8_t)(s->ip - ctxt->regs->r(ip)) > MAX_INST_LEN`).
- `emulate.c:93-95,136-137`: `modrm_mod` is `int` (`0..3` or `-EINVAL`); in `svm_get_insn_len`, `MASK_EXTR(instr_modrm, 0300)` is `0..3` so `-EINVAL` never matches; in `svm_get_task_switch_insn_len`, `(unsigned int)x86_insn_modrm(...) >= 3` rejects both `mod == 3` and negative `-EINVAL`.
- `entry.S:34-39`: `VCPU_processor(%rbx)` is Xen-assigned pCPU id (`int`, `>= 0`), shifted left by `IRQSTAT_shift` (6, matching 64-byte cacheline-aligned `irq_cpustat_t`) to index `irq_stat`. Not guest-controlled.
- `intr.c:66`: `event.vector = vector` assigns to `uint8_t` bitfield; `vector` originates from `hvm_vcpu_has_pending_irq` / `hvm_vcpu_ack_pending_irq` (`0..255`).
- `intr.c:124`: `intr.fields.prio = intack.vector >> 4`; `intack.vector` is `uint8_t`, so `>> 4` is `0..15`, fitting the 4-bit `prio` field.
- Leads: none.

## b. Guest-controlled array indices without array_index_nospec() / evaluate_nospec()
- Checked all array/table indexing across all four files:
  - `asid.c`: no array indexing.
  - `emulate.c`: no array indexing (`ctxt.ctxt.opcode` and `vmcb->exitcode` are switched on; `hvmemul_insn_fetch` / `x86emul_decode` live outside this chunk).
  - `entry.S`: `irq_stat` indexed by `VCPU_processor(%rbx)` (Xen-owned pCPU index, not guest-controlled). Speculative safety on VMEXIT is enforced via `SAVE_ALL` register zeroing, conditional IBPB, RSB overwrite, `MSR_SPEC_CTRL` restore, and serialising `stgi` (`entry.S:106-157`).
  - `intr.c`: no array indexing.
- Leads: none.

## c. Guest memory read twice (double fetch), copy_from_guest/copy_to_guest, guest_handle_okay
- `asid.c`, `entry.S`, `intr.c`: no direct guest memory reads or guest handle copies.
- `emulate.c:74-76,119-121`: `svm_get_insn_len()` and `svm_get_task_switch_insn_len()` fetch guest instruction bytes once into stack-local `ctxt.insn_buf` via `hvm_emulate_init_per_insn(&ctxt, NULL, 0)` (which prefetches from `hvm_get_insn_bytes` or `hvm_fetch_from_guest_linear` into `ctxt.insn_buf`), and `x86_decode_insn(&ctxt.ctxt, hvmemul_insn_fetch)` reads from that buffer. If a concurrent vCPU modifies guest code between VMEXIT and the fetch (TOCTOU against hardware execution), `svm_get_insn_len` validates decoded opcode/ModRM against `instr_enc` and injects `#GP` returning `0` on mismatch, and `svm_get_task_switch_insn_len` validates against allowed task-switch opcodes/ModRM and returns `0` (triggering `svm_crash_or_fault` in `svm.c:2828`), so a guest race cannot corrupt Xen state or advance RIP improperly beyond guest self-fault/crash.
- Leads: none.

## d. Locking, RCU, races with vCPU/domain teardown, use after free
- `asid.c:29-52`: `svm_asid_handle_vmrun()` runs only on `current` inside `svm_vmenter_helper` with interrupts disabled (`cli` at `entry.S:38`); operates exclusively on per-CPU `hvm_asid_data`, `current`'s VMCB, and `current`'s `n1asid`/`nv_n2asid` (cross-CPU flushes write `asid->generation = 0` via `write_atomic`, matched by `read_atomic` in `hvm_asid_handle_vmenter`).
- `emulate.c:55-161`: runs only on `current` in VMEXIT context (`ASSERT(v == current)` at `emulate.c:73`; verified all 16 callers of `svm_get_insn_len` pass `current`). Uses stack-local `ctxt` and per-CPU `x86_emulate_state` released via `x86_emulate_free_state(state)` before returning on every success path (and not acquired on `IS_ERR_OR_NULL` error return).
- `entry.S:27-165`: runs on `current` with softirq check performed after `cli` (`entry.S:38-40`) so a softirq raised concurrently cannot be missed before `VMRUN`. `clgi` at `entry.S:58` protects `MSR_SPEC_CTRL` updates and `last_spec_ctrl` cache coherency against interrupts/NMIs/MCs until `stgi` at `entry.S:157`.
- `intr.c:30-236`: runs on `current` in `svm_asm_do_resume` before `cli`. `hvm_vcpu_has_pending_irq`/`hvm_vcpu_ack_pending_irq` handle concurrent IRQ delivery atomically (e.g., `test_and_clear_bool`, `vpic_lock`, atomic vIRR bits), and `svm_intr_assist` loops only if an ack raced and returned `hvm_intsrc_none`. `v->arch.vm_event` dereference at `intr.c:139` is guarded by `vm_event_is_enabled(v)` (`v->arch.vm_event != NULL`).
- Leads: none.

## e. Reference counts (get_page/put_page, get_domain/put_domain, rcu_lock_domain, grants)
- Checked all four files: none of the 11 functions acquire or release page, domain, RCU, or grant references directly.
- Leads: none.

## f. Error paths that leave state half-updated
- `asid.c:39-45`: disabled-ASID early return sets both `vmcb_set_asid(vmcb, 1)` (clearing `cleanbits.asid`) and `vmcb->tlb_control` (flush) cleanly.
- `emulate.c:77-78,122-123`: if `x86_decode_insn()` returns `ERR_PTR`, `state` is not marked in use (`x86_decode_insn` returns before setting `s->caller`), so returning `0` leaves no dangling state; caller handles `0` by skipping RIP advance / injecting fault or crashing.
- `emulate.c:99-106`: on opcode/ModRM mismatch, `x86_emulate_free_state(state)` was already called at line 82; injects `#GP(0)` and returns `0`.
- `emulate.c:139-145`: on task-switch opcode/ModRM mismatch, sets `emul_len = 0`, breaks out, calls `x86_emulate_free_state(state)` at line 158, and returns `0`.
- `intr.c:36-40`: in `svm_inject_nmi()`, when `vnmi_enable` is set, writing `vmcb->_vintr.fields.vnmi_pending = true` directly without `vmcb_set_vintr()` omits clearing `vmcb->cleanbits.tpr` (fixed upstream later in commit `0e7b01ce3b` after AMD APM Vol2 rev 3.46 clarified vNMI fields are covered by the TPR cleanbit). Reviewed for security impact: affects only delivery timing of an NMI to the guest itself (delayed until next `cleanbits.tpr` clear) and cannot corrupt Xen, leak cross-domain data, escalate privilege, or crash/hang the host. Not a security lead.
- `intr.c:212-235`: `svm_intr_assist()` checks `vmcb->event_inj.v` and `intblk` before calling `hvm_vcpu_ack_pending_irq`, so an IRQ is never acknowledged and dropped without injection.
- Leads: none.

## g. Hypercall continuations and preemption (unbounded work)
- No hypercall continuations in this chunk.
- Loops checked:
  - `entry.S:29-54,159,164`: `.Lsvm_do_resume` loops on pending softirqs (which calls `do_softirq`, allowing preemption/rescheduling) and on nested HAP `nv_p2m == NULL` shootdown retry (which re-enables interrupts via `sti` and calls `nsvm_vcpu_switch`; unreachable under Qubes defaults because nested virt is disabled).
  - `intr.c:145-219`: `do { ... } while ( intack.source == hvm_intsrc_none );` retries only when `hvm_vcpu_has_pending_irq()` observed a pending source and `hvm_vcpu_ack_pending_irq()` lost a race or cleared it. Each iteration runs only when a source state actually disappeared concurrently (`nmi_pending`/`mce_pending` cleared, `vpic_intack` returned `-1` only when `int_output` became 0, `vlapic_ack_pending_irq` always returns 1, `hvm_intsrc_vector` always returns non-none). Cannot spin unboundedly on guest input.
- Leads: none.

## h. ASSERT()-only checks, BUG(), BUG_ON(), domain_crash(), panic()
- `emulate.c:26-42`: `BUG()` at `emulate.c:40` is strictly inside `#ifndef NDEBUG` (compiled out in Qubes release builds where `CONFIG_DEBUG` is not set). Even in debug builds, all 16 call sites of `svm_get_insn_len` pass exitcodes in the allowed ranges (CR/DR, IDTR..TR, RDTSC..MSR, VMRUN..XSETBV, CR0_SEL_WRITE, EXCEPTION_BP).
- `emulate.c:73`: `ASSERT(v == current)` is debug-only and holds for all 16 call sites.
- `entry.S:32`: `ASSERT_NOT_IN_ATOMIC` is debug-only (`#ifndef NDEBUG`).
- `intr.c:47,68`: `ASSERT(!vmcb->event_inj.v)` is debug-only and enforced at runtime by `if ( unlikely(vmcb->event_inj.v) || intblk )` at `intr.c:212` before calling `svm_inject_nmi` or `svm_inject_extint`.
- `intr.c:78`: `ASSERT(intack.source != hvm_intsrc_none)` is debug-only and enforced by callers at `intr.c:147` and `intr.c:234`.
- `intr.c:91`: `ASSERT(gvmcb != NULL)` is debug-only and inside `if ( nestedhvm_enabled(v->domain) )` (disabled under Qubes defaults; and `nv_vmentry_pending` is only set after `nestedsvm_vmcb_map` succeeds in `svm.c:2126-2133`).
- `intr.c:166`: `ASSERT(nestedhvm_enabled(v->domain))` is debug-only; `hvm_intblk_svm_gif` is only returned by `nhvm_interrupt_blocked()` when `nestedhvm_enabled(v->domain)` is true (`hvm.c:3896`).
- `intr.c:193`: `panic("%s: nestedsvm_vcpu_interrupt can't handle value %#x\n", __func__, rc)` is gated by `nestedhvm_enabled(v->domain) && nestedhvm_vcpu_in_guestmode(v)` (off under Qubes defaults), and `nestedsvm_vcpu_interrupt()` (`nestedsvm.c:1414-1457`) can only return `NSVM_INTR_MASKED`, `NSVM_INTR_NOTHANDLED`, `NSVM_INTR_FORCEVMEXIT`, or `NSVM_INTR_NOTINTERCEPTED`—all four handled by the switch.
- `intr.c:221-230`: Checked `hvm_intsrc_mce` handling vs `vmx/intr.c:316`: `svm_intr_assist()` has no `else if ( intack.source == hvm_intsrc_mce )` branch, so if `v->arch.mce_pending` were set on an AMD HVM/PVH guest, `svm_intr_assist()` would route it into `svm_inject_extint(v, X86_EXC_MC)` (injecting vector 18 as `X86_ET_EXT_INTR` instead of `X86_ET_HW_EXC`). Verified reachability: `v->arch.mce_pending` is only set by `inject_vmce()` (`vmce.c:413`), whose sole caller is `mc_memerr_dhandler()` (`mcaction.c:122`), which is only registered in `intel_mce_dhandlers` (`mce_intel.c:358,849`) and never registered on AMD (`mce_amd.c`), and `do_mca` is gated by `xsm_do_mca(XSM_PRIV)` (`mce.c:1362`, dom0-only). Thus unreachable on AMD SVM under Qubes defaults and not attacker-triggerable.
- Leads: none.

## i. Uninitialised data copied to a guest
- `asid.c`, `emulate.c`: do not copy structures to guest memory.
- `entry.S:85-104`: restores guest GPRs from `cpu_user_regs` (previously saved from guest or zero-initialized at vCPU creation); `SPEC_CTRL_COND_VERW` scrubs microarchitectural buffers (MDS/TSA) and `DO_SPEC_CTRL_DIV` scrubs Zen1 divider state when applicable before `vmrun`.
- `intr.c:42,63`: `event.raw = 0` explicitly zeroes all fields (including reserved bits and `ec`) of `intinfo_t` before populating `v`, `type`, `vector`.
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH; state of other vCPUs
- All four files are HVM/PVH AMD SVM-only (`CONFIG_AMD_SVM` under `CONFIG_HVM`; PV guests do not execute SVM paths).
- 16-bit / 32-bit / 64-bit guest modes inside HVM/PVH:
  - `emulate.c`: `hvm_emulate_init_per_insn()` sets `lma`, `addr_size`, and `sp_size` from guest EFER/CS/SS attributes, so `x86_decode_insn()` decodes 16/32/64-bit instructions accurately.
  - `entry.S`: `VMRUN` handles 16/32/64-bit guest transitions in hardware; `svm_vmexit_handler` immediately runs `hvm_sanitize_regs_fields(regs, !(vmcb_get_efer(vmcb) & EFER_LMA) || !(vmcb->cs.l))` (`svm.c:2516`) to truncate upper 32-bit register halves outside 64-bit mode.
  - `asid.c` and `intr.c`: operate exclusively on `current` (no cross-vCPU VMCB access).
- Leads: none.

## k. XSM checks for stub domains or driver domains
- None of the 11 functions implement hypercalls or privileged management interfaces; they are internal SVM CPU-bringup, VMRUN/VMEXIT, instruction-length decode, and interrupt-injection routines operating only on `current` (`vcpu`). No XSM checks are expected or missing here.
- Leads: none.

## l. Chunk's own XSA history (and completeness of fixes)
- From `xsa-history.tsv`: `asid.c`, `emulate.c`, and `intr.c` have no historical XSAs.
- `entry.S` has 6 historical XSAs:
  1. **XSA-254** (Spectre/Meltdown, `13682ca8c94b` +5): `SAVE_ALL` (`entry.S:106`) saves and zeroes all guest GPRs on VMEXIT (preventing guest register values from influencing Xen speculative gadgets), `DO_OVERWRITE_RSB` (`entry.S:133`) stuffs the RSB, and `svm_vmentry_spec_ctrl`/`svm_vmexit_spec_ctrl` manage `MSR_SPEC_CTRL`. Verified: `SAVE_ALL` clears `rdi, rsi, rdx, rcx, rax, r8-r15, rbx, rbp` (`CONFIG_FRAME_POINTER` is off in r44 `.config`), and `svm_vmexit_spec_ctrl` runs before `stgi` and any `ret`/`call *`/`jmp *`.
  2. **XSA-404** (Straight-Line Speculation / Retbleed / RSB, `8a2cc1ed1aee`): `DO_OVERWRITE_RSB` places `int3` after each `call` (`spec_ctrl_asm.h:123`) and adjusts CET shadow stack (`CONFIG_XEN_SHSTK=y`, `spec_ctrl_asm.h:132-140`).
  3. **XSA-407** (Retbleed / BTC / IBPB-on-entry, `53a570b28569` +4): `svm_vmexit_cond_ibpb` (`entry.S:117-126`) issues `MSR_PRED_CMD = PRED_CMD_IBPB` when `SCF_entry_ibpb` is set in `CPUINFO_scf(%rsp)` and `X86_FEATURE_IBPB_ENTRY_HVM` is enabled. Verified `%rdx == 0` on entry from `SAVE_ALL` (`xor %edx, %edx`) and `GET_CURRENT(bx)` does not touch `%rdx`; also verified `svm_vmexit_cond_ibpb` does not clobber `%rsp` or `%rbx`.
  4. **XSA-439** (Zenbleed / Zen1 DIV leakage, `b5926c6ecf05` +3): `ALTERNATIVE "", DO_SPEC_CTRL_DIV, X86_FEATURE_SC_DIV` at `entry.S:75` executes `mov $1, %eax; div %al` after `clgi` and `svm_vmentry_spec_ctrl`, before popping guest GPRs and `vmrun`. Verified `%rax` is overwritten later at `entry.S:90` (`mov VCPU_svm_vmcb_pa(%rbx), %rax`) and `div %al` does not clobber `%rdx` or `%rbx`.
  5. **XSA-455** (BTC/SRSO IBPB-on-entry checked wrong variable, `c62673c4334b` +9, `489d93cd0f`): `svm_vmexit_cond_ibpb` at `entry.S:118` tests `$SCF_entry_ibpb` against `CPUINFO_scf(%rsp)` (the fixed field, not `CPUINFO_xen_spec_ctrl`), and `CPUINFO_last_spec_ctrl`/`CPUINFO_xen_spec_ctrl` are 32-bit `mov`s matching `unsigned int` in `struct cpu_info` (`45dac88e78`). Checked: on AMD, `X86_FEATURE_SC_MSR_PV` and `X86_FEATURE_SC_MSR_IDLE` are never set (`spec_ctrl.c:1966,2157`), so `last_spec_ctrl` cannot drift out of sync with hardware `MSR_SPEC_CTRL` between `svm_vmentry_spec_ctrl` and `svm_vmexit_spec_ctrl`.
  6. **XSA-471** (Transitive Scheduler Attacks, `578b34adb1cc` +4): `SPEC_CTRL_COND_VERW` at `entry.S:102` runs immediately before `vmrun` after all guest GPRs are popped (`%rsp` points at `CPUINFO_error_code`, matching the macro's default `STK_REL(CPUINFO_scf, CPUINFO_error_code)` and `STK_REL(CPUINFO_verw_sel, CPUINFO_error_code)` offsets, clobbering only EFLAGS while GIF=0).
- Also checked post-r44 upstream commits on these 4 files:
  - `asid.c` already includes commit `68871b1f9b` ("Always flush TLB using TLB_CTRL_FLUSH_ALL") in r44 (line 51).
  - `intr.c` lacks post-r44 commit `0e7b01ce3b` ("Adjust vNMI handling to update the cleanbit")—evaluated above as guest-only NMI delivery timing bug without security/host impact.
  - `entry.S` lacks post-r44 commit `df8d101a38` ("Work around VMRUN's corruption of VMCB.INTR_SHADOW")—guest-only FRED `INTR_SHADOW` correctness bug on AMD Zen, no security/host impact.
- Leads: none.
