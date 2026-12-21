# Findings: X44-0274

No leads.

## Why the bug-class pass found nothing

Every function in `xen/arch/x86/cpu/mtrr/generic.c` (24 functions) and `xen/arch/x86/cpu/mtrr/main.c` (18 functions) was audited in source order and cross-checked against all 12 bug classes:

1. **Minimal guest-reachable surface:** Out of 42 functions in this chunk, only one function—`is_var_mtrr_overlapped()` (`xen/arch/x86/cpu/mtrr/generic.c:55-85`)—is reachable by an untrusted HVM/PVH qube, stub domain, or driver domain under Qubes OS defaults. It is invoked from `mtrr_var_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:470`) on guest WRMSR to `MSR_IA32_MTRR_PHYSBASE/PHYSMASK`.
2. **`is_var_mtrr_overlapped()` is clean:** Its loop bound `num_var_ranges = MASK_EXTR(m->mtrr_cap, MTRRcap_VCNT)` is fixed at `MTRR_VCNT` (8) for non-hardware domains (`hvm/mtrr.c:108-127`), cannot be modified by guests, and matches the `m->var_ranges` allocation. Invalid entries are skipped (`generic.c:65,73`), inputs are validated by `mtrr_var_range_msr_set()` (`hvm/mtrr.c:443-466`) to clear reserved bits and reject invalid memory types, no guest pointers or guest-controlled indices are dereferenced, and the bitwise overlap test `(base1 & mask1 & mask2) == (base2 & mask2 & mask1)` is exact for arbitrary masks with zero overflow, locking, or preemption risk (at most 28 iterations).
3. **All remaining 41 functions are unreachable under the Qubes threat model:** They consist of `__init` boot-only helpers (12 functions), host SMP/AP-bringup and ACPI S3 resume routines (14 functions), and dom0-only host MTRR manipulation routines (15 functions) invoked strictly behind `xsm_platform_op(XSM_PRIV, op->cmd)` in `xen/arch/x86/platform_hypercall.c:254`, which rejects every non-control domain (`!is_control_domain(src)`) under Qubes defaults (`CONFIG_XSM` unset).

## Verification of `scope.tsv` and r43 comparison

- `scope.tsv` is accurate: `generic.c` is class `G` solely because of `is_var_mtrr_overlapped()`, and `main.c` is class `D0`.
- Comparing `r43` and `r44` shows only minor host-only differences (`print_mtrr_state` AMD vendor field cleanup in `generic.c`; `hold_mtrr_updates_on_aps` bool conversion and `if (mtrr_if)` guards in `mtrr_aps_sync_end`/`mtrr_bp_restore` in `main.c`). `is_var_mtrr_overlapped()` is identical in both trees.
