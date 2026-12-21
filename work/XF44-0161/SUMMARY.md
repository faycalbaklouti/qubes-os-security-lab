# Summary: XF44-0161 (`xen/drivers/passthrough/pci.c:1486-1951`)

## Counts

- Chunk: `X44-0161` (`r44`, class `G`, 466 lines)
- Functions reviewed: 11
- `clean`: 0
- `lead`: 1 (`iommu_do_pci_domctl`)
- `unreachable`: 10 (`iommu_add_device`, `iommu_enable_device`, `iommu_remove_device`, `device_assigned`, `assign_device`, `iommu_get_device_group`, `iommu_dev_iotlb_flush_timeout`, `iterate_all`, `pci_iterate_devices`, `pci_segment_iterate`)
- `not-built`: 0

## Leads by Confidence

- **Medium defect / high trigger under Qubes defaults (duplicate):**
  - `X44-0161-01` | `xen/drivers/passthrough/pci.c:1776` (`iommu_do_pci_domctl`) — `XEN_DOMCTL_get_device_group` runs `iommu_do_domctl()`'s `is_iommu_enabled(d)` check (`xen/drivers/passthrough/iommu.c:634`, returning `-EOPNOTSUPP`) before `xsm_get_device_group(XSM_PRIV, ...)` at `pci.c:1776` (`-EPERM`), letting any unprivileged PVH, HVM, stub, or driver domain probe running non-IOMMU domids and per-domain IOMMU status. Introduced by XSA-492 (`471b377747`); also present in `r43` and newest upstream `dev-qubes` (`119f9b8f47`). Duplicate of `/srv/qubes-lab/tracker/work/XF44-0018/FINDINGS.md` and `/srv/qubes-lab/tracker/work/XV-001B/VARIANTS.md` (`V-001B-01`).

## Non-Security / Dead-Code Notes

- `iommu_dev_iotlb_flush_timeout` (`pci.c:1734-1756`) calls `disable_ats_device(pdev)` (`list_del(&pdev->ats.list)`) before `d != pdev->domain` and without checking `pdev->broken`, but its sole caller (`vtd/qinval.c:241`) requires `queue_invalidate_wait()` to return `-ETIMEDOUT`, which it never returns after XSA-373 (`7c893abc4e`); `ats_enabled` is also `false` by default.
- `assign_device` (`pci.c:1648-1670`) does not roll back IOMMU assignment if `vpci_assign_device()` fails when `phantom_stride == 0`, and does not restore `vpci_deassign_device()` on failure (dom0-only; vPCI unused on Qubes PV dom0 and HVM stubdom guests).

## `scope.tsv` Reachability Check

- `scope.tsv` describes `pci.c` reachability in terms of `sys-net`/`sys-usb` PCI passthrough and stub-domain pirq/MSI/MSI-X paths. For lines 1486-1951 specifically, 10 of 11 functions are dom0-only, host-shutdown-only, or dead code, while `iommu_do_pci_domctl` (`pci.c:1758`) is reachable from **any unprivileged qube** (PVH, HVM, PV64 stubdom, or driver domain) via `HYPERVISOR_domctl(XEN_DOMCTL_get_device_group)` — broader than `scope.tsv` states.

## Model Record

- Source review, bug-class analysis, duplicate/variant checks, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No subagents or fallback models were used.
