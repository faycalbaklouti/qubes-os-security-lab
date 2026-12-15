A card in a PCI reader gets more than file system parsing in dom0. In a 4.3.2 test (emulated `sdhci-pci` reader, card inserted while dom0 runs), dom0's udev:

- assembled and started an md RAID1 member from the card (`md127`), offered the array to qubes with `qvm-block`, and left it as `broken (auto-read-only)` after the card was pulled,
- registered a Btrfs partition with the kernel,
- pointed dom0's own `/dev/disk/by-uuid/` links for `/boot`, `/` and the LUKS volume at the card while it carried those UUIDs.

At boot it can be worse. After a kernel update the initramfs contains `mmc_block`, and a card with a `qubes_dom0` volume group left in the slot was booted as dom0's root after the normal passphrase. That is #11407, which #255 fixes.

Moving the reader to sys-usb is the real answer, but it still fails on some certified laptops (#9653). Until then dom0 could stop probing cards, the same way it ignores qube volumes. One rule in `00-qubes-ignore-devices.rules` does that:

```
SUBSYSTEMS=="mmc", ATTRS{removable}=="removable", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"
```

In the same test it stopped the RAID assembly, the Btrfs and LVM scans and the link changes; `qvm-block` still listed the card, and attaching it to a qube, writing and reading back worked. The kernel sets `removable` from the slot, not from the card, so soldered eMMC is not matched.

The catch: setups that keep `/boot` or a detached LUKS header on an SD card (mentioned in #9748) name them by UUID and would no longer boot without an opt-out, for example a kernel option like `rd.qubes.dom0_usb`. Would you take this as a PR, and with which opt-out?

Test record: <PROOF_URL>

Written with AI assistance.
