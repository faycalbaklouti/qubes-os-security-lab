# Context for the council: EXP-U49-02-FABLE (dom0 `zpool import` and qube volumes)

Facts checked on 14 Dec 2026 from the sources named. Local copies on this host (aws2): OpenZFS `zfs-2.4.5` at `/var/tmp/EXP-U49-02-FABLE/zfs`, OpenZFS master `47e36ce1` at `/var/tmp/EXP-U49-02-FABLE/zfs-master`, qubes-zfs `b6b27b0` at `/srv/lanes/EXP-U49-02-FABLE/work/qubes-zfs`, qubes-core-admin-linux `f2120f69` at `/srv/lanes/EXP-U49-02-FABLE/work/qubes-core-admin-linux`, qubes-lvm2 at `/var/tmp/EXP-U49-02-FABLE/ref/qubes-lvm2-full`.

## 1. The finding, as verified

- Found by the ZFS storage audit, confirmed by an independent verification in a private nested Qubes OS 4.3.2 lab (dom0 kernel 6.18.66-2, qubes-core-dom0 4.3.53, `zfs-2.4.4-1.fc41` from qubes-dom0-current), every step typed as the dom0 user with `sudo`:
  - A halted qube on the default LVM pool wrote a pool image to its private volume from inside the qube (`qvm-run -p -u root test-vm 'cat > /dev/xvdb'`). `sudo zpool import` listed pool `evil` on `qubes_dom0-vm--test--vm--private`; `sudo zpool import -a` imported it and mounted `evil/bin` over `/usr/local/bin`; the dom0 user's `qvm-ls` then printed `this qvm-ls comes from test-vm`.
  - The same works from a zvol of a qube on a ZFS storage pool (`/dev/zd16`), and from the `-snap` LV of a running qube. The listing alone makes the dom0 kernel load the qube's pool (`spa_tryimport: importing ...`, `spa_load(..., config untrusted)` in the ZFS debug log).
  - Workaround: `zpool import -d /dev/disk/by-id` found a pool on a real disk and not the qube's pool; qube volumes have no `/dev/disk/by-id` links.
  - Boot is not affected: `zfs-import-cache.service` imports from `/etc/zfs/zpool.cache`; `zfs-import-scan.service` is disabled by the ZFS preset.
- dom0 repositories today: `zfs`/`zfs-dkms` 2.4.4-1 in qubes-dom0-current, 2.4.5-1 in qubes-dom0-current-testing.

## 2. OpenZFS code (2.4.4 and 2.4.5 have a byte-identical `lib/libzutil/os/linux/zutil_import_os.c`)

- `zpool_find_import()` (`lib/libzutil/zutil_import.c:1809-1846`): with no `-d`, no `-s` and no `ZPOOL_IMPORT_PATH` it calls `zpool_find_import_blkid()`; otherwise `zpool_find_import_scan()` over the given directories or the default list (`/dev/disk/by-vdev`, `/dev/mapper`, `/dev/disk/by-partlabel`, `/dev/disk/by-partuuid`, `/dev/disk/by-label`, `/dev/disk/by-uuid`, `/dev/disk/by-id`, `/dev/disk/by-path`, `/dev`).
- `zpool_find_import_blkid()` (`zutil_import_os.c:296-366`): `blkid_get_cache()`, `blkid_probe_all_new()` over `/proc/partitions`, then every device with `TYPE=zfs_member` becomes a candidate with `rn_labelpaths = B_TRUE`.
- Every candidate, from either path and from label paths, is opened in `zpool_open_func()` (`zutil_import_os.c:103`), dispatched from `zutil_import.c:1486` and re-entered at `zutil_import_os.c:202` and `:228` for paths read from the label. Its start (2.4.5):

```c
static boolean_t
should_skip_dev(const char *dev)
{
	return ((strcmp(dev, "watchdog") == 0) ||
	    (strncmp(dev, "watchdog", 8) == 0 && isdigit(dev[8])) ||
	    (strcmp(dev, "hpet") == 0));
}
...
void
zpool_open_func(void *arg)
{
	...
	if (should_skip_dev(zfs_basename(rn->rn_name)))
		return;

	/*
	 * Ignore failed stats.  We only want regular files and block devices.
	 * Ignore files that are too small to hold a zpool.
	 */
	if (stat64(rn->rn_name, &statbuf) != 0 ||
	    (!S_ISREG(statbuf.st_mode) && !S_ISBLK(statbuf.st_mode)) ||
	    (S_ISREG(statbuf.st_mode) && statbuf.st_size < SPA_MINDEVSIZE))
		return;
	fd = open(rn->rn_name, O_RDONLY | O_DIRECT | O_CLOEXEC);
	...
	error = zpool_read_label(fd, &config, &num_labels);
```

- The file already uses libudev under `#ifdef HAVE_LIBUDEV` (`udev_new()`, `udev_device_new_from_subsystem_sysname()`, `udev_device_get_property_value()` in `zpool_label_disk_wait()` and `encode_device_strings()`). The qubes-zfs spec has `BuildRequires: libudev-devel`.
- OpenZFS master (`47e36ce1`, 11 Dec 2026) moved the start of `zpool_open_func()` into `dev_stat_probe_ok()`, `zpool_dev_probe_ok(path)` and `zpool_dev_probe_ok_fd(fd)` (`zutil_import_os.c:84-131`), also called for paths read from a pool's MOS (`zutil_import.c:354`, comment: "The path comes from the pool's MOS and may name anything, so check it is safe to probe first").
- `ZPOOL_IMPORT_PATH` is read in four places: `zpool import` (`cmd/zpool/zpool_main.c:4579`), `zfs_path_order()` (`zutil_import_os.c`), `zfs_resolve_shortname()` and `zfs_strcmp_shortname()` (`lib/libzutil/zutil_device_path.c:58-105`, `:115-163`). `zfs_resolve_shortname()` turns `sdb` into a path by trying each `ZPOOL_IMPORT_PATH` directory (else the default list, which ends with `/dev`); `zpool create/add/attach/replace` use it for short names (`cmd/zpool/zpool_vdev.c:186-203`, `:324-346`, error "cannot open 'sdb': no such device in /dev").
- `/etc/default/zfs` upstream says of importing all visible pools: "those pools may proceed to mount themselves in places you do not want them to. The results can be unpredictable and possibly dangerous."

## 3. Qubes' record of which devices belong to qubes (qubes-core-admin-linux `f2120f69`, installed in dom0 by qubes-core-dom0-linux)

```
00-qubes-ignore-devices.rules:5  KERNEL=="loop*", ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1", GOTO="qubes-devices-check-export"
00-qubes-ignore-devices.rules:6  KERNEL=="xvd*", ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"
00-qubes-ignore-devices.rules:9-16  snapshot-*, origin-*, *@crypt (encrypted volatile volumes), vm-volatile-*, loop*p*: ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1"
11-qubes-ignore-zvol-devices.rules:2  # If we cannot determine if a zvol is a Qubes volume, assume it is a Qubes volume.
11-qubes-ignore-zvol-devices.rules:5  ENV{QUBES_IS_PART_OF_QVM_POOL}=="1", ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"
12-qubes-ignore-lvm-devices.rules:4  ENV{DM_UUID}=="LVM-*", ENV{DM_LV_NAME}=="|vm-*", ENV{DM_UDEV_DISABLE_DISK_RULES_FLAG}="1", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1"
```

The zvol rule came with QubesOS/qubes-core-admin-linux#118 (Rudd-O, reviewed and merged by marmarek, 2023). These flags are why udev, udisks and the `/dev/disk/by-*` links never touch qube volumes, and why `-d /dev/disk/by-id` works as a workaround.

## 4. How Qubes fixed the LVM version of this (QSB-078, March 2022)

- QSB-078: "the LVM fails to ignore devices that are controlled by other qubes. This exposes the LVM metadata parser in dom0 to untrusted data". Fixed by "LVM2 packages, version 2.03.09-2" with a changed default `global_filter` (QSB reference [5]: qubes-lvm2 `lvm2-set-default-global_filter.patch`).
- qubes-lvm2 `2a17e61` (marmarek, 2022-03-09) "Exclude most devices from scanning ... Scan only devices that are not controlled by any VM.": a patch to lvm2's compiled-in default, an allow-list `a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-.*|`, `a|^/dev/nvme.*|`, `a|^/dev/sd.*|`, `a|^/dev/md.*|`, `r|.*|`, applied in the spec with `Patch2:` and `%patch2 -p1`.
- `8fd2d2a` (Demi Marie Obenour, 2022-03-31) "Allow LVM to scan trusted crypt-plain devices. Previously, this was not allowed, which broke legitimate uses. Fixes QubesOS/qubes-issues#7344."
- `436f434` (Rusty Bird, 2023-05-08) "Allow LVM to scan loop device *partitions* ... dom0 must not parse untrusted VM volume data in file(-reflink) pools - see QSB #078. But for testing and development it is sometimes useful to create an lvm_thin storage pool on a trusted ad hoc loop device."
- `1775316` (marmarek, 2026-10-26) "Drop all the patches. First three are not relevant anymore due to lvmdevices feature".

## 5. Maintainers' words that bear on the choice

- marmarek on QubesOS/qubes-core-admin-linux#255 (13 Dec 2026), our dracut fix for an LVM-in-initramfs issue: "This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline."
- ben (12 Dec, chat): "sometimes an issue is better explained with a PR than the issue description generated by the models"; ben (qubes-devel msg06014) values "making a PR for every issue opened".
- qubes-zfs repository guide (`references/repos/qubes-zfs.md` in the qubes-code-quality skill): pure packaging of OpenZFS, no Qubes patches so far; "keep Qubes deltas minimal so syncing with upstream stays trivial"; version bumps by maintainers and community, bug fixes leave `version`/`rel` alone; tested by building with `./qb -c zfs -d host-fc41 package fetch prep build` and checking the installed package on Qubes OS.
- qubes-zfs spec today: `Source0: %{name}-%{version}.tar.gz` (line 105), `%setup -q` (line 403), no `Patch` lines; `.qubesbuilder` verifies the release tarball with `zfs-key.asc`.
