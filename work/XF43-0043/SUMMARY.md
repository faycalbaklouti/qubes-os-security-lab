# Summary — XF43-0043 (`xen/arch/x86/mm/p2m-pt.c:1-1187`, tree `r43`)

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total | 16 | All functions of `xen/arch/x86/mm/p2m-pt.c` in `chunks/X43-0043.tsv` |
| `clean` | 10 | `p2m_type_to_flags`, `write_p2m_entry`, `p2m_next_level`, `p2m_pt_set_recalc_range`, `do_recalc`, `p2m_pt_handle_deferred_changes`, `p2m_flags_to_access`, `check_entry`, `p2m_pt_change_entry_type_global`, `p2m_pt_change_entry_type_range` |
| `lead` | 4 | `p2m_pt_get_entry` (`X43-0043-01`), `p2m_free_entry` & `p2m_pt_set_entry` (`X43-0043-02`), `p2m_find_entry` (`X43-0043-03`) |
| `unreachable` | 1 | `p2m_pt_init` (dom0-only domain creation) |
| `not-built` | 1 | `p2m_pt_audit_p2m` (`#if P2M_AUDIT`, `CONFIG_DEBUG` unset in Qubes `r43/xen/.config`) |

Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0043 LEDGER.tsv` -> `OK X43-0043 rows=16`.

## Leads by Confidence

1. **`X43-0043-01`** (`xen/arch/x86/mm/p2m-pt.c:812`, `p2m_pt_get_entry`) — `defect: high`, `trigger under Qubes defaults: high` (**duplicate of `X44-0108-01`**):
   Unlocked walks via `get_gfn_query_unlocked()` (`HVMOP_get_mem_type`, `hvmemul_*`, `get_pat_flags`, `svm.c:1629/1654`) enter `p2m_pt_get_entry()` with no P2M lock or RCU grace period, performing non-atomic multi-reads of `*l4e`/`*l3e`/`*l2e`/`*l1e` that race with 2 MiB superpage replacement in `p2m_pt_set_entry()` (mapping guest RAM as an L1 table and returning forged MFNs / 7-bit `p2m_type_t` values) and racing with `p2m_teardown()` (`hap_free()` -> `free_domheap_page()`) for a page-table UAF.
2. **`X43-0043-02`** (`xen/arch/x86/mm/p2m-pt.c:188`, `p2m_free_entry` + `p2m_pt_set_entry:652,726,760-761`) — `defect: high`, `trigger under Qubes defaults: medium` (**duplicate of tracker `11327-08` / `X44-0108-02` / `X44-0123-03`**):
   Replacing an intermediate L2/L3 table with a 2 MiB/1 GiB superpage (reachable via `XENMEM_populate_physmap(extent_order = 9)` under `CONFIG_DOMU_MAX_ORDER = 9`) skips level-1 `p2m_entry_modify()` and frees the L1 table via `p2m_free_entry()`, permanently leaking `p2m->ioreq.entry_count`, causing `-EBUSY` on future `p2m_set_ioreq_server()` / `hap_enable_log_dirty()`, and forcing `XEN_DMOP_map_mem_type_to_ioreq_server(flags = 0)` to scan all `max_mapped_pfn` GFNs.
3. **`X43-0043-03`** (`xen/arch/x86/mm/p2m-pt.c:172`, `p2m_find_entry` + `p2m_pt_set_entry:597`) — `defect: medium`, `trigger under Qubes defaults: low` (architectural XSA-538 fixed in `r43` by `0512-xsa538.patch`, absent in `r44`):
   `0512-xsa538.patch` blocks architectural `gfn >= 2^36` in `p2m_pt_set_entry()`, but `p2m_find_entry()` retains the `u32 index` truncation and neither `p2m_pt_set_entry:597` nor `p2m_find_entry:175` uses `evaluate_nospec()` / `array_index_nospec()` under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, leaving a Spectre v1 speculative OOB directmap read + MFN-dependent load gadget.

## Non-Security / Scope Notes

- **`scope.tsv` refinement:** `p2m-pt.c` is active only on AMD SVM (NPT) hosts (`p2m-basic.c:43-46`, since Intel uses `p2m-ept.c` and `CONFIG_SHADOW_PAGING=n`); `XENMEM_access_op` is not implemented in `p2m-pt.c` (`p2m-pt.c:792-793`), whereas PV64 stubdoms reach `p2m-pt.c` via `XEN_DMOP_*`, `HVMOP_get_mem_type`, and `XENMEM_*` on target HVM qubes.
- **Clear non-security MCE/dom0 bug (`p2m_pt_get_entry:914`):** Non-present `p2m_ram_broken` entries (`vmce.c:536`, `domctl.c:1054`) hit `!(flags & _PAGE_PRESENT) && !p2m_is_paging(l1t)` and return `*t = p2m_mmio_dm` instead of `p2m_ram_broken` (unlike Intel `ept_get_entry:1086`).
- **Fail-safe domain-scoped note (`do_recalc:480-506`):** Lazy `p2m_ioreq_server -> p2m_ram_rw` recalculation updates NPT without calling `iommu_legacy_map()`, leaving the GFN unmapped in the AMD IOMMU (fail-closed for DMA).
- **Not-built debug bug (`p2m_pt_audit_p2m:1063-1081`):** `gfn += 1 << 18; continue;` is misplaced inside the `i2` loop and falls through to `map_l2t_from_l3e` on a 1 GiB PSE leaf (`#if P2M_AUDIT` is `0` in Qubes).

## Model Record

- Source audit, bug-class checklist, variant/duplicate verification, and report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks). No submitted code or public prose was written (internal audit deliverables only).
