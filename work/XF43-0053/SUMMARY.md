# Summary — Lane XF43-0053 (Chunk X43-0053, tree r43)

## Counts
- Functions reviewed: 2 (`xen/arch/x86/clear_page.S:clear_page_sse2`, `xen/arch/x86/copy_page.S:copy_page_sse2`)
- Clean: 2
- Lead: 0
- Unreachable: 0
- Not-built: 0

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0
- Total leads: 0

## Key observations
- Both files (`xen/arch/x86/clear_page.S:1-22`, `xen/arch/x86/copy_page.S:1-47`) are built in Qubes OS 4.3 `r43` (`Xen 4.19.6-9`) and accurately classified as class `G` in `scope.tsv` (PV64 stub domains reach both directly via `do_mmuext_op` `MMUEXT_CLEAR_PAGE`/`MMUEXT_COPY_PAGE`; HVM/PVH/driver domains reach `clear_page_sse2` via grant table ops, page scrubbing, HAP/IOMMU page-table allocation, and Viridian/ioreq paths, and `copy_page_sse2` via `GNTTABOP_transfer` with `opt_grant_transfer=true`). The trailing phrase in `scope.tsv` ("guest debug output reaches the console code") is the generic G10 group label rather than specific to these files.
- Instruction-by-instruction review (including exact loop/parity simulation for `copy_page_sse2`'s `dec`/`jg`/`jpe` prefetch stop and `dst == src` self-copy) confirmed exact 4096-byte bounds, System V AMD64 ABI compliance, zero FPU/XMM state usage, `sfence` ordering after `movnti`, direct-call-only usage (`CONFIG_XEN_IBT=y`), and complete XSA-469 (`RET` -> `jmp __x86_return_thunk`) mitigation in the compiled `r43` objects.
- In `r44` and newest upstream Xen, these functions moved to `xen/arch/x86/lib/clear-page.S` and `xen/arch/x86/lib/copy-page.S` with identical SSE2 loop bodies; no security defects were fixed in them after 4.19.6.
- Ledger gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0053 LEDGER.tsv` -> `OK X43-0053 rows=2`.

## Models used (from session transcript)
- All steps (`source review`, `caller and reachability analysis`, `bug-class checklist pass`, `upstream and r44 comparison`, `ledger verification`, and `internal lane notes`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns, no refusal fallback triggered).
