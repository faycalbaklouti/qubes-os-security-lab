# Xen 4.19.6-7 (`qubes-vmm-xen` `9a0e6ec`) SR-IOV Virtual Function Audit & EXP-U39 Cross-Check

**Evidence tier:** Source reading of shipped Qubes OS 4.3.2 Xen `4.19.6-7` (`xen-4.19.6-qubes`) plus live nested-bed `xl debug-keys Q` VF assignment/quarantine checks and cross-check against parallel lane `EXP-U39` (in progress at time of writing, patches `0001`–`0011`).

## 1. VF Registration (`PHYSDEVOP_pci_device_add` with `XEN_PCI_DEV_VIRTFN`)
- Linux dom0 (`drivers/xen/pci.c:xen_add_device()`, lines 70-74, 115) intercepts `BUS_NOTIFY_ADD_DEVICE` from `pci_iov_add_virtfn()` and invokes `PHYSDEVOP_pci_device_add` with `XEN_PCI_DEV_VIRTFN` and `physfn.{bus,devfn}`.
- Xen (`xen/drivers/pci/physdev.c:16-55` -> `xen/drivers/passthrough/pci.c:pci_add_device()`, lines 662-842):
  - Enforces `xsm_resource_plug_pci(XSM_PRIV, ...)` (dom0-only under dummy XSM and HVM hypercall gate `is_hardware_domain(currd)`).
  - Looks up `pf_pdev = pci_get_pdev(NULL, seg, physfn.{bus,devfn})`, recursively adding the PF if missing (`pci.c:705-731`).
  - Links `pdev->pf_pdev = pf_pdev`, inherits `is_extfn` from the PF, and adds the VF to `pf_pdev->vf_list` (`pci.c:733-741`).
  - On `PHYSDEVOP_pci_device_remove` (`pci.c:844-901`): removing a PF while `!list_empty(&pdev->vf_list)` marks the PF and all VFs `broken = true` and returns `-EBUSY` (`pci.c:863-883`). Removing a VF unlinks it from `vf_list` in `free_pdev()` (`pci.c:460-461`).
- **PF/VF assignment gap in Xen (`pci.c:1507-1614`, `1742-1785`):**
  - `device_assigned()` and `assign_device()` (`XEN_DOMCTL_assign_device`) check only whether the target `pdev` itself is owned by `hardware_domain`/`dom_io` and not `broken`. Neither `assign_device()` nor `intel_iommu_assign_device()` checks `!list_empty(&pdev->vf_list)` when assigning a PF, nor checks `pdev->pf_pdev->domain == hardware_domain` when assigning a VF. (Dom0 relies on Linux `xen-pciback` + PF driver `pci_disable_sriov()` to prevent concurrent PF+VF assignment; for `xe`, which omits `pci_vfs_assigned()`, unbinding the PF tears down VFs underneath active guests.)

## 2. VF MSI-X Handling (`xen/arch/x86/msi.c` & `xen/drivers/passthrough/msi.c`)
- **VF BAR address calculation (`pci.c:745-786`, `msi.c:681-741`, `msi.c:818-868`):**
  - Because VF hardware BARs are hardwired 0 per SR-IOV spec, Xen sizes and caches the PF's SR-IOV VF BARs into `pf_pdev->physfn.vf_rlen[0..5]` once when the PF is first added (`pci.c:745-786`, gated on `!pdev->physfn.vf_rlen[0]` and `!(ctrl & (VFE | MSE))`).
  - When `msix_capability_init()` maps a VF's MSI-X table/PBA (`msi.c:826-864`), `read_pci_mem_bar()` validates `VFE`, `MSE`, `num_vf`, `offset`, `stride`, `vf < num_vf`, and computes `PF_SRIOV_BAR[bir] + vf * pf_info->vf_rlen[bir]`.
  - **Note on VF Resizable BAR (`VF_REBAR`):** On discrete Intel GPUs (`IS_DGFX(xe)`), `xe_pci_sriov.c:pf_resize_vf_vram_bar()` resizes `VF_LMEM_BAR` (BAR 2) right before `pci_enable_sriov()`. Xen does not refresh `vf_rlen[]` after initial PF add; BAR 0 (MMIO/MSI-X on `xe`) is not resized, so MSI-X table mapping on BAR 0 stays valid, while `vf_rlen[2]` becomes stale if any device ever placed MSI-X in a resized VF BAR.
- **Reset state check (`xen/drivers/passthrough/msi.c:6-19`, `xen/arch/x86/msi.c:1266-1285`):**
  - `pdev_msix_assign()` calls `pci_reset_msix_state(pdev)`, which fails with `-EBUSY` if hardware `PCI_MSIX_FLAGS_MASKALL` is still set (signaling an incomplete reset).
  - `libxl__device_pci_reset()` (`libxl_pci.c:1562-1597`) writes to `pciback/do_flr` or `/sys/bus/pci/devices/<bdf>/reset` (hardware PCIe FLR).

## 3. Per-VF IOMMU Context & Quarantine (`xen/drivers/passthrough/vtd/{dmar.c,iommu.c}`)
- `acpi_find_matched_drhd_unit(pdev)` (`vtd/dmar.c:203-207`) maps a VF to the same VT-d DRHD unit as its PF (`physfn.bus`, `physfn.devfn`).
- `domain_context_mapping()` (`vtd/iommu.c:1698-1783`) installs a **distinct VT-d context entry per VF BDF** (`bus`, `devfn`), binding each VF to its own owning domain's IOMMU page table (or shared EPT when `iommu_hap_pt_share` is active). Thus a VF in guest A cannot DMA into guest B's or dom0's RAM via VT-d, independent of sibling VFs or the PF.
- On deassignment (`pci.c:921-928`), under Qubes default `iommu=quarantine`, Xen moves the VF's context entry to `dom_io` with a per-device `pseudo_domid` and quarantine page table (`intel_iommu_quarantine_init`), isolating residual VF DMA until reassignment.

## 4. Cross-Check with Parallel Lane `EXP-U39` (Xen MSI-X & IOMMU Audit)
Parallel lane `EXP-U39` (in progress on Xen `4.19.6-7`, patches `0001`–`0011`; credited to `EXP-U39`, not finalized on `aws` at time of writing, and not duplicated here) targets Xen MSI-X and VT-d quarantine paths that SR-IOV VFs traverse whenever passed to Qubes HVM+stubdom qubes, because VFs rely on MSI-X and repeated assign/deassign cycles:
- `EXP-U39` Patch `0001` (H3/C1): RCU UAF between guest MMIO writes to VF MSI-X table (`msixtbl_addr_to_desc` / `msixtbl_write`) and `free_msi_entry`.
- `EXP-U39` Patch `0002` (C2): MSI/MSI-X mode switch while vectors are mapped.
- `EXP-U39` Patch `0006` (C6): `msixtbl_pt_register` MSI-X capability validation & refcnt balance on unbind.
- `EXP-U39` Patch `0007` (C7): `intel_iommu_quarantine_init()` (`vtd/iommu.c:3199-3203`) calls `clear_domain_page(pdev->arch.leaf_mfn)` on reuse when `pgd_maddr != 0` even with `scratch_page=false` (clears MFN 0 if a device has an RMRR region so `quarantine_teardown` was skipped).
- `EXP-U39` Patch `0009` (C9): `msix_capability_init()` (`msi.c:867`) omits `* sizeof(unsigned long)` on `BITS_TO_LONGS(msix->nr_entries)` when protecting PBA pages in `mmio_ro_ranges` (affects VFs with >64 MSI-X vectors).
- `EXP-U39` Patch `0010` (C10): Stale `msixtbl_entry` entries remaining after device deassign (relevant on VF reuse between qubes).
- `EXP-U39` Patch `0011` (F1): `host_maskall` leak on failed `msix_capability_init()` blocks subsequent quarantine/reassignment with `-EBUSY` (`-16`) from `pci_reset_msix_state()`.
