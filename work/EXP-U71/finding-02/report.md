# finding-02: FRED mode bypasses all PV speculation mitigations (`SPEC_CTRL`, `IBPB-entry`, `RSB`, `VERW`, `BHB`) and `XPTI`, and disables context-switch `IBPB` when `ibpb-entry` is active

Status: confirmed by full source audit (`RELEASE-4.21.1` through `RELEASE-4.22.0`, `RELEASE-4.22.1`, `stable-4.22` `59e7e39179`, and `staging` `bc0508cfb9`), compiled binary disassembly (`objdump -d` of `xen-4.22.0-stock-rel-syms` and `xen-staging-stock-rel-syms`), and live emulated-FRED Bochs boots (`Bochs 7b1baa792be0`, `wildcat_lake`) showing Xen logging `Support for PV VMs: MSR_SPEC_CTRL RSB VERW IBPB-entry` and `XPTI: Dom0 enabled, DomU enabled` while dropping `IBPB-ctxt` from `Xen settings:` and jumping past every PV mitigation in `restore_all_guest`. Not run on physical FRED silicon (hardware-only list: AMD Zen 6 / Intel Panther Lake). No fix code written by this Gemini lane (`PATCH-SPEC.md` and `PROSE-SPEC.md` prepared for the Claude Opus 5.5 verifier and writer lane).

## Four security grounds

- **Attacker and control:** Any unprivileged 64-bit PV guest (or, on Intel FRED, an HVM guest whose early VMExit path is interrupted by an NMI or `#MC` entering `entry_FRED_R0`). In Qubes OS R4.4, a compromised PV Linux stubdomain or an opt-in PV qube (plus HVM qubes on Intel `fred=1` for the `entry_FRED_R0` early-VMExit window).
- **Boundary crossed:** Cross-domain and guest-to-Xen microarchitectural isolation boundary (branch predictors / BTB / RSB / BHB, CPU fill/store buffers via `VERW`, `MSR_SPEC_CTRL` isolation, and Meltdown/XPTI page-table isolation). Under FRED, every PV entry/exit mitigation configured by `spec_ctrl.c` is silently skipped even when `xl dmesg` reports it active. Crucially, on AMD Zen 6 — where `fred=1` is **enabled by default** in Xen 4.22.0+ and documented as `"fully supported on AMD hardware"` — enabling `ibpb-entry` (either via `spec-ctrl=ibpb-entry` or on any FRED CPU lacking `SRSO_NO`/`SRSO_US_NO`) causes `spec_ctrl.c:1138` to **disable `opt_ibpb_ctxt_switch`** on the assumption that PV entry issues `IBPB`, leaving PV guests with **neither entry IBPB nor context-switch IBPB** (strictly weaker cross-domain BTB isolation than default). Likewise, `VERW` (`SCF_verw` / `opt_verw_pv` / `spec-ctrl=unpriv-mmio` as shipped in Qubes' `CONFIG_CMDLINE`), `RSB` stuffing, `BHB` clearing, and `XPTI` (`xpti=1`) never execute under FRED. On Intel FRED (`fred=1`, tech preview), `X86_FEATURE_SC_MSR_PV` is enabled by default, so PV guests' `WRMSR(MSR_SPEC_CTRL)` (`pv/emulate.c:123`) updates only `v->arch.msrs->spec_ctrl.raw` and is never loaded into hardware, and `entry_FRED_R0` omits `SCF_ist_sc_msr` and `SCF_ist_rsb` required for early-VMExit `#MC`/NMI protection even for HVM guests.
- **Precondition:** A FRED-capable CPU running Xen 4.22.0+ (default ON on AMD Zen 6+; opt-in `fred=1` on Intel Panther Lake / Diamond Rapids or Xen 4.21.1+) with any PV domain (dom0, PV stubdomain, PV domU) and either default Intel PV mitigations (`MSR_SPEC_CTRL`, `VERW`, HVM IST `SCF_ist_sc_msr`/`SCF_ist_rsb`), Qubes' `spec-ctrl=unpriv-mmio`, or any enabled PV mitigation (`ibpb-entry`, `verw`, `rsb`, `bhb`, `xpti`). Qubes R4.3 (Xen 4.19.6) predates FRED and is unaffected.
- **What was shown:** Source audit + `objdump -d` disassembly of `xen-4.22.0-stock-rel-syms` and `xen-staging-stock-rel-syms` (`poc/objdump-fred-entry-exit.txt`) proving that `restore_all_guest+0x0` patches its opening 5-byte NOP to `jmp eretu_exit_to_guest` ahead of the entire `VCPUMSR_spec_ctrl_raw` / `XPTI` / `SPEC_CTRL_EXIT_TO_PV` / `SPEC_CTRL_COND_VERW` sequence, and that `entry_FRED_R3`, `eretu_exit_to_guest`, and `entry_FRED_R0` contain zero `wrmsr`, `verw`, `mov %cr3`, RSB, BHB, or `lfence` instructions; plus live Bochs `wildcat_lake` emulated-FRED boots (`rel422-sysenter-fred1`, `rel422-spec-fred1`, `stg-spec-fred1`) proving Xen advertises `Support for PV VMs: MSR_SPEC_CTRL RSB VERW IBPB-entry` and `XPTI (64-bit PV only): Dom0 enabled, DomU enabled (with PCID)` while turning off `IBPB-ctxt` in `Xen settings:`.

## Technical details

1. **`restore_all_guest` (`xen/arch/x86/x86_64/entry.S:181-277`):**
   Line 184 (`ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED`) sits at offset `+0x0` of `restore_all_guest`, immediately before:
   - Lines 187-188: loading `VCPUMSR_spec_ctrl_raw` into `%r15d` (used by `SPEC_CTRL_EXIT_TO_PV` to apply guest `MSR_SPEC_CTRL` values stored by `pv_set_reg()` in `xen/arch/x86/pv/emulate.c:123`).
   - Lines 190-221: XPTI per-CPU root page-table L4 copy and `%cr3` switch (`pv_cr3`, `xen_cr3`, `use_pv_cr3`, `root_pgt_changed`).
   - Line 227: `SPEC_CTRL_EXIT_TO_PV` (`DO_SPEC_CTRL_EXIT_TO_GUEST` writing `MSR_SPEC_CTRL`, plus `DO_SPEC_CTRL_DIV`).
   - Lines 256, 271: `SPEC_CTRL_COND_VERW` (`testb $SCF_verw; verw`).

2. **`entry_FRED_R3` (`xen/arch/x86/x86_64/entry-fred.S:13-33`):**
   Executes `PUSH_AND_CLEAR_GPRS` -> `call entry_from_pv` -> `nmi_exit_to_guest` / `test_all_events`. Contains none of `SPEC_CTRL_ENTRY_FROM_PV` (`DO_COND_IBPB` for `X86_FEATURE_IBPB_ENTRY_PV`, `DO_OVERWRITE_RSB` for `X86_FEATURE_SC_RSB_PV`, `DO_SPEC_CTRL_ENTRY` for `X86_FEATURE_SC_MSR_PV`, `clear_bhb_loops`/`clear_bhb_tsx` for `SCF_entry_bhb`, `lfence` for `!X86_SPEC_NO_LFENCE_ENTRY_PV`) and no XPTI `xen_cr3` switch.

3. **`entry_FRED_R0` (`xen/arch/x86/x86_64/entry-fred.S:65-73`):**
   Executes `PUSH_AND_CLEAR_GPRS` -> `call entry_from_xen` -> `POP_GPRS` -> `erets`. Contains none of `SPEC_CTRL_ENTRY_FROM_INTR_IST` (`SCF_ist_sc_msr`, `SCF_ist_rsb`, `SCF_ist_ibpb`), `SPEC_CTRL_EXIT_TO_XEN`, `SPEC_CTRL_COND_VERW`, or XPTI `use_pv_cr3` restoration. On Intel VT-x (`spec_ctrl.c:1976-1982, 2131-2139`), `SCF_ist_sc_msr` and `SCF_ist_rsb` protect Xen even when running HVM guests if an NMI or `#MC` hits the early VMExit path before Xen restores `xen_spec_ctrl` and overwrites the RSB.

4. **`opt_ibpb_ctxt_switch` regression (`xen/arch/x86/spec_ctrl.c:1112-1139`):**
   When `opt_ibpb_entry_pv` and `opt_ibpb_entry_hvm` are both enabled (e.g., `spec-ctrl=ibpb-entry`, or any AMD CPU lacking `SRSO_NO` and `SRSO_US_NO`), line 1138 sets `opt_ibpb_ctxt_switch = 0`. In `xen/arch/x86/domain.c:2222`, `__context_switch()` only calls `spec_ctrl_new_guest_context()` (`IBPB`) when `opt_ibpb_ctxt_switch` is true. Under FRED, `entry_FRED_R3` never runs `DO_COND_IBPB`, so PV domains receive zero IBPB on entry and zero IBPB on context switch.

5. **No interaction check in `spec_ctrl.c` or `traps-setup.c`:**
   `git grep -i fred xen/arch/x86/spec_ctrl.c xen/arch/x86/include/asm/spec_ctrl_asm.h` returns zero matches across `RELEASE-4.22.0`, `RELEASE-4.22.1`, `stable-4.22` (`59e7e39179`), and `staging` (`bc0508cfb9`). `traps_init()` enables FRED by default on AMD without checking whether any incompatible PV mitigation or `xpti=1` is requested.

## Evidence

- Compiled disassembly (`poc/objdump-fred-entry-exit.txt`) of `xen-4.22.0-stock-rel-syms` and `xen-staging-stock-rel-syms`: confirms `entry_FRED_R3`, `eretu_exit_to_guest` (44 bytes), and `entry_FRED_R0` contain zero `wrmsr`, `verw`, `mov %cr3`, `lfence`, or BHB/RSB calls, while `restore_all_guest+0x0` holds the 5-byte `ALTERNATIVE` jump slot ahead of all PV mitigations.
- Live Bochs `wildcat_lake` emulated-FRED boot logs (`aws`, `boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, Bochs `7b1baa792be0`):
  - Default cmdline (`rel422-sysenter-fred1`, `fred=1`):
    - `Using FRED event delivery`
    - `Xen settings: BTI-Thunk: JMP, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD- BHI_DIS_S+, Other: IBPB-ctxt VERW BRANCH_HARDEN`
    - `Support for PV VMs: MSR_SPEC_CTRL VERW`
  - With `fred=1 spec-ctrl=ibpb-entry,verw=pv,rsb=pv xpti=1` (`rel422-spec-fred1` and `stg-spec-fred1`):
    - `Using FRED event delivery`
    - `Xen settings: BTI-Thunk: JMP, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD- BHI_DIS_S+, Other: VERW BRANCH_HARDEN` (`IBPB-ctxt` disappeared!)
    - `Support for PV VMs: MSR_SPEC_CTRL RSB VERW IBPB-entry`
    - `XPTI (64-bit PV only): Dom0 enabled, DomU enabled (with PCID)`

## Duplicate check

Zero matches in tracker, `docs/submissions.md`, `JUDGE-QUEUE`, `GITHUB-SNAPSHOT`, `xen-devel` Dec 2026 archive, and Xen `stable-4.22` / `staging` git history (checked 2026-12-17). Note: AMD Zen 6 itself is expected to enumerate `AUTO_IBRS`, `SRSO_NO`, `TSA_*_NO`, and `RDCL_NO` (so default AMD Zen 6 relies mainly on `IBPB-ctxt`), which is likely why this omission was not caught on initial AMD Zen 6 testing — but the omission silently breaks `spec-ctrl=ibpb-entry` (turning off `IBPB-ctxt`!), `spec-ctrl=verw` / future TSA-class AMD `VERW_CLEAR` updates, `spec-ctrl=rsb`, `xpti=1` on AMD Zen 6 default FRED, and breaks default `MSR_SPEC_CTRL`, `VERW`, and HVM `SCF_ist_*` on Intel FRED.

## Next steps for `EXP-U71-ver` (Claude Opus 5.5)

1. Independently verify the source, `objdump -d`, and Bochs boot logs (and optionally check whether `traps_init()` / `init_speculation_mitigations()` order permits gating `opt_fred` or adding `SPEC_CTRL` macros to `entry-fred.S`!).
2. Confirm exact severity/priority (`sec:mid` / `sec:low` depending on default AMD Zen 6 vs explicit mitigations / Intel FRED) and have a Claude writer draft the patchless bug report to `security@xenproject.org` (noting no embargo and public repo per 17 Dec user decision, following `PROSE-SPEC.md`).
