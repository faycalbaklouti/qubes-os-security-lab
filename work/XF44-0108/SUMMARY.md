# Summary — XF44-0108 (Chunk X44-0108)

- **Chunk:** `X44-0108` (`r44`, class `G`, `xen/arch/x86/include/asm/p2m.h:1-1134`, 30 functions)
- **Ledger gate:** `OK X44-0108 rows=30` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0108 LEDGER.tsv`)

## Function Counts

| Verdict | Count | Functions |
|---|---:|---|
| `clean` | 15 | `p2m_is_hostp2m`, `p2m_is_nestedp2m`, `p2m_is_altp2m`, `p2m_get_pagetable`, `_get_gfn_type_access`, `get_gfn_type_access`, `get_gfn_type`, `put_gfn`, `get_page_from_gfn`, `mfn_to_gfn`, `p2m_flags_to_type`, `p2m_recalc_type_range`, `p2m_recalc_type`, `p2m_access_to_iommu_flags`, `p2m_get_iommu_flags` |
| `lead` | 2 | `get_gfn_query_unlocked` (`X44-0108-01`), `p2m_entry_modify` (`X44-0108-02`, `X44-0108-03`) |
| `unreachable` | 3 | `p2m_is_global_logdirty` (dom0-only `assign_device`), `p2m_get_altp2m`, `p2m_set_altp2m` (`altp2m` disabled by default, `nr_altp2m == 0`) |
| `not-built` | 10 | `np2m_schedule`, `_altp2m_get_effective_entry`, `p2m_flush_hardware_cached_dirty`, `p2m_pod_demand_populate`, `p2m_pod_empty_cache`, `p2m_pod_active`, `p2m_pod_offline_or_broken_hit`, `p2m_pod_offline_or_broken_replace`, `relinquish_p2m_mapping`, `p2m_pt_init` (`#else` stubs compiled out under `CONFIG_HVM=y`, `CONFIG_ALTP2M=y`) |
| **Total** | **30** | |

## Leads by Confidence / Priority

1. **`X44-0108-01`** (`xen/arch/x86/include/asm/p2m.h:541`, `get_gfn_query_unlocked`) — `defect: high`, `trigger under Qubes defaults: medium`
   - Walks host P2M with `locked = 0` (no `p2m_read_lock`), racing with `p2m_teardown()`/`hap_free()` immediately calling `free_domheap_page()` on dying domains (incomplete XSA-410 fix; reachable via stubdom `HVMOP_get_mem_type`, gated by `libxl__domain_destroy` normally pausing the stubdom first) and exposing non-atomic `*l3e`/`*l2e` double-reads in `p2m_pt_get_entry()` on AMD NPT (`amd1bm` / AMD hosts).
   - Same code in `r43` and newest upstream `4.23-unstable`. Overlaps with `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-01`), which reported the `hvmop_get_mem_type` caller; this lead covers the root unlocked helper and all live callers.

2. **`X44-0108-02`** (`xen/arch/x86/include/asm/p2m.h:1052`, `p2m_entry_modify`) — `defect: medium`, `trigger under Qubes defaults: high`
   - Early return on `level != 1` skips decrementing `p2m->ioreq.entry_count` when `p2m_add_page()` replaces an L1 table holding `p2m_ioreq_server` entries with a 2 MiB superpage via `XENMEM_populate_physmap`/`XENMEM_exchange` (`extent_order = 9 <= CONFIG_DOMU_MAX_ORDER`). Permanently leaks `p2m->ioreq.entry_count`, breaking `p2m_set_ioreq_server()` and `hap_enable_log_dirty()` with `-EBUSY`.
   - Same code in `r43` and newest upstream `4.23-unstable`. New finding (not in tracker).

3. **`X44-0108-03`** (`xen/arch/x86/include/asm/p2m.h:1101`, `p2m_entry_modify`) — `defect: high`, `trigger under Qubes defaults: low`
   - Commit `ac607edc2e` (Feb 2026, in `r44` / Xen 4.22 and `4.23-unstable`, not in `r43`) added `(ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1)` to `ot == p2m_map_foreign`, which fails deterministically with `ASSERT_UNREACHABLE()` / `-EILSEQ` when called from `relinquish_p2m_mapping()` (`p2m.c:2163`, takes no caller page ref), permanently wedging `domain_kill()` into an unkillable zombie domain. Also lacks `switch (nt)` rollback on `-EILSEQ` in `switch (ot)`.
   - Not triggered under Qubes defaults because default stubdoms are PV64 (`libxl_dm.c:2070`, `!paging_mode_translate`) and dom0 is PV; would become `high` if PVH stubdomains or PVH dom0 are enabled. New finding (not in tracker).

## `scope.tsv` Reachability Check

- Class `G` is accurate.
- Inaccuracy in `scope.tsv` reachability note: it claims `XENMEM_access_op` is reachable from the stubdom on its target, whereas `xen/common/mem_access.c:55` rejects with `-ENODEV` unless `vm_event_monitor` is configured (dom0-only `XEN_DOMCTL_vm_event_op`, off under Qubes defaults). Conversely, `scope.tsv` omits `HVMOP_get_mem_type` (`XSM_TARGET`, no `d->is_dying` or `vm_event` check) and `XEN_DMOP_map_mem_type_to_ioreq_server`/`XEN_DMOP_set_mem_type` (`XSM_DM_PRIV`), both reachable by default PV64 stubdoms.

## Model Record (from session transcript)

- Source review, caller tracing, ledger authoring, bug-class checklist, duplicate/variant/r43 checks, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in transcript, no refusal fallback).
- No submitted patches or user-facing public prose were written (internal defensive audit notes only).
