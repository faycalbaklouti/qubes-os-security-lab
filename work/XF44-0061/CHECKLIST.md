# Bug-Class Checklist — X44-0061 (`xen/arch/x86/hvm/vmx/vmx.c:4175-5043`)

## Scope Note Check (`scope.tsv`)

`scope.tsv` lists `xen/arch/x86/hvm/vmx/vmx.c` as class `G` with reachability note:
"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default".

Checked against `vmx.c:4175-5043`:
- Class `G` matches: every HVM and PVH qube on Intel hardware reaches `vmx_vmexit_handler()` on every VM exit (`entry.S:82`) and `vmx_vmenter_helper()` on every VM entry (`entry.S:108`).
- Reachability note omissions/refinements:
  1. PV64 Linux stub domains (running QEMU for HVM qubes including `sys-net` and `sys-usb` via `qubes-core-admin/templates/libvirt/xen.xml:195-202`) inject unvalidated event descriptors via `XEN_DMOP_inject_event` (`xen/arch/x86/hvm/dm.c:302-323`) -> `hvm_do_resume()` (`hvm.c:545`) -> `vmx_inject_event()` (`vmx.c:2127-2128`), which feed `VM_EXIT_INSTRUCTION_LEN` and `IDT_VECTORING_INFO` in `vmx_vmexit_handler()` (`vmx.c:4559-4562`).
  2. PCI-passthrough driver domains (`sys-net`, `sys-usb`) additionally reach `vmx_pi_do_resume()` (`vmx.c:4944-4945`, when VT-d posted interrupts are active) and the non-noop branch of `vmx_wbinvd_intercept()` (`vmx.c:4754` -> `3865`, when `cache_flush_permitted(d)` is true and `iommu_snoop` is false).
  3. The LBR/LER fixup helpers (`lbr_tsx_fixup`, `sign_extend_msr`, `ler_to_fixup`, `lbr_fixup`, lines `4878-4927`) are only reached on Intel Haswell/Broadwell steppings meeting `lbr_tsx_fixup_check()` (`vmx.c:3349`) or `ler_to_fixup_check()` (`vmx.c:3404`) after a guest enables `IA32_DEBUGCTL.LBR`.
  4. `altp2m`, `vm_event`/monitor, `debugger_attached` (`gdbsx`), shadow paging (`#PF`, `INVLPG`), `vmx_realmode` (on CPUs with unrestricted guest), `opt_hvm_fep` (`#UD`), and `nestedhvm` paths inside `vmx_vmexit_handler()` and `vmx_vmenter_helper()` are off by default under Qubes OS.

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- `vmx_vmexit_handler`:
  - `perfc_incra(vmexits, (uint16_t)exit_reason)` (`vmx.c:4216`) and `perfc_incra(cause_vector, vector)` (`vmx.c:4379`): `CONFIG_PERF_COUNTERS` is not set in Qubes `r44/xen/.config`; even when enabled, `perfc_incra()` (`xen/include/xen/perfc.h:65-67`) bounds-checks against `PERFC_LAST_x - PERFC_x` (`VMX_PERF_EXIT_REASON_SIZE = 76`, `VMX_PERF_VECTOR_SIZE = 0x20`).
  - `altp2m` `EPTP_INDEX` (`vmx.c:4262`) -> `p2m_set_altp2m(v, idx)` (`p2m.h:912` `BUG_ON(idx >= v->domain->nr_altp2m)`): unused `EPTP_LIST` slots hold `INVALID_MFN`, so hardware rejects out-of-range `VMFUNC` leaf 0 with `EXIT_REASON_VMFUNC`; altp2m is disabled by default in Qubes.
  - `EXIT_REASON_TASK_SWITCH` (`vmx.c:4545-4569`): `source = (exit_qualification >> 30) & 3` constrains `reasons[source]` to `0..3` (`ARRAY_SIZE(reasons) == 4`); `exit_qualification` passes bits `15:0` to `uint16_t tss_sel`; `inst_len` from `get_instruction_length()` (`vmx.c:3204-3211`) enforces `len >= 1 && len <= MAX_INST_LEN` via `BUG_ON`, which fails when `len == 0` from a stubdom-injected zero-length software event on `IA32_VMX_MISC[30] == 1` CPUs -> **LEAD X44-0061-01**.
  - `EXIT_REASON_EOI_INDUCED` (`vmx.c:4698-4704`): `exit_qualification` is passed as `u8 vector` to `vlapic_handle_EOI()` (`vlapic.c:461`), safely truncated to 0..255.
  - `EXIT_REASON_IO_INSTRUCTION` (`vmx.c:4706-4748`): `io_qual.size` is a 3-bit hardware bitfield (values 0, 1, 3 -> `bytes = io_qual.size + 1` = 1, 2, 4); `io_qual.port` is `uint16_t`.
- `lbr_tsx_fixup` (`vmx.c:4878-4902`): `lbr_from_end = MSR_P4_LASTBRANCH_0_FROM_LIP (0x680) + NUM_MSR_P4_LASTBRANCH_FROM_TO (16) = 0x690` (no overflow); loop terminates on `msr < msr_area + msr_count && msr->index < lbr_from_end` where `msr_count = msr_save_count <= PAGE_SIZE / sizeof(struct vmx_msr_entry)`.
- `sign_extend_msr`, `ler_to_fixup`, `lbr_fixup` (`vmx.c:4904-4927`): no guest-controlled sizes, counts, or indices.
- `vmx_vmenter_helper` (`vmx.c:4930-5033`): `altp2m` loop bounds `i < currd->nr_altp2m` (`vmx.c:5001`); `inv` counter increments by at most `2 + currd->nr_altp2m` (no overflow).
- Leads produced: **LEAD X44-0061-01**.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `vmx.c:4175-5043`:
  - `reasons[source]` (`vmx.c:4568`): `source = (exit_qualification >> 30) & 3` is bitmasked to `0..3` for a 4-element `static const uint8_t reasons[4]`, so out-of-bounds speculation is impossible even without `array_index_nospec()`.
  - `currd->arch.altp2m_eptp[i]` and `currd->arch.altp2m_p2m[i]` (`vmx.c:5003,5006`): `i` is a hypervisor loop counter `0 .. currd->nr_altp2m - 1`, not guest-controlled.
  - `msr_area` iteration in `lbr_tsx_fixup` (`vmx.c:4895`): pointer starts from `vmx_find_msr` (binary search over hypervisor-built sorted array with constant MSR index `0x680`), not guest-controlled.
  - `perfc_incra` (`vmx.c:4216,4379`): compiled out (`# CONFIG_PERF_COUNTERS is not set`).
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / unchecked guest handles
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest handle dereferences exist directly in `vmx.c:4175-5043`.
- All VMCS fields are read once per exit into local variables (`exit_reason`, `exit_qualification`, `intr_info`, `idtv_info`, `gpa`) and guest GPRs are read from the VM-exit stack frame `regs`.
- Leads produced: none.

### (d) Locking, RCU, vCPU/domain teardown races, UAF
- `vmx_vmexit_handler`:
  - Interrupts remain disabled across `vmx_do_extint`, `do_machine_check`, `do_nmi` (`vmx.c:4219-4245`) and are re-enabled at `local_irq_enable()` (`vmx.c:4248`) before any lock-acquiring handlers run.
  - `altp2m` (`vmx.c:4254-4280`): `p2m_set_altp2m(v, idx)` (`vmx.c:4279`) is called without `altp2m_list_lock(v->domain)` (unlike callers in `altp2m.c:227,508`). Destruction paths (`p2m_destroy_altp2m_by_id`) pause all other vCPUs (`domain_pause_except_self`), and `altp2m` is off by default under Qubes OS.
- `vmx_vmenter_helper`:
  - Runs with IRQs disabled (`cli` at `entry.S:93`).
  - `vmx_pi_do_resume(curr)` (`vmx.c:4945`) -> `vmx_pi_unblock_vcpu()` (`vmx.c:156-192`) uses `write_atomic` + `smp_rmb()` + `spin_lock_irqsave(pi_blocking_list_lock)` safely with IRQs off.
  - `ept->invalidate` test-and-clear (`vmx.c:4987-4989, 5007-5009`) uses atomic `cpumask_clear_cpu` (`lock btr`) followed by serializing `__invept()` while IRQs are disabled; concurrent `ept_sync_domain()` sends a synchronous IPI (`on_selected_cpus(..., 1)`) so any update after `cpumask_clear_cpu` forces immediate VM-exit.
  - **HOWEVER**, `if ( !cpu_has_vmx_vpid ) goto out;` (`vmx.c:4947-4948`) skips the entire `paging_mode_hap()` `__invept()` block (`vmx.c:4980-5020`), causing stale EPT paging-structure caches (potential UAF of freed EPT page-table pages and unmapped guest frames) whenever `vpid=0` or `!cpu_has_vmx_vpid` -> **LEAD X44-0061-02**.
- `lbr_tsx_fixup`, `sign_extend_msr`, `ler_to_fixup`, `lbr_fixup`: operate solely on `current`'s `msr_area` with IRQs disabled inside `vmx_vmenter_helper()`.
- Leads produced: **LEAD X44-0061-02**.

### (e) Reference counts
- No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map refcount operations occur directly in `vmx.c:4175-5043`.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- `vmx_vmexit_handler`:
  - Checked every `return`, `goto out`, and `goto exit_and_crash` path:
    - `altp2m` unknown EPTP (`vmx.c:4273-4275`): calls `domain_crash(v->domain); return;` (domain dying).
    - `vm_event` `vmexit_enabled` (`vmx.c:4289-4292`): `rc < 0` jumps to `exit_and_crash`; `rc > 0` returns early with vCPU paused for sync vm_event.
    - `VMX_EXIT_REASONS_FAILED_VMENTRY` (`vmx.c:4312-4313`): `vmx_failed_vmentry()` dumps VMCS and calls `domain_crash()`.
    - `EXIT_REASON_NOTIFY` (`vmx.c:4847-4848`): `if ( unlikely(exit_qualification & INTR_INFO_NMI_UNBLOCKED_BY_IRET) ) undo_nmis_unblocked_by_iret();` omits the `&& !(idtv_info & INTR_INFO_VALID_MASK)` guard present in `EXIT_REASON_EXCEPTION_NMI` (`4375`), `EXIT_REASON_EPT_VIOLATION` (`4766`), and `EXIT_REASON_PML_FULL` (`4817`). If a Notify VM exit occurs during IDT vectoring after an IRET that unblocked NMIs, re-setting `VMX_INTR_SHADOW_NMI` after `vmx_idtv_reinject()` (`4355`) leaves virtual NMI blocking inconsistent with the reinjected event (guest architectural bug or guest-only VM-entry failure / `domain_crash()`, no host or cross-domain impact).
    - `EXIT_REASON_EPT_MISCONFIG` (`vmx.c:4778-4779`): on `!ept_handle_misconfig(gpa)`, jumps to `exit_and_crash` (`4862-4870`), which injects `#UD` instead of calling `domain_crash()` when `vmx_get_cpl() != 0` (guest-only behavior; guests cannot directly create EPT misconfigurations).
    - `EXIT_REASON_MSR_READ` / `EXIT_REASON_MSR_WRITE` (`vmx.c:4628-4657`): `hvm_msr_read_intercept` and `hvm_msr_write_intercept` return only `X86EMUL_OKAY` or `X86EMUL_EXCEPTION` (or `domain_crash` + `X86EMUL_OKAY`).
    - `EXIT_REASON_CR_ACCESS` (`vmx.c:4620`): `hvm_mov_to_cr`, `hvm_mov_from_cr`, and `LMSW` inject `#GP(0)` internally when returning `X86EMUL_EXCEPTION`; `update_guest_eip()` is called only on `X86EMUL_OKAY`.
    - `EXIT_REASON_XSETBV` (`vmx.c:4805`): `hvm_handle_xsetbv()` injects `#GP(0)` on `rc != X86EMUL_OKAY`.
- `vmx_vmenter_helper`:
  - `stale_np2m` early `return false` (`vmx.c:4941-4942`) happens before any VMCS or state modification; `entry.S:110,191` re-enables IRQs and restarts `.Lvmx_do_vmentry`.
  - `!cpu_has_vmx_vpid` early `goto out` (`vmx.c:4947-4948`) leaves `ept->invalidate` unserviced and skips `__invept()` -> **LEAD X44-0061-02**.
- Leads produced: **LEAD X44-0061-02**.

### (g) Hypercall continuations and preemption
- `EXIT_REASON_VMCALL` (`vmx.c:4610-4615`): calls `hvm_hypercall(regs)` and advances RIP via `update_guest_eip()` only when return value is `HVM_HCALL_completed`; when `HVM_HCALL_preempted` (`support.h:109`), RIP is preserved so VMCALL re-executes after softirq/rescheduling.
- `EXIT_REASON_PAUSE_INSTRUCTION` (`vmx.c:4799-4802`): yields CPU via `vcpu_yield()`.
- `lbr_tsx_fixup` loop (`vmx.c:4895`): bounded by `NUM_MSR_P4_LASTBRANCH_FROM_TO = 16` iterations.
- `vmx_vmenter_helper` altp2m loop (`vmx.c:5001`): bounded by `currd->nr_altp2m <= MAX_ALTP2M` (altp2m off by default).
- Leads produced: none.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `WARN_ON()`, `domain_crash()`, `panic()`
- Checked every macro occurrence in `vmx.c:4175-5043` and direct callees:
  - `BUG_ON(!(intr_info & INTR_INFO_VALID_MASK))` (`vmx.c:4226`): hardware sets valid bit on all `EXIT_REASON_EXCEPTION_NMI` exits.
  - `BUG_ON(!(vector & INTR_INFO_VALID_MASK))` inside `vmx_do_extint()` (`vmx.c:3854` called from `4222`): hardware sets valid bit on `EXIT_REASON_EXTERNAL_INTERRUPT`.
  - `BUG_ON((len < 1) || (len > MAX_INST_LEN))` inside `get_instruction_length()` (`vmx.c:3209`, called directly from `vmx.c:4562`, `4574` and via `update_guest_eip()` from `4475, 4584, 4588, 4592, 4606, 4614, 4621, 4636, 4650, 4671, 4678, 4745, 4753, 4806`): for instruction-execution exits hardware guarantees `1..15`, **EXCEPT** at `EXIT_REASON_TASK_SWITCH` (`vmx.c:4559-4562`) where a stubdom-injected zero-length software event (`XEN_DMOP_inject_event`, `type` in `{4,5,6}`, `insn_len = 0`) on CPUs with `IA32_VMX_MISC[30] == 1` produces `VM_EXIT_INSTRUCTION_LEN == 0`, panicking the release host -> **LEAD X44-0061-01**.
  - `WARN_ON((source == 3) && !(idtv_info & INTR_INFO_VALID_MASK))` (`vmx.c:4553`): hardware sets `IDT_VECTORING_INFO` valid for IDT task-gate switches (`source == 3`).
  - `WARN_ON(exit_reason == EXIT_REASON_GETSEC)` (`vmx.c:4689`): `CR4.SMXE` is held 0 in `cr4_host_mask`, so `GETSEC` faults `#UD` before VM exit.
  - `ASSERT(cpu_has_vmx_virtual_intr_delivery)` (`vmx.c:4701`): compiled out in Qubes release build; `EXIT_REASON_EOI_INDUCED` only occurs when VID is enabled in secondary controls.
  - `ASSERT(hvmemul_cache_disabled(curr))` (`vmx.c:4938`): compiled out in release build; cache is disabled across all exit paths before VM entry.
  - `domain_crash()` sites (`vmx.c:4273, 4843, 4869` and `vmx_failed_vmentry:4010`, `vmx_handle_xsaves:4121`, `vmx_handle_xrstors:4127`): crash only `v->domain` (target guest), never the host. Note that `vmx.c:4681-4691` in `r44` lacks upstream commit `755c9fbbfe` (2026-09-22) handling `EXIT_REASON_SEAMCALL` and `EXIT_REASON_TDCALL`, so on TDX-capable hardware a CPL 0 guest executing `SEAMCALL`/`TDCALL` hits `exit_and_crash` (`domain_crash(v->domain)`, guest self-DoS only).
- Leads produced: **LEAD X44-0061-01**.

### (i) Uninitialised data copied to a guest
- `EXIT_REASON_RDTSCP` (`vmx.c:4603`): assigns `regs->rcx = v->arch.msrs->tsc_aux` (`uint32_t`, zero-extended to 64-bit).
- `EXIT_REASON_MSR_READ` (`vmx.c:4630,4635`): `uint64_t msr_content = 0;` initialized before `hvm_msr_read_intercept`, written to `eax`/`edx` via `msr_split()` only on `X86EMUL_OKAY`.
- `vmx_vmenter_helper` (`vmx.c:5028-5030`): writes `regs->rip`, `regs->rsp`, `regs->rflags | X86_EFLAGS_MBS` from `regs` (already sanitized by `hvm_sanitize_regs_fields()` on exit).
- No stack structs are copied to guest memory in this chunk.
- Leads produced: none.

### (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- `vmx_vmexit_handler` (`vmx.c:4188-4191`): reads `GUEST_CS_AR_BYTES` when `hvm_long_mode_active(v)` and calls `hvm_sanitize_regs_fields(regs, !(cs_ar_bytes & X86_SEG_AR_CS_LM_ACTIVE))`, zeroing upper 32 bits of `rbp, rbx, rax, rcx, rdx, rsi, rdi, rip, rflags, rsp` for all non-64-bit guest modes (compat, legacy 32-bit, 16-bit, real/vm86).
- PV guests do not enter VMX (`vmx_vmexit_handler` / `vmx_vmenter_helper` are HVM/PVH only), except that PV64 stub domains inject events into their target HVM vCPU via `XEN_DMOP_inject_event`, which are consumed on that target HVM vCPU's `vmx_do_resume` -> `vmx_vmexit_handler` -> **LEAD X44-0061-01**.
- `EXIT_REASON_TASK_SWITCH` (`vmx.c:4544-4571`) is reachable only from legacy 32-bit protected mode (`CR0.PE=1, EFER.LMA=0`), which both HVM and PVH guests can enter (e.g. during boot or by disabling long mode).
- `lbr_tsx_fixup` / `ler_to_fixup` / `vmx_vmenter_helper` operate exclusively on `current` vCPU (`v == current`).
- Leads produced: **LEAD X44-0061-01**.

### (k) XSM checks for stub domains and driver domains
- No `xsm_*` hooks are called directly inside `vmx.c:4175-5043`.
- Cross-boundary check of the stub-domain input path feeding `vmx_vmexit_handler`: `XEN_DMOP_inject_event` (`xen/arch/x86/hvm/dm.c:363,523-534`) checks `xsm_dm_op(XSM_DM_PRIV, d)` (`xen/include/xsm/dummy.h:93-95,712-716`), which explicitly grants a PV64 stub domain (`current->domain->target == d`) access to `inject_event()` without validating `insn_len`, reaching the host `BUG_ON` at `vmx.c:4562` -> `3209` -> **LEAD X44-0061-01**.
- Driver domains (`sys-net`, `sys-usb`) have `cache_flush_permitted(d) == true`, reaching `vmx_wbinvd_intercept()` (`vmx.c:4754` -> `3865`); gated by `!iommu_snoop` as designed.
- Leads produced: **LEAD X44-0061-01**.

### (l) Chunk's own XSA history (`xsa-history.tsv`)
Checked all XSAs in `xsa-history.tsv` touching `xen/arch/x86/hvm/vmx/vmx.c` (specifically those touching lines `4175-5043`):
- **XSA-110** (`28b4baacd599`, `exit_and_crash` CPL check at `4865-4869`): intact; CPL > 0 gets `#UD`, CPL 0 gets `domain_crash()`.
- **XSA-156** (`bd2239d9fa97`, unconditional `#DB` and `#AC` intercepts at `4383, 4505`): intact in `r44` (`HVM_TRAP_MASK` in `hvm.h:592-594`, `vmcs.c:1329`).
- **XSA-170** (`ffbbfda37782`, `vmx_vmenter_helper` / `RIP` sanitization): `hvm_sanitize_regs_fields` (`4191`) clears upper 32 bits of `rip` on non-64-bit exit; `vmx_vmenter_helper` writes `regs->rip`, `regs->rsp`, `regs->rflags | X86_EFLAGS_MBS`.
- **XSA-278** (`35cd5ba36751`, disallow VT-x instructions when nested virt disabled at `4659-4672`): intact; `nvmx_handle_vmx_insn()` (`vvmx.c:2071-2079`) checks `!nestedhvm_enabled(curr->domain)` and injects `#UD`.
- **XSA-308** (`1d3eb8259804`, SingleStep + STI/MovSS `#DB` workaround at `4412-4426`) and **XSA-518 / CVE-2026-79611** (`1017562ac0f2`, 2026-09-29, BTF fix to XSA-308): **XSA-518 is NOT applied in `r44` (`qubes-vmm-xen main 4.22.0-1`) or `r43` (`release4.3 4.19.6-9`)**! Both trees still carry the pre-XSA-518 code at `vmx.c:4412-4426` (`r43:4309-4323`) that sets `GUEST_PENDING_DBG_EXCEPTIONS |= DR_STEP` without checking `!(vmread(GUEST_IA32_DEBUGCTL) & IA32_DEBUGCTLMSR_BTF)`. This causes a guest-only VM-entry failure (`domain_crash(v->domain)`, e.g. guest userspace using `ptrace(PTRACE_SINGLEBLOCK)` crashing its own guest kernel), not a host crash or cross-domain breakout, and is already assigned XSA-518 and fixed in upstream Xen `1017562ac0f2`.
- **XSA-454** (`6a98383b0877`, clear upper GPR halves from 32-bit code at `4188-4191`): intact (`hvm_sanitize_regs_fields` runs unconditionally at VM exit entry).
- Other XSAs in `xsa-history.tsv` (`XSA-60, 100, 125, 191, 220, 267, 269, 273, 304, 412, 456`) touched functions outside lines `4175-5043` (`vmx_alloc_vlapic_mapping`, `vmx_msr_write_intercept`, `vmx_cpuid_policy_changed`, `vmx_get/set_segment_register`, `start_vmx`).
- Leads produced: none (XSA-518 is a known published XSA already fixed upstream in `1017562ac0f2`, with guest-only crash impact).
