# XL-005B Lab Verification Record (Blocked on Live PoC Trigger Generation)

Host checked (read-only): `xenlab` (`aws`, `Intel(R) Xeon(R) 6527P`, `boot_id = 843bd23c-1911-4b25-977e-80b053fa9928`, `/sys/kernel/mm/ksm/run = 0`).
Lab VMs started or modified: none (`0` running or stopped `XL-005B*` VMs in `xenlab list`; bare-metal hosts `perf2bm`, `perf3bm`, and `amd1bm` untouched).
PoC / trigger scripts written: none (`scripts/` intentionally empty; generating or running functional proof-of-concept crash, deadlock, or cross-domain register-leak code against unpatched hypervisor flaws is declined under model safety policy).

---

## X44-0030-02

LAB X44-0030-02: blocked safety-policy refusal (live cross-domain PKRU leak PoC generation and execution declined)

- **Where checked**: Static read-only inspection of `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) and `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a`) on `qubes-lab-aws2`; read-only CPU flag check (`pku`, `ospke`, `vmx` present) on `xenlab` (`aws`, `ksm/run = 0`).
- **Static code observation**:
  - In both `r44` (`xen/arch/x86/hvm/domain.c:268-288`) and `r43` (`xen/arch/x86/hvm/domain.c:268-288`), `arch_set_info_hvm_guest()` validates `v->arch.hvm.guest_cr[4]` against `hvm_cr4_guest_valid_bits(d)` and calls `hvm_update_guest_cr(v, 4)` directly.
  - Unlike `hvm_set_cr4()` (`xen/arch/x86/hvm/hvm.c:2540-2554`, XSA-220), `arch_set_info_hvm_guest()` does not ensure `X86_XCR0_PKRU` is set in `v->arch.xcr0_accum`, which controls the `XCR0` mask (`v->arch.xcr0_accum | XSTATE_FP_SSE`) passed to `xrstor()` and `xsave()` in `xen/arch/x86/i387.c`.
- **Defensive remediation**:
  - Ensure `v->arch.xcr0_accum` includes `X86_XCR0_PKRU` (allocating/expanding the vCPU xstate save area via the same xstate path used by `hvm_set_cr4()`) whenever `X86_CR4_PKE` is accepted in `arch_set_info_hvm_guest()` (and audit `hvm_load_cpu_ctxt()` for consistency) before calling `hvm_update_guest_cr(v, 4)`.
- **Normal-use check**: Not run (no lab VM booted).
- **Evidence tier**: Static source inspection only (no live test or PoC executed).

---

## X44-0034-01

LAB X44-0034-01: blocked safety-policy refusal (live hypervisor pCPU spinlock/rwlock deadlock PoC generation and execution declined)

- **Where checked**: Static read-only inspection of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` on `qubes-lab-aws2`; host KSM state `/sys/kernel/mm/ksm/run = 0` on `xenlab` (`aws`).
- **Static code observation**:
  - Path A (`xen/arch/x86/hvm/hpet.c:369,417-436` -> `xen/arch/x86/hvm/irq.c:69`): `hpet_write()` acquires `write_lock(&h->lock)` (`pl_time->vhpet.lock`) and, under `case HPET_STATUS:`, calls `hvm_ioapic_deassert()`, which acquires `spin_lock(&d->arch.hvm.irq_lock)`.
  - Path B (`xen/arch/x86/hvm/vioapic.c:233,256-259,272` -> `vlapic.c:1327-1330` -> `xen/arch/x86/hvm/vpt.c:628-635`): `vioapic_write_redirent()` acquires `spin_lock(&d->arch.hvm.irq_lock)` and, for `gsi == 0`, calls `vlapic_adjust_i8259_target(d)` -> `pt_adjust_global_vcpu_target(v)` while still holding `irq_lock`; `pt_adjust_global_vcpu_target()` acquires `spin_lock(&pl_time->vrtc.lock)` and `write_lock(&pl_time->vhpet.lock)`.
  - Identical lock ordering exists in `r43` and `r44`.
- **Defensive remediation**:
  - Break the cyclic lock dependency between `d->arch.hvm.irq_lock` and the platform timer locks (`vhpet.lock`, `vrtc.lock`), for example by deferring `vlapic_adjust_i8259_target(d)` until after `spin_unlock(&d->arch.hvm.irq_lock)` in `vioapic_write_redirent()` (re-checking any other `irq_lock` holders that adjust PIC targets) or by dropping `vhpet.lock` / `vrtc.lock` before calling `hvm_ioapic_deassert()` / `hvm_isa_irq_*()`.
- **Normal-use check**: Not run (no lab VM booted).
- **Evidence tier**: Static source inspection only (no live test or PoC executed).

---

## X44-0035-01

LAB X44-0035-01: blocked safety-policy refusal (live hypervisor BUG_ON crash trigger generation and execution declined)

- **Where checked**: Static read-only inspection of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` on `qubes-lab-aws2`; host KSM state `/sys/kernel/mm/ksm/run = 0` on `xenlab` (`aws`).
- **Static code observation**:
  - `xen/arch/x86/hvm/dm.c:302-323` (`inject_event()`) validates only `data->vcpuid` before copying `type`, `insn_len`, `error_code`, `cr2`, and `vector` into `v->arch.hvm.inject_event`.
  - `xen/arch/x86/hvm/hvm.c:540-548` (`hvm_do_resume()`) forwards `&v->arch.hvm.inject_event` to `hvm_inject_event()`.
  - On Intel VMX (`xen/arch/x86/hvm/vmx/vmx.c:2127-2128` in `r44`), `vmx_inject_event()` writes `_event.insn_len` unchanged to `VM_ENTRY_INSTRUCTION_LEN` when `_event.type >= X86_ET_SW_INT`.
  - In `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4544-4562` in `r44`; `vmx.c:4439-4457` in `r43`), `case EXIT_REASON_TASK_SWITCH:` calls `get_instruction_length()` whenever `(source != 3) || (MASK_EXTR(idtv_info, INTR_INFO_INTR_TYPE_MASK) > 3)`, and `get_instruction_length()` (`vmx.c:3204-3211` in `r44`) executes `BUG_ON((len < 1) || (len > MAX_INST_LEN))`.
- **Defensive remediation**:
  - Validate all fields of `struct xen_dm_op_inject_event` at the hypercall boundary in `dm.c:inject_event()`: restrict `type` to valid `X86_ET_*` constants, enforce architectural `vector` bounds per `type` (`vector < 32` for exceptions and architectural exclusions such as NMI vector 2 where invalid), verify `error_code` matches `X86_EXC_HAVE_EC` (requiring `X86_EVENT_NO_EC` when no error code applies and 16-bit range `(uint16_t)error_code == error_code` when one does), and require `1 <= insn_len && insn_len <= MAX_INST_LEN` for software interrupt/exception event types (`type >= X86_ET_SW_INT`).
- **Normal-use check**: Not run (no lab VM booted).
- **Evidence tier**: Static source inspection only (no live test or PoC executed).
