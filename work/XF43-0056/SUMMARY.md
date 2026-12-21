# Summary - XF43-0056 (Chunk X43-0056)

- Chunk: `X43-0056` | tree `r43` (Xen 4.19.6 rel 9) | class `G` | `xen/arch/x86/string.c:1-68`
- Scope note check: `scope.tsv` class `G` is accurate; all 3 functions are built into `xen-syms` (`arch/x86/string.o`) and reachable indirectly by HVM, PVH, PV64 stub, and driver domains under Qubes OS defaults.

## Counts

- functions: 3
- clean: 3 (`memcpy`, `memset`, `memmove`)
- lead: 0
- unreachable: 0
- not-built: 0

## Leads by confidence

- high: 0
- medium: 0
- low: 0

## Model record (from session transcript)

- Source reading, caller tracing, function-by-function audit, bug-class pass, r44/upstream comparison, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns; no refusal fallbacks).

## Deliverables

- `/srv/qubes-lab/runs/completion-20261212/XF43-0056/LEDGER.tsv`
- `/srv/qubes-lab/runs/completion-20261212/XF43-0056/LEDGER.times`
- `/srv/qubes-lab/runs/completion-20261212/XF43-0056/CHECKLIST.md`
- `/srv/qubes-lab/runs/completion-20261212/XF43-0056/FINDINGS.md`
- `/srv/qubes-lab/runs/completion-20261212/XF43-0056/SUMMARY.md`
- `/srv/qubes-lab/runs/completion-20261212/XF43-0056/STATUS`
