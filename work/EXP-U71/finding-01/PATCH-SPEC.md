# PATCH-SPEC for EXP-U71-F01 (for Claude writer / verifier lane)

This specification was written by Gemini 4 Neon (no fix code written). A Claude writer/verifier lane implements the test-only fix arm for three-arm verification; Xen reports carry no patch (15 Dec Xen DCO steer).

## Owner of state

`entry_from_pv()` in `xen/arch/x86/traps.c` (`case X86_ET_OTHER:` -> `case 2: /* SYSENTER */`, line 2458 in `RELEASE-4.22.0` / `stable-4.22`, line 2432 in `staging` `bc0508cfb9`) owns the construction of the PV guest's `cpu_user_regs` frame on FRED `SYSENTER`.

## What the fix must do

1. Stop clearing `X86_EFLAGS_IF` in `entry_from_pv()` `case 2: /* SYSENTER */`: change the flags mask so it clears only `X86_EFLAGS_VM` (preserving `X86_EFLAGS_IF`, which is already 1 on Ring-3 entry, matching `entry.S:399` in `sysenter_entry` where IDT explicitly restores `X86_EFLAGS_IF` in `UREGS_eflags` after `pushfq`). Note that `create_bounce_frame()` (`entry.S:591-594`) already constructs the guest-visible `RFLAGS.IF` on the guest stack from `!saved_upcall_mask`, so clearing hardware `regs->eflags & X86_EFLAGS_IF` never had any legitimate guest-ABI effect.
2. Optionally (belt-and-suspenders invariant check to consider with maintainers): assert `regs->eflags & X86_EFLAGS_IF` in `entry_from_pv()` / before `ERETU` in debug builds, or enforce `X86_EFLAGS_IF` on `eretu_exit_to_guest` only if maintainers prefer defence in depth; the minimal 1-line fix is removing `| X86_EFLAGS_IF` on line 2458.

## Must-keep-working list for three-arm verification

- `test-pv64-pv-fred-sysenter-if`: fails on stock (`IF=0` in Phases 1 and 2), passes with fix (`IF=1` in Control, Phase 1, and Phase 2), fails again on revert (`IF=0`).
- `test-pv64-example` (`fred=1` and `fred=0`): `SUCCESS`.
- `test-pv64-selftest` (`fred=1` and `fred=0`): `SUCCESS`.
- `test-pv64-pv-iopl` (`hypercall` and `vmassist`, `fred=1`): `SUCCESS`.
- Guest-visible `RFLAGS.IF` on the bounce frame pushed onto the guest stack in `do_sysenter()` / `#GP` still reflects `!evtchn_upcall_mask`, unchanged.
