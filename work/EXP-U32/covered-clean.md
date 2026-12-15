# EXP-U32 covered-clean: what held up

Environment unless noted: private nested Qubes OS 4.3.2 lab `u32` on aws4 (KSM on at L0), boot script
`raw/bin/boot-u32.sh` (the shared `boot-lab.sh` plus an emulated `sdhci-pci` SD reader and four spare
`pcie-root-port`s). dom0: kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6, `qubes-core-dom0-linux-4.3.26-1.fc41`,
`lvm2-2.03.25-4.fc41`, `systemd-256.17-1.fc41`, `udisks2-2.10.2-1.fc41`, `gvfs-1.56.1-1.fc41`, `mdadm-4.3-4.fc41`,
`dracut-103-4.fc41`, `usbguard-1.1.3-2.fc41`; no Thunar/thunar-volman installed. Source: `qubes-core-admin-linux`
main `f2120f6`, `qubes-linux-kernel` main `3510738`, `qubes-linux-utils` main `a760ba7`,
`qubes-mgmt-salt-dom0-virtual-machines` `e0836d5`, `qubes-mgmt-salt-base` `1e7a340`, dracut-ng `103`, Linux `v6.18`.

## SD card reader, card inserted while dom0 runs

| Surface | Result | Why it holds | Evidence |
|---|---|---|---|
| LVM in the running dom0 vs a card PV (VG `qubes_dom0` or any other name) | nothing activated; `pvs` doesn't list the card | `/etc/lvm/devices/system.devices` lists only the dom0 LUKS mapping (`IDTYPE=crypt_uuid`); `pvscan` logs `/dev/mmcblk0 excluded: device is not in devices file` | `raw/ev/1007-c04-lvm-vg-qubes_dom0`, `raw/ev/1008-c05-lvm-vg-other` |
| Automount of card file systems | nothing mounted in any run | no automounter in dom0 (no Thunar volume manager); gvfs reports `should_automount=0`; xfdesktop doesn't mount; only Qubes' "Device available" notification appears | all `observe.txt` (`gio mount -li`, `findmnt`), screen dumps `raw/shots/*-a-inserted-30s.png` |
| dom0's mounts and swap when a card clones dom0's `/boot`, root or LUKS UUID | `/`, `/boot` and swap stayed on the real devices; `boot.mount` stayed `What=/dev/sda2`; links went back after removal | mounts are resolved at boot; nothing remounts on a link change | `raw/ev/1010-c02-ext4-dom0-uuid-clones`, `raw/ev/1012-c07-luks-dom0-uuid` |
| LUKS cards in the running dom0 (own UUID, or dom0's LUKS UUID) | no unlock attempt, no passphrase prompt | crypttab units are not re-run for a new device; udisks only reads the header | `raw/ev/1012-c07-luks-dom0-uuid`, `raw/ev/1013-c08-luks-other` |
| Card removal | no leftover dm or LVM state | (the md array is the exception, finding 02) | all `after-removal.txt` |
| 120-partition GPT | kernel created all 120 partitions, no kernel errors | (udev cost is finding 03) | `raw/ev/1022-c01-gpt-120-partitions` |
| Normal use of the reader | `qvm-block attach` to a qube, mount, write, read, detach: `QUBE_RW_OK` | | `raw/host/normaluse-stock2/run.txt` |

## Kernel update with a card in the reader

| Surface | Result | Why it holds | Evidence |
|---|---|---|---|
| GRUB menu | no entry for the card; `grub.cfg` content unchanged (same sha256 `b883027e...` before and after `kernel-install add`) | `GRUB_DISABLE_OS_PROBER="true"`; the `30_os-prober` section stays empty | `raw/host/boot-stock2/kernel-update.txt` |
| Programs opening the card during the update | none of the watched programs opened the card nodes (audit watch on `mmcblk0*`) | dracut's hostonly scan looks at the devices dom0's root needs | `raw/host/boot-stock2/kernel-update.txt` |
| SD drivers in the initramfs | the installer-built initramfs had no MMC modules; after a card was used, the next rebuild packed all six (`mmc_block`, `mmc_core`, `sdhci`, `sdhci-pci`, `sdhci-uhs2`, `cqhci`) | hostonly dracut packs loaded modules (`dracut-install.c:1852`, `90kernel-modules/module-setup.sh:5,35`); a scratch build with the reader but no card used packed the controller drivers without `mmc_block` | `raw/host/boot-stock2/kernel-update.txt`, `raw/ev/01-dracut-before-card` |

This is the precondition of finding 01, not a defect by itself.

## PCIe hot-add (QMP `device_add` on spare `pcie-root-port`s)

Run `raw/host/hotadd-stock/` (dom0 boot_id `507afb76-...`, script `raw/bin/hotadd.sh`). QEMU added an e1000e NIC,
an NVMe disk (a copy of the c04 `qubes_dom0` LVM card), a qemu-xhci controller with a USB stick (a copy of the c03
vfat/exFAT/Btrfs card) and a second `sdhci-pci` reader on root ports 1-4 (`2-qmp-hotadd.txt`: every
`device_add` returned `{}`; `3-qemu-sees.txt`: devices on buses 1-4).

| Surface | Result | Why it holds |
|---|---|---|
| dom0 enumeration of hot-added PCIe devices | none: `lspci` count unchanged (13), no new interface, block device, USB bus or kernel message a minute later (`4-dom0-after-hotadd.txt`) | `config-qubes:71` `# CONFIG_HOTPLUG_PCI is not set`: no pciehp/acpiphp to act on the slot events; no Qubes code rescans the bus |

Control, not an attack path: root in dom0 ran `echo 1 > /sys/bus/pci/rescan`. All four devices then got dom0
drivers (`e1000e` with `eth0` in dom0, `nvme` with `nvme0n1`, `xhci_hcd` with the USB stick as `sdb` and its three
partitions, `sdhci-pci`); Xen logged `PCI add device 0000:01:00.0` and so on; usbguard was inactive
(`5-dom0-after-rescan.txt`). `qubes-pciback.sh` hides devices only at boot, so any later enumeration (a rescan, the
CardBus path above, or PCIe hotplug if it is re-enabled as discussed in qubes-issues#6620) gives the new device a
dom0 driver unless the hotplug work also covers it. This is design input for #6620, not a finding: only root can
trigger it on R4.3.2.

## FireWire, Thunderbolt/USB4, CardBus (source only; QEMU emulates none of these controllers)

| Bus (PCI class) | Hidden from dom0 at boot? | What a device plugged in while dom0 runs gets | Tracked in |
|---|---|---|---|
| USB4 host interface (0c0340) | yes, with `rd.qubes.hide_all_usb`: `qubes-pciback.sh:42` matches the `0c03` prefix | controller in pciback, thunderbolt driver never binds in dom0 | - |
| Thunderbolt 3 NHI (0880) | no | tunnelled PCIe devices need hotplug in the tunnel's downstream ports, which dom0's kernel doesn't have (`config-qubes:71` `# CONFIG_HOTPLUG_PCI is not set`), so devices plugged in after boot are not enumerated. A dock connected before power-on is enumerated at boot; its USB and network controllers are hidden by class, other functions get dom0 drivers. | #4353, #6620 |
| FireWire OHCI (0c0010) | no | `remote_dma` is off by default (`ohci.c:393-395`), but a node presenting an SBP-2 unit directory gets `firewire-sbp2` by modalias, and `sbp2.c:1147,1199` call `fw_device_enable_phys_dma()`, which opens physical DMA for that node (`ohci.c:2510`). The IOMMU limits it to dom0's memory, which is enough to take dom0 over. | #2454 (open, `P: major`, security) |
| CardBus bridge (0607) | no | `cardbus.c:66-92` `cb_alloc()` enumerates an inserted card with `pci_scan_slot()` without `CONFIG_HOTPLUG_PCI`; the card gets dom0 drivers. CardBus laptops predate VT-d/EPT, so in practice only a desktop with a PCI CardBus adapter. | #2454 |

None of the FireWire/Thunderbolt/CardBus points is new: #2454 is open with `P: major` and the `security` label and
names FireWire, Thunderbolt and ExpressCard. Nothing here was run.
