# Summary: XF44-0127 (`X44-0127`)

- **Chunk:** `X44-0127` | tree `r44` | `xen/arch/x86/mm/shadow/none.c:1-77` (class `G` in `scope.tsv`; effective class `D0` under Qubes defaults)
- **Ledger gate:** `OK X44-0127 rows=9` (`ledger_check.py`)

## Counts

| Metric | Count |
|---|---:|
| Functions | 9 |
| clean | 0 |
| lead | 0 |
| unreachable | 9 |
| not-built | 0 |

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

## `scope.tsv` check

`scope.tsv` assigns class `G` and the generic `mm/` reachability note to `xen/arch/x86/mm/shadow/none.c`. Source verification against `r44` under Qubes defaults (`CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`) shows the file is effectively **D0**: `shadow_domain_init`, `shadow_vcpu_init`, `_toggle_log_dirty`, and `_clean_dirty_bitmap` are reachable only by boot or dom0 (`XSM_PRIV`), and the remaining 5 callbacks (`_update_paging_modes`, `_page_fault`, `_invlpg`, `_gva_to_gfn`, `_update_cr3`) are installed only on PV domains whose `d->arch.paging.mode` remains permanently `0`, so no HVM/PVH qube, PV64 stub domain, or driver domain can reach any function in this chunk.

## Model record (from session transcript)

- Metadata inspection, source review, caller tracing, ledger authoring (`LEDGER.tsv`, `LEDGER.times`), bug-class audit (`CHECKLIST.md`), XSA-397/XSA-438 & `r43`/upstream comparison (`FINDINGS.md`), ledger verification (`ledger_check.py`), and summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript; no refusal fallback triggered).
