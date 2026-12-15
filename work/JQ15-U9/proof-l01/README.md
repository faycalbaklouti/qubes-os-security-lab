# dom0 initramfs: LVM ignores system.devices, re-check with a dom0-built patched initramfs

This folder repeats the before/after boot of the earlier record
([4315c8b5](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4315c8b5c2839151b919807be0c71b46277b678a/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md)),
but the "after" initramfs is no longer a hand-made cpio overlay. It is built by `dracut` on a Qubes OS 4.3.2 dom0
with the patched `90qubes-udev/module-setup.sh` (a copy of `/usr/lib/dracut` used through `dracutbasedir=`, so the
installed packages stay untouched; `rpm -V` clean).

## Versions

- dom0: Qubes OS 4.3.2, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, kernel `6.18.66-2.qubes.fc41.x86_64`, Xen `4.19.6`
- The dom0's real `/etc/lvm/devices/system.devices` has one entry, `IDTYPE=crypt_uuid` for its LUKS2 container.
- Boot test: that dom0's own `xen-4.19.6.gz`, `vmlinuz` and initramfs images booted in QEMU 8.2.2/KVM (KSM not relevant to this test).
  Disk `sda`: LUKS2 with the same UUID as the dom0's, PV with the same PVID as in `system.devices`, VG `qubes_dom0` with `root` and `swap`.
  Disk `sdb`: unencrypted PV, VG also named `qubes_dom0` with `root` and `swap`.
  Each root holds a tiny `/sbin/init` that prints which disk it is and lists `/dev/mapper`.

## Result

| Run | initramfs | Disks | Root mounted after the LUKS passphrase |
|---|---|---|---|
| A, before | stock (`/boot`, sha256 `92e263f5...`) | sda + sdb | `dm-0`, `UNENCRYPTED_SECONDARY_DISK_MOUNTED`, LUKS container open |
| B, after | dom0-built with the patch (sha256 `1cec9430...`) | sda + sdb | `dm-1`, `ENCRYPTED_PRIMARY_DISK_MOUNTED`; sdb rejected before unlock (`Volume group "qubes_dom0" not found`) |
| C, regression | dom0-built with the patch | sda only | `dm-1`, `ENCRYPTED_PRIMARY_DISK_MOUNTED` |

## Files

- `dom0-build.log`: the module diff, `rpm -V`, the dom0's `system.devices`, `lsinitrd` of the stock and patched images (they differ only in `etc/lvm/devices/system.devices`).
- `jq15-build.sh`: how the patched image was built on dom0.
- `run_l01_jq15.py`, `run_l01_jq15.out`: disk setup and boot driver, with its summary output.
- `serial-A-*.log`, `serial-B-*.log`, `serial-C-*.log`: full serial consoles (Xen and dom0).
