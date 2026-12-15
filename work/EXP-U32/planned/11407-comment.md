A PCI SD card reader is another way to reach this, and it needs no write to an internal disk.

The reader stays in dom0 (`qubes-pciback.sh` hides only network and USB controllers), and hostonly dracut packs the drivers that are loaded when it runs. Once any card has been used since boot, `mmc_block` is loaded, so the next kernel update puts the SD stack into the initramfs. From then on a card left in the slot at boot is scanned like a second disk. With an unencrypted `qubes_dom0` VG on the card, dom0 booted the card's root after the normal passphrase, and the card's init could read the unlocked LUKS volume (nested 4.3.2 lab, emulated `sdhci-pci` reader, kernel `6.18.64-1`, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`):

```
EXT4-fs (dm-0): mounted filesystem fd013807-a302-4ae3-84ed-239632a6a142 ro with ordered data mode. Quota mode: none.
=== U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```

So the "USB disks don't work for this" note in the description holds for USB only. PCI card readers are not behind sys-usb, and someone with brief access only has to put a card in the slot.

With #255 applied, the same card and steps boot the encrypted root: before the passphrase the initramfs logs `Volume group "qubes_dom0" not found` for the card. No-hostonly images always contain the SD drivers, so they depend on the no-hostonly follow-up for #255 in the same way.

Test record: <PROOF_URL>

Written with AI assistance.
