### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0-linux-4.3.26-1.fc41`, `dracut-103-4.fc41`)

### Brief summary

A compromised qube that the user gave an SD card (`qvm-block attach <qube> dom0:mmcblk0`) or a second internal disk can get dom0 to boot a root file system it wrote to that device. The qube writes an unencrypted LVM volume group named `qubes_dom0` with a `root` volume. If the device is still in place at the next boot, LVM in the initramfs activates that volume group. After the user enters the LUKS passphrase, dom0 runs `/sbin/init` from the device as PID 1 under Xen, with the user's LUKS volume unlocked.

I reproduced this under KVM with an emulated PCI SD card reader and separately with a second disk. I wrote the card image on the KVM host. In another run, I wrote to an attached card from a qube but didn't boot from it.

By default, neither device is attached to a qube, and PCI SD card readers stay in dom0. For a card, the initramfs also needs the SD driver. A kernel update adds it if a card was inserted since boot. A no-hostonly initramfs built in dom0 had the driver too.

### Steps to reproduce

1. Write an SD card image with an unencrypted LVM volume group `qubes_dom0` that has a `root` volume, using the reproduction script on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/91922fe7ab2dc47c7c9ad9ef7aaf50be4c8c2957/proofs/QubesOS__qubes-issues__11407-sd-card/README.md). Its `/sbin/init` is a small marker program.
2. Boot an encrypted Qubes OS 4.3.2 install under QEMU/KVM with an emulated PCI SD card reader, with that image as the card.
3. In dom0, rebuild the initramfs the way a kernel update does: `sudo kernel-install add $(uname -r) /boot/vmlinuz-$(uname -r)`
4. Reboot with the card in the slot and enter the normal LUKS passphrase.

For a second disk, skip step 3.

### Expected behavior

dom0 boots its own encrypted root file system.

### Actual behavior

dom0 boots the root file system on the card, and the card's `/sbin/init` runs as PID 1 with the unlocked LUKS volume visible to it.

### Additional information

In the running dom0, LVM uses only the LUKS container listed in `/etc/lvm/devices/system.devices`, the file's sole entry. dracut copies `lvm.conf` and `lvmlocal.conf` into a hostonly initramfs but leaves out the devices file. So the LVM scan at boot covers every disk the initramfs has a driver for: https://github.com/dracut-ng/dracut-ng/blob/3fce598fb45aa5618cdf885eb48cf327104ffcb8/modules.d/90lvm/module-setup.sh#L61-L77

QubesOS/qubes-core-admin-linux#255 adds an LVM devices file to the initramfs. Hostonly images get the host's file. No-hostonly images, such as the one in the signed UKI, get a file built from the LUKS devices on the kernel command line. With that change, LVM ignored the same card (`Volume group "qubes_dom0" not found`) and dom0 booted its own root file system.

Workaround for hostonly images only. It doesn't affect the signed UKI, built outside dom0:

```
echo 'install_optional_items+=" /etc/lvm/devices/system.devices "' | sudo tee /etc/dracut.conf.d/lvm-devices.conf
sudo dracut -f --regenerate-all
sudo lsinitrd | grep system.devices
```

Every rebuilt image contained the devices file. I didn't test booting with the card afterward.

I didn't test Anti Evil Maid. Its source suggests `anti-evil-maid-check-mount-devs` should stop this boot because the root volume isn't on dm-crypt.

Related: QubesOS/qubes-issues#2055 (assign card readers to the USB qube by default).

Proof: [SD card](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/91922fe7ab2dc47c7c9ad9ef7aaf50be4c8c2957/proofs/QubesOS__qubes-issues__11407-sd-card/README.md), [second disk](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md)

<details><summary>Serial console, stock boot with the card left in</summary>

```
[   42.457020] mmc0: new high speed SD card at address 4567
[   42.564878] mmcblk0: mmc0:4567 QEMU! 256 MiB
[  184.938138] EXT4-fs (dm-0): mounted filesystem fd013807-a302-4ae3-84ed-239632a6a142 ro with ordered data mode. Quota mode: none.
[  193.586392] === U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
[  193.648635] U32-HYPERVISOR: xen
[  194.118487] U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
[  194.118936]  (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```

File system `fd013807-...` is on the card, and dom0's own root is `31984903-...`. The marker printed the `U32-...` lines.

</details>

Written with AI assistance: AI models found the bug, ran the tests in KVM virtual machines and wrote this text, with nothing checked by hand.
