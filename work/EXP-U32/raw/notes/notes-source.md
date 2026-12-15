# EXP-U32 source notes (collected 14 Dec 2026, before the live runs)

Repos on aws (`/srv/qubes-lab/repos`, fetched every 6 h):
- `qubes-core-admin-linux` main `27643ac15de4f4164ddbf8f77c8b0e170a636fe9` (2026-11-09)
- `qubes-linux-kernel` main `3510738e4f4bc461c07c8a6dc194664f575939ab` (2026-11-30)
- `qubes-mgmt-salt-base` `1e7a3401260365e2943b072875a7d4ef9e3d8252`, `qubes-mgmt-salt-dom0-virtual-machines` `e0836d5424d984fa4e3ba69509889efd44bb7dfe`
- dracut 103 (dracut-ng tag `103`), Linux v6.18 (torvalds tag) for the driver code

## What decides which PCI devices dom0 drives

- `dracut/modules.d/90qubes-pciback/qubes-pciback.sh:40-52`: with `rd.qubes.hide_all_usb` the class regex is `0(2|c03)`;
  otherwise `02`. Only network (`02xx`) and USB (`0c03xx`, which also matches USB4 host interfaces `0c0340`) controllers
  are moved to `pciback` before udev coldplug. SD host controllers (`0805`), Realtek/O2 card readers that report
  class `ff00`, FireWire OHCI (`0c0010`), CardBus bridges (`0607`) and Thunderbolt 3 NHIs (`0880`) keep their dom0 driver.
- `qubes-mgmt-salt-base/_grains/pci_devs.py:20-24` and `qvm/sys-usb.sls:21,62`: the installer gives sys-usb exactly the
  `0c03` devices. Nothing assigns card readers anywhere.
- `rd.qubes.hide_pci=` lets a user hide more devices by hand (repeated-option bug: our `qubes-core-admin-linux#251`).

## Kernel configuration (Qubes overlay on Fedora's base)

- `config-qubes:71` `# CONFIG_HOTPLUG_PCI is not set` (since R3.2, qubes-issues#1673). pciehp, acpiphp and shpchp are not built,
  so native PCIe and ACPI hot-add are ignored by dom0 (qubes-issues#6620 tracks re-enabling it).
- Still built (from `config-base`, not overridden): `CONFIG_PCCARD=y`, `CONFIG_CARDBUS=y`, `CONFIG_YENTA=m`. CardBus enumerates
  inserted cards itself: `drivers/pcmcia/cardbus.c` `cb_alloc()` calls `pci_scan_slot()` and `pci_bus_add_devices()`,
  independent of `CONFIG_HOTPLUG_PCI`.
- `CONFIG_FIREWIRE=m`, `CONFIG_FIREWIRE_OHCI=m`, `CONFIG_FIREWIRE_SBP2=m`, `CONFIG_FIREWIRE_NET=m`, `CONFIG_FIREWIRE_NOSY=m`.
  `firewire-ohci` keeps unfiltered remote DMA off (`remote_dma` default N, `ohci.c`), but `sbp2_probe()` calls
  `fw_device_enable_phys_dma()` (`sbp2.c`), which sets the PhyReqFilter bit for that node (`ohci_enable_phys_dma()`).
  A device that presents an SBP-2 unit directory therefore gets physical DMA through a dom0-owned controller.
- `CONFIG_USB4=m` (thunderbolt driver), `CONFIG_MMC=m`, `CONFIG_MMC_BLOCK=m`, `CONFIG_MMC_SDHCI_PCI=m`,
  `CONFIG_MISC_RTSX_PCI=m`, `CONFIG_MMC_REALTEK_PCI=m`, `CONFIG_BLK_DEV_NVME=m`, `CONFIG_USB_STORAGE=m`.
- No Qubes code triggers a PCI rescan (`grep -r 'pci/rescan|pci_rescan_bus'` over all `qubes-*` repos: no hits);
  `0001-asus-wmi-without-pci-hotplug.patch` compiles asus-wmi's rfkill rescan path out together with HOTPLUG_PCI.

## dracut: which drivers end up in the initramfs

- Fedora's `01-dist.conf`: `hostonly="yes"`, `hostonly_cmdline="no"`. Qubes adds `qubes-udev` (udev ignore rules) and
  `extra-modules`; `90qubes-pciback` is a `cmdline` hook (runs before udev coldplug).
- dracut 103 `modules.d/90kernel-modules/module-setup.sh`: `install_block_modules` runs
  `dracut_instmods -o -s "${_blockfuncs}" "=drivers"` with `_blockfuncs` containing `mmc_add_host|sdhci_add_host|blk_mq_alloc_disk`.
  In hostonly mode dracut-install skips modules that are not loaded at build time (`dracut-install.c`:
  `if (arg_hostonly && !check_hashmap(modules_loaded, name)) ... not hostonly`). So the SD stack is packed exactly when
  its modules are loaded while the initramfs is rebuilt. `mmc_block` is loaded only after a card was detected.
- `instmods yenta_socket ... firewire-ohci ...` is subject to the same filter (packed if loaded).
- `modules.d/90lvm/64-lvm.rules` runs `lvm_scan` for every block device with `ID_FS_TYPE=LVM2_member`; `lvm_scan.sh` runs
  `lvm lvchange --yes -K -ay --sysinit qubes_dom0/root` (from `rd.lvm.lv=`) against a filter built from every PV udev saw.
  The dom0 initramfs has no `/etc/lvm/devices/system.devices` (qubes-issues#11407, our `qubes-core-admin-linux#255`).

## Upstream reports (all open unless noted, checked 14 Dec 2026 06:40 UTC)

| Report | Topic | State |
|---|---|---|
| qubes-issues#2055 | Assign memory card readers to USB qube by default | open, `P: default`, last comment 2026-10-30 (Nitropad V56: O2 Micro `0805` reader on `sdhci-pci` in dom0) |
| qubes-issues#7886 | Don't load PCI drivers in dom0 for devices assigned to sys-usb | open, `P: default` |
| qubes-issues#2454 | Include all DMA-vulnerable controllers (FireWire, Thunderbolt, ...) in sys-usb | open, `P: major`, `security` |
| qubes-issues#4353 | Support assigning Thunderbolt ports to VMs | open |
| qubes-issues#6620 | Enable PCIe hotplug in dom0 | open, `P: major`, waiting for upstream |
| qubes-issues#1673 | Blacklist PCI hotplug modules | closed (CONFIG_HOTPLUG_PCI disabled in R3.2) |
| qubes-issues#11407 + qubes-core-admin-linux#255 | initramfs LVM ignores the devices file (ours) | open; marmarek 13 Dec: no-hostonly (UKI) must also be covered; lane REV-255-UKI working on it |
