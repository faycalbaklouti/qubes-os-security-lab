# Findings: Q44-G-0121 (`qubes-core-admin/qubes/storage/lvm.py:1-886`)

## LEAD Q44-G-0121-01 | qubes-core-admin/qubes/storage/lvm.py:318 | Unsynchronized concurrent lvs cache refreshes overwrite global size_cache out of order, skipping commits or bypassing import guards

### Trust boundary and call chain
- **Trust boundary:** `guest (backup-restore-mgmt DispVM) -> dom0 (qubesd) & unrelated victim qubes` (integrity/availability interference across qubes via shared dom0 `size_cache`).
- **Attacker-driven cache-refresh call chains under default Qubes OS policy (`85-admin-backup-restore.policy:5-26`):**
  1. `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}` / `admin.vm.CreateInPool.*` (`qubes/api/admin.py:1564-1741`) -> `vm.create_on_disk()` -> `Storage.create()` (`qubes/storage/__init__.py:725-729`) -> `ThinVolume.create()` (`qubes/storage/lvm.py:525-542`) -> `reset_cache_coro()` (`lvm.py:1002-1004`) -> `init_cache_coro()` (`lvm.py:318-335`).
  2. `admin.vm.volume.Import` / `admin.vm.volume.ImportWithSize` (`qubes-rpc/admin.vm.volume.Import:46-95`) -> `internal.vm.volume.ImportBegin` (`qubes/api/internal.py:200-248`) -> `Storage.import_data()` (`qubes/storage/__init__.py:910-920`) -> `ThinVolume.import_data()` (`lvm.py:643-662`) -> `reset_cache_coro()` (`lvm.py:1002-1004`) -> `init_cache_coro()` (`lvm.py:318-335`), and `internal.vm.volume.ImportEnd` (`qubes/api/internal.py:252-291`) -> `Storage.import_data_end()` (`qubes/storage/__init__.py:922-926`) -> `ThinVolume.import_data_end()` (`lvm.py:664-681`) -> `ThinVolume._commit()` (`lvm.py:473-523`) / `reset_cache_coro()` (`lvm.py:1002-1004`).
  3. Any running guest shutting itself down also triggers `Storage.stop()` (`qubes/storage/__init__.py:864-874`) -> `ThinVolume.stop()` (`lvm.py:821-836`) concurrently across its volumes (`void_coros_maybe`), each calling `reset_cache_coro()` -> `init_cache_coro()`.
- **Victim consumers of module-global `size_cache` in dom0 `qubesd`:**
  - `ThinVolume._commit()` (`lvm.py:496-498`, `lvm.py:519`) called from `ThinVolume.stop()` (`lvm.py:828`) and `ThinVolume.import_data_end()` (`lvm.py:673`).
  - `ThinVolume.abort_if_import_in_progress()` (`lvm.py:694-702`) called from `ThinVolume.start()` (`lvm.py:805`), `ThinVolume.revert()` (`lvm.py:728`), `ThinVolume.import_volume()` (`lvm.py:587`), `ThinVolume.import_data()` (`lvm.py:651`).
  - `ThinVolume.is_dirty()` (`lvm.py:704-707`), `ThinVolume.remove()` (`lvm.py:548`), and `ThinVolume.verify()` (`lvm.py:849`).

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls:** A compromised `@tag:backup-restore-mgmt` DispVM (active during paranoid backup restore under default `85-admin-backup-restore.policy`) can continuously issue concurrent `admin.vm.Create.*`, `admin.vm.volume.Import`, and `admin.vm.volume.ImportWithSize` calls against its `@tag:backup-restore-in-progress` VMs, spawning overlapping `lvm lvs` subprocesses via `reset_cache_coro()` / `init_cache_coro()` in dom0 `qubesd` while unrelated qubes start, stop, verify, or import volumes. Because `@qubes.storage.Volume.locked` only acquires the per-volume `self._lock`, different volumes mutate LVM state and overwrite the single module-global `size_cache` concurrently with no global lock and no monotonic sequence/generation guard.

- **Vulnerable code (`qubes-core-admin/qubes/storage/lvm.py`):**

`init_cache_coro` (`lvm.py:318-335`) and `reset_cache_coro` (`lvm.py:1002-1004`, called by chunk functions):
```python
async def init_cache_coro(log=logging.getLogger("qubes.storage.lvm")):
    cmd = _init_cache_cmd
    environ = {"LC_ALL": "C.UTF-8", **os.environ}
    p = await asyncio.create_subprocess_exec(
        *cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        close_fds=True,
        env=environ
    )
    out, err = await p.communicate()
    return_code = p.returncode
    if return_code == 0 and err:
        log.warning(err)
    elif return_code != 0:
        raise qubes.exc.StoragePoolException(err)

    return _parse_lvm_cache(out)
```
```python
async def reset_cache_coro():
    qubes.storage.lvm.size_cache = await init_cache_coro()
    qubes.storage.lvm.size_cache_time = time.monotonic()
```

`ThinVolume._commit` (`lvm.py:495-523`):
```python
        assert self._lock.locked()
        if vid_to_commit not in size_cache:
            # nothing to commit
            return False

        if self._vid_current == self.vid:
            # a previous commit in the same second may already have used
            # this name
            timestamp = int(time.time())
            while "{}-{}-back".format(self.vid, timestamp) in size_cache:
                timestamp += 1
            cmd = [
                "rename",
                self.vid,
                "{}-{}-back".format(self.vid, timestamp),
            ]
            await qubes_lvm_coro(cmd, self.log)
            await reset_cache_coro()

        cmd = ["clone" if keep else "rename", vid_to_commit, self.vid]
        await qubes_lvm_coro(cmd, self.log)
        await reset_cache_coro()
        # make sure the one we've committed right now is properly
        # detected as the current one - before removing anything
        assert self._vid_current == self.vid

        # and remove old snapshots, if needed
        await self._remove_revisions()
        return True
```

`ThinVolume.abort_if_import_in_progress` (`lvm.py:694-702`) and `ThinVolume.is_dirty` (`lvm.py:704-707`):
```python
    def abort_if_import_in_progress(self):
        try:
            if self._vid_import in size_cache:
                raise qubes.exc.StoragePoolException(
                    "Import operation in progress on {}".format(self.vid)
                )
        except AttributeError:  # self._vid_import
            # no vid_import - import definitely not in progress
            pass

    def is_dirty(self):
        if self.save_on_stop:
            return self._vid_snap in size_cache
        return False
```

- **What goes wrong:** Suppose coroutine A (attacker's `Import*`/`Create*`, or another volume in `Storage.start()`/`stop()`) starts `reset_cache_coro()`, spawning `lvs` #1 which acquires LVM's shared VG lock, reads LVM state before victim VM B's `lvcreate`/`lvrename`, and releases the VG lock. Victim VM B completes its LVM mutation (for example `lvcreate ... vm-B-private-snap` in `ThinVolume.start()` or `lvrename` in `_commit()`) and runs `reset_cache_coro()` (`lvs` #2), setting `qubes.storage.lvm.size_cache` to the fresh state. `lvs` #1 then finishes slightly later in `asyncio` and overwrites `qubes.storage.lvm.size_cache` with its older pre-mutation dict:
  1. **Silent skipped shutdown commit and subsequent permanent data loss:** If `vm-B-private-snap` disappears from `size_cache`, `ThinVolume.stop()` -> `_commit()` hits `if vid_to_commit not in size_cache: return False` (`lvm.py:496-498`), setting `changed = False` (`lvm.py:828`) so `stop()` skips `reset_cache_coro()`. All writes from VM B's session stay uncommitted in `-snap`. If VM B starts again while `size_cache` still omits `_vid_snap`, `is_dirty()` returns `False`, and `ThinVolume.start()` -> `_snapshot()` runs `lvremove --force` on `_vid_snap` (`lvm.py:774-775`), permanently destroying VM B's uncommitted writes.
  2. **Silent dropped import commit reported as success:** In `ThinVolume.import_data_end(True)` (`lvm.py:667-677`), `os.path.exists("/dev/" + self._vid_import)` passes on disk, then `await self._commit(self._vid_import)` returns `False` on stale `size_cache`; `import_data_end` ignores the return value and reports success while leaving `-import` uncommitted and orphaned.
  3. **`AssertionError` abort mid-commit:** If a stale `lvs` snapshot taken between `lvrename self.vid -> -back` (`lvm.py:511`) and `lvrename vid_to_commit -> self.vid` (`lvm.py:515`) overwrites `size_cache` after line 516's `reset_cache_coro()`, line 519 (`assert self._vid_current == self.vid`) raises `AssertionError`, aborting `stop()` or `import_data_end()` (which then calls `_discard_import()`).
  4. **Bypassed import-in-progress guard:** `abort_if_import_in_progress()` (`lvm.py:696`) relies solely on `self._vid_import in size_cache` (unlike `import_data_end` at `lvm.py:667`, which checks `/dev/`). A stale `size_cache` lets `start()`, `revert()`, or `import_volume()` proceed while `admin.vm.volume.Import`'s `dd` is actively writing to `-import`.

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:**
  - Host uses the default LVM thin storage pool (`lvm_thin`).
  - For the cross-boundary attacker trigger under default policy (`85-admin-backup-restore.policy`), the user must be performing a paranoid backup restore (`@tag:backup-restore-mgmt` active with a malicious backup) concurrently with an unrelated victim qube starting, stopping, verifying, or importing volumes (or a delegated management VM must hold `admin.vm.*` permissions). Even without an attacker, sibling volumes of a single VM run `start()`/`stop()` concurrently via `Storage.start()`/`stop()` `void_coros_maybe()`.
  - Two overlapping `lvs` subprocesses must complete out of order after releasing LVM's shared VG lock.
- **Unverified assumptions:** The exact out-of-order completion probability under real dom0 LVM scheduling load has not been measured in this source-only review; an in-process async unit test with a delayed first `init_cache_coro` subprocess will confirm the deterministic state corruption in `qubesd`.

### Decisive observation for verification
- Start two concurrent async operations on two `ThinVolume` objects sharing the same `ThinPool`: delay completion of the first `init_cache_coro` subprocess (which captured LVM state before volume B created `vm-B-private-snap` or `vm-B-private-import`) until immediately after volume B's `start()` (or `import_data()`) completes its own `reset_cache_coro()`. Observe that:
  1. `qubes.storage.lvm.size_cache` no longer contains volume B's `-snap` (or `-import`) LV even though the LV exists on disk;
  2. Calling `volume_B.stop()` returns without invoking `lvrename` (`_commit()` returns `False`) leaving `-snap` uncommitted, and a subsequent `volume_B.start()` deletes `-snap` via `lvremove --force` instead of preserving it; and
  3. Calling `volume_B.abort_if_import_in_progress()` does not raise `StoragePoolException` while `/dev/<vg>/vm-B-private-import` exists on disk.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`): **NEW**.
- Zero matches for `size_cache`, `reset_cache_coro`, `init_cache_coro`, or `abort_if_import_in_progress` in `history.tsv` or `ref/tracker/`. Existing `lvm.py` entries cover unrelated issues: LVM guest-LV scanning without `global_filter`/`devicesfile` (`QSB-078`, `QubesOS/qubes-issues#11413`) and defense-in-depth `revert()` revision checks (`ADV:42`).

### Presence in `r43`
- **Yes, identical vulnerable code is present in `r43`:**
  - `r43/qubes-core-admin/qubes/storage/lvm.py:318-335` (`init_cache_coro`), `:473-523` (`ThinVolume._commit`, lines `496` and `519`), `:694-702` (`ThinVolume.abort_if_import_in_progress`), `:704-707` (`ThinVolume.is_dirty`), and `:1019-1021` (`reset_cache_coro`) are identical to `r44`.

### Cross-repo variant check
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/storage/lvm.py:init_cache_coro`, `qubesidx.py similar r44:qubes-core-admin/qubes/storage/lvm.py:ThinVolume.abort_if_import_in_progress`, and `qubesidx.py query "async subprocess refreshes shared global cache without lock race"`.
- Checked hits:
  1. `qubes-core-admin/qubes/storage/zfs.py:826-847` (`ZFSPropertyCache`) and `:2627-2635` (`ZFSVolume.abort_if_import_in_progress`): **Not vulnerable** — `ZFSPropertyCache` explicitly serializes cache mutations with `self.__lock = asyncio.Lock()` (`async with self._cache.locked():`), and `ZFSVolume.abort_if_import_in_progress()` queries `self.pool.accessor.volume_exists(...)` directly rather than reading an unsynchronized global cache.
  2. `qubes-core-admin/qubes/storage/reflink.py:178-198`, `:256`, `:298-303` (`ReflinkVolume`): **Not vulnerable** — checks live filesystem state (`os.path.exists(self._path_dirty)`) under per-volume `@Volume.locked`; no shared global subprocess cache.
  3. `qubes-core-admin/qubes/api/internal.py:68-72` (`SystemInfoCache.event_handler`): **Not vulnerable** — synchronous in-memory invalidation (`cls.cache = None`), no concurrent async subprocess overwrite.
  4. `qubes-core-admin/qubes/storage/lvm.py:1002-1004` (`reset_cache_coro`, outside this chunk's line range): **Direct partner of this lead** — assigns `await init_cache_coro()` straight to `qubes.storage.lvm.size_cache` without locking or generation ordering.

### Confidence
- **Medium** — The concurrency bug in `init_cache_coro`/`reset_cache_coro`/`ThinVolume._commit`/`abort_if_import_in_progress` is concrete and verifiable directly from the source (unlike `zfs.py`, `lvm.py` has zero lock or sequence ordering around global `size_cache` replacement). Confidence as a cross-boundary security issue is `medium` rather than `high` because under default Qubes OS policy exploiting it across qubes requires an active paranoid backup restore (`@tag:backup-restore-mgmt`) racing an unrelated victim qube's `start()`/`stop()` and winning an out-of-order `lvs` process completion window.
