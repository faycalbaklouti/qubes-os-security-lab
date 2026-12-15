# EXP-U32 source review (buses QEMU can't emulate, and what decides dom0's drivers)

Versions read: `qubes-core-admin-linux` main `27643ac15de4f4164ddbf8f77c8b0e170a636fe9`, `qubes-linux-kernel` main
`3510738e4f4bc461c07c8a6dc194664f575939ab`, `qubes-mgmt-salt-dom0-virtual-machines` `e0836d5424d984fa4e3ba69509889efd44bb7dfe`,
`qubes-mgmt-salt-base` `1e7a3401260365e2943b072875a7d4ef9e3d8252`, dracut-ng tag `103` (dom0 has `dracut-103-4.fc41`),
Linux tag `v6.18` (dom0 runs `6.18.64-1.qubes.fc41`). The running kernel's `/boot/config-6.18.64-1.qubes.fc41.x86_64`
was read in the lab and agrees with the repo.

## Which PCI devices dom0 drives

- `dracut/modules.d/90qubes-pciback/qubes-pciback.sh:40-52` (cmdline hook 02, before udev coldplug): with
  `rd.qubes.hide_all_usb` it binds every device whose class matches `0(2|c03)` to `pciback`, otherwise only `02`.
  So network (02xx) and USB controllers (0c03xx, which includes USB4 host interfaces 0c0340) are hidden.
  SD host controllers (0805), Realtek/Genesys readers that report class ff00, FireWire OHCI (0c0010), CardBus
  bridges (0607) and Thunderbolt 3 NHIs (0880) keep their dom0 drivers.
- The hook runs only at boot, in the initramfs. A device that appears later is never checked against the list.
- `qvm/sys-usb.sls:21,62` gives sys-usb the `pci_usb_devs` grain (`_grains/pci_devs.py:22`, class `0c03` only).
  Nothing assigns card readers, FireWire or Thunderbolt controllers to any qube.

## PCIe hotplug

- `config-qubes:71` `# CONFIG_HOTPLUG_PCI is not set` overrides `config-base:2309,2344-2349` (pciehp, acpiphp, shpchp).
  Native PCIe and ACPI hot-add events are therefore ignored by dom0 (qubes-issues#1673, closed; #6620 open).
- No Qubes code writes `/sys/bus/pci/rescan` or calls a PCI rescan (searched all `qubes-*` repos).

## CardBus (PC Card)

- `config-base:2410,2413,2418`: `CONFIG_PCCARD=y`, `CONFIG_CARDBUS=y`, `CONFIG_YENTA=m`, not overridden.
- Linux `drivers/pcmcia/cardbus.c:66-92`: `cb_alloc()` calls `pci_scan_slot()` and `pci_bus_add_devices()` when a
  card is inserted, independent of `CONFIG_HOTPLUG_PCI`. A CardBus card inserted while dom0 runs is enumerated and
  gets a dom0 driver.
- Practical reach: CardBus slots are on laptops from before EPT/VT-d were common, which can't run Qubes 4.x;
  a desktop with a PCI CardBus adapter would be affected. Not shown live (QEMU has no CardBus bridge).

## FireWire (IEEE 1394)

- `config-base:3204,3210,3212-3214`: `CONFIG_FIREWIRE=m`, `CONFIG_FIREWIRE_OHCI=m`, `CONFIG_FIREWIRE_SBP2=m`,
  `CONFIG_FIREWIRE_NET=m`, `CONFIG_FIREWIRE_NOSY=m`.
- OHCI controllers (class 0c0010) are not hidden by `qubes-pciback.sh`, so `firewire-ohci` binds in dom0.
- Linux `drivers/firewire/ohci.c:393-395`: `remote_dma` defaults to N ("Enable unfiltered remote DMA"), so a
  remote node gets no physical DMA by default.
- But `drivers/firewire/sbp2.c:1147,1199` call `fw_device_enable_phys_dma()` (`core-device.c:263`) for every node
  that presents an SBP-2 unit directory, which `ohci_enable_phys_dma()` (`ohci.c:2510`) turns into a physical
  request filter bit for that node. A device that claims to be SBP-2 storage gets the module autoloaded (modalias
  match on the unit directory) and then physical DMA through a dom0-owned controller.
- Under Xen the controller's DMA is limited by the IOMMU to dom0's own mapping, which is enough to take over dom0.
- This is qubes-issues#2454 (open, `P: major`, security). Not shown live (QEMU has no FireWire controller).

## Thunderbolt and USB4

- `CONFIG_USB4=m` (thunderbolt driver), `CONFIG_USB4_NET=m` (`config-base:4249`).
- USB4 host interfaces report class 0c0340, which `0(2|c03)` matches, so with `rd.qubes.hide_all_usb` they go to
  pciback and the thunderbolt driver never binds in dom0. Thunderbolt 3 NHIs report class 0880 and stay in dom0.
- Devices tunnelled after boot need PCIe hotplug in the tunnel's downstream ports, which dom0 lacks, so they are
  not enumerated. A device attached before boot is enumerated by the firmware and dom0's boot-time scan and gets a
  dom0 driver unless its class is 02 or 0c03 (qubes-issues#6620 comments, #4353).
- Not shown live (QEMU has no Thunderbolt controller).

## dracut: when the SD stack is packed into the initramfs

- Fedora `01-dist.conf`: `hostonly="yes"`, `hostonly_cmdline="no"`.
- dracut 103 `modules.d/90kernel-modules/module-setup.sh:5,35`: block drivers are chosen by symbol
  (`_blockfuncs` includes `mmc_add_host|sdhci_add_host|blk_mq_alloc_disk`) with `dracut_instmods -o -s ... "=drivers"`.
- `src/install/dracut-install.c:1852-1853`: in hostonly mode a module that is not loaded at build time is skipped
  (`"dracut_install '%s' not hostonly"`).
- So the controller drivers (`sdhci-pci`, `sdhci`, `cqhci`, `mmc_core`) are packed whenever the reader is present, and
  `mmc_block` is packed whenever a card was used since boot and the initramfs is rebuilt (kernel update, `dracut -f`).
  Lab check: a scratch `dracut` with the reader present and no card used packed the controller drivers but not
  `mmc_block` (`01-dracut-before-card/dracut-before-card.txt`).
- A no-hostonly image (generic or UKI builds) packs all of them.
