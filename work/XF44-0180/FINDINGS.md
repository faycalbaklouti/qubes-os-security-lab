# Findings — X44-0180 (tree r44)

## LEAD X44-0180-01 | xen/arch/x86/include/asm/processor.h:248 | `write_cr4()` IRQ race on PV64 `FSGSBASE` 0->1 desyncs `info->cr4` from hardware `%cr4` causing Ring-0 `#UD` crash

### Entry point and call chain
1. Compromised PV64 guest kernel (Qubes PV64 Linux stub domain) executes `MOV CR4` setting `X86_CR4_FSGSBASE` from `0` to `1` -> traps with `#GP(0)`.
2. `xen/arch/x86/x86_64/entry.S:910-915`: checks guest `EFLAGS.IF` (always `1` for PV64), executes `sti`, dispatches `do_general_protection()`.
3. `xen/arch/x86/traps.c:1460-1461`: `pv_emulate_privileged_op(regs)` -> `x86_emulate()` -> `write_cr(4, val)` (`xen/arch/x86/pv/emul-priv-op.c:843-845`).
4. `xen/arch/x86/pv/emul-priv-op.c:844-845`: `curr->arch.pv.ctrlreg[4] = pv_fixup_guest_cr4(curr, val); write_cr4(pv_make_cr4(curr));` — runs with hardware IRQs enabled.
5. `xen/arch/x86/include/asm/processor.h:272-278`: updates `info->cr4` and hardware `%cr4` without disabling IRQs.
6. Concurrent TLB-shootdown IPI on the same pCPU: `invalidate_interrupt()` (`xen/arch/x86/smp.c:250-258`) -> `flush_area_local()` (`xen/arch/x86/flushtlb.c:224`) -> `do_tlb_flush()` (`xen/arch/x86/flushtlb.c:93-96`) calls `read_cr4()` and `write_cr4()` inside the interrupt handler.
7. Subsequent Xen Ring-0 `rdfsbase`/`wrfsbase`/`rdgsbase`/`wrgsbase` (e.g., `paravirt_ctxt_switch_from()` -> `save_segments()` at `xen/arch/x86/domain.c:1980-1983` or `xen/arch/x86/include/asm/fsgsbase.h:66-114`) reads `read_cr4() & X86_CR4_FSGSBASE` -> `#UD` in Ring 0 -> `do_invalid_op()` (`xen/arch/x86/traps.c:1352-1355`) -> `fatal_trap()`.

### What the attacker controls and what goes wrong
`PV_CR4_GUEST_MASK` (`xen/arch/x86/include/asm/pv/domain.h:66-67`) lets a PV64 guest toggle `X86_CR4_FSGSBASE` whenever `p->feat.fsgsbase` is set (`cpufeatureset.h:188` marks `FSGSBASE` `A`, exposed by default). In `write_cr4()` (`xen/arch/x86/include/asm/processor.h:272-278`):

```c
    info->cr4 = val & (info->cr4 | ~X86_CR4_FSGSBASE);

    asm volatile ( "mov %[val], %%cr4"
                   : "+m" (info->cr4) /* Force ordering without a barrier. */
                   : [val] "r" (val) );

    info->cr4 = val;
```

When transitioning `X86_CR4_FSGSBASE` from `0` to `1` while `X86_CR4_PGE` is set:
- Line 272 leaves `info->cr4` with `FSGSBASE=0, PGE=1`.
- Line 274 writes hardware `%cr4` with `FSGSBASE=1, PGE=1`.
- If `invalidate_interrupt()` -> `do_tlb_flush()` (`xen/arch/x86/flushtlb.c:91-97`) fires between line 274 and line 278 when `!use_invpcid`:
  ```c
    if ( use_invpcid )
        invpcid_flush_all();
    else if ( (cr4 = read_cr4()) & X86_CR4_PGE )
    {
        write_cr4(cr4 & ~X86_CR4_PGE);
        write_cr4(cr4);
    }
  ```
  `read_cr4()` returns the stale `info->cr4` (`FSGSBASE=0, PGE=1`), and `do_tlb_flush()` writes `FSGSBASE=0, PGE=1` back into hardware `%cr4`.
- Interrupt returns to line 278, which writes `info->cr4 = val` (`FSGSBASE=1, PGE=1`).
- Consequences:
  - **shown**: `info->cr4` permanently reports `X86_CR4_FSGSBASE=1` while hardware `%cr4` has `X86_CR4_FSGSBASE=0`.
  - **shown**: On the next `save_segments()` (`xen/arch/x86/domain.c:1980-1982`) or any `fsgsbase.h:66-114` helper, Xen executes `__rdfsbase()`/`__wrfsbase()`/`__rdgsbase()`/`__wrgsbase()` in Ring 0 with hardware `CR4.FSGSBASE=0`, raising `#UD` in Xen Ring 0 (non-`UDB` instruction -> `do_invalid_op()` `goto die` -> host crash/panic).

### Preconditions under Qubes defaults
- Attacker controls kernel mode in a PV64 domain (e.g., compromised HVM PV64 Linux stub domain).
- Host CPU has `FSGSBASE` (`X86_FEATURE_FSGSBASE`), lacks `INVPCID` (`use_invpcid == false`, true on bare-metal AMD Zen 1/Zen 2 and Intel Ivy Bridge), has `d->arch.pv.xpti == false` (default on AMD Zen 1/Zen 2 and Meltdown-immune CPUs), and `opt_global_pages == true` (default on bare metal, `pv/domain.c:177-179`).
- A TLB shootdown IPI (`invalidate_interrupt` with `order > 0` / global flush) arrives on the vCPU's pCPU between `mov %[val], %%cr4` and `info->cr4 = val`. Could not establish exact win-rate on a 1-vCPU Qubes stubdom relying on background dom0/other-domain global flushes vs a multi-vCPU PV64 guest issuing `MMUEXT_TLB_FLUSH_MULTI`.

### Decisive observation for a lab test
On an AMD Zen 1/Zen 2 (or `invpcid=0 xpti=0` Intel) host with `FSGSBASE`, repeatedly toggling `CR4.FSGSBASE` `0 -> 1 -> 0` from a PV64 guest while another CPU triggers global TLB shootdown IPIs (`FLUSH_TLB_GLOBAL`) results in a Xen Ring-0 `#UD` fatal trap at `save_segments` (or `read_fs_base`/`write_fs_base`) showing `CR4` without `FSGSBASE` while `cpu_info->cr4` has `FSGSBASE` set.

### Duplicate search
- Newest upstream `xen` (`119f9b8f47`, QubesOS/xen dev-qubes 4.23-unstable): `git log -L :write_cr4:xen/arch/x86/include/asm/processor.h` shows the last touch was `dffb6c488a` (`x86: PCID is unused when !PV`) after `eccc170053` (XSA-293); lines 272-278 are unchanged and unfixed.
- `xsa-history.tsv`: `XSA-293:eccc170053e4` introduced lines 272-278; no subsequent XSA fixed the `write_cr4()` IRQ race.
- Tracker grep (`/srv/qubes-lab/tracker`): no advisory or finding covers this `write_cr4()` IRQ race (only `XV-004` unrelated `hvm_set_cr4` query hit and `XSA-494` patch context).

### Comparison with r43
Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/processor.h:265-296` and `flushtlb.c`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/include/asm/processor.h:write_cr4` (top 15): checked `set_in_cr4` (boot-only), `switch_cr3_cr4` (`flushtlb.c:118` wraps `write_cr4` with `local_irq_save`), `write_cr0`/`write_cr3` (no per-CPU shadow cache), `pv_make_cr4`/`write_cr` (caller of `write_cr4`), `hvm_set_cr4`/`hvm_set_cr0`/`svm_update_guest_cr`/`vmx_update_guest_cr` (guest virtual CRs only).
- `xenidx.py query --tree r44 "update per-CPU cached control register or MSR state across hardware write without disabling interrupts"` (top 15): checked `update_mcu_opt_ctrl` (`cpu/intel.c:24-37`, boot/resume only), `mtrr_wrmsr` (dom0 only; note `mtrr/generic.c:465,493` also calls `write_cr4` from IPI rendezvous even when `use_invpcid` is true, though MTRR updates are dom0-only), `guest_wrmsr` / `vmx_msr_write_intercept` (no matching host-CR cache desync). No additional guest-reachable variants found.

### Optional features, modes, and Qubes defaults
- PV64 Linux stub domain for HVM qubes: enabled by default (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `linux-stubdom` defaults to `True`); guest cannot change domain type.
- `FSGSBASE` in PV CPU policy: enabled by default on capable CPUs (`cpufeatureset.h:188` flag `A`); guest cannot enable if host lacks it.
- `use_invpcid`: `opt_invpcid && cpu_has_invpcid` (`setup.c:2082`); off on AMD Zen 1/2 and Intel Ivy Bridge by hardware absence, on by default on Haswell+ / Zen 3+ unless `invpcid=0` on Xen cmdline (not set in `qubes-vmm-xen/config:105`); guest cannot change it.
- `d->arch.pv.xpti`: `opt_xpti_domu` defaults off on AMD and Meltdown-immune Intel CPUs, on for Meltdown-affected Intel CPUs (`spec_ctrl.c`); guest cannot change it.
- `opt_global_pages`: defaults to `true` on bare metal (`pv/domain.c:176-179`); guest cannot change it.

### Ratings
- `defect: high` — `write_cr4()` explicitly attempts interrupt safety for `info->cr4.FSGSBASE` but omits IRQ masking against interrupt-context `do_tlb_flush()` -> `write_cr4()`, creating a permanent `info->cr4` vs hardware `%cr4` desync and fatal Ring-0 `#UD`.
- `trigger under Qubes defaults: medium` — Reachable from a default PV64 stubdom on bare-metal AMD Zen 1/Zen 2 hosts (where `!use_invpcid`, `!xpti`, `FSGSBASE`, and `PGE` all hold by default), but not triggerable on Haswell+/Zen 3+ CPUs with `use_invpcid=true` and requires hitting a narrow instruction window with a TLB-shootdown IPI.

---

## LEAD X44-0180-02 | xen/arch/x86/include/asm/spec_ctrl.h:141 | `__spec_ctrl_enter_idle()` sets `SCF_use_shadow` without `X86_FEATURE_SC_MSR_IDLE`, letting idle wake IRQs/NMIs zero `MSR_SPEC_CTRL`

### Entry point and call chain
1. Boot setup (`xen/arch/x86/spec_ctrl.c:1966-1984`, `2010-2055`, `1713`, `2157-2159`): on any Intel `IBRSB` CPU, `opt_msr_sc_pv`/`opt_msr_sc_hvm` (both default `true`, lines 25-26) set `default_scf |= SCF_ist_sc_msr`. On all Intel eIBRS CPUs (`cpu_has_eibrs`) and on all pre-eIBRS Intel CPUs with `smt=off` (`!hw_smt_enabled`), line 2157-2159 leaves `X86_FEATURE_SC_MSR_IDLE` **unset**, even when `default_xen_spec_ctrl != 0` (`IBRS`, `STIBP`, `BHI_DIS_S`, `SSBD`, `PSFD`).
2. Idle entry (triggered whenever guests block/yield/halt): `default_idle()` (`xen/arch/x86/domain.c:93-95`), `acpi_idle_do_entry()` (`xen/arch/x86/acpi/cpu_idle.c:540-542`, `734-736`), `mwait_idle()` fallback (`xen/arch/x86/cpu/mwait-idle.c:1074-1076`), or `mwait_idle_with_hints()` (`xen/arch/x86/acpi/cpu_idle.c:499-506`, with `sti_mwait_cli` on `CPUIDLE_FLAG_IRQ_ENABLE` C1 in `mwait-idle.c:567,589,1118`) calls `__spec_ctrl_enter_idle(info, ...)` (`xen/arch/x86/include/asm/spec_ctrl.h:130-166`).
3. Hardware IRQ (every wakeup from `safe_halt()` or `sti_mwait_cli`) or NMI/#MC (during `mwait`) enters `common_interrupt` (`xen/arch/x86/x86_64/entry.S:773-801`) or IST handler and exits to idle via `ret_from_intr` -> `restore_all_xen` (`entry.S:703-704,754`) -> `SPEC_CTRL_EXIT_TO_XEN` (`xen/arch/x86/include/asm/spec_ctrl_asm.h:455-480`).
4. `SPEC_CTRL_EXIT_TO_XEN` observes `SCF_ist_sc_msr` and `SCF_use_shadow` both set, and executes `wrmsr(MSR_SPEC_CTRL, info->shadow_spec_ctrl)` = **`0`**.
5. Idle loop resumes and calls `spec_ctrl_exit_idle(info)` (`xen/arch/x86/include/asm/spec_ctrl.h:175-201`), which clears `SCF_use_shadow` but skips `wrmsr` because `X86_FEATURE_SC_MSR_IDLE` is unset.

### What the attacker controls and what goes wrong
An untrusted qube (HVM, PVH, PV64 stubdom, or driver domain) controls vCPU halting/blocking and triggers wakeups via timers, event channels, or passthrough interrupts, repeatedly driving host pCPUs through idle entry and exit.

In `__spec_ctrl_enter_idle()` (`xen/arch/x86/include/asm/spec_ctrl.h:141-147`) and `spec_ctrl_exit_idle()` (`spec_ctrl.h:185-189`):

```c
    /* __spec_ctrl_enter_idle(): */
    info->shadow_spec_ctrl = val; /* 0 */
    barrier();
    info->scf |= SCF_use_shadow;
    barrier();
    alternative_input("", "wrmsr", X86_FEATURE_SC_MSR_IDLE,
                      "a" (val), "c" (MSR_SPEC_CTRL), "d" (0));
    barrier();
```
```c
    /* spec_ctrl_exit_idle(): */
    info->scf &= ~SCF_use_shadow;
    barrier();
    alternative_input("", "wrmsr", X86_FEATURE_SC_MSR_IDLE,
                      "a" (val), "c" (MSR_SPEC_CTRL), "d" (0));
    barrier();
```

In `SPEC_CTRL_EXIT_TO_XEN` (`xen/arch/x86/include/asm/spec_ctrl_asm.h:460-478`):
```asm
    movzbl STACK_CPUINFO_FIELD(scf)(%r14), %ebx
    testb $SCF_ist_sc_msr, %bl
    jz .L\@_skip_sc_msr
    xor %edx, %edx
    testb $SCF_use_shadow, %bl
    jz .L\@_skip_sc_msr
    mov STACK_CPUINFO_FIELD(shadow_spec_ctrl)(%r14), %eax
    mov $MSR_SPEC_CTRL, %ecx
    wrmsr
```

- **shown**: When `SCF_ist_sc_msr` is set and `X86_FEATURE_SC_MSR_IDLE` is unset, every IRQ waking `safe_halt()` / `sti_mwait_cli` (and every NMI/#MC during `mwait`) causes `SPEC_CTRL_EXIT_TO_XEN` to write `0` into hardware `MSR_SPEC_CTRL`, and `spec_ctrl_exit_idle()` leaves `MSR_SPEC_CTRL == 0`.
- **shown**: After leaving idle, Xen runs `do_softirq()`, `schedule()`, `context_switch()`, timers, `HVM_DPCI_SOFTIRQ`, `vmx_do_resume()`, and `vmx_intr_assist()` with hardware `MSR_SPEC_CTRL == 0` (`IBRS=0`, `STIBP=0`, `SSBD=0`, `PSFD=0`, `BHI_DIS_S=0`) until the next PV entry (`SC_MSR_PV`), VMExit (`SC_MSR_HVM`), or subsequent interrupt reloads `info->xen_spec_ctrl`. On Intel eIBRS/CET CPUs where Xen selects `THUNK_JMP` (no retpoline, `spec_ctrl.c:1890-1901,1949-1950`), Xen indirect calls run without eIBRS or `BHI_DIS_S`.
- **shown**: On `cpu_has_vmx_virt_spec_ctrl` CPUs (`xen/arch/x86/hvm/vmx/vmx.c:864-878`), VMX virtualized `MSR_SPEC_CTRL` derives masked bits (`SPEC_CTRL_MASK = SPEC_CTRL_BHI_DIS_S`) from host `MSR_SPEC_CTRL` on VMEntry; entering a guest with host `MSR_SPEC_CTRL == 0` clears forced `BHI_DIS_S` during that guest slice until the next VMExit.
- **inferred**: Cross-domain Spectre v2 / BHI / SSB transient-execution exposure against Xen code running on idle exit (and against guests relying on forced `BHI_DIS_S` under virtualized `MSR_SPEC_CTRL`).

### Preconditions under Qubes defaults
- Intel host with `X86_FEATURE_IBRSB` and non-zero `default_xen_spec_ctrl` (all Intel eIBRS/CET CPUs, or pre-eIBRS Intel CPUs with `IBRS`/`SSBD` enabled).
- `X86_FEATURE_SC_MSR_IDLE` unset: always true on Intel eIBRS CPUs (`!cpu_has_eibrs` is false) and always true on all Intel CPUs under Qubes default `smt=off` (`hw_smt_enabled` is false).
- CPU enters an idle path that enables IRQs (`default_idle`/`safe_halt`, `acpi_idle_do_entry(ACPI_CSTATE_EM_HALT)`, `mwait_idle` when menu governor selects `next_state == 0` at `mwait-idle.c:1062-1076`, or `skx_cstates`/`icx_cstates` C1 `sti_mwait_cli`), or takes an NMI/#MC during `mwait`/`ACPI_CSTATE_EM_SYSIO`.
- Could not establish from static review alone how often the menu governor hits `next_state == 0` (`safe_halt`) on non-SKX/ICX laptops (e.g., Alder Lake/Raptor Lake) vs taking `mwait(MWAIT_ECX_INTERRUPT_BREAK)`.

### Decisive observation for a lab test
On an Intel eIBRS (or `smt=off` Intel with `default_xen_spec_ctrl != 0`) host, reading hardware `MSR_SPEC_CTRL` immediately after `spec_ctrl_exit_idle()` (or at the start of `do_softirq()`/`schedule()` after waking from `safe_halt()` / C1 `sti_mwait_cli` or an NMI in `mwait`) returns `0` instead of `info->xen_spec_ctrl` (non-zero).

### Duplicate search
- Newest upstream `xen` (`119f9b8f47`, 4.23-unstable): `git log -L` on `__spec_ctrl_enter_idle` (last touched `01429bbb0a`, XSA-471) and `spec_ctrl_exit_idle` (last touched `a199bb283b`) shows both functions unchanged and unfixed.
- `xsa-history.tsv`: `XSA-267`, `XSA-273`, `XSA-471` touched `spec_ctrl.h`; none guarded `SCF_use_shadow` on `X86_FEATURE_SC_MSR_IDLE`.
- Tracker grep (`/srv/qubes-lab/tracker`): `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md:223` previously marked idle `SCF_use_shadow` "Verified Clean" and missed this bug; no tracker finding reports it.

### Comparison with r43
Identical code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/spec_ctrl.h:133-204` and `spec_ctrl_asm.h`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/include/asm/spec_ctrl.h:__spec_ctrl_enter_idle` & `spec_ctrl_exit_idle` (top 15 each): checked `default_idle`, `default_dead_idle`, `mwait_idle_with_hints`, `mwait_idle`, `acpi_idle_do_entry`, `acpi_dead_idle` (all call `__spec_ctrl_enter_idle`/`spec_ctrl_enter_idle` and `spec_ctrl_exit_idle`, sharing this single root cause), and `init_speculation_mitigations` (`spec_ctrl.c:2496-2508` sets `SCF_use_shadow` during BSP delayed init and clears it in `setup.c:2231` followed by an unconditional `wrmsrl(MSR_SPEC_CTRL, default_xen_spec_ctrl)` at `setup.c:2233` — properly paired).
- `xenidx.py query --tree r44 "set shadow_spec_ctrl or SCF_use_shadow flag without matching MSR_SPEC_CTRL write or restore"` (top 15): checked `init_shadow_spec_ctrl_state` (boot init), `DO_SPEC_CTRL_EXIT_TO_GUEST` (`spec_ctrl_asm.h:217-234`, gated on `X86_FEATURE_SC_MSR_PV` matching `SPEC_CTRL_ENTRY_FROM_PV`/`INTR`), `vvmx.c` shadow VMCS helpers (unrelated). No other mis-gated `SCF_use_shadow` sites found.

### Optional features, modes, and Qubes defaults
- `smt=off`: enabled by default in Qubes (`qubes-vmm-xen/xen.spec.in:769-770,778-779`); forces `hw_smt_enabled = false`, disabling `X86_FEATURE_SC_MSR_IDLE` on all Intel CPUs; guest cannot change it.
- `opt_msr_sc_pv` / `opt_msr_sc_hvm`: both default `true` (`spec_ctrl.c:25-26`, not disabled in `qubes-vmm-xen/config:105`); sets `SCF_ist_sc_msr` on all Intel `IBRSB` CPUs; guest cannot change it.
- `default_xen_spec_ctrl`: non-zero by default on Intel eIBRS/CET CPUs (`SPEC_CTRL_IBRS | SPEC_CTRL_STIBP`, plus `SPEC_CTRL_BHI_DIS_S` when supported); guest cannot change it.
- `cpuidle` / `mwait-idle` / `default_idle`: Xen default on Intel (`mwait-idle` uses `CPUIDLE_FLAG_IRQ_ENABLE` `sti_mwait_cli` on SKX/ICX C1 and `safe_halt` on `next_state == 0` fallback across all models; `default_idle`/`acpi_idle` C1 use `safe_halt`); guest cannot change idle driver, though guest wakeup cadence influences C-state selection (`next_state == 0` / C1).

### Ratings
- `defect: high` — Unconditional `SCF_use_shadow = 1` / `shadow_spec_ctrl = 0` paired with `X86_FEATURE_SC_MSR_IDLE`-gated `wrmsr` directly causes `SPEC_CTRL_EXIT_TO_XEN` to zero `MSR_SPEC_CTRL` without restoration on idle exit.
- `trigger under Qubes defaults: high` — Happens deterministically on default Qubes Intel eIBRS (and `smt=off` non-zero `xen_spec_ctrl`) hosts whenever a CPU wakes from `safe_halt()` / `sti_mwait_cli` or takes an NMI during `mwait`, leaving Xen's post-idle execution (and `virt_spec_ctrl` forced `BHI_DIS_S`) with `MSR_SPEC_CTRL == 0`.
