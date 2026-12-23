# Bug-Class Audit Checklist: Q44-G-0126 (`qubes-core-admin/qubes/storage/zfs.py:1790-2678`)

Second whole-chunk sweep by bug class across all 889 lines and 35 functions of `qubes-core-admin/qubes/storage/zfs.py:1790-2678` (tree `r44`).

## a. C memory & integer safety
- Checked: Pure Python module; no C buffers, pointers, format-string memory corruption, or manual allocation.
- Checked integer parsing and bounds across the chunk:
  - `ZFSAccessor.get_pool_size` (`zfs.py:1791-1806`): parses `zpool list -Hp -o size` via `int(...strip())`.
  - `ZFSVolume._purge_old_revisions` (`zfs.py:1909`): clamps `self.revisions_to_keep` with `max(0, self.revisions_to_keep)`; Python list slice `revs[num:]` handles arbitrarily large integers without allocating memory. Upstream `admin.py:734` enforces `validate_number(allow_negative=True)` (<= 19 digits) and `qubes/storage/__init__.py:818` enforces `value >= -1`.
  - `ZFSVolume.import_data` (`zfs.py:2637-2659`): receives `size: int` validated by `internal.py:229` via `validate_number` (non-negative decimal integer <= 19 digits) and passes `str(size)` to `zfs create -p -s -V <size>`. ZFS rejects zero or non-volblocksize-aligned sizes cleanly via `StoragePoolException`.
- Result: Clean.

## b. Shared memory & double-fetch
- Checked: No Xen grant tables, vchan rings, or X11 SHM pages.
- Checked `ZFSPropertyCache` and async/sync lock boundaries (`zfs.py:805-891`, `1019-1789`) as called from `ZFSVolume`:
  - `ZFSVolume.revisions` (`2242-2276`), `size` (`2278-2292`), `usage` (`2294-2313`), and `abort_if_import_in_progress` (`2627-2635`) invoke synchronous `ZFSAccessor` methods (`volume_exists`, `get_volume_snapshots`, `get_volume_size`, `get_volume_usage`) without acquiring `ZFSPropertyCache.__lock`. While another coroutine awaits `zfs_async` or `asyncio.sleep` inside `async with self._cache.locked():`, a synchronous property read can inspect or populate `_cache` concurrently. No cross-boundary security impact was found (all state-mutating `ZFSVolume` methods except `export`/`export_end` are serialized by `@Volume.locked`, and `abort_if_import_in_progress` fails closed when `.importing` exists).
  - `ZFSVolume.export` (`2515-2556`) and `ZFSVolume.export_end` (`2558-2572`) lack `@qubes.storage.Volume.locked`; when `snapshots_disabled` is True, concurrent `export()` and `start()` could race around the temporary clean snapshot, though both operations are dom0-initiated (not triggerable by an untrusted guest).
- Result: Clean for cross-boundary security.

## c. Path, filename & filesystem safety
- Checked all path and dataset-name constructions in the chunk:
  - `ZFSVolume.volume` (`2207-2210`): returns `Volume(self.vid)` where `vid` is `"{container}/{vm_name}/{volume_name}"` (`zfs.py:381,587`). `vm_name` is constrained by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-85`) to `^[a-zA-Z][a-zA-Z0-9_.-]{0,30}$` (no `/`, `@`, whitespace, or leading `.`/`-`, preventing collision with `.exported`, `.importing`, `.tmp` or option flags).
  - `ZFSVolume.exported_volume_name` (`2212-2220`), `importing_volume_name` (`2222-2230`), `tmp_volume_name` (`2232-2240`): flatten `self.vid.replace("/", "_")` beneath `self.pool.container/{.exported,.importing,.tmp}`. Checked for cross-VM collisions: Qubes volume names (`root`, `private`, `volatile`, `kernel`, `private-changes`) contain no `_`, so the final `_`-delimited component unambiguously identifies the volume and distinct `(vm_name, volume_name)` pairs within a container cannot collide. `Volume.make` (`zfs.py:387`) asserts `"@" not in name`, and every mutating `ZFSAccessor` call asserts `dataset_in_root(..., self.root)`.
  - `ZFSVolume.export_end` (`2558-2572`): strips `path` with `os.path.basename(path)` before joining under `container/.exported/<vid>`. Note non-security edge case: a trailing slash or empty `path` yields `suffix == ""`, making `exported_volume_name("")` target the parent `container/.exported/<vid>` dataset; `export_end` is only called internally by dom0 `backup.py` and cross-pool `import_volume` with paths returned by `export()`.
  - `ZFSVolume.block_device` (`2574-2588`), `_copy_into_volume_2phase` (`2201`), `export` (`2556`), `import_data` (`2659`): return `os.path.join("/dev/zvol", <dataset>)`. Dataset names cannot begin with `/`, and `/dev/zvol` is dom0 root-owned. All created/cloned datasets inherit `volmode=dev`, `mountpoint=none`, and `org.qubes-os:part-of-qvm-pool=true` from `self.pool.container` (`zfs.py:640-650`).
- Result: Clean.

## d. Protocol framing & escaping
- Checked `Volume.make` / `VolumeSnapshot.make` (`zfs.py:387,407-408`) rejecting `@` in dataset and snapshot names.
- Checked `ZFSVolume.revisions` (`2242-2276`) and `ZFSVolume._create_revision` (`1934-1947`): revision names are generated solely with hardcoded `cause` literals (`after-create`, `before-start`, `after-import-volume`, `after-import-data`) and `%.6f` float timestamps; `is_revision_dataset` filters snapshots prefixed with `qubes:`.
- Checked `ZFSVolume.import_data` (`2637-2659`) return path consumed by `qubes/api/internal.py:237-249` and `qubes-rpc/admin.vm.volume.Import:55-71`: `internal.py:238` enforces `" " not in path` before framing `"{} {}".format(size, path)`, and `qubes-rpc/admin.vm.volume.Import` reads NUL-delimited fields and quotes `of="$path"`.
- Result: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked every external command reachable from the chunk:
  - `ZFSAccessor.get_pool_size` (`1791-1806`) calls `zfs("zpool", "list", "-Hp", "-o", "size", self.root.split("/")[0])` -> `subprocess.run(thecmd, ...)` without shell (`zfs.py:280`). No `--` before pool name, but `self.root` is dom0-configured (`admin.pool.Add` is global write denied to qubes by default).
  - All `ZFSAccessor.*_async` calls invoked by `ZFSVolume` execute `zfs` via `asyncio.create_subprocess_exec(*thecmd)` without shell (`zfs.py:310`).
  - `ZFSVolume._wipe_and_clone_from` (`2067`) calls `duplicate_disk(in_, out, self.log)` -> `asyncio.create_subprocess_exec(_ionice, "-c3", "--", _dd, "if=" + inpath, "of=" + outpath, ...)` (`zfs.py:182-206`), without shell and with `--` before `dd` and `if=`/`of=` prefixes.
  - `qubes-rpc/admin.vm.volume.Import:70` quotes `of="$path"` and `count="$size"` after `internal.py` validates integer `size` and space-free `path`.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked default Admin API reachability (`85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `qubes/api/admin.py`, `qubes/api/internal.py`, `qubes/ext/backup_restore.py`, `qubes/ext/admin.py`):
  - Under Qubes OS defaults, regular AppVMs/DispVMs cannot call `admin.vm.volume.*` or `admin.pool.*`.
  - During paranoid backup restore (`85-admin-backup-restore.policy`), `@tag:backup-restore-mgmt` (untrusted if parsing a hostile backup) can call `admin.vm.Create*`/`CreateInPool*` (dom0), and `admin.vm.volume.{Import,ImportWithSize,Info,List,Set.revisions_to_keep}` on `@tag:backup-restore-in-progress` VMs. `BackupRestoreExtension` (`qubes/ext/backup_restore.py:34-40`) blocks starting VMs tagged `backup-restore-in-progress`.
- **FOUND LEAD (`LEAD Q44-G-0126-01`) in `ZFSVolume.start` (`zfs.py:2419-2446`)**:
  - In `elif snap_on_start:`, `ZFSVolume.start()` skips `_wipe_and_clone_from(self.source)` / `_wipe_and_create_empty()` whenever `volume_exists_async(self.volume)` AND `is_volume_dirty_async(self.volume)` are both True.
  - Because `ZFSVolume.start()` itself persists `org.qubes:dirty=on` onto the ZFS dataset (`zfs.py:2442-2446`), any unclean stop (dom0 crash, power loss, hard reset, or `ZFSVolume.stop()` failing with `DatasetBusy`/`StoragePoolException` which `QubesVM.on_domain_stopped` catches and logs at `qubes/vm/qubesvm.py:2012-2015`) leaves the `snap_on_start` dataset existing and dirty.
  - On the next `start()`, `ZFSVolume.start()` silently reuses the dirty guest-modified dataset instead of resetting from `self.source`, allowing guest writes to persist across restarts in AppVM `root` and named DispVM `root`+`private`, and silently ignoring template updates or template switches.
  - All other Qubes storage drivers (`lvm.py:808`, `reflink.py:256,267`, `file.py:474-478`) — and even `ZFSVolume.is_dirty()` (`zfs.py:2688`) — treat `snap_on_start` as never dirty and unconditionally reset it on `start()`.
- Non-security state/reliability defects noted during sweep (no cross-boundary exploit path found):
  - `ZFSVolume.import_data` (`2637-2659`) does not reject `save_on_stop=False` (unlike `file.py:430` and `reflink.py:374`). For a restoring AppVM (`backup-restore-mgmt`), importing into `root` or `volatile` leaves `org.qubes:dirty` unset, so `ZFSVolume.start()` wipes the imported data on start.
  - `ZFSVolume.import_data_end` (`2661-2678`) calls `await self._remove_volume_if_exists()` before confirming `self.importing_volume_name` exists (unlike `lvm.py:667`). Only reachable via dom0-only `/var/run/qubesd.internal.sock` after `ImportBegin` succeeds or via `admin.vm.volume.Clear`.
  - `ZFSVolume.stop` (`2500-2509`) with `snap_on_start_forensics=True` calls `set_volume_dirty_async(self.volume, False)` without checking `volume_exists_async` first.
  - `ZFSVolume._purge_old_revisions` (`1902-1908`) sorts revisions by 1-second ISO timestamp strings (`isodate`), so multiple revisions within the same second tie and `reversed()` can prune the newer revision.
  - `ZFSVolume._wipe_and_clone_from` (`2023-2046`) and `ZFSVolume.export` (`2528-2555`) do not wrap the post-clone `await _mark_clean()` cleanup in `try...finally` when `snapshots_disabled` is True, leaking the temporary clean snapshot if cloning fails.

## g. Network & firewall
- Checked: N/A — storage driver only; contains no network, routing, DNS, or nftables/iptables firewall logic.

## h. Error paths & resource exhaustion
- Checked `_make_tmp_commit_rollback.finish` (`2113-2125`): if `rename_volume_async` fails after `_remove_volume_if_exists()` succeeds, outer `except Exception:` calls `rollback()` deleting `tmp_volume_name` too (reliability edge case on unexpected ZFS rename error; not guest-triggerable).
- Checked `ZFSVolume.stop` (`2489-2495`): for `save_on_stop`, `set_volume_dirty_async(..., False)` precedes `_mark_clean()`; if snapshot creation fails (e.g. pool full), dirty is cleared without updating the clean snapshot.
- Checked `ZFSVolume.stop` (`2511`) -> `_remove_volume_and_derived()` -> `remove_volume_retried_async` (`1288-1299`): 20 retries * 0.25s = 5s timeout on `DatasetBusy`. If exceeded on shutdown, `StoragePoolException` is caught at `qubes/vm/qubesvm.py:2014`, leaving a `snap_on_start` volume dirty and triggering `LEAD Q44-G-0126-01` on the next start.
- Checked `ZFSVolume.import_data` (`2637-2659`) thin provisioning (`zfs create -p -s -V <size>`): sparse creation does not allocate physical blocks until `dd` writes bytes; byte count is capped by caller stream size in `qubes-rpc/admin.vm.volume.Import`.
- Result: Error path in `stop()`/`on_domain_stopped()` amplifies `LEAD Q44-G-0126-01`; no other cross-boundary DoS found.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`docs/submissions.md`, `advisories/`, `docs/audits/`, `proofs/`):
  - `ADV:76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools` / `QubesOS/qubes-issues#11424` / `QubesOS/qubes-zfs#5`: `zpool import -a` importing guest-created ZFS pools from qube volumes (different bug).
  - `AUDIT:exp-u49-2026-12-14`: covered `zpool import`, zvol udev helper fail-open, LVM devices file with zvols, adopted container properties (`snap_on_start_forensics` fallback in `ZFSPool.init_volume:608`, `destroy()`), and systemd ordering cycle. Did NOT cover `ZFSVolume.start()` skipping dirty `snap_on_start` reset.
  - `QubesOS__qubes-core-admin__zfs-remove-empty-parent` (upstream `#9855`): `ZFSVolume.remove()` leaving empty parent datasets (different bug).
  - `QSB-050`: TemplateVM reinstall not resetting private volume (different bug).
  - `QSB-078` / `QubesOS/qubes-issues#11413`: LVM devices filter / PV scanning (different bug).
- Result: `LEAD Q44-G-0126-01` is new and unreported in `history.tsv` and `ref/tracker/`.
