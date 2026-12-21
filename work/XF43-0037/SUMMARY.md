# Summary — XF43-0037 (Chunk X43-0037)

- Chunk: `X43-0037` (`r43`, class `G`, 1,073 lines)
- Files: `xen/arch/x86/include/asm/mm.h:1-656`, `xen/arch/x86/include/asm/page.h:1-417`
- Qubes `release4.3` patches in scope: `0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` (`mm.h:525-550`), `1018-x86-Use-Linux-s-PAT.patch` (`page.h:336,338,340`)

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 15 | All functions in `chunks/X43-0037.tsv` |
| `clean` | 9 | `__virt_to_page`, `__page_to_virt`, `get_page_from_mfn`, `put_page_and_type`, `put_page_and_type_preemptible`, `get_page_and_type`, `pte_flags_to_cacheattr`, `cacheattr_to_pte_flags`, `invalidate_icache` |
| `lead` | 0 | None |
| `unreachable` | 5 | `arch_mfns_in_directmap`, `l2e_from_paddr`, `l3e_from_paddr`, `l4e_from_paddr`, `perms_strictly_increased` |
| `not-built` | 1 | `l1e_from_paddr` |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0
- Total leads: 0 (see `FINDINGS.md` and `CHECKLIST.md`)

## `scope.tsv` Verification

- Class `G` is accurate for both headers under Qubes OS defaults (`mm.h` and `page.h` each contain guest-reachable helpers invoked from PV64 stub domains and HVM/PVH qubes).
- Refinement: none of the 15 inline functions in `mm.h` or `page.h` are reached via `XENMEM_access_op`; 6 of the 15 functions are either unused (`l1e_from_paddr`), boot/dom0-only (`arch_mfns_in_directmap`, `l{2,3,4}e_from_paddr`), or gated on `nestedhvm_enabled(d)` (`perms_strictly_increased`, with `CONFIG_SHADOW_PAGING` off).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0037 LEDGER.tsv`: `OK X43-0037 rows=15`
- Sequential per-function timestamps recorded in `LEDGER.times` (15 entries).
- All 12 bug classes (a-l), all macros/struct layouts, Qubes patches `0301` and `1018`, all 17 historical XSAs touching these headers, and `r43` vs `r44` diffs were audited.

## Model Record

- Source review, caller tracing, bug-class audit, XSA/Qubes-patch verification, and deliverable generation: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, confirmed from session transcript; no fallback models used).
