### Qubes OS release

Qubes OS 4.3.2 (`dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`)

### Brief summary

The dom0 initramfs activates a volume group named `qubes_dom0` from any internal disk, not only from the LUKS container dom0 was installed on. If a second SATA or NVMe disk carries an unencrypted `qubes_dom0` VG with a `root` LV, the initramfs activates it while waiting for the passphrase. After the user unlocks the real disk, dom0 boots from the attacker's root filesystem, with the user's LUKS container unlocked and available to it.

A running dom0 is protected from this: LVM's devices file `/etc/lvm/devices/system.devices` lists only the dom0 LUKS container (`IDTYPE=crypt_uuid`), so LVM in dom0 ignores PVs on other disks. But `dracut` doesn't copy that file into the initramfs (upstream `90lvm` only copies `lvm.conf` and `lvmlocal.conf`), so LVM in the initramfs scans every disk.

Who can set this up: anything that can write to a second internal disk. For example, a qube that the disk (or a partition of it) was attached to with `qvm-block`, another OS on a dual-boot disk, or someone with brief physical access on an Anti Evil Maid setup (AEM measures the boot files, not other disks). The attack takes effect on the next boot. USB disks don't work for this: a default hostonly initramfs has no USB storage driver.

### Steps to reproduce

1. On a two-disk machine (or VM) with an encrypted R4.3.2 install on the first disk, write an unencrypted LVM layout to the second disk from outside dom0, for example in a qube the disk is attached to (`DISK=/dev/xvdi` there):
   ```
   pvcreate $DISK
   vgcreate qubes_dom0 $DISK
   lvcreate -L 128M -n root qubes_dom0
   lvcreate -L 32M -n swap qubes_dom0
   mkfs.ext4 /dev/qubes_dom0/root    # then put any /sbin/init on it
   ```
2. Reboot and enter the normal LUKS passphrase.

### Expected behavior

The initramfs uses only the devices in `/etc/lvm/devices/system.devices`, so it boots the encrypted dom0 root and ignores `sdb`.

### Actual behavior

It boots `sdb`'s root. Serial console of a dom0 initramfs from a 4.3.2 install, booted with Xen 4.19.6 in KVM (`sda` encrypted dom0, `sdb` as above, a test `/sbin/init` on each root; excerpt):

```
Please enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): (press TAB for no echo)
[   17.612245] EXT4-fs (dm-0): mounted filesystem 8634598d-ed5a-4967-9be8-8c2e3e2e9d00 ro with ordered data mode. Quota mode: none.
=== L01-INIT-RESULT: UNENCRYPTED_SECONDARY_DISK_MOUNTED ===
L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
L01-MAPPER: qubes_dom0-swap
L01-MAPPER: qubes_dom0-root
```

With `system.devices` included in the same initramfs, LVM rejects `sdb` (`Volume group "qubes_dom0" not found`) and boots the encrypted root.

### Additional information

Workaround: add the file to the initramfs and rebuild it.
```
echo 'install_optional_items+=" /etc/lvm/devices/system.devices "' | sudo tee /etc/dracut.conf.d/lvm-devices.conf
sudo dracut -f --regenerate-all
lsinitrd | grep system.devices
```
If dom0 is later moved to a different disk, the devices file needs updating (`lvmdevices`) before the next boot; the running dom0 already depends on it the same way.

Fix: <PR_URL>. Records: [first run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md), [re-run with a dom0-built initramfs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f98c00df6c463663fb54d5d91c50dabd32854768/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices-dom0-built/README.md).

Written with AI assistance.
