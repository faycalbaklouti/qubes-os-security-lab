# Security Findings: Q43-D-0072

Chunk: `Q43-D-0072` (`r43`, `qubes-core-admin/qubes/storage/zfs.py:892-1791`, `ZFSAccessor`).

## LEAD Q43-D-0072-01 | qubes-core-admin/qubes/storage/zfs.py:1266 | `zfs promote` during volume deletion/clearing transfers deleted source VM's historical `@qubes:*` revisions onto clone VMs

- **Trust boundary & exact call chain**:
  - Boundary: `delegated GuiVM / MgmtVM (or lower-trust VM admin with admin-local-rwx on clone VM B, not source VM A) -> dom0 / VM A confidentiality`, plus violation of dom0 data-erasure semantics on `qvm-remove` / `admin.vm.volume.Clear` / `admin.vm.volume.Import`.
  - Setup call chain (clone creation): `qvm-clone A B` / `admin.vm.volume.CloneTo` (`qubes/api/admin.py:481-508`) -> `ZFSVolume.import_volume` (`qubes/storage/zfs.py:2597-2631`) -> `ZFSVolume._wipe_and_clone_from` (`qubes/storage/zfs.py:2007-2055`) -> `ZFSVolume._clone_volume_2phase` (`qubes/storage/zfs.py:2136-2168`) -> `ZFSAccessor.clone_snapshot_to_volume_async` (`qubes/storage/zfs.py:1301-1327`) creating clone `B/private` from `A/private@qubes-clean-<rand8>`. (Similarly for `snap_on_start` AppVM/DispVM clones of a TemplateVM `root` volume via `ZFSVolume.start`, `qubes/storage/zfs.py:2425-2446`.)
  - Trigger call chain (source deletion/clear/overwrite): `qvm-remove A` / `admin.vm.volume.Clear` (`qubes/api/admin.py:522-551`) / `admin.vm.volume.Import` (`qubes/api/internal.py:241-254`) -> `ZFSVolume.remove` (`qubes/storage/zfs.py:2322-2328`) or `ZFSVolume.import_data_end` (`qubes/storage/zfs.py:2668-2684`) -> `ZFSVolume._remove_volume_if_exists` (`qubes/storage/zfs.py:1990-1998`) -> `ZFSAccessor.remove_volume_retried_async` (`qubes/storage/zfs.py:1205-1299`) -> `ZFSAccessor.remove_volume_retried_async._remove_with_promote_async` (`qubes/storage/zfs.py:1210-1282`, specifically `zfs promote` at line `1266`).
  - Recovery call chain (reading source VM A's deleted pre-clone revisions via clone VM B): `admin.vm.volume.ListSnapshots` (`qubes/api/admin.py:427-441`) -> `ZFSVolume.revisions` (`qubes/storage/zfs.py:2249-2283`) -> `admin.vm.volume.Revert` (`qubes/api/admin.py:443-456`) -> `ZFSVolume.revert` (`qubes/storage/zfs.py:2845-2878`) -> `ZFSAccessor.rollback_to_snapshot_async` (`qubes/storage/zfs.py:1671-1691`).

- **Attacker control, vulnerable code, and root cause**:
  - Suppose source VM `A` has a `save_on_stop` volume (default `revisions_to_keep=2` for `private` volumes) that previously held sensitive data in an older revision `A/private@qubes:before-start:<T1>`. The user deletes the sensitive data inside `A`, stops `A` (producing `A/private@qubes-clean-<R1>` without the sensitive data, while keeping `A/private@qubes:before-start:<T1>` as a revision), and clones the sanitized `A` into a less-trusted or separately administered VM `B` (`qvm-clone A B`). At this point `B.revisions` contains only `B`'s post-import revision; `B` cannot access `A`'s pre-sanitization revision.
  - Later, dom0 removes `A` (`qvm-remove A`), clears `A:private` (`admin.vm.volume.Clear`), or overwrites `A:private` (`admin.vm.volume.Import`). Because `B/private` is a ZFS clone of `A/private@qubes-clean-<R1>`, the initial `zfs destroy -r A/private` raises `DatasetHasDependentClones`, entering `_remove_with_promote_async`:
    ```python
    # qubes-core-admin/qubes/storage/zfs.py:1231-1282
                else:
                    # We must never promote the file system we are about
                    # to blast from outer space.
                    already_promoted.add(volume_or_snapshot)
                    # List all the snapshots in the volume.
                    snapshots = [
                        sninfo.name
                        for sninfo in await self._get_volume_snapshots_async_nl(
                            volume_or_snapshot,
                            log=log,
                        )
                    ]

                for snapshot in snapshots:
                    # For each snapshot, we're going to get all the clones
                    # made out of it.  The intention is to assign the snapshot
                    # to the first clone, so that then the prior owner can
                    # be deleted (if that's what is being requested).
                    clones = await self.get_snapshot_clones_async(
                        snapshot,
                        log=log,
                    )
                    for clone in clones:
                        if clone in already_promoted:
                            # Never promote something twice.  It is an error.
                            continue

                        # We will now promote this clone.  This will make the
                        # snapshot "owned" by the clone, renaming the snapshot
                        # accordingly.
                        log.debug(
                            "Promoting %s so we can free up %s for removal",
                            clone,
                            snapshot,
                        )
                        await zfs_async("promote", clone, log=log)
                        self._cache.invalidate(clone, "snapshots")
                        self._cache.invalidate(snapshot.volume, "snapshots")
                        # Remember that we promoted this clone now, so we
                        # do not attempt to promote it again.
                        already_promoted.add(clone)
                        # Only promote the first.  We do not need to promote
                        # other clones because it is sufficient to promote one
                        # clone in order for it to "own" the snapshot.
                        break

                if isinstance(volume_or_snapshot, Volume):
                    # Retry the removal now.
                    await self._remove_volume_async_nl(
                        volume_or_snapshot,
                        log=log,
                    )
    ```
  - `_remove_with_promote_async` never deletes `A/private`'s uncloned historical snapshots (`A/private@qubes:before-start:<T1>`) before calling `zfs promote B/private` (`zfs.py:1266`), nor cleans them up afterward. By OpenZFS `zfs-promote(8)` semantics, `zfs promote B/private` moves **all** snapshots of `A/private` created before or at the origin snapshot `qubes-clean-<R1>` onto `B/private` — renaming `A/private@qubes:before-start:<T1>` to `B/private@qubes:before-start:<T1>` with `defer_destroy=off`.
  - When `A/private` is then destroyed (`zfs.py:1279`), `A`'s supposedly deleted pre-sanitization revision survives on disk attached to `B/private`. Because `ZFSVolume.revisions` (`zfs.py:2273-2282`) enumerates every snapshot of `B/private` starting with `qubes:` whose `defer_destroy` is `False`, `B`'s revision list now exposes `A`'s deleted historical revision. Any delegated domain with `admin-local-rwx` on `B` (such as a scoped GuiVM or MgmtVM that has no access to `A`) can call `admin.vm.volume.ListSnapshots` and `admin.vm.volume.Revert` on `B:private` to roll `B` back to `A`'s pre-sanitization state and read the deleted secrets.
  - Secondary defects in the same function: (1) `clone` is passed to `zfs promote` without verifying `dataset_in_root(clone, self.root)`; (2) when called on a parent `.exported/<vid>` dataset (`zfs.py:1960`), `_get_volume_snapshots_async_nl` (`zfs.py:1238`) queries `zfs list -t snapshot` without `-r`, missing promoted snapshots on child export zvols.

- **Preconditions & unverified assumptions**:
  - Requires an opt-in ZFS storage pool (`qubes/storage/zfs.py`; default Qubes OS uses LVM-thin).
  - Requires a `save_on_stop` volume `A` with at least one retained historical revision (`revisions_to_keep >= 1`, default is `2` for `private` volumes), a clone `B` created in the same ZFS pool from `A`'s later clean snapshot (`qvm-clone` / `CloneTo`), and subsequent removal/clearing/re-import of `A`.
  - Cross-qube exploitation of the transferred revision requires a delegated admin/GuiVM policy granting `admin.vm.volume.ListSnapshots` + `admin.vm.volume.Revert` on `B` (but not `A`); on a single-dom0 setup without delegated admin domains, the guest inside `B` cannot trigger `Revert` itself, so the impact there is unintended cross-VM data retention defeating `qvm-remove` / `qvm-volume clear` erasure (diverging from LVM-thin and reflink drivers).
  - Unverified assumption: OpenZFS `zfs promote` behavior is deduced from standard OpenZFS semantics and `zfs.py` source; not executed on a live ZFS pool in this source-only audit.

- **Decisive verification observation**:
  - On a ZFS pool, create `save_on_stop` volume `A` (`revisions_to_keep=2`), write sentinel marker `SECRET_BEFORE_CLONE` and stop (`rev1`), overwrite with `SANITIZED` and stop (`clean2`), clone `A` to `B` via `import_volume(A)`, confirm `B.revisions` does not contain `rev1` and `B` does not contain `SECRET_BEFORE_CLONE`, then call `A.remove()` (or `Clear`). Observe `B.revisions` and `zfs list -t snapshot <B>`: before a fix, `B`'s snapshot list and `B.revisions` now contain `A`'s `rev1` (`qubes:before-start:...`), and reverting `B` to `rev1` restores `SECRET_BEFORE_CLONE` into `B`'s block device; after a fix (destroying uncloned snapshots of `A` prior to `zfs promote` and marking transferred non-revision origin snapshots deferred-destroy), `rev1` is absent from ZFS and `B.revisions` after `A.remove()`.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `proofs/`): zero prior QSBs, advisories, audits, or submissions mention `zfs promote`, `_remove_with_promote_async`, or cross-VM revision inheritance (`ADV:76` / `exp-u49` / `#11424` covered `zpool import -a`, udev helper fail-open, LVM devices-file interaction, `ZFSPool.__init_container` properties, and systemd unit ordering). Status: **new**.

- **Comparison with `r44`**:
  - **Same vulnerable code in `r44`**: `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/storage/zfs.py:1210-1282` is line-for-line identical (lines 1266-1268 run `zfs promote clone` without destroying uncloned revisions first).

- **Cross-repo variant check**:
  - `qubesidx.py similar -k 8 r43:qubes-core-admin/qubes/storage/zfs.py:ZFSAccessor.remove_volume_retried_async` returned only methods inside `qubes/storage/zfs.py` (`_remove_with_promote_async`, `_remove_volume_async_nl`, `remove_volume_async`, `ZFSVolume._remove_volume_if_exists`, `rollback_to_snapshot_async`, `snapshot_volume_async`, `clone_snapshot_to_volume_async`).
  - `qubesidx.py query --tree r43 -k 10 "promote clone snapshot remove volume retain old revisions"` returned `qubes/storage/lvm.py` (`ThinVolume._snapshot:780`, `ThinVolume.revert:720`, `ThinVolume._commit:473`), `qubes/api/admin.py:443` (`vm_volume_revert`), and `zfs.py` methods. Checked `qubes/storage/lvm.py:720-810`: LVM thin snapshots are independent LVs named `<vid>-<revision>`, so removing `A` removes `A`'s revision LVs and never transfers `A`'s revisions onto a clone `B`. No cross-repo sibling found.

- **Confidence**: `medium` — the source-level mechanism (`zfs promote` transferring all earlier snapshots of `volA` onto `volB` and `ZFSVolume.revisions` exposing them) is clear and deterministic, while overall cross-boundary exploitability is rated `medium` because ZFS is an opt-in pool driver and cross-domain exploitation requires a delegated admin/GuiVM boundary on `B` (otherwise it is a dom0 data-erasure/confidentiality defect).

---

## LEAD Q43-D-0072-02 | qubes-core-admin/qubes/storage/zfs.py:1664 | Async cache invalidation before `await zfs_async` paired with lock-bypassing sync `nullcontext()` getters lets concurrent DispVM launches permanently poison `ZFSPropertyCache`

- **Trust boundary & exact call chain**:
  - Boundary: `guest (any AppVM under default policy) -> dom0 (qubesd)` and `GuiVM / backup-restore-mgmt -> dom0 (qubesd)`.
  - Attacker trigger path (sync lock-bypassing reader, reachable by any untrusted guest under Qubes OS defaults):
    - `90-default.policy`: `qubes.StartApp * @anyvm @dispvm allow` -> `qubesd` creates & starts a DispVM -> `ZFSVolume.start` (`qubes/storage/zfs.py:2425-2446`) -> `ZFSVolume._wipe_and_clone_from` (`qubes/storage/zfs.py:2040`) -> `ZFSVolume.latest_clean_snapshot` (`qubes/storage/zfs.py:2791-2805`) -> **`ZFSAccessor.get_volume_snapshots`** (`qubes/storage/zfs.py:1537-1586`, using `contextlib.nullcontext()` at line `1551`).
    - Also reachable from a GuiVM or `@tag:backup-restore-mgmt` via `admin.vm.volume.ListSnapshots` (`qubes/api/admin.py:427-441` -> `ZFSVolume.revisions` -> `get_volume_snapshots`) and `admin.vm.volume.Info` (`qubes/api/admin.py:387-425` -> `size`/`usage`/`is_outdated` -> `get_volume_size:1443`, `get_volume_usage:1693`, `get_volume_creation:1739`, `get_volume_snapshots:1537`, `volume_exists:1080`, plus `is_volume_dirty:1496`, all using `contextlib.nullcontext()`).
  - Concurrent async mutator paths:
    1. **`ZFSAccessor.snapshot_volume_async`** (`qubes/storage/zfs.py:1652-1669`), called from `ZFSVolume._wipe_and_clone_from` (`zfs.py:2035`, under `snapshots_disabled`), `ZFSVolume._create_revision` (`zfs.py:1939`, during `start()`/`create()`/`import_volume()`/`import_data_end()`), `ZFSVolume._mark_clean` (`zfs.py:1929`, during `stop()`/`create()`/`revert()`), and `ZFSVolume.export` (`zfs.py:2542`).
    2. **`ZFSAccessor.rollback_to_snapshot_async`** (`qubes/storage/zfs.py:1671-1691`), called from `admin.vm.volume.Revert` (`qubes/api/admin.py:455`) -> `ZFSVolume.revert` (`qubes/storage/zfs.py:2868`).

- **Attacker control, vulnerable code, and root cause**:
  - All 6 synchronous getters in `ZFSAccessor` (`volume_exists:1092`, `get_volume_size:1455`, `is_volume_dirty:1508`, `get_volume_snapshots:1551`, `get_volume_usage:1712`, `get_volume_creation:1751`) skip `self._cache.locked()` and use `with contextlib.nullcontext():`, justified by the false premise that *"qubesd is not multithreaded and async code cannot run concurrently with sync code"*. In Python `asyncio`, synchronous functions called from coroutine B execute freely whenever coroutine A yields at an `await` — even while coroutine A holds `self._cache.__lock`!
  - Meanwhile, unlike every other mutator in `ZFSAccessor`, `snapshot_volume_async` and `rollback_to_snapshot_async` invalidate `self._cache` **only before** `await zfs_async(...)` and **never re-invalidate after** the ZFS subprocess finishes:
    ```python
    # qubes-core-admin/qubes/storage/zfs.py:1548-1556, 1585-1586
        No need for locking since qubesd is not multithreaded and async
        code cannot run concurrently with sync code.
        """
        with contextlib.nullcontext():  # to preserve visual similitude
            snapshots = self._cache.get(volume, "snapshots")
            if snapshots is not None:
                return cast(List[VolumeSnapshotInfo], snapshots)
            lines = [
                s.split("\t")
                for s in zfs(
                    ...
            self._cache.set(volume, "snapshots", ret)
            return ret
    ```
    ```python
    # qubes-core-admin/qubes/storage/zfs.py:1652-1691
    async def snapshot_volume_async(
        self,
        vsnapshot: VolumeSnapshot,
        log: logging.Logger,
    ) -> None:
        assert dataset_in_root(vsnapshot.volume, self.root)
        async with self._cache.locked():
            self._cache.invalidate(vsnapshot.volume, "snapshots")
            await zfs_async(
                "snapshot",
                vsnapshot,
                log=log,
            )

    async def rollback_to_snapshot_async(
        self,
        vsnapshot: VolumeSnapshot,
        log: logging.Logger,
    ) -> None:
        assert dataset_in_root(vsnapshot.volume, self.root)
        async with self._cache.locked():
            self._cache.invalidate(vsnapshot.volume)
            await zfs_async(
                "rollback",
                "-r",
                vsnapshot,
                log=log,
            )
    ```
  - **Exact race sequence**:
    1. Coroutine A enters `snapshot_volume_async(vol@snap_new)` (or `rollback_to_snapshot_async(vol@rev)`), acquires `self._cache.locked()`, invalidates `(vol, "snapshots")` (or all cached keys for `vol`), and suspends at `await zfs_async(...)` while the `zfs` child process starts and commits the transaction.
    2. While Coroutine A is suspended, Coroutine B — triggered by an untrusted AppVM calling `qubes.StartApp @dispvm` (which calls `source.latest_clean_snapshot` -> `get_volume_snapshots(source)`) or a GuiVM/dom0 query calling `admin.vm.volume.ListSnapshots` / `admin.vm.volume.Info` — enters the sync getter through `nullcontext()` without waiting for `self._cache.__lock`.
    3. Coroutine B observes a cache miss (created by step 1), runs synchronous `zfs list` before Coroutine A's `zfs snapshot`/`zfs rollback` commits, and writes the **stale pre-mutation state** back into `self._cache`.
    4. Coroutine A's `await zfs_async(...)` completes and returns **without re-invalidating `self._cache`**, leaving `self._cache` permanently pinned to the pre-mutation state until an unrelated future mutation invalidates those keys!
  - **Concrete impacts**:
    1. **Cross-boundary persistent DoS on DispVM/AppVM launches (when `source` has `snapshots_disabled` / `revisions_to_keep == -1`)**: During `_wipe_and_clone_from` (`zfs.py:2035-2040`), `snapshot_volume_async(source@qubes-clean-...)` yields while a concurrent `get_volume_snapshots(source)` caches `[]`. `latest_clean_snapshot` then raises `DatasetDoesNotExist` and `latest_revision` raises `StoragePoolException("No revisions in ...")`, aborting before `_mark_clean()` (`zfs.py:2052`) can run. `self._cache[source]["snapshots"]` remains stuck at `[]` permanently (and leaks an orphan clean snapshot), causing subsequent DispVM/AppVM starts from `source` to fail until `qubesd` restarts or `source` is mutated.
    2. **Hidden revisions and failed revision pruning under default `revisions_to_keep >= 1`**: When a TemplateVM or DVM-template starts (`ZFSVolume.start` -> `_create_revision("before-start")` -> `snapshot_volume_async`, `zfs.py:2418,1939`), an untrusted AppVM spamming `qubes.StartApp @dispvm` races `get_volume_snapshots(template.root)` into the `await` window, caching the pre-snapshot list. The subsequent `_purge_old_revisions()` (`zfs.py:1948`) hits the stale cache, fails to prune excess old revisions (accumulating snapshots/disk usage), and `admin.vm.volume.ListSnapshots` hides the new revision indefinitely.
    3. **Permanently poisoned `volsize`, `org.qubes:dirty`, and `creation` after `rollback_to_snapshot_async`**: When `admin.vm.volume.Revert` runs `rollback_to_snapshot_async`, any concurrent sync `admin.vm.volume.Info` / `is_dirty` call during the `zfs rollback -r` window repopulates pre-rollback `volsize`, `org.qubes:dirty`, and `creation`. Because `ZFSVolume.revert()` (`zfs.py:2868-2878`) only invalidates `"snapshots"` afterward (via `remove_volume_async` and `_mark_clean`), pre-rollback `volsize`/`org.qubes:dirty`/`creation` stay permanently cached in `qubesd` (breaking subsequent `resize`, `revert`, `import_data`, or `is_outdated` checks).
  - Also note `get_volume_snapshots` (`zfs.py:1537`) omits `assert dataset_in_root(volume, self.root)` unlike its async counterpart `_get_volume_snapshots_async_nl` (`zfs.py:1613`).

- **Preconditions & unverified assumptions**:
  - Requires an opt-in ZFS storage pool (`qubes/storage/zfs.py`).
  - Requires timing a concurrent sync read (`qubes.StartApp @dispvm` or `admin.vm.volume.Info`/`ListSnapshots`) inside the `await zfs_async("snapshot"|"rollback", ...)` subprocess execution window (typically milliseconds to tens of milliseconds in dom0; repeatable by an untrusted guest using default `qubes.StartApp * @anyvm @dispvm allow`).
  - The strongest persistent-DoS outcome (cache pinned at `[]` blocking all future DispVM starts) requires `revisions_to_keep == -1` (`snapshots_disabled`) on the source template/DVM-template; under default `revisions_to_keep >= 1`, the guest-triggerable race hides revisions and prevents `_purge_old_revisions()` pruning during template/DVM-template `start()`, or poisons pre-rollback metadata if timed against `admin.vm.volume.Revert`.
  - Unverified assumption: Exact ZFS TXG commit timing vs `zfs list` visibility is inferred from `asyncio` scheduling semantics and `zfs.py` source; not executed on a live ZFS pool in this source-only audit.

- **Decisive verification observation**:
  - In an `asyncio` unit/integration test against `ZFSAccessor` (with a deterministic hook or delayed `zfs_async("snapshot", ...)` / `zfs_async("rollback", ...)` subprocess), launch Task A calling `snapshot_volume_async(vol@snap2)` (or `rollback_to_snapshot_async(vol@snap1)`) and while Task A is suspended inside `await zfs_async`, invoke `get_volume_snapshots(vol)` (and for rollback also `get_volume_size(vol)` / `is_volume_dirty(vol)`). After Task A completes, call `get_volume_snapshots(vol)` / `get_volume_size(vol)` again: before a fix, `self._cache` returns the stale pre-snapshot list (omitting `snap2`) or pre-rollback `volsize`/`snapshots` even though ZFS on disk has the updated state; after a fix (re-invalidating inside a `finally:` block after `await zfs_async`, or checking lock state in sync getters before writing to cache), post-await queries reflect the true post-mutation ZFS state.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: zero prior QSBs, advisories, audits, or submissions mention `ZFSPropertyCache`, `nullcontext`, `snapshot_volume_async`, or `rollback_to_snapshot_async`. Status: **new**.

- **Comparison with `r44`**:
  - **Same vulnerable code in `r44`**: `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/storage/zfs.py:1535-1584` (`get_volume_snapshots` with `nullcontext()`), `1650-1667` (`snapshot_volume_async` invalidating only before `await`), and `1669-1689` (`rollback_to_snapshot_async` invalidating only before `await`) are identical to `r43`.

- **Cross-repo variant check**:
  - `qubesidx.py similar -k 8 r43:qubes-core-admin/qubes/storage/zfs.py:ZFSAccessor.snapshot_volume_async` and `rollback_to_snapshot_async` matched only methods inside `qubes/storage/zfs.py` (all 6 sync `nullcontext()` getters in `ZFSAccessor` share the lock-bypass defect, while all other async mutators in `ZFSAccessor` write/invalidate cache after `await zfs_async`).
  - `qubesidx.py query --tree r43 -k 10 "invalidate cache before await subprocess sync reader bypass lock"` returned `qubes/storage/lvm.py` (`reset_cache_coro:1019`, `init_cache_coro:318`, `refresh_cache:1024`), `qubes/storage/__init__.py` (`Volume.locked:276`), `qubes/storage/zfs.py` (`ZFSPropertyCache.locked:830`, `wait_for_device_async:108`), `qubes/utils.py` (`fsync_path:298`), `qubes/app.py` (`Qubes._release_lock:1332`), and `qubes-core-qrexec/qrexec/client.py` (`call_async:58`). Checked `qubes/storage/lvm.py:1014-1027`: `reset_cache_coro()` awaits `init_cache_coro()` first and overwrites `size_cache` afterward (no pre-await invalidation). Grep for `nullcontext` across all of `r43` confirmed no other production file uses `contextlib.nullcontext()` to skip an async lock. No cross-repo sibling found.

- **Confidence**: `medium` — the `asyncio` lock bypass and missing post-await invalidation are unambiguously present in source and deterministically reproducible, while security severity is rated `medium` because ZFS is an opt-in pool driver and the worst-case persistent DispVM-launch DoS requires `snapshots_disabled` (`revisions_to_keep == -1`), whereas under defaults the impact is hidden/unpruned revisions or stale post-revert metadata.
