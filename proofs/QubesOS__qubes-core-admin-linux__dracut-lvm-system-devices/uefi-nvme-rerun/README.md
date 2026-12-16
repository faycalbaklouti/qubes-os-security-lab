# The initramfs and a second `qubes_dom0` volume group: rerun on a UEFI install

The stock initramfs starts the system from a second, unencrypted disk after the user has typed the passphrase, if that disk carries a volume group named `qubes_dom0`. This rerun shows it on a dom0 installed from the R4.3.2 ISO in UEFI mode on an NVMe disk and booted through its own GRUB. The [first proof](../README.md) showed the same with the Qubes builds of Xen, the kernel and the initramfs booted directly, in a virtual machine with SCSI disks.

This is the problem reported as [qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407), with the fix proposed in [qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255).

## Result

The test disk is a 1 GiB image with a volume group `qubes_dom0`, a small root volume and an init program that prints a marker. The script that builds it is published, but its static `init` binary isn't.

| Run | Initramfs | Root after the passphrase |
|---|---|---|
| before | as installed | the test disk: `U42-L01-PLANTED-ROOT: PID 1 FROM UNENCRYPTED SECOND DISK` |
| after | rebuilt with `/etc/lvm/devices/system.devices` inside | dom0's own root on the LUKS volume |
| reverted | stock module restored and rebuilt | the test disk again |

The "after" boot, from the running dom0 (`logs/wave4a.log`):

```text
TARGET SOURCE FSTYPE OPTIONS
/ /dev/mapper/qubes_dom0-root ext4 rw,relatime,discard,stripe=16
NAME SIZE FSTYPE MOUNTPOINTS
sda 1G LVM2_member 
[...]
PV VG PV UUID                               
  /dev/mapper/luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 qubes_dom0 hINlKQ-torD-HwG3-o46M-cA3q-7kYl-q9hkGv
```

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode from the signed ISO: Xen 4.19.5, kernel 6.18.51-1, `qubes-core-dom0-linux` 4.3.23-1 |
| Change in the "after" run | the dracut module `90qubes-udev/module-setup.sh` replaced in dom0 by a version that also installs `/etc/lvm/devices/system.devices` when the initramfs is hostonly, then `dracut -f` |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled; the test disk attached as a second disk |

KSM was on at the KVM host. Nothing here depends on timing or memory. The "after" run used a module typed for this test (`scripts/wave4a.sh`), not the pull request commit. It shows the effect of including the file in the initramfs, not of building the pull request. Lab host names and directories are replaced in the logs. Markers that start with `U42` are this audit's test strings.

## Not covered

- The package built from the pull request.
- Real hardware.
- The first section of `logs/wave4a.log`. It is a different boot test, described in [the S3 folder](../../linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md).

## Files

| File | Content |
|---|---|
| `logs/wave4a.log`, `scripts/wave4a.sh` | the three runs and their script |
| `logs/serial/07-*`, `08-*`, `09-*` | serial console of the three boots |
| `scripts/u42-mk-testdisk.sh` | builds the test disk; its static `init` binary is not published |

The helper scripts are in the [install folder](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

Models used: test run by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
