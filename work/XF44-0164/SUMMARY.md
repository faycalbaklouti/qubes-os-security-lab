# Summary — XF44-0164 (`X44-0164`, `xen/drivers/passthrough/vtd/iommu.c:1-1485`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 45 |
| `clean` | 21 |
| `lead` | 2 (3 distinct leads) |
| `unreachable` | 22 |
| `not-built` | 0 |

`ledger_check.py X44-0164 LEDGER.tsv`: `OK X44-0164 rows=45`.

## Leads by Confidence

1. **High defect / high trigger under Qubes defaults — `X44-0164-02`** (`xen/drivers/passthrough/vtd/iommu.c:1079`, `__do_iommu_page_fault`): Off-by-one FRCD wrap check (`>` instead of `>=`) against `cap_num_fault_regs(iommu->cap)` (`NFR + 1`) reads/writes 16 bytes past the FRCD array (crossing the `PAGE_SIZE` `ioremap` boundary if `FRO + count*16 == PAGE_SIZE`) and breaks out early on reserved MMIO 0, leaving wrapped faults and `FSTS.PPF` stuck set. Present in `r43` (`1087`) and newest upstream `xen`.
2. **High defect / medium trigger under Qubes defaults — `X44-0164-01`** (`xen/drivers/passthrough/vtd/iommu.c:782`, `queue_free_pt`): `intel_iommu_map_page` (`2175,2184`) and `intel_iommu_unmap_page` (`2259,2266`) release `hd->arch.mapping_lock` before invoking `queue_free_pt()`, while `iommu_free_pgtables()` (`x86/iommu.c:602-616`) relies only on `spin_barrier(&hd->arch.mapping_lock)` before draining `hd->arch.pgtables.list` without `pgtables.lock` and calling `free_domheap_page(pg)`. Reachable from a compromised PV64 stubdom (`XENMEM_populate_physmap` order 9 via `XSM_TARGET`) racing `domain_kill(d)` on non-shared VT-d page tables (`!iommu_use_hap_pt(d)`), with an identical always-non-shared variant on AMD-Vi (`amd/iommu_map.c:379,479,546`). Present in `r43` (`790`) and newest upstream `xen`.
3. **Medium defect / low trigger under Qubes defaults — `X44-0164-03`** (`xen/drivers/passthrough/vtd/iommu.c:1039`, `__do_iommu_page_fault`): Unbounded `while (1)` loop inside softirq tasklet `vtd_fault_tasklet` without iteration cap or softirq yield, relying on `pci_check_disable_device()` clearing `PCI_COMMAND_MASTER` (which `xen-pciback` lets a driver domain re-enable). Currently masked on most Intel hardware by `X44-0164-02` breaking out at `cap_num_fault_regs`; becomes directly triggerable if `X44-0164-02` is fixed without adding a loop bound. Present in `r43` (`1047`) and newest upstream `xen`.

## `scope.tsv` Reachability Check

`scope.tsv` correctly assigns `vtd/iommu.c` to class `G`. For lines `1-1485`, the note accurately covers IOMMU mappings/flushes and DMA/IR fault handling reachable from `sys-net`/`sys-usb`, but overstates pirq/MSI binding, EOI, and MSI-X table writes (not present in `1-1485`) and omits that a PV64 stub domain reaches VT-d page-table map/unmap/free and IOTLB flush paths on its target HVM qube via `XSM_TARGET` `do_memory_op`. Twenty-two of the 45 functions in this chunk are boot-, resume-, or dom0-only (`unreachable` by untrusted domains).

## Model Record

- Source audit, bug-class checklist, duplicate/variant checks, and report drafting (internal audit artifacts only; no submitted code or public prose): `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks).
- `proof-for-publish`: none (source review only).
