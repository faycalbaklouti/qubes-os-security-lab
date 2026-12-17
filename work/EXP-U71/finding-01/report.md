# finding-01: FRED `SYSENTER` clears `RFLAGS.IF` and returns to Ring-3 PV64 guests with hardware interrupts disabled

Status: confirmed by source audit (`RELEASE-4.21.1` through `RELEASE-4.22.0`, `RELEASE-4.22.1`, `stable-4.22` `59e7e39179`, and `staging` `bc0508cfb9`) and reproduced live on an emulated FRED CPU (`Bochs 7b1baa792be0`, `wildcat_lake`, 1 CPU) across stock `RELEASE-4.22.0` (release and debug builds) and stock `staging` (`bc0508cfb9`), with `fred=0` (IDT) controls passing. Not run on real FRED silicon (hardware-only list: Intel Panther Lake / Diamond Rapids). No fix code written by this Gemini lane (`PATCH-SPEC.md` and `PROSE-SPEC.md` prepared for the Claude Opus 5.5 verifier and writer lane to run the three-arm verification and draft the patchless Xen bug report).

## Four security grounds

- **Attacker and control:** Any unprivileged 64-bit PV guest kernel (or an unprivileged Ring-3 user-space process inside a PV guest or PV dom0, which causes the guest kernel's `CALLBACKTYPE_sysenter` or `#GP` handler to run with `RFLAGS.IF == 0`). In Qubes OS R4.4, a compromised PV Linux stubdomain or an opt-in PV qube.
- **Boundary crossed:** Guest to Xen host availability / crash boundary (Xen `sec` DoS/panic class; under Qubes OS's own threat model, DoS-only without confidentiality or integrity break is non-security). On a release hypervisor, returning to a Ring-3 PV guest with hardware `RFLAGS.IF == 0` lets a malicious PV guest spin with hardware interrupts masked on that physical CPU, blocking APIC timers, scheduler ticks, reschedule IPIs, and cross-CPU TLB shootdown IPIs from dom0 and other CPUs (permanent pCPU lockup / host hang or NMI watchdog panic). On a debug hypervisor, the first emulated privileged instruction inside the PV guest's `sysenter` or `#GP` handler hits `ASSERT(regs->eflags & X86_EFLAGS_IF)` in `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1363`) and panics the host immediately.
- **Precondition:** A FRED-capable Intel CPU (Panther Lake / Diamond Rapids) running Xen 4.21.1 or later with `fred=1` (currently documented as tech preview and not security supported in `docs/misc/xen-command-line.pandoc:1267`, though enabled on Xen CI's Panther Lake runner `d9e36605ff`) and at least one 64-bit PV domain. AMD CPUs (including Zen 6 where `fred=1` is default) do not support `SYSENTER` outside Legacy Mode (`xen/arch/x86/cpu/amd.c:1266`) and raise `#UD` in hardware, so `entry_from_pv()` case 2 is unreachable on AMD Long Mode. Qubes R4.3 (Xen 4.19.6) predates FRED and is unaffected.
- **What was shown:** On unmodified stock Xen `RELEASE-4.22.0` (release and debug) and `staging` (`bc0508cfb9`) under Bochs `wildcat_lake` (`fred=1`), our benign XTF diagnostic test `pv-fred-sysenter-if` executed `SYSENTER` from user mode in both paths (Phase 1: registered `CALLBACKTYPE_sysenter` callback; Phase 2: unregistered callback -> `#GP(0)`). In both phases, `read_flags()` (`pushfq; pop`) in Ring-3 guest context observed hardware `RFLAGS.IF == 0` (`0x0002` and `0x0046`), while the `#UD` control observed `IF == 1` (`0x0246`) and all `fred=0` (IDT) controls observed `IF == 1` (`0x0202` and `0x0246`).

## Root cause

Commit `76193ef47d91` ("x86/pv: System call handling in FRED mode") added `SYSENTER` handling to `entry_from_pv()` in `xen/arch/x86/traps.c` (`RELEASE-4.22.0:2439-2467`, `RELEASE-4.22.1:2439-2467`, `stable-4.22` `59e7e39179:2439-2467`, `staging` `bc0508cfb9:2413-2441`, `RELEASE-4.21.1:2435-2463`):

```c
case 2: /* SYSENTER */
{
    regs->ssx = FLAT_USER_SS;
    regs->rsp = 0;
    regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);
    regs->csx = 3;
    regs->rip = 0;

    if ( !curr->arch.pv.sysenter_callback_eip )
        pv_inject_hw_exception(X86_EXC_GP, 0);
    else
        pv_inject_callback(CALLBACKTYPE_sysenter);
    break;
}
```

Three facts combine to return to the Ring-3 PV guest with hardware `RFLAGS.IF == 0`:

1. Unlike IDT `sysenter_entry` (`xen/arch/x86/x86_64/entry.S:399`: `orb $X86_EFLAGS_IF >> 8, UREGS_eflags + 1(%rsp)`), `entry_from_pv()` explicitly clears `X86_EFLAGS_IF` at line 2458.
2. `create_bounce_frame()` (`xen/arch/x86/x86_64/entry.S:591-599, 621-622`) synthesises virtual `IF` from `!saved_upcall_mask` when writing the guest stack frame, and clears `AC|VM|RF|NT|TF` in `UREGS_eflags` without ever setting `X86_EFLAGS_IF`.
3. `restore_all_guest` (`xen/arch/x86/x86_64/entry.S:184`) patches in `jmp eretu_exit_to_guest` when `X86_FEATURE_XEN_FRED` is set, bypassing IDT `restore_all_guest`'s `orq $X86_EFLAGS_IF, %r11` (line 236) and `orb $X86_EFLAGS_IF >> 8, EFRAME_eflags + 1(%rsp)` (line 269). `eretu_exit_to_guest` (`xen/arch/x86/x86_64/entry-fred.S:35-54`) executes `eretu` directly.
4. Per the Intel FRED specification (and Bochs `bochs/cpu/fred.cc:391`, matching `handle_eretu_event()` `traps.c:2536` mask `0xffffffffffc2b02aUL`), `ERETU` does not check bit 9 (`IF`) and loads `RFLAGS.IF = 0` directly into Ring-3 execution.

Every other write to `regs->eflags`/`regs->rflags` across `xen/arch/x86/` was audited and preserves or forces `X86_EFLAGS_IF = 1` on PV exit (`arch_set_info_guest()` `domain.c:1339`, `do_iret()` `pv/iret.c:85`, `pv_emulate_privileged_op()` `pv/emul-priv-op.c:1386`, `dom0_construct()` `pv/dom0_build.c:1017`). `traps.c:2458` is the sole site clearing `X86_EFLAGS_IF` on a PV frame without re-setting it.

## Evidence (emulated FRED CPU, unmodified stock Xen)

Host: `aws` (`boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, Bochs `7b1baa792be06bdb826198f1687e442a1ed979c3`, `model=wildcat_lake`, 1 CPU; KSM does not affect single-CPU functional Bochs emulation). Xen and XTF built on `aws2` (`boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636`) using Qubes `qubes-vmm-xen` `main` `config` (`9b0525df4bcc`). Diagnostic test: `poc/main.c` (`test-pv64-pv-fred-sysenter-if`, sha256 `366961741fda834654086fa9beb28fb3ca3819868ec93fb7b5bb96fb16bbfa84`), which executes `SYSENTER` from Ring-3 user mode via `exec_user()`, reads live hardware `RFLAGS` via `read_flags()` (`pushfq; pop`) in both `do_sysenter()` and `do_unhandled_exception()` (`#GP`), and exits cleanly without hanging or panicking the hypervisor.

| Xen build | Event delivery | Control (`user #UD`) | Phase 1 (`SYSENTER -> callback`) | Phase 2 (`SYSENTER -> #GP`) | Result |
|---|---|---|---|---|---|
| `RELEASE-4.22.0` stock rel (`d45d5687f144`) | `fred=1` (FRED) | `0x246` (`IF=1`) | `0x002` (**`IF=0`**) | `0x046` (**`IF=0`**) | **FAILURE** |
| `RELEASE-4.22.0` stock dbg (`d45d5687f144`) | `fred=1` (FRED) | `0x246` (`IF=1`) | `0x002` (**`IF=0`**) | `0x046` (**`IF=0`**) | **FAILURE** |
| `staging` stock rel (`bc0508cfb9`) | `fred=1` (FRED) | `0x246` (`IF=1`) | `0x002` (**`IF=0`**) | `0x046` (**`IF=0`**) | **FAILURE** |
| `RELEASE-4.22.0` stock rel (`d45d5687f144`) | `fred=0` (IDT) | `0x246` (`IF=1`) | `0x202` (`IF=1`) | `0x246` (`IF=1`) | **SUCCESS** |
| `staging` stock rel (`bc0508cfb9`) | `fred=0` (IDT) | `0x246` (`IF=1`) | `0x202` (`IF=1`) | `0x246` (`IF=1`) | **SUCCESS** |

Raw serial logs and metadata are archived in `poc/bochs-runs/`.

## Duplicate check

Zero matches in `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `proofs/`, `JUDGE-QUEUE/{items,held}`, `GITHUB-SNAPSHOT/INDEX.json`, `xen-devel` Dec 2026 thread archive, and Xen `stable-4.22` (`59e7e39179`) / `staging` (`bc0508cfb9`) history (checked 2026-12-17).

## Next steps for `EXP-U71-ver` (Claude Opus 5.5)

1. Independently re-verify the source path and Bochs baseline reproduction (`poc/main.c`).
2. Implement the fix described in `PATCH-SPEC.md` as a test-only verification arm on `RELEASE-4.22.0` to complete the three-arm proof (stock fails, fixed passes, reverted fails) plus must-keep-working PV64 FRED regressions (`example`, `selftest`, `pv-iopl`).
3. Confirm classification (`sec:low` under Xen rules on tech-preview Intel FRED / `bug:low` under Qubes threat model) and route to `security@xenproject.org` (patchless bug report noting no embargo and public repo per 17 Dec user decision, drafted by a Claude writer following `PROSE-SPEC.md`).
