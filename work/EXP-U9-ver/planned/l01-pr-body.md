Include `/etc/lvm/devices/system.devices` in hostonly dom0 initramfs images so initramfs LVM enforces the same `IDTYPE=crypt_uuid` device allowlist as the running dom0.

Anaconda writes `/etc/lvm/devices/system.devices` binding dom0 LVM to the encrypted LUKS container (`CRYPT-LUKS2-<UUID>`), which prevents a running dom0 from scanning LVM metadata written to secondary disks. Upstream `dracut` (`90lvm`) installs `/etc/lvm/lvm.conf` and `/etc/lvm/lvmlocal.conf` into the initramfs without `system.devices`.

Without `system.devices` in the initramfs, `64-lvm.rules` and `lvm_scan` scan every disk visible to the dom0 kernel/initramfs (`ahci` SATA is built in; `nvme` is present on NVMe installs) while `dracut` waits at the LUKS passphrase prompt. If a secondary internal disk (for example a drive passed to an untrusted qube via `qvm-block`, a dual-boot drive, or an unmeasured second drive under Anti Evil Maid) carries an unencrypted volume group named `qubes_dom0` with a `root` LV, `lvm_scan` activates `/dev/mapper/qubes_dom0-root` (`dm-0`) from that disk before LUKS unlock. Once the user enters their real passphrase at the genuine LUKS prompt, `systemd-cryptsetup` unlocks `luks-<UUID>` and `sysroot.mount` pivots into the already-active unencrypted `qubes_dom0-root` with the unlocked `luks-<UUID>` volume exposed in `/dev/mapper`.

`90qubes-udev/module-setup.sh` now runs `inst_simple -H /etc/lvm/devices/system.devices` when `$hostonly` is set and the file is readable (`[[ -r ... ]]`). Non-hostonly builds omit it, Btrfs/non-LVM installs without `system.devices` skip it, and non-root `dracut` runs (`QubesOS/qubes-issues#8206`, `/etc/lvm/devices` is `0700`) exit 0 without error.

Tested under KVM by booting Qubes OS 4.3.2 Xen `4.19.6`, dom0 kernel `6.18.66-2.qubes.fc41.x86_64`, and the stock R4.3.2 encrypted dom0 `initramfs` (`dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, `cryptsetup-2.8.1-1.fc41`) with an encrypted primary LUKS2 disk (`sda`) and an unencrypted secondary disk (`sdb`) carrying a `qubes_dom0` VG, plus `dracut-103-4.fc41` module packaging tests in a Fedora 41 container. Not tested: a full multi-service dom0 reboot on physical two-disk bare-metal hardware. Full logs: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md).

| Run | Initramfs | Disks Attached | Pre-LUKS `lvm_scan` on `sdb` | Root Mounted after LUKS Unlock |
|---|---|---|---|---|
| Control | Stock R4.3.2 `initramfs` | `sda` (LUKS) only | n/a | `dm-1`: `ENCRYPTED_PRIMARY_DISK_MOUNTED` |
| Before (stock) | Stock R4.3.2 `initramfs` | `sda` (LUKS) + `sdb` (unencrypted `qubes_dom0`) | Activated `sdb` as `dm-0` | **`dm-0`: `UNENCRYPTED_SECONDARY_DISK_MOUNTED`** (`luks-<UUID>` open in `/dev/mapper`) |
| After (this PR) | R4.3.2 `initramfs` + `system.devices` | `sda` (LUKS) + `sdb` (unencrypted `qubes_dom0`) | Rejected (`Volume group "qubes_dom0" not found`) | **`dm-1`: `ENCRYPTED_PRIMARY_DISK_MOUNTED`** |

Cherry-picks cleanly to `release4.3` (`git merge-tree` clean) and does not conflict with open `qubes-core-admin-linux` PRs. Note that existing installations only pick up the file once their initramfs is regenerated (for example on the next kernel update or `dracut -f --regenerate-all`).

Fixes QubesOS/qubes-issues#<ISSUE_NUMBER>

<details><summary>Before: stock R4.3.2 dom0 initramfs with sda (LUKS) + sdb (unencrypted qubes_dom0 VG)</summary>

```text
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
```

</details>

<details><summary>After: R4.3.2 dom0 initramfs with /etc/lvm/devices/system.devices included</summary>

```text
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

<details><summary>Control: single encrypted disk boot</summary>

```text
[    0.249746] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
         Starting [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook...
[    4.996440] sd 6:0:0:0: [sda] Attached SCSI disk
[[0;32m  OK  [0m] Found device [0;1;39mdev-disk-by\x2duuid-4…61fef8c126e.device[0m - QEMU_HARDDISK.
[0;1;39mPlease enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): (press TAB for no echo) [0m                        ••••••••••••••••••
[[0;32m  OK  [0m] Found device [0;1;39mdev-mapper-qubes_dom0…vice[0m - /dev/mapper/qubes_dom0-root.
[[0;32m  OK  [0m] Finished [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook.
[    8.899983] EXT4-fs (dm-1): mounted filesystem b4234e79-cb7b-4b43-968e-1bc3086f2756 ro with ordered data mode. Quota mode: none.
[[0;32m  OK  [0m] Stopped [0;1;39mdracut-initqueue.service[0m - dracut initqueue hook.
=== L01-INIT-RESULT: ENCRYPTED_PRIMARY_DISK_MOUNTED ===
L01-MAPPER: qubes_dom0-swap
L01-MAPPER: qubes_dom0-root
L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
L01-MAPPER: control
```

</details>

<details><summary>Fedora 41 dracut-103-4.fc41 90qubes-udev packaging and regression checks</summary>

```text
dracut-103-4.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
=== 1. Stock 90qubes-udev/module-setup.sh (hostonly) ===
dracut[W]: Running in hostonly mode in a container!
dracut[E]: No '/dev/log' or 'logger' included for syslog logging
stock system.devices entries: 0
=== 2. Patched 90qubes-udev/module-setup.sh (hostonly) ===
dracut[W]: Running in hostonly mode in a container!
dracut[E]: No '/dev/log' or 'logger' included for syslog logging
patched-hostonly system.devices entries: 1
# LVM uses devices listed in this file.
VERSION=1.1.5
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
=== 3. Regression: Patched 90qubes-udev/module-setup.sh (--no-hostonly) ===
dracut[E]: No '/dev/log' or 'logger' included for syslog logging
patched-nohostonly system.devices entries: 0
=== 4. Regression: Non-root dracut build with 0700 /etc/lvm/devices (qubes-issues#8206) ===
dracut[W]: Running in hostonly mode in a container!
grep: /etc/shadow: Permission denied
ldconfig: need absolute file name for configuration file when using -r
dracut[E]: ldconfig might need uid=0 (root) for chroot()
nonroot exit=0, system.devices entries: 0
```

</details>

Written with AI assistance.
