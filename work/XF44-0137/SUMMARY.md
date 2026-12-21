# Summary — Lane XF44-0137 (Chunk X44-0137, `r44`)

## Chunk Scope
- **Chunk:** `X44-0137` (`r44`, class `G`, priority `G06 memory ops`, 822 lines, 50 functions)
- **Files:**
  - `xen/include/xen/domain_page.h:1-80` (4 functions)
  - `xen/include/xen/mm-frame.h:1-76` (14 functions)
  - `xen/include/xen/mm.h:1-666` (32 functions)

## Function Verdict Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 50 |
| `clean` | 28 |
| `lead` | 1 |
| `unreachable` | 2 |
| `not-built` | 19 |

Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0137 LEDGER.tsv` -> `OK X44-0137 rows=50`.

## Leads by Confidence (`FINDINGS.md`)

The `lead` function `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`) produced two distinct defects (one per root cause):

| Lead ID | Location | Defect Rating | Trigger under Qubes Defaults | Summary |
|---|---|---|---|---|
| `X44-0137-02` | `xen/include/xen/mm.h:606` | `high` | `high` | During domain creation (`!d->creation_finished`), `populate_physmap()` sets `MEMF_no_tlbflush` (`mm.h:226`), causing `alloc_heap_pages()` (`page_alloc.c:1102-1106`) to skip `accumulate_tlbflush()` and zero `pg->u.inuse.type_info = 0` (`init_free_page_fields()`), overwriting the overlapping union member `pg->u.free.need_tlbflush` (`arch/x86/include/asm/mm.h:188`). `populate_physmap()`'s subsequent `accumulate_tlbflush()` (`memory.c:402` -> `mm.h:606`) always reads `need_tlbflush == false` and skips `filtered_flush_tlb_mask()` (`memory.c:420-421`). Fixed upstream as a side effect of `ed7e656e6c18` (XSA-511), which is absent from both Qubes `r44` and `r43` because earlier triage assumed XSA-511 only affected `xsm=silo scrub-domheap`. |
| `X44-0137-01` | `xen/include/xen/mm.h:607` | `high` | `low` | `accumulate_tlbflush()` checks `page->tlbflush_timestamp <= tlbflush_current_time()` without checking `tlbflush_current_time() == 0`, violating `flushtlb.h:29-30,61-68` (`NEED_FLUSH`). When `tlbflush_clock` wraps `0xffffffffU -> 0` before `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` runs `new_tlbflush_clock_period()`, all pre-wrap freed pages (`tlbflush_timestamp >= 1`) fail `<= 0` and skip `filtered_flush_tlb_mask()` on reallocation (and when `tlb_clk_enabled == false`, freed PV page-table pages retain union field `nr_validated_ptes = 512` from `devalidate_page()`, failing `512 <= 0` permanently). Present in `r44`, `r43`, and newest upstream Xen (`119f9b8f47`, `4.23-unstable`). |

## `scope.tsv` Reachability Verification
- Confirmed class `G` holds for all three headers.
- Noted three refinements to `scope.tsv`'s text in `FINDINGS.md`: (1) inline helpers in these headers are reached beyond `XENMEM_*`/MMU hypercalls (`EVTCHNOP`, `VCPUOP`, `DMOP`, grant-table, IOMMU, and HVM emulation paths); (2) PoD helpers (`gfn_max` via `p2m_pod_demand_populate`) can be reached by a stubdomain on its target HVM via `XENMEMF_populate_on_demand` even when PoD was not configured at boot; (3) `mfn_min` (`mm-frame.h:27-30`) and `share_xen_page_with_privileged_guests` (`mm.h:636-640`) are boot/dom0-only (`XENPF_mem_hotadd` / `XSM_PRIV`).

## Model Record (from Session Transcripts)
- **Finding & function-by-function ledger (`LEDGER.tsv` rows 1-46, `attempt-1`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`) with provider-error retry fallback to `ai-gateway/gemini/gemini-4-carbon` (`high`).
- **Finding, remaining ledger (`LEDGER.tsv` rows 47-50), full 822-line chunk verification, XSA-history & variant search (`attempt-2`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`) with automatic retry fallback to `ai-gateway/gemini/gemini-4-carbon` (`high`).
- **Checklist, findings & summary (`CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`):** `ai-gateway/gemini/gemini-4-carbon` (`high`).
- No patches, submitted prose, proof-for-publish folders, or JUDGE-QUEUE items were written (source-review finder lane only).
