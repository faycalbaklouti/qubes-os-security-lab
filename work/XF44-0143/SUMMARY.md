# Summary — XF44-0143 (Chunk X44-0143)

- **Chunk:** `X44-0143` | tree `r44` | class `G` | 227 lines | `xen/arch/x86/include/asm/iommu.h:1-148`; `xen/arch/x86/include/asm/pci.h:1-79`
- **Ledger check:** `OK X44-0143 rows=7` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0143 LEDGER.tsv`)

## Counts

| Metric | Count |
|---|---:|
| Functions | 7 |
| clean | 3 |
| lead | 0 |
| unreachable | 4 |
| not-built | 0 |

- `clean` (3): `iommu_get_ops`, `iommu_sync_cache`, `is_pci_passthrough_enabled`
- `unreachable` (4): `iommu_adjust_irq_affinities`, `iommu_supports_x2apic`, `iommu_disable_x2apic`, `arch_pci_device_physdevop`

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

No leads found. All 7 functions, header macros (`IOMMU_PAGE_*`, `__dfn_to_daddr`/`__daddr_to_dfn`, `iommu_call`/`iommu_vcall`, `CF8_*`), internal structures (`g2m_ioport`, `arch_iommu`, `arch_pci_dev`), and historical XSA sites (`XSA-275`, `XSA-321`, `XSA-378`, `XSA-400`) were checked across `r44`, compared against `r43` and upstream `QubesOS/xen`, and recorded in `LEDGER.tsv`, `CHECKLIST.md`, and `FINDINGS.md`.

## `scope.tsv` reachability note verification

Both files are correctly classed `G`, but the shared `scope.tsv` reachability note (`PCI passthrough to sys-net/sys-usb: ...`) is imprecise for these headers:
- `xen/arch/x86/include/asm/iommu.h`: `iommu_get_ops()` is reachable by any unprivileged HVM, PVH, or PV guest (not only passthrough domains) via `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:2010`), whereas `iommu_supports_x2apic()`, `iommu_adjust_irq_affinities()`, and `iommu_disable_x2apic()` are boot or dom0 ACPI-S3 only.
- `xen/arch/x86/include/asm/pci.h`: `is_pci_passthrough_enabled()` and `arch_pci_device_physdevop()` are only called from `xen/drivers/pci/physdev.c:22,60,77`, which blocks HVM/PVH guests and HVM/PVH driver domains at `xen/arch/x86/hvm/hypercall.c:91`; only PV64 stub domains reach `is_pci_passthrough_enabled()` (before `XSM_PRIV` rejects them), and `arch_pci_device_physdevop()` is short-circuited on x86. The `CF8_*` macros (`asm/pci.h:6-9`) are reached by any HVM/PVH guest performing port `0xcf8`/`0xcfc` I/O (`hvm/ioreq.c`, `hvm/io.c`).

## Models used (from transcripts)

- Source audit — functions 1–2 (`iommu_get_ops`, `iommu_adjust_irq_affinities`, attempt-1): `ai-gateway/gemini/gemini-4-neon` (xhigh, 87 assistant turns) and `ai-gateway/gemini/gemini-4-carbon` (fallback, 27 assistant turns) in `attempt-1/out.jsonl`.
- Source audit — re-verification of functions 1–2, functions 3–7 (`iommu_supports_x2apic`, `iommu_disable_x2apic`, `iommu_sync_cache`, `is_pci_passthrough_enabled`, `arch_pci_device_physdevop`), bug-class pass (`CHECKLIST.md`), XSA history & r43/upstream comparison (`FINDINGS.md`), ledger check, and summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (xhigh, current session transcript).
- Patch / review / public text / proof publishing: none (source-review-only lane, 0 leads, no judge queue items or proof folders).
