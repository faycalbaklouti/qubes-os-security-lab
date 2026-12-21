# Summary: XF44-0168 (Chunk X44-0168)

- Chunk: `X44-0168` (`r44`, class `G`, 927 lines, 22 functions)
- Files reviewed: `xen/drivers/passthrough/vtd/quirks.c:1-637` (17 functions), `xen/drivers/passthrough/vtd/utils.c:1-290` (5 functions)
- Model used (from session transcript / runtime): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, session `01a29699-0f4f-7832-9709-9bcbfa2ac45a`); single-model source audit, no refusal fallback triggered, no subagents spawned.

## Function Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 22 |
| `clean` | 4 |
| `lead` | 4 |
| `unreachable` | 14 |
| `not-built` | 0 |

`ledger_check.py X44-0168 LEDGER.tsv`: `OK X44-0168 rows=22`.

## Leads by Confidence

1. **X44-0168-02** (`defect: high`, `trigger under Qubes defaults: medium`) — `xen/drivers/passthrough/vtd/quirks.c:497` (`pci_vtd_quirk`): XSA-36/XSA-59 chipset error-masking workarounds (`0x1AC`, vendor AER cap, `0x20c`, `DMIBAR+0x1c8` bit 20 on Nehalem–Skylake) are applied only at device setup time and never re-invoked from `vtd_resume()` after S3 suspend/resume.
2. **X44-0168-01** (`defect: high`, `trigger under Qubes defaults: low`) — `xen/drivers/passthrough/vtd/quirks.c:450` (`me_wifi_quirk`): re-reads live PCI vendor/device ID from the guest-assigned Intel Wi-Fi hardware on unmap/reassignment; if the endpoint returns `0xffffffff`, ME phantom function `00:03.7`/`00:16.7` is not unmapped and remains pointing at freed VT-d/EPT page tables after teardown (and release-build `domain_context_mapping_one` silently keeps the stale entry on `did` reuse).
3. **X44-0168-03** (`defect: high`, `trigger under Qubes defaults: low`) — `xen/drivers/passthrough/vtd/utils.c:122` (`print_vtd_entries`): walks VT-d context and VT-d/EPT page tables in the `do_iommu_page_fault` tasklet without `iommu->lock`, page-table locks, or `mfn_valid()` validation (with double-read TOCTOU, missing `CONTEXT_TT_PASS_THRU` check, and unratelimited `printk`), gated behind `iommu=verbose` (off under Qubes defaults). Exact AMD-Vi variant found in `amd_iommu_print_entries` (`xen/drivers/passthrough/amd/iommu_map.c:552`).
4. **X44-0168-04** (`defect: medium`, `trigger under Qubes defaults: low`) — `xen/drivers/passthrough/vtd/quirks.c:426` (`map_me_phantom_function`): unconditionally dereferences `drhd->iommu` without checking for `NULL` from `pci_get_pdev()` / `acpi_find_matched_drhd_unit()`, inconsistent with all other callers in `vtd/iommu.c` and `vtd/intremap.c`.

## Notes

- `scope.tsv` reachability accuracy: `scope.tsv` applies a generic passthrough note mentioning pirq/MSI binding, EOI, MSI-X writes, and device interrupts, none of which exist in `vtd/quirks.c` or `vtd/utils.c`. Actual driver-domain reachability is limited to IOTLB flush hooks (`vtd_ops_{preamble,postamble}_quirk`, `cantiga_vtd_ops_preamble`), Wi-Fi assign/unmap/teardown (`me_wifi_quirk`, `map_me_phantom_function`), XSA-36/XSA-59 fault-escalation defense (`pci_vtd_quirk`), and verbose DMA fault dumps (`print_vtd_entries`, `get_level_index`).
- Dom0-only defect noted in passing (not filed as a guest lead): `vtd_dump_iommu_info()` (`vtd/utils.c:252`, debug key `'V'`) dereferences `ioapic_to_iommu()` without a `NULL` check.
- All 4 leads exist identically in `r43` (Xen 4.19.6), `r44` (Xen 4.22.0), and newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`). No duplicates were found in `/srv/qubes-lab/tracker`.
