# Facts: QubesOS/qubes-issues#11407 (edit of our open issue, in place)

Title (stays): dom0 boots an untrusted root file system from a second disk or SD card [sec:mid]
Template: Bug report (Markdown template), six headings exactly. The issue has no comments.

## Security grounds (open the Brief summary with them)
- Attacker: a malicious qube that the user gave an SD card (`qvm-block attach <qube> dom0:mmcblk0`) or a second internal disk. It controls the contents of that device.
- What it does: it writes an unencrypted LVM volume group named `qubes_dom0` with a `root` volume to the device.
- Boundary: qube to dom0. If the device is still in place at the next boot, LVM in the initramfs activates that volume group, and after the user types the LUKS passphrase, dom0 runs `/sbin/init` from the device's root volume as PID 1 under Xen, with the user's LUKS volume unlocked.
- Precondition and how common: the user attached the card or disk to a qube, and it is still there at the next boot. A default install attaches neither. A PCI SD card reader stays in dom0 on a default install (unlike network and USB controllers); for a card, the initramfs also needs the SD driver, which a kernel update adds if a card was inserted since boot. A no-hostonly initramfs built in dom0 had the driver too, and the signed UKI uses a no-hostonly initramfs.
- Shown: under KVM with an emulated PCI SD card reader, a card image written outside dom0 (on the KVM host, not from a qube) was booted as dom0's root after a `kernel-install` rebuild and the normal passphrase. Its test init ran as PID 1 under Xen and read the unlocked LUKS volume. The same happened with a second disk instead of the card. In a separate run, a qube wrote to an attached card, but a card written that way was not booted. Not tested: physical hardware, the signed UKI itself.

## Steps (as run; scripts are on the proof page)
1. In a throwaway Linux VM with gcc, a static C library and the LVM tools, run `scripts/mkcard-c09.sh` from the proof page as root, with `OUT` set to the absolute path of an empty directory. It builds `init-boot.c` into a static test program and writes a raw card image with an unencrypted volume group `qubes_dom0` and that program as `/sbin/init` on its root volume.
2. Run an encrypted Qubes OS 4.3.2 install under QEMU/KVM with an emulated PCI SD card reader (`-device sdhci-pci,id=sdhci0 -drive if=none,id=sdcard -device sd-card,drive=sdcard,id=sdcard0`). Insert the image as the card with the QMP command `blockdev-change-medium` and the device id `sdcard0`.
3. In dom0, rebuild the initramfs as a kernel update does: `sudo kernel-install add $(uname -r) /boot/vmlinuz-$(uname -r)`
4. Reboot with the card in the slot and enter the normal LUKS passphrase.
- With a second disk instead of the card, step 3 isn't needed.

## Expected / Actual (observations)
- Expected: dom0 boots its own encrypted root file system.
- Actual: dom0 boots the root file system on the card; the test init from the card runs as PID 1 under Xen and reads the unlocked LUKS volume (serial console lines below).

## Cause (one permalink)
- The running dom0 uses LVM only on its LUKS container, because its devices file `/etc/lvm/devices/system.devices` lists only that container. dracut's LVM module copies `lvm.conf` and `lvmlocal.conf` into a hostonly initramfs, but not the devices file, so the LVM scan at boot covers every disk the initramfs has a driver for: https://github.com/dracut-ng/dracut-ng/blob/3fce598fb45aa5618cdf885eb48cf327104ffcb8/modules.d/90lvm/module-setup.sh#L61-L77
- QubesOS/qubes-issues#2055 tracks assigning card readers to the USB qube by default.

## Workaround (commands ran as written as the dom0 user on Qubes OS 4.3.2; each image then had the file)
```
echo 'install_optional_items+=" /etc/lvm/devices/system.devices "' | sudo tee /etc/dracut.conf.d/lvm-devices.conf
sudo dracut -f --regenerate-all
sudo lsinitrd | grep system.devices
```
- It doesn't change the signed UKI, which dom0 doesn't build. A boot with a card after these commands wasn't run; the hostonly runs with the devices file in the initramfs show LVM ignoring the card.

## Anti Evil Maid (one sentence at most)
- Not tested. By its source, the `anti-evil-maid-check-mount-devs` service, which runs after the LUKS unlock and before the root file system is mounted, should stop this boot, because the root volume isn't on dm-crypt.

## Fix
- Our PR QubesOS/qubes-core-admin-linux#255 (open, under review) carries the explanation: it puts an LVM devices file into the initramfs, for hostonly images from the host's file and for no-hostonly images such as the signed UKI from the LUKS devices on the kernel command line. With the devices file in the initramfs, LVM ignored the same card (`Volume group "qubes_dom0" not found`) and dom0 booted its own root file system.

## Releases
- Affected: Qubes OS 4.3.2 (`qubes-core-dom0-linux-4.3.26-1.fc41`, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`).

## Proof
- SD card runs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ad32ccceb3f2fd490410860365f68cdbc9a52e27/proofs/QubesOS__qubes-issues__11407-sd-card/README.md
- Second disk: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md

## Decisive trace lines (one fold under Additional information, verbatim serial console of the stock boot with the card left in)
```
[   42.457020] mmc0: new high speed SD card at address 4567
[   42.564878] mmcblk0: mmc0:4567 QEMU! 256 MiB
[  184.938138] EXT4-fs (dm-0): mounted filesystem fd013807-a302-4ae3-84ed-239632a6a142 ro with ordered data mode. Quota mode: none.
[  193.586392] === U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
[  193.648635] U32-HYPERVISOR: xen
[  194.118487] U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
[  194.118936]  (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```
(The file system `fd013807-...` is on the card; dom0's own root is `31984903-...`. The `U32-...` lines are the test init's own output.)

## Notes for the writer
- Our PR is open and carries the explanation, so the issue stays short and points to it. The current body is long (Additional information narrates); cut it to pointers.
- Release line under "Qubes OS release": Qubes OS 4.3.2 (`qubes-core-dom0-linux-4.3.26-1.fc41`, `dracut-103-4.fc41`).
- No mentions of people. No lab or host names.
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the tests in KVM virtual machines and wrote this text, with nothing checked by hand.
