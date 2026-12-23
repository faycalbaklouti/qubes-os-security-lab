# Bug-Class Sweep Checklist — Q43-D-0074

Chunk: `Q43-D-0074` (`r43`, class `R43D`), `qubes-core-admin/qubes/storage/zfs.py:2685-2898` (214 lines, 7 methods of `ZFSVolume`).
Comparison tree checked: `r44` (`qubes-core-admin/qubes/storage/zfs.py:2679-2871`); only `ZFSVolume.resize` differs (`r43` rejects `size < mysize` at `:2727-2730`, while `r44` allows shrinking).

## a. C memory & integer safety
- **Checked:** Not C code (pure Python 3). Reviewed Python integer handling in `ZFSVolume.resize` (`:2702-2744`), `ZFSVolume.is_outdated` (`:2781-2788`), `ZFSVolume.latest_clean_snapshot` (`:2815-2816`), and `ZFSVolume.latest_revision` (`:2832-2842`), plus upstream parsing in `AbstractQubesAPI.validate_size` (`qubes/api/__init__.py:249-262`).
- **Found:** `validate_size` bounds `size` to non-negative ASCII integers under 20 digits (max 19 digits, `< 10**19`); `resize` explicitly rejects `size < mysize` (`:2727-2730`). Timestamps from ZFS `creation` are parsed as `int` (`:1577`, `:1755`) and converted via `qubes.storage.isodate()` (`qubes/storage/__init__.py:1148-1154`). Clean.

## b. Shared memory & double-fetch
- **Checked:** Concurrency, locking, and cache interactions across all 7 methods and `ZFSPropertyCache` (`zfs.py:805-892`).
- **Found:** No shared memory or Xen grant rings are touched. `resize` (`:2701`) and `revert` (`:2844`) are serialized with `@qubes.storage.Volume.locked`, and mutating `ZFSAccessor` calls acquire `self._cache.locked()`. Sync read helpers (`is_dirty`, `is_outdated`, `latest_clean_snapshot`, `latest_revision`) rely on single-threaded `asyncio` execution in `qubesd`. In `revert` (`:2851-2877`), `self.is_dirty()` and `self.revisions` are checked inside `@Volume.locked`, so no concurrent `start()`/`import_data()` on the same volume can race with `rollback_to_snapshot_async`. Clean.

## c. Path, filename & filesystem safety
- **Checked:** Dataset/snapshot naming and containment checks in `Vid.make` (`:380-381`), `Volume.make` (`:386-388`), `VolumeSnapshot.make` (`:406-409`), `dataset_in_root` (`:118-129`), and all `ZFSAccessor` calls invoked from `:2686-2898` (`is_volume_dirty`, `volume_exists*`, `resize_volume_async`, `get_volume_creation`, `get_volume_snapshots`, `rollback_to_snapshot_async`, `remove_volume_async`).
- **Found:** No filesystem paths or symlinks are opened in this chunk (all operations act on ZFS dataset names). VM names are validated by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-96`, `[a-zA-Z][a-zA-Z0-9_.-]*`, <=31 chars). `VolumeSnapshot.make` asserts `"@"` is absent from both dataset and snapshot (`:407-408`). Every mutating `ZFSAccessor` call enforces `dataset_in_root(volume, self.root)`. Clean.

## d. Protocol framing & escaping
- **Checked:** Output parsing and string formatting in `is_outdated` (`:2776-2788`), `latest_clean_snapshot` (`:2799-2816`), `latest_revision` (`:2832-2842`), `revert` (`:2850-2877`), `QubesAdminAPI.vm_volume_info` (`qubes/api/admin.py:387-425`), and `QubesAdminAPI.vm_volume_revert` (`qubes/api/admin.py:443-456`).
- **Found:** `is_outdated` returns a `bool`; `vm_volume_info` formats `is_outdated={}\n`. `latest_clean_snapshot` and `latest_revision` parse ZFS `zfs list -Hp` tab-delimited fields (`:1555-1584`) and ISO-8601 UTC dates (`isodate`). Minor non-security note: `isodate()` on integer `creation` (no fractional seconds) vs `timestamp_from_revision()` float (microseconds in `is_outdated` fallback at `:2779`) and 1-second `creation` granularity could misclassify a same-second clone/snapshot, and `is_outdated` compares ISO strings lexicographically (safe for 4-digit UTC years). No framing/escaping injection. Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Subprocess construction in `zfs()` (`:264-296`), `zfs_async()` (`:299-324`), `_generate_zfs_command()` (`:327-337`), and argument construction in `resize_volume_async` (`:1440`, `_set_prop_async` `:1006`), `rollback_to_snapshot_async` (`:1686-1691`), `remove_volume_async` (`:1168-1172`), `get_volume_snapshots` (`:1557-1566`), `is_volume_dirty` (`:1512`), `get_volume_creation` (`:1755`).
- **Found:** All external commands execute `zfs` directly via `subprocess.run` or `asyncio.create_subprocess_exec` with argument lists (`shell=False`), `stdin=subprocess.DEVNULL`, `close_fds=True`, and `LC_ALL=C.UTF-8`. `size` in `resize` is a validated `int` converted with `str(size)` (`volsize=<digits>`). In `revert`, `snapobj` is `{self.volume}@{snap}`, so it cannot begin with `-` (options cannot be injected); `admin.vm.volume.Revert` further restricts `revision` to existing keys of `volume.revisions` (which must start with `qubes:` and originate from ZFS snapshot listings). Clean.

## f. Policy, authorization & state machine
- **Checked:** Default qrexec policies (`qubes-rpc-policy/90-admin-default.policy.header`, `85-admin-backup-restore.policy`, `90-default.policy`, `admin-local-rwx`, `admin-local-ro`), `QubesAdminAPI` handlers (`qubes/api/admin.py:387-520`), `QubesMiscAPI.qubes_notify_updates` (`qubes/api/misc.py:106-144`), and `DispVM.is_preload_outdated` (`qubes/vm/dispvm.py:449-481`).
- **Found:**
  - `admin.vm.volume.Resize` and `admin.vm.volume.Revert` include `admin-local-rwx` (empty/deny by default for all untrusted qubes).
  - `admin.vm.volume.Info` (`is_outdated`) is allowed to `@tag:backup-restore-mgmt` targeting `@tag:backup-restore-in-progress` during paranoid backup restore (`85-admin-backup-restore.policy:21`), where `is_outdated` takes no caller payload and returns a boolean.
  - `qubes.NotifyUpdates` is allowed from `@anyvm` to `dom0` (`90-default.policy:26`) and calls `self.src.storage.outdated_volumes` -> `ZFSVolume.is_outdated()` (`:2746-2788`) on the caller's own volumes only; no guest-controlled data enters ZFS queries.
  - Non-security parity / defense-in-depth observations (not cross-boundary security defects):
    1. `ZFSVolume.resize` (`:2702-2744`) does not check `if not self.rw:` (unlike `ThinVolume.resize`, `ReflinkVolume.resize`, `FileVolume.resize`); only privileged dom0/`admin-local-rwx` callers can invoke `admin.vm.volume.Resize`.
    2. `ZFSVolume.revert` (`:2863-2867`) does not check `revision in snaps` itself, relying on `QubesAdminAPI.vm_volume_revert` (`admin.py:451`) to enforce membership. Direct internal Python callers passing a non-revision snapshot name (e.g., `qubes-clean-*`) would bypass the revision filter (already documented as defense-in-depth in tracker `ADV:42` / `s5b` patch).
    3. `ZFSVolume.verify` (`:2883-2888`) returns `True` immediately for `snap_on_start` volumes without verifying `self.source` exists (caught later in `start()`).
  - Clean against the Qubes OS cross-boundary threat model.

## g. Network & firewall
- **Checked:** Entire chunk (`:2685-2898`).
- **Found:** Not applicable; storage driver performs no network or firewall operations. Clean.

## h. Error paths & resource exhaustion
- **Checked:** Exception handling, cache consistency, and potential DoS paths in all 7 functions, especially the guest-reachable path `qubes.NotifyUpdates` -> `Storage.outdated_volumes` -> `ZFSVolume.is_outdated()`.
- **Found:**
  - `is_outdated()` (`:2767-2788`) uses `ZFSPropertyCache` (`volume_exists`, `get_volume_snapshots`, `get_volume_creation`). Repeated `qubes.NotifyUpdates` calls from an AppVM hit the in-memory `ZFSPropertyCache` with zero `zfs` subprocess spawns after the initial population (cache is only invalidated by dom0 storage mutations). Thus a guest cannot use `qubes.NotifyUpdates` to fork-bomb or persistently wedge `qubesd` via `is_outdated()`.
  - If `self.source` has `snapshots_disabled` (`revisions_to_keep == -1`, non-default opt-in) and has no snapshots at all, `is_outdated()` raises `StoragePoolException("No revisions in ...")` from `latest_revision` (`:2834`), which would propagate out of `qubes_notify_updates` as an RPC error to the calling VM without affecting other qubes or crashing `qubesd` (`QubesDaemonProtocol` catches `QubesException`).
  - In `resize` (`:2736-2744`), `self._size` is updated only after `resize_volume_async` succeeds, and `resize_volume_async` invalidates cached `volsize` before `zfs set` (`:1439-1441`).
  - In `revert` (`:2868-2877`), `rollback_to_snapshot_async` invalidates the volume cache before `zfs rollback -r` (`:1685`), and `remove_volume_async` invalidates `"snapshots"` (`:1174`). If `remove_volume_async` or `_mark_clean()` raises after rollback, the volume stays cleanly rolled back and non-dirty, though the old clean snapshot was already destroyed by `zfs rollback -r` (privileged/admin failure path only).
  - Clean against cross-boundary persistent DoS.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`ADV:42`, `ADV:76`, `AUDIT:exp-u49-2026-12-14`, `QubesOS/qubes-issues#11424`, `QubesOS/qubes-zfs#5`, `IF7-fix` / `#9855`, `patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-{r43,main}.patch`).
- **Found:**
  - `ADV:76` / `EXP-U49` (`zpool import -a`, `zvol_is_qubes_volume`, container isolation properties in `ZFSPool.__init_container`/`destroy`) do not involve lines `2685-2898`; `EXP-U49/covered-clean.md` likewise audited command construction and `revert()` validation in `zfs.py` as clean.
  - `ADV:42` (`qubes-core-admin-s5b-{r43,main}.patch`) already tracked the defense-in-depth `elif revision not in snaps:` check in `ZFSVolume.revert()` (and `ThinVolume.revert()`).
  - No historical QSB affects `ZFSVolume` lines `2685-2898`, and no unfixed cross-boundary regression exists in this chunk.
