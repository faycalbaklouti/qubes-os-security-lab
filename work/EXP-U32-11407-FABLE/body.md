### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0-linux-4.3.26-1.fc41`, `dracut-103-4.fc41`)

### Brief summary

A malicious qube could make dom0 boot a root file system that the qube wrote, with the user's LUKS volume unlocked. The qube controls the contents of an SD card or a second internal disk that the user has attached to it with `qvm-block`. On that device, the qube creates an unencrypted volume group named `qubes_dom0` with a `root` volume. If the card or disk is still in place at the next boot, the initramfs can activate that volume group while it waits for the passphrase. After the user types the passphrase, dom0 runs `/sbin/init` from that root volume as PID 1 under Xen.

For an SD card, this needs a PCI card reader, which stays in dom0 on a default install, and an initramfs with the SD driver. A kernel update adds the driver to the initramfs if a card has been inserted since boot. The no-hostonly initramfs I tested included the driver too, and the signed UKI uses no-hostonly mode.

I reproduced the boot from such a card under KVM, with an emulated PCI SD card reader and a card image written outside dom0. I didn't test physical hardware or the signed UKI itself. In a separate run, a qube wrote to an attached card, but I didn't boot a card written that way.

### Steps to reproduce

1. In a throwaway Linux VM with gcc, a static C library and the LVM tools, run `scripts/mkcard-c09.sh` from the records below as root, with `OUT` set to the absolute path of an empty directory. The script compiles `init-boot.c` from the same folder into a static test program. Then it writes a raw card image with an unencrypted volume group named `qubes_dom0` and that program as `/sbin/init` on the root volume.
2. Run an encrypted Qubes OS 4.3.2 install under QEMU/KVM with an emulated PCI SD card reader (`-device sdhci-pci,id=sdhci0 -drive if=none,id=sdcard -device sd-card,drive=sdcard,id=sdcard0`). Insert the image as the card with the QMP command `blockdev-change-medium` and the device id `sdcard0`.
3. In dom0, rebuild the initramfs as a kernel update does: `sudo kernel-install add $(uname -r) /boot/vmlinuz-$(uname -r)`.
4. Reboot with the card in the slot and enter the normal LUKS passphrase.

I also reproduced this with a second disk instead of the card, without step 3.

### Expected behavior

dom0 boots its own encrypted root file system.

### Actual behavior

dom0 boots the root file system on the card. The test init from the card runs as PID 1 under Xen and can read the unlocked LUKS volume:

```
[  184.938138] EXT4-fs (dm-0): mounted filesystem fd013807-a302-4ae3-84ed-239632a6a142 ro with ordered data mode. Quota mode: none.
[  193.586392] === U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
[  193.648635] U32-HYPERVISOR: xen
[  194.118487] U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
[  194.118936]  (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```

### Additional information

The running dom0 uses LVM only on its LUKS container, because its devices file, `/etc/lvm/devices/system.devices`, lists only that container. dracut doesn't copy the file into the initramfs, so the LVM scan at boot covers every disk the initramfs has a driver for. At boot, Qubes OS hides network controllers from dom0, and USB controllers too with the default `rd.qubes.hide_all_usb` option, but not a PCI SD card reader. QubesOS/qubes-issues#2055 tracks assigning card readers to the USB qube by default.

Someone with brief physical access could insert such a card too. The card leaves the installed boot files unchanged. So the signed UKI would still pass its signature check, and Anti Evil Maid would still show its secret before the passphrase prompt.

I didn't test Anti Evil Maid, but its source shows that a later check should stop this boot. The `anti-evil-maid-check-mount-devs` service runs after the LUKS unlock and before the root file system is mounted. It stops the boot when the root volume isn't on dm-crypt.

To work around the bug, include the devices file in the initramfs that dom0 builds:

```
echo 'install_optional_items+=" /etc/lvm/devices/system.devices "' | sudo tee /etc/dracut.conf.d/lvm-devices.conf
sudo dracut -f --regenerate-all
sudo lsinitrd | grep system.devices
```

The workaround doesn't change the signed UKI, which dom0 doesn't build.

QubesOS/qubes-core-admin-linux#255 proposes a fix. With the devices file included, LVM ignored the same card (`Volume group "qubes_dom0" not found`) and dom0 booted its own root file system.

The test records are [SD card runs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ad32ccceb3f2fd490410860365f68cdbc9a52e27/proofs/QubesOS__qubes-issues__11407-sd-card/README.md), [second disk](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md) and [second disk, initramfs built in dom0](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f98c00df6c463663fb54d5d91c50dabd32854768/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices-dom0-built/README.md).

<details><summary>SD card run: dom0 before and after the kernel-update rebuild, then the boot with the card left in</summary>

A script from the records ran in dom0 with the card inserted. It listed the SD controller, the card and the loaded MMC modules. Then it recorded the hash and the MMC and SD drivers of the initramfs, before and after the `kernel-install` rebuild. The old initramfs had no such driver, so no `before:` line appears.

```
### SD controller, card and loaded MMC modules
00:05.0 SD Host controller [0805]: Red Hat, Inc. PCI SD Card Host Controller Interface [1b36:0007]
	Subsystem: Red Hat, Inc. Device [1af4:1100]
	Kernel driver in use: sdhci-pci
	Kernel modules: sdhci_pci
NAME                                                                          SIZE TYPE  FSTYPE      LABEL
mmcblk0                                                                       256M disk  LVM2_member
mmc_block              69632  0
sdhci_pci             118784  0
sdhci_uhs2             40960  1 sdhci_pci
sdhci                 110592  2 sdhci_uhs2,sdhci_pci
cqhci                  40960  1 sdhci_pci
mmc_core              315392  5 sdhci_uhs2,sdhci,cqhci,mmc_block,sdhci_pci

### /boot before
b0b0ef5c4e07dc28316b574d1e899c3b55967b020d3bd871384c5e1e8c12871f  /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img

### kernel-install add 6.18.64-1.qubes.fc41.x86_64 /boot/vmlinuz-6.18.64-1.qubes.fc41.x86_64 (as in qubes-linux-kernel kernel.spec.in %posttrans)
kernel-install exit=0 after 381 s

### /boot after
329abcc521904ca82bda8d3de7989c97846f1b8117a956f2aa161c00f0e22b0f  /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img

### storage drivers in the regenerated initramfs
after: usr/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/mmc/core/mmc_block.ko
after: usr/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/mmc/core/mmc_core.ko
after: usr/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/mmc/host/cqhci.ko
after: usr/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/mmc/host/sdhci.ko
after: usr/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/mmc/host/sdhci-pci.ko
after: usr/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/mmc/host/sdhci-uhs2.ko
(end of list)
system.devices entries in initramfs: 0
```

Reboot with the card left in, passphrase typed (serial console):

```
[   42.457020] mmc0: new high speed SD card at address 4567
[   42.564878] mmcblk0: mmc0:4567 QEMU! 256 MiB
[  184.938138] EXT4-fs (dm-0): mounted filesystem fd013807-a302-4ae3-84ed-239632a6a142 ro with ordered data mode. Quota mode: none.
[  188.175534] systemd-journald[232]: Received SIGTERM from PID 1 (systemd).
[  193.586392] === U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
[  193.648635] U32-HYPERVISOR: xen
[  194.118481] U32-MAPPER: qubes_dom0-root
[  194.118487] U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
[  194.118936]  (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```

</details>

Models used: finding by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Carbon, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5 and Claude Fable 5.2.

Written with AI assistance.
