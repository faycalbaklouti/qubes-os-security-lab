# Findings — X44-0014

Chunk: `X44-0014` (`r44`, class `G`, `xen/arch/x86/x86_64/entry.S:1-1335`, `xen/arch/x86/x86_64/physdev.c:1-94`)

## LEAD X44-0014-01 | xen/arch/x86/x86_64/entry.S:184 | FRED exit jump in `restore_all_guest` bypasses `EFLAGS.IF` enforcement, letting FRED `SYSENTER` return to a PV64 guest with interrupts disabled

- **Path from attacker to the line:**
  1. Attacker executes `SYSENTER` from a PV64 guest (compromised PV64 Linux stubdomain or PV64 guest kernel/userspace) on a FRED-enabled CPU.
  2. Hardware enters `entry_FRED_R3` (`xen/arch/x86/x86_64/entry-fred.S:13`), calls `entry_from_pv(regs)` (`xen/arch/x86/traps.c:2275`).
  3. `entry_from_pv()` handles `X86_ET_OTHER` / vector 2 (`SYSENTER`) at `xen/arch/x86/traps.c:2439-2467`, executing `regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);` at line 2458 and queuing either `pv_inject_callback(CALLBACKTYPE_sysenter)` or `pv_inject_hw_exception(X86_EXC_GP, 0)`.
  4. `entry_FRED_R3` jumps to `test_all_events` (`entry-fred.S:29` -> `xen/arch/x86/x86_64/entry.S:66`), which invokes `.Lprocess_trapbounce` -> `create_bounce_frame` (`entry.S:111`, `entry.S:540-638`). `create_bounce_frame` updates `UREGS_eflags` only with `andl $~(AC|VM|RF|NT|TF)` (`entry.S:621-622`) and does not set `X86_EFLAGS_IF`.
  5. `test_guest_events` jumps to `restore_all_guest` (`entry.S:91` -> `entry.S:181`).
  6. At `xen/arch/x86/x86_64/entry.S:184`, `ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED` jumps directly to `eretu_exit_to_guest` (`entry-fred.S:35-54`), bypassing both `orq $X86_EFLAGS_IF, %r11` (`entry.S:236`) and `orb $X86_EFLAGS_IF >> 8, EFRAME_eflags + 1(%rsp)` (`entry.S:269`), and executes `eretu` (`entry-fred.S:53`) with `RFLAGS.IF == 0`.

- **What the attacker controls and what goes wrong:**
  A PV64 guest executes `SYSENTER` (with or without registering `CALLBACKTYPE_sysenter`). Because `restore_all_guest` bypasses IDT `EFLAGS` sanitization under FRED (regressing XSA-202) and `entry_from_pv()` clears `X86_EFLAGS_IF`, `eretu` loads `RFLAGS.IF == 0` into Ring-3 guest execution.
  ```asm
  /* xen/arch/x86/x86_64/entry.S:181-185 */
  FUNC_LOCAL(restore_all_guest)
          ASSERT_INTERRUPTS_DISABLED

          ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED
  ```
  ```c
  /* xen/arch/x86/traps.c:2456-2465 */
              regs->ssx = FLAT_USER_SS;
              regs->rsp = 0;
              regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);
              regs->csx = 3;
              regs->rip = 0;

              if ( !curr->arch.pv.sysenter_callback_eip )
                  pv_inject_hw_exception(X86_EXC_GP, 0);
              else
                  pv_inject_callback(CALLBACKTYPE_sysenter);
  ```
  Consequences:
  - **shown:** On a release hypervisor, the Ring-3 PV64 guest resumes execution with hardware `RFLAGS.IF == 0`, allowing a guest spin loop to permanently mask timer/reschedule/TLB-shootdown interrupts on that physical CPU (pCPU lockup / host hang or NMI watchdog panic).
  - **shown:** On a debug hypervisor, the first emulated privileged instruction in the PV64 guest handler hits `ASSERT(regs->eflags & X86_EFLAGS_IF)` in `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1382`), panicking the host.

- **Preconditions under Qubes defaults:**
  - Domain type: PV64 domain (in Qubes R4.4, PV64 Linux stubdomain for an HVM qube, or an opt-in PV qube).
  - Hardware & config: Intel FRED-capable CPU (Panther Lake / Diamond Rapids) with Xen boot parameter `fred=1` (opt-in tech preview on Intel; `xen/arch/x86/traps-setup.c:395` enables `opt_fred` by default only on AMD CPUs, and AMD CPUs do not support `SYSENTER` in Long Mode and raise `#UD` in hardware).
  - XSM: off under Qubes defaults (no XSM gate prevents a PV64 guest from executing `SYSENTER`).
  - Not established: physical Intel FRED silicon behavior (earlier lab verification used Bochs `wildcat_lake` emulation).

- **Decisive observation for a lab test:**
  Boot Xen `r44` with `fred=1` on a FRED-capable Intel CPU (or emulated FRED CPU such as Bochs `wildcat_lake`), run a PV64 guest that executes `SYSENTER` (with and without `CALLBACKTYPE_sysenter` registered), and read hardware `RFLAGS` inside the guest handler (`pushfq; pop`): observe bit 9 (`IF`) == `0` under `fred=1` versus `1` under `fred=0` (IDT).

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 2026-11-22): **still present** (`entry.S:184` unchanged from commit `87cfcbe9f0` `"x86/pv: Guest exception handling in FRED mode"`).
  - `xsa-history.tsv`: XSA-202 (`0e47f92b0725`) originally forced `EFLAGS.IF=1` in `restore_all_guest` / `iret_exit_to_guest`; FRED bypassed that fix.
  - Tracker / prior lanes (`/srv/qubes-lab/tracker`, `/srv/qubes-lab/runs/completion-20261212/EXP-U71/finding-01/report.md`): **already found and verified** by lane `EXP-U71` (`finding-01`).

- **Other tree (`r43`):**
  Not present in `r43` (Xen 4.19.6 predates FRED support; `entry.S` has no `X86_FEATURE_XEN_FRED` jump).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/x86_64/entry.S:restore_all_guest`: returned assembly symbols within `entry.S` (`cstar_enter`, `entry.o.unlikely`, `iret_exit_to_guest`, `switch_to_kernel`, `early_page_fault`, `lstar_enter`, `create_bounce_frame`). All IDT exits force `EFLAGS.IF=1`.
  - `xenidx.py query --tree r44 "FRED eretu exit to PV guest skipping EFLAGS IF and speculation mitigations and XPTI cr3"`: top hits `entry-fred.S:entry_FRED_R3`, `entry-fred.S:eretu_exit_to_guest`, `entry.S:restore_all_xen`. Checked every write to `regs->eflags`/`regs->rflags` across `xen/arch/x86/`; only `traps.c:2458` clears `IF` without restoring it, and `eretu_exit_to_guest` is the only PV exit skipping `IF` enforcement.

- **Optional feature / mode defaults under Qubes:**
  - `fred=1`: controlled by `opt_fred` (`xen/arch/x86/traps-setup.c:25-26, 394-395`), default `0` on Intel CPUs and `1` on AMD CPUs (`!pv_shim`); Qubes `qubes-vmm-xen/config:105` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`) and `xen.spec.in:779-783` do not pass `fred=`. Guest cannot change it.
  - PV64 stubdomain: default for HVM qubes (`sys-net`, `sys-usb`, etc.) via `qubes-core-admin` / `libxl` (`0606`/`1003` patches in `qubes-vmm-xen`).

- **Ratings:**
  - `defect: high` — clear regression of XSA-202 in `restore_all_guest` + `entry_from_pv` (`SYSENTER`), returning to a Ring-3 PV64 guest with hardware `IF=0`.
  - `trigger under Qubes defaults: low` — requires Intel FRED hardware AND opt-in `fred=1` on the Xen command line (on AMD where FRED is default, `SYSENTER` in Long Mode raises `#UD` in hardware and does not reach case 2); duplicate of `EXP-U71/finding-01`.

---

## LEAD X44-0014-02 | xen/arch/x86/x86_64/entry.S:184 | FRED exit jump in `restore_all_guest` bypasses PV `MSR_SPEC_CTRL`, `VERW`, and `XPTI` CR3 switching (and pairs with `entry-fred.S` skipping `IBPB`/`RSB`/`BHB`)

- **Path from attacker to the line:**
  1. Any PV64 guest (compromised PV64 Linux stubdomain or PV64 guest) enters Xen via any event/hypercall on a FRED-enabled CPU (`entry_FRED_R3`, `entry-fred.S:13`), and exits via `test_all_events` -> `restore_all_guest` (`entry.S:181`).
  2. At `xen/arch/x86/x86_64/entry.S:184`, `ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED` jumps over lines 187–276 to `eretu_exit_to_guest` (`entry-fred.S:35-54`).

- **What the attacker controls and what goes wrong:**
  A PV64 guest executes normal system calls/traps/hypercalls and enters/exits Xen via FRED. Because `restore_all_guest` jumps to `eretu_exit_to_guest` at offset `+0x0`:
  ```asm
  /* xen/arch/x86/x86_64/entry.S:181-228 */
  FUNC_LOCAL(restore_all_guest)
          ASSERT_INTERRUPTS_DISABLED

          ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED

          /* Stash guest SPEC_CTRL value while we can read struct vcpu. */
          mov VCPU_arch_msrs(%rbx), %rdx
          mov VCPUMSR_spec_ctrl_raw(%rdx), %r15d
          /* Copy guest mappings and switch to per-CPU root page table. */
          ...
          SPEC_CTRL_EXIT_TO_PV
          RESTORE_ALL
          ...
          SPEC_CTRL_COND_VERW
  ```
  Consequences:
  - **shown:** `restore_all_guest` skips loading guest `VCPUMSR_spec_ctrl_raw` / `SPEC_CTRL_EXIT_TO_PV` (lines 187–188, 224–227), skips XPTI per-CPU `pv_cr3` switching (lines 190–221), and skips `SPEC_CTRL_COND_VERW` (lines 256, 271) even when `spec-ctrl=unpriv-mmio` (Qubes default in `qubes-vmm-xen/config:105`), `verw=pv`, `xpti=1`, or `MSR_SPEC_CTRL` mitigations are reported active in `xl dmesg`.
  - **shown:** Combined with `entry-fred.S` omitting `SPEC_CTRL_ENTRY_FROM_PV`, if `ibpb-entry` is active for both PV and HVM (`spec_ctrl.c:1138`), `opt_ibpb_ctxt_switch` is cleared to `0`, leaving PV guests with neither entry IBPB nor context-switch IBPB.

- **Preconditions under Qubes defaults:**
  - Domain type: any PV64 domain (PV64 Linux stubdomain in Qubes R4.4).
  - Hardware & config: FRED-capable CPU with FRED active (`opt_fred = 1` by default on AMD Zen 6+ CPUs per `traps-setup.c:395`; opt-in `fred=1` on Intel Panther Lake / Diamond Rapids). Qubes sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`qubes-vmm-xen/config:105`), which enables `SCF_verw` for IOMMU-enabled domains, and AMD/Intel CPUs may enable `IBPB-entry`, `VERW`, `MSR_SPEC_CTRL`, or `XPTI`.
  - Not established: physical FRED silicon microarchitectural exploitation; note also that the Xen security team ruled on 2026-12-17 (tracker `proofs/xen__x86-fred-pv-ibpb-entry/README.md`) that omitting speculation mitigations in FRED mode is currently intended behavior of the FRED work, not a Xen security issue.

- **Decisive observation for a lab test:**
  Boot Xen `r44` with `fred=1` (or default on AMD FRED hardware) and `spec-ctrl=ibpb-entry,verw=pv xpti=1`, inspect `xl dmesg` (reports `Using FRED event delivery`, `Support for PV VMs: ... VERW IBPB-entry`, `XPTI: ... enabled`, and drops `IBPB-ctxt`), and verify via `objdump -d xen-syms` that `restore_all_guest+0x0` jumps directly to `eretu_exit_to_guest` which contains no `wrmsr`, `verw`, or `mov %cr3`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **still present** (`entry.S:184` unchanged).
  - `xsa-history.tsv`: touches the mitigations introduced by XSA-254, XSA-407, XSA-452, XSA-455, XSA-456.
  - Tracker / prior lanes (`/srv/qubes-lab/tracker`, `EXP-U71/finding-02/report.md`, `proofs/xen__x86-fred-pv-ibpb-entry/README.md`): **already found, reported to Xen security team, and retracted/ruled intended behavior on 2026-12-17**.

- **Other tree (`r43`):**
  Not present in `r43` (Xen 4.19.6 has no FRED support).

- **Variants (`xenidx.py`):**
  - `xenidx.py query --tree r44 "FRED eretu exit to PV guest skipping EFLAGS IF and speculation mitigations and XPTI cr3"`: matched `entry-fred.S:entry_FRED_R3` (missing `SPEC_CTRL_ENTRY_FROM_PV`), `entry-fred.S:eretu_exit_to_guest` (missing exit mitigations), and `entry-fred.S:entry_FRED_R0` (missing `SPEC_CTRL_ENTRY_FROM_INTR_IST`/`SPEC_CTRL_EXIT_TO_XEN`).

- **Optional feature / mode defaults under Qubes:**
  - `fred`: default `1` on AMD FRED CPUs, default `0` on Intel FRED CPUs (`xen/arch/x86/traps-setup.c:394-395`). Guest cannot change it.
  - `spec-ctrl=unpriv-mmio`: compiled-in default in `qubes-vmm-xen/config:105`. Guest cannot change it.
  - `xpti`: default `0` on AMD (`xpti_init_default` / Meltdown-immune), `1` on Meltdown-affected Intel CPUs (`spec_ctrl.c:384-400`).

- **Ratings:**
  - `defect: medium` — real mismatch between reported/configured PV speculation mitigations (and `opt_ibpb_ctxt_switch` suppression) and actual FRED entry/exit instructions, though Xen security team explicitly classified this as intended current behavior of FRED support.
  - `trigger under Qubes defaults: low` — requires FRED-capable silicon (AMD Zen 6+ or Intel Panther Lake with `fred=1`) and a PV64 guest; already reported and closed as intended behavior (`EXP-U71/finding-02`).

---

## LEAD X44-0014-03 | xen/arch/x86/x86_64/entry.S:200 | Unpatched XSA-516 in `r44`/`r43`: XPTI L4 page-table copy in `restore_all_guest` dereferences `VCPU_cr3` via directmap past the 5 TB PV directmap limit

- **Path from attacker to the line:**
  1. A PV64 guest (compromised PV64 Linux stubdomain or PV64 guest) runs on a host with physical RAM above 5 TB (or 3.5 TB with `CONFIG_BIGMEM`), with XPTI enabled for domU (`d->arch.pv.xpti == true`, default on Meltdown-affected Intel CPUs via `xpti_init_default()`, `xen/arch/x86/spec_ctrl.c:398`).
  2. The guest allocates/installs a guest L4 root page table backed by an MFN at physical address >= 5 TB (`HYPERVISOR_VIRT_END - DIRECTMAP_VIRT_START`, since `CONFIG_BIGMEM` is off in Qubes `xen/.config:29`).
  3. On return to the PV64 guest with `root_pgt_changed != 0` (e.g., after `toggle_guest_mode()` or `write_ptbase()`), execution reaches `restore_all_guest` (`xen/arch/x86/x86_64/entry.S:181-216`).

- **What the attacker controls and what goes wrong:**
  `restore_all_guest` computes the virtual address of the guest's L4 page table by adding `DIRECTMAP_VIRT_START` directly to the physical address in `VCPU_cr3(%rbx)` (`%r9`):
  ```asm
  /* xen/arch/x86/x86_64/entry.S:191-216 */
          mov   VCPU_cr3(%rbx), %r9
          GET_STACK_END(dx)
          mov   STACK_CPUINFO_FIELD(pv_cr3)(%rdx), %rdi
          test  %rdi, %rdi
          jz    .Lrag_keep_cr3
          mov   %rdi, %rax
          cmpb  $0, STACK_CPUINFO_FIELD(root_pgt_changed)(%rdx)
          je    .Lrag_copy_done
          movb  $0, STACK_CPUINFO_FIELD(root_pgt_changed)(%rdx)
          movabs $PADDR_MASK & PAGE_MASK, %rsi
          movabs $DIRECTMAP_VIRT_START, %rcx
          and   %rsi, %rdi
          and   %r9, %rsi
          add   %rcx, %rdi
          add   %rcx, %rsi
          mov   $ROOT_PAGETABLE_FIRST_XEN_SLOT, %ecx
          mov   root_table_offset(SH_LINEAR_PT_VIRT_START)*8(%rsi), %r8
          mov   %r8, root_table_offset(SH_LINEAR_PT_VIRT_START)*8(%rdi)
          rep movsq
  ```
  In a PV64 domain's page tables, Xen's directmap covers only PML4 slots 262–271 (`0xffff830000000000`–`0xffff87ffffffffff`, 5 TB, `xen/arch/x86/include/asm/config.h:98`); slots 272–511 (`0xffff880000000000`+, `config.h:108`) are guest-defined virtual address space.
  Consequences:
  - **shown:** If the guest's active L4 physical address (`%r9 & PADDR_MASK & PAGE_MASK`) is >= 5 TB (`0x50000000000`), `DIRECTMAP_VIRT_START + paddr` lands at or above `0xffff880000000000` — inside guest-controlled virtual address space (unmapped -> Xen fatal `#PF` host panic, or guest-mapped -> Xen copies unvalidated guest-controlled bytes directly into Xen's per-CPU `root_pgt` L4 page table!).
  - **inferred:** Copying arbitrary guest-controlled L4 entries into `root_pgt` bypasses Xen PV page-table validation (`promote_l4_table`), enabling arbitrary physical memory read/write and host privilege escalation (this is upstream XSA-516 / CVE-2026-79609).

- **Preconditions under Qubes defaults:**
  - Domain type: PV64 guest (PV64 Linux stubdomain for an HVM qube in Qubes R4.4 or R4.3).
  - Hardware & config: Host with physical RAM mapped at >= 5 TB (`CONFIG_BIGMEM` is disabled in `qubes-vmm-xen/config:29`), XPTI enabled for domU (`opt_xpti_domu == 1`, default on Meltdown-affected Intel CPUs, `spec_ctrl.c:398`), and IDT delivery (not FRED). Note: Qubes targets laptops/workstations where physical RAM above 5 TB is rare, though sparse high physical memory maps above 5 TB on large workstations/servers would meet the condition.
  - XSM: off under Qubes defaults; no special privilege needed beyond being a PV64 guest assigned a page above 5 TB.

- **Decisive observation for a lab test:**
  On an XPTI-enabled host (or simulated E820 layout placing domheap RAM at physical address >= 5 TB with `CONFIG_BIGMEM=n`), allocate a PV64 guest L4 table above 5 TB and map guest data at `DIRECTMAP_VIRT_START + pa(L4)`; on exit via `restore_all_guest` (`root_pgt_changed=1`), observe Xen either crashing with a fatal `#PF` at `entry.S:207`/`209` or copying the guest-mapped page contents into the per-CPU `root_pgt`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **FIXED upstream** in commit `288fb615858e` (2026-09-29, `"x86/pv: map each vCPU's root page table in its per-domain area"`, **XSA-516 / CVE-2026-79609**), which replaces the `DIRECTMAP_VIRT_START` source calculation in `entry.S:203-205` with `GDT_LDT_VIRT_START + PV_EFF_ROOT_PT_OFFSET` (`PV_EFF_ROOT_PT(v)`).
  - `xsa-history.tsv`: explicitly lists `XSA-516:288fb615858e(+6)`.
  - Qubes patch queues (`meta/r44/patches.tsv`, `meta/r43/patches.tsv`): **NOT applied** in either `r44` (Xen 4.22.0-1) or `r43` (Xen 4.19.6-9) — both only have `0500-xsa515.patch`, not XSA-516.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `XSA-516` and `CVE-2026-79609` found no existing advisory or tracker note.

- **Other tree (`r43`):**
  **Same vulnerable code present in `r43`** (`xen/arch/x86/x86_64/entry.S:170-186`), also missing the XSA-516 patch.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/x86_64/entry.S:restore_all_guest`: no other assembly routine copies L4 via `DIRECTMAP_VIRT_START`.
  - `xenidx.py query --tree r44 "XPTI copy guest L4 root page table via directmap into per-CPU root_pgt"`: top hits `smpboot.c:setup_cpu_root_pgt` (uses `maddr_to_virt` only on Xen's own `idle_pg_table` / `root_pgt`, which are allocated from xenheap <= 5 TB via `xenheap_max_mfn(lo)` at `setup.c:1914`), `mm.c:init_xen_l4_slots`, `mm.c:promote_l4_table`, `pv/domain.c:setup_compat_l4`. None exhibits the same guest-controlled domheap L4 directmap bug.

- **Optional feature / mode defaults under Qubes:**
  - `CONFIG_BIGMEM`: off (`# CONFIG_BIGMEM is not set`, `qubes-vmm-xen/config:29`), giving a 5 TB PV directmap ceiling.
  - `xpti`: default `1` on Meltdown-vulnerable Intel CPUs (`spec_ctrl.c:398`); guest cannot change it.
  - Physical memory > 5 TB: host hardware property; guest cannot change it.

- **Ratings:**
  - `defect: high` — confirmed upstream XSA-516 / CVE-2026-79609 (host privilege escalation / fatal panic) unpatched in both Qubes `r44` and `r43` trees.
  - `trigger under Qubes defaults: low` — requires a host with physical RAM mapped >= 5 TB (rare for Qubes desktop/laptop systems) plus Meltdown-vulnerable Intel CPU with XPTI active and a PV64 guest (stubdomain); already fixed upstream as XSA-516 (missing backport in Qubes `qubes-vmm-xen`).

---

## LEAD X44-0014-04 | xen/arch/x86/x86_64/entry.S:573 | `create_bounce_frame` pushes 64-bit FRED `regs->ssx` metadata onto PV64 guest stack instead of 16-bit `ss`

- **Path from attacker to the line:**
  1. A PV64 guest (stubdomain or PV guest) running under FRED (`X86_FEATURE_XEN_FRED`) triggers any hardware exception (e.g. `#UD`, `#GP`, `#PF`) or receives an external interrupt that enters `entry_FRED_R3` -> `entry_from_pv()` (`xen/arch/x86/traps.c:2275`) without overwriting `regs->ssx`.
  2. `entry_FRED_R3` jumps to `test_all_events` -> `.Lprocess_trapbounce` / `test_guest_events` -> `create_bounce_frame` (`xen/arch/x86/x86_64/entry.S:540`).

- **What the attacker controls and what goes wrong:**
  At `xen/arch/x86/x86_64/entry.S:573-576`:
  ```asm
          subq  $7*8,%rsi
          movq  UREGS_ss+8(%rsp),%rax
          ALTERNATIVE "", stac, X86_FEATURE_XEN_SMAP
          movq  VCPU_domain(%rbx),%rdi
          STORE_GUEST_STACK(rax,6)        # SS
  ```
  Under IDT delivery, the upper 48 bits of `UREGS_ss` are always zero. Under FRED delivery, hardware populates bits 16–63 of `regs->ssx` with FRED event metadata (`sti`, `swint`, `nmi`, `vector`, `type`, `enclave`, `l`, `nested`, `insnlen`). Using 64-bit `movq` instead of `movzwq` copies those upper 48 bits onto the PV64 guest stack frame.
  Consequences:
  - **shown:** The PV64 guest stack receives non-zero upper 48 bits in the `SS` slot (its own FRED event metadata), diverging from the PV64 IDT ABI (whereas `domain.c:1929` failsafe callback uses `uint16_t regs->ss` and `entry.S:586` uses `movw` for `CS`).
  - **shown:** No cross-domain data is leaked (only the guest's own event metadata) and `do_iret()` (`pv/iret.c:87`) reads only the low 16 bits (`regs->ss = iret_saved.ss | 3`), so this is a non-security ABI inconsistency (`bug:low`).

- **Preconditions under Qubes defaults:**
  - Domain type: PV64 guest (PV64 Linux stubdomain).
  - Hardware & config: FRED-capable CPU with FRED active (default `1` on AMD Zen 6+, opt-in `fred=1` on Intel Panther Lake).

- **Decisive observation for a lab test:**
  On a FRED-enabled host/emulator (`fred=1`), trigger a user-mode `#UD` in a PV64 guest and inspect the 64-bit `SS` word pushed onto the guest kernel bounce stack: bits 63..16 are non-zero (e.g., `0x020300060000e02b`) under `fred=1`, versus `0x000000000000e02b` under `fred=0`.

- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **still present** (`entry.S:581` still uses `movq UREGS_ss+8(%rsp), %rax`).
  - `xsa-history.tsv`: no XSA covers this.
  - Tracker / prior lanes (`EXP-U71/notes/note-fred-bounce-ss.md`, `EXP-U71-ver/notes/note-bounce-ss-and-dup.md`): **already found and verified** as `EXP-U71-N02` (classified `bug:low`, non-security ABI inconsistency).

- **Other tree (`r43`):**
  `entry.S` in `r43` has the same `movq UREGS_ss+8(%rsp), %rax`, but `r43` has no FRED support so bits 63..16 are always zero.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/x86_64/entry.S:create_bounce_frame`: checked `domain.c:1929` (`put_guest(regs->ss, rsp - 1)` — already 16-bit `uint16_t`, zero-extended cleanly) and `entry.S:586` (`movw UREGS_cs+8(%rsp), %ax` — already 16-bit). No other PV64 stack-push site leaks `ssx`.

- **Optional feature / mode defaults under Qubes:**
  - `fred`: default `1` on AMD FRED CPUs, default `0` on Intel FRED CPUs (`xen/arch/x86/traps-setup.c:394-395`). Guest cannot change it.

- **Ratings:**
  - `defect: low` — non-security PV64 ABI inconsistency under FRED; only the guest's own event metadata is written to its own stack.
  - `trigger under Qubes defaults: medium` — triggers automatically on any PV64 stubdomain running on AMD FRED hardware (where FRED is default), but has no security impact.
