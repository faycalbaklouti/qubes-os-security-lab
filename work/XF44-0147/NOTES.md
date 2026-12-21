# XF44-0147 Lane Notes

skills loaded: clear-human-communication 2026-12-21T02:41:02Z
model: ai-gateway/gemini/gemini-4-carbon (fallback from ai-gateway/gemini/gemini-4-neon)

## Lead notes so far
1. `memory_decoded` (msi.c:131-142): For SR-IOV VFs (`dev->info.is_virtfn`), checks PF `PCI_COMMAND & PCI_COMMAND_MEMORY` instead of PF SR-IOV Control `PCI_SRIOV_CTRL_VFE | PCI_SRIOV_CTRL_MSE` (contrast `read_pci_mem_bar` at msi.c:680-687).
2. `msi_set_mask_bit` (msi.c:315-386): Holds only per-vector `desc->lock`, with no per-device lock (`pdev` / `pdev->msix`):
   - Multi-MSI (`PCI_CAP_ID_MSI`, lines 332-335): unsynchronized 32-bit RMW on shared `entry->msi.mpos` across sibling `irq_desc`s can clobber `host_masked` hardware bit.
   - MSI-X (`PCI_CAP_ID_MSIX`, lines 339-377): when `!(control & PCI_MSIX_FLAGS_ENABLE)`, concurrent calls on two vectors of the same `pdev` (e.g. two HVM vCPUs in `msixtbl_write` -> `guest_mask_msi_irq`) race on `pdev->msix->host_maskall`, `MSIX_CHECK_WARN` fields, and `msix_control_reg`, able to permanently latch `host_maskall = 1` / `PCI_MSIX_FLAGS_MASKALL` or leave `PCI_MSIX_FLAGS_ENABLE` set in hardware when `memory_decoded(pdev)` is false. Also check `pci_msi_conf_write_intercept` interaction at line 1270.
