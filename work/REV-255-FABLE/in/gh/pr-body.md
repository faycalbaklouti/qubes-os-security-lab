Copy `/etc/lvm/devices/system.devices` into hostonly dom0 initramfs images, so LVM in the initramfs uses the same device list as the running dom0.

Without it, the initramfs activates a `qubes_dom0` VG from any internal disk. An unencrypted `qubes_dom0/root` on a second disk (written by a qube the disk was attached to, a dual-boot OS, or an evil maid) gets activated while the initramfs waits for the passphrase, and dom0 then boots from it with the real LUKS container unlocked. Details in QubesOS/qubes-issues#11407.

Upstream dracut's `90lvm` copies `lvm.conf` and `lvmlocal.conf` but not the devices file, so the change goes into Qubes' own dracut module. `-H` keeps the file out of non-hostonly images (such as anything built on a build host), and the `-r` test skips it when there's no devices file (Btrfs installs) or when dracut runs as a user who can't read `/etc/lvm/devices`.

Trade-offs worth knowing:

- The initramfs now gets the IDs as they were when it was built. On a default (encrypted) install the entry is `IDTYPE=crypt_uuid`, which stays the same when the disk moves to another port or is cloned. Unencrypted installs get `sys_wwid` or similar; if such a dom0 is cloned to a new disk, the root VG is no longer found in the initramfs and `lvmdevices` has to be fixed from the dracut shell. The running dom0 already ignores its own VG in that case, so the fix is needed either way; it just has to happen earlier.
- If a PV is added to `qubes_dom0` later, the initramfs sees it only after it's regenerated, same as for a new LUKS device.
- The devices file is created by LVM on the first boot after install, so the initramfs written by the installer doesn't have it. Existing installs get it with the next kernel update or `dracut -f --regenerate-all`.
- `lvm_scan` logs `Please remove the lvm.conf filter, it is ignored with the devices file.` on each boot, because it appends its own `filter` to `lvm.conf`. It's harmless.

Tested on a Qubes OS 4.3.2 dom0 (`dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`): `dracut` with the patched module builds an image that differs from the stock one only by `etc/lvm/devices/system.devices`. That dom0's Xen 4.19.6, kernel `6.18.66-2.qubes.fc41` and both initramfs images were then booted in KVM with an encrypted `sda` (same LUKS UUID and PVID as the dom0) and an unencrypted `sdb` holding its own `qubes_dom0` VG:

| initramfs | Disks | Root after entering the passphrase |
|---|---|---|
| stock | sda + sdb | `sdb`'s unencrypted root (`dm-0`) |
| patched | sda + sdb | encrypted root (`dm-1`); `sdb` rejected: `Volume group "qubes_dom0" not found` |
| patched | sda only | encrypted root (`dm-1`) |

The module was also run in a Fedora 41 container with `--hostonly`, `--no-hostonly` and as a non-root user (file included only in the first case, exit 0 in all three). Not tested: a full dom0 boot past the initramfs, a real two-disk machine, an unencrypted install, Btrfs.

No conflict with the open PRs here; it cherry-picks cleanly to `release4.3`.

Records: [dom0-built initramfs run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f98c00df6c463663fb54d5d91c50dabd32854768/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices-dom0-built/README.md), [first run and container checks](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md)

Fixes QubesOS/qubes-issues#11407

<details><summary>Building the patched initramfs on dom0</summary>

```
+ rpm -q dracut lvm2 qubes-core-dom0-linux kernel-6.18.66-2.qubes.fc41
dracut-103-4.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
+ diff -u /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh /root/e2e/jq15-u9/dracut/modules.d/90qubes-udev/module-setup.sh
--- /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh	2026-11-06 00:00:00.000000000 +0000
+++ /root/e2e/jq15-u9/dracut/modules.d/90qubes-udev/module-setup.sh	2026-12-12 17:37:41.054578574 +0000
@@ -4,4 +4,7 @@
     inst /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
     inst /usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules
     inst /usr/lib/udev/rules.d/99z-qubes-mark-ready.rules
+    if [[ $hostonly ]] && [[ -r "$dracutsysrootdir/etc/lvm/devices/system.devices" ]]; then
+        inst_simple -H /etc/lvm/devices/system.devices
+    fi
 }
+ rpm -V qubes-core-dom0-linux dracut
(clean: installed files untouched)
+ (built earlier with) dracutbasedir=/root/e2e/jq15-u9/dracut dracut --kver 6.18.66-2.qubes.fc41.x86_64 /root/e2e/jq15-u9/initramfs-patched.img
+ cat /etc/lvm/devices/system.devices
# LVM uses devices listed in this file.
# Created by LVM command lvs pid 3961 at Thu Dec  3 00:47:57 2026
# HASH=300533520
HOSTNAME=dom0
VERSION=1.1.5
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
+ lsinitrd /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img | grep etc/lvm   (stock, regenerated by the system on Dec 12)
-rw------- 1 root root 38958778 2026-12-12 15:00 /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
+ lsinitrd /root/e2e/jq15-u9/initramfs-patched.img | grep etc/lvm
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm/devices
-rw-------   1 root     root          363 Aug 21  2025 etc/lvm/devices/system.devices
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
+ file lists differ only in:
67a68,69
> etc/lvm/devices
> etc/lvm/devices/system.devices
+ sha256sum
1cec9430271279baf8ca6e6dfae88273f3c82d9750f30926b2fd1fa5ab428039  /root/e2e/jq15-u9/initramfs-patched.img
92e263f5758aea265bbeab29552918b9907b3be11c545ee171f67251d360f1b7  /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
```

</details>

<details><summary>Boot runs: stock vs patched initramfs (serial console excerpts)</summary>

```
=== STARTING CASE: A-before-stock-two-disks ===
[A-before-stock-two-disks] LUKS prompt seen at +8.3s; waiting 12.0s before entering passphrase...
[A-before-stock-two-disks] Sending real LUKS passphrase...
=== CASE A-before-stock-two-disks SUMMARY (elapsed 24.0s, pass_sent=True) ===
   [    0.248623] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
   Starting systemd-cryptsetup@luks\x…c296-9944-486c-b67c-261fef8c126e...
   Please enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): (press TAB for no echo)                         ••••••••••••••••••
   [  OK  ] Finished systemd-cryptsetup@luks\x…b2c296-9944-486c-b67c-261fef8c126e.
   [   17.612245] EXT4-fs (dm-0): mounted filesystem 8634598d-ed5a-4967-9be8-8c2e3e2e9d00 ro with ordered data mode. Quota mode: none.
   === L01-INIT-RESULT: UNENCRYPTED_SECONDARY_DISK_MOUNTED ===
   L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
   L01-MAPPER: qubes_dom0-swap
   L01-MAPPER: qubes_dom0-root
   L01-MAPPER: control

=== STARTING CASE: B-after-patched-two-disks ===
[B-after-patched-two-disks] LUKS prompt seen at +8.4s; waiting 12.0s before entering passphrase...
[B-after-patched-two-disks] Sending real LUKS passphrase...
=== CASE B-after-patched-two-disks SUMMARY (elapsed 24.0s, pass_sent=True) ===
   [    0.249154] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
   Starting systemd-cryptsetup@luks\x…c296-9944-486c-b67c-261fef8c126e...
   Please enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): (press TAB for no echo) [    4.257920] dracut-initqueue[580]:   Please remove the lvm.conf filter, it is ignored with the devices file.
   [    4.267280] dracut-initqueue[580]:   Volume group "qubes_dom0" not found
   [    4.273728] dracut-initqueue[580]:   Cannot process volume group qubes_dom0
   [  OK  ] Finished systemd-cryptsetup@luks\x…b2c296-9944-486c-b67c-261fef8c126e.
   [   16.545269] dracut-initqueue[948]:   Please remove the lvm.conf filter, it is ignored with the devices file.
   [   17.899231] EXT4-fs (dm-1): mounted filesystem 568e64e8-ed0b-4345-8a46-04876d4b59e9 ro with ordered data mode. Quota mode: none.
   === L01-INIT-RESULT: ENCRYPTED_PRIMARY_DISK_MOUNTED ===
   L01-MAPPER: qubes_dom0-swap
   L01-MAPPER: qubes_dom0-root
   L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
   L01-MAPPER: control

=== STARTING CASE: C-regression-patched-single-disk ===
[C-regression-patched-single-disk] LUKS prompt seen at +8.3s; waiting 3.0s before entering passphrase...
[C-regression-patched-single-disk] Sending real LUKS passphrase...
=== CASE C-regression-patched-single-disk SUMMARY (elapsed 15.0s, pass_sent=True) ===
   [    0.249025] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 rd.qubes.hide_all_usb
   Starting systemd-cryptsetup@luks\x…c296-9944-486c-b67c-261fef8c126e...
   Please enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): (press TAB for no echo)                         ••••••••••••••••••
   [  OK  ] Finished systemd-cryptsetup@luks\x…b2c296-9944-486c-b67c-261fef8c126e.
   [    7.571655] dracut-initqueue[648]:   Please remove the lvm.conf filter, it is ignored with the devices file.
   [    8.866522] EXT4-fs (dm-1): mounted filesystem 568e64e8-ed0b-4345-8a46-04876d4b59e9 ro with ordered data mode. Quota mode: none.
   === L01-INIT-RESULT: ENCRYPTED_PRIMARY_DISK_MOUNTED ===
   L01-MAPPER: qubes_dom0-swap
   L01-MAPPER: qubes_dom0-root
   L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
   L01-MAPPER: control
```

</details>

Written with AI assistance.
