# Summary — XF44-0165 (Chunk X44-0165)

- **Chunk:** `X44-0165` (`r44`, class `G`, `xen/drivers/passthrough/vtd/iommu.c:1486-2950`)
- **Counts:**
  - functions: 24
  - clean: 0
  - lead: 6 (5 distinct leads; `X44-0165-03` spans `intel_iommu_map_page` and `intel_iommu_unmap_page`)
  - unreachable: 18
  - not-built: 0
- **Gate check:** `ledger_check.py X44-0165 LEDGER.tsv` -> `OK X44-0165 rows=24`
- **Scope note check:** `scope.tsv` lists `vtd/iommu.c` as class `G` for DMA mappings, fault handling, pirq/MSI binding, EOI, and MSI-X writes. Within lines `1486-2950`, only `intel_iommu_map_page` and `intel_iommu_unmap_page` are directly guest/stub-domain reachable (when `!iommu_use_hap_pt(d)`), `clear_fault_bits` observes passthrough-device fault bits across S3 resume, and the other 21 functions are dom0-only (`XSM_PRIV`), boot-only (`__init`/`__hwdom_init`), or uncalled (`intel_iommu_lookup_page`).

## Leads by Confidence

### High defect, medium Qubes trigger (new security lead)
1. **`X44-0165-03`** (`xen/drivers/passthrough/vtd/iommu.c:2184`, also `2266`): `intel_iommu_map_page()` and `intel_iommu_unmap_page()` call `queue_free_pt()` after `spin_unlock(&hd->arch.mapping_lock)` (and `intel_iommu_unmap_page()` omits `d->is_dying`), bypassing `iommu_free_pgtables()`'s `spin_barrier(&hd->arch.mapping_lock)` and racing with its unlocked `page_list_remove_head(&hd->arch.pgtables.list)` and `free_domheap_page()` -> list corruption, double-free, and (at order 18) use-after-free walk. Reachable from a compromised PV64 stub domain (`XSM_TARGET`, `order=9`, async `libxl__domain_destroy` with early stubdom PCI attach) whenever `!iommu_use_hap_pt(d)` on VT-d, and unconditionally by default on the identical AMD IOMMU variant (`amd_iommu_map_page:479`, `amd_iommu_unmap_page:546`). Present in `r44`, `r43`, and upstream `119f9b8f47`.

### High defect, low Qubes trigger (dom0-only / boot-resume defects)
2. **`X44-0165-01`** (`xen/drivers/passthrough/vtd/iommu.c:1786`, new): `domain_context_mapping()` passes `&devfn` to `find_upstream_bridge()` in `DEV_TYPE_PCI`, clobbering `devfn` with the bridge `devfn` before rollback (`1833`, `1835`) and `pci_vtd_quirk()` check (`1847`). Present in `r44`, `r43`, and `119f9b8f47`.
3. **`X44-0165-02`** (`xen/drivers/passthrough/vtd/iommu.c:2022`, new): `domain_context_unmap()` returns `drhd` unconditionally instead of `ret ? ERR_PTR(ret) : drhd`, silently swallowing unmap errors checked via `IS_ERR(drhd)` in `intel_iommu_remove_device()` and `reassign_device_ownership()`. Present in `r44`, `r43`, and `119f9b8f47`.
4. **`X44-0165-05`** (`xen/drivers/passthrough/vtd/iommu.c:2427`, **duplicate**): `clear_fault_bits()` omits `* PRIMARY_FAULT_REG_LEN` in loop bound; already tracked (`work/XK-e2e2/`, `work/H2-public-fixes/`, `work/XEN-VTD-REPLY-20261214/`) and sent to `xen-devel` as `[RFC PATCH 1/2]`. Present in `r44`, `r43`, and `119f9b8f47`.

### Medium defect, low Qubes trigger (dom0-only defect)
5. **`X44-0165-04`** (`xen/drivers/passthrough/vtd/iommu.c:2400`, new): `intel_iommu_remove_device()` calls `quarantine_teardown()` and `iommu_free_domid()` without `devfn == pdev->devfn`, tearing down quarantine page tables on phantom functions before `pdev->devfn` is unmapped (same variant in `amd_iommu_remove_device:686-689`). Present in `r44`, `r43`, and `119f9b8f47`.

## Model Record (from session transcript)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; zero refusal fallbacks)
- **Steps performed by `ai-gateway/gemini/gemini-4-neon`:** source review and finding identification (all 24 functions, `LEDGER.tsv`/`LEDGER.times`), bug-class review (`CHECKLIST.md`), duplicate/variant/r43/Qubes-default checks (`FINDINGS.md`), ledger validation, and summary writing (`SUMMARY.md`). No fix code, patches, or public prose were written or submitted.
