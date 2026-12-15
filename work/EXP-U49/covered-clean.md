# EXP-U49: Audited Surfaces That Held Up Cleanly

All checks below were verified against both source (`QubesOS/qubes-core-admin` `release4.3` `d092db8bd99f` and `main` `54618967645f`, `QubesOS/qubes-core-admin-linux` `release4.3` `261db2ec539d` and `main` `f2120f69f8fa`, `QubesOS/qubes-zfs` `b6b27b0`, `QubesOS/qubes-zfs-dkms` `5df69e7`, OpenZFS `2.4.4` and `2.4.5`) and live runs in private nested Qubes OS 4.3.2 lab `u49` on `e2e1` (kernel `6.18.66-2.qubes.fc41.x86_64`, Xen `4.19.6`, `zfs-2.4.4-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, KSM on at L0).

## 1. Command construction, qube names, and revision names in `qubes/storage/zfs.py`

`zfs()` (`qubes/storage/zfs.py:264-296`), `zfs_async()` (`:299-324`), `_generate_zfs_command()` (`:327-337`), and `duplicate_disk()` (`:172-212`) execute `/usr/sbin/zfs`, `/usr/sbin/zpool`, and `/usr/bin/dd` through `subprocess.run(..., check=False)` or `asyncio.create_subprocess_exec(*thecmd)` with explicit argument lists and `stdin=subprocess.DEVNULL`. No shell is invoked anywhere in the driver (`shlex.quote` at `:347` is used only for debug log formatting).

Dataset paths are built by `Vid.make()` (`:380-381`) as `{container}/{vm_name}/{volume_name}`. `qubesd` restricts `vm_name` to `[A-Za-z0-9_-]+` (not starting with `-`), `Volume.make()` (`:386-388`) and `VolumeSnapshot.make()` (`:406-409`) forbid `@` in volume and snapshot names, and `admin.vm.volume.Revert` restricts caller-supplied revision names to `[A-Za-z0-9:._-]+` and checks membership in `volume.revisions` before calling `ZFSVolume.revert()`. Every `ZFSAccessor` mutating or query method (`:1027` through `:1767`, 18 call sites) checks `dataset_in_root(dataset, self.root)` (`:118-130`), preventing traversal outside the pool container. `duplicate_disk()` passes `--` before `dd` and prefixes `if=` / `of=` (`:184-196`), preventing option injection.

## 2. Partition table suppression under default `volmode=dev`

When `ZFSPool.__init_container()` creates a new pool container (`zfs.py:638-653`), it sets `volmode=dev` on the container dataset, and all child qube volumes inherit `volmode=dev`. Under `volmode=dev`, OpenZFS sets `GENHD_FL_NO_PART` on the Linux `gendisk`, so the dom0 kernel never parses MBR or GPT partition tables on `/dev/zd*`.

Verified live in `raw/logs/09-plant-hostile-payloads.log` (Case 3): writing a 16-partition GPT table with LVM, md RAID, Btrfs, and ext4 partitions from inside running AppVM `u49-att` onto `/dev/xvdb` created zero `/dev/zd0p*` devices in dom0, and running `blockdev --rereadpt /dev/zd0` as dom0 root failed with `ioctl error on BLKRRPART: Invalid argument` (`rc=1`).

## 3. Passive dom0 udev, ZED, mdadm, Btrfs, udisks2, and `qvm-block` isolation (when `zvol_id` succeeds)

During normal single-volume creation, start, runtime writes, shutdown, snapshot, clone, revert, and backup (`raw/logs/08-create-qube-and-baseline.log`, `09-plant-hostile-payloads.log` Cases 1–4a and 6, `10-lifecycle-and-snapdev.log`, `10b-revert-backup-props.log`), `11-qubes-ignore-zvol-devices.rules` sets `QUBES_IS_PART_OF_QVM_POOL=1`, `DM_UDEV_DISABLE_DISK_RULES_FLAG=1`, and `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1` on every `/dev/zd*` volume in `zp/qubes`.

Because `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1` causes `60-persistent-storage.rules:7` to jump to `persistent_storage_end` before running `blkid` or `OPTIONS+="watch"`, `ID_FS_TYPE`, `ID_FS_UUID`, and `ID_FS_LABEL` remain unset in the udev database:
- `64-btrfs.rules:5` (`ENV{ID_FS_TYPE}!="btrfs"`) exits without calling `btrfs ready`; planting a Btrfs filesystem with the exact UUID (`a744994b-8a45-409a-a434-3e11ad186099`) of a mounted dom0 Btrfs filesystem did not register `/dev/zd*` in `/sys/fs/btrfs` or alter `findfs UUID=...` (`09-plant-hostile-payloads.log` Case 2).
- `64-md-raid-assembly.rules:22-35` exits without running `mdadm --incremental`; `/proc/mdstat` stayed empty (`09-plant-hostile-payloads.log` Case 2).
- `69-dm-lvm.rules:23` (`ENV{ID_FS_TYPE}!="LVM2_member"`) exits without running `lvm pvscan` (`09-plant-hostile-payloads.log` Case 1).
- `90-zfs.rules:4-5` and `zed_udev_monitor` (`cmd/zed/zed_disk_event.c:212-318`) skip `/dev/zd*` because `ID_FS_TYPE` is unset and `/dev/zd*` has no `ID_BUS`, `DM_UUID`, or `/nvme/` devpath (`zed_udev_monitor: /dev/zdX no devid source`).
- `99-qubes-block.rules:18` (`ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}=="1"`) skips `udev-block-add-change`, keeping `qvm-block ls` count at `0` for `dom0:zd*`.

## 4. Default LVM-root R4.3.2 dom0 protection via `/etc/lvm/devices/system.devices`

On a standard LVM-installed Qubes OS 4.3.2 dom0, `/etc/lvm/devices/system.devices` lists only dom0's own LUKS PV (`07-inspect-rules.log`), and `use_devicesfile=1` is enabled by default in `lvm2-2.03.25-4.fc41`. Verified live (`09-plant-hostile-payloads.log` Case 1, `12b-post-reboot-1.log`): `pvs` and `vgs` with default configuration ignore LVM PVs named `qubes_dom0` and `u25_guestvg` planted inside running or halted qube zvols (and even when `lvm pvscan` is forced via udev in `11-helper-failure-modes.log`, `lvm` logs `/dev/zd32 excluded: device is not in devices file`).

## 5. Stock boot-time pool import via `zfs-import-cache.service`

`50-zfs.preset` (`ozfs/zfs-2.4.4/etc/systemd/system/50-zfs.preset`) enables `zfs-import-cache.service` and leaves `zfs-import-scan.service` disabled (`06-setup-zpool.log`). At boot (`12b-post-reboot-1.log`, `boot_id=71545496-04e3-48e1-97dc-82641965d979`), `zfs-import-cache.service` runs `/sbin/zpool import -c /etc/zfs/zpool.cache -aN`, which reads only the host vdev paths recorded in `/etc/zfs/zpool.cache` (`zpool_find_import_cached` in `zutil_import.c:1640-1795`) without calling `blkid_probe_all_new()`. All four halted qube zvols holding guest ZFS, LVM, md, and Btrfs headers came up cleanly ignored after reboot, with `/run/blkid/blkid.tab` absent and `u49guestpool` not imported.

## 6. Same-name + same-GUID active pool check and mismatched vdev-GUID check in OpenZFS

Verified live in `09-plant-hostile-payloads.log` (Cases 5a and 5b-2):
- When a qube writes a ZFS label carrying both the same pool name (`zp`) and the same `pool_guid` (`17081545238258041500`) as dom0's currently active pool, `zpool import` skips the candidate (`zutil_import.c:820-829` filters pools already active in the kernel with matching name and GUID).
- When an exported secondary host pool (`extpool` on `/dev/loop2`) and a guest zvol shared the same `pool_guid` (`5183060154513992536`) but had distinct top-level `vdev_guid` values, `zpool import -N extpool` imported `/dev/loop2` (`REAL_HOST_EXTPOOL`) rather than the guest zvol (`09-plant-hostile-payloads.log` Case 5b-2).

## 7. Volume lifecycle operations: volatile teardown, snapshots, clone, revert, backup, and `ephemeral_volatile`

- Volatile teardown (`ZFSVolume.stop()`, `zfs.py:2484-2486`): `qvm-shutdown` destroys `zp/qubes/<vm>/volatile` (`_remove_volume_and_derived()`), removing its `/dev/zd*` node from dom0 (`09-plant-hostile-payloads.log` Case 6).
- Snapshots under `snapdev=visible` (`10-lifecycle-and-snapdev.log` Step 2): when `snapdev=visible` is set on the parent zpool, read-only snapshot devices `/dev/zd*` (`...@qubes:before-start:*`, `...@qubes-clean-*`) inherit `org.qubes-os:part-of-qvm-pool=true`; `zvol_id` returns the `dataset@snap` name, `zfs list -o org.qubes-os:part-of-qvm-pool -Hp` returns `true`, and `zvol_is_qubes_volume` returns `1` so udev does not probe or export them.
- `qvm-clone`, `qvm-volume revert`, and `qvm-backup` (`10-lifecycle-and-snapdev.log` Step 3, `10b-revert-backup-props.log` Steps 4–5): cloned volumes and temporary backup export clones (`zp/qubes/.exported/<vid>/<rand8>`) inherit `volmode=dev` and `org.qubes-os:part-of-qvm-pool=true`, trigger zero unexpected dom0 opens under kernel audit watches, and destroy the temporary export zvol on `export_end()`.
- `ephemeral_volatile=True` (`10b-revert-backup-props.log` Step 6): uses `qubes.storage.Volume` plain `dm-crypt` (`cryptsetup` with `/dev/urandom` key, no LUKS header parsing) mapped at `/dev/mapper/vm-volatile-<escaped>-crypt@volatile`, which matches `ATTR{dm/name}=="vm-volatile-*"` in `00-qubes-ignore-devices.rules` and gets `DM_UDEV_DISABLE_DISK_RULES_FLAG=1`.

## 8. ZFS native encryption keys, installer defaults, and `qubes-zfs` / `qubes-zfs-dkms` packaging

- Native ZFS encryption: `qubes/storage/zfs.py` contains zero references to ZFS native encryption (`encryption`, `keyformat`, `keylocation`, `load-key`). If an administrator enables ZFS native encryption on the pool or container dataset, keys live solely in dom0 wherever the administrator configures `keylocation` (prompt or dom0 file), never inside a qube; all qube volumes under that container share that dom0 ZFS encryption root, while `ephemeral_volatile=True` layers per-qube ephemeral `dm-crypt` keys over volatile zvols in dom0 RAM.
- Installer (`QubesOS/qubes-anaconda-addon`): does not offer ZFS as a default root or VM pool during installation; ZFS pools in Qubes OS 4.3.2 are strictly opt-in post-install.
- Packaging (`QubesOS/qubes-zfs` `b6b27b0` and `QubesOS/qubes-zfs-dkms` `5df69e7`, `2.4.5-1`; `2.4.4-1` in `qubes-dom0-current`): `.qubesbuilder` verifies upstream OpenZFS release tarballs against `zfs-key.asc` PGP signatures, and spec diffs from upstream OpenZFS 2.4.5 are limited to Fedora 42 `_sbindir` unification, Python `sysconfig` fallback, and DKMS `kernel-devel <= 1000:7.3.1000` / `META` `Linux-Maximum: 7.3` bounds.
