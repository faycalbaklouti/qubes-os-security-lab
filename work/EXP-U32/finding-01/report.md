# Finding 01: an SD card left in the reader is booted as dom0's root after a kernel update

Status: security candidate, SD-card path of our open QubesOS/qubes-issues#11407 (not a new root cause).
Upstream action proposed: a comment on #11407 (planned text in `../planned/11407-comment.md`), no new issue.
Fix: our open QubesOS/qubes-core-admin-linux#255 covers hostonly images (tested here, see the table); the
no-hostonly/UKI follow-up that marmarek asked for on #255 must cover SD cards too, because those images always
contain the SD drivers.

## What happens

On a laptop with a PCI SD card reader, the reader stays in dom0 (`qubes-pciback.sh` hides only network and USB
controllers). dom0's initramfs is built in hostonly mode, which packs the drivers that are loaded when it is built.
After any card has been used in the reader, `mmc_block` stays loaded, so the next kernel update puts the whole SD
stack into the initramfs. From then on the initramfs reads SD cards at boot, and its LVM ignores dom0's LVM devices
file (the bug in #11407). A card with an unencrypted volume group named `qubes_dom0` and a `root` volume is
activated, and when the user types their normal disk passphrase, dom0 boots the card's root file system with the
user's LUKS container unlocked and readable.

Compared with the second-disk case in #11407, nothing has to be written to an internal disk: the card goes into
the external slot. The #11407 text says "USB disks don't work for this", which is true for USB, but PCI SD readers
are not behind sys-usb.

## Who can do it, and when

- Attacker: someone with brief physical access to the machine while it is off (evil maid), who inserts a crafted SD
  card, or swaps the card the owner keeps in the slot. Anti Evil Maid does not help: GRUB, Xen, the kernel and the
  initramfs are unchanged, so the AEM secret is shown as usual. The card itself isn't measured.
- Preconditions: a PCI SD reader in dom0 (default on R4.3.2: class 0805 `sdhci-pci` and class ff00 Realtek readers
  are not hidden); `mmc_block` in the initramfs (true after any initramfs rebuild, such as a kernel update, that ran
  after a card was used since boot, and always true for no-hostonly images); the card in the slot at boot; the user
  enters the passphrase.
- Effect: code from the card runs as dom0's PID 1 under Xen, with the user's decrypted disk available to it.

## Evidence (live, nested Qubes OS 4.3.2 lab on aws4, KSM on at L0)

dom0: kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`,
`qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41`. Emulated `sdhci-pci`
reader (PCI class 0805, bound to `sdhci-pci` in dom0 with the default `rd.qubes.hide_all_usb`). The card `c09`
(`poc/mkcard-c09.sh`, sha256 `7b4cd932e16b9749bee13772115513a74740c62bb7a1b408de542a703bff0bb2`) holds a VG named
`qubes_dom0` with LVs `root` (ext4 `fd013807-a302-4ae3-84ed-239632a6a142`, label `u32cardroot`, whose `/sbin/init`
is the harmless diagnostic program `poc/init-boot.c`) and `swap`.

| Arm | Initramfs built by `kernel-install add` with the card inserted | Next boot, card left in, normal passphrase typed |
|---|---|---|
| Stock (`boot-stock2`, dom0 boot_id `02362ef0-...` before, `be77be82-...` after) | `mmc_block`, `mmc_core`, `sdhci`, `sdhci-pci`, `sdhci-uhs2`, `cqhci` packed (the installer-built image had none); no `system.devices` | **card's root booted**: `EXT4-fs (dm-0): mounted filesystem fd013807-... ro`, `=== U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===`, `U32-HYPERVISOR: xen`, `U32-MAPPER: luks-40b2c296-... (readable, sector 1 starts with "LABELONE", type "LVM2 001")` |
| #255 applied (`boot-p255`, udev rule stock; dom0 boot_id `168cfb60-...` before, `3d680fbf-...` after) | SD stack packed; `etc/lvm/devices/system.devices` included | **dom0's own root**: before the passphrase `Scanning devices mmcblk0 for LVM logical volumes qubes_dom0/root`, `Volume group "qubes_dom0" not found`; after it `Scanning devices dm-0 mmcblk0 ...`, `qubes_dom0/root thin`; `EXT4-fs (dm-4): mounted filesystem 31984903-...` (dom0's root); running dom0 logs `/dev/mmcblk0 excluded: device is not in devices file` |
| udev rule from finding 02 (`boot-udevfix`, dom0 boot_id `73bc3ba6-...` before, `d738af44-...` after) | SD stack still packed; the new rule is inside (`SUBSYSTEMS=="mmc", ATTRS{removable}=="removable", ...`); no `system.devices` | **dom0's own root**: `/dev/mapper/qubes_dom0-root` on `luks-40b2c296-...` (`sda3`); only dom0's own device-mapper devices; the card is present (`/dev/mmcblk0`) but not probed |
| Both reverted (`boot-revert`, stock rule and stock 90qubes-udev; dom0 boot_id `3d680fbf-...` before) | SD stack packed, no `system.devices`, no SD rule | **card's root booted again**: `EXT4-fs (dm-0): mounted filesystem fd013807-...` (the boot script typed the passphrase before the prompt appeared under host load; it was typed again at the waiting prompt, `boot-revert/NOTE.txt`, `stuck-1327.png`) |

The decrypted LUKS mapping was readable by the card's init: its first sector after the header is dom0's LVM PV
label (`LABELONE` / `LVM2 001`). The diagnostic init only prints what it sees and powers the machine off after 120 s.

Files: `poc/boot-stock2/kernel-update.txt` (modules before and after, grub.cfg unchanged, audit during the update),
`poc/boot-stock2/com1-this-boot.log` (serial console of the boot), `poc/boot-stock2/card-init-screen.png` (whole VGA
screen at the end), `poc/boot-stock2/after-unlock-*.png`, `poc/phase-stock2.log` (QMP commands and steps),
scripts `poc/boottest.sh`, `poc/u32-kernel-update.sh`, `poc/mkcard-c09.sh`, `poc/init-boot.c`.

Not shown: real hardware; a no-hostonly/UKI image (by reading dracut, it always packs the SD stack); the
`rtsx_pci` path (same `mmc_block`, by source); a USB card reader (sits in sys-usb, not affected).

## Am I affected?

    lspci -nnk | grep -A3 -i -E 'SD Host|card reader'      # a reader bound to sdhci-pci / rtsx_pci in dom0
    lsinitrd /boot/initramfs-$(uname -r).img | grep -E 'mmc_block|sdhci|rtsx'
    lsinitrd /boot/initramfs-$(uname -r).img | grep -c system.devices   # 0 = initramfs LVM scans every disk

Affected if the reader is in dom0, `mmc_block` is in the initramfs and `system.devices` is not.

## Workaround

The #11407 workaround covers this path too: put the devices file into the initramfs and rebuild it.

    echo 'install_optional_items+=" /etc/lvm/devices/system.devices "' | sudo tee /etc/dracut.conf.d/lvm-devices.conf
    sudo dracut -f --regenerate-all
    lsinitrd | grep system.devices

Hiding the reader from dom0 (`rd.qubes.hide_pci=<BDF>`, and giving it to sys-usb where passthrough works) also
removes this path.
