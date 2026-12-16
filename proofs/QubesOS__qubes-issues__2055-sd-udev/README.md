# dom0 acts on the contents of an SD card in a PCI card reader, and a udev rule stops that (QubesOS/qubes-issues#2055)

udev in dom0 assembled a RAID array from a card in a PCI SD reader, and Qubes OS offered that array to qubes. udev also registered a Btrfs file system with the kernel and let the card take over dom0's own `/dev/disk/by-uuid` links. dom0 mounted nothing by itself, and the tests showed no confidentiality or integrity break in the running dom0, so this is a hardening note and not a security report.

One udev rule stopped all of it, and qubes could still attach the card through `qvm-block`. The tests compared the stock rules, the rule added and the stock rules restored. The rule was not sent upstream. It would break setups that keep `/boot` or a detached LUKS header on an SD card. The user-reported issue for this area is [QubesOS/qubes-issues#2055](https://github.com/QubesOS/qubes-issues/issues/2055).

## Results

The cards were inserted while dom0 ran, with a desktop session logged in.

| Card | Stock | With the rule |
|---|---|---|
| RAID1 member | Array `md127` assembled and started, offered to qubes, left `broken` after the card was pulled | No array |
| Two ext4 partitions with the UUIDs of dom0's `/boot` and root | dom0's by-uuid links for `/boot` and root pointed at the card | The links stayed |
| LUKS2 header with dom0's LUKS UUID | dom0's by-uuid link for its LUKS volume pointed at the card | The link stayed |
| vfat, exFAT and Btrfs partitions | All three probed, Btrfs registered with the kernel, three volumes offered on the desktop | Nothing probed |
| LVM volume group named `qubes_dom0` | `pvscan` ran and excluded the card | `pvscan` not started |
| Attach to a qube, mount, write, read, detach | Worked | Worked |
| Kernel update, then reboot with a `qubes_dom0` card left in | The card's root booted | dom0's own root booted |

With the rule, `qvm-block` still offered every card and its partitions.

Then the stock file was put back, and the RAID card and the card with dom0's UUIDs were inserted again: the array was assembled again, and the links pointed at the card again.

The stock boot is in the [SD card boot record](../QubesOS__qubes-issues__11407-sd-card/README.md). So is a later boot with all stock files restored, in which the card's root booted again. The boot with the rule is in `logs/boot-with-rule/`.

In the excerpts below, `[...]` stands for lines that are left out.

Stock, RAID card (`logs/stock/1005-c06-md-raid1/observe.txt`). The kernel started the array, and Qubes OS offered it to qubes:

```text
[11912.256925] dom0 kernel: md/raid1:md127: active with 1 out of 1 mirrors
[...]
md127 : active (auto-read-only) raid1 mmcblk0[0]
[...]
dom0:md127  Block_Storage: hosted by dom0 u32mdfs
```

After the card was pulled, the array stayed until it was stopped by hand (`after-removal.txt` in the same folder):

```text
md127 : broken (auto-read-only) raid1 mmcblk0[0]
```

Stock, card with dom0's UUIDs (`logs/stock/1010-c02-ext4-dom0-uuid-clones/observe.txt`). The two links are named after the UUIDs of dom0's root and of its `/boot`, in that order:

```text
lrwxrwxrwx 1 root root 15 Dec 14 10:11 31984903-52ee-4e3b-a130-3e42b1c13b1e -> ../../mmcblk0p2
[...]
lrwxrwxrwx 1 root root 15 Dec 14 10:11 6bdbdbac-cebf-46be-8c37-c4f356d1e0d8 -> ../../mmcblk0p1
[...]
/ /dev/mapper/qubes_dom0-root ext4
/boot /dev/sda2 ext4
```

The same card with the rule (`logs/fixed/fix-1151-c02-ext4-dom0-uuid-clones/observe.txt`):

```text
UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1
[...]
lrwxrwxrwx 1 root root 10 Dec 14 11:47 31984903-52ee-4e3b-a130-3e42b1c13b1e -> ../../dm-4
[...]
lrwxrwxrwx 1 root root 10 Dec 14 11:47 6bdbdbac-cebf-46be-8c37-c4f356d1e0d8 -> ../../sda2
[...]
dom0:mmcblk0    Block_Storage: hosted by dom0 unknown block device
```

On the desktop nothing happened beyond the Qubes device notification. This is the whole screen 30 seconds after the card with dom0's UUIDs went in, on the stock system:

![Whole dom0 screen 30 seconds after the card was inserted: an idle desktop with the Qubes "Device available" notification](screenshots/stock-1010-c02-ext4-dom0-uuid-clones-inserted.png)

## What held on the stock system

| Check | Result |
|---|---|
| LVM in the running dom0, card with a volume group named `qubes_dom0` or another name | Nothing activated: `/dev/mmcblk0 excluded: device is not in devices file` |
| Automount | dom0 didn't mount any card automatically. The desktop listed the volumes with `should_automount=0`, and the screen dumps showed no prompt |
| Mounts and swap of dom0, with a card that carried dom0's UUIDs | Unchanged. The links went back when the card was pulled |
| LUKS card, with dom0's LUKS UUID or its own | No unlock attempt, no new device-mapper device, no passphrase prompt on the screen dump |
| State left after removal | None, except the `broken` RAID array |

## The second, independent run

An independent second run repeated the comparison in a separate test system with its own card images (`logs/run2/`). The stock system assembled `md127` from its RAID card and offered it as `dom0:md127`. Its second card took over the by-uuid links for `/boot` and for the LUKS volume of dom0. `btrfs filesystem show` then listed the Btrfs file system of that card. With the rule none of that happened, and `qvm-block` still listed the cards. With the stock file back, `md127` was assembled again.

That run also checked how dracut decides whether a hostonly image needs dom0's LUKS entry. While the card with dom0's LUKS UUID was in the slot, `/dev/sda3` and the by-uuid link no longer named the same device:

```text
90CRYPT_MATCH=FALSE (by-uuid hijacked away from sda3 to /dev/mmcblk0p2)
```

The [dracut 103 source](https://github.com/dracut-ng/dracut-ng/blob/103/modules.d/90crypt/module-setup.sh#L134-L140) suggests that an image built at that moment would lack dom0's `crypttab` entry. No image was built in that state, so this consequence is not shown.

## The rule

```text
# Cards in a removable SD/MMC slot: don't look at their content in dom0 (no
# RAID assembly, LVM scan or /dev/disk/by-uuid links); qvm-block still offers them
SUBSYSTEMS=="mmc", ATTRS{removable}=="removable", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"
```

It goes into `00-qubes-ignore-devices.rules`, next to the lines that already make dom0 ignore the volumes of qubes. The patch is in `patch/`. It applies to qubes-core-admin-linux at `f2120f6`.

The kernel sets `removable` from the slot and not from the card ([`bus.c`](https://github.com/torvalds/linux/blob/v6.18/drivers/mmc/core/bus.c#L317-L319)). So the rule matches every card in a removable slot, whatever type the card reports, and leaves soldered eMMC alone. The test card showed up as `mmc0:4567 type=SD removable=removable`.

With the flag set, udev does not probe the card. That probe feeds the RAID, LVM and Btrfs rules and the by-uuid links, so they all skip the card. Qubes OS offers block devices to qubes through a rule that doesn't need the probe. The Qubes dracut module also copies the rule file into the initramfs, which is why the boot row above changes.

Trade-off: some users keep `/boot` or a detached LUKS header on an SD card. Their `fstab` and `crypttab` name these by UUID. With this rule the card gets no by-uuid link, so such a system would stop at boot. The rule would need an opt-out for them, for example a kernel option. That opt-out was not written.

## Giving the reader to sys-usb instead

QubesOS/qubes-issues#2055 asks to hand the reader to sys-usb, which would take the reader out of dom0 altogether. The test system has no emulated IOMMU, so this was not tested. On NovaCustom V54 and V56 laptops, a reader that is passed to sys-usb fails to start ([QubesOS/qubes-issues#9653](https://github.com/QubesOS/qubes-issues/issues/9653)).

## Setup

Qubes OS 4.3.2, installed in a QEMU/KVM guest. KSM was on in the KVM host, which changes timing and memory accounting. None of the results here is a timing or memory measurement.

| Component | Version |
|---|---|
| dom0 kernel, Xen | `6.18.64-1.qubes.fc41`, 4.19.6 |
| Qubes packages | `qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-utils-4.3.19-1.fc41` |
| udev, RAID, LVM | `systemd-256.17-1.fc41`, `mdadm-4.3-4.fc41`, `lvm2-2.03.25-4.fc41` |
| Desktop | `udisks2-2.10.2-1.fc41`, `gvfs-1.56.1-1.fc41`, Xfce session logged in |
| Card reader | QEMU 8.2.2 `sdhci-pci` (PCI class 0805), bound to `sdhci-pci` in dom0 |

`logs/baseline.txt` has the full state before the first card: versions, PCI devices and their drivers, kernel configuration and the LVM devices file. sys-usb didn't start in this test system, with or without the rule. In both journals that cover its start, qrexec couldn't reach it within 120 seconds: `logs/fixed/fix-1150-c06-md-raid1/observe.txt` with the rule, and `logs/reverted/rev-1219-c06-md-raid1/observe.txt` with the stock file.

## How the runs were done

The scripts ran on the KVM host. They insert and remove cards over QMP and run commands in dom0 through a helper, so they need that test setup. They record how the runs were done and are not a kit to run elsewhere. The step logs have every command with its time.

1. `scripts/mkcards.sh` built the card images, and `SHA256SUMS` has their hashes. The 120-partition card was rebuilt for its own test, as its [proof](../QubesOS__qubes-linux-utils__udev-block-many-partitions/README.md) says.
2. On the stock rules, `cardseq.sh` ran twice, with the cards named in the first line of each `logs/cardseq-stock-*.log`. For each card it starts the recording in dom0 and inserts the card with the QMP command `blockdev-change-medium`. It takes a whole-screen dump after 30 seconds, waits for `udevadm settle` and records the state of dom0. Then it removes the card and records what is left. The stock normal-use run is `normaluse.sh stock2` in `logs/phase-stock2.log` of the SD card boot record.
3. With the rule, `logs/phase-chain3.log` has these commands. The last one is the boot row:

   ```text
   bin/d0.sh /root/test/bin/u32-udevrule.sh fixed
   TAGPREFIX=fix- SETTLE_TIMEOUT=300 SETTLE_EXTRA=20 bin/cardseq.sh c06-md-raid1.img c02-ext4-dom0-uuid-clones.img c07-luks-dom0-uuid.img c03-vfat-exfat-btrfs.img c04-lvm-vg-qubes_dom0.img
   bin/normaluse.sh fixed
   bin/boottest.sh udevfix c09-lvm-qubes_dom0-bootinit.img
   ```

4. With the stock file restored, `logs/phase-chain4.log` has these commands:

   ```text
   bin/d0.sh /root/test/bin/u32-udevrule.sh stock
   TAGPREFIX=rev- SETTLE_TIMEOUT=300 SETTLE_EXTRA=20 bin/cardseq.sh c06-md-raid1.img c02-ext4-dom0-uuid-clones.img
   ```

`u32-udevrule.sh` prints the hashes of the stock, patched and installed files and the `rpm -V` result. After all arms, the rule file had its stock hash again and `rpm -V qubes-core-dom0-linux` was clean (`logs/rpm-restore.txt`).

The scripts are the versions that ran from 11:48 UTC on, in steps 3 and 4. Step 2 ran three of them in an earlier form:

- `cardseq.sh` without `${TAGPREFIX:-}` in its tag
- `u32-observe.sh` without its section on mmc card devices
- `phase.sh`, which couldn't yet stop at a failed step

## Not tested

- Real hardware, and Realtek readers, which use the `rtsx_pci` driver.
- An exploit of the RAID or Btrfs code that the card reaches. None was tried.
- The opt-out for `/boot` or a LUKS header on an SD card.
- Handing the reader to sys-usb.

## Files

| Path | Content |
|---|---|
| `logs/stock/`, `logs/fixed/`, `logs/reverted/` | One folder per card and rule state: state of dom0 with the card in, udev events, state after removal |
| `logs/boot-with-rule/` | The kernel update and the boot with the rule installed and a `qubes_dom0` card left in |
| `logs/run2/` | The second run |
| `logs/cardseq-stock-*.log`, `logs/phase-chain*.log` | Step logs with the QMP commands |
| `logs/baseline.txt`, `logs/initramfs-before-any-card.txt` | State before the first card, and an initramfs built at that point |
| `screenshots/` | Whole dom0 screens 30 seconds after each insertion, and during normal use |
| `patch/`, `scripts/`, `scripts/run2/` | The rule as a patch, and the scripts that drove the runs |

The logs and scripts are as recorded, except for these replacements:

| In the files | Stands for |
|---|---|
| `/lab`, `/work`, `/root/test` | Paths of the test setup |
| `labhost`, `buildhost`, `the lab host` | Host names |
| `run 1` | The internal name of the first run |
| `the patch branch` | The name of the git branch with the rule |
| `target` | The name of the test qube |
| `lab-qube-1` to `lab-qube-6` | Other qubes of the test image |

The last replacement shifts the column alignment on the lines that list those qubes. Names that contain `u32` or `U32` are tags of this audit's test programs and card images. In the second run, the tag reads `u32v` or `U32VER`.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
