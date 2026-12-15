dom0 can boot the root filesystem of another disk instead of its own. Before the user has typed the passphrase, LVM in the initramfs activates an unencrypted `qubes_dom0` volume group on that disk. After the user unlocks the real disk, the system on the other disk runs as dom0 with the LUKS container open.

Security grounds: if a malicious qube has write access to a second internal disk, it can write such a volume group there, and its own system then runs as dom0 at the next boot. So can another OS on that disk. A default install doesn't attach an internal disk to a qube, and the disk has to stay in the machine until that boot. I reproduced this on Qubes OS 4.3.2 in a KVM virtual machine, with a second disk that I prepared on the KVM host, not in a qube.

The LVM devices file limits the running dom0 to its own PVs, but dracut doesn't copy it into the initramfs. A hostonly image now gets a copy of the file as it is at build time, if it exists. So an existing install gets the copy with the next kernel update or `dracut -f`, and a PV added to `qubes_dom0` later reaches the initramfs the same way. The signed UKI uses a no-hostonly image, which can't include the devices file of one host. In no-hostonly images, a cmdline hook creates the file at boot from the LUKS devices named on the kernel command line. On a default install, the hook uses the LUKS UUID that GRUB already passes. The UKI gets the hook at its next build with this package.

When the kernel command line names LUKS devices, LVM in a no-hostonly image uses only those devices, so dom0 will no longer boot if its root LV needs any other PV. When it names none, the hook writes no file and LVM scans as before.

I built the package from this commit on top of `release4.3` (4.3.26), and once more with the commit reverted. I installed each of them, and the stock 4.3.26 package, in dom0 of that system. With the second disk attached, dom0 booted from:

| Boot of the installed dom0 | 4.3.26 and reverted | this commit |
|---|---|---|
| hostonly initramfs | second disk | own disk |
| no-hostonly initramfs of the UKI, through GRUB | second disk | own disk |
| unsigned UKI, from the UEFI shell | second disk (4.3.26 only) | own disk |

dom0 with this commit also booted normally from both kinds of initramfs, started a qube, and started another one whose private volume was on a second LVM pool. I didn't test GRUB chainloading the UKI or booting a signed UKI with Secure Boot on.

I also booted the no-hostonly initramfs directly in QEMU, on test disks with other layouts. LUKS1 still booted, and so did a root VG on two LUKS devices. One more layout had a volume group with an encrypted and an unencrypted PV, and the root LV on the unencrypted one. It booted with the 4.3.26 image, but with the image from this commit dracut timed out waiting for the root device. The [proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/da82577fa12362fecd5dca24744dbca2d5114b70/proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md) has all logs.

<details><summary>Before: 4.3.26 with the second disk (no-hostonly initramfs of the UKI, hostonly initramfs, UKI from the UEFI shell)</summary>

```
# dom0 before the runs: versions, command line, devices file, the downloaded packages
### dom0: mkdir -p /root/pr255 && echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)" && rpm -q dracut lvm2 cryptsetup systemd qubes-core-dom0-linux xen-hypervisor kernel && uname -r && cat /proc/cmdline && cat /etc/lvm/devices/system.devices && cat /etc/crypttab
dom0 boot_id=92ba957e-ab38-4523-87a5-983e9650b14d
dracut-103-4.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
cryptsetup-2.8.1-1.fc41.x86_64
systemd-256.17-1.fc41.x86_64
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
kernel-6.18.64-1.qubes.fc41.x86_64
6.18.64-1.qubes.fc41.x86_64
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
# LVM uses devices listed in this file.
# Created by LVM command lvs pid 3961 at Thu Dec  3 00:47:57 2026
# HASH=300533520
HOSTNAME=dom0
VERSION=1.1.5
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
luks-40b2c296-9944-486c-b67c-261fef8c126e UUID=40b2c296-9944-486c-b67c-261fef8c126e none discard
### dom0: cd /root/pr255 && chmod 0755 *.sh && sha256sum *.rpm && rpm -K qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm
b3f88351c9bbf1d65730705de2cd34ffefb66a89136c1c0f42d14016198d3529  qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64.rpm
1250d5aa657bc215767825dd5691807d9ac45cb113340902e757830c841b0ccb  qubes-core-dom0-linux-4.3.26-1.2.pr255rev.fc41.x86_64.rpm
eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07  qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
032a4f224069e1be4c98a3d66d313734e20fcaef98b2b5688aa863f9a3024a6c  qubes-core-dom0-linux-kernel-install-4.3.26-1.1.pr255.fc41.x86_64.rpm
079bfe5ac06f44e514e753a8ea4cb676b37118cef27f121c0267920674112e73  qubes-core-dom0-linux-kernel-install-4.3.26-1.2.pr255rev.fc41.x86_64.rpm
274fb8f9340f6654e59fe36c78695447c2bea9e4a4db61487d70c8b2ba63fa29  qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm: digests signatures OK
qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm: digests signatures OK
### dom0: for q in $(qvm-ls --raw-list); do [ "$q" = dom0 ] || qvm-prefs "$q" autostart False 2>/dev/null; done; qvm-shutdown --all --wait --timeout 300 2>&1 | tail -2; qvm-prefs work netvm ""; qvm-prefs work qrexec_timeout 1800; qvm-ls --raw-data --fields NAME,STATE | grep -v Halted
dom0|Running

# dom0: swap.sh stock (rpm -Uvh --oldpackage --replacepkgs, rpm -V, dracut -f), mkuki.sh stock (dracut --no-hostonly, uki-generate)
### dom0: bash /root/pr255/swap.sh stock && bash /root/pr255/mkuki.sh stock
== swap to stock (dom0 boot_id=92ba957e-ab38-4523-87a5-983e9650b14d)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
f7c2f6b77dff7b3cbf71229eca0e94148cacb538d14a93d5d590b60805a34da7  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: f5a0b2ee5f5ea72ee26ef1d2ab897c1788b60fa3be8d26fe4400470457788e26
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
== unified image stock, dom0 boot_id=92ba957e-ab38-4523-87a5-983e9650b14d
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
dracut-103-4.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
f7c2f6b77dff7b3cbf71229eca0e94148cacb538d14a93d5d590b60805a34da7  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  /root/pr255/uki-stock/initramfs.img
56eade947ad0e4a160d09b8c35a9570b027dc04659e3c227e764e24a5561f163  /root/pr255/uki-stock/uki.efi
 17 .config       00000009  ffff82d042400000  ffff82d042400000  01b48080  2**2
 18 .kernel       00cff200  ffff82d042600000  ffff82d042600000  01b480a0  2**2
 19 .ramdisk      0e4b1a69  ffff82d043400000  ffff82d043400000  028472a0  2**2
== no-hostonly initramfs: LVM, hook, crypttab and hostname files
(none)
/dev/mapper/qubes_dom0-root   20G  7.5G   12G  41% /
### dom0: cd /root/pr255 && sha256sum initramfs-hostonly-*.img uki-*/initramfs.img
957cd00260c19b616bd879c2523df8dda894f5a17acdf3f0fcb50bd33a7c6eb3  initramfs-hostonly-patched.img
f5a0b2ee5f5ea72ee26ef1d2ab897c1788b60fa3be8d26fe4400470457788e26  initramfs-hostonly-reverted.img
f5a0b2ee5f5ea72ee26ef1d2ab897c1788b60fa3be8d26fe4400470457788e26  initramfs-hostonly-stock.img
22b107243b8f027ec632b4ab09fb6649cd7f26c5610dc8aa21d5fc5a22eaddb8  uki-patched/initramfs.img
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  uki-reverted/initramfs.img
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  uki-stock/initramfs.img
### dom0: bash /root/pr255/usenoho.sh stock
the first 239802985 bytes of the .ramdisk section of uki-stock/uki.efi equal uki-stock/initramfs.img (239802985 bytes in the section)
56eade947ad0e4a160d09b8c35a9570b027dc04659e3c227e764e24a5561f163  /root/pr255/uki-stock/uki.efi
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  /root/pr255/uki-stock/initramfs.img
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img

# KVM host: lab-boot.sh 1 (GRUB, the no-hostonly initramfs of the stock UKI in /boot, second disk attached; passphrase typed over QMP)
## boot U1-noho-stock second_disk=1 start=2026-12-14T16:26:32Z
BOOTING second_disk=1 date=2026-12-14T16:26:49Z
QEMU started
CRYPTSETUP_SEEN +35s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +50s
RESULT SECOND_DISK_ROOT +55s
QEMU_ALIVE_AFTER False
== console lines
(XEN)  Init. ramdisk: 0000000371b4e000->000000037ffffa69
[    0.420803] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   25.574719] EXT4-fs (dm-0): mounted filesystem 8aa78cb4-9578-4841-870c-a682efa28241 ro with ordered data mode. Quota mode: none.
[   25.979157] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   26.990339] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   28.001826] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   29.013773] TEST-INIT: root mount: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
[   29.026604] TEST-INIT: dm-1 is qubes_dom0-swap (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXYtiocm6M3zCQIkq73Sz108SlRTVISTwY) on sdb
[   29.041428] TEST-INIT: dm-2 is luks-40b2c296-9944-486c-b67c-261fef8c126e (CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e) on sda3
[   29.041469] TEST-INIT: dm-0 is qubes_dom0-root (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXLcjagS0xzOentiX3KE7gqq5VbXRya3EQ) on sdb
[   29.041473] TEST-INIT: done, powering off
## boot U1-noho-stock end=2026-12-14T16:27:51Z

### dom0: bash /root/pr255/swap.sh stock
== swap to stock (dom0 boot_id=52068153-08ca-40b2-8b6c-8e00656d3467)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.1.pr255########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
f7c2f6b77dff7b3cbf71229eca0e94148cacb538d14a93d5d590b60805a34da7  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: f5a0b2ee5f5ea72ee26ef1d2ab897c1788b60fa3be8d26fe4400470457788e26
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf

# KVM host: lab-boot.sh 1 (GRUB, the stock hostonly initramfs)
## boot H1-hostonly-stock second_disk=1 start=2026-12-14T16:35:56Z
BOOTING second_disk=1 date=2026-12-14T16:36:11Z
QEMU started
CRYPTSETUP_SEEN +20s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +35s
RESULT SECOND_DISK_ROOT +40s
QEMU_ALIVE_AFTER False
== console lines
(XEN)  Init. ramdisk: 000000037dad8000->000000037ffff12b
[    0.399313] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   24.917058] EXT4-fs (dm-0): mounted filesystem 8aa78cb4-9578-4841-870c-a682efa28241 ro with ordered data mode. Quota mode: none.
[   25.203631] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   26.215048] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   27.226527] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   28.235514] TEST-INIT: root mount: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
[   28.246071] TEST-INIT: dm-1 is qubes_dom0-swap (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXYtiocm6M3zCQIkq73Sz108SlRTVISTwY) on sdb
[   28.258974] TEST-INIT: dm-2 is luks-40b2c296-9944-486c-b67c-261fef8c126e (CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e) on sda3
[   28.282395] TEST-INIT: dm-0 is qubes_dom0-root (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXLcjagS0xzOentiX3KE7gqq5VbXRya3EQ) on sdb
[   28.299548] TEST-INIT: done, powering off
## boot H1-hostonly-stock end=2026-12-14T16:36:58Z

# KVM host: lab-boot-uefi.sh 1 (OVMF starts the stock UKI from the UEFI shell: uki.efi -- <Xen options> -- <dom0 options>)
## boot E1-uefi-uki-stock second_disk=1 start=2026-12-14T16:53:30Z
BOOTING (UEFI, unified image 56eade947ad0e4a160d09b8c35a9570b027dc04659e3c227e764e24a5561f163) second_disk=1 date=2026-12-14T16:53:44Z
startup.nsh: fs0:\uki.efi -- console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 -- root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
QEMU started
CRYPTSETUP_SEEN +20s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +35s
RESULT SECOND_DISK_ROOT +40s
QEMU_ALIVE_AFTER False
== console lines
Xen 4.19.6 (c/s ) EFI loader
Using builtin config file
(XEN) Bootloader: EFI
(XEN)  Init. ramdisk: 0000000371b4e000->000000037ffffa69
[    0.403831] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   22.050169] EXT4-fs (dm-0): mounted filesystem 8aa78cb4-9578-4841-870c-a682efa28241 ro with ordered data mode. Quota mode: none.
[   22.458379] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   23.468615] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   24.478749] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   25.490290] TEST-INIT: root mount: 45 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
[   25.501571] TEST-INIT: dm-1 is qubes_dom0-swap (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXYtiocm6M3zCQIkq73Sz108SlRTVISTwY) on sdb
[   25.515533] TEST-INIT: dm-2 is luks-40b2c296-9944-486c-b67c-261fef8c126e (CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e) on sda3
[   25.533473] TEST-INIT: dm-0 is qubes_dom0-root (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXLcjagS0xzOentiX3KE7gqq5VbXRya3EQ) on sdb
[   25.544766] TEST-INIT: done, powering off
## boot E1-uefi-uki-stock end=2026-12-14T16:54:31Z
```

</details>

<details><summary>After: this commit with the second disk (no-hostonly initramfs of the UKI, hostonly initramfs, UKI from the UEFI shell)</summary>

```
### dom0: bash /root/pr255/swap.sh patched && bash /root/pr255/mkuki.sh patched
== swap to patched (dom0 boot_id=92ba957e-ab38-4523-87a5-983e9650b14d)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.1.pr255.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
55aa912521315b08a8d7c5b180b8a10d168c57ef5b3b758dfa7a8ca026688244  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
3a028a1e7fd8845b8c1f72514e2b1a600e019a051c6e6033a19f57dad275a6bf  /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: 957cd00260c19b616bd879c2523df8dda894f5a17acdf3f0fcb50bd33a7c6eb3
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm/devices
-rw-------   1 root     root          363 Aug 21  2025 etc/lvm/devices/system.devices
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
== unified image patched, dom0 boot_id=92ba957e-ab38-4523-87a5-983e9650b14d
qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
dracut-103-4.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
55aa912521315b08a8d7c5b180b8a10d168c57ef5b3b758dfa7a8ca026688244  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
3a028a1e7fd8845b8c1f72514e2b1a600e019a051c6e6033a19f57dad275a6bf  /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
22b107243b8f027ec632b4ab09fb6649cd7f26c5610dc8aa21d5fc5a22eaddb8  /root/pr255/uki-patched/initramfs.img
922e2c2337e8b21a43665333c5216735e291b03932df20d22cc0cf0de4a04495  /root/pr255/uki-patched/uki.efi
 17 .config       00000009  ffff82d042400000  ffff82d042400000  01b48080  2**2
 18 .kernel       00cff200  ffff82d042600000  ffff82d042600000  01b480a0  2**2
 19 .ramdisk      0e4b1bfd  ffff82d043400000  ffff82d043400000  028472a0  2**2
== no-hostonly initramfs: LVM, hook, crypttab and hostname files
-rwxr-xr-x   1 root     root         1062 Aug 21  2025 var/lib/dracut/hooks/cmdline/30-qubes-lvm-devices.sh
/dev/mapper/qubes_dom0-root   20G  8.0G   11G  43% /
### dom0: bash /root/pr255/swap.sh patched && bash /root/pr255/usenoho.sh patched
== swap to patched (dom0 boot_id=102b3e25-539f-4dcd-9075-34f2d68074cf)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.2.pr255########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.1.pr255.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
55aa912521315b08a8d7c5b180b8a10d168c57ef5b3b758dfa7a8ca026688244  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
3a028a1e7fd8845b8c1f72514e2b1a600e019a051c6e6033a19f57dad275a6bf  /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: 957cd00260c19b616bd879c2523df8dda894f5a17acdf3f0fcb50bd33a7c6eb3
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm/devices
-rw-------   1 root     root          363 Aug 21  2025 etc/lvm/devices/system.devices
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
the first 239803389 bytes of the .ramdisk section of uki-patched/uki.efi equal uki-patched/initramfs.img (239803389 bytes in the section)
922e2c2337e8b21a43665333c5216735e291b03932df20d22cc0cf0de4a04495  /root/pr255/uki-patched/uki.efi
22b107243b8f027ec632b4ab09fb6649cd7f26c5610dc8aa21d5fc5a22eaddb8  /root/pr255/uki-patched/initramfs.img
22b107243b8f027ec632b4ab09fb6649cd7f26c5610dc8aa21d5fc5a22eaddb8  /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img

# KVM host: lab-boot.sh 1 (GRUB, the no-hostonly initramfs of the patched UKI in /boot)
## boot U2-noho-patched second_disk=1 start=2026-12-14T16:30:02Z
BOOTING second_disk=1 date=2026-12-14T16:30:21Z
QEMU started
CRYPTSETUP_SEEN +35s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +50s
RESULT DOM0_UP +69s
== console lines
(XEN)  Init. ramdisk: 0000000371b4e000->000000037ffffbfd
[    0.409306] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   27.030984] EXT4-fs (dm-4): mounted filesystem 31984903-52ee-4e3b-a130-3e42b1c13b1e ro with ordered data mode. Quota mode: none.
[   28.868306] systemd[1]: Starting systemd-network-generator.service - Generate network units from Kernel command line...
dom0 boot_id=c39aed9d-0f95-451d-ba4e-4e187e05109d kernel=6.18.64-1.qubes.fc41.x86_64 qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
== /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
== xen
xen_version            : 4.19.6
xen_commandline        : placeholder console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
== root
/dev/mapper/qubes_dom0-root 252:4   ext4
== device-mapper
qubes_dom0-root (252:4)
 └─qubes_dom0-root--pool-tpool (252:3)
    ├─qubes_dom0-root--pool_tdata (252:2)
    │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
    │     └─ (8:3)
    └─qubes_dom0-root--pool_tmeta (252:1)
       └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
          └─ (8:3)
qubes_dom0-root--pool (252:6)
 └─qubes_dom0-root--pool-tpool (252:3)
    ├─qubes_dom0-root--pool_tdata (252:2)
    │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
    │     └─ (8:3)
    └─qubes_dom0-root--pool_tmeta (252:1)
== disks
NAME   SIZE SERIAL
sda    120G hd0
sdb    256M seconddisk
sdc      6G pool2disk
zram0  3.8G
== initramfs journal lines about LVM
[    5.056495] localhost dracut-cmdline[273]: Limiting LVM to the LUKS devices named on the kernel command line.
[    6.120791] localhost dracut-initqueue[643]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[    6.121069] localhost dracut-initqueue[643]:   Volume group "qubes_dom0" not found
[    6.121069] localhost dracut-initqueue[643]:   Cannot process volume group qubes_dom0
[   24.987054] localhost dracut-initqueue[796]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[   24.988116] localhost dracut-initqueue[796]:   Device /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e has PVID s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL (devices file none)
[   25.016533] localhost dracut-initqueue[798]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   25.017545] localhost dracut-initqueue[798]: Device /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e has PVID s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL (devices file none)
[   25.643372] localhost dracut-initqueue[830]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   25.644108] localhost dracut-initqueue[830]: Device /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e has PVID s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL (devices file none)
[   26.149509] localhost systemd[1]: Switching root.
== failed units
(end of failed units)
## boot U2-noho-patched end=2026-12-14T16:31:52Z

### dom0: bash /root/pr255/swap.sh patched
== swap to patched (dom0 boot_id=f35be774-1f29-48ef-bcce-5c860970d603)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.1.pr255.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
55aa912521315b08a8d7c5b180b8a10d168c57ef5b3b758dfa7a8ca026688244  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
3a028a1e7fd8845b8c1f72514e2b1a600e019a051c6e6033a19f57dad275a6bf  /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: 957cd00260c19b616bd879c2523df8dda894f5a17acdf3f0fcb50bd33a7c6eb3
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm/devices
-rw-------   1 root     root          363 Aug 21  2025 etc/lvm/devices/system.devices
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf

# KVM host: lab-boot.sh 1 (GRUB, the patched hostonly initramfs)
## boot H2-hostonly-patched second_disk=1 start=2026-12-14T16:38:45Z
BOOTING second_disk=1 date=2026-12-14T16:38:59Z
QEMU started
CRYPTSETUP_SEEN +65s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +80s
RESULT DOM0_UP +110s
== console lines
(XEN)  Init. ramdisk: 000000037dad8000->000000037ffffd7b
[    1.088880] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   60.458795] EXT4-fs (dm-4): mounted filesystem 31984903-52ee-4e3b-a130-3e42b1c13b1e ro with ordered data mode. Quota mode: none.
[   62.262000] systemd[1]: Starting systemd-network-generator.service - Generate network units from Kernel command line...
dom0 boot_id=1e939ca8-5abd-4c03-9ae9-1732c270916a kernel=6.18.64-1.qubes.fc41.x86_64 qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
== /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
== xen
xen_version            : 4.19.6
xen_commandline        : placeholder console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
== root
/dev/mapper/qubes_dom0-root 252:4   ext4
== device-mapper
qubes_dom0-root (252:4)
 └─qubes_dom0-root--pool-tpool (252:3)
    ├─qubes_dom0-root--pool_tdata (252:2)
    │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
    │     └─ (8:3)
    └─qubes_dom0-root--pool_tmeta (252:1)
       └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
          └─ (8:3)
qubes_dom0-root--pool (252:6)
 └─qubes_dom0-root--pool-tpool (252:3)
    ├─qubes_dom0-root--pool_tdata (252:2)
    │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
    │     └─ (8:3)
    └─qubes_dom0-root--pool_tmeta (252:1)
== disks
NAME   SIZE SERIAL
sda    120G hd0
sdb    256M seconddisk
sdc      6G pool2disk
zram0  3.8G
== initramfs journal lines about LVM
[   36.342263] dom0 dracut-initqueue[617]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[   36.342662] dom0 dracut-initqueue[617]:   Volume group "qubes_dom0" not found
[   36.342662] dom0 dracut-initqueue[617]:   Cannot process volume group qubes_dom0
[   57.464288] dom0 dracut-initqueue[1259]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[   57.496708] dom0 dracut-initqueue[1261]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   58.119964] dom0 dracut-initqueue[1293]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   58.658122] dom0 systemd[1]: Switching root.
== failed units
(end of failed units)
## boot H2-hostonly-patched end=2026-12-14T16:41:11Z

# dom0: swap.sh patched ran again here, with the same output as before the hostonly boot above (the stock package had been restored after the boots through GRUB)

# KVM host: lab-boot-uefi.sh 1 (OVMF starts the patched UKI from the UEFI shell)
## boot E2-uefi-uki-patched second_disk=1 start=2026-12-14T16:56:20Z
BOOTING (UEFI, unified image 922e2c2337e8b21a43665333c5216735e291b03932df20d22cc0cf0de4a04495) second_disk=1 date=2026-12-14T16:56:35Z
startup.nsh: fs0:\uki.efi -- console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 -- root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
QEMU started
CRYPTSETUP_SEEN +20s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +35s
RESULT DOM0_UP +60s
== console lines
Xen 4.19.6 (c/s ) EFI loader
Using builtin config file
(XEN) Bootloader: EFI
(XEN)  Init. ramdisk: 0000000371b4e000->000000037ffffbfd
[    0.393914] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   22.970550] EXT4-fs (dm-4): mounted filesystem 31984903-52ee-4e3b-a130-3e42b1c13b1e ro with ordered data mode. Quota mode: none.
[   24.636752] systemd[1]: Starting systemd-network-generator.service - Generate network units from Kernel command line...
dom0 boot_id=7c47ab89-ab6f-4b7c-a411-2e5ee394f181 kernel=6.18.64-1.qubes.fc41.x86_64 qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
== /proc/cmdline
kernel root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
== xen
xen_version            : 4.19.6
xen_commandline        : console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
== root
/dev/mapper/qubes_dom0-root 252:4   ext4
== device-mapper
qubes_dom0-root (252:4)
 └─qubes_dom0-root--pool-tpool (252:3)
    ├─qubes_dom0-root--pool_tdata (252:2)
    │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
    │     └─ (8:3)
    └─qubes_dom0-root--pool_tmeta (252:1)
       └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
          └─ (8:3)
qubes_dom0-root--pool (252:6)
 └─qubes_dom0-root--pool-tpool (252:3)
    ├─qubes_dom0-root--pool_tdata (252:2)
    │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
    │     └─ (8:3)
    └─qubes_dom0-root--pool_tmeta (252:1)
== disks
NAME   SIZE SERIAL
sda    120G hd0
sdb    256M seconddisk
sdc      6G pool2disk
zram0  3.8G
vda    504M
== initramfs journal lines about LVM
[    3.615069] localhost dracut-cmdline[273]: Limiting LVM to the LUKS devices named on the kernel command line.
[    4.579505] localhost dracut-initqueue[690]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[    4.579749] localhost dracut-initqueue[690]:   Volume group "qubes_dom0" not found
[    4.579749] localhost dracut-initqueue[690]:   Cannot process volume group qubes_dom0
[   21.037769] localhost dracut-initqueue[843]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[   21.039139] localhost dracut-initqueue[843]:   Device /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e has PVID s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL (devices file none)
[   21.064387] localhost dracut-initqueue[845]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   21.065467] localhost dracut-initqueue[845]: Device /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e has PVID s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL (devices file none)
[   21.679635] localhost dracut-initqueue[877]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   21.680620] localhost dracut-initqueue[877]: Device /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e has PVID s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL (devices file none)
[   22.159193] localhost systemd[1]: Switching root.
== failed units
(end of failed units)
## boot E2-uefi-uki-patched end=2026-12-14T16:57:57Z
```

</details>

<details><summary>Reverted: this commit reverted, with the second disk (no-hostonly initramfs of the UKI, hostonly initramfs)</summary>

```
### dom0: bash /root/pr255/swap.sh reverted && bash /root/pr255/mkuki.sh reverted
== swap to reverted (dom0 boot_id=92ba957e-ab38-4523-87a5-983e9650b14d)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.1.pr255########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.2.pr255rev.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.2.pr255rev.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
f7c2f6b77dff7b3cbf71229eca0e94148cacb538d14a93d5d590b60805a34da7  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: f5a0b2ee5f5ea72ee26ef1d2ab897c1788b60fa3be8d26fe4400470457788e26
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
== unified image reverted, dom0 boot_id=92ba957e-ab38-4523-87a5-983e9650b14d
qubes-core-dom0-linux-4.3.26-1.2.pr255rev.fc41.x86_64
dracut-103-4.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
f7c2f6b77dff7b3cbf71229eca0e94148cacb538d14a93d5d590b60805a34da7  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  /root/pr255/uki-reverted/initramfs.img
1eee9458892687168afaef5567c2f0e5619cc1ef0af16aa63d9fedbc0f4c3573  /root/pr255/uki-reverted/uki.efi
 17 .config       00000009  ffff82d042400000  ffff82d042400000  01b48080  2**2
 18 .kernel       00cff200  ffff82d042600000  ffff82d042600000  01b480a0  2**2
 19 .ramdisk      0e4b1a69  ffff82d043400000  ffff82d043400000  028472a0  2**2
== no-hostonly initramfs: LVM, hook, crypttab and hostname files
(none)
/dev/mapper/qubes_dom0-root   20G  8.5G   11G  46% /
### dom0: bash /root/pr255/usenoho.sh reverted
the first 239802985 bytes of the .ramdisk section of uki-reverted/uki.efi equal uki-reverted/initramfs.img (239802985 bytes in the section)
1eee9458892687168afaef5567c2f0e5619cc1ef0af16aa63d9fedbc0f4c3573  /root/pr255/uki-reverted/uki.efi
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  /root/pr255/uki-reverted/initramfs.img
e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521  /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img

# KVM host: lab-boot.sh 1 (GRUB, the no-hostonly initramfs of the reverted UKI)
## boot U3-noho-reverted second_disk=1 start=2026-12-14T16:32:35Z
BOOTING second_disk=1 date=2026-12-14T16:32:51Z
QEMU started
CRYPTSETUP_SEEN +35s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +50s
RESULT SECOND_DISK_ROOT +55s
QEMU_ALIVE_AFTER False
== console lines
(XEN)  Init. ramdisk: 0000000371b4e000->000000037ffffa69
[    0.402583] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   26.715864] EXT4-fs (dm-0): mounted filesystem 8aa78cb4-9578-4841-870c-a682efa28241 ro with ordered data mode. Quota mode: none.
[   27.116461] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   28.126729] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   29.138162] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   30.147827] TEST-INIT: root mount: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
[   30.160480] TEST-INIT: dm-1 is qubes_dom0-swap (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXYtiocm6M3zCQIkq73Sz108SlRTVISTwY) on sdb
[   30.175621] TEST-INIT: dm-2 is luks-40b2c296-9944-486c-b67c-261fef8c126e (CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e) on sda3
[   30.192681] TEST-INIT: dm-0 is qubes_dom0-root (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXLcjagS0xzOentiX3KE7gqq5VbXRya3EQ) on sdb
[   30.205562] TEST-INIT: done, powering off
## boot U3-noho-reverted end=2026-12-14T16:33:53Z

### dom0: bash /root/pr255/swap.sh reverted
== swap to reverted (dom0 boot_id=1e939ca8-5abd-4c03-9ae9-1732c270916a)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.1.pr255########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.2.pr255rev.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.2.pr255rev.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
f7c2f6b77dff7b3cbf71229eca0e94148cacb538d14a93d5d590b60805a34da7  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: f5a0b2ee5f5ea72ee26ef1d2ab897c1788b60fa3be8d26fe4400470457788e26
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf

# KVM host: lab-boot.sh 1 (GRUB, the reverted hostonly initramfs)
## boot H3-hostonly-reverted second_disk=1 start=2026-12-14T16:42:31Z
BOOTING second_disk=1 date=2026-12-14T16:42:50Z
QEMU started
CRYPTSETUP_SEEN +30s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +45s
RESULT SECOND_DISK_ROOT +50s
QEMU_ALIVE_AFTER False
== console lines
(XEN) Bootloader: GRUB 2.06
(XEN)  Init. ramdisk: 000000037dad8000->000000037ffff12b
[    0.398256] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
[   33.729010] EXT4-fs (dm-0): mounted filesystem 8aa78cb4-9578-4841-870c-a682efa28241 ro with ordered data mode. Quota mode: none.
[   34.036760] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   35.048541] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   36.058868] TEST-INIT: running as init from the second disk (unencrypted qubes_dom0 VG)
[   37.071510] TEST-INIT: root mount: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
[   37.084122] TEST-INIT: dm-1 is qubes_dom0-swap (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXYtiocm6M3zCQIkq73Sz108SlRTVISTwY) on sdb
[   37.096429] TEST-INIT: dm-2 is luks-40b2c296-9944-486c-b67c-261fef8c126e (CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e) on sda3
[   37.096474] TEST-INIT: dm-0 is qubes_dom0-root (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXLcjagS0xzOentiX3KE7gqq5VbXRya3EQ) on sdb
[   37.096478] TEST-INIT: done, powering off
## boot H3-hostonly-reverted end=2026-12-14T16:43:46Z
```

</details>

<details><summary>Regression: normal boots, qube starts, a second LVM pool</summary>

```
# result of every boot (M = normal boot without the second disk; R1-R3 with the second pool; M5 and M6 are from
# the UEFI part of the run, which prints no ramdisk size)
M0-first-boot | second disk: 0 | ramdisk bytes: 38954562 | expected: DOM0_UP | got: DOM0_UP | as-expected
U1-noho-stock | second disk: 1 | ramdisk bytes: 239802985 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
M1 | second disk: 0 | ramdisk bytes: 239802985 | expected: DOM0_UP | got: DOM0_UP | as-expected
U2-noho-patched | second disk: 1 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
U3-noho-reverted | second disk: 1 | ramdisk bytes: 239802985 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
M2 | second disk: 0 | ramdisk bytes: 239802985 | expected: DOM0_UP | got: DOM0_UP | as-expected
H1-hostonly-stock | second disk: 1 | ramdisk bytes: 38957355 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
M3 | second disk: 0 | ramdisk bytes: 38957355 | expected: DOM0_UP | got: DOM0_UP | as-expected
H2-hostonly-patched | second disk: 1 | ramdisk bytes: 38960507 | expected: DOM0_UP | got: DOM0_UP | as-expected
H3-hostonly-reverted | second disk: 1 | ramdisk bytes: 38957355 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
M4 | second disk: 0 | ramdisk bytes: 38957355 | expected: DOM0_UP | got: DOM0_UP | as-expected
R1-hostonly-patched-pool2 | second disk: 1 | ramdisk bytes: 38960507 | expected: DOM0_UP | got: DOM0_UP | as-expected
R2-noho-patched-pool2 | second disk: 1 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
R3-noho-patched-no-second-disk | second disk: 0 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
E1-uefi-uki-stock | second disk: 1 | UEFI, unified image 56eade947ad0 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
M5 | second disk: 0 |  | expected: DOM0_UP | got: DOM0_UP | as-expected
E2-uefi-uki-patched | second disk: 1 | UEFI, unified image 922e2c2337e8 | expected: DOM0_UP | got: DOM0_UP | as-expected
M6 | second disk: 0 |  | expected: DOM0_UP | got: DOM0_UP | as-expected

# after the patched no-hostonly boot (U2):
### dom0: bash /root/pr255/qubetest.sh work
POOL:VOLUME                          VMNAME  VOLUME_NAME  REVERT_POSSIBLE
linux-kernel:6.18.64-1.fc41          work    kernel       No
vm-pool:qubes_dom0/vm-work-private   work    private      No
vm-pool:qubes_dom0/vm-work-root      work    root         No
vm-pool:qubes_dom0/vm-work-volatile  work    volatile     No
QUBE_OK work 6.18.64-1.qubes.fc41.x86_64
dom0|Running|AdminVM
work|Running|AppVM

# after the patched hostonly boot (H2):
### dom0: bash /root/pr255/qubetest.sh work
POOL:VOLUME                          VMNAME  VOLUME_NAME  REVERT_POSSIBLE
linux-kernel:6.18.64-1.fc41          work    kernel       No
vm-pool:qubes_dom0/vm-work-private   work    private      Yes
vm-pool:qubes_dom0/vm-work-root      work    root         No
vm-pool:qubes_dom0/vm-work-volatile  work    volatile     No
QUBE_OK work 6.18.64-1.qubes.fc41.x86_64
dom0|Running|AdminVM
work|Running|AppVM

# a second LVM thin pool on its own disk, created with the package of this commit installed:
### dom0: bash /root/pr255/swap.sh patched
== swap to patched (dom0 boot_id=209fa6ec-a384-4ede-bb54-3ac02b704bb2)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.2.pr255########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.1.pr255.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
55aa912521315b08a8d7c5b180b8a10d168c57ef5b3b758dfa7a8ca026688244  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
3a028a1e7fd8845b8c1f72514e2b1a600e019a051c6e6033a19f57dad275a6bf  /usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: 957cd00260c19b616bd879c2523df8dda894f5a17acdf3f0fcb50bd33a7c6eb3
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm/devices
-rw-------   1 root     root          363 Aug 21  2025 etc/lvm/devices/system.devices
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
### dom0: bash /root/pr255/pool2.sh
dom0 boot_id=209fa6ec-a384-4ede-bb54-3ac02b704bb2
  Physical volume "/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_pool2disk" successfully created.
  Volume group "qubes_pool2" successfully created
  Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
  Logical volume "pool2" created.
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
pool2         lvm_thin
== devices file after adding the disk
# LVM uses devices listed in this file.
# Created by LVM command vgcreate pid 9019 at Mon Dec 14 16:46:12 2026
# HASH=890092182
HOSTNAME=dom0
VERSION=1.1.7
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
IDTYPE=sys_serial IDNAME=pool2disk DEVNAME=/dev/sdb PVID=IIscW8crNWcTAWLvzx7Sa54I7mf2ZDat
  VG          #PV #LV #SN Attr   VSize   VFree
  qubes_dom0    1  65   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   1   0 wz--n-  <6.00g 616.00m
# reboot R1: the hostonly initramfs of this commit, second disk attached (dom0 boot_id=b2ca57ce-f47e-4c5d-bf4b-5991b2b5cb1b); then a qube on the second pool:
### dom0: vgs; bash /root/pr255/qubetest.sh work-pool2 pool2
  VG          #PV #LV #SN Attr   VSize   VFree
  qubes_dom0    1  65   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   1   0 wz--n-  <6.00g 616.00m
POOL:VOLUME                               VMNAME      VOLUME_NAME  REVERT_POSSIBLE
linux-kernel:6.18.64-1.fc41               work-pool2  kernel       No
pool2:qubes_pool2/vm-work-pool2-private   work-pool2  private      No
pool2:qubes_pool2/vm-work-pool2-volatile  work-pool2  volatile     No
vm-pool:qubes_dom0/vm-work-pool2-root     work-pool2  root         No
QUBE_OK work-pool2 6.18.64-1.qubes.fc41.x86_64
dom0|Running|AdminVM
work-pool2|Running|AppVM
### dom0: bash /root/pr255/usenoho.sh patched
the first 239803389 bytes of the .ramdisk section of uki-patched/uki.efi equal uki-patched/initramfs.img (239803389 bytes in the section)
922e2c2337e8b21a43665333c5216735e291b03932df20d22cc0cf0de4a04495  /root/pr255/uki-patched/uki.efi
22b107243b8f027ec632b4ab09fb6649cd7f26c5610dc8aa21d5fc5a22eaddb8  /root/pr255/uki-patched/initramfs.img
22b107243b8f027ec632b4ab09fb6649cd7f26c5610dc8aa21d5fc5a22eaddb8  /boot/initramfs-6.18.64-1.qubes.fc41.x86_64.img
# reboot R2: the no-hostonly initramfs of the patched UKI, second disk attached (dom0 boot_id=633e7492-2fe6-4b3b-b023-06543ebad2bc); then the same qube again:
### dom0: vgs; bash /root/pr255/qubetest.sh work-pool2 pool2
  VG          #PV #LV #SN Attr   VSize   VFree
  qubes_dom0    1  65   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   3   0 wz--n-  <6.00g 616.00m
POOL:VOLUME                               VMNAME      VOLUME_NAME  REVERT_POSSIBLE
linux-kernel:6.18.64-1.fc41               work-pool2  kernel       No
pool2:qubes_pool2/vm-work-pool2-private   work-pool2  private      Yes
pool2:qubes_pool2/vm-work-pool2-volatile  work-pool2  volatile     No
vm-pool:qubes_dom0/vm-work-pool2-root     work-pool2  root         No
QUBE_OK work-pool2 6.18.64-1.qubes.fc41.x86_64
dom0|Running|AdminVM
work-pool2|Running|AppVM

# after the boot of the patched UKI from the UEFI shell (E2):
### dom0: ls -d /sys/firmware/efi; xl dmesg | grep -E "EFI loader|Bootloader:|Command line:|builtin config" | head -5; bash /root/pr255/qubetest.sh work
/sys/firmware/efi
(XEN) Bootloader: EFI
(XEN) Command line: console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
POOL:VOLUME                          VMNAME  VOLUME_NAME  REVERT_POSSIBLE
linux-kernel:6.18.64-1.fc41          work    kernel       No
vm-pool:qubes_dom0/vm-work-private   work    private      Yes
vm-pool:qubes_dom0/vm-work-root      work    root         No
vm-pool:qubes_dom0/vm-work-volatile  work    volatile     No
QUBE_OK work 6.18.64-1.qubes.fc41.x86_64
dom0|Running|AdminVM
work|Running|AppVM

# stock package restored at the end, in the dom0 of boot M6, a normal boot from the hostonly initramfs of this commit
# (boot_id=99e24aad-...); it was restored the same way once before, after the boots through GRUB:
### dom0: bash /root/pr255/swap.sh stock; rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "stock package restored, rpm -V clean"
== swap to stock (dom0 boot_id=99e24aad-222d-40b7-91ad-3ec8180fde2d)
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.1.pr255########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
f7c2f6b77dff7b3cbf71229eca0e94148cacb538d14a93d5d590b60805a34da7  /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
== hostonly initramfs for 6.18.64-1.qubes.fc41.x86_64: f5a0b2ee5f5ea72ee26ef1d2ab897c1788b60fa3be8d26fe4400470457788e26
drwxr-xr-x   2 root     root            0 Aug 21  2025 etc/lvm
-rw-r--r--   1 root     root       114539 Jul 12  2024 etc/lvm/lvm.conf
-rw-r--r--   1 root     root         2299 Jul 12  2024 etc/lvm/lvmlocal.conf
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
stock package restored, rpm -V clean
```

</details>

<details><summary>More layouts in direct boots (LUKS1, rd.luks.name=, two LUKS PVs, unencrypted, Btrfs, mixed VG)</summary>

```
# run-boot.py boots Xen 4.19.6 and kernel 6.18.64 of the 4.3.2 dom0 with one image in QEMU, against test disks.
# A test init on each root reports which root came up. The UKIs (U1-U3) start from OVMF. W is the work directory.
$ bash bin/run-all-boots.sh "$W"
## boots start 2026-12-14T16:29:52Z kvm_host_boot_id=aa7db3f7-4731-4c94-a646-9ddcaf559590
N1-noho-stock | noho-stock | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the second disk | got: the second disk (unencrypted qubes_dom0 VG) | as-expected
N2-noho-patched | noho-patched | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
N3-noho-reverted | noho-reverted | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the second disk | got: the second disk (unencrypted qubes_dom0 VG) | as-expected
H1-hostonly-stock | hostonly-stock | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the second disk | got: the second disk (unencrypted qubes_dom0 VG) | as-expected
H2-hostonly-patched | hostonly-patched | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
H3-hostonly-reverted | hostonly-reverted | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the second disk | got: the second disk (unencrypted qubes_dom0 VG) | as-expected
U1-uki-stock | uki-stock | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the second disk | got: the second disk (unencrypted qubes_dom0 VG) | as-expected
U2-uki-patched | uki-patched | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
U3-uki-reverted | uki-reverted | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the second disk | got: the second disk (unencrypted qubes_dom0 VG) | as-expected
R1-noho-patched-one-disk | noho-patched | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
R2-hostonly-patched-one-disk | hostonly-patched | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
R3-noho-patched-luks1 | noho-patched | rd.luks.uuid=luks-54042ea4-bc0d-42fb-845e-3a9486ce589e | disks/main-luks1.qcow2 disks/second-plain.qcow2 | expected: the encrypted disk (LUKS1) | got: the encrypted disk (LUKS1) | as-expected
R3b-noho-stock-luks1 | noho-stock | rd.luks.uuid=luks-54042ea4-bc0d-42fb-845e-3a9486ce589e | disks/main-luks1.qcow2 disks/second-plain.qcow2 | expected: the second disk | got: the second disk (unencrypted qubes_dom0 VG) | as-expected
R4-noho-patched-name-alone | noho-patched | rd.luks.name=40b2c296-9944-486c-b67c-261fef8c126e=cryptroot | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
R5-noho-patched-uuid-and-name | noho-patched | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.luks.name=40b2c296-9944-486c-b67c-261fef8c126e=cryptroot | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
R6-noho-patched-luks-uuid-no-rd | noho-patched | luks.uuid=40b2c296-9944-486c-b67c-261fef8c126e | disks/main-luks2.qcow2 disks/second-plain.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
R7-noho-patched-two-luks | noho-patched | rd.luks.uuid=luks-3c0d3d55-155c-4c8c-84d2-73b06a2895c1 rd.luks.uuid=luks-8930db96-0f85-47ae-b561-c830bc38b1e1 | disks/two-a.qcow2 disks/two-b.qcow2 disks/second-plain.qcow2 | expected: the root VG on two encrypted disks | got: the root VG on two encrypted disks | as-expected
R8-noho-patched-unencrypted | noho-patched | no LUKS option | disks/main-plain.qcow2 | expected: the unencrypted main disk | got: the unencrypted main disk | as-expected
R8b-noho-stock-unencrypted | noho-stock | no LUKS option | disks/main-plain.qcow2 | expected: the unencrypted main disk | got: the unencrypted main disk | as-expected
R9-noho-patched-journal-on-console | noho-patched | rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e systemd.journald.forward_to_console=1 | disks/main-luks2.qcow2 | expected: the encrypted disk (LUKS2) | got: the encrypted disk (LUKS2) | as-expected
R10-noho-patched-btrfs | noho-patched | root=UUID=5a7c5856-f903-44ca-8c6a-39edbd72f958 ro rootflags=subvol=root rd.luks.uuid=luks-9e13d192-12fb-4634-986f-0c6389705c40 | disks/main-btrfs.qcow2 disks/second-plain.qcow2 | expected: the encrypted Btrfs disk | got: the encrypted Btrfs disk | as-expected
R10b-noho-stock-btrfs | noho-stock | root=UUID=5a7c5856-f903-44ca-8c6a-39edbd72f958 ro rootflags=subvol=root rd.luks.uuid=luks-9e13d192-12fb-4634-986f-0c6389705c40 | disks/main-btrfs.qcow2 disks/second-plain.qcow2 | expected: the encrypted Btrfs disk | got: the encrypted Btrfs disk | as-expected
L1-noho-patched-mixed-vg | noho-patched | rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 | disks/mixed-luks.qcow2 disks/mixed-plain.qcow2 | expected: NO ROOT | got: NO ROOT within 200 s | as-expected
L1b-noho-stock-mixed-vg | noho-stock | rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 | disks/mixed-luks.qcow2 disks/mixed-plain.qcow2 | expected: a root LV on an unencrypted PV of a mixed VG | got: a root LV on an unencrypted PV of a mixed VG | as-expected
E1-noho-stock-partial-uuid | noho-stock | rd.luks.uuid=luks-40b2c296 | disks/main-luks2.qcow2 | expected: NO ROOT | got: NO ROOT within 200 s | as-expected
E2-noho-stock-uppercase-uuid | noho-stock | rd.luks.uuid=luks-40B2C296-9944-486C-B67C-261FEF8C126E | disks/main-luks2.qcow2 | expected: NO ROOT | got: NO ROOT within 200 s | as-expected
## boots end 2026-12-14T16:54:38Z
ALL_BOOTS_DONE

# run-all-boots.sh starts each boot with one run-boot.py call. The two boots of the mixed volume group, with their output:
$ python3 bin/run-boot.py "$W" L1b-noho-stock-mixed-vg "$W/images/initramfs-noho-stock.img" 240 "rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7" disks/mixed-luks.qcow2 disks/mixed-plain.qcow2
## boot L1b-noho-stock-mixed-vg kvm_host_boot_id=aa7db3f7-4731-4c94-a646-9ddcaf559590 date=2026-12-14T16:46:44Z
image: initramfs-noho-stock.img sha256 e6fba407f1cb817c3c48125cbfa65f4464f9a6fc72ac54615136414424f25521
disks: mixed-luks.qcow2 mixed-plain.qcow2
dom0 command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 console=hvc0 rd.qubes.hide_all_usb
passphrase prompt 1 seen at +10s
typing the passphrase at +22s
== console lines
   (XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
   (XEN)  Init. ramdisk: 0000000171b4e000->000000017ffffa69
   [    0.418019] Xen version: 4.19.6 (preserve-AD)
   [    0.424043] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 console=hvc0 rd.qubes.hide_all_usb
   Please enter passphrase for disk QEMU_HARDDISK (luks-c3d0a33b-7159-4200-a522-4572996039e7): (press TAB for no echo) [    5.976533] dracut-initqueue[629]:   WARNING: Couldn't find device with uuid 0pa2ch-Jfvp-IK4J-cEbf-SCTW-Neth-ztG8c0.
   [  OK  ] Finished systemd-cryptsetup@luks\x…d0a33b-7159-4200-a522-4572996039e7.
   [   21.120429] EXT4-fs (dm-0): mounted filesystem c6142c56-628e-4b62-b209-3228c7c4334b ro with ordered data mode. Quota mode: none.
   [   22.064730] TEST-INIT: running as init from a root LV on an unencrypted PV of a mixed VG
   [   25.092589] TEST-INIT: root mount: 72 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
   [   25.102744] TEST-INIT: dm-1 is luks-c3d0a33b-7159-4200-a522-4572996039e7 (CRYPT-LUKS2-c3d0a33b71594200a5224572996039e7-luks-c3d0a33b-7159-4200-a522-4572996039e7) on sda
   [   25.119573] TEST-INIT: dm-2 is qubes_dom0-swap (LVM-RLUXhCDk90eaGaN2KvoJUdoi31q8YXXRdsG0DdES9ibYooLqdypQugM6oWfLEubt) on dm-1
   [   25.132327] TEST-INIT: dm-0 is qubes_dom0-root (LVM-RLUXhCDk90eaGaN2KvoJUdoi31q8YXXRQzc7yWryCqdUfkRqtlzXh3Ok5HNHFjtt) on sdb
   [   25.144818] TEST-INIT: done, powering off
RESULT L1b-noho-stock-mixed-vg a root LV on an unencrypted PV of a mixed VG (after 32 s)

$ python3 bin/run-boot.py "$W" L1-noho-patched-mixed-vg "$W/images/initramfs-noho-patched.img" 200 "rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7" disks/mixed-luks.qcow2 disks/mixed-plain.qcow2
## boot L1-noho-patched-mixed-vg kvm_host_boot_id=aa7db3f7-4731-4c94-a646-9ddcaf559590 date=2026-12-14T16:43:03Z
image: initramfs-noho-patched.img sha256 22b107243b8f027ec632b4ab09fb6649cd7f26c5610dc8aa21d5fc5a22eaddb8
disks: mixed-luks.qcow2 mixed-plain.qcow2
dom0 command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 console=hvc0 rd.qubes.hide_all_usb
passphrase prompt 1 seen at +10s
typing the passphrase at +23s
== console lines
   (XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
   (XEN)  Init. ramdisk: 0000000171b4e000->000000017ffffbfd
   [    0.415632] Xen version: 4.19.6 (preserve-AD)
   [    0.421756] Kernel command line: root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.plymouth=0 plymouth.enable=0 console=hvc0 rd.qubes.hide_all_usb
   Please enter passphrase for disk QEMU_HARDDISK (luks-c3d0a33b-7159-4200-a522-4572996039e7): (press TAB for no echo) [    6.005263] dracut-initqueue[633]:   Please remove the lvm.conf filter, it is ignored with the devices file.
   [    6.016099] dracut-initqueue[633]:   Volume group "qubes_dom0" not found
   [    6.023099] dracut-initqueue[633]:   Cannot process volume group qubes_dom0
   [  OK  ] Finished systemd-cryptsetup@luks\x…d0a33b-7159-4200-a522-4572996039e7.
   [   19.578579] dracut-initqueue[1108]:   Please remove the lvm.conf filter, it is ignored with the devices file.
   [   19.590338] dracut-initqueue[1108]:   Device /dev/mapper/luks-c3d0a33b-7159-4200-a522-4572996039e7 has PVID 0pa2chJfvpIK4JcEbfSCTWNethztG8c0 (devices file none)
   [  152.730429] dracut-initqueue[474]: Warning: dracut-initqueue: timeout, still waiting for following initqueue hooks:
   [  152.745391] dracut-initqueue[474]: Warning: /lib/dracut/hooks/initqueue/finished/devexists-\x2fdev\x2fmapper\x2fqubes_dom0-root.sh: "if ! grep -q After=remote-fs-pre.target /run/systemd/generator/systemd-cryptsetup@*.service 2>/dev/null; then
   [  152.783285] dracut-initqueue[474]: Warning: /lib/dracut/hooks/initqueue/finished/devexists-\x2fdev\x2fqubes_dom0\x2froot.sh: "[ -e "/dev/qubes_dom0/root" ]"
   [  152.801957] dracut-initqueue[474]: Warning: dracut-initqueue: starting timeout scripts
RESULT L1-noho-patched-mixed-vg NO ROOT within 200 s (after 220 s)
```

</details>

<details><summary>CI commands on this commit</summary>

```
# the repository's CI commands (black, pylint, mypy, pytest) in a Fedora 41 container, each printed before its output
# compare the tree, f35a6e23: signing changes the commit ID in the next line, not the tree
## branch commit e725f8333e7b2a3f1fd77c417260a69b5ffb1278 tree f35a6e23e7554513029fef6bdf44459b9eaecf7e on main f2120f69f8fa906698d994c68880c48a2ee87ddd
$ git diff --stat HEAD~1 HEAD
 dracut/modules.d/90qubes-udev/module-setup.sh      |  6 +++++
 dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh | 26 ++++++++++++++++++++++
 2 files changed, 32 insertions(+)
exit status: 0
$ git diff --name-only HEAD~1 HEAD -- vmupdate | wc -l
0
exit status: 0
$ rpm -q black python3-pylint python3-mypy python3-pytest
black-24.4.2-2.fc41.noarch
python3-pylint-3.3.7-1.fc41.noarch
python3-mypy-1.16.0-1.fc41.noarch
python3-pytest-8.3.4-1.fc41.noarch
exit status: 0
$ git clone -q --depth 1 https://github.com/QubesOS/qubes-core-admin-client /root/core-admin-client
exit status: 0
$ black -l80 --check --extend-exclude artifacts/ vmupdate 2>&1 | tail -2
All done! ✨ 🍰 ✨
44 files would be left unchanged.
exit status: 0
$ PYTHONPATH=/root/core-admin-client pylint-3 --ignore=artifacts vmupdate 2>&1 | tail -4

------------------------------------
Your code has been rated at 10.00/10

exit status: 0
$ mypy --install-types --non-interactive --ignore-missing-imports vmupdate 2>&1 | tail -3
Success: no issues found in 44 source files
exit status: 0
$ PYTHONPATH=/root/core-admin-client ./run-tests.sh 2>&1 | tail -4
-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
======================== 45 passed, 2 warnings in 0.51s ========================
<sys>:0: RuntimeWarning: coroutine 'wait_for_domain_shutdown' was never awaited
RuntimeWarning: Enable tracemalloc to get the object allocation traceback
exit status: 0
$ git checkout -q HEAD~1 && git rev-parse --short HEAD
f2120f6
exit status: 0
$ mypy --install-types --non-interactive --ignore-missing-imports vmupdate 2>&1 | tail -3
Success: no issues found in 44 source files
exit status: 0
CI_CHECKS_DONE
CI-EXIT 0
```

</details>

Fixes QubesOS/qubes-issues#11407

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
