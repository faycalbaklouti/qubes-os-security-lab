The dom0 initramfs activates a volume group named `qubes_dom0` from any disk, not only from dom0's own LUKS container. A second disk written by a qube it was attached to, by another OS, or by someone with brief physical access on an Anti Evil Maid setup can then supply dom0's root, and the initramfs boots it after the user unlocks the real disk (QubesOS/qubes-issues#11407).

The running dom0 is already protected by LVM's devices file, `/etc/lvm/devices/system.devices`. This PR gives LVM in the initramfs the same device list, in both kinds of initramfs:

- Hostonly images get a copy of the devices file.
- Generic images (`dracut --no-hostonly`, like the one in the unified Xen image from qubes-vmm-xen-unified) take the list from the kernel command line: `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>`, one per PV, with the fields of the PV's line in `system.devices`. A cmdline hook writes them into the initramfs devices file, replacing a copied one. On a default install it's one option:
  ```
  rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
  ```
- `dracut --print-cmdline` prints these options for the PVs of the volume groups the host boots from, next to `rd.luks.uuid=` and `rd.lvm.lv=`. It prints none, and warns, if one of those PVs has no stable device ID or a LUKS mapping isn't named `luks-<UUID>` (the name a no-hostonly initramfs gives it), since a partial list would hide part of the VG.

The options carry no PVID on purpose. A devices file whose hostname doesn't match, as in a generic initramfs, makes LVM 2.03 look on every disk for the PVID of an entry whose device is missing, and before the passphrase is entered dom0's own PV is missing. LVM then adopts any device with that PVID (`Devices file PVID … has new device ID loop_file … from /dev/loop0` in the check below). An entry without a PVID matches only the device with that ID. The hostonly copy keeps its PVIDs: its `HOSTNAME=dom0` matches the hostonly initramfs, so that search doesn't start there.

Open question: who should add the option to the command line? The installer could write it next to `rd.luks.uuid=`, or `25_unified_xen_linux` could take it from `dracut --print-cmdline` at `grub2-mkconfig` time. For the test I appended it to `GRUB_CMDLINE_LINUX`. Without the option, a no-hostonly initramfs behaves as before. Like `rd.luks.uuid=`, the option names the root VG's PVs: a separate pool disk added later needs nothing, but adding a PV to `qubes_dom0` itself means updating it.

Tested in a nested Qubes OS 4.3.2 lab (Xen 4.19.6-7, kernel 6.18.66-2, dracut 103-4, lvm2 2.03.25-4) with a second disk carrying an unencrypted `qubes_dom0` VG (a `root` LV with a test `/sbin/init`, and `swap`). The unified images were built the way the qubes-vmm-xen-unified spec builds them, and the exact initramfs from each image's `.ramdisk` section was booted:

| initramfs | qubes-core-dom0-linux | Root that booted |
|---|---|---|
| no-hostonly (unified image) | 4.3.26-1 | the second disk's |
| no-hostonly (unified image) | with this PR | dom0's; for the second disk `Volume group "qubes_dom0" not found` |
| no-hostonly (unified image) | this PR reverted | the second disk's |
| hostonly | 4.3.26-1 | the second disk's |
| hostonly, option removed | with this PR | dom0's (copied devices file) |
| hostonly | with this PR | dom0's |
| hostonly | this PR reverted | the second disk's |

With this PR these kept working: normal boots with both kinds of initramfs, with and without the option, and a qube starting afterwards; a second LVM pool disk added after the option was generated, with a qube on it; the two parts of an R4.2 to R4.3 upgraded layout that matter here (R4.2's `lvm.conf` and an extra devices-file entry like the one `qubes-dist-upgrade` can add, see QubesOS/qubes-dist-upgrade#26); and a fresh R4.3.2 Btrfs install, where nothing changes.

Not tested: the unified image itself under UEFI, and real hardware. In this nested lab OVMF reserves memory inside the range Xen loads the PV dom0 kernel to, so dom0 stops before the initramfs (`Xen hypervisor allocated kernel memory conflicts with E820 map`). The boots above ran under BIOS through the normal GRUB entry, with the same command line `25_unified_xen_linux` passes. Chainloading the image from an ext4 `/boot`, as that script does, also stopped in Xen's EFI loader (`Couldn't obtain the File System Protocol Interface`). Upstream Xen changed the loader so a unified image no longer needs that (xen-project/xen@880e40b187aa); Xen 4.19.6 doesn't have the change. Unencrypted installs and md or partition PVs weren't booted either.

Record: [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c1f4a9e97283b7e9cc4133bd7c507c0edddedc1/proofs/QubesOS__qubes-core-admin-linux__255-uki/README.md), with every boot's log and full serial console.

Fixes QubesOS/qubes-issues#11407

<details><summary>dracut --print-cmdline on the lab dom0 with this PR</summary>

```
=== dracut --print-cmdline with the patched module
 rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root   rd.lvm.lv=qubes_dom0/swap   rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e root=/dev/mapper/qubes_dom0-root rootfstype=ext4 rootflags=rw,relatime,discard,stripe=16

ARGS: rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
# LVM uses devices listed in this file.
# Created by LVM command lvs pid 3961 at Thu Dec  3 00:47:57 2026
# HASH=300533520
HOSTNAME=dom0
VERSION=1.1.5
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
```

</details>

<details><summary>Before: initramfs from the stock unified image (4.3.26-1), option on the command line, second disk attached</summary>

```
## arm U1-noho-stock firmware=bios testdisk=1 entry=- host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a start=2026-12-14T07:08:53Z
BOOTING lab=r255 firmware=bios testdisk=1 host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a date=2026-12-14T07:08:53Z
QEMU_PID=3224480
CRYPTSETUP_SEEN +45s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +60s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=2 +100s
RESULT TEST_ROOT_INIT +121s
QEMU_ALIVE_AFTER False
== console lines
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
[    0.000000] Command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[    0.474519] Xen version: 4.19.6 (preserve-AD)
[    0.481923] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[   76.767344] EXT4-fs (dm-0): mounted filesystem e9b0f001-8ccd-4a9f-9f73-be2a2b0e6145 ro with ordered data mode. Quota mode: none.
[   81.987252] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   83.049226] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   84.064913] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   85.082001] R255-TEST-ROOT-MOUNT: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
## arm U1-noho-stock end=2026-12-14T07:11:00Z
ARM_DONE
```

</details>

<details><summary>After: initramfs from the unified image with this PR</summary>

```
## arm U2-noho-patched firmware=bios testdisk=1 entry=- host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a start=2026-12-14T07:15:07Z
cat: /srv/e2e/r255/vm/qemu.pid: No such file or directory
cat: /srv/e2e/r255/vm/qemu.pid: No such file or directory
BOOTING lab=r255 firmware=bios testdisk=1 host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a date=2026-12-14T07:16:16Z
QEMU_PID=3228227
CRYPTSETUP_SEEN +50s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +65s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=2 +105s
RESULT DOM0_UP +212s
== console lines
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
[    0.000000] Command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[    0.464705] Xen version: 4.19.6 (preserve-AD)
[    0.472109] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[   93.327733] EXT4-fs (dm-4): mounted filesystem 31984903-52ee-4e3b-a130-3e42b1c13b1e ro with ordered data mode. Quota mode: none.
[  109.886511] systemd[1]: Starting systemd-network-generator.service - Generate network units from Kernel command line...
dom0 boot_id=2b367494-09f3-4915-8126-15149fb19902 kernel=6.18.66-2.qubes.fc41.x86_64 qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
== /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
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
== test disk and pool disk
NAME TYPE FSTYPE      SERIAL       MOUNTPOINT
sdb  disk LVM2_member r255testdisk 
sdc  disk             r255pool2    
== initramfs messages about LVM
[   12.638424] localhost kernel: Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[   12.652336] localhost systemd[1]: Expecting device dev-mapper-qubes_dom0\x2droot.device - /dev/mapper/qubes_dom0-root...
[   19.264401] localhost dracut-cmdline[294]: Using kernel command line parameters:  rd.driver.pre=btrfs   placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[   29.683206] localhost dracut-cmdline[294]: LVM uses only the devices from rd.qubes.lvm_device=
[   49.408707] localhost dracut-initqueue[642]: Scanning devices sdb  for LVM logical volumes qubes_dom0/root
[   49.408707] localhost dracut-initqueue[642]: qubes_dom0/swap
[   49.454920] localhost dracut-initqueue[663]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[   49.458285] localhost dracut-initqueue[663]:   Volume group "qubes_dom0" not found
[   49.458285] localhost dracut-initqueue[663]:   Cannot process volume group qubes_dom0
[   82.937085] localhost dracut-initqueue[803]: Scanning devices dm-0 sdb  for LVM logical volumes qubes_dom0/root
[   82.937085] localhost dracut-initqueue[803]: qubes_dom0/swap
[   82.964861] localhost dracut-initqueue[816]:   Please remove the lvm.conf filter, it is ignored with the devices file.
[   82.998067] localhost dracut-initqueue[803]:   qubes_dom0/root thin
[   82.998067] localhost dracut-initqueue[803]:   qubes_dom0/swap linear
[   83.066383] localhost dracut-initqueue[818]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   86.382560] localhost systemd[1]: Found device dev-mapper-qubes_dom0\x2droot.device - /dev/mapper/qubes_dom0-root.
[   86.539169] localhost dracut-initqueue[853]: Please remove the lvm.conf filter, it is ignored with the devices file.
[   89.508419] localhost systemd[1]: Starting systemd-fsck-root.service - File System Check on /dev/mapper/qubes_dom0-root...
[   90.041108] localhost systemd-fsck[881]: /dev/mapper/qubes_dom0-root: clean, 253886/1310720 files, 2484516/5242880 blocks
[   90.226623] localhost systemd[1]: Finished systemd-fsck-root.service - File System Check on /dev/mapper/qubes_dom0-root.
[   97.928453] localhost systemd[1]: Switching root.
[  108.745661] dom0 kernel: Adding 4120572k swap on /dev/mapper/qubes_dom0-swap.  Priority:-2 extents:1 across:4120572k 
[  111.202140] dom0 dmeventd[1009]: Monitoring thin pool qubes_dom0-root--pool-tpool.
[  115.762743] dom0 lvm[972]:   5 logical volume(s) in volume group "qubes_dom0" monitored
[  117.051161] dom0 lvm[1065]: PV /dev/dm-0 online, VG qubes_dom0 is complete.
[  117.591628] dom0 systemd[1]: Started lvm-activate-qubes_dom0.service - /usr/sbin/lvm vgchange -aay --autoactivation event qubes_dom0.
[  127.945063] dom0 dmeventd[1009]: Monitoring thin pool qubes_dom0-vm--pool-tpool.
[  130.156236] dom0 lvm[1098]:   63 logical volume(s) in volume group "qubes_dom0" now active
[  130.465476] dom0 systemd[1]: lvm-activate-qubes_dom0.service: Deactivated successfully.
## arm U2-noho-patched end=2026-12-14T07:20:17Z
ARM_DONE
```

</details>

<details><summary>Reverted: initramfs from the unified image with both commits reverted</summary>

```
## arm U3-noho-revert firmware=bios testdisk=1 entry=- host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a start=2026-12-14T07:20:30Z
cat: /srv/e2e/r255/vm/qemu.pid: No such file or directory
cat: /srv/e2e/r255/vm/qemu.pid: No such file or directory
BOOTING lab=r255 firmware=bios testdisk=1 host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a date=2026-12-14T07:21:41Z
QEMU_PID=3229800
CRYPTSETUP_SEEN +45s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=1 +60s
SENDING_LUKS_PASSPHRASE_VIA_QMP try=2 +100s
RESULT TEST_ROOT_INIT +121s
QEMU_ALIVE_AFTER False
== console lines
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
[    0.000000] Command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[    0.469565] Xen version: 4.19.6 (preserve-AD)
[    0.476933] Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e
[   82.929488] EXT4-fs (dm-0): mounted filesystem e9b0f001-8ccd-4a9f-9f73-be2a2b0e6145 ro with ordered data mode. Quota mode: none.
[   88.687400] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   89.703511] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   90.720445] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   91.737408] R255-TEST-ROOT-MOUNT: 42 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
## arm U3-noho-revert end=2026-12-14T07:23:50Z
ARM_DONE
```

</details>

<details><summary>Placing each unified image's initramfs (byte-for-byte check against its .ramdisk section)</summary>

```
### dom0: bash /root/r255/usenoho.sh stock
the first 239783900 bytes of the .ramdisk section of uki-stock/uki.efi equal uki-stock/initramfs.img (239783900 bytes in the section)
9eee3523c2a964d693921defe506aeece8733a54bd55a160c77ee5edb391b004  /root/r255/uki-stock/uki.efi
40682fa4d6d96147e273bec07247cc0c5c5c2a4ecb961751808e323e49a69779  /root/r255/uki-stock/initramfs.img
40682fa4d6d96147e273bec07247cc0c5c5c2a4ecb961751808e323e49a69779  /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
### dom0: bash /root/r255/usenoho.sh patched
the first 239784512 bytes of the .ramdisk section of uki-patched/uki.efi equal uki-patched/initramfs.img (239784512 bytes in the section)
208e2405c13442c32e0e97ca8bd89d3bf48ac4d1d382df468499b988b5dbc332  /root/r255/uki-patched/uki.efi
1d7adaaa6cecbef664614adb6eba2515badcbc6e6244e364b32b213f507a9136  /root/r255/uki-patched/initramfs.img
1d7adaaa6cecbef664614adb6eba2515badcbc6e6244e364b32b213f507a9136  /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
### dom0: bash /root/r255/usenoho.sh revert
the first 239783900 bytes of the .ramdisk section of uki-revert/uki.efi equal uki-revert/initramfs.img (239783900 bytes in the section)
9402a2c917e77b019bef3fa6dc8cc8a4616214aca09d874f6478c2e19094eb27  /root/r255/uki-revert/uki.efi
40682fa4d6d96147e273bec07247cc0c5c5c2a4ecb961751808e323e49a69779  /root/r255/uki-revert/initramfs.img
40682fa4d6d96147e273bec07247cc0c5c5c2a4ecb961751808e323e49a69779  /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
### dom0: bash /root/r255/usenoho.sh patched
the first 239784512 bytes of the .ramdisk section of uki-patched/uki.efi equal uki-patched/initramfs.img (239784512 bytes in the section)
208e2405c13442c32e0e97ca8bd89d3bf48ac4d1d382df468499b988b5dbc332  /root/r255/uki-patched/uki.efi
1d7adaaa6cecbef664614adb6eba2515badcbc6e6244e364b32b213f507a9136  /root/r255/uki-patched/initramfs.img
1d7adaaa6cecbef664614adb6eba2515badcbc6e6244e364b32b213f507a9136  /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
```

</details>

<details><summary>Hostonly arms H1-H4 (stock, this PR without the option, this PR with it, reverted): the relevant lines; full logs in the proof folder</summary>

```
## arm H1-hostonly-stock firmware=bios testdisk=1 entry=- host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a start=2026-12-14T07:38:47Z
(XEN)  Init. ramdisk: 00000003fdad8000->00000003fffffa5d
RESULT TEST_ROOT_INIT +111s
[   90.223541] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   91.246011] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   92.268723] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   93.290529] R255-TEST-ROOT-MOUNT: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
## arm H1-hostonly-stock end=2026-12-14T07:41:51Z

## arm H2-hostonly-patched-noopt firmware=bios testdisk=1 entry=- host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a start=2026-12-14T07:57:40Z
(XEN)  Init. ramdisk: 00000003fdad7000->00000003fffff293
RESULT DOM0_UP +191s
/dev/mapper/qubes_dom0-root 252:4   ext4
[   43.892438] dom0 dracut-initqueue[628]: Scanning devices sdb  for LVM logical volumes qubes_dom0/root
[   43.962834] dom0 dracut-initqueue[649]:   Volume group "qubes_dom0" not found
[   43.962834] dom0 dracut-initqueue[649]:   Cannot process volume group qubes_dom0
[   83.321582] dom0 dracut-initqueue[996]: Scanning devices dm-0 sdb  for LVM logical volumes qubes_dom0/root
[   83.800383] dom0 dracut-initqueue[996]:   qubes_dom0/root thin
## arm H2-hostonly-patched-noopt end=2026-12-14T08:02:27Z

## arm H3-hostonly-patched-opt firmware=bios testdisk=1 entry=- host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a start=2026-12-14T08:03:50Z
(XEN)  Init. ramdisk: 00000003fdad7000->00000003fffff293
RESULT DOM0_UP +192s
/dev/mapper/qubes_dom0-root 252:4   ext4
[   22.494507] dom0 dracut-cmdline[266]: LVM uses only the devices from rd.qubes.lvm_device=
[   37.749956] dom0 dracut-initqueue[630]: Scanning devices sdb  for LVM logical volumes qubes_dom0/root
[   38.023281] dom0 dracut-initqueue[651]:   Volume group "qubes_dom0" not found
[   38.023281] dom0 dracut-initqueue[651]:   Cannot process volume group qubes_dom0
[   79.552560] dom0 dracut-initqueue[1042]: Scanning devices dm-0 sdb  for LVM logical volumes qubes_dom0/root
[   79.813309] dom0 dracut-initqueue[1042]:   qubes_dom0/root thin
## arm H3-hostonly-patched-opt end=2026-12-14T08:08:32Z

## arm H4-hostonly-revert firmware=bios testdisk=1 entry=- host=lab-host host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a start=2026-12-14T08:14:05Z
(XEN)  Init. ramdisk: 00000003fdad8000->00000003fffffa5d
RESULT TEST_ROOT_INIT +40s
[   24.782160] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   25.794214] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   26.806619] R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init
[   27.819204] R255-TEST-ROOT-MOUNT: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root ro
## arm H4-hostonly-revert end=2026-12-14T08:15:14Z
```

</details>

<details><summary>Must keep working: every arm, qube starts, the added pool disk, the upgraded layout</summary>

```
U1-noho-stock testdisk=1 expected=TEST_ROOT_INIT got=TEST_ROOT_INIT initrd_bytes=239783900 OK
M1-maint-noho-stock testdisk=0 expected=DOM0_UP got=DOM0_UP initrd_bytes=239783900 OK
U2-noho-patched testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=239784512 OK
U3-noho-revert testdisk=1 expected=TEST_ROOT_INIT got=TEST_ROOT_INIT initrd_bytes=239783900 OK
M2-maint testdisk=0 expected=DOM0_UP got=DOM0_UP initrd_bytes=239783900 OK
H1-hostonly-stock testdisk=1 expected=TEST_ROOT_INIT got=TEST_ROOT_INIT initrd_bytes=38959709 OK
M3-maint testdisk=0 expected=DOM0_UP got=DOM0_UP initrd_bytes=38959709 OK
H2-hostonly-patched-noopt testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=38961811 OK
H3-hostonly-patched-opt testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=38961811 OK
H4-hostonly-revert testdisk=1 expected=TEST_ROOT_INIT got=TEST_ROOT_INIT initrd_bytes=38959709 OK
M4-maint testdisk=0 expected=DOM0_UP got=DOM0_UP initrd_bytes=38959709 OK
R1-noho-patched-normal testdisk=0 expected=DOM0_UP got=DOM0_UP initrd_bytes=239784512 OK
R2-hostonly-patched-normal testdisk=0 expected=DOM0_UP got=DOM0_UP initrd_bytes=38961811 OK
R3-noho-patched-pool2-added testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=239784512 OK
R3-hostonly-patched-pool2-added testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=38964253 OK
R4-noho-patched-without-option testdisk=0 expected=DOM0_UP got=DOM0_UP initrd_bytes=239784512 OK
R5-hostonly-upgraded-layout testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=38957581 OK
R5-noho-upgraded-layout testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=239784512 OK
R7-noho-patched-pool2-qube testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=239784512 OK
R7-hostonly-patched-pool2-qube testdisk=1 expected=DOM0_UP got=DOM0_UP initrd_bytes=38964260 OK


### dom0: bash /root/r255/qubetest.sh e2e-rev255-vm
QUBE_OK e2e-rev255-vm 6.18.64-1.qubes.fc41.x86_64
### dom0: vgs; qvm-pool info pool2 | head -5; bash /root/r255/qubetest.sh e2e-rev255-pool2vm
  qubes_dom0    1  65   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   1   0 wz--n-  <8.00g 820.00m
QUBE_OK e2e-rev255-pool2vm 6.18.64-1.qubes.fc41.x86_64
### dom0: vgs; lvs qubes_pool2
  qubes_dom0    1  67   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   1   0 wz--n-  <8.00g 820.00m
  pool2 qubes_pool2 twi-a-tz-- <7.18g             0.00   10.74
### dom0: vgs; pvs; bash /root/r255/usenoho.sh patched
  qubes_dom0    1  67   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   1   0 wz--n-  <8.00g 820.00m
  /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e qubes_dom0  lvm2 a--  118.98g  <9.54g
  /dev/sdc                                              qubes_pool2 lvm2 a--   <8.00g 820.00m
### dom0: vgs; lvs qubes_pool2; bash /root/r255/qubetest.sh e2e-rev255-pool2vm; qvm-volume list e2e-rev255-pool2vm
  qubes_dom0    1  65   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   2   0 wz--n-  <8.00g 820.00m
  pool2                         qubes_pool2 twi-aotz-- <7.18g              0.00   10.79                           
  vm-e2e-rev255-pool2vm-private qubes_pool2 Vwi-a-tz--  2.00g pool2        0.00                                   
QUBE_OK e2e-rev255-pool2vm 6.18.64-1.qubes.fc41.x86_64
pool2:qubes_pool2/vm-e2e-rev255-pool2vm-private   e2e-rev255-pool2vm  private      Yes
pool2:qubes_pool2/vm-e2e-rev255-pool2vm-volatile  e2e-rev255-pool2vm  volatile     No
### dom0: vgs; bash /root/r255/qubetest.sh e2e-rev255-pool2vm
  qubes_dom0    1  65   0 wz--n- 118.98g  <9.54g
  qubes_pool2   1   3   0 wz--n-  <8.00g 820.00m
QUBE_OK e2e-rev255-pool2vm 6.18.64-1.qubes.fc41.x86_64
### dom0: qvm-pool add pool2 lvm_thin -o volume_group=qubes_pool2 -o thin_pool=pool2 && qvm-pool info pool2 | head -6
name                pool2
driver              lvm_thin
ephemeral_volatile  False
revisions_to_keep   1
size                7709130752
thin_pool           pool2
### dom0: qvm-remove -f e2e-rev255-pool2vm 2>&1 | tail -1; qvm-create -P pool2 --class AppVM --template fedora-44-xfce --label blue --property netvm="" --property memory=600 --property maxmem=600 e2e-rev255-pool2vm && qvm-prefs e2e-rev255-pool2vm qrexec_timeout 1800 && qvm-volume list e2e-rev255-pool2vm
pool2:qubes_pool2/vm-e2e-rev255-pool2vm-private   e2e-rev255-pool2vm  private      No
pool2:qubes_pool2/vm-e2e-rev255-pool2vm-volatile  e2e-rev255-pool2vm  volatile     No
### dom0: bash /root/r255/setarg.sh on && bash /root/r255/usenoho.sh patched && cat /etc/lvm/devices/system.devices && echo "== dracut --print-cmdline with the second pool disk present" && dracut --print-cmdline 2>&1
11:GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.hide_all_usb"
12:GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e"
grub.cfg lines with rd.qubes.lvm_device=: 6
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
IDTYPE=sys_serial IDNAME=r255pool2 DEVNAME=/dev/sdc PVID=V40uYW9f6YcYvLKmWSBSCfq1Kx9tEekI
== dracut --print-cmdline with the second pool disk present
 rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root   rd.lvm.lv=qubes_dom0/swap   rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e root=/dev/mapper/qubes_dom0-root rootfstype=ext4 rootflags=rw,relatime,discard,stripe=16
### dom0: bash /root/r255/upgraded.sh on && bash /root/r255/setarg.sh on
14536b35285911450cab11838a4493c9c4e2b4cc5711261c4d6a4c50ebbb1fb3  /etc/lvm/lvm.conf
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
IDTYPE=sys_serial IDNAME=r255pool2 DEVNAME=/dev/sdb PVID=V40uYW9f6YcYvLKmWSBSCfq1Kx9tEekI
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=r255fakeVolatilePVidForUpgradeTst
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e DEVNAME=/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e PVID=s6wpbXBH5xKBB0uo2Z0kzaVPuAIKTcIL
IDTYPE=sys_serial IDNAME=r255pool2 DEVNAME=/dev/sdb PVID=V40uYW9f6YcYvLKmWSBSCfq1Kx9tEekI
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=r255fakeVolatilePVidForUpgradeTs
== dracut --print-cmdline
 rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root   rd.lvm.lv=qubes_dom0/swap   rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e root=/dev/mapper/qubes_dom0-root rootfstype=ext4 rootflags=rw,relatime,discard,stripe=16
11:GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.hide_all_usb"
12:GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e"
grub.cfg lines with rd.qubes.lvm_device=: 6
```

</details>

<details><summary>Why the options carry no PVID: LVM 2.03.25 in dom0 with a devices file that has no hostname line</summary>

```
### dom0: bash /root/r255/refreshcheck.sh
dom0 boot_id=0f2efbd9-93dd-403a-b2d8-b37427ac0588 lvm2-2.03.25-4.fc41.x86_64
870d026892a1e00cf799be850f7aa533cb6900b03d2eecd8e827646fa68a58ca  /etc/lvm/devices/system.devices
  Physical volume "/dev/loop0" successfully created.
scratch PV /dev/loop0 PVID=n3Q5Cn-Acfv-Ffwu-LbHf-Xr1d-D0fg-Ir1Nns
== devices file r255-withpvid.devices:
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0123456789abcdef0123456789abcdef-luks-01234567-89ab-cdef-0123-456789abcdef PVID=n3Q5CnAcfvFfwuLbHfXr1dD0fgIr1Nns
-- pvs --devicesfile r255-withpvid.devices
  Devices file PVID n3Q5CnAcfvFfwuLbHfXr1dD0fgIr1Nns has new device ID loop_file /root/r255/pvcopy.img from /dev/loop0.
  PV         PV UUID                               
  /dev/loop0 n3Q5Cn-Acfv-Ffwu-LbHf-Xr1d-D0fg-Ir1Nns
-- the file afterwards:
HOSTNAME=dom0
VERSION=1.1.3
IDTYPE=loop_file IDNAME=/root/r255/pvcopy.img DEVNAME=/dev/loop0 PVID=n3Q5CnAcfvFfwuLbHfXr1dD0fgIr1Nns
== devices file r255-nopvid.devices:
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0123456789abcdef0123456789abcdef-luks-01234567-89ab-cdef-0123-456789abcdef
-- pvs --devicesfile r255-nopvid.devices
-- the file afterwards:
HOSTNAME=dom0
VERSION=1.1.3
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0123456789abcdef0123456789abcdef-luks-01234567-89ab-cdef-0123-456789abcdef DEVNAME=. PVID=.
870d026892a1e00cf799be850f7aa533cb6900b03d2eecd8e827646fa68a58ca  /etc/lvm/devices/system.devices
REFRESHCHECK_DONE
```

</details>

<details><summary>Fresh R4.3.2 Btrfs install (stage A: install this PR's build, rebuild the initramfs; stage B: boot it)</summary>

```
done
dom0 boot_id=21c56c6d-88b6-4647-a6e8-654355a271cb kernel=6.18.51-1.qubes.fc41.x86_64 date=2026-12-14T07:30:06Z
btrfs-progs-6.17.1-1.fc41.x86_64
dracut-103-4.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-linux-4.3.23-1.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
== root and block devices
/dev/mapper/luks-088dba3e-e566-432b-ba09-7db52118c4b2[/root] btrfs rw,relatime,discard=async,space_cache=v2,subvolid=256,subvol=/root
NAME                                          TYPE  FSTYPE      MOUNTPOINT
sda                                           disk              
├─sda1                                        part              
├─sda2                                        part  ext4        /boot
├─sda3                                        part  crypto_LUKS 
│ └─luks-b2d1d14c-806a-4f98-98fa-b07800cdf4a3 crypt swap        [SWAP]
└─sda4                                        part  crypto_LUKS 
  └─luks-088dba3e-e566-432b-ba09-7db52118c4b2 crypt btrfs       /
sdb                                           disk  ext4        
zram0                                         disk              [SWAP]
devices file: ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
== dracut --print-cmdline (stock)
 rd.driver.pre=btrfs rd.luks.uuid=luks-b2d1d14c-806a-4f98-98fa-b07800cdf4a3 rd.luks.uuid=luks-088dba3e-e566-432b-ba09-7db52118c4b2 root=/dev/mapper/luks-088dba3e-e566-432b-ba09-7db52118c4b2 rootfstype=btrfs rootflags=rw,relatime,discard=async,space_cache=v2,subvolid=256,subvol=/root,subvol=root
qubes-core-dom0-linux-4.3.26-1.1.r255.########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.3.23-1.fc41   ########################################
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.1.r255.fc41.x86_64
rpm -V: clean
DRACUT_HOSTONLY_OK
== initramfs: qubes hook present, no devices file
-rwxr-xr-x   1 root     root         1679 Aug 21  2025 var/lib/dracut/hooks/cmdline/30-qubes-lvm-devices.sh
== dracut --print-cmdline (patched)
 rd.driver.pre=btrfs rd.luks.uuid=luks-b2d1d14c-806a-4f98-98fa-b07800cdf4a3 rd.luks.uuid=luks-088dba3e-e566-432b-ba09-7db52118c4b2 root=/dev/mapper/luks-088dba3e-e566-432b-ba09-7db52118c4b2 rootfstype=btrfs rootflags=rw,relatime,discard=async,space_cache=v2,subvolid=256,subvol=/root,subvol=root
dom0 boot_id=36d63339-c3e1-49de-94a8-df4b88e2f269 kernel=6.18.51-1.qubes.fc41.x86_64 date=2026-12-14T07:37:29Z
btrfs-progs-6.17.1-1.fc41.x86_64
dracut-103-4.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-linux-4.3.26-1.1.r255.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
== root and block devices
/dev/mapper/luks-088dba3e-e566-432b-ba09-7db52118c4b2[/root] btrfs rw,relatime,discard=async,space_cache=v2,subvolid=256,subvol=/root
NAME                                          TYPE  FSTYPE      MOUNTPOINT
sda                                           disk              
├─sda1                                        part              
├─sda2                                        part  ext4        /boot
├─sda3                                        part  crypto_LUKS 
│ └─luks-b2d1d14c-806a-4f98-98fa-b07800cdf4a3 crypt swap        [SWAP]
└─sda4                                        part  crypto_LUKS 
  └─luks-088dba3e-e566-432b-ba09-7db52118c4b2 crypt btrfs       /
sdb                                           disk  ext4        
zram0                                         disk              [SWAP]
devices file: ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
== /proc/cmdline
placeholder root=UUID=43b70c2f-a3c6-4bf9-b3a0-a5d5371b86fe ro rootflags=subvol=root console=hvc0 console=tty0 rd.luks.uuid=luks-088dba3e-e566-432b-ba09-7db52118c4b2 rd.luks.uuid=luks-b2d1d14c-806a-4f98-98fa-b07800cdf4a3 plymouth.ignore-serial-consoles console=hvc0
== this boot's initramfs: dracut messages, hook messages
[    8.675248] dom0 systemd[1]: Starting dracut-cmdline-ask.service - dracut ask for additional cmdline parameters...
[    9.260974] dom0 systemd[1]: Finished dracut-cmdline-ask.service - dracut ask for additional cmdline parameters.
[    9.306283] dom0 systemd[1]: Starting dracut-cmdline.service - dracut cmdline hook...
[    9.627955] dom0 dracut-cmdline[274]: dracut-103-4.fc41
[    9.683541] dom0 dracut-cmdline[274]: Using kernel command line parameters:  rd.driver.pre=btrfs   placeholder root=UUID=43b70c2f-a3c6-4bf9-b3a0-a5d5371b86fe ro rootflags=subvol=root console=hvc0 console=tty0 rd.luks.uuid=luks-088dba3e-e566-432b-ba09-7db52118c4b2 rd.luks.uuid=luks-b2d1d14c-806a-4f98-98fa-b07800cdf4a3 plymouth.ignore-serial-consoles console=hvc0
[   10.560893] dom0 dracut-cmdline[274]: Warning: USB in dom0 is not restricted. Consider rd.qubes.hide_all_usb or usbcore.authorized_default=0.
[   12.890498] dom0 systemd[1]: Finished dracut-cmdline.service - dracut cmdline hook.
[   15.162059] dom0 systemd[1]: Starting dracut-initqueue.service - dracut initqueue hook...
[   15.923943] dom0 systemd[1]: Reload requested from client PID 492 ('systemctl') (unit dracut-initqueue.service)...
[   26.790234] dom0 systemd[1]: Finished dracut-initqueue.service - dracut initqueue hook.
[   29.543061] dom0 systemd[1]: dracut-initqueue.service: Deactivated successfully.
[   29.543148] dom0 systemd[1]: Stopped dracut-initqueue.service - dracut initqueue hook.
(end)
== failed units
```

</details>

<details><summary>Static checks and build</summary>

```
$ bash -n dracut/modules.d/90qubes-udev/module-setup.sh && sh -n dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
OK
$ shellcheck --version
ShellCheck - shell script analysis tool
version: 0.9.0
$ shellcheck -s bash dracut/modules.d/90qubes-udev/module-setup.sh

In dracut/modules.d/90qubes-udev/module-setup.sh line 7:
    local _devices_file="$dracutsysrootdir/etc/lvm/devices/system.devices"
                         ^---------------^ SC2154 (warning): dracutsysrootdir is referenced but not assigned.

In dracut/modules.d/90qubes-udev/module-setup.sh line 13:
    for _dev in "${!host_fs_types[@]}"; do
                 ^------------------^ SC2154 (warning): host_fs_types is referenced but not assigned.

In dracut/modules.d/90qubes-udev/module-setup.sh line 58:
    inst_hook cmdline 30 "$moddir/qubes-lvm-devices.sh"
                          ^-----^ SC2154 (warning): moddir is referenced but not assigned.

For more information:
  https://www.shellcheck.net/wiki/SC2154 -- dracutsysrootdir is referenced bu...
$ shellcheck -s sh dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh

In dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh line 12:
type getargs > /dev/null 2>&1 || . /lib/dracut-lib.sh
                                   ^----------------^ SC1091 (info): Not following: /lib/dracut-lib.sh was not specified as input (see shellcheck -x).

For more information:
  https://www.shellcheck.net/wiki/SC1091 -- Not following: /lib/dracut-lib.sh...
$ git log --format="%h %an <%ae> %s" -2
7f5491d faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> dracut: let a no-hostonly initramfs take the LVM devices from cmdline
696df56 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> dracut: include the LVM devices file in hostonly initramfs


== qubes-core-dom0-linux-4.3.26-1.1.r255.fc41.x86_64.rpm
/usr/lib/dracut/modules.d/90qubes-udev
/usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
/usr/lib/dracut/modules.d/90qubes-udev/qubes-lvm-devices.sh
== qubes-core-dom0-linux-4.3.26-1.2.r255rev.fc41.x86_64.rpm
/usr/lib/dracut/modules.d/90qubes-udev
/usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
== qubes-core-dom0-linux-kernel-install-4.3.26-1.1.r255.fc41.x86_64.rpm
```

</details>

Written with AI assistance.
