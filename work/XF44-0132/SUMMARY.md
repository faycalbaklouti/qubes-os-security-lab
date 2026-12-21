# Summary — XF44-0132 (Chunk `X44-0132`, `r44`, `xen/common/memory.c:1-1400`)

## Function Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions in chunk `X44-0132` | 21 |
| `clean` | 13 |
| `lead` (functions with >=1 defect lead) | 6 |
| `unreachable` | 2 |
| `not-built` | 0 |
| Total leads in `FINDINGS.md` | 9 |

- `ledger_check.py` result: `OK X44-0132 rows=21`.

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

### High Defect Confidence (5 leads: 4 brand-new / unpatched in `r44`, 2 upstream XSAs missing from `r44`)

1. **`X44-0132-03` (`xen/common/memory.c:552`, `guest_remove_page`) — `defect: high`, `trigger under Qubes defaults: high`**
   - Missing **XSA-535 / CVE-2026-119781** (`0507-xsa535-1.patch` / upstream `6019959aecb1`) in `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`, Xen 4.22.0-1; fixed in `r43`): `put_page(page)` frees removed RAM pages to the domheap before `put_gfn(d, gmfn)` unlocks the P2M and flushes deferred EPT/NPT TLB entries.
2. **`X44-0132-07` (`xen/common/memory.c:1063`, `xenmem_add_to_physmap`) — `defect: high`, `trigger under Qubes defaults: high`**
   - Missing **XSA-537 / CVE-2026-119786** (`0511-xsa537.patch` / upstream `1de334a3ef7a`) in `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`; fixed in `r43`, tracked in tracker advisory `80-HIGH` / `EXP-U60-01`): narrow `iommu_iotlb_flush` calls while `iommu_dont_flush_iotlb` was active miss `IOMMU_FLUSHF_all` paging-structure flushes and skip IOTLB flushing altogether when `done == 0` after partial P2M modification.
3. **`X44-0132-01` (`xen/common/memory.c:354`, `populate_physmap`) — `defect: high`, `trigger under Qubes defaults: medium` (New, unfixed in `r44` and `dev-qubes`)**
   - Unlocked `d->creation_finished` race between `domain_unpause_by_systemcontroller` (`xen/common/domain.c:1721-1732`), `stash_allocation` (`xen/common/memory.c:387`), and `get_stashed_allocation` (`xen/common/memory.c:354`): if `d->creation_finished` flips to `true` after `domain.c:1723` checks `!d->pending_scrub` and before `stash_allocation` runs, the resumed `populate_physmap` computes `memflags` without `MEMF_no_scrub` (`347`), fetches the unowned (`owner == NULL`), partially unscrubbed `MEMF_keep_scrub` allocation (`354`), skips both `scrub_one_page` and `assign_page` (`369-397`), and maps the unscrubbed, unowned pages RW into running HVM guest `d`'s P2M (`409`). (Not present in `r43`, which predates `83a784a15b` / `3652268543`; `r44` and `r43` also retain the in-flight `MEMF_no_tlbflush`/`MEMF_no_icache_flush` window across unpause.)
4. **`X44-0132-05` (`xen/common/memory.c:939`, `memory_exchange`) — `defect: high`, `trigger under Qubes defaults: medium` (New, incomplete fix of XSA-159 / XSA-287, unfixed in `r44`, `r43`, and `dev-qubes`)**
   - Input pages stolen with `steal_page(d, page, MEMF_no_refcount)` (`815`) have `owner == NULL` while `d->tot_pages` is left unchanged. On the `fail:` rollback path (`938-943`), when `assign_pages(page, 1, d, MEMF_no_refcount)` fails on concurrent `d->is_dying`, `free_domheap_page(page)` sees `owner == NULL` (`page_alloc.c:2743, 2766`) and never decrements `d->tot_pages` or calls `put_domain(d)`, leaving `struct domain *d` as a permanent zombie domain.
5. **`X44-0132-09` (`xen/common/memory.c:1379`, `_acquire_resource`) — `defect: high`, `trigger under Qubes defaults: low` (New, unfixed in `r44`, `r43`, and `dev-qubes`)**
   - `_acquire_resource` and all three resource backends (`acquire_ioreq_server`, `gnttab_acquire_resource`, `acquire_vmtrace_buf`) return raw MFNs in `mfn_list[]` after releasing resource locks without holding a page reference, while for translated (`paging_mode_translate(currd)`) callers `acquire_resource` (`1510`) calls x86 `set_foreign_p2m_entry` (`xen/arch/x86/mm/p2m.c:1175`), which ignores `fd` (`d`) and in `p2m_entry_modify` (`asm/p2m.h:1072`) calls `page_get_owner_and_reference` without verifying `owner == d` (unlike Arm `arch/arm/p2m.c:244`). Mitigated under current Qubes defaults because `tools/libs/light/libxl_dm.c:2070` creates stub domains as `LIBXL_DOMAIN_TYPE_PV` (`!paging_mode_translate(currd)`).

### Medium Defect Confidence (4 leads)

6. **`X44-0132-08` (`xen/common/memory.c:1227`, `get_reserved_device_memory`) — `defect: medium`, `trigger under Qubes defaults: high` (New, unfixed in `r44`, `r43`, and `dev-qubes`)**
   - Tools-only `XENMEM_reserved_device_memory_map` (`__XEN_TOOLS__` in `public/memory.h:585-614`) has no XSM or privilege check in `do_memory_op` (`1995-2020`), `compat_memory_op` (`compat/memory.c:382-408`), or `get_reserved_device_memory` (`1227-1254`), letting any unprivileged qube, stub domain, or driver domain read host machine RMRR/IVMD/`xhci-dbc` PFN ranges, probe host PCI SBDFs, and trigger an unpreempted `ivrs_bdf_entries` (up to 65,536-BDF) `pcidevs_lock()` scan on AMD-Vi.
7. **`X44-0132-06` (`xen/common/memory.c:704`, `memory_exchange`) — `defect: medium`, `trigger under Qubes defaults: high` (New, incomplete fix of XSA-212, unfixed in `r44`, `r43`, and `dev-qubes`)**
   - Native 64-bit `memory_exchange` omits `compat_memory_op`'s alignment check (`nr_exchanged & ((1U << in_chunk_order) - 1)`), so `guest_handle_subrange_okay` at line 704 validates from `exch.nr_exchanged` while `__copy_from_guest_offset` at line 781 reads from `(exch.nr_exchanged >> in_chunk_order) << in_chunk_order` (`< exch.nr_exchanged`) and writes back a smaller `nr_exchanged` on failure. Hypervisor VA reads on PV64 are blocked by `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`.
8. **`X44-0132-04` (`xen/common/memory.c:513`, `guest_remove_page`) — `defect: medium`, `trigger under Qubes defaults: high` (Upstream staging `1c07278d9083`, unpatched in `r44` and `r43`)**
   - Missing `is_special_page(page)` check in `guest_remove_page` allows any guest calling `XENMEM_decrease_reservation` on its `shared_info` or `grant_table` GFN/MFN to clear `PGC_allocated`, drive `page->count_info & PGC_count_mask` to `0`, and unlink the page from `d->xenpage_list`, breaking subsequent `get_page()` / foreign mappings / soft-reset.
9. **`X44-0132-02` (`xen/common/memory.c:242`, `populate_physmap`) — `defect: medium`, `trigger under Qubes defaults: high` (Known in tracker `proofs/xenproject__xen__pod-order-and-chunk/` / `EXP-U4-04`, unfixed in `r44`, `r43`, and `dev-qubes`)**
   - Non-control `XSM_TARGET` stub domains (`d != curr_d`) bypass `max_order(curr_d)` (`9`) up to `MAX_ORDER` (`18`) with `XENMEMF_populate_on_demand` on non-PCI HVM targets, executing 262,144 unpreempted `mark_populate_on_demand` iterations per extent when `gpfn` is odd (~51-59 ms on release builds).

## Scope Note Corrections (`scope.tsv`)

- PoD marking via `populate_physmap` (`280-290`) is reachable from a stub domain even when PoD was not configured on the HVM target.
- `XENMEM_acquire_resource` helpers (`1273-1347, 1379-1400`) are reachable only from a stub domain on its target (`XSM_DM_PRIV`), while `acquire_vmtrace_buf` (`1350-1371`) is unreachable under Qubes defaults (`d->vmtrace_size == 0`).
- `memory_exchange` past `steal_page` (`815-952`) is reachable on x86 only from a PV64 stub domain targeting itself (`!paging_mode_external(d)`), not from HVM or PVH qubes.
- `get_reserved_device_memory` (`1227-1254`) is reachable from every qube, stub domain, and driver domain due to the missing XSM check on `XENMEM_reserved_device_memory_map`.

## Model Record (from Session Transcripts)

- Finding & function-by-function source review (`LEDGER.tsv`, functions 1–14): `ai-gateway/gemini/gemini-4-neon` (with retry fallback to `ai-gateway/gemini/gemini-4-carbon` in `attempt-1`).
- Function-by-function source review (`LEDGER.tsv`, functions 15–21), re-audit of lines 1–660, bug-class pass (`CHECKLIST.md`), XSA-history / duplicate / `r43` / `xenidx.py` variant verification, and internal lane deliverables (`FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-carbon` (automatic fallback after `ai-gateway/gemini/gemini-4-neon` failed mid-session).
- No submitted patches, PRs, issues, mails, or user-facing tracker docs were written by this finder lane (source review only).
