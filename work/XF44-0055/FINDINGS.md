# Findings: X44-0055 (`r44`)

## LEAD X44-0055-01 | xen/arch/x86/hvm/vmx/entry.S:172 | Missing GET_CURRENT(bx) on .Lvmx_vmentry_fail causes ring-0 NULL dereference at entry.S:89

### Summary and Consequences

On a `vmresume` or `vmlaunch` hardware instruction failure (`.Lvmx_vmentry_fail`, `xen/arch/x86/hvm/vmx/entry.S:172-185`), `SAVE_ALL` (`entry.S:174`, `xen/arch/x86/include/asm/asm_defns.h:246`) clears `%rbx` to `0`, `vmx_vmentry_failure()` (`xen/arch/x86/hvm/vmx/vmcs.c:1836-1850`) preserves `%rbx == 0` and calls `domain_crash(curr->domain)`, and `entry.S:185` jumps to `.Lvmx_process_softirqs` (`entry.S:201-204`) -> `.Lvmx_do_vmentry` (`entry.S:84`) without reloading `%rbx` via `GET_CURRENT(bx)`.

Consequences:
- **Ring-0 NULL pointer dereference and host panic (`shown`)**: Whenever `do_softirq()` at `entry.S:203` returns instead of descheduling `current`, `.Lvmx_process_softirqs` jumps to `.Lvmx_do_vmentry` (`entry.S:84`), where `vmx_intr_assist()` and `nvmx_switch_guest()` preserve callee-saved `%rbx == 0`, and `entry.S:89` (`mov VCPU_processor(%rbx), %eax`) reads `*(uint32_t *)(0x0 + offsetof(struct vcpu, processor))` in hypervisor mode, causing an unrecoverable Xen page fault and host crash.
- **Deterministic trigger by a compromised PV64 HVM stub domain on Qubes OS release builds (`shown`)**: Unlike the earlier `EXP-U19-05` / `X44-0035-01` finding (which assessed unvalidated `XEN_DMOP_inject_event` as a debug-only `ASSERT()` crash that merely crashed the target guest on release builds), combining `XEN_DMOP_inject_event` with `XEN_DMOP_remote_shutdown` and an invalid shared-page `ioreq.state` during IOREQ completion leaves `d->is_shutting_down == 1`, `v->defer_shutdown == 1`, `SCHEDULE_SOFTIRQ == 0`, and invalid `VM_ENTRY_INTR_INFO` / `VM_ENTRY_INSTRUCTION_LEN` loaded in the VMCS. Both `wait_for_io()` (`ioreq.c:195`) and `vmx_vmentry_failure()` (`vmcs.c:1849`) call `domain_crash(d)` -> `domain_shutdown(d, SHUTDOWN_crash)`, which returns `0` immediately at `xen/common/domain.c:1399-1403` (`if ( d->is_shutting_down ) return 0;`) without clearing `v->defer_shutdown`, pausing `v`, or raising `SCHEDULE_SOFTIRQ`. Consequently `do_softirq()` at `entry.S:203` returns to `.Lvmx_do_vmentry` with `%rbx == 0` and panics the release hypervisor.
- **Residual infinite VM-entry failure loop even if `%rbx` were reloaded (`inferred`)**: Even with `GET_CURRENT(bx)` restored on `.Lvmx_vmentry_fail`, returning from `domain_crash()` without pausing `v` or clearing `v->defer_shutdown` would still re-enter `.Lvmx_do_vmentry` -> `vmresume`/`vmlaunch` -> `.Lvmx_vmentry_fail` repeatedly until a scheduler tick or preemption occurs, because `domain_shutdown(d, SHUTDOWN_crash)` exits early when `d->is_shutting_down` is already set.

### Path From Attacker to Defective Line

Attacker: a compromised PV64 Linux stub domain (e.g., `sys-net-dm`, `sys-usb-dm`, or any HVM qube's `-dm`, which has `XSM_DM_PRIV` and `XSM_TARGET` over its target HVM domain `d`, including foreign memory access to `d` and access to `d`'s shared ioreq page).

1. **Setup of two-stage I/O (`MMIO READ` + `PIO WRITE`) and invalid event injection**:
   - Target HVM vCPU `v` executes a single-iteration `outs` instruction (`x86_emulate.c:1858-1895`) whose source operand `[DS:ESI]` is an MMIO address handled by the stub domain's ioreq server and whose destination port `DX` is a PIO port handled by the same ioreq server.
   - Pass 1 (EPT violation on `[DS:ESI]`): `vmx_vmexit_handler()` -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:2002`) -> `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:81`) -> `hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1873`) -> `hvmemul_do_io()` (`emulate.c:440`) -> `ioreq_send()` (`xen/common/ioreq.c:1262-1306`). This sets `v->defer_shutdown = 1`, `v->io.completion = VIO_mmio_completion` (`emulate.c:2767,2770`), `sv->pending = true`, and blocks `v` on `_VPF_blocked_in_xen`.
   - While `v` is blocked on IOREQ #1, the stub domain calls `HYPERVISOR_dm_op(XEN_DMOP_inject_event)` (`xen/arch/x86/hvm/dm.c:363` passes `xsm_dm_op(XSM_DM_PRIV, d)` -> `dm.c:523-534` -> `inject_event()` `dm.c:302-323`) with `(type = XEN_DMOP_EVENT_sw_int (4), vector = 0, insn_len = 16, error_code = 0xffffffff)`. Because `inject_event()` validates only `vcpuid`, `pad0`, and `pad1`, this tuple is stored verbatim in `v->arch.hvm.inject_event` (and even satisfies every `ASSERT()` in `hvm_inject_event()` and `vmx_inject_event()`).
   - The stub domain completes IOREQ #1 (`p->state = STATE_IORESP_READY`) and notifies `sv->ioreq_evtchn` (`xen/common/event_channel.c:88-94`), waking `v`.

2. **Loading invalid VMCS fields while re-entering shutdown deferral (`hvm_do_resume()` #1)**:
   - `v` resumes via `vmx_do_resume()` (`xen/arch/x86/hvm/vmx/vmcs.c:1866,1919`) -> `hvm_do_resume(v)` (`xen/arch/x86/hvm/hvm.c:521`):
     - `vcpu_ioreq_handle_completion(v)` (`xen/common/ioreq.c:211-259`) finishes IOREQ #1 (`wait_for_io` resets `p->state = STATE_IOREQ_NONE`, `sv->pending = false`), calls `vcpu_end_shutdown_deferral(v)` (`ioreq.c:227`, harmless because `d->is_shutting_down == 0`), and dispatches `VIO_mmio_completion` -> `arch_ioreq_complete_mmio()` (`xen/arch/x86/hvm/ioreq.c:28`) -> `handle_mmio()` (`io.c:53-79`).
     - Re-emulation of `outs` satisfies `read_ulong()` from `vio->req.data` and executes `ops->write_io()` (`x86_emulate.c:1891`) -> `hvmemul_write_io()` (`emulate.c:2294`) -> `hvmemul_do_pio_buffer(..., IOREQ_WRITE, ...)` (`emulate.c:595`) -> `hvmemul_do_io()` (`emulate.c:440`) -> `ioreq_send()` (IOREQ #2: `IOREQ_TYPE_PIO`, `IOREQ_WRITE`).
     - `ioreq_send()` calls `vcpu_start_shutdown_deferral(curr)` (`ioreq.c:1262`, setting **`v->defer_shutdown = 1`**), calls `prepare_wait_on_xen_event_channel(port)` (`ioreq.c:1295`, setting `_VPF_blocked_in_xen` and `SCHEDULE_SOFTIRQ`), sets `p->state = STATE_IOREQ_READY`, notifies the stub domain, sets **`sv->pending = true`**, and returns `IOREQ_STATUS_RETRY` (`X86EMUL_RETRY`).
     - In `hvmemul_do_io()` (`emulate.c:443-444`), `ioreq_needs_completion(&vio->req)` (`xen/include/xen/ioreq.h:76-81`) returns `false` because `type == IOREQ_TYPE_PIO && dir == IOREQ_WRITE`, so `rc` is converted to `X86EMUL_OKAY`. Therefore `handle_mmio()` and `vcpu_ioreq_handle_completion(v)` return **`true`**.
     - `hvm_do_resume(v)` continues to `hvm.c:540-548` and calls `hvm_inject_event(&v->arch.hvm.inject_event)` (`hvm.c:1767,1804`) -> `vmx_inject_event()` (`xen/arch/x86/hvm/vmx/vmx.c:2071,2127-2128,2141`) -> `__vmx_inject_exception()` (`vmx.c:1994-2017`), writing **`VM_ENTRY_INSTRUCTION_LEN = 16`** and **`VM_ENTRY_INTR_INFO = 0x80000400`** into `v`'s VMCS.
   - `vmx_do_resume()` jumps to `vmx_asm_do_vmentry` (`vmcs.c:1926`), which sees `SCHEDULE_SOFTIRQ` at `entry.S:94-95` and blocks `v` on `_VPF_blocked_in_xen` with `v->defer_shutdown == 1`, `sv->pending == true`, and the invalid `VM_ENTRY_INTR_INFO` / `VM_ENTRY_INSTRUCTION_LEN` retained in `v`'s VMCS.

3. **Setting `d->is_shutting_down = 1` while skipping `v`, then bypassing `vcpu_end_shutdown_deferral()` (`hvm_do_resume()` #2)**:
   - While `v` is blocked on IOREQ #2, the stub domain calls `HYPERVISOR_dm_op(XEN_DMOP_remote_shutdown, SHUTDOWN_poweroff)` (`dm.c:549-557` -> `domain_shutdown(d, SHUTDOWN_poweroff)` at `xen/common/domain.c:1381-1425`). This sets **`d->is_shutting_down = 1`**, and in the `for_each_vcpu` loop skips `v` at `domain.c:1413-1414` (`else if ( v->defer_shutdown ) continue;`), leaving `v->pause_count == 0` and `v->paused_for_shutdown == 0`.
   - Next, the stub domain writes an out-of-range state (e.g. `p->state = 99`) to the shared ioreq page and notifies `sv->ioreq_evtchn`, clearing `_VPF_blocked_in_xen` (`event_channel.c:92`) and waking `v`.
   - `v` resumes via `vmx_do_resume()` (`vmcs.c:1919`) -> `hvm_do_resume(v)` (`hvm.c:533`) -> `vcpu_ioreq_handle_completion(v)` (`ioreq.c:219-221`) -> `wait_for_io(sv, p)` (`ioreq.c:154-197`):
     - `wait_for_io()` reads `state = 99`, enters `default:` (`ioreq.c:192-196`), clears `sv->pending = false`, calls `domain_crash(d)` -> `domain_shutdown(d, SHUTDOWN_crash)` (which returns `0` immediately at `domain.c:1399-1403` because `d->is_shutting_down` is already `1`, raising no `SCHEDULE_SOFTIRQ` and not pausing `v`), and returns `false`.
     - `vcpu_ioreq_handle_completion(v)` returns `false` at `ioreq.c:221`, **skipping `vcpu_end_shutdown_deferral(v)` at `ioreq.c:227`**.
     - `hvm_do_resume(v)` returns at `hvm.c:534`, and `vmx_do_resume()` proceeds to `reset_stack_and_jump(vmx_asm_do_vmentry)` (`vmcs.c:1926`).

4. **VM-entry failure and ring-0 NULL pointer dereference (`entry.S:166-185 -> 201-204 -> 84-89`)**:
   - `vmx_asm_do_vmentry` (`entry.S:187-189`) loads `%rbx = current` and jumps to `.Lvmx_do_vmentry` (`entry.S:84`). `vmx_intr_assist()` sees `VM_ENTRY_INTR_INFO` valid (`intr.c:278`/`302`) and leaves it intact. `softirq_pending` is `0` (`entry.S:94`).
   - `vmresume` (`entry.S:166`) or `vmlaunch` (`entry.S:170`) fails the Intel SDM Vol. 3C Section <public-ip> VM-entry control check (`VM_ENTRY_INSTRUCTION_LEN = 16 > 15` for software interrupt type 4) with `VMfailValid` (`VM_INSTRUCTION_ERROR = 7`, `VMX_INSN_INVALID_CONTROL_STATE`), falling through to `.Lvmx_vmentry_fail` (`entry.S:172`).
   - `SAVE_ALL` (`entry.S:174`, `asm_defns.h:246`) executes `xor %ebx, %ebx`, setting **`%rbx = 0`**.
   - `call vmx_vmentry_failure` (`entry.S:184` -> `vmcs.c:1836-1850`) calls `domain_crash(curr->domain)` -> `domain_shutdown(d, SHUTDOWN_crash)`, which again returns `0` at `domain.c:1399-1403` without pausing `v` or raising `SCHEDULE_SOFTIRQ`, and returns with `%rbx == 0`.
   - `jmp .Lvmx_process_softirqs` (`entry.S:185` -> `entry.S:201-204`) executes `call do_softirq`, which returns (no `SCHEDULE_SOFTIRQ` pending) with `%rbx == 0`, and executes `jmp .Lvmx_do_vmentry`.
   - `.Lvmx_do_vmentry` (`entry.S:84-89`) executes `call vmx_intr_assist` and `call nvmx_switch_guest` (both preserve callee-saved `%rbx == 0`), then executes **`mov VCPU_processor(%rbx), %eax`** at **`entry.S:89`**, dereferencing `0x0 + offsetof(struct vcpu, processor)` in ring 0 and panicking the Xen host.

### Quoted Defective Code

`xen/arch/x86/hvm/vmx/entry.S:84-95` and `166-205` (`r44`):
```asm
.Lvmx_do_vmentry:
        call vmx_intr_assist
        call nvmx_switch_guest
        ASSERT_NOT_IN_ATOMIC

        mov  VCPU_processor(%rbx),%eax
        lea  irq_stat+IRQSTAT_softirq_pending(%rip),%rdx
        xor  %ecx,%ecx
        shl  $IRQSTAT_shift,%eax
        cli
        cmp  %ecx,(%rdx,%rax,1)
        jnz  .Lvmx_process_softirqs
...
/*.Lvmx_resume:*/
        vmresume
        jmp  .Lvmx_vmentry_fail

.Lvmx_launch:
        vmlaunch

.Lvmx_vmentry_fail:
        sti
        SAVE_ALL

        /*
         * SPEC_CTRL_ENTRY notes
         *
         * If we end up here, no guest code has executed.  The MSR lists have
         * not been processed, so we still have Xen's choice of MSR_SPEC_CTRL
         * in context, and the RSB is unchanged.
         */

        call vmx_vmentry_failure
        jmp  .Lvmx_process_softirqs

LABEL(vmx_asm_do_vmentry)
        GET_CURRENT(bx)
        jmp  .Lvmx_do_vmentry
...
.Lvmx_process_softirqs:
        sti
        call do_softirq
        jmp  .Lvmx_do_vmentry
END(vmx_asm_vmexit_handler)
```

`xen/arch/x86/include/asm/asm_defns.h:245-246` (`r44`, inside `SAVE_ALL`):
```asm
        movq  %rbx,UREGS_rbx(%rsp)
        xor   %ebx, %ebx
```

Supporting interaction in `xen/common/domain.c:1399-1417` (`r44`, inside `domain_shutdown`):
```c
    if ( d->is_shutting_down )
    {
        spin_unlock(&d->shutdown_lock);
        return 0;
    }

    d->is_shutting_down = 1;

    smp_mb(); /* set shutdown status /then/ check for per-cpu deferrals */

    for_each_vcpu ( d, v )
    {
        if ( reason == SHUTDOWN_crash )
            v->defer_shutdown = 0;
        else if ( v->defer_shutdown )
            continue;
        vcpu_pause_nosync(v);
        v->paused_for_shutdown = 1;
    }
```

### Preconditions Under Qubes OS Defaults

- **Hardware / virtualization backend**: Intel VT-x (VMX) host. AMD SVM hosts use `xen/arch/x86/hvm/svm/entry.S` and are not affected by this VMX assembly path.
- **Domain type**: Any HVM qube backed by a PV64 Linux stub domain (`sys-net`, `sys-usb`, and any HVM qube in Qubes OS; PVH AppVMs have no stub domain). The attacker controls code in the stub domain (e.g., compromised QEMU / stubdom kernel) and can map or modify its target HVM guest's RAM (normal stubdom privilege via `XSM_TARGET`) so the target vCPU executes `outs` on stubdom-handled MMIO and PIO addresses.
- **Hypervisor config**: Standard Qubes release build (`# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`, `CONFIG_HVM=y`, `CONFIG_IOREQ_SERVER=y`). Works on **release builds** as well as debug builds.
- **XSM**: Default dummy policy (`xen/include/xsm/dummy.h:712-716`), where `xsm_dm_op(XSM_DM_PRIV, d)` permits a domain whose `target` is `d` to call `XEN_DMOP_inject_event` and `XEN_DMOP_remote_shutdown`.
- **Timing caveat (not established statically)**: Between waking `v` at Step 3 and executing `do_softirq()` at `entry.S:203`, no unrelated `SCHEDULE_SOFTIRQ` (e.g., credit scheduler timeslice expiry) may fire on `v`'s pCPU; if one fires after `sv->pending = false`, `continue_running()` -> `vmx_do_resume()` -> `vcpu_ioreq_handle_completion()` will reach `vcpu_end_shutdown_deferral(v)` and pause `v` cleanly. Because the window is microseconds (just `vmx_do_resume()` + `vmx_vmentry_failure()`, or milliseconds if a slow serial console prints `vmcs_dump_vcpu()`), this should hold almost always on typical hosts without slow serial output, though exact hit rate was not tested in a lab. Whether Qubes' `stubdom-linux` QEMU process has seccomp or `dm_restrict` restrictions inside userspace that require kernel compromise inside the stubdom rather than QEMU userspace compromise was not established from Xen sources alone (the threat model assumes the stubdom is compromised).

### Decisive Lab Observation

On a nested or bare-metal Intel VMX Xen 4.19 / 4.22 release build (`# CONFIG_DEBUG is not set`) running a test HVM domain and a test stub domain executing the sequence above (two-stage `outs` MMIO-read + PIO-write, `XEN_DMOP_inject_event` with `type=4, vector=0, insn_len=16, error_code=0xffffffff`, `XEN_DMOP_remote_shutdown(SHUTDOWN_poweroff)` while blocked on the PIO write, then corrupting `p->state` to an invalid value and signaling the ioreq event channel):
- Before fix: Xen logs `Weird HVM iorequest state 99`, immediately followed by `VMRESUME error: 0x7` (or `VMLAUNCH error: 0x7`) and `vmcs_dump_vcpu`, and then panics the host with a ring-0 `FATAL PAGE FAULT` at `vmx_asm_vmexit_handler` (`mov VCPU_processor(%rbx), %eax`) with `CR2 == offsetof(struct vcpu, processor)` and `RBX == 0000000000000000`.
- After fix (adding `GET_CURRENT(bx)` or calling a non-returning crash helper in `.Lvmx_vmentry_fail`, plus fixing `domain_shutdown(d, SHUTDOWN_crash)` to force-pause deferred vCPUs even when `d->is_shutting_down` is already set, and validating `XEN_DMOP_inject_event`): Xen rejects the invalid `XEN_DMOP_inject_event` with `-EINVAL` (and even if VM-entry failure is forced while `d->is_shutting_down && v->defer_shutdown`, only the target HVM domain crashes while Xen remains healthy with no ring-0 page fault and no infinite VM-entry failure loop).

### Duplicate Search

- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, QubesOS/xen `dev-qubes` HEAD `119f9b8f47`, 4.23-unstable)**:
  - `git log -L 170,190:xen/arch/x86/hvm/vmx/entry.S` shows the bug was introduced in commit `499a76634d` (`x86/vmx: Avoid using domain_crash_syncrhonous() in vmx_vmentry_failure()`, Feb 2018), which replaced `domain_crash_synchronous()` + `BUG` with `domain_crash(curr->domain)` + `jmp .Lvmx_process_softirqs` without adding `GET_CURRENT(bx)`.
  - Commit `1557e03579` (`x86/hvm: Use PUSH_AND_CLEAR_GPRS in preference to SAVE_ALL`, Mar 2026) replaced `SAVE_ALL` with `PUSH_AND_CLEAR_GPRS` (which also clears `%rbx` to `0`); lines `158-171` of `dev-qubes` still jump directly from `call vmx_vmentry_failure` to `.Lvmx_process_softirqs` without `GET_CURRENT(bx)`.
  - Checked Andrew Cooper's July 2026 RFC patch on `xen-devel` (`2026-07/msg00390.html`, `[PATCH] x86/vmx: Fix cascade crash in vmx_vmentry_failure()`, reviewed in `msg00402.html`): that RFC addresses a different issue (`VMFailInvalid` hitting `BUG()` in `__vmread(VM_INSTRUCTION_ERROR)`) and still retains `PUSH_AND_CLEAR_GPRS; sti; call vmx_vmentry_failure; jmp .Lvmx_process_softirqs` with no `GET_CURRENT(bx)`.
- **`xsa-history.tsv`**: Lists `XSA-254, XSA-404, XSA-452, XSA-455, XSA-456` for `entry.S`; none covers `.Lvmx_vmentry_fail` missing `GET_CURRENT(bx)` or `domain_shutdown` skipping deferred vCPUs on crash.
- **Tracker grep (`/srv/qubes-lab/tracker` on `aws`)**:
  - `EXP-U19-05` and `XF44-0035` (`LEAD X44-0035-01`) previously documented the missing `XEN_DMOP_inject_event` validation (`dm.c:302-323`), but concluded that on Qubes release builds (`# CONFIG_DEBUG is not set`) it only crashes the target HVM guest and rated it `[bug:low]` tracker-only.
  - `XF44-0140` checked `ioreq_send()` leaving `v->defer_shutdown = 1` on `IOREQ_STATUS_UNHANDLED` and assessed it as safe assuming `vcpu_ioreq_handle_completion()` always reaches `vcpu_end_shutdown_deferral()`.
  - `XF44-0016` marked `domain_shutdown()` clean without observing that `SHUTDOWN_crash` returns early when `d->is_shutting_down == 1`, leaving a deferred vCPU unpaused.
  - **No existing tracker entry, advisory, or lane finding identifies the `.Lvmx_vmentry_fail` missing `GET_CURRENT(bx)` ring-0 NULL dereference in `entry.S` or the release-build host crash chain.**

### Comparison With `r43`

`r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/vmx/entry.S`) has the **exact same vulnerable code** (`SAVE_ALL` at line 177, `call vmx_vmentry_failure` at line 187, `jmp .Lvmx_process_softirqs` at line 188, and `mov VCPU_processor(%rbx), %eax` at line 92; the only diffs from `r44` are `ENTRY`/`FUNC`/`LABEL`/`END` annotations and `VMRESUME`/`VMLAUNCH` macro removal).

### Variants Checked (`xenidx.py`)

Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmx/entry.S:vmx_asm_vmexit_handler -k 15`, `xenidx.py query --tree r44 "vmentry failure domain_crash softirq return without restoring current register" -k 15`, and `xenidx.py query --tree r44 "domain_crash while domain is already shutting down with defer_shutdown" -k 15`. Checked hits:

1. `xen/arch/x86/hvm/svm/entry.S:svm_asm_do_resume` (`28-164`): Not affected. `vmrun` has no fall-through instruction-failure path; every exit lands at `SAVE_ALL` (`line 106`) followed immediately by `GET_CURRENT(bx)` (`line 108`).
2. `xen/arch/x86/hvm/vmx/vmx.c:vmx_failed_vmentry` (`3961-4011`): Not affected by missing `%rbx`. Invoked via VMExit (`vmx_asm_vmexit_handler` -> `vmx_vmexit_handler`), where `entry.S:28` already ran `GET_CURRENT(bx)` before calling C code. (However, if `domain_crash()` at `vmx.c:4010` is called while `d->is_shutting_down == 1 && v->defer_shutdown == 1`, it would loop on failed VMEntry until preemption rather than NULL-dereferencing.)
3. `xen/arch/x86/x86_64/entry-fred.S:eretu_error_dom_crash` (`56-60`) and `xen/arch/x86/x86_64/entry.S:dom_crash_sync_extable` (`563,630,658-675`): Both invoke `asm_domain_crash_synchronous()` (`xen/arch/x86/traps.c:2237-2260`), which loops forever in `for ( ; ; ) do_softirq();` instead of returning to assembly expecting `%rbx == current` (no NULL dereference, though if a PV/HVM vCPU were ever unpaused due to `defer_shutdown`, it would spin in `for ( ; ; ) do_softirq()` on that pCPU; PV vCPUs do not use `ioreq_send` / `defer_shutdown`).
4. `xen/common/domain.c:domain_shutdown` (`1381-1426`): Directly participates in this chain — `if ( d->is_shutting_down ) return 0;` (`domain.c:1399-1403`) runs before `if ( reason == SHUTDOWN_crash ) v->defer_shutdown = 0;` (`domain.c:1411-1412`), so any `domain_crash()` on a domain that is already shutting down fails to cancel `defer_shutdown` or pause deferred vCPUs.

### Optional Features, Modes and Parameters

- **HVM mode with PV64 Linux stub domain**: **Enabled by default** in Qubes OS for HVM qubes (`sys-net`, `sys-usb`, and user HVM qubes). Source: `/srv/qubes-lab/repos/qubes-core-admin/templates/libvirt/xen.xml:38-39,187-205` (`type="stubdom-linux"` whenever `vm.virt_mode == 'hvm'` and feature `linux-stubdom` defaults to `True`). Guest cannot change `virt_mode` or add a stubdom; PVH AppVMs do not have one.
- **Intel VMX (`CONFIG_INTEL_VMX`, `CONFIG_HVM=y`)**: **Enabled by default** on Intel Qubes hosts (`/srv/lanes/xenwave/trees/r44/xen/.config` and `/srv/qubes-lab/repos/qubes-vmm-xen/config`). Hardware-determined; guest cannot change it.
- **`CONFIG_IOREQ_SERVER=y`**: **Enabled by default** (`r44/xen/.config`). Required for stubdom device models; guest cannot change it.
- **`CONFIG_XSM` (disabled -> dummy policy)**: **Disabled by default** (`# CONFIG_XSM is not set` in `r44/xen/.config` and `qubes-vmm-xen/config`). Grants stubdoms `XSM_DM_PRIV` over their target HVM domain (`xen/include/xsm/dummy.h:712-716`). Guest/stubdom cannot change it.
- **`CONFIG_DEBUG` (disabled -> release build)**: **Disabled by default** (`# CONFIG_DEBUG is not set` in `r44/xen/.config` and `qubes-vmm-xen/config:140`). Note that this lead triggers on **both** release builds (NULL dereference at `entry.S:89`) and debug builds (same, since `type=4, insn_len=16, error_code=~0u` bypasses debug `ASSERT()`s).
- **Stubdom userspace confinement (`dm_restrict` / seccomp inside `stubdom-linux`)**: `unknown` (not audited in this Xen-source-only chunk; the threat model explicitly assumes QEMU / the stub domain is compromised, and kernel-level compromise in the PV64 Linux stubdom issues `HYPERVISOR_dm_op` directly).

### Ratings

- `defect: high` — `.Lvmx_vmentry_fail` in `xen/arch/x86/hvm/vmx/entry.S:172-185` unconditionally zeroes `%rbx` via `SAVE_ALL` (`PUSH_AND_CLEAR_GPRS` in 4.23) and jumps to `.Lvmx_process_softirqs` -> `.Lvmx_do_vmentry` without `GET_CURRENT(bx)`, guaranteeing a ring-0 NULL pointer dereference (`entry.S:89`) if `do_softirq()` ever returns; combined with `domain_shutdown()` returning early on `SHUTDOWN_crash` while `v->defer_shutdown == 1`, `wait_for_io()` bailing before `vcpu_end_shutdown_deferral()`, and unvalidated `XEN_DMOP_inject_event`, this produces a deterministic hypervisor host panic on release builds.
- `trigger under Qubes defaults: high` — Every step uses default Qubes OS Intel VMX configuration (`# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`, `CONFIG_IOREQ_SERVER=y`, default PV64 Linux stub domain for HVM qubes such as `sys-net` and `sys-usb`), requires no optional Xen feature (no nested HVM, no debug build, no shadow paging, no `vm_event`), and has a deterministic, non-racing step sequence (barring an unrelated scheduler tick during the microsecond window in `vmx_do_resume()`).
