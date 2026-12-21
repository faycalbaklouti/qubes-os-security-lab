# Summary: XF44-0166 (`X44-0166`)

- **Chunk:** `X44-0166` | tree `r44` | class `G` | `xen/drivers/passthrough/vtd/iommu.c:2951-3297` (347 lines, 8 functions; plus `vtd_ops` and `intel_iommu_init_ops` structs at lines 3251-3287)
- **Ledger gate:** `OK X44-0166 rows=8` (`ledger_check.py` passed; incremental UTC timestamps recorded in `LEDGER.times`)

## Counts

| Category | Count |
|---|---:|
| Functions | 8 |
| Clean | 2 (`vtd_resume`, `vtd_quiesce`) |
| Lead | 2 (`vtd_suspend`, `intel_iommu_quarantine_init`) |
| Unreachable | 4 (`vtd_crash_shutdown`, `vtd_dump_page_table_level`, `vtd_dump_page_tables`, `fill_qpt`) |
| Not-built | 0 |

## Leads by Confidence

1. **`X44-0166-02` (`xen/drivers/passthrough/vtd/iommu.c:3173`, `intel_iommu_quarantine_init`)** — `defect: high`, `trigger under Qubes defaults: high`. Under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`scratch_page=false`), `pdev->arch.leaf_mfn` stays `0` while `pgd_maddr` persists for RMRR devices, causing the second call (e.g. driver-domain crash/restart -> `pci_release_devices` -> `deassign_device`) to zero host physical MFN 0 via `clear_domain_page(_mfn(0))`. Identical in `r43` and upstream `119f9b8f47`; AMD variant at `amd/iommu_map.c:842`. **Duplicate of internal finding `EXP-U39-06` (C7)** (`/srv/qubes-lab/tracker/work/EXP-U39/finding-06/report.md`); do not re-queue or duplicate upstream.
2. **`X44-0166-01` (`xen/drivers/passthrough/vtd/iommu.c:2979`, `vtd_suspend`)** — `defect: medium`, `trigger under Qubes defaults: low`. When `force_iommu` is false (Qubes default Xen cmdline omits `iommu=force`/`required`, so `force_iommu` stays false whenever `iommu_x2apic_enabled` is false, e.g. `ACPI_DMAR_X2APIC_OPT_OUT` or `x2apic=0`), `vtd_suspend()` disables VT-d DMA translation via `iommu_disable_translation()` before S3/S5 entry while passed-through PCI devices in untrusted driver domains remain powered on. Identical in `r43` and upstream `119f9b8f47`; stronger unconditional AMD variant in `amd_iommu_suspend()` (`xen/drivers/passthrough/amd/iommu_init.c:1580`). No prior tracker or XSA match found.

## `scope.tsv` Reachability Check

`scope.tsv` lists `vtd/iommu.c` as class `G` citing DMA mappings/faults, pirq/MSI binding, EOI/MSI-X writes, and device interrupts. In chunk `X44-0166`, none of those paths apply directly; guest/driver-domain reachability is via domain teardown/quarantine (`intel_iommu_quarantine_init`) and active PCI DMA across dom0 S3/S5 suspend (`vtd_suspend`), while the other 6 functions are dom0-only or unreachable under Qubes defaults.

## Model Record (from Transcript)

- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) — 100% of assistant turns in `PI_SESSION_FILE`; no refusal fallback occurred.
- **Steps performed by this model:** chunk setup, source-order function review, caller/variant/duplicate search, `LEDGER.tsv`/`LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`. Source audit only; no patches, judge queue items, or public posts were generated.
