# Findings — X44-0200

## LEAD X44-0200-01 | xen/common/wait.c:243 | check_wakeup_from_wait() and __prepare_to_wait() omit CET shadow stack save/restore, causing #CP host panic under CONFIG_XEN_SHSTK

- **Path from attacker to line:**
  Requires dom0 to have enabled `vm_event_monitor` on the guest via `XEN_DOMCTL_vm_event_op` (`xen/common/domctl.c:877` -> `vm_event_domctl` `xen/common/vm_event.c:705` -> `vm_event_enable` `vm_event.c:73`). Once enabled, guest traps/events fill the ring:
  1. Guest trap/VM-exit -> `monitor_traps()` (`xen/common/monitor.c:91`) -> `vm_event_claim_slot()` (`xen/include/xen/vm_event.h:81`) -> `__vm_event_claim_slot()` (`xen/common/vm_event.c:537`) -> `vm_event_wait_slot()` (`vm_event.c:508`) -> `wait_event(ved->wq, ...)`.
  2. `prepare_to_wait()` (`xen/common/wait.c:265`) -> `__prepare_to_wait()` (`xen/common/wait.c:148-177`) saves only `[%rsp, cpu_info)` to `wqv->stack`.
  3. `wait()` (`xen/common/sched/core.c:3485`) -> `schedule()` -> `sched_context_switch()` (`sched/core.c:2423,2437`) -> `context_switch()` / `continue_running()` (`xen/arch/x86/domain.c:2241,2246`) -> `reset_stack_and_call_ind()` -> `SHADOW_STACK_WORK` (`xen/arch/x86/include/asm/current.h:155-171`) unwinds the primary CET shadow stack back to its supervisor token.
  4. Consumer wakes the queued vCPU via `vm_event_wake_queued()` (`vm_event.c:166`) -> `wake_up_nr()` (`wait.c:93-108`).
  5. Rescheduled vCPU enters `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:523`) or `continue_pv_domain()` (`xen/arch/x86/x86_64/entry.S:699`) -> `CALL check_wakeup_from_wait()` (`wait.c:186`) -> `jmp .L_wq_resume` (`wait.c:243-248`) -> `RET` out of `__prepare_to_wait()` (`wait.c:178`).

- **What goes wrong:**
  In `__prepare_to_wait()` (`xen/common/wait.c:148-167`), only the regular stack is saved to `wqv->stack`, with no `rdsspq` or shadow-stack copy:
  ```c
      asm volatile (
          "push %%rbx; push %%rbp; push %%r12;"
          "push %%r13; push %%r14; push %%r15;"
          "sub %%esp,%%ecx;"
          "cmp %[sz], %%ecx;"
          "ja .L_skip;"       /* Bail if >4k */
          "mov %%rsp,%%rsi;"
          ".L_wq_resume: rep movsb;"
          "mov %%rsp,%%rsi;"
          ".L_skip:"
          "pop %%r15; pop %%r14; pop %%r13;"
          "pop %%r12; pop %%rbp; pop %%rbx"
          ... );
  ```
  In `check_wakeup_from_wait()` (`xen/common/wait.c:243-249`), only `%rsp` and the regular stack are restored:
  ```c
      asm volatile ( "mov %%rdi, %%rsp;"
                     "jmp .L_wq_resume"
                     :
                     : "S" (wqv->stack), "D" (wqv->esp),
                       "c" ((char *)get_cpu_info() - (char *)wqv->esp)
                     : "memory" );
  ```
  Consequences:
  - `shown`: When `X86_FEATURE_XEN_SHSTK` is active (`MSR_S_CET` has `CET_SHSTK_EN`), `reset_stack_and_call_ind()` unwinds the primary shadow stack during `schedule()`, and the subsequent `CALL check_wakeup_from_wait` pushes `hvm_do_resume` (or `continue_pv_domain`) onto the shadow stack. After `jmp .L_wq_resume` restores the deep regular stack, the first `RET` compares the restored return address (`prepare_to_wait`, or `vm_event_wait_slot` if inlined) against the shadow-stack top (`hvm_do_resume` / `continue_pv_domain`), mismatches, and raises supervisor `#CP[0001] near ret`.
  - `shown`: `do_entry_CP()` (`xen/arch/x86/traps.c:2203-2235`) handles any non-guest `#CP` by calling `panic("CONTROL-FLOW PROTECTION FAULT: #CP[%04x] %s\n", ec, err)`, crashing the entire host.

- **Preconditions under Qubes defaults:**
  - Host CPU supports CET-SS and boots on bare metal (where `opt_xen_shstk` defaults to enabled in `xen/arch/x86/setup.c:1433-1443`).
  - `dom0` must explicitly enable `vm_event_monitor` on a domain via `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_ENABLE`), which is gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`). Qubes OS does not enable `vm_event_monitor` by default, so an unprivileged qube, stub domain, or driver domain cannot satisfy this precondition alone.
  - Not established here: runtime confirmation on CET-SS bare metal (deferred to lab verification; source review only).

- **Decisive observation for a lab test:**
  On a bare-metal x86_64 host with CET-SS active (`Enabling Supervisor Shadow Stacks` in Xen boot log, `cet=shstk` default), attach a dom0 `vm_event_monitor` ring to a guest and cause at least one guest vCPU to sleep in `vm_event_wait_slot()` (`wait_event`) when the ring is full, then consume a response to wake it. Observe Xen immediately logging `CONTROL-FLOW PROTECTION FAULT: #CP[0001] near ret` and panicking inside `do_entry_CP()`.

- **Duplicate search:**
  - Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): `xen/common/wait.c` is byte-identical to `r44`; `git log -L 243,250:xen/common/wait.c` ends at `660d69cd5a` and `git log -L 148,167:xen/common/wait.c` ends at `162b97a4bb` (unfixed upstream).
  - `xsa-history.tsv`: lists only `XSA-254:f9eb74789af7(+11)` for `xen/common/wait.c` (unrelated partial-frame removal).
  - Tracker `/srv/qubes-lab/tracker`: grep across `advisories/` and `proofs/` found no existing finding or advisory mentioning `check_wakeup_from_wait`, `__prepare_to_wait`, or `wait.c` with CET shadow stacks.

- **Comparison with `r43`:**
  `r43` (`xen/common/wait.c:122-182` and `190-254`) has the same stack-only `setjmp`/`longjmp` logic without CET shadow stack handling, and shares the same `xen/.config` (`CONFIG_XEN_SHSTK=y`, `CONFIG_MEM_ACCESS_ALWAYS_ON=y`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/common/wait.c:check_wakeup_from_wait` and `similar r44:xen/common/wait.c:__prepare_to_wait`: top non-`wait.c` hits (`pi_wakeup_interrupt`, `vcpu_wake`, `sched_wait_rendezvous_in`, `acpi_sleep_prepare`, `nvmx_cpu_up_prepare`) do not perform hand-rolled hypervisor stack save/restore; ACPI S3 resume (`wakeup_prot.S`) explicitly restores CET shadow stacks (`7d9589239e`, `e421ed0f68`).
  - `xenidx.py query --tree r44 "save and restore hypervisor stack or longjmp without shadow stack"`: top hits (`do_stack_switch`, `xsave`, `nsvm_vcpu_hostsave`, `kexec_crash_save_cpu`, `vpmu_save`) affect guest state or crash paths (where kexec disables CET, `7f5b2448bd`).
  - Grep for `%%rsp|%%esp` across `xen/common/` confirmed `xen/common/wait.c` is the only common hypervisor code performing manual `%rsp` switching.

- **Optional features and Qubes defaults:**
  - `CONFIG_XEN_SHSTK`: `y` in `qubes-vmm-xen/config:26` and `r44/xen/.config:26`; `opt_xen_shstk` defaults to enabled on bare metal with CET-SS (`xen/arch/x86/setup.c:1433-1443`). Guest cannot change it.
  - `CONFIG_MEM_ACCESS_ALWAYS_ON` / `CONFIG_VM_EVENT`: `y` in `qubes-vmm-xen/config:61-62`. Guest cannot change it.
  - `vm_event_monitor` ring: off by default in Qubes OS (`qubes-core-admin`, `libxl`, and `libvirt` do not invoke `XEN_DOMCTL_vm_event_op`; gated by dom0-only `xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550`). Guest cannot enable it.
  - `CONFIG_MEM_PAGING` / `CONFIG_MEM_SHARING`: unset in `qubes-vmm-xen/config`. Guest cannot enable them.

- **Ratings:**
  - `defect: high` — Unconditional Ring-0 `#CP[0001]` hypervisor panic on the very first waitqueue wakeup whenever CET Supervisor Shadow Stacks are active (the default on modern bare-metal x86_64 CPUs).
  - `trigger under Qubes defaults: low` — Reaching `wait_event()` requires dom0 to enable `vm_event_monitor` via `XEN_DOMCTL_vm_event_op`, which Qubes OS does not enable by default and no untrusted domain can enable under dummy XSM.
