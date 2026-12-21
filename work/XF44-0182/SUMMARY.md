# Audit Summary: XF44-0182 (Chunk X44-0182)

Chunk: `X44-0182` | tree `r44` | class `G` | `xen/arch/x86/include/asm/x86_64/system.h:1-62` (62 lines)

## Counts
- Functions reviewed: 2
- clean: 2 (`__cmpxchg16b`, `cmpxchg16b_local_`)
- lead: 0
- unreachable: 0
- not-built: 0

## Leads by confidence
- high: 0
- medium: 0
- low: 0

No leads were found.

## Key observations
- `ledger_check.py X44-0182 LEDGER.tsv`: `OK X44-0182 rows=2`.
- `scope.tsv` reachability check: class `G` is accurate because both `__cmpxchg16b` and `cmpxchg16b_local_` are directly reachable by HVM/PVH guests via `hvmemul_cmpxchg()` (`xen/arch/x86/hvm/emulate.c:1788,1790`), and `__cmpxchg16b` is also reachable via IOMMU IRTE updates (`amd/iommu_intr.c:227`, `vtd/intremap.c:197`). Two of the six DWARF inline uses counted under `(G 6)` (`amd/iommu_map.c:amd_iommu_set_root_page_table` and `vtd/iommu.c:domain_context_mapping_one`) are dom0 device-assignment paths (`D0`) that inherit `G` from their containing source files.
- `r43` vs `r44`: byte-identical (zero diff). Upstream `HEAD` in `/srv/qubes-lab/repos/xen` differs only by commit `d9e225afe6` (adding `const` to the pointer casts in `cmpxchg16b()` for MISRA rule 11.8).
- Non-lead code note: `__cmpxchg16b()` omits a `"memory"` clobber unlike `__cmpxchg()` (`xen/arch/x86/include/asm/system.h:89-107`), but all five call sites in `r44` are bracketed by spinlocks or external calls with data dependencies on `old`/`new`/`cur`, so no ordering defect is triggerable.

## Model record
- Source review, caller/input tracing, bug-class checklist, ledger, and report authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks occurred).
- No fix code or submitted prose was written (source review only).
