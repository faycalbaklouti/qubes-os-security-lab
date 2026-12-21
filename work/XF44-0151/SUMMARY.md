# Summary — XF44-0151 (`X44-0151`: `xen/drivers/passthrough/amd/iommu.h:1-377`, tree `r44`)

## Counts

| Metric | Count | Functions |
|---|---:|---|
| Total functions | 11 | All 11 inline functions of `xen/drivers/passthrough/amd/iommu.h:1-377` |
| `clean` | 4 | `get_field_from_reg_u32`, `set_field_in_reg_u32`, `iommu_has_cap`, `iommu_get_devid_from_cmd` |
| `lead` | 0 | — |
| `unreachable` | 7 | `region_to_pages`, `amd_iommu_get_paging_mode`, `__alloc_amd_iommu_tables`, `__free_amd_iommu_tables`, `iommu_set_devid_to_cmd`, `iommu_set_addr_lo_to_reg`, `iommu_set_addr_hi_to_reg` |
| `not-built` | 0 | — |

## Leads by confidence

None (`0` leads).

## Key review notes

- **`scope.tsv` reachability check:** Class `G` holds because 4 inline helpers are reachable by threat-model domains under Qubes defaults (`set_field_in_reg_u32` on IOMMU page/IOTLB invalidation and MSI/IO-APIC IRTE updates including level-triggered EOI unmasking; `get_field_from_reg_u32` and `iommu_get_devid_from_cmd` on IOMMU event/PPR interrupts triggered by passed-through PCI devices; `iommu_has_cap` via `use_ats` during driver-domain teardown `pci_release_devices`). However, `scope.tsv`'s directory-level note overstates reachability for the other 7 helpers in `iommu.h`, of which 2 are unreferenced dead `static inline` functions (`region_to_pages`, `iommu_set_devid_to_cmd`, `built=no`) and 5 are reachable only during `__init` boot or dom0-only `XSM_PRIV` hypercalls (`amd_iommu_get_paging_mode`, `__alloc_amd_iommu_tables`, `__free_amd_iommu_tables`, `iommu_set_addr_lo_to_reg`, `iommu_set_addr_hi_to_reg`).
- **Out-of-chunk notes (not refiled or duplicated):**
  - `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`, Xen 4.22.0-1) lacks the XSA-524 backport (`d7378932b1fc` + `ab77da87e9`) present in `r43` via `release4.3` Patch `0503` (`iommu.h:57` still declares `struct table_struct.alloc_size`, while the unpatched Device Table allocation/setup logic is in `iommu_init.c:83,950,1092,1258`); duplicate of `EXP-U16/finding-01`.
  - Out-of-chunk caller `invalidate_iotlb_pages` (`xen/drivers/passthrough/amd/iommu_cmd.c:213-215`, chunk `X44-0153`) passes `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` (`1`) instead of `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT` (`0`) as `shift` to `set_field_in_reg_u32`, clearing `S_FLAG` when `ats=1` (ATS is disabled by default).

## Models used (from session transcript)

- `ai-gateway/gemini/gemini-4-neon` (`xhigh`, configured lane model): initial setup, metadata/Kconfig inspection, reading `xen/drivers/passthrough/amd/iommu.h:1-319`, caller tracing and incremental `LEDGER.tsv` entries for `get_field_from_reg_u32` and `set_field_in_reg_u32`, and initial caller search for `region_to_pages`.
- `ai-gateway/gemini/gemini-4-carbon` (automatic retry fallback after `ai-gateway/gemini/gemini-4-neon` failed mid-session): reading `xen/drivers/passthrough/amd/iommu.h:315-377`, caller tracing and incremental `LEDGER.tsv` entries for `region_to_pages`, `amd_iommu_get_paging_mode`, `__alloc_amd_iommu_tables`, `__free_amd_iommu_tables`, `iommu_has_cap`, `iommu_get_devid_from_cmd`, `iommu_set_devid_to_cmd`, `iommu_set_addr_lo_to_reg`, and `iommu_set_addr_hi_to_reg`, 12-class bug-class pass (`CHECKLIST.md`), XSA history / `r43` comparison and duplicate checks (`FINDINGS.md`), `ledger_check.py` verification, and `SUMMARY.md` / `STATUS`.
