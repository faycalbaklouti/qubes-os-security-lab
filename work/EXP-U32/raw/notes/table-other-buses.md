## FireWire, Thunderbolt/USB4 and CardBus (source reading only: QEMU emulates none of these controllers)

Sources: `qubes-core-admin-linux` main `f2120f6` (`dracut/modules.d/90qubes-pciback/qubes-pciback.sh`), `qubes-linux-kernel`
main `3510738` (`config-qubes`, `config-base`; matches `/boot/config-6.18.64-1.qubes.fc41.x86_64` read in the lab), Linux
`v6.18`. Nothing in this table was run; it says what the code does, not what a real device did.

| Bus (PCI class) | Hidden from dom0 at boot? | dom0 driver | What a device plugged in while dom0 runs gets | Tracked in |
|---|---|---|---|---|
| FireWire OHCI (0c0010) | no: `qubes-pciback.sh:42` matches only `0(2\|c03)` | `firewire-ohci` (`CONFIG_FIREWIRE_OHCI=m`) | Unfiltered remote DMA is off by default (`ohci.c:393-395`, `remote_dma=N`). A node that presents an SBP-2 unit directory gets `firewire-sbp2` loaded by modalias, and `sbp2.c:1147,1199` call `fw_device_enable_phys_dma()`, which opens physical DMA for that node (`ohci_enable_phys_dma()`, `ohci.c:2510`). The IOMMU limits that DMA to dom0's own memory, which is all an attacker needs. | qubes-issues#2454 (open, `P: major`, security) |
| Thunderbolt 3 NHI (0880) | no | `thunderbolt` (`CONFIG_USB4=m`) | Tunnelled PCIe devices need hotplug in the tunnel's downstream ports. dom0 has none (`config-qubes:71` `# CONFIG_HOTPLUG_PCI is not set`), so devices plugged in after boot are not enumerated. A dock attached before power-on is enumerated by firmware and dom0's boot scan; its USB and network controllers are hidden by class like any other, other functions get dom0 drivers. | qubes-issues#4353, #6620 |
| USB4 host interface (0c0340) | yes, with `rd.qubes.hide_all_usb` (`0c03` prefix) | none in dom0 | the controller is in pciback; the thunderbolt driver never binds in dom0 | - |
| CardBus bridge (0607) | no | `yenta_socket` (`CONFIG_YENTA=m`, `CONFIG_CARDBUS=y`) | `cardbus.c:66-92` `cb_alloc()` runs `pci_scan_slot()` and `pci_bus_add_devices()` on insertion, without `CONFIG_HOTPLUG_PCI`, so a CardBus card gets enumerated and gets a dom0 driver. Laptops with CardBus slots predate VT-d/EPT and can't run Qubes 4.x; a desktop with a PCI CardBus adapter would be affected. | qubes-issues#2454 (DMA-capable controllers) |
| ExpressCard (PCIe hotplug) | n/a | none | same as Thunderbolt: no hotplug driver, not enumerated until reboot | qubes-issues#1673 (closed: hotplug disabled in R3.2) |

None of this is new: #2454 is open with `P: major` and the `security` label and already names FireWire, Thunderbolt and ExpressCard.
