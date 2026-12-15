# Finding 02: dom0 acts on what is on an SD card (RAID assembly, Btrfs and LVM scans, takeover of dom0's disk links)

Status: hardening, part of the user-reported QubesOS/qubes-issues#2055 ("Assign memory card readers to USB qube by
default"), `existing-issue`. No confidentiality or integrity break in the running dom0 was shown. The same udev rules
run in the initramfs, where finding 01 is a real break; the fix below also keeps cards out of the initramfs LVM
scan (tested, see finding 01).
Patch: `patch/0001-udev-don-t-probe-cards-in-removable-SD-MMC-slots-in-.patch` for QubesOS/qubes-core-admin-linux
(3 lines in `system-config/00-qubes-ignore-devices.rules`, on top of main `f2120f6`), tested in three arms. It
breaks setups that keep `/boot` or a detached LUKS header on an SD card unless an opt-out is added, so the proposed
upstream step is a question on #2055 (`../planned/2055-comment.md`), not a PR yet.

## What happens

A PCI SD reader (class 0805 `sdhci-pci`, or a Realtek `rtsx_pci` reader reporting class ff00) stays in dom0 on a
default install, so a card in it is a block device in dom0. dom0's udev treats it like one of dom0's own disks: it
runs blkid on every partition and acts on what it finds. Card inserted while dom0 runs, stock R4.3.2:

| Card contents | What dom0 did |
|---|---|
| md RAID1 member (metadata 1.2), ext4 inside | `mdadm --incremental` assembled and started `md127` (`md/raid1:md127: active with 1 out of 1 mirrors`, raid1 module loaded), blkid probed the ext4 inside, `qvm-block` offered `dom0:md127` to qubes. After the card was pulled the array stayed as `broken (auto-read-only)` until stopped by hand. |
| Btrfs partition | udev's `btrfs ready` builtin handed it to the kernel (`ID_BTRFS_READY=1`); `btrfs filesystem show` listed it. |
| LVM PV, VG named `qubes_dom0` | `pvscan` ran and stopped at `/dev/mmcblk0 excluded: device is not in devices file`. Nothing was activated in the running dom0 (the initramfs is another story: finding 01). |
| ext4 partitions with dom0's `/boot` and root UUIDs | `/dev/disk/by-uuid/<dom0 /boot UUID>` and `<dom0 root UUID>` pointed at the card while it was in. Mounts stayed on the real devices. |
| LUKS2 header with dom0's LUKS UUID | `/dev/disk/by-uuid/<dom0 LUKS UUID>` pointed at the card; udisksd read its header. |
| vfat, exFAT, Btrfs, LUKS | udisks: `HintAuto=true`; gvfs listed them as mountable (`should_automount=0`). Nothing mounted them (dom0 has no automounter). Qubes' own "Device available" notification appeared. |

marmarek's 2020 view on #2055 was that only "filesystem parsing code + actual card reader driver code" is exposed.
The md assembly, the Btrfs kernel scan, the UUID link takeover and the initramfs LVM activation (finding 01) go
beyond that: the card decides which RAID personality dom0's kernel runs and what dom0's own `/dev/disk/by-uuid`
names point to. No exploit of these code paths was attempted.

## Why not "give the reader to sys-usb" (what #2055 asks)

That is the better long-term answer, but today it breaks SD readers on Qubes-certified laptops: readers passed to
sys-usb fail to probe (`sdhci-pci ... probe ... failed with error -22`; #9653 `P: major` "waiting for upstream" Xen
extended config space support, NovaCustom V54/V56; also #10593 and #8484). A default change in `qubes-pciback.sh`
would take the reader away from those users. A draft of that change exists (`patch/alternative-not-tested/`) but
was not tested end to end (the lab has no emulated IOMMU, so sys-usb can't get the reader) and is not proposed.

## Fix

Keep the reader in dom0 and stop dom0 from looking at card contents, the way it already ignores qube volumes:

    # Cards in a removable SD/MMC slot: don't look at their content in dom0 (no
    # RAID assembly, LVM scan or /dev/disk/by-uuid links); qvm-block still offers them
    SUBSYSTEMS=="mmc", ATTRS{removable}=="removable", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"

`ATTRS{removable}` is set by the kernel from the slot, not from the card (`drivers/mmc/core/bus.c:317-319`,
`dev_set_removable(..., mmc_card_is_removable(card->host) ? DEVICE_REMOVABLE : DEVICE_FIXED)`), so any card in a
removable slot is covered, including MMC-type cards, while soldered eMMC (`fixed`) is left alone. Matching the card
`type` instead (an earlier draft) would let a crafted MMC-type card through. Without `ID_FS_*`, mdadm's incremental
rule, LVM's and Btrfs' rules and the by-uuid/by-label links skip the card (all key on `ID_FS_TYPE` from
`60-persistent-storage.rules`). `udev-qubes-block.rules` (qubes-linux-utils) skips only `UDISKS_IGNORE` and
`DM_UDEV_DISABLE_DISK_RULES_FLAG`, so the card is still offered to qubes. The rule file is copied into every
initramfs by `90qubes-udev` (hostonly and no-hostonly).

Trade-off, and the reason this is a design question for the maintainers rather than a ready PR: some users keep
`/boot` or a detached LUKS header on an SD card (raised by alimirjamali and tlaurion in #9748, the duplicate of
#2055). Their fstab and crypttab name those by UUID, and with this rule the card gets no `/dev/disk/by-uuid` link,
so their next boot would stop at the missing device. Such a setup would need an opt-out (for example a kernel
option checked with `IMPORT{cmdline}` in the same rule, like `rd.qubes.dom0_usb` for USB). Other effects: dom0 users
who mount cards in dom0 by label or UUID lose those links (`/dev/mmcblk0p1` still works, and `qvm-block attach` is
the intended way to use a card). Soldered eMMC (`fixed`) is not affected; an eMMC controller that Linux wrongly
reports as removable would be matched (not seen; x86 eMMC drivers set `MMC_CAP_NONREMOVABLE`).

## Before / after / reverted (live, nested lab, KSM on at L0)

The rule file was patched in place (`poc/u32-udevrule.sh`: hashes of the stock and installed file, `rpm -qf`,
`rpm -V`), stock file restored afterwards.

| Card | Stock (`10xx-*` runs) | Rule installed (`fix-*` runs) | Rule reverted (`rev-*` runs) |
|---|---|---|---|
| c06 md RAID1 | md127 assembled, offered by qvm-block, left `broken` after removal | no array (`Personalities :` empty, mdadm never ran); card has `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1`, no `ID_FS_*`; `qvm-block` offers `dom0:mmcblk0` (`fix-1150-c06-md-raid1`) | md127 assembled again (`md/raid1:md127: active with 1 out of 1 mirrors`), left `broken` after removal (`rev-1219-c06-md-raid1`) |
| c02 ext4 with dom0 UUIDs | dom0's `/boot` and root by-uuid links point at the card | links stay on `sda2` and `dm-4`; partitions not probed; `qvm-block` offers `mmcblk0`, `p1`, `p2` (`fix-1151-...`) | dom0's root and `/boot` links point at `mmcblk0p2` and `mmcblk0p1` again (`rev-1220-...`) |
| c07 LUKS with dom0's LUKS UUID | dom0's LUKS by-uuid link points at the card | link stays on `sda3`; no `ID_FS_*`; no encrypted volume offered by gvfs; `qvm-block` offers the card (`fix-1153-...`) | - |
| c03 vfat + exFAT + Btrfs | blkid on all, Btrfs registered with the kernel, three gvfs volumes | disk and 3 partitions flagged, no `ID_FS_*`, no `ID_BTRFS_READY`, no gvfs volumes; `qvm-block` offers all four (`fix-1154-...`) | - |
| c04 LVM VG `qubes_dom0` | pvscan, excluded by the devices file | no `ID_FS_*`, `pvscan` not even started; `qvm-block` offers the card (`fix-1156-...`) | - |
| Normal use: `qvm-block attach` to a qube, mount, write, read, detach | `QUBE_RW_OK` (`normaluse-stock2`) | `QUBE_RW_OK` (`normaluse-fixed`) | - |
| Kernel update + reboot with c09 left in | card's root booted (finding 01) | dom0's own root booted (`boot-udevfix`) | card's root booted again (`boot-revert`) |

Must keep working (checked after the change): `qvm-block list` shows the card; attach to a qube, mount, write and
read back, detach; dom0 boots normally with and without a card; sys-net and the qubes used in the lab start.
