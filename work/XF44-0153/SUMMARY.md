# Summary for Lane XF44-0153 (Chunk X44-0153)

- **Chunk**: `X44-0153` (`r44`, class `G`, 637 lines, 19 functions)
  - `xen/drivers/passthrough/amd/iommu_cmd.c:1-391` (15 functions)
  - `xen/drivers/passthrough/amd/iommu_detect.c:1-246` (4 functions)
- **Ledger gate**: `python3 /srv/lanes/xenwave/ledger_check.py X44-0153 LEDGER.tsv` -> `OK X44-0153 rows=19`

## Function Counts

| Category | Count |
|---|---:|
| Functions | 19 |
| clean | 9 |
| lead | 4 |
| unreachable | 6 |
| not-built | 0 |

## `scope.tsv` Reachability Check

- `xen/drivers/passthrough/amd/iommu_detect.c` is classified as `G` in `scope.tsv`, but all 4 functions (`get_iommu_msi_capabilities`, `get_iommu_capabilities`, `get_iommu_features`, `amd_iommu_detect_one_acpi`) are `__init` boot-only code invoked during ACPI IVRS initialization and discarded before any domain starts; the file should be class `BOOT`.
- In `xen/drivers/passthrough/amd/iommu_cmd.c`, `invalidate_iommu_all` and `amd_iommu_flush_all_caches` are reachable only from `enable_iommu()` (`iommu_init.c:917`) at Xen boot and dom0 S3 resume (unreachable by untrusted domains). Conversely, `amd_iommu_flush_intremap` -> `flush_command_buffer` is also reached in hardware interrupt context via `do_IRQ -> ack -> move_native_irq -> set_msi_affinity / set_ioapic_affinity_irq -> iommu_update_ire_from_{msi,apic}`, which `scope.tsv` did not call out explicitly.

## Leads by Confidence

### Active under Qubes OS defaults (`defect: high`, `trigger under Qubes defaults: medium`)
1. **`X44-0153-01`** — `xen/drivers/passthrough/amd/iommu_cmd.c:60` (`flush_command_buffer`): Single `static DEFINE_PER_CPU(uint64_t, poll_slot)` with binary `0`/`1` values is used with IRQs enabled and re-entered on the same pCPU via `do_IRQ -> move_native_irq -> set_msi_affinity / set_ioapic_affinity_irq -> amd_iommu_flush_intremap -> flush_command_buffer`. Allows premature return of outer IOMMU page/IOTLB flushes or inner interrupt-remapping flushes and leaves a stray in-flight `COMPLETION_WAIT` write that poisons subsequent flushes on that pCPU. Present in `r43`, `r44`, and upstream `4.23-unstable`; not in tracker. Also has a parallel variant in Intel VT-d `vtd/qinval.c:153-214` (`queue_invalidate_wait`).

### Requires non-default Xen boot option `ats=1` (`defect: high`, `trigger under Qubes defaults: low`)
2. **`X44-0153-04`** — `xen/drivers/passthrough/amd/iommu_cmd.c:288` (`amd_iommu_flush_iotlb` via `amd_iommu_flush_all_iotlbs:317-322`): Calls `pci_ats_enabled(pdev)` (`ats.h:35-36`, live PCIe extended config walk + `BUG_ON(!pos)`) for every PCI device of domain `d` (and `dom_xen`) without checking `pci_ats_device(pdev)` or cached `pdev->ats.cap_pos`, causing an immediate Xen panic on any non-ATS device or any reset/D3cold ATS device returning `0`/`0xFFFFFFFF`. Present in `r43`, `r44`, and upstream `4.23-unstable`; not in tracker.
3. **`X44-0153-03`** — `xen/drivers/passthrough/amd/iommu_cmd.c:317` (`amd_iommu_flush_all_iotlbs`): Traverses `d->pdev_list` (`for_each_pdev(d, pdev)`) without holding `d->pci_lock` or `pcidevs_lock()`, racing with concurrent device reassignment/deassignment/hot-removal (`list_del` / `free_pdev`) and causing list-poison dereference crash or `struct pci_dev` UAF. Present in `r43`, `r44`, and upstream `4.23-unstable`; not in tracker. Parallel variant in VT-d `vtd/qinval.c:333` (`dev_invalidate_iotlb`).
4. **`X44-0153-02`** — `xen/drivers/passthrough/amd/iommu_cmd.c:213` (`invalidate_iotlb_pages`): Passes `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` (`1`) as the `shift` argument to `set_field_in_reg_u32()` instead of `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT` (`0`), so `(sflag << 1) & 1` is always `0` and every `order=9`, `order=18`, and `INV_IOMMU_ALL_PAGES_ADDRESS` ATS IOTLB flush invalidates only a single wrong 4 KiB page. Fixed later in upstream `4.23-unstable` commit `847d34f232` (2026-10-27), still unfixed in `r44` (4.22.0) and `r43` (4.19.6); already noted as known upstream drift in tracker (`s1b-xen-deep-subsystems-coverage.md:44`, `EXP-U39/covered-clean.md:119`).

### Non-security / out-of-chunk notes
- `iommu_cmd.c:100` (`flush_command_buffer`): warning log divides `(NOW() - start)` (ns) by `10000000` (10 ms) while printing `%lums`.
- Out-of-chunk dom0 S3 resume note: `iommu_init.c:203-204` (`set_iommu_command_buffer_control`) resets hardware HEAD/TAIL to 0 on resume without resetting software `iommu->cmd_buffer.tail`.

## Model Record (from Session Transcript)

- **All steps (source audit, ledger, checklist, duplicate/variant checks, findings, summary)**: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in session transcript; no refusal fallback triggered; no subagents used; no code patches or external posts written).
