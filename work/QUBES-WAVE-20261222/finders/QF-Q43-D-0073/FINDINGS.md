# Findings — Chunk Q43-D-0073

## LEAD Q43-D-0073-01 | qubes-core-admin/qubes/storage/zfs.py:2427 | ZFSVolume.start() skips wiping and re-cloning dirty snap_on_start volumes

- **Trust boundary:** `compromised guest (AppVM or named DisposableVM, e.g. sys-net / sys-firewall / sys-usb) -> next boot/session of the same qube via dom0 storage driver (non-persistence & template-update isolation guarantee)`.
- **Exact call chain:**
  1. First run: `QubesVM.start` (`qubes/vm/qubesvm.py:1477`) -> `Storage.start` (`qubes/storage/__init__.py:850`) -> `ZFSVolume.start` (`qubes/storage/zfs.py:2376-2452`) clones `self.source` to `self.volume` and persists ZFS user property `org.qubes:dirty=on` (`zfs.py:2448-2452`).
  2. Compromised guest modifies its `snap_on_start=True, save_on_stop=False` volume(s) — `root` in any AppVM, or both `root` and `private` in a named DisposableVM.
  3. `ZFSVolume.stop` does not clean the dataset before the next start via either:
     - **Path A (late-imported / encrypted ZFS pool after unclean shutdown/power loss/crash):** At boot, `qubesd` calls `app.stop_storage()` (`qubes/tools/qubesd.py:56` -> `qubes/app.py:1555` -> `Storage.stop` -> `ZFSVolume.stop`). No systemd unit in `qubes-core-admin` orders `zfs-import.target` before `qubesd.service`, and secondary/encrypted ZFS pools are commonly imported/unlocked after login (`zfs.py:1071-1073` explicitly handles not-yet-imported pools). When the pool is not imported yet, `volume_exists_async` returns `False` (`zfs.py:1073`), making `ZFSVolume.stop` (`zfs.py:2517` -> `_remove_volume_if_exists`) a silent no-op (or raising `StoragePoolException` when `snap_on_start_forensics=True` at `zfs.py:2512`, which `app.stop_storage` swallows at `qubes/app.py:1569`). After the user imports the ZFS pool, `self.volume` still exists with `org.qubes:dirty=on`.
     - **Path B (`StoragePoolException` on domain stop):** `QubesVM.on_domain_stopped` (`qubes/vm/qubesvm.py:1651-1657`) catches and logs `qubes.exc.StoragePoolException` (for example, `DatasetBusy` after `remove_volume_retried_async` exhausts its 20 x 0.25s = 5s retry window at `zfs.py:1294-1299`). The domain finishes halting while `self.volume` remains on disk with `org.qubes:dirty=on`.
     - **Path C (mid-start failure across template update):** If `Storage.start` (`qubes/vm/qubesvm.py:1477`) fails on another volume after `root` has been marked `org.qubes:dirty=on`, `qubesvm.py:1479-1487` does not call `self.storage.stop()`, leaving `root` dirty so a subsequent start skips re-cloning even if the template received security updates in the meantime.
  4. Subsequent run: `QubesVM.start` (`qubes/vm/qubesvm.py:1477`) -> `Storage.start` (`qubes/storage/__init__.py:850`) -> `ZFSVolume.start` (`qubes/storage/zfs.py:2427-2452`).
- **Attacker control, vulnerable code, and failure mode:**
  The compromised guest controls arbitrary writes to its `snap_on_start` block device(s) (`root` for AppVMs; `root` and `private` for named DisposableVMs). In Qubes OS, `snap_on_start=True` volumes are guaranteed to be discarded and freshly cloned from `self.source` on every VM start, even after an unclean shutdown or failed stop (`qubes/storage/lvm.py:816`: `if not self.save_on_stop or not self.is_dirty():`; `qubes/storage/reflink.py:261,274`: `is_dirty()` returns `False` when `not self.save_on_stop`; `qubes/storage/file.py:494-497`: `# make sure previous snapshot is removed - even if VM shutdown routine wasn't called (power interrupt or so)`).

  Vulnerable code in `qubes-core-admin/qubes/storage/zfs.py:2427-2452`:
  ```python
        elif snap_on_start:
            if not await self.pool.accessor.volume_exists_async(
                self.volume,
                log=self.log,
            ) or not await self.pool.accessor.is_volume_dirty_async(
                self.volume,
                log=self.log,
            ):
                # Root / reset-on-start.  Clone or create from source.
                if self.source:
                    self.log.debug(
                        "Cloning snap on start %s from %s",
                        self.volume,
                        self.source,
                    )
                    await self._wipe_and_clone_from(self.source)
                else:
                    self.log.debug(
                        "Creating snap on start %s empty",
                        self.volume,
                    )
                    await self._wipe_and_create_empty()
                self.log.debug("Dirtying up snap on start %s", self.volume)
                await self.pool.accessor.set_volume_dirty_async(
                    self.volume,
                    True,
                    log=self.log,
                )
  ```
  Although `ZFSVolume.is_dirty()` (`zfs.py:2695`) itself returns `False` when `not self.save_on_stop`, `ZFSVolume.start()` bypasses `self.is_dirty()` and queries the persistent ZFS property `org.qubes:dirty` via `is_volume_dirty_async(self.volume)`. When `self.volume` already exists and still carries `org.qubes:dirty=on`, the `if` condition evaluates to `False`, `_wipe_and_clone_from(self.source)` is skipped entirely, and the VM silently boots with the previous session's modified `root` (and `private` for named DisposableVMs) instead of a clean template snapshot. Malware planted in an AppVM's `root` filesystem or in a named DisposableVM's `root`/`private` persists across reboot/restart and ignores template security updates.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - The affected qube must reside on a `zfs` storage pool (ZFS is an opt-in storage driver in Qubes OS 4.3; the default pool is LVM thin).
  - `ZFSVolume.stop()` must not have cleaned the dataset against the imported ZFS pool prior to the next `start()` — e.g., an unclean shutdown/power loss on a secondary/encrypted ZFS pool imported after `qubesd` starts, or a `StoragePoolException` (`DatasetBusy`, etc.) swallowed by `QubesVM.on_domain_stopped` (`qubes/vm/qubesvm.py:1656`).
  - Unverified assumption: whether a compromised guest can reliably induce `DatasetBusy` lasting longer than 5 seconds (`20 * 0.25s`) in `xen-blkback`/dom0 during shutdown without an unclean host shutdown or late-imported pool was not tested dynamically (source review only).
- **Decisive observation for verification:**
  On a Qubes OS system (or `ZFSVolume` unit/integration test) with a `snap_on_start=True` ZFS volume cloned from a source template:
  1. Start the volume (`volume.start()`), write a recognizable sentinel marker to the `snap_on_start` zvol, and simulate an unclean stop or skipped `stop()` (leaving the zvol present with `org.qubes:dirty=on` — e.g., exporting/re-importing the pool across `stop_storage()`, or directly calling `volume.start()` without `volume.stop()` as happens after `on_domain_stopped` catches `StoragePoolException`).
  2. Call `volume.start()` again and read the zvol:
     - **Pre-fix (vulnerable):** the sentinel marker written in step 1 is still present on the zvol (and template updates applied to `source` between step 1 and step 2 are absent).
     - **Post-fix (expected, matching `lvm`/`reflink`/`file`):** the zvol is unconditionally wiped and re-cloned from `self.source`, so the sentinel marker is gone and template updates are present.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **New.** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `zfs`, `snap_on_start`, `org.qubes:dirty`, `is_volume_dirty`, and `ZFSVolume.start`. Prior ZFS entries cover only `zpool import -a` mounting guest-written ZFS pools (`ADV:76`, `AUDIT:exp-u49`, `QubesOS/qubes-issues#11424`, `QubesOS/qubes-zfs#5`), `revert()` revision checks (`ADV:42`), and `ZFSVolume.remove()` leaving empty parent datasets (`IF7` / `#9855`). None report `ZFSVolume.start()` skipping reset of dirty `snap_on_start` volumes.
- **Other tree (`r44`) check:**
  **Present identically in `r44`** at `qubes-core-admin/qubes/storage/zfs.py:2419-2446` (same `if not await self.pool.accessor.volume_exists_async(...) or not await self.pool.accessor.is_volume_dirty_async(...):` guard in `ZFSVolume.start`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/storage/zfs.py:ZFSVolume.start` checked:
    - `qubes-core-admin/qubes/storage/lvm.py:ThinVolume.start` (`811-827`): **clean** — line 816 checks `if not self.save_on_stop or not self.is_dirty():`, so `snap_on_start` always re-snapshots.
    - `qubes-core-admin/qubes/storage/reflink.py:ReflinkVolume.start` (`263-288`): **clean** — `ReflinkVolume.is_dirty()` (`260-261`) returns `self.save_on_stop and ...`, so `not self.is_dirty()` is always `True` for `snap_on_start`.
    - `qubes-core-admin/qubes/storage/file.py:FileVolume.start` (`481-531`): **clean** — lines 494-497 unconditionally remove `self.path_cow` when `not self.save_on_stop`.
    - `qubes-core-admin/qubes/storage/callback.py:CallbackVolume.start` (`544-549`): **clean** — delegates to wrapped volume implementation.
    - `qubes-core-admin/qubes/storage/__init__.py:Storage.start` (`832-857`): **clean** — delegates per-volume start.
  - `qubesidx.py query 'snap_on_start volume start dirty reset clone source'` checked top 20 hits across storage drivers (`zfs.py`, `reflink.py`, `file.py`, `lvm.py`, `__init__.py`, `admin.py`): only `ZFSVolume.start` has the dirty-check bug on `snap_on_start`.
- **Confidence:** `medium`. The code defect and discrepancy from all other Qubes storage drivers are unambiguous (`high` confidence in the source bug, confirmed in both `r43` and `r44`), while overall security confidence is `medium` because ZFS is an opt-in storage driver and exploitation requires `ZFSVolume.stop()` not to have cleaned the dataset on the imported pool before the next start (e.g., unclean shutdown with a late-imported/encrypted ZFS pool, or a `StoragePoolException` during `on_domain_stopped`).
