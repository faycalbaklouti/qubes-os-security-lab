# Summary — XF44-0171 (`X44-0171`, `xen/drivers/pci/pci.c:1-204`, tree `r44`)

## Counts
- Functions reviewed: 8
- Clean: 2 (`pci_find_cap_offset`, `pci_intx`)
- Lead: 0
- Unreachable: 6 (`pci_find_next_cap_ttl`, `pci_find_next_cap`, `pci_find_ext_capability`, `pci_find_next_ext_capability`, `parse_pci`, `parse_pci_seg`)
- Not-built: 0

## Leads by confidence
- None (0 leads).

## Scope note cross-check (`scope.tsv`)
`scope.tsv` lists `xen/drivers/pci/pci.c` as class `G` with the generic G08 note ("PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device").
- **Where the note is inaccurate:** `xen/drivers/pci/pci.c` does not implement IOMMU mappings/fault handling, EOI, MSI-X table writes, or interrupt delivery; it contains PCI capability list walkers, a `PCI_COMMAND` INTx toggle helper, and `__init` boot command-line BDF parsers.
- **Why class `G` still holds:** Two functions are reachable by a PV stub domain (`sys-net-dm` / `sys-usb-dm`, `XSM_DM_PRIV`) on pirq/MSI paths:
  1. `pci_find_cap_offset()` via `PHYSDEVOP_map_pirq` / `XEN_DOMCTL_bind_pt_irq` -> `iommu_update_ire_from_msi` -> `msi_msg_to_remap_entry` -> `set_msi_source_id` -> `pdev_type` (Intel VT-d, legacy PCI device behind an upstream bridge);
  2. `pci_intx()` via `PHYSDEVOP_unmap_pirq` / `PHYSDEVOP_map_pirq` error or MSI->MSI-X switch paths -> `__pci_disable_msi` when `IRQ_GUEST` is clear.
- The other six functions are unreachable by any guest, stub domain, or driver domain under Qubes OS defaults: `pci_find_next_cap` has zero callers in `r44`; `pci_find_next_cap_ttl` is called only by PVH-dom0 vPCI (`emulation_flags_ok` in `xen/arch/x86/domain.c:775-794` forbids `X86_EMU_VPCI` for all domUs, and Qubes runs PV dom0); `pci_find_ext_capability` and `pci_find_next_ext_capability` are called only by dom0/boot paths (`XSM_PRIV` / `is_hardware_domain`) or behind `ats_enabled` (`false` by default); `parse_pci` and `parse_pci_seg` are `__init` boot-cmdline parsers freed after boot.

## Tree and upstream comparison
- `r44` (`xen/drivers/pci/pci.c`) is byte-for-byte identical to latest upstream `QubesOS/xen` `HEAD` (`/srv/qubes-lab/repos/xen`).
- `r43` differs in 4 functions (`pci_find_cap_offset` comment only; `pci_find_next_cap_ttl` lacked the `!n` wildcard return; `pci_find_ext_capability` and `pci_find_next_ext_capability` took `pci_sbdf_t` instead of `const struct pci_dev *pdev` and lacked the `!pdev->ext_cfg` early return added by `b1543cf575`). None of those differences introduce a guest-triggerable defect in `r44`.
- `XSA-59` (`d061d200eb92`) touched `pci.c` only to add `pci_find_next_ext_capability()` for `vtd/quirks.c`; no XSA-59-class defect remains here.

## Ledger gate
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0171 LEDGER.tsv`: `OK X44-0171 rows=8`

## Model record
- Source audit, caller tracing, bug-class pass, XSA/upstream check, and deliverable notes: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, verified from session transcript; no refusal fallbacks occurred; no fix code or submitted prose written).
