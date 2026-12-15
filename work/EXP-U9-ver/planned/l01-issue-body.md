### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0-linux-4.3.26-1.fc41`, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, kernel `6.18.66-2.qubes.fc41.x86_64`; `QubesOS/qubes-core-admin-linux` `main` at `f2120f6` is also affected)

### Brief summary

During installation, Anaconda writes `/etc/lvm/devices/system.devices` restricting dom0 LVM to the encrypted LUKS container (`IDTYPE=crypt_uuid`), so a running dom0 ignores LVM metadata on secondary internal drives. However, `dracut` (`90lvm` and `90qubes-udev`) copies `/etc/lvm/lvm.conf` into the dom0 initramfs without `/etc/lvm/devices/system.devices`.

On a machine with a secondary internal disk visible to the initramfs (such as a second SATA or NVMe drive attached to an untrusted qube via `qvm-block`, a dual-boot drive, or an unmeasured second drive under Anti Evil Maid), an unencrypted `qubes_dom0` volume group with a `root` LV on that second disk is activated by `lvm_scan` as `/dev/mapper/qubes_dom0-root` (`dm-0`) while `dracut` waits at the genuine LUKS passphrase prompt. Once the user enters their LUKS passphrase, `systemd-cryptsetup` unlocks the real encrypted dom0 disk (`/dev/mapper/luks-<UUID>`) and `initrd-switch-root` pivots into the unencrypted secondary disk's `qubes_dom0-root` as dom0 PID 1 with the unlocked LUKS container open in `/dev/mapper`.

### Steps to reproduce

1. Boot Qubes OS 4.3.2 Xen + dom0 kernel + stock encrypted hostonly `initramfs` in a test VM with two SCSI/SATA disks:
   - `sda`: LUKS2 container matching `rd.luks.uuid=luks-<UUID>` containing encrypted `qubes_dom0/root` (with a benign diagnostic `/sbin/init` printing `ENCRYPTED_PRIMARY_DISK_MOUNTED`) and `qubes_dom0/swap`.
   - `sdb`: unencrypted disk containing a PV and VG named `qubes_dom0` with `qubes_dom0/root` (printing `UNENCRYPTED_SECONDARY_DISK_MOUNTED` and listing `/dev/mapper`) and `qubes_dom0/swap`.
2. At the normal LUKS prompt for `luks-<UUID>`, enter the primary disk's passphrase.

### Expected behavior

Initramfs LVM enforces `/etc/lvm/devices/system.devices`, ignores `sdb` before and after LUKS unlock, and mounts `qubes_dom0/root` from the unlocked `luks-<UUID>` container.

### Actual behavior

`lvm_scan` activates `sdb`'s unencrypted `qubes_dom0/root` as `dm-0` before LUKS unlock. After the user unlocks `luks-<UUID>`, `sysroot.mount` mounts `dm-0` (`sdb`) with `luks-<UUID>` unlocked in `/dev/mapper`:

```text
Please enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): ...
[  OK  ] Finished systemd-cryptsetup@luks-40b2c296-9944-486c-b67c-261fef8c126e.service.
[   17.751393] EXT4-fs (dm-0): mounted filesystem 1a192972-c9e0-451a-bce0-7772eb583ac9 ro with ordered data mode.
=== L01-INIT-RESULT: UNENCRYPTED_SECONDARY_DISK_MOUNTED ===
L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
L01-MAPPER: qubes_dom0-swap
L01-MAPPER: qubes_dom0-root
```

### Additional information

USB mass-storage modules are not included in a default hostonly initramfs (unless Qubes itself was installed onto USB), so this requires a disk on a bus present in the dom0 kernel/initramfs (`ahci`/`sd_mod` built-in SATA, `virtio_scsi`, or `nvme` on NVMe systems).

Workaround on existing R4.3 systems: add `install_optional_items+=" /etc/lvm/devices/system.devices "` to `/etc/dracut.conf.d/qubes-lvm-devices.conf` and regenerate the initramfs with `sudo dracut -f --regenerate-all`.

Fix PR: `<PR_URL>`. Full test logs: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md).

<details><summary>Observed Xen + R4.3.2 dom0 initramfs console trace (before and after fix)</summary>

```text
=== Stock R4.3.2 initramfs with sda (LUKS) + sdb (unencrypted qubes_dom0 VG) ===
[    0.259414] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
         Starting [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook...
[    5.116538] sd 6:0:1:0: [sdb] Attached SCSI disk
[    5.123433] sd 6:0:0:0: [sda] Attached SCSI disk
[[0;32m  OK  [0m] Found device [0;1;39mdev-disk-by\x2duuid-4…61fef8c126e.device[0m - QEMU_HARDDISK.
[0;1;39mPlease enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): (press TAB for no echo) [0m                        ••••••••••••••••••
[[0;32m  OK  [0m] Finished [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook.
[   17.751393] EXT4-fs (dm-0): mounted filesystem 1a192972-c9e0-451a-bce0-7772eb583ac9 ro with ordered data mode. Quota mode: none.
[[0;32m  OK  [0m] Stopped [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook.
=== L01-INIT-RESULT: UNENCRYPTED_SECONDARY_DISK_MOUNTED ===
L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
L01-MAPPER: qubes_dom0-swap
L01-MAPPER: qubes_dom0-root
L01-MAPPER: control

=== R4.3.2 initramfs with /etc/lvm/devices/system.devices included ===
[    0.249712] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
         Starting [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook...
[    5.110883] sd 6:0:0:0: [sda] Attached SCSI disk
[    5.126845] sd 6:0:1:0: [sdb] Attached SCSI disk
[[0;32m  OK  [0m] Found device [0;1;39mdev-disk-by\x2duuid-4…61fef8c126e.device[0m - QEMU_HARDDISK.
[    4.471435] dracut-initqueue[574]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[    4.487121] dracut-initqueue[574]:   Volume group "qubes_dom0" not found
[    4.495547] dracut-initqueue[574]:   Cannot process volume group qubes_dom0
[0;1;39mPlease enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): (press TAB for no echo) [0m                        ••••••••••••••••••
[    9.772901] dracut-initqueue[763]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[[0;32m  OK  [0m] Found device [0;1;39mdev-mapper-qubes_dom0…vice[0m - /dev/mapper/qubes_dom0-root.
[[0;32m  OK  [0m] Finished [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook.
[   11.166233] EXT4-fs (dm-1): mounted filesystem b4234e79-cb7b-4b43-968e-1bc3086f2756 ro with ordered data mode. Quota mode: none.
[[0;32m  OK  [0m] Stopped [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook.
=== L01-INIT-RESULT: ENCRYPTED_PRIMARY_DISK_MOUNTED ===
L01-MAPPER: qubes_dom0-swap
L01-MAPPER: qubes_dom0-root
L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
L01-MAPPER: control
```

</details>

Written with AI assistance.
