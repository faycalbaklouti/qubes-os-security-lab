# Summary: XF44-0120 (`xen/arch/x86/mm/p2m-ept.c:1-1488`)

Chunk: `X44-0120` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | Class: `G` (`G06 memory ops`) | Lines: `1-1488` | Functions: `31`

## Function Counts (`LEDGER.tsv`)
- Total functions: `31` (`ledger_check.py`: `OK X44-0120 rows=31`)
- `clean`: `26`
- `lead`: `5`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence (defect / trigger under Qubes defaults)

1. **`X44-0120-01` (`xen/arch/x86/mm/p2m-ept.c:1008`, `ept_get_entry`) — `defect: high`, `trigger under Qubes defaults: high` (new)**
   - Lockless EPT walk via `get_gfn_query_unlocked()` (`HVMOP_get_mem_type`, HVM MMIO/instruction emulation, MTRR, `ept_handle_violation`) races with `p2m_teardown` (`free_domheap_page` on dying domains while `hvmop_get_mem_type` still looks up `d` via `rcu_lock_domain_by_any_id` without checking `d->is_dying`) and with live `ept_set_entry` -> `ept_free_entry`, plus performs eight non-atomic live reads of `*ept_entry`. Unfixed in newest upstream (`119f9b8f47`); same in `r43`; variant `p2m_pt_get_entry` (`p2m-pt.c:768-934`) has the same defect (and lacks intermediate-level atomic reads) on AMD NPT.

2. **`X44-0120-02` (`xen/arch/x86/mm/p2m-ept.c:1119`, `ept_walk_table`) — `defect: medium`, `trigger under Qubes defaults: medium` (new)**
   - Reachable from any default 2-vCPU HVM or PVH qube on Intel EPT via an instruction-fetch EPT violation on a mapped grant page (`p2m_grant_map_rw`/`p2m_grant_map_ro` have `x=0`, causing `hvm_hap_nested_page_fault` to return `0` -> `ept_walk_table` before `domain_crash`). Walks live EPT tables without `p2m_lock` and re-reads `ept_entry` four times non-atomically (`epte`, present, superpage, `mfn` passed directly to `map_domain_page`). Unfixed in newest upstream (`119f9b8f47`); same in `r43`.

3. **`X44-0120-03` (`xen/arch/x86/mm/p2m-ept.c:956`, `ept_set_entry`) — `defect: medium`, `trigger under Qubes defaults: low` (already noted in `H3-xen-boundary/logs/notes-08.md` for self-closed `QubesOS/qubes-issues#11327` item 08)**
   - Overwriting an L2/L3 non-leaf entry at `target > 0` (`XENMEM_populate_physmap` with `extent_order = 9`) skips level-1 `p2m_entry_modify` and frees the L1 table in `ept_free_entry`, permanently leaking `p2m->ioreq.entry_count` (single-domain DoS on log-dirty and ioreq-server re-attachment; `p2m_map_foreign` is guarded by `p2m_is_special` in `p2m_add_page`). Unfixed in newest upstream (`119f9b8f47`); same in `r43`; variant in `p2m-pt.c:p2m_pt_set_entry`.

4. **`X44-0120-04` (`xen/arch/x86/mm/p2m-ept.c:336`, `ept_next_level`) — `defect: high`, `trigger under Qubes defaults: low` (new; unreachable under Qubes defaults)**
   - Checks `!is_epte_present(&e)` before `is_epte_superpage(&e)`, causing non-PoD superpages with `r=w=x=0` (`p2m_access_n`, `p2m_access_n2rwx`, or `p2m_access_x` with `!exec_sp`) to be misreported as `p2m_mmio_dm` on read walks and overwritten with an empty middle table (losing 511 subpages) on 4K write walks. Requires dom0-enabled `vm_event_monitor` or `altp2m` (both off under Qubes defaults). Unfixed in newest upstream (`119f9b8f47`); same in `r43`.

5. **`X44-0120-05` (`xen/arch/x86/mm/p2m-ept.c:159`, `ept_p2m_type_to_flags`) — `defect: high`, `trigger under Qubes defaults: low` (duplicate of `EXP-U56` / tracker `proofs/xenproject__xen__4.22-guest-reachable-source-review/README.md:57`)**
   - `case p2m_access_r_pw` sets `entry->pw = !!cpu_has_vmx_ept_paging_write` without checking `entry->w`, enabling hardware paging-write access on read-only p2m types (`p2m_grant_map_ro`, `p2m_ram_ro`, RO `p2m_mmio_direct`). Requires dom0-enabled `vm_event_monitor` or `altp2m` (both off under Qubes defaults) and Intel EPT paging-write hardware. Unfixed in newest upstream (`119f9b8f47`); not present in `r43` (introduced in Xen 4.20 via `ff10aa9d8f`).

## Scope Note Corrections (`scope.tsv`)
- `XENMEM_access_op` is NOT reachable from a stub domain under Qubes defaults (`xen/common/mem_access.c:55` requires `vm_event_check_ring(d->vm_event_monitor)`, which is dom0-only).
- Additional guest/stubdom/driver-domain entry points omitted in `scope.tsv`: `HVMOP_get_mem_type`, `XEN_DMOP_{set_mem_type,map_mem_type_to_ioreq_server,track_dirty_vram,pin_memory_cacheattr}`, EPT violation / EPT misconfiguration / PML-full VM-exits, HVM MMIO/instruction emulation, and driver-domain MTRR `WRMSR`.

## Models Used (from lane transcripts)
- Attempt 1 (`attempt-1/out.jsonl` — sequential function-by-function review into `LEDGER.tsv` + `LEDGER.times`, and initial 12 bug-class pass into `CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (91 assistant turns) and `ai-gateway/gemini/gemini-4-carbon` (10 assistant turns, fallback during provider errors).
- Attempt 2 (`out.jsonl` / current session — full source verification of `p2m-ept.c:1-1488`, cross-file caller/teardown/Qubes-defaults verification, precision corrections to `LEDGER.tsv` and `CHECKLIST.md`, upstream `git log -L` and tracker duplicate searches, `r43` comparison, `xenidx.py` variant analysis, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with final completion handoff on `ai-gateway/gemini/gemini-4-carbon` after a provider fallback.
- No fix code, PR/issue/mail text, or public tracker docs were written; internal lane analysis deliverables only.
