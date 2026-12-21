# Summary — Lane XF44-0201 (Chunk X44-0201)

- **Chunk:** `X44-0201` | tree `r44` | class `G` | `xen/common/xmalloc_tlsf.c:1-741` (741 lines, 24 built functions)
- **Ledger gate:** `OK X44-0201 rows=24` (`ledger_check.py`, 24 incremental entries in `LEDGER.times` from `2026-12-21T03:51:54Z` to `2026-12-21T04:01:40Z`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 24 |
| `clean` | 17 |
| `lead` | 0 |
| `unreachable` | 7 |
| `not-built` | 0 |

Unreachable functions (all compiled into `xen-syms`, zero guest or dom0 runtime reachability under Qubes x86_64 defaults):
- Early BSP boot-only: `xmem_pool_create`, `tlsf_init`
- Zero callers in `r44` x86_64: `xmem_pool_get_used_size`, `xmem_pool_get_total_size`, `xmem_pool_destroy`, `xmem_pool_maxalloc`, `_xrealloc` (`arm/iommu_fwspec.c` is ARM-only; `common/llc-coloring.c` requires unset `CONFIG_LLC_COLORING`; `common/vmap.c:_xvrealloc` has zero callers)

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

Total leads: **0**.

## Scope Note and Notable Non-Lead Observations

- `scope.tsv` correctly places `xen/common/xmalloc_tlsf.c` in class `G` (guest hypercalls and VM-exit paths reach `_xmalloc`, `_xzalloc`, `xfree`, and the TLSF/whole-page internals), with 7 of the 24 functions unreachable at runtime under Qubes x86_64 defaults.
- **Latent defects in unreachable `_xrealloc()` (`xen/common/xmalloc_tlsf.c:647-710`, identical in `r43`):** `curr_size = b->size & BLOCK_SIZE_MASK` omits subtracting the alignment padding `ptr - p`, causing `memcpy` at line 705 to read up to `ptr - p` bytes past the end of the TLSF block (or past the 4 KiB xenheap page if `b` is the last block and `ptr - p > 16`) when growing a padded block; and lines 691-699 shift `p` via `add_padding(p, align)` without `memmove` if `align` changes in place. Not filed as a lead because `_xrealloc` has zero reachable x86_64 callers under Qubes defaults (and upstream Xen staging commit `4be2a06` already fixed `_xrealloc` alignment handling).

## Model Record (from session transcript)

- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns; no refusal fallbacks occurred).
- **Steps performed by `ai-gateway/gemini/gemini-4-neon`:** source reading, caller/config tracing, incremental `LEDGER.tsv`/`LEDGER.times` classification, exhaustive Python verification of TLSF bucket and whole-page buddy arithmetic, 12-class `CHECKLIST.md` review, `r43`/upstream/tracker duplicate and `xenidx.py` variant checks, `FINDINGS.md`, and `SUMMARY.md`. No submitted code or user-facing prose was produced.
