# Summary — XF43-0023 (Chunk X43-0023)

## Chunk
- Chunk ID: `X43-0023`
- Tree: `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9)
- Class: `G` (`G02 HVM emulation`)
- Files reviewed:
  - `xen/arch/x86/include/asm/hvm/svm/svm.h:1-60` (1 function)
  - `xen/arch/x86/include/asm/hvm/svm/vmcb.h:1-684` (53 built macro-expanded functions)

## Counts
- Total functions: 54
- `clean`: 54
- `lead`: 0
- `unreachable`: 0
- `not-built`: 0

## Leads by confidence
- High: 0
- Medium: 0
- Low: 0

No leads were found. Both headers define AMD SVM feature-flag bit tests (`cpu_has_svm_feature`) and trivial macro-generated `vmcb_get_*` / `vmcb_set_*` field accessors with matching AMD APM VMCB clean-bit invalidation. All struct/union offsets and bitfield layouts match AMD APM Vol. 2 Appendix B and Xen's `BUILD_BUG_ON` layout assertions in `vmcb.c:267-288`.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X43-0023 /srv/lanes/XF43-0023/LEDGER.tsv` -> `OK X43-0023 rows=54` (exit 0)
- `LEDGER.times`: 54 incremental timestamped entries matching `LEDGER.tsv` function order (`2026-12-21T05:13:04Z` through `2026-12-21T05:21:14Z`)
- Standalone GCC layout/bitmask verification of `intinfo_t`, `intstat_t`, `vintr_t`, `vmcbcleanbits_t`, and `ei.*` unions passed.
- Cross-checked against `r44` (`xen/arch/x86/include/asm/hvm/svm.h`, `xen/arch/x86/hvm/svm/vmcb.h`) and upstream `QubesOS/xen` git history on `aws`: no post-4.19 bug or security fixes exist for any function in this chunk.
- `scope.tsv` reachability check: accurate for AMD hosts under Qubes defaults (HVM/PVH guests reach SVM VM exit/entry paths; nested virtualization and vPMU are off by default; on Intel hosts SVM code is inactive).

## Model record
- Source review, caller/input tracing, bug-class checklist, layout check, r44/upstream comparison, and internal lane reports (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (no refusal fallbacks occurred).
- No fix code, upstream prose, or public user-facing docs were written.
