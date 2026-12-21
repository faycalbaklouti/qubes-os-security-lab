# Summary: Chunk X44-0124 (`xen/arch/x86/mm/p2m.c:1-1498`, tree `r44`)

## Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 44 |
| `clean` | 28 |
| `lead` | 3 |
| `unreachable` | 12 |
| `not-built` | 1 |

Gate verification: `python3 /srv/lanes/xenwave/ledger_check.py X44-0124 /srv/lanes/XF44-0124/LEDGER.tsv` -> `OK X44-0124 rows=44`.

## Leads by Confidence

| Lead ID | Location | Summary | Defect | Trigger under Qubes defaults |
|---|---|---|---|---|
| `X44-0124-02` | `xen/arch/x86/mm/p2m.c:752` | `p2m_add_page` Loop 1 wipes M2P (`INVALID_M2P_ENTRY`), then Loop 2 exits via `goto out;` on `p2m_remove_entry` failure without rolling back M2P (incomplete XSA-389 rollback; self-grant `GNTTABOP_map_grant_ref` under HAP paging-pool exhaustion creates duplicate special-page P2M aliases under Qubes defaults, and `free_xenheap_page` UAF on grant v2 status frames when grant v2 is enabled) | `high` | `high` |
| `X44-0124-01` | `xen/arch/x86/mm/p2m.c:416` | `p2m_get_page_from_gfn` slow path write-locks `p2m` via `get_gfn_type_access(p2m, ...)` but unlocks `hostp2m` via `put_gfn(p2m->domain, ...)` instead of `p2m_put_gfn(p2m, gfn)`, leaking `nestedp2m->lock` and underflowing `hostp2m->defer_flush` / `recurse_count` | `high` | `low` (`nested_hvm` off by default) |
| `X44-0124-03` | `xen/arch/x86/mm/p2m.c:1411` | `p2m_flush_table_locked` frees `altp2m` EPT page-table pages directly to the paging pool without EPT TLB synchronization when invoked on an unpaused domain via `p2m_altp2m_propagate_change` -> `p2m_reset_altp2m` (incomplete XSA-480 class fix) | `high` | `low` (`altp2m` off by default) |

Other non-security bug noted during review: `change_type_range` (`xen/arch/x86/mm/p2m.c:886`) tests `invalidate_start < invalidate_end` on inclusive GFN bounds (`end = end_exclusive - 1`), skipping P2M invalidation when a stub domain tracks a 1-page VRAM range while still inserting `[start, start]` into `logdirty_ranges`.

## `scope.tsv` Reachability Note Check

`scope.tsv` states for `xen/arch/x86/mm/p2m.c` (class `G`):
> `memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`

Checked against `r44` code:
- Class `G` is accurate, and `altp2m`, `PoD`, and `nested p2m` being off unless configured by the toolstack is accurate (`libxl_create.c:468,484-492`, `qubes-core-admin/templates/libvirt/xen.xml:25-27`).
- Two corrections to the note for `p2m.c:1-1498`:
  1. **PV MMU hypercalls do not reach `p2m.c`:** `do_mmu_update`, `do_mmuext_op`, and `do_update_va_mapping` are PV-only (`!paging_mode_translate(d)`), whereas `p2m.c` operates exclusively on translated (`HVM`/`PVH`) domains (PV64 stub domains reach `p2m.c` only when acting on their target HVM domain's P2M).
  2. **Additional untrusted entry paths reach `p2m.c:1-1498` beyond `XENMEM_*`:** HVM/PVH `GNTTABOP_map_grant_ref` / `unmap_grant_ref` / `GNTTABOP_transfer` (`create_grant_p2m_mapping` -> `p2m_add_page`, `replace_grant_p2m_mapping` -> `p2m_remove_page`), HVM/PVH guest MTRR MSR and `CR0.CD` writes (`memory_type_changed` -> `p2m_memory_type_changed`), HVM/PVH emulated instruction page walks (`paging_gva_to_gfn` -> `hap_p2m_ga_to_gfn` -> `p2m_get_page_from_gfn`), and stub-domain `XEN_DMOP_*` hypercalls (`map_mem_type_to_ioreq_server`, `set_mem_type`, `track_dirty_vram`, `destroy_ioreq_server` reaching `p2m_set_ioreq_server`, `p2m_get_ioreq_server`, `p2m_change_entry_type_global`, `p2m_change_type_one`, `p2m_change_type_range`, and `p2m_finish_type_change`).

## Model Record (from session transcript)

- Source audit of all 44 functions (`LEDGER.tsv`, `LEDGER.times`), bug-class pass (`CHECKLIST.md`), `r43`/upstream/tracker duplicate checks, and `xenidx.py` variant searches: `ai-gateway/gemini/gemini-4-neon`
- Retry-engine fallback after `ai-gateway/gemini/gemini-4-neon` failure — `libxl`/`hvm_param` default verification, `FINDINGS.md`, `SUMMARY.md`, final `ledger_check.py` gate verification, and delivery to `aws`: `ai-gateway/gemini/gemini-4-carbon`
