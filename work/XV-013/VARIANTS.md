# XV-013 variants

For each of the 34 leads I did not refute, I ran `xenidx.py similar` on the lead's function and two `query` runs that describe its code pattern (`-k 10`, tree r44). That is 34 similar and 68 query searches, all run in one process with one model load (`variants_run.py`). The raw output is in `xenidx-runs.txt` in this lane dir. I read the top hits that were not the lead's own function or code that another verdict already covers. One new location came out of it.

## LEAD V-013-01 | xen/arch/x86/mm/altp2m.c:505 | p2m_switch_domain_altp2m_by_id indexes altp2m_visible_eptp with a caller-chosen view index after the bound check but without array_index_nospec
VERDICT V-013-01: code-note

- Code: `p2m_switch_domain_altp2m_by_id()` checks `idx >= d->nr_altp2m` (altp2m.c:495), then reads `d->arch.altp2m_visible_eptp[idx]` (altp2m.c:505) and passes `idx` to `p2m_set_altp2m()`, which uses `altp2m_p2m[idx]` behind only a `BUG_ON()` (asm/p2m.h:908-925). Its siblings clamp the index with `array_index_nospec()` (altp2m.c:413, 467-477). The view index comes from `HVMOP_altp2m_switch_p2m`, which the guest itself may call in altp2m mixed mode.
- Effect: a speculative out-of-bounds read of a per-domain array. No architectural defect. Found through the `similar` run of X44-0116-05, and the same pattern as that lead's second half.
- Reach: only with altp2m, which no Qubes qube has. Same code in r43, where the only difference is the bound (`MAX_ALTP2M` instead of `d->nr_altp2m`), and in dev-qubes.

## Hits checked and set aside

| Lead | Hits read | Why no new lead |
|---|---|---|
| X44-0115-01 | `__set_fixmap_x`, `msix_put_fixmap`, `destroy_xen_mappings`, `alloc_mapped_pagetable` | `__set_fixmap_x` has no built caller with `CONFIG_HYPERV_GUEST` off; unmapping a 4 KiB fixmap slot allocates nothing |
| X44-0116-01, X44-0124-03 | `p2m_flush_altp2m`, `p2m_destroy_altp2m_by_id`, `p2m_free_one`, `ept_p2m_uninit` | same function family; `p2m_destroy_altp2m_by_id` pauses the domain; `p2m_free_one` frees the struct with the mask |
| X44-0116-02 | `p2m_remove_page`, `clear_mmio_p2m_entry`, `p2m_remove_identity_entry` | all operate on the host p2m, where clearing the M2P is correct |
| X44-0116-03 | `p2m_set_mem_access` loop, `copy_to/from_guest_ll`, `dbg_rw_guest_mem` | `mem_access_memop()` rejects a wrapping `pfn + nr` (common/mem_access.c:62-67); the altp2m single-GFN call uses nr 1 |
| X44-0116-08 | `nept_walk_tables`, `do_page_walk`, `vmx_load_pdptrs`, `show_page_walk` | 4-level walks mask to 512 entries; `vmx_load_pdptrs()` uses the 32-bit CR3; already in XV-002's variants |
| X44-0117-01 | all `paging_gva_to_gfn()` callers (emulate.c:896, 911, hvm.c:2826, 3258, monitor.c:151, gdbsx.c:37) | only emulate.c:896/911 inject the value, which is the lead; hvm.c:3258 masks `PFEC_implicit`; the others only test or return it |
| X44-0117-02 | `ioreq_server_create()`, `hvm_set_mem_pinned_cacheattr()`, `dm_op()` lookup | `dm_op()` accepts dying targets (dm.c:355), but a late ioreq server is destroyed by the second relinquish in `hvm_domain_destroy()` (hvm.c:777), and the cacheattr list is freed only in `hvm_domain_destroy()` (hvm.c:782), after the stub domain is gone |
| X44-0120-02 | `ept_dump_p2m_table`, `nept_walk_tables` | the dump is a dom0 console key handler that only prints leaf values; the nested walk needs nested HVM |
| X44-0120-03, X44-0122-01, X44-0123-03 | `p2m_pod_zero_check`, PoD `decrease_reservation` steal path, `p2m_pod_emergency_sweep` | 4 KiB rewrites count ioreq entries correctly at level 1; stealing other RAM types into the cache only moves the domain's own pages; the 2 MiB reset and the L1 teardown are in 11327-08 |
| X44-0122-04 | `p2m_pod_empty_cache`, `p2m_teardown`, `pod_eager_reclaim` | `p2m_pod_empty_cache` preempts between superpages; `p2m_teardown` preempts every 1024 pages; `pod_eager_reclaim` is bounded by the 32-entry history (XSA-150 design) |
| X44-0123-01 | `p2m_pt_get_entry`, `ept_get_entry` | lookups stop above `max_mapped_pfn`, which XSA-538's set-side check keeps in range; EPT checks the GFN width in `ept_set_entry()` |
| X44-0123-02 | `resolve_misconfig` (EPT), `p2m_finish_type_change` | Intel shares the EPT with the IOMMU by default; the non-shared AMD case is the lead |
| X44-0124-01 | `map_domain_gfn`, `hap_p2m_ga_to_gfn` | these are the nested-walk callers of the same defect, not separate ones |
| X44-0124-02 | `set_typed_p2m_entry`, `xenmem_add_to_physmap_one`, `p2m_add_foreign` | `set_typed_p2m_entry` clears the M2P only for entries it changed; `xenmem_add_to_physmap_one` removes the old location first and refuses a stale M2P with -EXDEV (p2m.c:2067-2070) |
| others (altp2m, nested, mem_access leads) | the same files' neighbours | they share the lead's feature gate and add no new pattern |
