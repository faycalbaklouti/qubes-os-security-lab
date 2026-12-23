# Whole-Chunk Bug-Class Checklist — Q43-D-0073

Chunk: `Q43-D-0073` | Tree: `r43` | Class: `R43D` | File: `qubes-core-admin/qubes/storage/zfs.py:1792-2684` (893 lines, 35 functions)

## a. C memory & integer safety
- Checked all 35 functions across `zfs.py:1792-2684`. Pure Python; no C buffers, `ctypes`, `struct`, format strings, or manual memory management.
- Checked integer conversions and bounds:
  - `ZFSAccessor.get_pool_size` (`zfs.py:1793-1808`): `int(zfs(...).strip())` parses numeric byte count from `zpool list -Hp -o size`.
  - `ZFSVolume.__init__` (`zfs.py:1818-1882`): delegates `revisions_to_keep` and `size` integer conversion to `Volume.__init__` (`qubes/storage/__init__.py:141,146`).
  - `ZFSVolume._purge_old_revisions` (`zfs.py:1910`): `num = max(0, self.revisions_to_keep)` avoids negative slice indexing when `revisions_to_keep == -1` (`snapshots_disabled`).
  - `ZFSVolume._create_revision` (`zfs.py:1938`): guards snapshot creation on `self.revisions_to_keep > 0`.
  - `ZFSVolume.import_data` (`zfs.py:2643-2665`): `size` from `admin.vm.volume.ImportWithSize` is validated by `QubesAPIMethod.validate_size` (`qubes/api/__init__.py:249-263`) as a non-negative integer of at most 19 decimal digits before being passed as `str(size)` to `zfs create -p -s -V`.
- Verdict: Clean.

## b. Shared memory & double-fetch / TOCTOU
- No Xen grant rings, vchan rings, X11 SHM, QubesDB, or XenStore reads occur in `zfs.py:1792-2684`.
- Checked asyncio locking and TOCTOU races within `qubesd`:
  - `@qubes.storage.Volume.locked` serializes `remove` (`2321`), `create` (`2329`), `start` (`2376`), `stop` (`2466`), `import_volume` (`2596`), `import_data` (`2643`), and `import_data_end` (`2667`).
  - `export` (`2521-2562`) and `export_end` (`2564-2578`) do not hold `@Volume.locked`; concurrent dom0 backup + VM start/stop/import can race (especially `is_running()` vs `snapshot_volume_async()` at `2537-2544` when `snapshots_disabled=True`), and `_wipe_and_clone_from` (`2026-2053`) locks destination `self._lock` rather than `source._lock`. These are dom0-only concurrency races (not guest-triggered).
  - `import_data` (`2643-2665`) releases `self._lock` while `qubes-rpc/admin.vm.volume.Import` runs `dd`; concurrent `start()`, `import_volume()`, `import_data()`, and `revert()` are blocked by `abort_if_import_in_progress()` (`2633-2641`).
  - **Finding (`LEAD Q43-D-0073-01`)**: `ZFSVolume.start` (`zfs.py:2427-2452`) trusts persistent on-disk `org.qubes:dirty=on` for `snap_on_start` volumes instead of unconditionally resetting from `self.source` (see `FINDINGS.md`).

## c. Path, filename & filesystem safety
- Checked derived dataset name constructors: `exported_volume_name` (`2218-2226`), `importing_volume_name` (`2228-2236`), `tmp_volume_name` (`2238-2246`). All join `self.pool.container`, fixed dot-prefix directory (`.exported`, `.importing`, `.tmp`), and `self.vid.replace("/", "_")`, and call `Volume.make` (`@` forbidden at `387`).
- Checked `/` -> `_` collision potential: `vid` is `{container}/{vm_name}/{volume_name}`; `vm_name` is validated by `qubes.vm.validate_name` (no `/`), and standard Qubes volume names (`root`, `private`, `volatile`, `kernel`) contain no `_`, preventing cross-VM collision.
- Checked `export_end(path)` (`2564-2578`): `suffix = os.path.basename(path)` passed to `exported_volume_name(suffix)` -> `_remove_volume_export_if_exists(suffix)`. Callers are dom0-internal (`qubes/backup.py:426`, cross-pool `import_volume` in `file.py:445`, `lvm.py:627`, `reflink.py:404`, `zfs.py:2075`) passing `export()`'s own return path. Even on crafted input, `os.path.join` does not collapse `..` (rejected by ZFS) and `dataset_in_root` enforces containment inside `self.pool.container`.
- Checked `/dev/zvol` device paths (`2207`, `2562`, `2585`, `2665`): all reside under `self.pool.container` (initialized with `volmode=dev` and `org.qubes-os:part-of-qvm-pool=true` at `644-662`). No `/tmp` temp files or untrusted symlink traversal.
- Verdict: Clean.

## d. Protocol framing & escaping
- Checked `import_data` return path (`2665`): returned to `internal.vm.volume.ImportBegin` (`qubes/api/internal.py:226-239`), which enforces `" " not in path` (`internal.py:227`) before formatting `"{} {}".format(size, path)`.
- Checked `revisions` (`2248-2282`) and `block_device` (`2580-2594`): values derive strictly from dom0 ZFS snapshots and trusted pool/VM metadata.
- Verdict: Clean.

## e. Command & option injection (Shell/C/Python)
- All subprocess calls in this chunk execute without a shell via `zfs()` (`subprocess.run`, `282`), `zfs_async()` (`asyncio.create_subprocess_exec`, `308`), or `duplicate_disk()` (`create_subprocess_exec`, `206`, using `--` after `ionice -c3` and `if=`/`of=` prefixes).
- Checked missing `--` before positional dataset/pool args:
  - `ZFSAccessor.get_pool_size` (`1799-1807`) passes `self.root.split("/")[0]` to `zpool list -Hp -o size` without `--`, but `self.root` comes solely from dom0-configured `ZFSPool.container` (`admin.pool.Add` is `scope="global", write=True` on `dom0`).
  - `ZFSVolume.import_data` (`2659-2664`) passes `str(size)` to `zfs create -p -s -V`; `size` is a validated non-negative integer (`[0-9]+`), so it cannot begin with `-`.
  - All ZFS dataset operations assert `dataset_in_root(..., self.root)` in `ZFSAccessor`.
- Verdict: Clean.

## f. Policy, authorization & state machine
- Traced default RPC policy reachability (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `qubes/api/admin.py`, `qubes/api/internal.py`, `qubes-rpc/admin.vm.volume.Import`):
  - Paranoid-mode backup restore (`@tag:backup-restore-mgmt`) can invoke `admin.vm.volume.Import`, `ImportWithSize`, `Info`, `List`, and `Set.revisions_to_keep` on `@tag:backup-restore-in-progress` VMs.
- **Finding (`LEAD Q43-D-0073-01`)**: `ZFSVolume.start` (`zfs.py:2427-2452`) skips `_wipe_and_clone_from(self.source)` for `snap_on_start` volumes whenever `volume_exists_async` and `is_volume_dirty_async` are both `True`, breaking Qubes OS non-persistence for AppVM `root` and named DispVM `root`+`private` volumes on ZFS after unclean shutdown on late-imported/encrypted ZFS pools or after a `StoragePoolException` in `QubesVM.on_domain_stopped` (`qubesvm.py:1656`).
- Checked read-only enforcement in `ZFSVolume.start` (`2458-2463`): `set_volume_readonly_async(self.volume, not self.rw)` runs unconditionally at the end of `start()` before domain spawn, enforcing `readonly=on` for `rw=False` volumes.
- Checked `ZFSVolume.import_data` (`2643-2665`) omitting `if not self.save_on_stop:` (unlike `file.py:450`, `reflink.py:380`, `lvm.py:366`): traced `@tag:backup-restore-mgmt` importing into a restored AppVM's `root` or `volatile`; `org.qubes:dirty` stays unset (`False`), so `start()` still wipes and re-clones from template. Non-security discrepancy.
- Checked `ZFSVolume.import_data_end` (`2667-2684`) omitting an existence check on `self.importing_volume_name` before `_remove_volume_if_exists()` (`2674`) and omitting rollback of `newvol` on failure (unlike `lvm.py:667-676`): unreachable via qrexec because `internal.vm.volume.ImportEnd` is restricted to `/var/run/qubesd.internal.sock` and `qubes-rpc/admin.vm.volume.Import` exits on `ImportBegin` error. Dom0-internal reliability hazard only.
- Checked `ZFSVolume.stop` (`2506-2515`): when `snap_on_start_forensics=True`, `set_volume_dirty_async(self.volume, False)` is called without checking `volume_exists_async`, raising `DatasetDoesNotExist` on uncreated volumes; also `ZFSPool.init_volume` (`608`) does not inherit `self.snap_on_start_forensics` and `ZFSVolume.__init__` (`1871`) does not boolify it. Dom0-only functional bugs.
- Checked `zfs promote` triggered indirectly via `_remove_volume_if_exists` -> `ZFSAccessor.remove_volume_retried_async` (`1205-1299`, outside this chunk): promoting a dependent clone transfers older snapshots onto the promoted clone, but guests cannot access dom0 ZFS snapshots or `admin.vm.volume.Revert` under Qubes OS defaults.

## g. Network & firewall
- Not applicable: `qubes-core-admin/qubes/storage/zfs.py:1792-2684` contains no network, routing, firewall, DNS, or proxy code.

## h. Error paths & resource exhaustion
- Checked `_wipe_and_clone_from` (`2026-2054`) and `export` (`2537-2561`): temporary clean snapshots created when `snapshots_disabled=True` are not cleaned in a `finally` block if cloning fails (dom0 error-path leak).
- Checked `_make_tmp_commit_rollback.finish` (`2119-2131`), `_clone_volume_2phase` (`2163-2168`), and `_copy_into_volume_2phase` (`2206-2211`): if `_remove_volume_if_exists` succeeds and `rename_volume_async` fails, `except Exception:` deletes `.tmp` after deleting `self.volume`; `asyncio.CancelledError` (`BaseException`) bypasses `except Exception:`. Dom0 error-path reliability issues only.
- Checked `remove` (`2321-2327`) and `export_end` (`2575-2578`): empty VM parent dataset (known issue `#9855`) and empty `.exported/<vid>` parent dataset are left behind (40 KB metadata each; non-security).
- Checked DoS / subprocess amplification: `ZFSAccessor.get_pool_size` is cached 30s by `ZFSPool.size`/`usage` (`754-775`); `ZFSVolume.usage` is cached 30s by `ZFSAccessor.get_volume_usage` (`1713-1737`); `import_data` creates sparse (`-s`) zvols and `admin.vm.volume.Import` removes `.importing` on any failure/EOF.
- Verdict: Clean (no guest-triggerable cross-boundary resource exhaustion).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-078` (LVM scanning guest volumes) and `ADV:76` / `AUDIT:exp-u49` / `QubesOS/qubes-issues#11424` / `QubesOS/qubes-zfs#5` (`zpool import -a` mounting guest-written ZFS pools): distinct from `ZFSVolume.start` dirty-reset bypass.
  - `ADV:42` (`revert()` revision validation in `lvm.py`/`zfs.py`): `ZFSVolume.revert` is at `2845-2878`, outside this chunk.
  - `IF7` / `#9855` (`ZFSVolume.remove` leaking empty parent datasets for DispVMs): already known and patched in tracker; non-security.
  - `LEAD Q43-D-0073-01` (`ZFSVolume.start` failing to wipe dirty `snap_on_start` volumes) is **new** — not present in `history.tsv` or `ref/tracker/`.
