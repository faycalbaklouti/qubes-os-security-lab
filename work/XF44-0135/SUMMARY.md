# Summary for Lane XF44-0135 (Chunk X44-0135)

- **Chunk:** `X44-0135` | tree `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | class `G` (`G06 memory ops`) | `xen/common/page_alloc.c:1485-2973` (1,489 lines, 39 functions)

## Function Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 39 |
| `clean` | 8 |
| `lead` | 1 |
| `unreachable` | 21 |
| `not-built` | 9 |

`ledger_check.py` result: `OK X44-0135 rows=39`.

## Leads by Confidence

| Lead ID | Location | Defect Confidence | Trigger Under Qubes Defaults | Summary |
|---|---|---|---|---|
| `X44-0135-01` | `xen/common/page_alloc.c:1558` (`free_heap_pages`) | `high` | `low` | When freeing a `PGC_state_offlining` page with `need_scrub=true` (such as on domain teardown `d->is_dying` or `free_xenheap_pages`), `free_heap_pages` sets `PGC_need_scrub`, calls `poison_one_page` without a `PGC_broken` guard, and increments `node_need_scrub[node]` before `reserve_offlined_page` removes the offlined page from the heap without decrementing `node_need_scrub[node]`, leaving idle CPUs spinning permanently in `scrub_free_pages()`. Triggering under Qubes defaults requires a prior hardware MCE (`mc_memerr_dhandler`) or dom0 `XEN_SYSCTL_page_offline_op` marking the page `PGC_state_offlining`. |

## Check of `scope.tsv` Reachability Note

- `scope.tsv` records `xen/common/page_alloc.c` as class `G` with note: `"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"`.
- Class `G` is accurate for the file and for the 9 guest-reachable functions in this chunk (`mark_page_free`, `free_heap_pages`, `alloc_xenheap_pages`, `free_xenheap_pages` at `2531-2547`, `assign_pages`, `assign_page`, `alloc_domheap_pages`, `free_domheap_pages`, and `get_pg_owner`).
- Two refinements for lines `1485-2973`:
  1. In addition to `XENMEM_*`, MMU hypercalls, p2m, page references, and HAP, guests also reach `alloc_domheap_pages` / `assign_pages` via `GNTTABOP_transfer` (`xen/common/grant_table.c:2389, 2448`) and reach `alloc_xenheap_pages` / `free_xenheap_pages` via any hypercall invoking `xmalloc` / `xfree` (`xen/common/xmalloc_tlsf.c:547, 731`).
  2. Of the 39 functions in this chunk, 21 are strictly boot-only (`__init` / `__initcall`), dom0-only (`XSM_PRIV` `do_sysctl` / `do_platform_op` / debug keyhandlers), or hardware-MCE-only (`mc_memerr_dhandler`), and 9 are not compiled on Qubes x86_64 (`!CONFIG_LLC_COLORING`, `!CONFIG_SEPARATE_XENHEAP`, `!CONFIG_STATIC_MEMORY`).

## Non-Attacker Defects Noted Outside Threat-Model Reachability

- `offline_page` -> `mark_page_offline` -> `reserve_heap_page` -> `reserve_offlined_page` (`xen/common/page_alloc.c:1654-1766`, dom0 `XEN_SYSCTL_page_offline_op` / hardware MCE only): offlining an already-free page that still carries `PGC_need_scrub` leaks `node_need_scrub[node]` in the same way as `X44-0135-01`, and `mark_page_offline` mutates `pg->count_info` before `reserve_offlined_page` calls `check_and_stop_scrub(head)` while `scrub_free_pages` clears `PGC_need_scrub` non-atomically (`pg[i].count_info &= ~PGC_need_scrub` at `1408`).
- `unprepare_staticmem_pages` (`xen/common/page_alloc.c:2966`, `#ifdef CONFIG_STATIC_MEMORY`, not built on x86_64): calls `scrub_one_page(pg, true)` instead of `scrub_one_page(&pg[i], true)` inside the `for ( i = 0; i < nr_mfns; i++ )` loop.

## Model Disclosure (from Session Transcripts)

- Function review and ledger rows 1-5 (`attempt-1/out.jsonl`): `ai-gateway/gemini/gemini-4-neon` (primary) and `ai-gateway/gemini/gemini-4-carbon` (retry fallback).
- Function review and ledger rows 6-39, bug-class checklist (`CHECKLIST.md`), lead verification and duplicate/variant analysis (`FINDINGS.md`), and summary (`SUMMARY.md`) (`out.jsonl`): `ai-gateway/gemini/gemini-4-neon` (primary, rows 6-39) and `ai-gateway/gemini/gemini-4-carbon` (retry fallback after row 39, bug-class pass, lead verification, and deliverables).
