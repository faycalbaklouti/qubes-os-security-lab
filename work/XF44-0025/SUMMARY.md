# Summary — XF44-0025 (`X44-0025`, `xen/include/hypercall-defs.c:1-299`)

## Counts
- Functions in chunk: `0` (special zero-function table chunk; `LEDGER.tsv` has header only and passed `ledger_check.py`: `OK X44-0025 rows=0`)
  - clean: `0`
  - lead: `0`
  - unreachable: `0`
  - not-built: `0`
- Hypercall table rows reviewed (`TABLE.tsv`): `44` total (`40` active in `pv64`, `21` active in `hvm64`, `21` active in `hvm32`, `4` inactive under Qubes `r44` config: `grant_table_op` `#elif CONFIG_PV_SHIM`, `kexec_op`, `tmem_op`, `argo_op`)
  - clean: `44`
  - lead: `0`

## Leads by Confidence
- High: `0`
- Medium: `0`
- Low: `0`

## Scope Note Check
`scope.tsv` class `G` is accurate. Minor clarification: HVM and PVH guests reach both `call_handlers_hvm64` and `call_handlers_hvm32` (not only 64-bit), and `gen_hypercall.awk` also emits handler C prototypes and `hypercall_args_*` arrays alongside the dispatch macros.

## Model Disclosure
- Source review, prototype/handler verification, bug-class checklist, r43/upstream comparison, and lane deliverables (`TABLE.tsv`, `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No fix code or public prose was written.
