# Summary - Chunk X44-0177 (Lane XF44-0177)

## Chunk
- **Chunk ID:** `X44-0177`
- **Tree:** `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; none of the 5 files are modified by Qubes patches)
- **Class:** `G` (`G10 other guest-reachable core code`)
- **Files:**
  - `xen/arch/x86/include/asm/asm_defns.h:1-410` (2 functions)
  - `xen/arch/x86/include/asm/atomic.h:1-239` (28 functions)
  - `xen/arch/x86/include/asm/bitops.h:1-514` (22 functions)
  - `xen/arch/x86/include/asm/compat.h:1-25` (1 function)
  - `xen/arch/x86/include/asm/cpu-user-regs.h:1-132` (2 functions)

## Counts
- **Total functions:** 55
- **clean:** 44
- **lead:** 0
- **unreachable:** 1 (`switch_compat` in `compat.h:22`, compiled as an `-EOPNOTSUPP` stub because `CONFIG_PV32` is unset and called only from dom0-only `XEN_DOMCTL_set_address_size` and boot-time `dom0_construct`)
- **not-built:** 10 (`atomic_sub_and_test`, `atomic_inc_return`, `atomic_inc_and_test`, `atomic_add_negative`, `atomic_add_unless`, `variable_change_bit`, `constant_change_bit`, `change_bit`, `arch__test_and_change_bit`, `test_and_change_bit`; all `built=no` in `chunks/X44-0177.tsv`)

## Leads by Confidence
- None (0 leads).

## Notes
- `ledger_check.py X44-0177 LEDGER.tsv`: `OK X44-0177 rows=55` (exit 0).
- `scope.tsv` discrepancy: `xen/arch/x86/include/asm/compat.h` is tagged class `G` in `scope.tsv` because `switch_compat` is called from `xen/arch/x86/domctl.c` (class `G`), but `switch_compat` sits behind `xsm_domctl` (dom0-only `XEN_DOMCTL_set_address_size`) or boot-only `dom0_construct` and unconditionally returns `-EOPNOTSUPP` under Qubes `r44` (`CONFIG_PV32` unset).
- Minor non-security observations documented in `CHECKLIST.md` and `FINDINGS.md`: `build_add_sized` uses `"=m"` instead of `"+m"` (safe at all current call sites due to preceding barriers / long-lived fields), `atomic_add_unless` (uncalled) has a doc comment mismatch on return value, and `arch__test_and_{set,clear,change}_bit` cast away `volatile` in `*(int *)addr` (MISRA Rule 11.8 cleanup fixed later upstream in `d5d126a225`, no functional bug).
- No proof folders to publish (`proof-for-publish/` not created).

## Model Record
- **Source review, caller tracing, bug-class audit, ledger and report generation:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant turns in session transcript `2026-12-21T03-21-38-956Z_01a2969e-7d8b-7ae8-bd60-c47958b0f96e.jsonl`, no refusal fallbacks).
