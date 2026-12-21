# Summary: XF44-0157 (`X44-0157`, `xen/drivers/passthrough/amd/iommu_map.c:1-906`, r44)

## Function Counts (`LEDGER.tsv`)
- Total functions: 21
- `clean`: 8
- `lead`: 6 (`amd_iommu_map_page`, `amd_iommu_unmap_page`, `amd_iommu_print_entries`, `amd_iommu_flush_iotlb_pages`, `amd_iommu_get_reserved_device_memory`, `amd_iommu_quarantine_init`)
- `unreachable`: 7 (`amd_iommu_set_root_page_table`, `amd_iommu_set_intremap_table`, `iommu_dte_add_device_entry`, `amd_iommu_reserve_domain_unity_map`, `amd_iommu_reserve_domain_unity_unmap`, `fill_qpt`, `amd_iommu_quarantine_teardown`)
- `not-built`: 0
- `ledger_check.py`: `OK X44-0157 rows=21`

## `scope.tsv` Reachability Check
`scope.tsv` correctly places `xen/drivers/passthrough/amd/iommu_map.c` in class `G`, but its note is inaccurate in two places:
1. `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:694-768`) is reachable by **any** unprivileged PVH, HVM, or PV qube (without PCI passthrough) via `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1995-2020`, no XSM check), not only `sys-net`/`sys-usb` and stub domains.
2. `iommu_map.c` does not implement runtime pirq/MSI binding, EOI, or MSI-X table writes (`amd_iommu_set_intremap_table()` is only reached during `__init` boot setup and dom0 `PHYSDEVOP_pci_device_add`).

## Leads by Confidence and Duplicate Status (7 leads total: 5 new, 2 known duplicates in r44)

### High defect / High trigger under Qubes defaults
- **`X44-0157-02`** (`xen/drivers/passthrough/amd/iommu_map.c:702`, **new**): `amd_iommu_get_reserved_device_memory()` is reachable from any unprivileged qube via `XENMEM_reserved_device_memory_map` (no XSM check) and loops up to `ivrs_bdf_entries` (up to 65,536) without preemption while repeatedly taking global `pcidevs_lock()` and linearly scanning `pseg->alldevs_list` on every BDF lacking `.iommu`, plus calling `find_iommu_for_device()` locklessly (`pci_amd_iommu.c:53-59`) and omitting a NULL check on `get_ivrs_mappings(0)`. (Only the static RMRR/IVMD info-disclosure aspect was previously noted in `EXP-U19/covered-clean.md:73`.)
- **`X44-0157-04`** (`xen/drivers/passthrough/amd/iommu_map.c:638`, **known duplicate of XSA-537 / `EXP-U60-01` / `EXP-U16-01` in `r44`, plus minor new ordering defect at `:533,:619`**): `r44` (`4.22.0-1`) lacks `0511-xsa537.patch` (applied in `r43`), so `xenmem_add_to_physmap()` drops `IOMMU_FLUSHF_all` and triggers an order-0 (`S=0, PDE=0`) flush at line 638 while `iommu_queue_free_pgtable()` frees page tables whose PDEs remain cached in AMD-Vi. Independently, `amd_iommu_flush_iotlb_pages:619` checks `IOMMU_FLUSHF_modified` before `IOMMU_FLUSHF_all` while `amd_iommu_unmap_page:533` sets `IOMMU_FLUSHF_all` without `IOMMU_FLUSHF_modified`.

### High defect / Medium trigger under Qubes defaults (dom0-only PCI assign/deassign paths)
- **`X44-0157-06`** (`xen/drivers/passthrough/amd/iommu_map.c:853`, **new**): `amd_iommu_quarantine_init()` calls `amd_iommu_reserve_domain_unity_map(dom_io, ...)` to preserve ACPI IVMD unity mappings in per-device quarantine tables (CVE-2022-26361 / XSA-400), but line 655 (`if ( d == dom_io ) return 0;`) silently skips all mappings for `dom_io`, leaving AMD-Vi quarantine tables with zero IVMD unity mappings (and redirecting IVMD ranges to the scratch page under `scratch-page` quarantine).
- **`X44-0157-07`** (`xen/drivers/passthrough/amd/iommu_map.c:842`, **known duplicate of `EXP-U39-06`**): Under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`scratch_page=false`), re-entering `amd_iommu_quarantine_init()` for an IVMD device calls `clear_domain_page(pdev->arch.leaf_mfn)` on uninitialized `_mfn(0)`, zeroing host physical page 0.

### High defect / Low trigger under Qubes defaults
- **`X44-0157-01`** (`xen/drivers/passthrough/amd/iommu_map.c:479`, also `:546`, **new**, VT-d variant at `vtd/iommu.c:2184,2266`): `amd_iommu_map_page()` and `amd_iommu_unmap_page()` release `hd->arch.mapping_lock` before calling `queue_free_pt()`, racing with `iommu_free_pgtables()` (`x86/iommu.c:602-616`) which relies solely on `spin_barrier(&hd->arch.mapping_lock)` and iterates `&hd->arch.pgtables.list` without `hd->arch.pgtables.lock`, causing list corruption, UAF, and double `free_domheap_page()`. Normal `libxl__domain_destroy()` pauses the stub domain first (`libxl_domain.c:1274`), lowering Qubes-default triggerability.
- **`X44-0157-03`** (`xen/drivers/passthrough/amd/iommu_map.c:572`, **new**, VT-d variant at `vtd/utils.c:90-155`): `amd_iommu_print_entries()` walks DTE and IOMMU page tables from IRQ tasklet without `iommu->lock`, `hd->arch.mapping_lock`, or `mfn_valid()`, allowing concurrent page-table freeing and guest reclamation to trigger an unmapped `map_domain_page()` dereference (`#PF` panic). Gated on `iommu_verbose`, which defaults to `false`.

### Medium defect / Low trigger under Qubes defaults
- **`X44-0157-05`** (`xen/drivers/passthrough/amd/iommu_map.c:452`, **new**): `amd_iommu_map_page()` coalescing loop ignores `hd->platform_ops->page_sizes`, violating `iommu=no-superpages` and allowing coalescing above 1GB on `paging_mode >= 5`.

## Model Record (from session transcript)
- Finding / source review (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Duplicate, variant, and Qubes-default verification (`xenidx.py`, `git log -L`, `r43` diff, tracker grep): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Summary and internal lane notes (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Refusal fallbacks: none
- Patches / lab tests / public submissions: none (source-review-only lane)
