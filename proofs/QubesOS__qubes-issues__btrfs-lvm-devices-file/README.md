# End-to-end verification: fresh R4.3.2 Btrfs installs lack an LVM devices file

Independent verification on a fresh Qubes OS R4.3.2 Btrfs install (`varlibqubes`, `file-reflink` pool) in a nested KVM lab (KSM enabled at L0).

## Target and versions

- Scope: fresh R4.3.2 Btrfs install plus a secondary LVM thin pool set up per the Qubes secondary-storage guide (QSB-078 configuration (a))
- Official ISO: `Qubes-R4.3.2-x86_64.iso` (sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, GPG verified; `00-iso-dl-verify.txt`)
- dom0 environment (`u25vb-vb01.txt`): kernel `6.18.51-1.qubes.fc41.x86_64`, Xen `4.19.5`, `lvm2-2.03.25-4.fc41`, `qubes-core-dom0-4.3.51-1.fc41`, `dracut-103-4.fc41`, `util-linux-2.40.4-1.fc41`

## Three-arm and control results

A fresh R4.3.2 Btrfs install has `use_devicesfile=1`, `scan_lvs=0`, `global_filter=["a|.*|"]`, and no `/etc/lvm/devices/system.devices` file. Every running qube's volume is a dom0 loop device. When the user later sets up a secondary LVM disk (`cryptsetup`, `pvcreate`, `vgcreate ver_secpool`, `lvcreate -T`, `qvm-pool add`), `lvm2` 2.03.25 checks for existing VGs before auto-creating `system.devices` (`u25vb-vb03v2.txt`, `u25vb-vb03b.txt`).

| Arm / control | Starting state | `pvcreate` result | Secondary pool with colliding guest VG `ver_secpool` |
|---|---|---|---|
| 1. Baseline | No `system.devices`, guest VG on `/dev/loop2` | `Not creating system devices file due to existing VGs.` (no file) | After `/run/lvm/hints` invalidates (`duplicate_vgnames`): `qvm-start` `rc=1`, `qvm-volume extend` `rc=1`, `qvm-create` `rc=1`; recovers when guest stops (`RECOVERY_QREXEC_OK`) |
| Control B | No `system.devices`, no guest VG | Auto-creates `system.devices` with only the new LUKS PV | Protected (only new LUKS PV in devices file) |
| 2. Fixed state | Empty `system.devices` created by `lvmdevices --refresh --update` (`lvmdevices --check` `rc=0`) | Adds new LUKS PV to `system.devices` even while guest VG is present | Guest VG ignored; `qvm-start` `rc=0` (`ARM2_LVMQ_OK`), `qvm-create` `rc=0`, `qvm-remove` `rc=0`, `vgextend` with 2nd LUKS PV `rc=0` (`lvmdevices --check` `rc=0`) |
| 3. Reverted | Remove `system.devices` with same colliding guest active | n/a | `qvm-start` `rc=1` and `qvm-create` `rc=1` fail again (`Multiple VGs found with the same name: skipping ver_secpool`) |

Note on creating an empty devices file: `touch /etc/lvm/devices/system.devices` leaves `lvmdevices --check` returning exit code `5` (`HOSTNAME=dom0: add / Updates needed for devices file.`), whereas `lvmdevices --refresh --update` writes a valid `VERSION=1.1.1` file with `HOSTNAME=dom0` and `# HASH=...` and passes `lvmdevices --check` (`rc=0`).

## Note on libblkid probing on Btrfs (tracker-only hardening)

In the same `u25vb-vb03b.txt` log, a running Btrfs qube wrote a Btrfs filesystem carrying dom0's exact root UUID (`3a8c8924-978a-4a62-ba96-ec10d5b4dd93`) onto `/dev/xvdc`. Running default `blkid` (which refreshes `/run/blkid/blkid.tab` as dracut does during kernel updates) probed `/dev/loop2` and cached the forged UUID in `/run/blkid/blkid.tab`, while `blkid -U`, `findfs`, `/dev/disk/by-uuid`, `btrfs filesystem show`, and `udev` all remained anchored to dom0's real LUKS root device. No consumer was misled.

## Not tested

- Building and installing a modified Qubes installer (`qubes-anaconda` / `qubes-anaconda-addon`) ISO that runs `lvmdevices --refresh --update` on non-LVM installs; only the resulting dom0 state was tested.
- Bare-metal hardware (tests ran in a nested KVM lab with KSM enabled at L0).

## Files

- `00-iso-dl-verify.txt`: R4.3.2 ISO GPG and digest verification
- `u25vb-vb01.txt`: fresh Btrfs baseline
- `u25vb-vb03v2.txt`: Arm 1, Control B, Arm 2 (`lvmdevices --refresh --update` vs `touch`, `vgextend`), Arm 3 revert
- `u25vb-vb03b.txt`: clean Arm 1 run (showing `/run/lvm/hints` invalidation, `qvm-start`/`qvm-volume extend`/`qvm-create` failures and recovery) plus the forged-UUID `blkid` check
