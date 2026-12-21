# Summary: XF44-0274 (Chunk X44-0274)

- Chunk: `X44-0274` (`r44`, class `G`, `xen/arch/x86/cpu/mtrr/generic.c:1-593`; `xen/arch/x86/cpu/mtrr/main.c:1-626`)
- Ledger gate: `OK X44-0274 rows=42` (`ledger_check.py`)

## Counts

| Metric | Count |
|---|---:|
| Functions | 42 |
| Clean | 1 |
| Lead | 0 |
| Unreachable | 41 |
| Not-built | 0 |

## Leads by confidence

None (0 leads).

## Key audit conclusions

- Only one function in the chunk (`is_var_mtrr_overlapped()` in `xen/arch/x86/cpu/mtrr/generic.c:55-85`) is reachable by untrusted HVM/PVH domains under Qubes OS defaults, via `hvm_msr_write_intercept()` -> `mtrr_var_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:470`). It is bounded to `MTRR_VCNT` (8) slots, operates on validated `uint64_t` base/mask pairs within the allocated `var_ranges` array, and has no memory safety, overflow, speculative indexing, locking, or preemption defects.
- All other 41 functions are unreachable by untrusted HVM/PVH qubes, PV64 stub domains, or PCI driver domains (`sys-net`/`sys-usb`) under Qubes defaults (`CONFIG_XSM` unset): they are either `__init` boot-only functions, host CPU bringup/AP-sync/ACPI S3 resume handlers, or host MTRR operations behind `xsm_platform_op(XSM_PRIV, op->cmd)` in `xen/arch/x86/platform_hypercall.c:254`.
- `scope.tsv` reachability notes (`generic.c` class `G` via `is_var_mtrr_overlapped()`, `main.c` class `D0`) match the source code accurately.
- No code, patches, PRs, issues, or user-facing documents were written or queued (source review only).

## Model record (from session transcript)

- Source audit, caller tracing, bug-class verification, ledger, checklist, findings, summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), no refusal fallbacks.
