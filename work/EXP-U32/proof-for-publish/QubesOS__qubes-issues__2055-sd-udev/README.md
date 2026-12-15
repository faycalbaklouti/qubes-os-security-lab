# What dom0 does with an SD card in the built-in reader, and a udev rule that stops it (QubesOS/qubes-issues#2055)

A card in a PCI SD reader is a block device in dom0, and dom0's udev acts on its contents: it assembles RAID
members, registers Btrfs file systems with the kernel, and lets a card take over dom0's own `/dev/disk/by-uuid`
links. One rule in `00-qubes-ignore-devices.rules` stops that and keeps the card available to qubes through
`qvm-block`. It breaks setups that keep `/boot` or a detached LUKS header on an SD card unless an opt-out is added.

## Results (card inserted while dom0 runs)

| Card | Stock 4.3.26-1 | Rule installed | Rule reverted |
|---|---|---|---|
| md RAID1 member (metadata 1.2) | `md127` assembled and started, offered as `dom0:md127`, left `broken (auto-read-only)` after removal | no array, mdadm not run; card offered as `dom0:mmcblk0` | `md127` assembled again |
| ext4 x2 with dom0's `/boot` and root UUIDs | `/dev/disk/by-uuid/<dom0 /boot>` and `<dom0 root>` point at the card | links stay on dom0's devices | links point at the card again |
| LUKS2 header with dom0's LUKS UUID | `/dev/disk/by-uuid/<dom0 LUKS>` points at the card | link stays on dom0's disk | - |
| vfat + exFAT + Btrfs | blkid on all three, Btrfs registered (`ID_BTRFS_READY=1`), three gvfs volumes | nothing probed, no gvfs volumes; all offered by `qvm-block` | - |
| LVM PV, VG `qubes_dom0` | `pvscan` runs, card excluded by the devices file | `pvscan` not started | - |
| `qvm-block attach` to a qube, mount, write, read, detach | works (`QUBE_RW_OK`) | works (`QUBE_RW_OK`) | - |
| Kernel update, reboot with a `qubes_dom0` card left in | the card's root boots (QubesOS/qubes-issues#11407) | dom0's own root boots | (see the #11407 record) |

With the rule, the card device carries `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1` and no `ID_FS_*`; the kernel
reports it as `mmc0:4567 type=SD removable=removable`.

Stock, md card (dom0 kernel log and `qvm-block list`):

```
md/raid1:md127: active with 1 out of 1 mirrors
md127: detected capacity change from 0 to 522240
dom0:md127  Block_Storage: hosted by dom0 u32mdfs
```

## The rule

```
# Cards in a removable SD/MMC slot: don't look at their content in dom0 (no
# RAID assembly, LVM scan or /dev/disk/by-uuid links); qvm-block still offers them
SUBSYSTEMS=="mmc", ATTRS{removable}=="removable", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"
```

The kernel sets the card device's `removable` attribute from the slot (`drivers/mmc/core/bus.c`,
`dev_set_removable(..., mmc_card_is_removable(card->host) ? ...)`), so every card in a removable slot is matched
whatever type it reports, and soldered eMMC (`fixed`) is not. Patch: `patch/0001-udev-don-t-probe-cards-in-removable-SD-MMC-slots-in-.patch`.

## Environment

Nested Qubes OS 4.3.2 in KVM (KSM on at L0). dom0: kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6,
`qubes-core-dom0-linux-4.3.26-1.fc41`, `systemd-256.17-1.fc41`, `mdadm-4.3-4.fc41`, `lvm2-2.03.25-4.fc41`,
`udisks2-2.10.2-1.fc41`, `gvfs-1.56.1-1.fc41`, desktop session logged in. Emulated reader: QEMU 8.2 `sdhci-pci`.
Card images: `scripts/mkcards.sh` (hashes in `SHA256SUMS`). The rule file was replaced in place by
`scripts/u32-udevrule.sh`, which checks that the installed file is upstream's, prints both hashes and `rpm -V`, and
restores the stock file.

## Steps (each card)

`scripts/cardseq.sh`: arm audit watches and `udevadm monitor` in dom0 (`u32-arm.sh`), insert the card with QMP
`blockdev-change-medium`, take a whole-screen dump after 30 s, wait for `udevadm settle`, record kernel log, `lsblk`,
udev properties, `/dev/disk` links, mounts, LVM, md, udisks, gvfs volumes, `qvm-block list`, journal and audit
(`u32-observe.sh`), remove the card and record what is left (`u32-removed.sh`). Normal use: `scripts/normaluse.sh`.

## Not covered

Real hardware and Realtek `rtsx_pci` readers (same block layer and udev rules, by source); the opt-out for `/boot`
or LUKS headers on an SD card (not written: it is a design choice for the maintainers).
