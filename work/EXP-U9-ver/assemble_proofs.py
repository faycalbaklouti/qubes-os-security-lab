#!/usr/bin/env python3
import os
import shutil

W = "/srv/qubes-lab/runs/completion-20261212/EXP-U9-ver"
C = f"{W}/collected"

# 1. EXP-U9-02 proof folder
P1 = f"{W}/proof/QubesOS__qubes-anaconda__no-auto-oemdrv"
os.makedirs(P1, exist_ok=True)
shutil.copy2(f"{C}/oemdrv_e2e.log", f"{P1}/oemdrv-e2e.log")
shutil.copy2(f"{C}/rpmbuild/rpmbuild.log", f"{P1}/rpmbuild-f41.log")
shutil.copy2(f"{C}/pxe/initrd.sha256", f"{P1}/initrd.sha256")
shutil.copy2(f"{C}/pxe/efi-grub.cfg", f"{P1}/efi-grub.cfg")
shutil.copy2(f"{W}/patch/0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch", f"{P1}/0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch")
for r in [
    "1-before-stock-oemdrv",
    "2-control-stock-notoem",
    "3-after-patched-oemdrv",
    "4-regression-patched-explicit",
    "5-after-patched-oemdrv-gui",
]:
    shutil.copy2(f"{C}/runs/{r}/serial.log", f"{P1}/{r}-serial.log")
shutil.copy2(f"{C}/runs/5-after-patched-oemdrv-gui/installer-welcome-gui.png", f"{P1}/installer-welcome-gui.png")

with open(f"{P1}/README.md", "w") as f:
    f.write("""# End-to-End Proof: Disable Automatic `OEMDRV` Kickstart and Driver-Update Execution in Qubes Installer (`QubesOS/qubes-anaconda`)

## Environment and Versions

- Official ISO: `Qubes-R4.3.2-x86_64.iso` (`sha256: 13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`)
- Hypervisor and installer kernel on ISO: Xen `4.19.5`, Linux `6.18.51-1.qubes.fc41.x86_64`
- Installer packages on ISO: `anaconda-41.35-3.fc41`, `dracut-103-4.fc41`
- Repository base tested: `QubesOS/qubes-anaconda` `main` at `388f85b243a922c3f3efd08f9a3c0d64f351eedd` (`anaconda-41.35-4`, `Patch0001`..`Patch0047` + new `Patch0048`)
- Build and unit-test container: Fedora 41 (`rpm-build-4.20.1`, `python3-kickstart`, `anaconda-41.35.tar.bz2` `sha512: 96093fec096c...8dc370`)
- Virtualization host: KVM nested virtualization (`-machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx`); KSM enabled on the KVM host (deterministic dracut/udev rule test; no timing or memory-accounting claim)

## Scenario Tested

1. Built the `QubesOS/qubes-anaconda` patch series (`0001`..`0048`) via `rpmbuild -bp --nodeps` (`patch -p1 --fuzz=0`) in Fedora 41 and ran the upstream Anaconda dracut kickstart unit test suite (`test_parse_kickstart.py`: 23/23 passed).
2. Attached a 32 MiB VFAT USB mass-storage device carrying:
   - `/ks.cfg` with a `%pre` script printing `EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)`
   - `/rhdd3` and `/rpms/x86_64/oemdrv-dd-marker-1.0-1.x86_64.rpm` (unsigned RPM with `Provides: installer-enhancement = 19.0` installing an `anaconda.service.d` drop-in that prints `EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)`)
3. Booted Xen + dom0 installer kernel + official `Qubes-R4.3.2-x86_64.iso` with the default GRUB menu entry arguments (`inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles`) across five runs:

| Run | Initrd | USB Volume Label | Extra Kernel Arguments | Unsigned `rhdd3` RPM Executed (`uid=0`) | `/ks.cfg` `%pre` Executed (`uid=0`) | Installer State |
|---|---|---|---|---|---|---|
| `1-before-stock-oemdrv` | Stock ISO `initrd.img` | `OEMDRV` | *(none)* | **Yes** (`EXP-U9-OEMDRV-DD`) | **Yes** (`EXP-U9-OEMDRV-KS`) | Silently switched to `automatedInstall` |
| `2-control-stock-notoem` | Stock ISO `initrd.img` | `NOTOEM` | *(none)* | No | No | Normal interactive startup |
| `3-after-patched-oemdrv` | Patched `initrd-patched.img` | `OEMDRV` | *(none)* | **No** | **No** | Normal interactive startup |
| `4-regression-patched-explicit` | Patched `initrd-patched.img` | `OEMDRV` | `inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV` | **Yes** (explicitly requested) | **Yes** (explicitly requested) | Explicit kickstart and DD work |
| `5-after-patched-oemdrv-gui` | Patched `initrd-patched.img` | `OEMDRV` | `quiet` (exact default GRUB entry, no serial override) | **No** | **No** | Graphical `WELCOME TO QUBES OS R4.3.` screen (`installer-welcome-gui.png`) |

## Untested Scope

- Tested through stage-1 `dracut` device enumeration, `driver-updates`, kickstart `%pre`, and stage-2 Anaconda TUI/GUI Welcome screen startup under Xen in KVM.
- A full multi-gigabyte OS installation to disk with the patched initrd and physical bare-metal USB boot were not run.

## Files

- `oemdrv-e2e.log`: verbatim build and 4-run KVM execution summary
- `rpmbuild-f41.log`: Fedora 41 `rpmbuild -bp` (`--fuzz=0`) of all 48 `qubes-anaconda` patches + 23 dracut unit tests
- `1-before-stock-oemdrv-serial.log`: stock ISO default boot with `OEMDRV` stick attached
- `2-control-stock-notoem-serial.log`: stock ISO default boot with `NOTOEM` stick attached
- `3-after-patched-oemdrv-serial.log`: patched initrd default boot with `OEMDRV` stick attached
- `4-regression-patched-explicit-serial.log`: patched initrd with explicit `inst.ks=` and `inst.dd=`
- `5-after-patched-oemdrv-gui-serial.log` and `installer-welcome-gui.png`: full-screen graphical installer Welcome screen capture with `OEMDRV` stick attached and ignored
- `0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch`: git commit against `QubesOS/qubes-anaconda` `main`
""")

# 2. L-01 proof folder
P2 = f"{W}/proof/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices"
os.makedirs(P2, exist_ok=True)
shutil.copy2(f"{C}/l01/run_l01_full.out", f"{P2}/l01-kvm-boot.log")
shutil.copy2(f"{C}/l01/dracut_module_test.log", f"{P2}/dracut-module-test.log")
shutil.copy2(f"{C}/l01/ov/etc/lvm/devices/system.devices", f"{P2}/system.devices.sample")
shutil.copy2(f"{W}/l01-patch/0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch", f"{P2}/0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch")
shutil.copy2(f"{C}/l01/serial-1-control-single-disk.log", f"{P2}/1-control-single-disk-serial.log")
shutil.copy2(f"{C}/l01/serial-2-l01-stock-two-disks.log", f"{P2}/2-before-stock-two-disks-serial.log")
shutil.copy2(f"{C}/l01/serial-3-l01-fixed-two-disks-sysdev.log", f"{P2}/3-after-fixed-two-disks-sysdev-serial.log")

with open(f"{P2}/README.md", "w") as f:
    f.write("""# End-to-End Proof: Include `/etc/lvm/devices/system.devices` in Hostonly Dom0 Initramfs (`QubesOS/qubes-core-admin-linux`)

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

## Files

- `l01-kvm-boot.log`: verbatim image setup and 3-case KVM Xen boot summary
- `dracut-module-test.log`: Fedora 41 `dracut-103-4.fc41` `90qubes-udev` hostonly, no-hostonly, and non-root verification
- `1-control-single-disk-serial.log`: control single-disk encrypted boot trace
- `2-before-stock-two-disks-serial.log`: stock initramfs two-disk boot trace (mounts unencrypted `sdb` after unlocking `sda`)
- `3-after-fixed-two-disks-sysdev-serial.log`: patched initramfs two-disk boot trace (ignores `sdb`, mounts encrypted `sda`)
- `0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch`: git commit against `QubesOS/qubes-core-admin-linux` `main`
""")
print("Assembled both proof directories successfully.")
