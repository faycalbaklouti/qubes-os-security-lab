# Summary: XF44-0139 (Chunk X44-0139)

Chunk: `X44-0139` | Tree: `r44` | Class: `G` (`G07 ioreq and dm_op`) | Scope: `xen/common/dm.c:1-58`

## Counts

| Metric | Count |
|---|---:|
| Functions | 1 |
| Clean | 1 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

## Review Notes

- Audited `do_dm_op()` (`xen/common/dm.c:22-48`, `built=yes`) and all 58 lines of `xen/common/dm.c`, plus caller dispatch (`xen/include/hypercall-defs.c:289`, `xen/arch/x86/{pv,hvm}/hypercall.c`), guest copy helpers, `dm_op()` / `compat_dm_op()` (`xen/arch/x86/hvm/dm.c`), `XSM_DM_PRIV`, and `XSA-506` (`aef948a300da`).
- Reachability refinement: `scope.tsv` lists PV64 stub domains (`XSM_DM_PRIV`); `do_dm_op()` lines 22-41 are also reachable by any 64-bit HVM/PVH/driver qube before `dm_op()` enforces `xsm_dm_op()`, with no defect on that path.
- `r43` and `r44` copies of `xen/common/dm.c` are identical.
- Ledger gate: `ledger_check.py X44-0139 LEDGER.tsv` passed (`OK X44-0139 rows=1`).
- No lab VMs were started; no proof folders or judge queue items were created.

## Model Record

- Source review, ledger, checklist, findings, summary: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`, verified from session transcript; no refusal fallbacks occurred).
