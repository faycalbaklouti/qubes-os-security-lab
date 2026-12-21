# Findings — X44-0091

Chunk: `X44-0091` (`r44`, class `G`, `xen/arch/x86/traps.c:1479-2689`, 27 functions)

## LEAD X44-0091-01 | xen/arch/x86/traps.c:2458 | `entry_from_pv()` clears `X86_EFLAGS_IF` on FRED `SYSENTER`, returning to a PV64 guest with hardware interrupts disabled

- **Path from attacker to the line:**
  1. An attacker running in a PV64 guest (in Qubes R4.4: a compromised PV64 Linux stub domain for an HVM qube, or an opt-in PV64 guest) executes the `SYSENTER` instruction (from guest kernel or Ring-3 userspace) on an Intel FRED-enabled CPU with FRED active (`opt_fred == 1`).
  2. Hardware transfers control to `entry_FRED_R3` (`xen/arch/x86/x86_64/entry-fred.S:13`), which calls `entry_from_pv(regs)` (`xen/arch/x86/traps.c:2275`) with `regs->fred_ss.type == X86_ET_OTHER` and `regs->fred_ss.vector == 2`.
  3. `entry_from_pv()` dispatches to `case X86_ET_OTHER:` -> `case 2: /* SYSENTER */` (`xen/arch/x86/traps.c:2439-2467`) and executes `regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);` at `xen/arch/x86/traps.c:2458`, then queues either `pv_inject_hw_exception(X86_EXC_GP, 0)` (line 2463) or `pv_inject_callback(CALLBACKTYPE_sysenter)` (line 2465).
  4. On return to `entry_FRED_R3` (`entry-fred.S:29`), execution jumps to `test_all_events` (`xen/arch/x86/x86_64/entry.S:66`) -> `.Lprocess_trapbounce` (`entry.S:108`) -> `create_bounce_frame` (`entry.S:540-638`). `create_bounce_frame` clears `AC|VM|RF|NT|TF` in `UREGS_eflags` (`entry.S:621-622`) without setting `X86_EFLAGS_IF`.
  5. `test_all_events` jumps to `restore_all_guest` (`entry.S:91` -> `entry.S:181`), where `ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED` (`entry.S:184`) jumps directly to `eretu_exit_to_guest` (`entry-fred.S:35-54`), bypassing IDT's `X86_EFLAGS_IF` enforcement (`entry.S:236, 269`) and executing `eretu` (`entry-fred.S:53`) with `RFLAGS.IF == 0`.

- **What the attacker controls and what goes wrong:**
  A PV64 guest executes `SYSENTER` (with or without a registered `CALLBACKTYPE_sysenter` handler). Under IDT mode, `sysenter_entry` (`entry.S:399`) explicitly restored `X86_EFLAGS_IF` (`orb $X86_EFLAGS_IF >> 8, UREGS_eflags + 1(%rsp)`) and `restore_all_guest` (`entry.S:236, 269`) enforced `IF=1` before exit. Under FRED mode, `entry_from_pv()` explicitly clears `X86_EFLAGS_IF` and neither `create_bounce_frame` nor `eretu_exit_to_guest` sets it back:
  ```c
  /* xen/arch/x86/traps.c:2456-2466 */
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
  ```
  Consequences:
  - **shown:** On a release hypervisor, `ERETU` loads hardware `RFLAGS.IF == 0` into Ring-3 PV64 guest execution (both in the `sysenter_callback_eip` handler and in the `#GP` handler when no callback is registered). A spin loop inside that PV64 guest handler masks physical external interrupts (timer ticks, scheduler preemption, cross-CPU TLB shootdown IPIs) indefinitely on that pCPU, hanging the host or triggering an NMI watchdog panic.
  - **shown:** On a debug hypervisor, the first emulated privileged instruction executed in that guest handler hits `ASSERT(regs->eflags & X86_EFLAGS_IF)` in `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1382`), panicking the host.

- **Preconditions under Qubes defaults:**
  - Domain type: PV64 domain (in Qubes R4.4: PV64 Linux stub domain of any HVM qube, or an opt-in PV64 guest).
  - Hardware and config: Intel FRED-capable CPU (e.g., Panther Lake / Diamond Rapids) with Xen boot parameter `fred=1` (opt-in tech preview on Intel; `xen/arch/x86/traps-setup.c:394-395` sets `opt_fred = (boot_cpu_data.x86_vendor == X86_VENDOR_AMD) && !pv_shim` by default, and on AMD CPUs `SYSENTER` in Long Mode raises `#UD` in hardware and does not enter `case 2`).
  - XSM: disabled (`# CONFIG_XSM is not set`); no XSM gate blocks a PV64 guest from executing `SYSENTER`.
  - Not established: physical Intel FRED silicon run (prior verification used Bochs `wildcat_lake` emulated FRED).

- **Decisive observation for a lab test:**
  Boot Xen `r44` with `fred=1` on an Intel FRED CPU (or Bochs `wildcat_lake` FRED emulator), execute `SYSENTER` inside a PV64 guest (both with and without `CALLBACKTYPE_sysenter` registered), and read `RFLAGS` inside the guest handler (`pushfq`): observe bit 9 (`X86_EFLAGS_IF`) == `0` under `fred=1` versus `1` under `fred=0` (IDT).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `2026-11-22`): **still present** at `xen/arch/x86/traps.c:2432`, unchanged since introduction in commit `76193ef47d` (`"x86/pv: System call handling in FRED mode"`, 2025-08-11).
  - `xsa-history.tsv`: no XSA recorded for `entry_from_pv`; regresses the XSA-202 invariant (`entry.S:236, 269`).
  - Tracker (`/srv/qubes-lab/tracker`) and prior lanes: **already found and verified** by lane `EXP-U71` (`finding-01`, Bochs-verified on `RELEASE-4.22.0` and `staging`) and also flagged from the exit side by chunk `XF44-0014` (`LEAD X44-0014-01`, `entry.S:184`). No match in `docs/submissions.md`.

- **Other tree (`r43`):**
  Not present in `r43` (Xen 4.19.6 predates FRED support; `entry_from_pv` does not exist in `r43/xen/arch/x86/traps.c`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/traps.c:entry_from_pv`: top hits `traps.c:entry_from_xen`, `entry.S:create_bounce_frame`, `entry.S:cstar_enter`, `entry.S:sysenter_eflags_saved`, `entry.S:iret_exit_to_guest`. Checked every site modifying `regs->eflags` / `regs->rflags` across `xen/arch/x86/`:
    - `entry_from_pv()` `case 1: /* SYSCALL */` (`traps.c:2432`) clears only `X86_EFLAGS_DF`, preserving `IF=1`.
    - `pv/iret.c:83-85` (`do_iret`), `domain.c:1339` (`arch_set_info_guest`), `pv/emul-priv-op.c:1405`, and `entry.S:236,269,399` all preserve or force `X86_EFLAGS_IF`.
  - `xenidx.py query --tree r44 "clear EFLAGS IF flag on PV guest syscall or sysenter return"`: top hits `entry.S:sysenter_eflags_saved` (explicitly re-sets `IF` at line 399), `pv/emulate.c:pv_emul_instruction_done` (only clears `RF`), `entry.S:iret_exit_to_guest` (sets `IF`), `entry-fred.S:eretu_exit_to_guest` (omits `IF` enforcement, pairing directly with `traps.c:2458`). No other PV path clears hardware `IF`.

- **Optional feature / mode defaults under Qubes:**
  - `fred`: controlled by Xen command-line parameter `fred=` (`opt_fred`, `xen/arch/x86/traps-setup.c:25-26, 394-395`). Default is `1` on AMD FRED CPUs (`!pv_shim`) and `0` on Intel FRED CPUs; Qubes `qubes-vmm-xen` `xen/.config:105` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`) does not pass `fred=`. Guest cannot change it.
  - PV64 stub domain: default device-model container for HVM qubes (`sys-net`, `sys-usb`, etc.) in Qubes OS (`qubes-vmm-xen` `0606`/`1007`/`1017` libxl stubdom patches and `qubes-core-admin` libvirt template). Guest cannot change it.

- **Ratings:**
  - `defect: high` — unambiguous bug clearing hardware `X86_EFLAGS_IF` before returning via `ERETU` to Ring-3 PV64 guest execution, causing a host pCPU lockup (release) or `ASSERT` panic (debug).
  - `trigger under Qubes defaults: low` — requires Intel FRED hardware AND non-default `fred=1` boot parameter (AMD CPUs where FRED defaults on do not execute `SYSENTER` in Long Mode); duplicate of `EXP-U71/finding-01` and `X44-0014-01`.

---

## LEAD X44-0091-02 | xen/arch/x86/traps.c:2578 | `handle_eretu_event()` reverses the `cpu_regs_fred_info` copy, leaking stale per-CPU event data (`%cr2`, `#DB`, NMI, `XFD_ERR`) from other domains into a PV64 guest

- **Path from attacker to the line:**
  1. An attacker running in a PV64 guest (in Qubes R4.4: a compromised PV64 Linux stub domain of an HVM qube, or an opt-in PV64 guest) runs on a FRED-enabled CPU (`opt_fred == 1`, default ON on AMD FRED CPUs per `traps-setup.c:395`).
  2. The guest arranges for `ERETU` returning to the guest to take a `#PF` (for example, by installing a `%cs` or `%ss` selector via `HYPERVISOR_iret` that references an LDT page whose guest mapping is unmapped/faulting, causing `ERETU` to fault during descriptor fetch).
  3. Hardware faults at `eretu` (`xen/arch/x86/x86_64/entry-fred.S:53`) in Ring 0, enters `entry_FRED_R0` (`entry-fred.S:65`), and calls `entry_from_xen(regs)` (`xen/arch/x86/traps.c:2591`).
  4. `entry_from_xen()` matches `regs->rip == (unsigned long)eretu` (`traps.c:2636`) and calls `handle_eretu_event(regs)` (`traps.c:2491`).
  5. `handle_eretu_event()` matches `case X86_EXC_PF:` (`traps.c:2551`), sets `recover = (unsigned long)entry_FRED_R3`, copies `regs` fields onto `gregs` (`traps.c:2578-2582`), and redirects `erets` to `entry_FRED_R3` (`traps.c:2584`).
  6. `entry_FRED_R3` calls `entry_from_pv(gregs)` (`traps.c:2275`), which reads `fi = cpu_regs_fred_info(gregs)` (`traps.c:2277`) and passes `fi->edata` to `handle_PF(gregs, fi->edata)` (`traps.c:2358`), which injects `fi->edata` into the guest's `arch.cr2` (`pv_inject_page_fault` at `traps.c:1804` -> `pv/traps.c:61-62`).

- **What the attacker controls and what goes wrong:**
  In `handle_eretu_event()`, `regs` is the Ring-0 fault frame produced by the failing `ERETU` (holding the real `#PF` faulting linear address in `cpu_regs_fred_info(regs)->edata`), while `gregs` is the underlying guest frame in the per-CPU `struct cpu_info` (`guest_cpu_user_regs`, immediately followed by `cpu_info._fred`). Line 2578 reverses the assignment operands compared to the comment and the four assignments immediately below it:
  ```c
  /* xen/arch/x86/traps.c:2574-2584 */
      /*
       * Next, copy the exception information from the current frame back onto
       * the interrupted frame, preserving the interrupted frame's %cs and %ss.
       */
      *cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);
      gregs->ssx = (regs->ssx & ~0xffff) | gregs->ss;
      gregs->csx = (regs->csx & ~0xffff) | gregs->cs;
      gregs->error_code   = regs->error_code;
      gregs->entry_vector = regs->entry_vector;

      fixup_exception_return(regs, recover, 0);
  ```
  Because `__context_switch()` (`xen/arch/x86/domain.c:2111, 2127`) saves and restores only `CTXT_SWITCH_STACK_BYTES` (`sizeof(struct cpu_user_regs)`), the per-CPU `cpu_info._fred` slot (`*cpu_regs_fred_info(gregs)`) is never cleared or context-switched; it holds the `edata` written by whichever PV vCPU (including another PV domain or PV dom0) last entered Xen from Ring 3 on that physical CPU.
  Consequences:
  - **shown:** On a `#PF` during `ERETU`, `handle_eretu_event()` overwrites the fault frame's `fred_info` with the stale guest-frame `fred_info` instead of updating `gregs`'s `fred_info`. When `entry_FRED_R3` -> `entry_from_pv()` -> `handle_PF()` runs, the guest's own LDT shadow mapping fixup fails (because `addr` is not in `GDT_LDT_VIRT_START..END`), and Xen injects `#PF` to the attacker guest with `cr2` set to the stale per-CPU `edata` — leaking page-fault linear addresses (e.g., kernel/ASLR user-space `%cr2`), `#DB` `PENDING_DBG`, NMI source bits, or `XFD_ERR` from other PV domains (including PV dom0) scheduled on the same physical CPU.
  - **shown:** Even within a single PV domain, valid lazy LDT shadow page faults on `ERETU` fail to map the LDT page because `handle_PF()` receives the wrong `addr` instead of the `GDT_LDT_VIRT_START` faulting linear address.

- **Preconditions under Qubes defaults:**
  - Domain type: PV64 domain (in Qubes R4.4: PV64 Linux stub domain for any HVM qube such as `sys-net` or `sys-usb`, or an opt-in PV64 guest) sharing a physical CPU with another PV64 domain (such as PV64 dom0 or another HVM stub domain).
  - Hardware and config: FRED-capable CPU with FRED active. Under Xen 4.22.0 (`r44`), `opt_fred` defaults to **ON** on AMD FRED CPUs (Zen 6+) when `!pv_shim` (`xen/arch/x86/traps-setup.c:395`), and requires opt-in `fred=1` on Intel FRED CPUs (Panther Lake / Diamond Rapids).
  - XSM: disabled (`# CONFIG_XSM is not set`); no extra privilege required beyond PV64 guest kernel execution.
  - Not established: physical AMD/Intel FRED silicon run (prior verification in `EXP-U56` / `EXP-U56-ver` used Bochs `wildcat_lake` emulated FRED).

- **Decisive observation for a lab test:**
  Boot Xen `r44` with FRED active on an AMD FRED host (default) or Intel FRED host/Bochs emulator (`fred=1`), schedule a victim PV64 domain (e.g., PV64 dom0) that takes a Ring-3 `#PF` at a known marker linear address on the same pCPU as an attacker PV64 guest executing `HYPERVISOR_iret` with a selector in an unmapped LDT page: observe the attacker guest receiving `#PF` with `%cr2` equal to the victim domain's faulting linear address instead of the guest's own LDT address.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `2026-11-22`): **still present** at `xen/arch/x86/traps.c:2552`, unchanged since introduction in commit `99edc6c2a0f5` (`"x86/pv: ERETU error handling"`, 2025-08-13).
  - `xsa-history.tsv`: no XSA covers FRED or `handle_eretu_event`.
  - Tracker (`/srv/qubes-lab/tracker`) and prior lanes: **already found, cross-family verified (PV dom0 -> PV domU leak on Bochs emulated FRED), and drafted for Xen security reporting** by `EXP-U56` (`EXP-U56-F01`), `EXP-U56-ver`, and `EXP-U56-F01-WRITER-A2` (`tracker/work/EXP-U56-ver/SUMMARY.md`, `proof-for-publish/xen__x86-fred-eretu-event-leak/README.md`).

- **Other tree (`r43`):**
  Not present in `r43` (Xen 4.19.6 predates FRED support; `handle_eretu_event` does not exist in `r43/xen/arch/x86/traps.c`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/traps.c:handle_eretu_event`: top hits `traps.c:entry_from_xen`, `entry.S:create_bounce_frame`, `entry.S:exception_with_ints_disabled`, `pv/iret.c:do_iret`. No other handler copies `cpu_regs_fred_info` between frames.
  - `xenidx.py query --tree r44 "FRED event data edata copy between fault frame and guest frame on ERETU"`: returned `handle_eretu_event` (#1), `cpu_regs_fred_info` (#4), `entry_from_xen` (#5), `entry_FRED_R3` (#8), `init_fred` (#9). Checked every caller of `cpu_regs_fred_info()` across the tree (`traps.c:2277, 2578, 2593`): line 2578 is the sole copy site.

- **Optional feature / mode defaults under Qubes:**
  - `fred`: `opt_fred` (`xen/arch/x86/traps-setup.c:25-26, 394-395`) defaults to `1` on AMD FRED CPUs (`!pv_shim`) and `0` on Intel FRED CPUs; Qubes `xen/.config:105` does not override `fred=`. Guest cannot change it.
  - PV64 stub domain & PV64 dom0: Qubes default for HVM qubes (`sys-net`, `sys-usb`, etc.) and dom0 (`qubes-vmm-xen` libxl stubdom patches and `qubes-core-admin`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — clear source-level reversed-operand bug causing cross-domain per-CPU event-data (`%cr2`, etc.) disclosure across PV64 domains including PV dom0, plus broken LDT lazy-fault handling under FRED.
  - `trigger under Qubes defaults: high` — active by default on AMD FRED CPUs (Zen 6+) with Qubes's default PV64 stub domains and PV64 dom0 (low/opt-in on Intel FRED CPUs where `fred=1` is required); duplicate of `EXP-U56-F01`.
