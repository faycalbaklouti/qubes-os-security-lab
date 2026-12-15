# EXP-U49-02: `zpool import` and `zfs-import-scan.service` bypass udev ignore flags, probing halted qube zvols, blocking same-named host pool imports, and mounting guest ZFS filesystems in dom0

Security grounds: the attacker is a compromised qube on an opt-in ZFS storage pool writing a ZFS vdev label and pool image into its own `private` or `volatile` zvol (`/dev/xvdb` or `/dev/xvdc`). The boundary crossed is untrusted qube volume contents into dom0 `libblkid` (`/run/blkid/blkid.tab`), `libzpool` vdev label unpacking, and the dom0 ring-0 ZFS kernel module + dom0 VFS mount namespace (`zfs mount -a`). The precondition is an opt-in ZFS storage pool plus either (a) an administrator running `zpool import` / `zpool import <pool>` / `zpool import -a` in dom0 without `-d`, or (b) `zfs-import-scan.service` running (enabled unconditionally in initramfs by `zfs-dracut`, or run whenever `/etc/zfs/zpool.cache` is absent/unused). Live testing on nested Qubes OS 4.3.2 lab `u49` demonstrated that even after the qube is shut down, its `private` zvol `/dev/zd*` stays active in dom0: `zpool import` probes every halted qube zvol and caches guest superblocks in `/run/blkid/blkid.tab`, a guest ZFS label named after an exported secondary host pool (`extpool`) blocks `zpool import extpool` (`more than one matching pool`), and running the `zfs-import-scan.service` + `zfs-mount.service` commands (`zpool import -aN -o cachefile=none` + `zfs mount -a`, or `zpool import -a`) imports the halted qube's ZFS pool into the dom0 kernel and mounts its datasets read-write with `suid,dev,exec` enabled at arbitrary guest-chosen dom0 mountpoints (`/tmp/u49-guest-mounted` and `/u49guestpool`).

## Root cause

In OpenZFS `2.4.4` and `2.4.5` (`lib/libzutil/zutil_import.c:1825-1841` and `lib/libzutil/os/linux/zutil_import_os.c:296-366`), whenever `zpool import` is invoked without `-c <cachefile>`, `-d <dir>`, or `ZPOOL_IMPORT_PATH`:
1. `zpool_find_import()` calls `zpool_find_import_blkid()`.
2. `zpool_find_import_blkid()` calls `blkid_get_cache(&cache, NULL)` and `blkid_probe_all_new(cache)`, which opens and probes every block device in `/proc/partitions` directly from user space as root, ignoring udev's `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` and `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1`, and writes the probed tags into `/run/blkid/blkid.tab`.
3. Every device matching `TYPE="zfs_member"` — including `/dev/zd*` Qubes zvols (which remain present in `/proc/partitions` 24/7 even while their owning qubes are halted and across dom0 reboots) — is dispatched to `zpool_open_func()`, unpacking all four 256 KiB vdev nvlist labels and probing `label_paths()`.
4. `QubesOS/qubes-zfs` (`b6b27b0`, `2.4.5-1`) ships upstream OpenZFS unmodified with `zfs-mount.service` enabled by default (`50-zfs.preset`) and no `/etc/sysconfig/zfs` or `ZPOOL_IMPORT_PATH` filter.

## Live evidence before fix (`09-plant-hostile-payloads.log`, `10-lifecycle-and-snapdev.log`, `12b-post-reboot-1.log`)

Host: `dom0` (`nested-lab-u49-on-e2e1`, KSM on at L0), kernel `6.18.66-2.qubes.fc41.x86_64`, `zfs-2.4.4-1.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64`.

1. Denial of import on an exported secondary host pool (`09-plant-hostile-payloads.log` Case 5b-1, `boot_id=ebcde5a3-...`):
   With host pool `extpool` exported on `/dev/loop2` and throwaway qube `u49-att` writing a ZFS label also named `extpool` (different `pool_guid`) into `/dev/xvdc` (`/dev/zd16`):
   ```text
   cannot import 'extpool': more than one matching pool
   import by numeric ID instead
   zpool import -N extpool (diff guid) rc=1
   ```
   Similarly, writing a ZFS label named `zp` (different `pool_guid`) caused `zpool import -aN` to abort with `cannot import 'zp': pool already exists` (`rc=1`, Case 4c).

2. Dom0 kernel import and arbitrary dom0 mountpoint mount from a halted qube (`10-lifecycle-and-snapdev.log` Step 1, `u49-att` halted, `/dev/zd0` = `zp/qubes/u49-att/private`):
   ```text
   # zpool import -aN -o cachefile=none && zfs mount -a
   NAME                          GUID   SIZE    HEALTH  CACHEFILE
   u49guestpool  14738222793094104874   112M    ONLINE  none
   zp            17081545238258041500  23.5G    ONLINE  -

   TARGET                 SOURCE           FSTYPE OPTIONS
   /tmp/u49-guest-mounted u49guestpool/pwn zfs    rw,relatime,xattr,noacl,casesensitive
   /u49guestpool          u49guestpool     zfs    rw,relatime,xattr,noacl,casesensitive

   # cat /tmp/u49-guest-mounted/marker.txt
   MARKER_FROM_GUEST_ZPOOL
   ```

3. Post-reboot persistence (`12b-post-reboot-1.log`, `boot_id=71545496-...`):
   With all four test qubes halted across a full dom0 reboot, running `zpool import` immediately populated `/run/blkid/blkid.tab` with all four halted qube zvols (`zd0` `LVM2_member`, `zd16` `zfs_member`, `zd32` `btrfs`, `zd48` `linux_raid_member`) and offered `u49guestpool` on `zd16` as `ONLINE`.

## Live verification after Patch 2 (`13-verify-patches-and-regression.log`)

Patch 2 (`patch/0002-system-config-restrict-zpool-import-scan-to-persistent-disk-links.patch` for `QubesOS/qubes-core-admin-linux`) restricts `zfs-import-scan.service` (`ZPOOL_IMPORT_OPTS="-d /dev/disk/by-id -d /dev/disk/by-partuuid"`) and default `ZPOOL_IMPORT_PATH="/dev/disk/by-id:/dev/disk/by-partuuid"` (preserved across `sudo` in `/etc/sudoers.d/qubes`) to persistent disk symlink directories, where real host disks, partitions, and LUKS mappings have links while udev-ignored qube volumes (`/dev/zd*`, `/dev/loop*`, `/dev/mapper/qubes_dom0-vm--*`) have none:

- Root login shell (`su - -c 'zpool import'`) and admin `sudo zpool import`: both printed `no pools available to import` and did not create `/run/blkid/blkid.tab` or open `/dev/zd*`.
- `systemctl restart zfs-import-scan.service` + `zfs mount -a` (with `/etc/zfs/zpool.cache` removed and `u49guestpool` sitting on halted `u49-att/private`): `u49guestpool` was not imported or mounted.
- Positive host pool regression: after `zpool export zp` and removing `/etc/zfs/zpool.cache`, `systemctl restart zfs-import-scan.service` cleanly imported host pool `zp` (`ONLINE`) from `/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_EXPU49ZDISK-part1` while still ignoring `u49guestpool` inside `zp/qubes/u49-att/private`.

A complementary OpenZFS C patch (`patch/openzfs-2.4.5-skip-udev-ignored-devices-in-import.patch`) is also included so `zpool_find_import_blkid()` itself skips `/dev/zd*` and any block device carrying `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` or `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1` even when `ZPOOL_IMPORT_PATH` is unset.
