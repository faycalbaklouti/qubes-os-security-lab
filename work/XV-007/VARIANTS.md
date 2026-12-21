# XV-007: similar code and variants for leads of XF44-0058 through XF44-0067

All 38 leads were non-refuted (31 distinct non-refuted defects plus 7 duplicates), so I ran 34 `xenidx.py similar` searches (covering every distinct non-refuted function) and 72 `xenidx.py query` searches (two per distinct defect pattern, 106 runs total, `-k 10`, `XENIDX_THREADS=4`, saved verbatim in `xenidx-runs.txt`) against `r44`, and inspected the top hits alongside targeted source greps across SVM, `xstate.c`, `vioapic.c`, `rtc.c`, `hpet.c`, `hvm.h`, and `nestedsvm.c`.

Three new variant locations were identified, listed first, followed by the related top hits checked and set aside.

## LEAD V-007-01 | xen/arch/x86/hvm/vioapic.c:652 | Lockless vioapic_reset() and hpet_reset() during hvm_s3_suspend() zero live vioapic->domain and HPET state without irq_lock or h->lock

VERDICT V-007-01: needs-lab

- Variant of `X44-0064-02` found via `SIMILAR X44-0064-02` (`vioapic_reset`, score `0.8330`) and `QUERY X44-0064-02a/b` (`hvm_s3_suspend`, `vpic_reset`, `pit_reset`).
- Reach: Same as `X44-0064-02` — any HVM qube's 1-vCPU PV64 stub domain (`src->target == d`) calling `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE, 3)` (`hvm.c:4275-4276` -> `hvm_s3_suspend()`, `hvm.c:4040-4074`).
- Defect: Inside `hvm_s3_suspend()` (`hvm.c:4064-4069`), `domain_lock(d)` is held, but neither `d->arch.hvm.irq_lock` nor `hpet->lock` nor `rtc->lock` is held:
  1. `vioapic_reset(d)` (`vioapic.c:636-671`) executes `memset(vioapic, 0, offsetof(typeof(*vioapic), redirtbl))` (`652`), zeroing `vioapic->domain`, `vioapic->nr_pins`, and `vioapic->base_gsi` before restoring them at lines `667-669`. Because `rtc_reset(d)` (`4067`, which also leaves `rtc` `update_timer`/`alarm_timer` active) and `hpet_reset(d)` (`4069`) run *after* `vioapic_reset(d)` (`4065`), an asynchronous RTC timer (`rtc_update_irq()` -> `hvm_isa_irq_assert()` -> `vioapic_irq_positive_edge()` -> `vioapic_deliver()`, `vioapic.c:500-519`, holding `irq_lock` only) can run concurrently with line `652` and read `vioapic->domain == NULL` (via `vioapic_domain(vioapic)`).
  2. `hpet_reset(d)` (`hpet.c:773-780`) calls `hpet_deinit(d)` (which acquires and releases `write_lock(&h->lock)`), then calls `hpet_set(domain_vhpet(d))` (`779`) **without** `h->lock` (overwriting `h->pt[i].source = PTSRC_isa`, `735`, and timer config registers).
  3. Note that tracker `proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening/staging-03-xen-hvm-s3-resume-lock.patch` only added `domain_lock(d)` to `hvm_s3_resume()` to block concurrent resume, leaving the race between `hvm_s3_suspend()` (`vioapic_reset`) and asynchronous host timers (RTC/HPET) or `XEN_DMOP_set_isa_irq_level` / `XEN_DMOP_set_pci_intx_level` unaddressed.
- Effect: Concurrent `vioapic_deliver()` reading `vioapic->domain == NULL` causes a NULL pointer dereference in Xen (host panic).
- Newer code and earlier reports: Unchanged in `r43`, `r44`, `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. Not fixed by `hvm-s3-vioapic-dmop-hardening`.
- What a lab test should observe: In an HVM guest with a 1-vCPU stub domain and active vRTC alarm/update timers (unmasked on vIO-APIC GSI 8), repeatedly invoke `HVM_PARAM_ACPI_S_STATE = 3` / `0` while the RTC timers fire (or with a diagnostic window between `vioapic.c:652` and `669`), and observe a Xen NULL pointer dereference in `vioapic_deliver()` when `vioapic->domain` is `NULL`.

## LEAD V-007-02 | xen/arch/x86/xstate.c:396 | xrstor() #GP recovery resets xstate_bv and retries XRSTOR without re-running the AMD cpu_bug_fpu_ptrs clear

VERDICT V-007-02: code-note

- Variant of `X44-0065-01` found via `SIMILAR X44-0065-01` (`xen/arch/x86/xstate.c:xrstor`, score `0.9153`) and `QUERY X44-0065-01b` (`xrstor`, score `0.7696`).
- Reach: AMD CPUs with `cpu_bug_fpu_ptrs` (`!X86_FEATURE_RSTR_FP_ERR_PTRS`, pre-Zen / Zen 1 AMD CPUs, `cpu/amd.c:1110-1111`) with XSAVE enabled (`cpu_has_xsave` true, default on modern AMD CPUs). However, injecting a faulting `xsave_area` (`mxcsr & ~mxcsr_mask != 0` alongside `fsw & ~fcw & 0x3f != 0`) requires `VCPUOP_initialise` (`VGCF_i387_valid`) on a **2+-vCPU PV64 guest** (`domain.c:1250`), or a dom0 `hvm_load_cpu_ctxt()` restore (`hvm.c:1187`). Under Qubes defaults, PV64 domains are 1-vCPU stub domains (`libxl_dm.c:2085`, so vCPU 0 is already initialized and `VCPUOP_initialise` cannot be called by the guest on another vCPU), and HVM/PVH domains use `arch_set_info_hvm_guest()` which does not copy an FPU block.
- Defect: `xrstor()` (`xen/arch/x86/xstate.c:382-500`) runs the AMD `cpu_bug_fpu_ptrs` clear (`fnclex; ffree %st(7); fildl`) at lines `396-401` once *before* the fault-retry `for` loop (`408`), gated on `!(ptr->fpu_sse.fsw & ~ptr->fpu_sse.fcw & 0x003f)`. If a supplied FPU state sets an unmasked x87 exception (`fsw & ~fcw & 0x3f != 0`, skipping the clear) and also sets a reserved MXCSR bit (causing `xrstor` to `#GP`), Stage 1 (`465-487`) clears `xstate_bv &= ~mask` and `mxcsr &= mxcsr_mask` and `continue`s back to `xrstor` (which now sees `xstate_bv.X87 == 0` and initializes/skips loading FIP/FDP/FOP without having run the `cpu_bug_fpu_ptrs` clear).
- Effect: On affected AMD CPUs (with XSAVE enabled, unlike `X44-0065-01` which requires `!cpu_has_xsave`), a multi-vCPU PV64 guest could bypass the XSA-52 / XSA-172 x87 pointer clearing on `VCPUOP_initialise` and read the previous vCPU's x87 FIP/FDP/FOP pointers. Graded `code-note` because Qubes PV stub domains have only 1 vCPU (so no unprivileged Qubes guest can supply a corrupt FPU block to `vcpu_setup_fpu()`).
- Newer code and earlier reports: Identical in `r43`, `r44`, `dev-qubes` `119f9b8f47`, `staging` `4d908c5ec8`, and `stable-4.22` `59e7e39179`. No XSA or tracker entry found.

## LEAD V-007-03 | xen/arch/x86/hvm/svm/svm.c:2291 | svm_invlpga_intercept() invokes INVLPGA with zero ASID before first VMRUN or when asid=0

VERDICT V-007-03: code-note

- Variant of `X44-0060-02` found via `SIMILAR X44-0060-02` (`svm_invlpg`, score `0.8710`) and `QUERY X44-0060-02b` (`svm_invlpg`, `hvm_asid_handle_vmenter`).
- Reach: AMD SVM hosts with nested SVM enabled (off by default in Qubes) or `asid=0` (non-default; `opt_asid_enabled = true`).
- Defect: In `svm_invlpga_intercept()` (`xen/arch/x86/hvm/svm/svm.c:2287-2294`), when guest `ECX == 0`, it calls `svm_invlpga(linear, v->arch.hvm.n1asid.asid)` without checking whether `n1asid.asid == 0` (when `asid=0`), and when `ECX != 0`, it calls `svm_invlpga(linear, vcpu_nestedhvm(v).nv_n2asid.asid)` even when L1 has not yet run an L2 (`nv_n2asid.asid == 0`). Per AMD APM, `INVLPGA` with ASID `0` flushes host (ASID 0) TLB entries for `linear`, or if `INVLPGA` is unguarded against non-zero invalid ASIDs behaves unexpectedly. (In contrast, `svm_invlpg()` at `2312-2315` safely calls `hvm_asid_flush_vcpu(v)` instead of invoking hardware `invlpga`.)
- Effect: With nested SVM enabled (or `asid=0`), an L1 guest executing `INVLPGA` with `nv_n2asid.asid == 0` flushes hypervisor ASID-0 TLB entries on the current pCPU (minor performance/correctness issue, no host crash).
- Newer code and earlier reports: Identical in `r43`, `r44`, `dev-qubes`, `staging`, `stable-4.22`.

---

## Top xenidx hits checked and set aside

- `xen/arch/x86/hvm/svm/emulate.c:svm_get_task_switch_insn_len` and `svm_get_insn_len` (hits for `X44-0060-01` / `X44-0061-01`): On SVM, `VMEXIT_TASK_SWITCH` (`svm.c:2795-2830`) decodes the guest instruction stream via `svm_get_task_switch_insn_len()` and returns `0` -> `goto crash_or_fault` instead of `BUG_ON`; `svm_nextrip_insn_length()` only has a `#ifndef NDEBUG` `BUG()`. `svm_inject_event()` (`svm.c:1233-1360`) writes `vmcb->nextrip = regs->rip + _event.insn_len` without hitting a release `BUG_ON`.
- `xen/arch/x86/hvm/svm/svm.c:svm_invlpg` and `svm_vmenter_helper` (hits for `X44-0060-02` and `X44-0061-02`): `svm_invlpg()` (`svm.c:2312-2315`) delegates to `hvm_asid_flush_vcpu(v)` (safe when `asid == 0`), and SVM NPT does not use a separate `INVEPT` block skipped behind `cpu_has_vmx_vpid`.
- `xen/arch/x86/hvm/vlapic.c:vlapic_reg_write` (`APIC_LVT0`, `vlapic.c:881-885`, hit for `X44-0064-04`): Calls `vlapic_adjust_i8259_target(v->domain)` without holding `d->arch.hvm.irq_lock`, so no AB-BA inversion on the `vlapic_reg_write` path (unlike `vioapic_write_redirent` at `vioapic.c:258`).
- `xen/arch/x86/emul-i8254.c` (hit for `X44-0064-04` and `X44-0064-02`): `pit_reset()` (`emul-i8254.c:623-633`) properly acquires `spin_lock(&pit->lock)`, and `emul-i8254.c` does not call `hvm_isa_irq_assert`/`deassert` while holding `pit->lock`.
- `xen/arch/x86/hvm/vpic.c:vpic_intercept_elcr_io` (`369-403`, hit for `X44-0064-01`): `vpic->elcr` is a separate `uint8_t` field (not sharing a bitfield byte with `poll`/`init_state`/`int_output`), so an unlocked byte write cannot corrupt adjacent bitfields or hit `BUG_ON(irq < 0)`.
- `xen/arch/x86/include/asm/hvm/hvm.h` (all other `alternative_call` / `alternative_vcall` wrappers, hits for `X44-0067-01` and `X44-0067-02`): Checked every wrapper in `hvm.h` (`449-851`). No other non-void wrapper uses `alternative_vcall` and drops its return value, and every optional hook (`get_nonreg_state`, `set_nonreg_state`, `update_vlapic_mode`, `sync_pir_to_irr`, `altp2m_*`, `vmtrace_*`, `enable_msr_interception`, `get_insn_bytes`) is NULL-checked before invocation; only `hvm_pi_update_irte` (`839`) omits the NULL check.
- `xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_vcpu_destroy` and `nsvm_hap_walk_L1_p2m` (hits for `X44-0062-01` and `X44-0063-13`): `nsvm` frees VMCBs via `free_xenheap_page` (SVM VMCBs have no per-CPU VMCS cache requiring cross-pCPU `VMCLEAR`), and `nsvm_hap_walk_L1_p2m()` translates via `paging_ga_to_gfn_cr3()` without reading `EXIT_QUALIFICATION` or mutating VMCS exit state.
- `xen/common/compat/memory.c` / `xen/arch/x86/hvm/emulate.c:hvmemul_linear_to_phys` (hits for `X44-0066-01`): Already catalogued in `XV-002/VARIANTS.md` as `V-002-01` and `V-002-02`.
