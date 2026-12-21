# Summary - XF43-0049 (`X43-0049`: `xen/drivers/passthrough/amd/iommu.h:1-375`, tree `r43`)

## Function counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 11 | All 11 `static inline` functions in `xen/drivers/passthrough/amd/iommu.h:1-375` |
| `clean` | 4 | `get_field_from_reg_u32`, `set_field_in_reg_u32`, `iommu_has_cap`, `iommu_get_devid_from_cmd` |
| `lead` | 0 | (none) |
| `unreachable` | 5 | `amd_iommu_get_paging_mode`, `__alloc_amd_iommu_tables`, `__free_amd_iommu_tables`, `iommu_set_addr_lo_to_reg`, `iommu_set_addr_hi_to_reg` |
| `not-built` | 2 | `region_to_pages`, `iommu_set_devid_to_cmd` |

## Leads by confidence

None (`0` leads).

## Key verification notes

- `ledger_check.py`: `OK X43-0049 rows=11` (all 11 rows appended incrementally in source order with UTC timestamps in `LEDGER.times`).
- `scope.tsv` reachability: Class `G` holds on AMD hosts for the 4 runtime-reachable helpers (`get_field_from_reg_u32`, `set_field_in_reg_u32`, `iommu_has_cap`, `iommu_get_devid_from_cmd`), while the directory-wide note overstates reachability for the other 7 helpers (5 boot/dom0-only under `XSM_PRIV`, 2 unreferenced `built=no`).
- `r43` vs `r44` and XSA history: all 6 XSAs touching `iommu.h` (`XSA-36`, `XSA-207`, `XSA-378`, `XSA-400`, `XSA-442`, `XSA-524`) were header struct/prototype changes. `r43` applies Qubes `release4.3` Patch `0503` (XSA-524), removing `struct table_struct.alloc_size` with the complete `PFN_UP` and spare-DTE prefill in `iommu_init.c`; all 11 inline function bodies match `r44`.

## Model record (from session transcript)

All steps in this lane were performed by `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), with no refusal fallbacks:
- Source review, caller tracing, and incremental `LEDGER.tsv` / `LEDGER.times` entries: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- 12-class bug-class verification (`CHECKLIST.md`), XSA history, upstream `repos/xen` and `r44` comparisons, and duplicate checks (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Ledger gate verification (`ledger_check.py`), `SUMMARY.md`, and `STATUS`: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
