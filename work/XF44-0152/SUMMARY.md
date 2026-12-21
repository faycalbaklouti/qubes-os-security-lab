# Summary — XF44-0152 (Chunk X44-0152)

Chunk: `X44-0152` | Tree: `r44` | File: `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 37 |
| `clean` | 0 |
| `lead` | 2 |
| `unreachable` | 35 |
| `not-built` | 0 |

`ledger_check.py X44-0152 LEDGER.tsv`: `OK X44-0152 rows=37`.

## Reachability Note Correction (`scope.tsv`)

`scope.tsv` lists `xen/drivers/passthrough/amd/iommu_acpi.c` as class `G` with a runtime PCI passthrough/MSI/DMA reachability note. In `r44`, `xen/drivers/passthrough/amd/Makefile:5` builds this file as `obj-bin-y += iommu_acpi.init.o` (`-DINIT_SECTIONS_ONLY`), so all 37 functions and file-scope data are placed in `.init.*` sections and freed at the end of Xen boot before dom0 or any guest runs. All four external symbols (`amd_iommu_detect_acpi`, `amd_iommu_get_ivrs_dev_entries`, `amd_iommu_update_ivrs_mapping_acpi`, `amd_iommu_get_supported_ivhd_type`) are `__init` and called only from `__init` boot routines (`acpi_ivrs_init`, `amd_iommu_prepare`), and all three `custom_param()` callbacks run only during early Xen boot command-line parsing. Direct reachability is therefore class `BOOT` (35 functions marked `unreachable`), though boot-time IVMD misparsing still affects runtime IOMMU enforcement for dom0 and passthrough driver domains (`X44-0152-01`).

## Leads by Confidence

### High defect confidence, low trigger likelihood under Qubes defaults

1. **`X44-0152-01`** (`xen/drivers/passthrough/amd/iommu_acpi.c:417`, `parse_ivmd_block`) — `defect: high`, `trigger under Qubes defaults: low`
   - Lines 417-418 swap `ACPI_IVMD_READ` (bit 1, IR) into `iw` and `ACPI_IVMD_WRITE` (bit 2, IW) into `ir`, causing firmware-declared read-only IVMD unity regions to be mapped write-only (`pte.iw=1, pte.ir=0`) and write-only regions to be mapped read-only (`pte.ir=1, pte.iw=0`) in AMD IOMMU page tables for dom0 and passthrough driver domains (`sys-net`/`sys-usb`).
   - Present identically in `r44` (Xen 4.22.0-1) and `r43` (Xen 4.19.6-9). Already fixed upstream in Xen 4.23-unstable (`db85cf0d08a3`, 2026-10-20, `"xen/amd/iommu: Don't swap the IVMD read and write permissions"`), not yet backported to Qubes r44 or r43.
   - Trigger requires an AMD host whose firmware ACPI IVRS table specifies a unity-mapped IVMD region with asymmetric permissions (RO-only or WO-only) covering a passed-through device; symmetric RW IVMD entries are unaffected.

2. **`X44-0152-02`** (`xen/drivers/passthrough/amd/iommu_acpi.c:1129`, `parse_ivrs_table`) — `defect: high`, `trigger under Qubes defaults: low`
   - When an active MADT IO-APIC is missing from the ACPI IVRS table, `ioapic_id_to_index()` returns sentinel `MAX_IO_APICS`. If `!amd_iommu_perdev_intremap`, the `if ( idx == MAX_IO_APICS )` branch logs an error without returning or continuing, causing an out-of-bounds read at lines 1138 and 1141 and an out-of-bounds heap-pointer write at line 1144 to `ioapic_sbdf[MAX_IO_APICS]` (corrupting `.bss` past `struct ioapic_sbdf ioapic_sbdf[MAX_IO_APICS]`).
   - Present in `r44`, `r43`, and still unfixed upstream in Xen 4.23-unstable (`dev-qubes`).
   - Boot-only bug, not a security issue under the threat model: unreachable by guests, stubdoms, or driver domains, and gated behind non-default `iommu=no-amd-iommu-perdev-intremap` (Qubes default `amd_iommu_perdev_intremap = true`) plus an incomplete firmware IVRS table.

## Model Record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0152--/2026-12-21T02-53-26-551Z_01a29684-aa97-7cd3-8043-3f47be41073b.jsonl`
- Source review, caller/input tracing, bug-class checklist, duplicate/r43/variant checks, and report drafting (all steps): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant messages; no refusal fallbacks).
- No fix code, patches, or public/user-facing prose were written or submitted (internal defensive source-review deliverables only).
