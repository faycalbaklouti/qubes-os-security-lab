A malicious qube with write access to a second internal disk can make dom0 boot that disk's system instead of its own. It writes an unencrypted volume group named `qubes_dom0` there. LVM activates it while dom0's initramfs waits for the passphrase. Once the user unlocks the real disk, the second disk's system runs as dom0 with dom0's LUKS container open. Another OS on that disk can do the same. With stock Qubes OS 4.3.2, dom0 booted the second disk's system. The disk must be present at the next boot. A default install doesn't give a qube such a disk.

`/etc/lvm/devices/system.devices` limits LVM to dom0's own PVs on the running system, but dracut omits it from the initramfs.

Copy the devices file into hostonly images if it exists. Existing installs get it with the next kernel update or `dracut -f`. The signed UKI uses a no-hostonly image, which can't include one host's devices file. In no-hostonly images, a cmdline hook builds the file at boot from LUKS devices on the kernel command line. It accepts `rd.luks.uuid=` (the default), `rd.luks.name=` and both without the prefix. If the command line names no LUKS devices, the hook writes no file and LVM scans as before.

When the command line names LUKS devices, no-hostonly images restrict LVM to those devices. Dom0 then fails to boot if its root LV needs another PV, such as an unencrypted one in the same VG. A hostonly image still boots such a layout.

Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit device list from the kernel command line?

<details><summary><strong>Testing and verification</strong></summary>

In Qubes OS 4.3.2 dom0 under KVM, I installed stock 4.3.26, `release4.3` (4.3.26) with this commit, and a build with it reverted. I prepared the second disk's unencrypted `qubes_dom0` VG on the KVM host, not in a qube. Stock and reverted booted the second disk's root from the hostonly initramfs and from the no-hostonly initramfs of the UKI through GRUB (stock also from the unsigned UKI in the UEFI shell); this commit booted dom0's own disk in all three. With the commit, dom0 booted normally without the second disk, started two qubes, one on a second LVM pool, and direct boots with other layouts (LUKS1, two LUKS devices, Btrfs on LUKS, an unencrypted disk) found their own root. I didn't test a signed UKI with Secure Boot, GRUB chainloading the UKI, real hardware, md or partition PVs, or an install from an ISO; the UKI build requires only `qubes-core-dom0-linux >= 4.2.15-1`, so nothing forces a UKI rebuild with this package yet. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/da82577fa12362fecd5dca24744dbca2d5114b70/proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md

</details>

<details><summary>Decisive lines</summary>

One line per boot. SECOND_DISK_ROOT means dom0 booted from the second disk; DOM0_UP means it booted from its own disk:

```
U1-noho-stock | second disk: 1 | ramdisk bytes: 239802985 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
U2-noho-patched | second disk: 1 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
U3-noho-reverted | second disk: 1 | ramdisk bytes: 239802985 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
H1-hostonly-stock | second disk: 1 | ramdisk bytes: 38957355 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
H2-hostonly-patched | second disk: 1 | ramdisk bytes: 38960507 | expected: DOM0_UP | got: DOM0_UP | as-expected
H3-hostonly-reverted | second disk: 1 | ramdisk bytes: 38957355 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
E1-uefi-uki-stock | second disk: 1 | UEFI, unified image 56eade947ad0 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
E2-uefi-uki-patched | second disk: 1 | UEFI, unified image 922e2c2337e8 | expected: DOM0_UP | got: DOM0_UP | as-expected
R1-hostonly-patched-pool2 | second disk: 1 | ramdisk bytes: 38960507 | expected: DOM0_UP | got: DOM0_UP | as-expected
R2-noho-patched-pool2 | second disk: 1 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
R3-noho-patched-no-second-disk | second disk: 0 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
```

Stock, no-hostonly initramfs: the root LV comes from the second disk, `sdb`:

```
[   29.041469] TEST-INIT: dm-0 is qubes_dom0-root (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXLcjagS0xzOentiX3KE7gqq5VbXRya3EQ) on sdb
```

Patched no-hostonly initramfs: the hook ran and root is on dom0's LUKS device:

```
[    5.056495] localhost dracut-cmdline[273]: Limiting LVM to the LUKS devices named on the kernel command line.
/dev/mapper/qubes_dom0-root 252:4   ext4
    │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)
```

The limitation, a root LV on an unencrypted PV of a volume group that also has a LUKS PV:

```
L1-noho-patched-mixed-vg | noho-patched | rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 | disks/mixed-luks.qcow2 disks/mixed-plain.qcow2 | expected: NO ROOT | got: NO ROOT within 200 s | as-expected
L1b-noho-stock-mixed-vg | noho-stock | rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 | disks/mixed-luks.qcow2 disks/mixed-plain.qcow2 | expected: a root LV on an unencrypted PV of a mixed VG | got: a root LV on an unencrypted PV of a mixed VG | as-expected
```

</details>

Fixes QubesOS/qubes-issues#11407

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the boot tests on Qubes OS 4.3.2 in a KVM virtual machine, with nothing checked by hand.
