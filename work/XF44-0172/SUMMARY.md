# Summary: XF44-0172 (Chunk X44-0172)

- Chunk: `X44-0172` (`r44`, class `G`, 1,050 lines across `xen/include/xen/iommu.h:1-531`, `xen/include/xen/irq.h:1-212`, `xen/include/xen/pci.h:1-307`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0172 LEDGER.tsv` -> `OK X44-0172 rows=22`

## Function Counts

| Category | Count |
|---|---:|
| functions | 22 |
| clean | 8 |
| lead | 0 |
| unreachable | 1 |
| not-built | 13 |

## Leads by Confidence

- high: 0
- medium: 0
- low: 0
- unknown: 0

No guest-, stub-domain-, or driver-domain-triggerable defects were found in chunk `X44-0172`.

## Reachability & Non-Lead Notes

- `scope.tsv` class `G` is accurate for all three headers, though 10/15 functions in `iommu.h` and 4/5 functions in `pci.h` are either `__init` boot-only (`clear_iommu_hap_pt_share`) or not built under Qubes `r44` config, while `irq.h`'s inline functions (`get_irq_regs`/`set_irq_regs`) run on all host hardware IRQs via `do_IRQ()` and its `pirq_info`/`pirq_field` macros are also reached by non-passthrough HVM/PVH guests and stub domains. `pcidevs_lock()` is also reached before XSM checks by any guest invoking `PHYSDEVOP_restore_msi`/`PHYSDEVOP_restore_msi_ext`.
- Recorded two non-lead notes in `FINDINGS.md` and `CHECKLIST.md`: (1) an out-of-chunk latent mismatch where `xen/drivers/passthrough/iommu.c:424-425` passes `flags | IOMMUF_order(order)` to `struct iommu_ops::unmap_page(..., unsigned int order, ...)` (`iommu.h:349-351`), currently dead because no caller in `r44` or `dev-qubes` passes `IOMMUF_preempt` to `iommu_unmap()`; (2) signed left-shift of `((s) & 0xffff) << 16` in `PCI_SBDF4_`/`PCI_SBDF2_` (`pci.h:35-39`) when `s >= 0x8000` (harmless under GCC x86_64 release builds with `CONFIG_UBSAN` off).

## Models Used

- Model (from session transcript / environment `PI_PROVIDER` + `PI_MODEL`): `ai-gateway/gemini/gemini-4-neon` (all steps: source reading, caller/XSA analysis, ledger recording, bug-class checklist, summary; no refusal fallbacks occurred).
