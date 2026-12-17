# PATCH-SPEC for EXP-U71-F02 (for Claude writer / verifier lane)

This specification was written by Gemini 4 Neon (no fix code written). Xen reports carry no patch (15 Dec Xen DCO steer); this describes what an upstream fix must do in words.

## Owners of state

- `xen/arch/x86/x86_64/entry-fred.S` (`entry_FRED_R3`, `eretu_exit_to_guest`, `entry_FRED_R0`) and `xen/arch/x86/x86_64/entry.S` (`restore_all_guest`).
- `xen/arch/x86/spec_ctrl.c` (`init_speculation_mitigations()`, `ibpb_calculations()`) and `xen/arch/x86/traps-setup.c` (`traps_init()`).

## What the fix must do

Two complementary options (maintainers choose based on whether full `SPEC_CTRL` + `XPTI` support in `entry-fred.S` is ready or whether unsupported combinations should disable FRED / keep `IBPB-ctxt`):

1. **Full fix in `entry-fred.S` / `entry.S`:**
   - Wire `SPEC_CTRL_ENTRY_FROM_PV` (and XPTI `xen_cr3` switch, if XPTI is allowed with FRED) into `entry_FRED_R3` immediately after `PUSH_AND_CLEAR_GPRS` (before `call entry_from_pv`).
   - Move the `ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED` in `restore_all_guest` below the `VCPUMSR_spec_ctrl_raw` load, XPTI `pv_cr3` switch, and `SPEC_CTRL_EXIT_TO_PV`, and add `SPEC_CTRL_COND_VERW` in `eretu_exit_to_guest` right before `eretu` (after `POP_GPRS` and `cmovnz`, noting `SPEC_CTRL_COND_VERW` clobbers `EFLAGS` so `cmovnz` must precede it).
   - Wire `SPEC_CTRL_ENTRY_FROM_INTR_IST` / `SPEC_CTRL_EXIT_TO_XEN` / `SPEC_CTRL_COND_VERW` into `entry_FRED_R0` (checking `regs->fred_cs.sl` / `SCF_ist_*` as needed for Intel early-VMExit `#MC`/NMI safety).
2. **Minimum safety guard if `entry-fred.S` omits XPTI or some mitigations temporarily:**
   - In `init_speculation_mitigations()` (or `traps_init()`), never leave `opt_ibpb_ctxt_switch = 0` when `opt_fred` is active without `entry_FRED_R3` actually executing `DO_COND_IBPB`; and either refuse/warn when `xpti=1`, `ibpb-entry=pv`, `verw=pv`, `rsb=pv`, `bhb`, or `SC_MSR_PV` is requested under FRED, or disable `opt_fred` when unsupported PV mitigations are required. Note `traps_init()` currently runs before `init_speculation_mitigations()` (`setup.c`), so boot-order coordination is required if `opt_fred` is gated on mitigation needs.
