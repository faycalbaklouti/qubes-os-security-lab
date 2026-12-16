# Audit notes: SD card readers, PCIe hot-add and FireWire-class devices in dom0 (14 December 2026)

dom0 booted the root file system of an SD card left in a PCI card reader, in two emulated tests. This is the one security finding of this audit. The audit asked what a card or device can do to dom0 when it sits in a port that dom0 keeps for itself. It also found a hardening gap and a reliability bug around SD card readers. dom0 did not enumerate four PCIe devices that were hot-added in a test, so none of them got a dom0 driver. Only the source was read for FireWire, Thunderbolt, USB4 and CardBus. By the source, FireWire, Thunderbolt and CardBus controllers stay in dom0, which the open [qubes-issues#2454](https://github.com/QubesOS/qubes-issues/issues/2454) already tracks.

None of this is an official Qubes Security Bulletin.

## Findings

| Finding | Verdict, kind and pages |
|---|---|
| 1. dom0 can boot the root file system of an SD card left in the reader, after the passphrase | Confirmed in two independent runs, with two corrections below. `sec:mid`. [Advisory][adv] and [proof][proof1] |
| 2. udev in dom0 acts on the contents of an SD card: RAID assembly, Btrfs registration, takeover of dom0's by-uuid links | Confirmed in two independent runs, hardening only. `bug:low`. Not sent upstream. Notes below and [proof][proof2] |
| 3. In one test, a card with 120 partitions kept udev in dom0 busy for 11 minutes | Confirmed in one run and by reading the script. `bug:low`. Not sent upstream. Notes below and [proof][proof3] |

[adv]: ../../advisories/02-outside-threat-model-worth-fixing/66-MEDIUM-dom0-initramfs-sd-card-booted-as-dom0-root.md
[proof1]: ../../proofs/QubesOS__qubes-issues__11407-sd-card/README.md
[proof2]: ../../proofs/QubesOS__qubes-issues__2055-sd-udev/README.md
[proof3]: ../../proofs/QubesOS__qubes-linux-utils__udev-block-many-partitions/README.md
[proofhot]: ../../proofs/QubesOS__qubes-linux-kernel__pcie-hot-add-dom0/README.md

Upstream, finding 1 is a second route to [qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407), which was opened on 12 December for a second internal disk and has covered the card since 14 December. The fix is [qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255). It copies the LVM devices file into hostonly images. Since 15 December, if the kernel command line names LUKS devices, it also limits LVM in no-hostonly images to those devices. The issue and the pull request are both open.

Findings 2 and 3 have no demonstrated security impact. They were not reported upstream and are recorded here.

## What the second pass corrected

A second pass checked every finding of the first. Where it ran tests, it used its own test system. Where the two passes disagreed, the second verdict stands.

| Claim of the first pass | Verdict of the second pass |
|---|---|
| Anti Evil Maid does not help against finding 1, because no measured file changes | Contradicted by the source. When the Anti Evil Maid entry is booted, a check before the root file system is mounted requires that the root device sits on an encrypted device, and the card's root does not. Anti Evil Maid itself was not run |
| The attacker of finding 1 is a person with physical access | Corrected. `qvm-block` attaches the whole card writable unless it is attached read-only, and a test confirmed the write access, so the card can come from a compromised qube. No run booted a card that a qube had written |

The text of [qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407) got both corrections on 14 December. On Anti Evil Maid it says that the source shows a later check that should stop this boot, but not that the check runs only from the Anti Evil Maid entry.

## Finding 2: dom0 acts on what is on an SD card

A PCI SD card reader stays in dom0 on a default install, so a card in it is a block device in dom0. udev in dom0 treats the card like one of dom0's own disks. On the stock system, udev assembled and started a RAID array from a card, and Qubes OS offered that array to qubes. udev also registered a Btrfs file system with the kernel and pointed dom0's own by-uuid links for `/boot`, root and the LUKS volume at cards that carried those UUIDs.

dom0 mounted nothing by itself, its own mounts didn't change, and LVM in the running dom0 ignored the card. So this is hardening: the card reaches RAID and Btrfs code in dom0, not just the file system probe, but no break was shown. To see it, insert a card with a RAID member and run `cat /proc/mdstat` and `qvm-block list` in dom0.

One udev rule stops udev in dom0 from probing cards in removable slots:

```text
SUBSYSTEMS=="mmc", ATTRS{removable}=="removable", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"
```

The tests compared the stock rules, the rule added, and the stock rules restored. With the rule, the tests showed none of the effects above, and a qube could still attach, write and read the card. A card with a `qubes_dom0` volume group was no longer booted either.

The rule would break setups that keep `/boot` or a detached LUKS header on an SD card, and no opt-out was written. The [proof][proof2] has the table, the patch and the logs. The user-reported issue for this area is [qubes-issues#2055](https://github.com/QubesOS/qubes-issues/issues/2055).

## Finding 3: many partitions keep udev busy

dom0 runs a Qubes helper script for every block device. For a partition, the script runs itself again for the whole disk, and that run checks every partition. In one emulated test, a card with 120 partitions caused 177 runs of the script. udev needed 11 minutes and 24 seconds for the card and killed at least 18 workers on the way. dom0 recovered by itself.

No security impact was shown. Only block devices that dom0 handles are affected, and the test system was emulated with KSM on, so the duration on real hardware is unknown. No patch was written. The second run did not reproduce this, because its test card showed no partitions in dom0. The second pass confirmed the finding by reading the script and recounting the first log. Details are in the [proof][proof3].

## Checked and found clean

### SD card inserted while dom0 runs

With a card in the reader, LVM in the running dom0 ignored the card, dom0 mounted nothing by itself and no prompt appeared. The mounts and swap of dom0 didn't change, even with a card that carried dom0's UUIDs. A LUKS card got no unlock attempt. Removing a card left no state, except the RAID array of finding 2. A qube could attach, mount, write, read and detach a card. The [proof of finding 2][proof2] has each check with its logs.

The kernel created all 120 partitions of a test card without an error. Their cost in udev is finding 3, in the [proof of finding 3][proof3].

### Kernel update with a card in the reader

| Check | Result |
|---|---|
| GRUB menu | No entry for the card. `grub.cfg` had the same sha256 before and after the update |
| Opens of the card during the update | None. An audit watch on the device nodes of the card saw no open. The storage tools that ran, such as `vgs` and `blkid`, didn't name the card |
| SD drivers in the initramfs | The image from the installer had none. A rebuild before any card was used included the controller drivers without the block driver. A rebuild after a card was used included the block driver too |

The last row is the precondition of finding 1 and not a defect by itself. The first two rows are in `logs/stock-kernel-update.txt` of the [proof of finding 1][proof1]. The rebuild before any card is in `logs/initramfs-before-any-card.txt` of the [proof of finding 2][proof2].

### PCIe hot-add

Four devices were hot-added through spare root ports: a network card, an NVMe disk, a USB controller with a stick and a second SD reader. dom0 enumerated none of them, because its kernel is built without PCI hotplug support. After a manual bus rescan, which only root in dom0 can start, all four got dom0 drivers. So Qubes OS hides network and USB controllers only at boot, not when a device is enumerated later. This is design input for the PCIe hotplug work in [qubes-issues#6620](https://github.com/QubesOS/qubes-issues/issues/6620), not a finding. The record is in its own [proof folder][proofhot].

## Read in source only: FireWire, Thunderbolt, USB4 and CardBus

None of these controllers was available in the test setup, so none of them was tested. The rows below come from the source.

| Controller and PCI class | What the source says |
|---|---|
| USB4 host interface, 0c0340 | Hidden from dom0 at boot with the installer default, `rd.qubes.hide_all_usb`: the hide list then matches the `0c03` prefix |
| Thunderbolt 3 controller, 0880 | Not hidden. dom0 has no PCI hotplug, so devices plugged in after boot should not be enumerated. A dock that is connected at power-on can be enumerated at boot: its network and USB controllers are then hidden like built-in ones, and its other PCIe devices stay in dom0 |
| FireWire OHCI, 0c0010 | Not hidden. A device that presents a storage unit gets the `firewire-sbp2` driver, and that driver opens physical DMA for the device |
| CardBus bridge, 0607 | Not hidden. The kernel enumerates an inserted card without PCI hotplug support, and the card gets dom0 drivers |

The dom0 kernel builds these drivers, as the [baseline record](../../proofs/QubesOS__qubes-issues__2055-sd-udev/logs/baseline.txt) shows (`CONFIG_FIREWIRE_SBP2=m`, `CONFIG_CARDBUS=y`). This audit found no blacklist for these modules in the source repositories it searched. The audit didn't check how far FireWire DMA reaches under the Xen IOMMU.

[qubes-issues#2454](https://github.com/QubesOS/qubes-issues/issues/2454) is open upstream with the `security` label and asks to move FireWire, Thunderbolt and similar controllers out of dom0. The source lines behind the table:

- hide list: [`qubes-pciback.sh`, lines 40 to 50](https://github.com/QubesOS/qubes-core-admin-linux/blob/f2120f69f8fa906698d994c68880c48a2ee87ddd/dracut/modules.d/90qubes-pciback/qubes-pciback.sh#L40-L50)
- no PCI hotplug: [`config-qubes`, line 71](https://github.com/QubesOS/qubes-linux-kernel/blob/e5a69ec5ac2d816a274c482051e33acccd8f9a0f/config-qubes#L71)
- FireWire: [`sbp2.c`, line 1147](https://github.com/torvalds/linux/blob/v6.18/drivers/firewire/sbp2.c#L1147) and [`ohci.c`, line 2510](https://github.com/torvalds/linux/blob/v6.18/drivers/firewire/ohci.c#L2510)
- CardBus: [`cardbus.c`, lines 66 to 92](https://github.com/torvalds/linux/blob/v6.18/drivers/pcmcia/cardbus.c#L66-L92)

## What was audited, and how

| Part | Version or commit |
|---|---|
| Test systems | Qubes OS 4.3.2: dom0 kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6. The workaround test had kernel `6.18.66-2.qubes.fc41` |
| Qubes packages in dom0 | `qubes-core-dom0-linux-4.3.26-1`, `qubes-utils-4.3.19-1` |
| Other dom0 packages | `dracut-103-4`, `lvm2-2.03.25-4`, `systemd-256.17-1`, `mdadm-4.3-4`, `udisks2-2.10.2-1`, `gvfs-1.56.1-1` |
| qubes-core-admin-linux | `main` at `f2120f6` |
| qubes-linux-kernel | `main` at `e5a69ec` |
| qubes-linux-utils | `main` at `3272160` |
| qubes-antievilmaid | `main` at `c085d77` |
| dracut and Linux sources | dracut-ng 103, Linux v6.18 |

All live results come from Qubes OS 4.3.2 installed in QEMU/KVM guests. The card and PCIe tests had an emulated `sdhci-pci` reader and four spare PCIe root ports. The workaround commands of the advisory ran on a separate install. KSM was on in the KVM host of each run, which changes timing and memory accounting. The duration in finding 3 was measured in this setup. The other results are boot outcomes and device states, not measurements. In one test boot, the disk was already unlocked when LVM first scanned the card, and that boot stopped in the emergency shell, as the [proof of finding 1][proof1] shows. There was no run on bare metal and no fuzzing.

The second pass ran in a separate test system with its own card images and test programs.

## Not covered

- Real hardware. Every run used the `sdhci-pci` reader that QEMU emulates. By the source, Realtek readers with the `rtsx_pci` driver reach the same block driver and udev rules.
- Thunderbolt, USB4, FireWire and CardBus devices in a live run.
- Handing the reader to sys-usb, as [qubes-issues#2055](https://github.com/QubesOS/qubes-issues/issues/2055) asks. The test system has no emulated IOMMU.
- Anti Evil Maid in a live run.
- The signed unified image under UEFI or Secure Boot.

Models used: findings by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, workaround test by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.
