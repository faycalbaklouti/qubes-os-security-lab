# Summary — XF44-0090 (`X44-0090`, `xen/arch/x86/traps.c:1-1478`)

## Scope and Counts
- Chunk: `X44-0090` | tree `r44` (Xen 4.22.0 + 64 Qubes patches; none touch `xen/arch/x86/traps.c`) | class `G` (`G03 PV emulation`) | lines `1-1478`
- `ledger_check.py`: `OK X44-0090 rows=36` (`LEDGER.times`: 36 per-function entries written incrementally in source order)

| Category | Count |
|---|---:|
| Total functions | 36 |
| `clean` | 33 |
| `lead` | 1 |
| `unreachable` | 1 (`compat_show_guest_stack`, `CONFIG_PV32` disabled) |
| `not-built` | 1 (`_show_trace` lines 744–784, `CONFIG_FRAME_POINTER` disabled) |

## Scope Note Verification
`scope.tsv` describes `xen/arch/x86/traps.c` as PV exception/privileged-op/descriptor/callback handling (reached by PV64 stub domains of HVM qubes). For lines 1–1478, that is accurate for the PV trap handlers (`do_trap`, `do_invalid_op`, `do_int3`, `do_general_protection`, `show_guest_stack`, `show_page_walk`), and HVM/PVH qubes also reach `get_hvm_registers()`, `show_registers()`, `_show_registers()`, `vcpu_show_registers()`, `show_execution_state()`, `vcpu_show_execution_state()`, `show_hvm_stack()`, `extable_fixup()`, and `fixup_exception_return()`.

## Leads by Confidence
- **Defect: high / Trigger under Qubes defaults: low**
  - `LEAD X44-0090-01` (`xen/arch/x86/traps.c:1222`, `fixup_exception_return()`): Under FRED + CET-SS (`CONFIG_XEN_SHSTK=y`), hardware pushes the 64-bit augmented CS (`regs->csx`, containing `sl` in bits 17:16 and `wfe` in bit 18) onto the shadow stack, but `fixup_exception_return()` compares `ptr[1] == regs->cs` (16-bit), failing to match and calling `BUG()` at `traps.c:1283` whenever an extable/WARN/ERETU fixup executes with `sl != 0` (e.g., SL2 `#MC` or SL3 `#DF`) or `wfe != 0`. Still present in upstream Xen 4.23-unstable `HEAD` (`BUG_ON(ptr[1] != regs->rip || ptr[2] != regs->cs)` at `traps.c:1211`); not applicable to `r43` (Xen 4.19.6 has no FRED). Direct untrusted-guest reachability with `sl != 0` or `wfe != 0` was not established, so this is a real hypervisor FRED+SHSTK defect with low triggerability under Qubes defaults.

## Model Record
- Source audit, bug-class pass, duplicate/variant checks, and internal lane deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript; no refusal fallbacks occurred; no public prose or fix patches written).
