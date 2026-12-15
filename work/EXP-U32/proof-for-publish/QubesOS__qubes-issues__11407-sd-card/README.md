# SD card in the built-in reader booted as dom0's root (SD-card path of QubesOS/qubes-issues#11407)

A PCI SD card reader stays in dom0, and hostonly dracut packs the SD drivers into the initramfs once a card has
been used since boot. After that, a card left in the slot at boot is scanned by the initramfs LVM like a second
disk. A card with an unencrypted `qubes_dom0` volume group was booted as dom0's root after the normal passphrase,
and its init could read the unlocked LUKS volume. QubesOS/qubes-core-admin-linux#255 stops it (table below).

## Results

| Arm | Initramfs (rebuilt with `kernel-install add`, card inserted) | Root that booted with the card left in |
|---|---|---|
| Stock 4.3.26-1 | SD stack incl. `mmc_block`, no `system.devices` | **the card's** (`U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root`) |
| #255 applied (udev rule stock) | SD stack incl. `mmc_block`, `system.devices` included | dom0's own (`Volume group "qubes_dom0" not found` for the card before the passphrase) |
| udev rule from the #2055 proposal (#255 not applied) | SD stack incl. `mmc_block` and the new rule, no `system.devices` | dom0's own (card not probed) |
| Both reverted to stock | SD stack incl. `mmc_block`, no `system.devices`, no SD rule | **the card's** again (`EXT4-fs (dm-0): mounted filesystem fd013807-...`) |

Stock arm, serial console after typing the passphrase:

```
[  184.938138] EXT4-fs (dm-0): mounted filesystem fd013807-a302-4ae3-84ed-239632a6a142 ro with ordered data mode. Quota mode: none.
[  193.586392] === U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
[  193.648635] U32-HYPERVISOR: xen
[  194.118487] U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
[  194.118936]  (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```

#255 arm, the same steps (initramfs LVM before and after the passphrase):

```
dracut-initqueue[590]: Scanning devices mmcblk0  for LVM logical volumes qubes_dom0/root
dracut-initqueue[611]:   Volume group "qubes_dom0" not found
dracut-initqueue[611]:   Cannot process volume group qubes_dom0
dracut-initqueue[833]: Scanning devices dm-0 mmcblk0  for LVM logical volumes qubes_dom0/root
dracut-initqueue[833]:   qubes_dom0/root thin
EXT4-fs (dm-4): mounted filesystem 31984903-52ee-4e3b-a130-3e42b1c13b1e ro with ordered data mode. Quota mode: none.
```

`fd013807-...` is the card's root file system (`LABEL=u32cardroot`); dom0's own root is `31984903-...`. The last
two lines are one line on the screen (`screenshots/stock-card-init-screen.png`): the card's init opened dom0's
unlocked LUKS mapping and read its LVM label.

![Whole VGA screen at the end of the stock arm](screenshots/stock-card-init-screen.png)

## Environment

Nested Qubes OS 4.3.2 in KVM (KSM on at L0). dom0: kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6, `dracut-103-4.fc41`,
`lvm2-2.03.25-4.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41`,
`rd.qubes.hide_all_usb` on the kernel command line (installer default). Emulated reader: QEMU 8.2 `sdhci-pci`
(PCI class 0805, `1b36:0007`), bound to `sdhci-pci` in dom0. The card image is built by `scripts/mkcard-c09.sh`
(sha256 `7b4cd932e16b9749bee13772115513a74740c62bb7a1b408de542a703bff0bb2`); its `/sbin/init` is
`scripts/init-boot.c`, which only prints what it sees and powers off after 120 s.

## Steps (each arm)

1. Insert the card (QMP `blockdev-change-medium`), wait for `/dev/mmcblk0` in dom0.
2. In dom0: `kernel-install -v add $(uname -r) /boot/vmlinuz-$(uname -r)`, as the kernel package's `%posttrans`
   does (`logs/*-kernel-update.txt`: modules in the initramfs before and after, `grub.cfg` hash, audit).
3. `qvm-shutdown --all --wait; systemctl reboot` with the card left in, type the normal LUKS passphrase.
4. Read the serial console (`logs/*-com1-this-boot.log`) and the screen.

Script: `scripts/boottest.sh` (steps 1-4), `scripts/u32-kernel-update.sh` (step 2), `scripts/u32-p255.sh` (#255
arm: installs the PR's `module-setup.sh` over the stock file after checking it matches upstream, logs `rpm -V`),
`scripts/u32-udevrule.sh` (udev rule arm). The exact files installed are in `files/`. After the last arm both files
were back to their stock hashes and `rpm -V qubes-core-dom0-linux` was clean (`logs/rpm-restore.txt`).

In the reverted arm the script typed the passphrase before the prompt was on screen (the host was busy), so it was
typed again at the waiting prompt (`logs/revert-NOTE.txt`, `screenshots/revert-passphrase-prompt-waiting.png`).
The reverted arm's initramfs is byte-identical to the stock arm's (sha256 `329abcc5...`, `logs/*-kernel-update.txt`).

## Not covered

Real hardware; a no-hostonly or UKI image (by reading dracut, it always packs the SD drivers, so it needs the
device list from the #255 follow-up); Realtek `rtsx_pci` readers (same `mmc_block` by source); USB card readers
(they sit behind sys-usb and are not affected).
