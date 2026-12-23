# Security Audit Findings: Q43-D-0068 (`qubes-core-admin/qubes/storage/lvm.py:1-894`)

## LEAD Q43-D-0068-01 | qubes-core-admin/qubes/storage/lvm.py:318 | Unsynchronized concurrent `init_cache_coro` / `reset_cache_coro` overwrites global `size_cache` with stale `lvs` snapshots, breaking `ThinVolume._commit` and cross-qube volume state

### Trust Boundary and Call Chain
- **Trust boundary**: `guest -> dom0` (any unprivileged AppVM/DispVM -> dom0 `qubesd` managing storage volumes for another victim qube).
- **Attacker-controlled trigger (under Qubes OS defaults)**:
  1. `qubes-core-admin/qubes-rpc-policy/90-default.policy:36,43,47,53` allows `@anyvm -> @dispvm` for `qubes.GetImageRGBA`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp` (plus `qubes.VMShell`/`qubes.VMExec` in default policy).
  2. Each `@dispvm` qrexec request runs `qubes-core-qrexec/daemon/qrexec-daemon-common.c:138-181`, calling `admin.vm.CreateDisposable` (`qubes/api/admin.py:1322-1355` -> `DispVM.from_appvm` in `qubes/vm/dispvm.py:761-840`), `admin.vm.Start` (`QubesVM.start` in `qubes/vm/qubesvm.py:1477` -> `Storage.start` in `qubes/storage/__init__.py:833-855`), and teardown (`QubesVM.on_domain_stopped` in `qubes/vm/qubesvm.py:1655` -> `Storage.stop` in `qubes/storage/__init__.py:857-868`).
  3. `Storage.start()` and `Storage.stop()` concurrently launch `ThinVolume.start()` (`lvm.py:811-827`) and `ThinVolume.stop()` (`lvm.py:829-844`) for each volume (`root`, `private`, `volatile`) via `qubes.utils.void_coros_maybe` (`qubes/utils.py:325-337`), each calling `await reset_cache_coro()` (`lvm.py:826, 843` -> `lvm.py:1019-1021` -> `init_cache_coro()` at `lvm.py:318-335`).
- **Victim path in dom0 `qubesd`**:
  - Any other qube shutting down, starting, importing, reverting, or verifying a `ThinVolume` in the same dom0 `qubesd` process:
    - `QubesVM.on_domain_stopped` (`qubes/vm/qubesvm.py:1655`) -> `Storage.stop` (`qubes/storage/__init__.py:863`) -> `ThinVolume.stop` (`lvm.py:829-844`) -> `ThinVolume._commit` (`lvm.py:473-523`),
    - `QubesVM.start` (`qubes/vm/qubesvm.py:1462,1477`) -> `ThinVolume.verify` (`lvm.py:846-862`) / `ThinVolume.start` (`lvm.py:811-827`),
    - `internal.vm.volume.ImportEnd` (`qubes/api/internal.py:255`) -> `ThinVolume.import_data_end` (`lvm.py:664-681`) -> `ThinVolume._commit` (`lvm.py:673`).

### Attacker Control, Vulnerable Code, and Failure Mechanism
- **What the attacker controls**: Any unprivileged qube can trigger overlapping `lvm lvs` subprocesses inside `qubesd` on demand by repeatedly invoking default `@anyvm -> @dispvm` qrexec services (creating/starting/stopping disposable qubes, each spawning multiple concurrent `reset_cache_coro()` calls via `void_coros_maybe`).
- **Vulnerable code** (`qubes-core-admin/qubes/storage/lvm.py:318-335`, `lvm.py:495-523`, and callee `lvm.py:1019-1021`):
```python
# lvm.py:318-335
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
# lvm.py:1019-1021 (called from lvm.py:512, 516, 826, 843, ...)
async def reset_cache_coro():
    qubes.storage.lvm.size_cache = await init_cache_coro()
    qubes.storage.lvm.size_cache_time = time.monotonic()
```
```python
# lvm.py:495-523 (ThinVolume._commit)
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
- **What goes wrong**:
  1. `ThinVolume` locks only per-volume (`@qubes.storage.Volume.locked` uses `self._lock` on each `ThinVolume` instance), whereas `qubes.storage.lvm.size_cache` is a single module-global dictionary overwritten unconditionally by every `reset_cache_coro()` call without a lock, generation counter, or ordering check.
  2. While Victim Qube B runs `ThinVolume._commit()` (under B's `self._lock`), Attacker Qube A triggers a DispVM start/stop whose `ThinVolume.start()`/`stop()` calls `reset_cache_coro()` -> `init_cache_coro()` (Task T1).
  3. Suppose T1's `lvm lvs` captures LVM metadata at time `t0` (while B's `self.vid` has just been renamed to `self.vid-<ts>-back` at line 511, and before `vid_to_commit` is renamed to `self.vid` at line 515; or before B's `-snap` existed).
  4. B completes `lvrename vid_to_commit -> self.vid` (line 515) and runs its own `await reset_cache_coro()` (line 516, Task T2), which finishes at `t2` and sets `size_cache` to the post-rename state containing `self.vid`.
  5. Before B's coroutine resumes from `await reset_cache_coro()` at line 516 (or between line 512 and line 519), T1 finishes `p.communicate()` and executes `qubes.storage.lvm.size_cache = <stale t0 snapshot>` (`lvm.py:1020`).
  6. B resumes at line 519 and evaluates `assert self._vid_current == self.vid`: because `self.vid` is absent from the stale `t0` `size_cache`, `_vid_current` returns `self.vid + "-" + last_revision` (`lvm.py:384`), causing `AssertionError`!
     - On `QubesVM.on_domain_stopped` (`qubesvm.py:1656`), only `StoragePoolException` is caught, so `AssertionError` escapes `on_domain_stopped`, skipping `_remove_revisions()` (leaking old LVM snapshots) and aborting `qubesd`'s `domain-stopped` cleanup (`self._qdb_connection = None` at line 1658 and subsequent event handlers).
     - On `ThinVolume.import_data_end` (`lvm.py:673-675`), `except Exception:` catches the `AssertionError` and runs `await self._discard_import()`, reporting failure after `self.vid` was already committed.
  7. A second race window occurs at the start of `_commit` (`lvm.py:496`) and `is_dirty()` (`lvm.py:706`): if a stale `lvs` captured *before* Victim Qube B started (before `B-snap` was created) overwrites `size_cache` right before B stops (or starts), `_commit()` sees `vid_to_commit not in size_cache` (`lvm.py:496`) and returns `False` without committing B's `-snap`, leaving B's volume dirty so B's next start either runs on stale state or fails, or causing `ThinVolume.start()` on B to see `is_dirty() == False` (`lvm.py:816`) and invoke `_snapshot()` (`lvm.py:782-783`), which executes `lvremove` on `B-snap` and **permanently discards B's uncommitted writes**!
  8. Even without a separate attacker qube, a single qube's `Storage.start()` / `Storage.stop()` runs `ThinVolume.start()`/`stop()` concurrently across `root`, `private`, and `volatile` via `void_coros_maybe()`, so overlapping `reset_cache_coro()` calls happen natively during normal DispVM churn.

### Preconditions and Unverified Assumptions
- **Preconditions under Qubes OS defaults**:
  - Default `lvm_thin` storage pool is in use (Qubes OS 4.3 default).
  - Unprivileged qube has default `default_dispvm` configured (Qubes OS 4.3 default) so `@anyvm -> @dispvm` qrexec services can launch DispVMs.
  - Timing overlap between an attacker-triggered DispVM's `lvm lvs` subprocess and a victim qube's `ThinVolume._commit()` / `start()` / `stop()` / `verify()`.
- **Assumptions not yet verified dynamically**:
  - Exact practical win rate of the `lvs` completion reordering window under real dom0 LVM lock contention (note: LVM itself acquires VG metadata locks inside `lvm`, which can stall an earlier `lvs` process on pipe/stdout scheduling or process exit right after a later `lvs` returns, or an `lvs` can read metadata just before a `lvrename` acquires the VG lock and finish Python JSON parsing/event-loop wakeup after the post-rename `lvs`).
  - Whether any rate-limit on `@anyvm -> @dispvm` creation exists in `qrexec-daemon` (none observed in `qrexec-daemon-common.c:120-199`, though DispVM creation is bounded by dom0 CPU/memory).

### Decisive Verification Observation
- Instrument or run a unit/integration test against `qubes.storage.lvm` where two coroutines run concurrently on distinct `ThinVolume` instances (`vol_victim` in `_commit()` or `stop()` and `vol_attacker` in `start()`/`stop()`): delay Task 1's `init_cache_coro` subprocess return (capturing pre-commit `lvs` output where `vol_victim-snap` exists and `vol_victim` was renamed to `-back`, or where `vol_victim-snap` does not yet exist) so it resolves immediately after `vol_victim`'s `reset_cache_coro()` at `lvm.py:516` (or before `lvm.py:496`).
- **Expected pre-fix failure**:
  - Variant A (stale `t0` without `self.vid` overwrites `size_cache` before `lvm.py:519`): `ThinVolume._commit` raises `AssertionError` at `lvm.py:519`, failing to run `_remove_revisions()` and propagating an unhandled `AssertionError` out of `ThinVolume.stop()`.
  - Variant B (stale `t0` without `self._vid_snap` overwrites `size_cache` before `lvm.py:496`): `ThinVolume._commit` returns `False` without committing `vol_victim-snap`, leaving uncommitted data in `-snap` while `size_cache` claims `is_dirty() == False`; a subsequent `ThinVolume.start()` then deletes `vol_victim-snap` in `_snapshot()` (`lvm.py:782-783`), silently losing the victim's writes.
- **Expected post-fix behavior**: Serializing `reset_cache_coro()` (or tracking a monotonic cache generation so an older `lvs` started before a newer mutation/refresh cannot overwrite `size_cache`, and refreshing under a pool/module lock after LVM mutations) prevents stale `lvs` snapshots from regressing `size_cache`, so both variants succeed with intact committed data.

### Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - No QSB, advisory, open/closed issue, or PR mentions `init_cache_coro`, `reset_cache_coro`, or the global `size_cache` stale-overwrite concurrency race in `qubes/storage/lvm.py`.
  - Status: **New**.

### Comparison Against `r44`
- Checked `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/storage/lvm.py`:
  - **Same vulnerable code is present in `r44`.** The diff between `r43` and `r44` only changes `ThinVolume.resize` (`extend` -> `resize` / `lvresize` and removing the shrink check) and removes `pool_exists()`. `init_cache_coro` (`lvm.py:318-335`), `ThinVolume._commit` (`lvm.py:473-523`), and `reset_cache_coro` (`lvm.py:1011-1013` in `r44`) are identical.

### Cross-Repo Variant Check (`qubesidx.py`)
- Ran `qubesidx.py similar` on `init_cache_coro` and `ThinVolume._commit`, and `qubesidx.py query --tree r43 "async subprocess global cache reset overwrite stale race storage volume"`:
  - `qubes-core-admin/qubes/storage/lvm.py:reset_cache_coro:1019` (chunk `Q43-D-0069`) — direct partner function performing the unsynchronized global assignment `qubes.storage.lvm.size_cache = await init_cache_coro()`.
  - `qubes-core-admin/qubes/storage/lvm.py:init_cache:298` / `reset_cache:1014` / `refresh_cache:1024` — synchronous `lvs` refresh; cannot interleave with itself, but an async `reset_cache_coro()` started before a synchronous `refresh_cache()` can still finish afterward and overwrite the newer synchronous snapshot.
  - `qubes-core-admin/qubes/storage/zfs.py:ZFSAccessor.set_volume_dirty_async:1478` — checked; unlike `lvm.py`, `zfs.py` protects its cache properly with `async with self._cache.locked():` (`zfs.py:1490`) around invalidation, async ZFS property mutation, and cache update.
  - `qubes-core-admin/qubes/storage/reflink.py:ReflinkVolume._update_precache:180` — checked; filesystem-backed per-volume precache files, no global cache dict.
  - `qubes-core-admin/qubes/storage/file.py:FileVolume.commit:393` — checked; filesystem-backed, no global cache dict.

### Confidence
- **Medium** — The unsynchronized global `size_cache` overwrite across `await` boundaries is unambiguous in the source code and causes real assertion failures (`lvm.py:519`) and silent state/data-loss hazards (`lvm.py:496`, `lvm.py:816` -> `782`), and unprivileged qubes can trigger concurrent `reset_cache_coro()` calls under default `@anyvm -> @dispvm` policy. Confidence is `medium` rather than `high` because exploiting the timing window reliably from an unprivileged guest against a *specific* victim qube's shutdown/commit requires winning a tight `lvm lvs` scheduling race in dom0 (no direct guest control over `lvs` pause duration beyond creating LVM/CPU load).
