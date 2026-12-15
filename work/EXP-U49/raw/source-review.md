# EXP-U49 Source Review Notes

## Audited Sources and Commits

- `QubesOS/qubes-core-admin` `qubes/storage/zfs.py`:
  - `release4.3` `d092db8bd99f` (v4.3.55), `main` `e4f81ba169bc` (4.4.1).
  - Installed in lab `u49`: `qubes-core-dom0-4.3.53-1.fc41` (v4.3.53 `16d5a733`); differs from `release4.3` head only by `933fbe7e` (don't cache volume as missing when pool is unimported).
  - `main` vs `release4.3` diff in `zfs.py`: 3 hunks only — `resize()` allows shrinking on `main` (`cee4105d`), `asyncio.to_thread(source.export)` on `main`, otherwise identical.
- `QubesOS/qubes-core-admin-linux`:
  - `release4.3` `261db2ec539d` (v4.3.26), `main` `f2120f69f8fa`: `system-config/11-qubes-ignore-zvol-devices.rules`, `system-config/zvol_is_qubes_volume`, `system-config/00-qubes-ignore-devices.rules`, `system-config/12-qubes-ignore-lvm-devices.rules`, `system-config/99z-qubes-mark-ready.rules`, `dracut/modules.d/90qubes-udev/module-setup.sh`.
  - Identical on `release4.3` and `main`; installed files in lab `u49` match byte-for-byte.
- `QubesOS/qubes-zfs` at `b6b27b0` (2.4.5-1) and `QubesOS/qubes-zfs-dkms` at `5df69e7` (2.4.5-1):
  - `qubes-dom0-current` ships `2.4.4-1.fc41`, `qubes-dom0-current-testing` ships `2.4.5-1.fc41`.
  - Diff against upstream OpenZFS 2.4.5 `rpm/generic/zfs.spec.in` and `zfs-dkms.spec.in`: packaging-only adjustments (Fedora 42 `_sbindir` guard, Python sitelib fallback, kernel-devel upper bound `1000:7.3.1000`, ArchZFS `Linux-Maximum: 7.3` sed for 2.4.2–2.4.4). Zero Qubes-specific udev, systemd, ZED, modprobe, or `zpool import` hardening.
- OpenZFS 2.4.4 & 2.4.5 upstream source (`ozfs/zfs-2.4.4`, `ozfs/zfs-2.4.5`):
  - Identical across `udev/`, `etc/systemd/`, `lib/libzutil/`, `module/os/linux/zfs/zvol_os.c`, `contrib/dracut/` (only `cmd/zed/agents/zfs_diagnosis.c` differs).
- `QubesOS/qubes-anaconda-addon`: zero ZFS mentions; Qubes OS installer (Anaconda) does not support ZFS as default/root pool.

## Findings & Leads from Source Review (to verify live)

### 1. `zvol_is_qubes_volume` fails OPEN instead of fail-closed (`11-qubes-ignore-zvol-devices.rules` + `zvol_is_qubes_volume`)
- Commit `9606ad4` (2023-03-15, "If in doubt, do not scan zvols") added `ENV{QUBES_IS_PART_OF_QVM_POOL}="1"` to `11-qubes-ignore-zvol-devices.rules` as a fail-closed default, but did not update `zvol_is_qubes_volume` (written 9 days earlier in `241a5f7`).
- Because `zvol_is_qubes_volume` explicitly prints `0` and exits `0` on:
  - missing `zvol_id` or `zfs` binary
  - `[[ "$1" =~ p[0-9]$ ]]` (partitions 1–9, even if the parent zvol has `org.qubes-os:part-of-qvm-pool=true`)
  - `zvol_id "$1"` returning non-zero (`open(2)` failure, e.g. `-ERESTARTSYS` when `spa_namespace_lock` is held > `zvol_open_timeout_ms` (1000 ms), `EBUSY`, `ENOENT`, `BLKZNAME` failure)
  - empty `$dataset`
  udev receives exit 0 and `%c = "0"`, overriding `QUBES_IS_PART_OF_QVM_POOL="1"` with `"0"`, so `60-persistent-storage.rules` (`blkid`), `64-btrfs.rules`, `64-md-raid-assembly.rules`, `69-dm-lvm.rules` (which has NO `DM_UUID=="LVM-?*"` fallback guard for `zd*`!), `90-zfs.rules`, `99-qubes-block.rules`, and ZED's `zed_udev_monitor` ALL run on the zvol.
- Opposite failure direction (non-Qubes dom0 zvols wrongly ignored):
  - Partition `>= 10` (`zdXp10`..`zdXp15`): does not match `p[0-9]$`, so `zvol_id` prints `<dataset>-part10`; `zfs list ... "<dataset>-part10"` fails -> `set -e` exits non-zero -> udev keeps `1` (ignored).
  - Dataset name containing a space (`tank/my vol`): `zvol_id.c` replaces blanks with `+` -> `zfs list` fails -> `set -e` exits non-zero -> udev keeps `1` (ignored).
- Also note: `11-qubes-ignore-zvol-devices.rules` uses `ACTION=="add|change"` (unlike `12-qubes-ignore-lvm-devices.rules` which uses `ACTION!="remove"`) and does not set `UDISKS_IGNORE="1"` (though `80-udisks2.rules` only probes on `ID_FS_TYPE`/`md*` and `99-qubes-block.rules` checks `DM_UDEV_DISABLE_DISK_RULES_FLAG=="1"`).

### 2. `90qubes-udev` dracut module omits `11-qubes-ignore-zvol-devices.rules` and `zvol_is_qubes_volume`
- `/usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh` installs `00-qubes-ignore-devices.rules`, `12-qubes-ignore-lvm-devices.rules`, and `99z-qubes-mark-ready.rules`, omitting `11-qubes-ignore-zvol-devices.rules` and `/usr/lib/udev/zvol_is_qubes_volume`.
- If `zfs-dracut` (`90zfs`) is installed (e.g., root-on-ZFS or dracut importing a ZFS pool via `zpool.cache` / `zfs-import-scan.service`, both enabled by `90zfs/module-setup.sh:98-101`), any imported pool exposes qube `/dev/zd*` zvols inside the initramfs without `11-qubes-ignore-zvol-devices.rules`, so initramfs udev probes them (`blkid`, LVM, md, btrfs).

### 3. `zpool import` device scan (`zpool_find_import_blkid`) bypasses udev completely
- `lib/libzutil/os/linux/zutil_import_os.c:296-360`: `zpool_find_import_blkid()` calls `blkid_get_cache(&cache, NULL)` + `blkid_probe_all_new(cache)` across every device in `/proc/partitions` — including all `/dev/zd*` qube zvols (which persist even while qubes are halted) — completely ignoring udev flags (`DM_UDEV_DISABLE_DISK_RULES_FLAG`, `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG`).
- It writes probed `/dev/zd*` entries into `/run/blkid/blkid.tab` (default cache file) and opens every `TYPE=zfs_member` device (`zpool_open_func()`), reading untrusted ZFS vdev labels (`zpool_read_label()` / `nvlist_unpack()`) and speculatively opening `label_paths()` (`path` and `/dev/disk/by-id/<devid>`) from the untrusted label as dom0 root.
- When a qube plants a ZFS pool inside its private or volatile zvol:
  - `zpool import` lists it as an importable dom0 pool.
  - `zpool import -a` / `zfs-import-scan.service` (`zpool import -aN -o cachefile=none`) imports the untrusted guest ZFS pool into the dom0 kernel, and `zfs-mount.service` (`zfs mount -a`) mounts its datasets in dom0!
  - Same-name/GUID collision when a second host pool is exported or scanned (`get_configs()` picks highest `txg` per top-level vdev, `zutil_import.c:530-545`; only skipped when an active pool has identical name AND guid, `:823-829`).
- Stock `50-zfs.preset` enables `zfs-import-cache.service` (uses `/etc/zfs/zpool.cache`, no device scan) and disables `zfs-import-scan.service`, EXCEPT:
  - `zfs-dracut` (`90zfs/module-setup.sh`) adds BOTH `zfs-import-cache.service` AND `zfs-import-scan.service` to `zfs-import.target` (`zfs-import-scan` runs whenever `/etc/zfs/zpool.cache` is absent or empty).
  - Any admin running `zpool import` (or `zpool import -a` / `zpool import <name>`) without `-d` triggers `zpool_find_import_blkid()`.

### 4. `qubes/storage/zfs.py` review
- Command construction: all `zfs` / `zpool` / `dd` calls use `subprocess.run` or `asyncio.create_subprocess_exec` with argv lists (no shell). `Vid.make` formats `{container}/{vm_name}/{volume_name}`; `vm_name` is validated by `qubesd`; `revision` in `admin.vm.volume.Revert` is restricted to `[A-Za-z0-9:-_.]` and checked against `volume.revisions` in `qubes/api/admin.py:558-571`. Every `ZFSAccessor` operation asserts `dataset_in_root(..., self.root)` (note: Python `assert`, safe only because `qubesd` does not run with `-O`).
- Properties & container initialization (`__init_container`, `zfs.py:613-653`):
  - New container gets `mountpoint=none`, `volmode=dev`, `org.qubes-os:part-of-qvm-pool=true`.
  - Existing container without `org.qubes-os:part-of-qvm-pool=true` gets `org.qubes-os:part-of-qvm-pool=true` and `volmode=dev`, but NOT `mountpoint=none`.
  - Existing container that already inherits `org.qubes-os:part-of-qvm-pool=true` is NOT checked for `volmode=dev`.
  - `snapdev=hidden` is never set; if the parent zpool has `snapdev=visible`, snapshot zvols `/dev/zd*` appear for every `@qubes-clean-*` and `@qubes:*` snapshot (check live whether `zfs list` returns `true` for snapshots).
- `ZFSPool.destroy()` on a root zpool container (`zfs.py:685-731`):
  - With `DESTROY_ROOT_POOLS = False` (default), child datasets/zvols are kept, AND `destroy()` immediately executes `zfs inherit volmode <root>` and `zfs inherit org.qubes-os:part-of-qvm-pool <root>`, stripping both `volmode=dev` (exposing partitions!) and the udev ignore flag from any remaining qube zvols in that pool!
- `ZFSPool.init_volume()` (`zfs.py:608`): passes `cfg.get("snap_on_start_forensics", False)` instead of defaulting to `self.snap_on_start_forensics`, ignoring the pool-level setting.
- Native ZFS encryption: `zfs.py` has zero handling of ZFS native encryption (`encryption`, `keylocation`, `keyformat`, `load-key` absent). Any native encryption key lives wherever the admin configures it on the container/zpool (one encryption root shared across all qubes). `ephemeral_volatile` uses base `Volume.start_encrypted()` (`cryptsetup --type=plain --key-file=/dev/urandom` -> `/dev/mapper/vm-volatile-<escaped>-crypt@<dev>`, covered by `00-qubes-ignore-devices.rules` `ATTR{dm/name}=="vm-volatile-*"`).

### 5. `lvm2` interaction on ZFS zvols
- Unlike `lvm_thin` LVs (protected by `scan_lvs=0` and `69-dm-lvm.rules` `DM_UUID=="LVM-?*"`), `/dev/zd*` zvols are NOT LVs and NOT excluded by `scan_lvs=0` or `lvm.conf` default `global_filter`.
- On an LVM-root dom0 with `/etc/lvm/devices/system.devices`, `use_devicesfile=1` hides `/dev/zd*` from `pvs`/`vgs`/`lvs`.
- On a system without `/etc/lvm/devices/system.devices` (Btrfs root + second ZFS pool, ZFS root, or upgraded R4.2 host), `pvs`/`vgs`/`lvs` scan `/dev/zd*` directly (same class as EXP-U2-02 / EXP-U25 finding 03).
