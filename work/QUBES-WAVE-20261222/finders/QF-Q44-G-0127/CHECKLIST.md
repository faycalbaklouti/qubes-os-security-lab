# Bug-Class Sweep Checklist — Chunk Q44-G-0127

Target: `qubes-core-admin/qubes/storage/zfs.py:2679-2871` (tree `r44`, 193 lines, 7 functions: `ZFSVolume.is_dirty`, `ZFSVolume.resize`, `ZFSVolume.is_outdated`, `ZFSVolume.latest_clean_snapshot`, `ZFSVolume.latest_revision`, `ZFSVolume.revert`, `ZFSVolume.verify`).

## a. C memory & integer safety
- **Checked:** Pure Python module; no C buffers, pointer arithmetic, or format-string memory corruption. Checked integer and numeric boundaries in `ZFSVolume.resize` (`zfs.py:2695-2717`) -> `ZFSAccessor.resize_volume_async` (`zfs.py:1424-1439`) and its API entry point `QubesAdminAPI.vm_volume_resize` (`qubes/api/admin.py:660-679`, calling `validate_number` at `qubes/api/__init__.py:357-380`, which enforces ASCII digits only, `allow_negative=False`, `< 20` digits, no leading zeros), plus integer timestamp conversions in `get_volume_snapshots` (`zfs.py:1572`) and `get_volume_creation` (`zfs.py:1753`).
- **Found:** No security defect. Functional note (dom0-only): `r44` removed the `if size < mysize:` check that existed in `r43` (`r43/zfs.py:2723-2726`), and when `volume_exists_async` is `False` (e.g., halted volatile or `snap_on_start` volume), `resize` saves `self._size = size` without checking `size > 0` or ZFS `volblocksize` alignment, deferring errors to `start()`.

## b. Shared memory & double-fetch
- **Checked:** No Xen grant rings, vchan rings, X11 SHM, QubesDB, or XenStore reads occur in `zfs.py:2679-2871`. Checked TOCTOU between caller validation and lock acquisition (`QubesAdminAPI.vm_volume_revert` at `qubes/api/admin.py:570-574` reads `volume.revisions` outside `volume._lock` before invoking `@Volume.locked` `ZFSVolume.revert` at `zfs.py:2817-2851`), and checked `ZFSPropertyCache` synchronous reads (`is_volume_dirty` `zfs.py:1494`, `volume_exists` `zfs.py:1080`, `get_volume_snapshots` `zfs.py:1535`, `get_volume_creation` `zfs.py:1737`) vs async locked writes (`zfs.py:826-891`).
- **Found:** No cross-boundary TOCTOU or double-fetch vulnerability. `admin.vm.volume.Revert` is denied to untrusted qubes by default (`include/admin-local-rwx`), and even two concurrent authorized `Revert` calls on the same revision either fail with `DatasetDoesNotExist` or perform an idempotent rollback to an already-active `defer_destroy=on` snapshot. Single-threaded `asyncio` in `qubesd` serializes same-volume mutators via `@Volume.locked`.

## c. Path, filename & filesystem safety
- **Checked:** No direct filesystem open/unlink/symlink calls in chunk (`zfs.py:2679-2871`). Traced dataset name construction (`Vid.make` at `zfs.py:380` and `ZFSPool.init_volume` at `zfs.py:590`), VM name validation (`qubes/vm/__init__.py:44-80`, `^[a-zA-Z][a-zA-Z0-9_.-]{0,30}$`), volume key enforcement (`self.enforce_arg(wants=self.dest.volumes.keys())` in `qubes/api/admin.py:478,547,668` and `qubes/api/internal.py:211`), and `dataset_in_root(volume, self.root)` assertions in `ZFSAccessor` (`zfs.py:118,1027,1089,1166,1434,1502,1679,1746`).
- **Found:** No path traversal or out-of-root dataset access. Minor consistency note: synchronous `ZFSAccessor.get_volume_snapshots` (`zfs.py:1535`) omits `assert dataset_in_root(volume, self.root)` (present in `_get_volume_snapshots_async_nl` at `zfs.py:1612`), though `self.volume` is always constructed under `self.pool.container`.

## d. Protocol framing & escaping
- **Checked:** No wire-protocol serialization or regex/glob/XML/desktop escaping in chunk. Checked `VolumeSnapshot.make` (`zfs.py:406-409`, asserting `"@" not in dataset` and `"@" not in snapshot`), `timestamp_from_revision` (`zfs.py:160-170`), and `qubes.storage.isodate` (`qubes/storage/__init__.py:1156-1162`) string comparisons in `ZFSVolume.is_outdated` (`zfs.py:2750-2761`) and `ZFSVolume.latest_revision` (`zfs.py:2809-2815`).
- **Found:** No protocol injection or framing defect. Functional note: in `latest_revision`, UTC ISO string ordering (`YYYY-MM-DDTHH:MM:SS` vs `YYYY-MM-DDTHH:MM:SS.ffffff`) is monotonic, but in `is_outdated` (`zfs.py:2750-2761`), if `latest_clean_snapshot` raises `DatasetDoesNotExist` and it falls back to `latest_revision`, comparing a microsecond `isodate(float)` against an integer-second `isodate(int)` from ZFS `creation` produces a same-second false-positive `True`.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every ZFS subprocess invocation reachable from the chunk (`is_volume_dirty`, `volume_exists`, `volume_exists_async`, `resize_volume_async`, `get_volume_creation`, `get_volume_snapshots`, `rollback_to_snapshot_async`, `remove_volume_async`, `_mark_clean`) goes through `zfs()` (`zfs.py:264-300`) or `zfs_async()` (`zfs.py:303-324`), using `subprocess.run` / `asyncio.create_subprocess_exec` with argument lists (`shell=False`, no `eval`, no `system`/`popen`, clean `LC_ALL=C.UTF-8` env override). Checked option injection (`-`-prefixed arguments) across `zfs set volsize=<size> <vol>`, `zfs rollback -r <vol>@<snap>`, `zfs destroy -d -r <vol>@<snap>`, and `zfs list ... <vol>`.
- **Found:** No command or option injection. `self.volume` always begins with the dom0-configured pool container prefix (`<container>/<vm>/<vol>`), `size` is a non-negative `int`, and `snap` in `revert` is placed after `<vol>@` (and constrained by `api/admin.py:557-572` to `[a-zA-Z0-9:-_.]` and membership in `volume.revisions`).

## f. Policy, authorization & state machine
- **Checked:** Audited all qrexec policy files across `r44` (`qubes-core-admin/qubes-rpc-policy/*`) and all callers in `qubes/api/admin.py`, `qubes/api/internal.py`, `qubes/api/misc.py`, `qubes/storage/__init__.py`, `qubes/vm/dispvm.py`, `qubes/vm/mix/dvmtemplate.py`, `qubes/vm/qubesvm.py`, and `qubes/vm/templatevm.py`:
  - `admin.vm.volume.Resize` (`admin.py:660`) and `admin.vm.volume.Revert` (`admin.py:539`) route to `include/admin-local-rwx` (empty/deny by default; absent from `85-admin-backup-restore.policy`).
  - `admin.vm.volume.Info` (`admin.py:469`, calling `is_outdated` at `admin.py:512`) is allowed for `@tag:backup-restore-mgmt -> @tag:backup-restore-in-progress` (`85-admin-backup-restore.policy:24`), read-only.
  - `admin.vm.volume.Import` / `ImportWithSize` (`internal.py:201`, calling `import_data` -> `is_dirty` at `zfs.py:2645`) are allowed for `@tag:backup-restore-mgmt -> @tag:backup-restore-in-progress` (`85-admin-backup-restore.policy:22-23`), with `self.dest.is_halted()` enforced at `internal.py:227`.
  - `qubes.NotifyUpdates` (`api/misc.py:130`, calling `storage.outdated_volumes` -> `is_outdated` at `api/misc.py:172`) is allowed for `$anyvm -> dom0` by default (`qubes.NotifyUpdates.policy`).
  - `$dispvm` qrexec services indirectly trigger `dvmtemplate.request_preload()` -> `is_preload_outdated()` -> `is_outdated()` (`vm/dispvm.py:622`) and `QubesVM.start()` -> `storage.verify()` -> `verify()` (`vm/qubesvm.py:1607`).
- **Found:** No policy bypass, privilege escalation, or guest-triggerable state-machine break. Documented five dom0-only / defense-in-depth functional discrepancies vs sibling drivers (`lvm.py`, `file.py`, `reflink.py`):
  1. `ZFSVolume.resize` (`zfs.py:2696-2717`) does not check `if not self.rw:` (unlike `lvm.py:750`, `file.py:341`, `reflink.py:343`).
  2. `ZFSVolume.revert` (`zfs.py:2833-2840`) does not verify `snap in snaps` internally (relying solely on `api/admin.py:571`).
  3. `ZFSVolume.latest_clean_snapshot` (`zfs.py:2772-2779`) does not filter `not sninfo.defer_destroy` (unlike `revisions` at `zfs.py:2269`), which can return a stale deferred-destroy clean snapshot on a same-second tie (due to `zfs list` name ordering + stable sort on 1-second `creation`) or when `snapshots_disabled=True` (`revisions_to_keep=-1`).
  4. `ZFSVolume.is_outdated` (`zfs.py:2744-2761`) compares wall-clock `creation` timestamps instead of ZFS `origin` snapshot identity (unlike `lvm.py:715` and `reflink.py:248`), making it sensitive to dom0 clock rollback or same-second updates, and raises `StoragePoolException` for cross-pool non-ZFS `self.source` even though `_wipe_and_clone_from` supports non-ZFS sources.
  5. `ZFSVolume.verify` (`zfs.py:2859-2861`) skips checking `self.source` existence for `snap_on_start` volumes (unlike `lvm.py:843-853` and `reflink.py:211-222`).

## g. Network & firewall
- **Checked:** Confirmed `qubes-core-admin/qubes/storage/zfs.py:2679-2871` contains no networking, firewall, nftables/iptables, routing, conntrack, or DNS code.
- **Found:** Clean (not applicable to this storage backend chunk).

## h. Error paths & resource exhaustion
- **Checked:**
  - `qubes.NotifyUpdates` flood from an untrusted AppVM (`api/misc.py:172` -> `ZFSVolume.is_outdated` at `zfs.py:2719`): verified `volume_exists` (`zfs.py:1098`), `get_volume_snapshots` (`zfs.py:1547`), and `get_volume_creation` (`zfs.py:1748`) all serve steady-state calls from `ZFSPropertyCache`, preventing repeated `zfs` subprocess spawning or `qubesd` event-loop starvation.
  - Exception propagation to `qubesd`: verified `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:468-524`) catches `QubesException` (`StoragePoolException`, `DatasetDoesNotExist`) and generic `Exception`, preventing daemon crashes.
  - Partial error states: in `ZFSVolume.resize` (`zfs.py:2704-2717`), `self._size = size` executes only after `resize_volume_async` succeeds. In `ZFSVolume.revert` (`zfs.py:2841-2850`), `rollback_to_snapshot_async` invalidates the volume's cache before running `zfs rollback -r`, and `@Volume.locked` releases `self._lock` via `async with`; if `remove_volume_async` (`DELETE_REVISION_UPON_REVERT=True`) succeeds and `_mark_clean()` fails, the reverted revision is already deleted with no clean snapshot created (dom0-only error-recovery edge case).
- **Found:** No guest-triggerable DoS, lock leak, FD leak, or `qubesd` crash.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `zfs`, `storage`, `revert`, `resize`, `is_outdated`, `preload`, `volume`, and `rollback`, and diffed `r43` vs `r44` for `qubes/storage/zfs.py` and `qubes/tests/storage_zfs.py`:
  - `ADV:76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools` / `AUDIT:exp-u49-2026-12-14` / `QubesOS/qubes-issues#11424` / `QubesOS/qubes-zfs#5`: `zpool import -a` importing guest-created pools from zvols (packaging/import search; unrelated to lines 2679-2871).
  - `QubesOS/qubes-issues#11372` / `QubesOS/qubes-core-admin#1015` / `ADV:49-MEDIUM-preload-dispvm-stale-policy...` / `AUDIT:exp-u36-2026-12-14`: preloaded DispVM stale firewall/tag/property checks (checked `DispVM.is_preload_outdated` -> `ZFSVolume.is_outdated`; no guest-triggerable variant here).
  - `QubesOS/qubes-issues#9855` (referenced in `ref/tracker/ops/memory/notes/facts/2026-12.md`): empty ZFS parent dataset cleanup in `remove()` (outside this chunk).
  - `QSB-050`, `QSB-078`, `ADV:42-MEDIUM-...`: no overlapping defects in this chunk.
  - `r43` vs `r44` diff: the only change in this chunk's line range is removing the `if size < mysize:` shrink check in `ZFSVolume.resize` (`r43/zfs.py:2723-2726` -> `r44/zfs.py:2695-2717`) alongside updating `test_013_resize_saveonstop` to test shrinking.
- **Found:** No unpatched QSB variants or duplicate security findings in chunk `Q44-G-0127`.
