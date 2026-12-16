# End-to-End Proof: Include `/etc/lvm/devices/system.devices` in Hostonly Dom0 Initramfs (`QubesOS/qubes-core-admin-linux`)

## Environment and Versions

- Qubes OS 4.3.2 dom0 boot artifacts: Xen `4.19.6`, Linux `6.18.66-2.qubes.fc41.x86_64`, stock encrypted hostonly `initramfs-6.18.66-2.qubes.fc41.x86_64.img`
- Shipped dom0 packages: `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64`, `dracut-103-4.fc41.x86_64`, `lvm2-2.03.25-4.fc41.x86_64`, `cryptsetup-2.8.1-1.fc41.x86_64`
- Repository base tested: `QubesOS/qubes-core-admin-linux` `main` at `f2120f6` (cherry-picks cleanly to `release4.3`)
- Virtualization host: KVM nested virtualization (`-machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx`); KSM enabled on the KVM host (deterministic LVM/dracut filtering test; no timing or memory-accounting claim)

## Scenario Tested

1. **KVM Xen + Dom0 Initramfs Boot Test (`l01-kvm-boot.log`):**
   - Primary disk (`sda`): LUKS2 container matching `rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e` holding encrypted `qubes_dom0/root` (ext4 UUID `b4234e79-...`, PID 1 marker `ENCRYPTED_PRIMARY_DISK_MOUNTED`) and `qubes_dom0/swap`.
   - Secondary disk (`sdb`): unencrypted SCSI disk carrying a volume group named `qubes_dom0` with `qubes_dom0/root` (ext4 UUID `1a192972-...`, PID 1 marker `UNENCRYPTED_SECONDARY_DISK_MOUNTED`) and `qubes_dom0/swap`.
   - Kernel command line: `root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.qubes.hide_all_usb`.

| Run | Initramfs | Attached Disks | LUKS Passphrase Prompt & Unlock | Root Filesystem Mounted after `switch_root` |
|---|---|---|---|---|
| `1-control-single-disk` | Stock R4.3.2 `initramfs` | `sda` (LUKS) only | Prompt shown; unlocked `luks-40b2c296-...` | `dm-1` (`b4234e79-...`): **`ENCRYPTED_PRIMARY_DISK_MOUNTED`** |
| `2-before-stock-two-disks` | Stock R4.3.2 `initramfs` (no `system.devices`) | `sda` (LUKS) + `sdb` (unencrypted `qubes_dom0`) | Prompt shown; unlocked `luks-40b2c296-...` | `dm-0` (`1a192972-...`): **`UNENCRYPTED_SECONDARY_DISK_MOUNTED`** (with unlocked `luks-40b2c296-...` open in `/dev/mapper`) |
| `3-after-fixed-two-disks-sysdev` | R4.3.2 `initramfs` + `/etc/lvm/devices/system.devices` | `sda` (LUKS) + `sdb` (unencrypted `qubes_dom0`) | Pre-LUKS `lvm_scan` rejects `sdb` (`Volume group "qubes_dom0" not found`); unlocked `luks-40b2c296-...` | `dm-1` (`b4234e79-...`): **`ENCRYPTED_PRIMARY_DISK_MOUNTED`** |

2. **`dracut-103-4.fc41` Module Packaging Verification (`dracut-module-test.log`):**
   - Stock `90qubes-udev/module-setup.sh` (`--hostonly`): `etc/lvm/devices/system.devices` entries = `0`
   - Patched `90qubes-udev/module-setup.sh` (`--hostonly`): `etc/lvm/devices/system.devices` entries = `1` (exact `IDTYPE=crypt_uuid` allowlist preserved)
   - Patched `90qubes-udev/module-setup.sh` (`--no-hostonly` regression): `etc/lvm/devices/system.devices` entries = `0`
   - Patched `90qubes-udev/module-setup.sh` (unprivileged non-root user with `0700` `/etc/lvm/devices`, `qubes-issues#8206` regression): `dracut` exits `0` cleanly (`entries = 0`)

## Untested Scope

- Tested under KVM booting real Qubes OS 4.3.2 Xen 4.19.6, dom0 kernel `6.18.66-2.qubes.fc41.x86_64`, and stock dom0 initramfs through LUKS unlock and `switch_root` into static PID 1 markers, plus `dracut-103-4.fc41` module builds in Fedora 41.
- A full multi-service Qubes dom0 reboot on physical two-disk bare-metal hardware was not run.

## Rerun on a UEFI Install (14 December 2026)

A rerun on a dom0 installed from the R4.3.2 ISO in UEFI mode on an NVMe disk reproduced the before and after results above. A third boot with the stock module restored started the test disk again: [uefi-nvme-rerun/](uefi-nvme-rerun/README.md).

## Files

- `l01-kvm-boot.log`: verbatim image setup and 3-case KVM Xen boot summary
- `dracut-module-test.log`: Fedora 41 `dracut-103-4.fc41` `90qubes-udev` hostonly, no-hostonly, and non-root verification
- `1-control-single-disk-serial.log`: control single-disk encrypted boot trace
- `2-before-stock-two-disks-serial.log`: stock initramfs two-disk boot trace (mounts unencrypted `sdb` after unlocking `sda`)
- `3-after-fixed-two-disks-sysdev-serial.log`: patched initramfs two-disk boot trace (ignores `sdb`, mounts encrypted `sda`)
- `0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch`: git commit against `QubesOS/qubes-core-admin-linux` `main`
