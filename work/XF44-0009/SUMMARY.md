# XF44-0009 Summary

- Chunk: `X44-0009` | Tree: `r44` | Class: `G` | Priority: `G01 hypercall handlers`
- Scope: `xen/arch/x86/include/asm/hypercall.h:1-82`; `xen/arch/x86/include/asm/uaccess.h:1-428` (510 lines, 6 functions)
- Model used (from session transcript): `ai-gateway/gemini/gemini-4-neon` (all steps: source review, caller tracing, bug-class pass, r43/upstream comparison, ledger and report generation; no refusal fallback occurred)

## Counts

- Functions: 6
- Clean: 5 (`clobber_regs64`, `clobber_regs32`, `__copy_to_guest_pv`, `__copy_from_guest_pv`, `copy_from_unsafe`)
- Lead: 0
- Unreachable: 0
- Not-built: 1 (`copy_to_unsafe`, `built=no`, zero callers in `r44`)

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

## Key Notes

- `scope.tsv` class `G` is accurate overall, with two refinements noted in `CHECKLIST.md`: `clobber_regs64`/`clobber_regs32` compile to no-ops under Qubes release config (`!CONFIG_DEBUG` defines `NDEBUG`), and HVM/PVH guests bypass `__copy_{to,from}_guest_pv` via `copy_{to,from}_user_hvm` (so those helpers are PV64-only, e.g. PV64 stub domains).
- `r43` vs `r44` diffs in both headers are purely non-functional/MISRA/cleanup changes (`break;` on `case 1`, `asm_inline volatile`, `int32_t`, removed unused `__start___pre_ex_table` declarations); commit `67a8e5721e` (alignment guards on `__copy_{to,from}_guest_pv`) is present in both `r43` and `r44`.
- `ledger_check.py X44-0009 LEDGER.tsv`: passed (`OK X44-0009 rows=6`).
- Proof folders for publish: none (no leads; no public submissions).
