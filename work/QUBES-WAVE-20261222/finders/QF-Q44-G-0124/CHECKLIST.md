# Bug-Class Sweep Checklist: Q44-G-0124 (`qubes-core-admin/qubes/storage/zfs.py:1-891`)

## (a) C memory & integer safety
- **Checked:** Pure Python module (`qubes/storage/zfs.py:1-891`); no C buffers, pointers, or native bindings. Checked numeric coercions and arithmetic:
  - `timestamp_to_revision` (`zfs.py:132-143`): `float(timestamp)` formats with `%.6f`; callers pass `time.time()`.
  - `timestamp_from_revision` (`zfs.py:160-169`): `float(fsname.split("@")[-1].split(":")[-1])` operates on dom0 ZFS snapshot names starting with `qubes:`. Malformed dom0-manual snapshot names could raise `ValueError`, but guests cannot create dom0 snapshots.
  - `ZFSPool.__init__` (`zfs.py:530`): `self.revisions_to_keep = int(self.revisions_to_keep)`. Negative values are tolerated by `int()` (and `admin.pool.Set.revisions_to_keep` allows `-1`), and `ZFSVolume._create_revision` (`zfs.py:1936`) checks `> 0` while `_purge_old_revisions` (`zfs.py:1909`) clamps with `max(0, self.revisions_to_keep)`.
  - `ZFSPool.usage` (`zfs.py:772-776`): computes `get_pool_size() - get_pool_available()` across two `zpool list` calls; transient pool free-space changes can cause slight accounting jitter, with no security impact.
- **Found:** No memory or integer security defects.

## (b) Shared memory & double-fetch
- **Checked:** No Xen grant rings, vchan rings, X11 SHM, or guest-mapped shared memory in `zfs.py:1-891`. Checked concurrency and caching races in `ZFSPropertyCache` (`zfs.py:805-891`) and `ZFSPool` TTL caches (`zfs.py:748-778`):
  - `ZFSPropertyCache` (`zfs.py:805-834`): the docstring (`zfs.py:817-820`) claims sync callers need no lock because `qubesd` is single-threaded. That assumption is false under `asyncio` when an async coroutine holds `self._cache.locked()` across `await zfs_async(...)` and a concurrent `qubesd` request invokes a synchronous accessor method (`get_volume_snapshots`, `volume_exists`, `get_volume_size`, `get_volume_usage`, `get_volume_creation`). In `ZFSAccessor.snapshot_volume_async` (`zfs.py:1662`) and `rollback_to_snapshot_async` (`zfs.py:1683`) (outside this chunk), invalidation occurs before `await zfs_async(...)` without re-invalidating afterwards, so a concurrent sync read can re-populate stale pre-operation cache entries. Under Qubes OS defaults, `admin.vm.volume.Revert` is denied to non-dom0 qubes, and `_mark_clean` (`zfs.py:1928-1932`) deletes previous clean snapshots via `remove_volume_async` which invalidates `"snapshots"` after `zfs_async`, so no cross-boundary default exploit was found. Recorded as a dom0 concurrency/reliability bug.
  - `ZFSPropertyCache.invalidate_recursively` (`zfs.py:878-891`) + `dataset_in_root` (`zfs.py:118-129`): `dataset_in_root("a/b@snap", "a/b")` returns `False` because `"a/b@snap/"` does not start with `"a/b/"`. Verified all `self._cache.set(...)` sites across `zfs.py` (lines 1017-1771): `ZFSAccessor` only inserts `Volume` keys (never `VolumeSnapshot` keys), so this bug is currently latent.
- **Found:** No cross-boundary shared-memory or TOCTOU security defects; two dom0 cache reliability defects noted above.

## (c) Path, filename & filesystem safety
- **Checked:**
  - `ZVOL_DIR = "/dev/zvol"` (`zfs.py:42`), `fail_unless_exists_async` (`zfs.py:73-77`), `wait_for_device_async` (`zfs.py:108-115`), `Vid.make` (`zfs.py:379-381`), `Volume.make` (`zfs.py:385-388`), `VolumeSnapshot.make` (`zfs.py:405-409`), `dataset_in_root` (`zfs.py:118-129`), `ZFSPool.init_volume` (`zfs.py:570-611`).
  - `vm_name` reaching `Vid.make` via `admin.vm.Create*`/`CreateInPool*` (including `@tag:backup-restore-mgmt` in `85-admin-backup-restore.policy`) is strictly validated by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-98`) to `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` (<= 31 chars; cannot start with `.`, `-`, `_`, or digit; cannot contain `/`, `@`, `#`, whitespace, or `..` path components). Volume names are restricted to fixed names (`root`, `private`, `volatile`, `kernel`, `admin.py:1666`).
  - `dataset_in_root` (`zfs.py:118-129`) does not normalize `..` or trailing `/`, and `Volume.make`/`VolumeSnapshot.make` use `assert` (`zfs.py:387,407-408`) which is stripped under `python -O`; however, ZFS dataset creation rejects `..` components and trailing `/`, and VM/volume names cannot contain `/` or `@`.
  - **Dom0 device/partition exposure (`ZFSPool.__init_container`, `zfs.py:613-653`):** Creating a new container (`zfs.py:638-653`) sets `mountpoint=none`, `volmode=dev`, and `org.qubes-os:part-of-qvm-pool=true`. However, if `self.container` already exists and already has `org.qubes-os:part-of-qvm-pool == "true"` (locally or inherited, or on subsequent `qubesd` `setup_pools()` runs after `volmode` changes), `zfs.py:623` skips `zfs set` and fails to enforce `volmode=dev`; adopting an existing dataset also never sets `snapdev=hidden` or `mountpoint=none`. Because `ZFSAccessor.create_volume_async` (`zfs.py:1394-1401`) and `clone_snapshot_to_volume_async` (`zfs.py:1320-1324`) rely solely on container inheritance for `volmode=dev` and `org.qubes-os:part-of-qvm-pool`, a container left at `volmode=full`/`default` exposes guest-written zvol partitions (`/dev/zdXp1..9`) to dom0 kernel and udev. Recorded as **LEAD Q44-G-0124-01** (low confidence, opt-in non-default dataset prep, duplicate of `exp-u49` Finding 04).
- **Found:** 1 low-confidence lead (`ZFSPool.__init_container`, `zfs.py:613-653`, duplicate of `exp-u49` Finding 04).

## (d) Protocol framing & escaping
- **Checked:**
  - `ZFSPool.__init_container` (`zfs.py:622`): splits `zfs list -H -o name,org.qubes-os:part-of-qvm-pool` output on `\t`; ZFS rejects tabs/newlines in dataset names.
  - `ZFSPool.config` (`zfs.py:557-568`): serialized as `prop=val\n` in `admin.pool.Info` (`admin.py:944-949`); `admin.pool.Add` splits payload with `splitlines()` (`admin.py:990-992`) so `container` cannot inject newlines.
  - `_process_zfs_output` (`zfs.py:340-375`): decodes stdout/stderr as UTF-8 (`stderr.decode()`, `stdout.decode()`) and logs commands using `shlex.quote`. Matches English ZFS error suffixes (`"dataset is busy"`, `"has dependent clones"`, `"dataset does not exist"`).
- **Found:** No protocol framing or escaping security defects.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - `duplicate_disk` (`zfs.py:172-211`): uses `asyncio.create_subprocess_exec(*thecmd)` without shell, passes `--` to `ionice -c3`, and passes paths via `if=<inpath>` and `of=<outpath>` to `dd` (blocking leading-`-` option injection). Target `outpath` is always a freshly created empty zvol from `_copy_into_volume_2phase` (`zfs.py:2186-2201`).
  - `zfs` (`zfs.py:264-296`), `zfs_async` (`zfs.py:299-324`), `_generate_zfs_command` (`zfs.py:327-337`): use `subprocess.run` / `create_subprocess_exec` with argv lists (`stdin=DEVNULL`, `close_fds=True`, no shell). `_zpool` is selected only when `cmd[0] == "zpool"` (hardcoded internal callers `get_pool_available`/`get_pool_size`).
  - Unqualified executable names (`_sudo, _dd, _zfs, _zpool, _ionice`, `zfs.py:70`) rely on dom0 `qubesd`'s `PATH` (dom0 runs as root under `linux/systemd/qubesd.service`).
  - Dict-unpacking bug at `_generate_zfs_command` (`zfs.py:336`): `{"LC_ALL": "C.UTF-8", **os.environ}` allows a pre-existing `os.environ["LC_ALL"]` to override `"C.UTF-8"` (breaks English error string matching in `_process_zfs_output` if dom0 sets a non-English `LC_ALL`, though `qubesd.service` sets `Environment=LC_ALL=C.UTF-8`; dom0-only reliability bug).
  - Unvalidated `self.container` in `ZFSPool.__init__` (`zfs.py:528`) passed without `--` to `zfs list`/`set`/`create`/`destroy`/`inherit` (`zfs.py:615-731`): `admin.pool.Add` (`admin.py:984-1056`) does not validate `container`, so a caller with `admin.pool.Add` could pass a leading-`-` string as `container`. However, under Qubes OS defaults `admin.pool.Add` uses `include/admin-global-rwx` (empty/deny for all non-dom0 qubes), and single-argv ZFS flag parsing cannot execute arbitrary commands or exceed privileges already granted by `admin.pool.Add`. Noted as defense-in-depth hardening only.
- **Found:** No cross-boundary command or option injection defects under Qubes OS defaults.

## (f) Policy, authorization & state machine
- **Checked:**
  - Inspected `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `91-admin-default-deny.policy`, and `include/admin-{global,local}-{ro,rwx}`.
  - Under Qubes OS defaults, `include/admin-global-{ro,rwx}` and `include/admin-local-{ro,rwx}` are empty (deny all). The only default non-dom0 caller reaching ZFS storage paths is `@tag:backup-restore-mgmt` (paranoid backup restore DispVM) via `admin.vm.Create*`, `admin.vm.CreateInPool*`, `admin.vm.volume.{Import,ImportWithSize,Info,List,Set.revisions_to_keep}` against `@tag:backup-restore-in-progress` targets.
  - `ZFSPool.init_volume` (`zfs.py:570-611`): properly passes `ephemeral=cfg.get("ephemeral")` (`None` when unset) so `qubes.storage.Volume.ephemeral` (`storage/__init__.py:190-199`) inherits `self.pool.ephemeral_volatile` for volatile volumes. Line 608 passes `snap_on_start_forensics=cfg.get("snap_on_start_forensics", False)`, ignoring pool-level `self.snap_on_start_forensics` (known functional bug from `exp-u49` Finding 04; no security impact).
  - `ZFSPool.get_volume` (`zfs.py:733-739`): returns unconfigured `ZFSVolume("unconfigured", self, vid)` on cache miss rather than raising `KeyError` (same pattern as `ThinPool.get_volume` in `lvm.py:160-172`), causing `VolumesCollection.__contains__` (`storage/__init__.py:979-986`) to return `True` even after deletion; subsequent disk operations still fail with `DatasetDoesNotExist` unless recreated.
  - `ZFSPool.destroy` (`zfs.py:660-731`): unreachable in `r44` runtime because `qubes/app.py:remove_pool` (`1807-1834`) never calls `pool.destroy()` (only `CallbackPool.destroy()` at `callback.py:389` wraps it, also uncalled outside unit tests). Contains a latent state-machine defect: for a root-pool container (`"/" not in self.container`) with default `DESTROY_ROOT_POOLS = False` (`zfs.py:54`), child qube zvols are retained while lines 719-731 unconditionally execute `zfs inherit volmode` and `zfs inherit org.qubes-os:part-of-qvm-pool`, stripping both dom0-isolation protections from surviving untrusted volumes (already documented in `exp-u49` Finding 04).
- **Found:** `ZFSPool.__init_container` adoption gap (Lead 01); latent unreachable defect in `ZFSPool.destroy`; non-security functional bug in `ZFSPool.init_volume:608`.

## (g) Network & firewall
- **Checked:** `qubes/storage/zfs.py:1-891` is a local dom0 ZFS storage pool driver; contains no networking, routing, nftables/iptables, DNS, or proxy logic.
- **Found:** Not applicable / clean.

## (h) Error paths & resource exhaustion
- **Checked:**
  - `retry_async` (`zfs.py:90-105`) and `wait_for_device_async` (`zfs.py:108-115`): bounded retries (1000 x 0.01s = 10s; 20 x 0.25s = 5s for `DatasetBusy`) with non-blocking `asyncio.sleep`.
  - `_enoent_is_spe` (`zfs.py:253-261`) and `_process_zfs_output` (`zfs.py:340-375`): map missing binaries and non-zero exits cleanly to `StoragePoolException` subclasses without leaking FDs (`close_fds=True`, `stdin=DEVNULL`).
  - `ZFSPool.__init_container` (`zfs.py:636`): catches broad `StoragePoolException` rather than `DatasetDoesNotExist`, attempting `zfs create -p` on transient list errors (harmlessly fails again with `StoragePoolException`).
  - `ZFSPool.size` (`zfs.py:748-761`) and `ZFSPool.usage` (`zfs.py:763-778`): synchronous `zpool list` calls are rate-limited by a 30s TTL cache and only reachable via `admin.pool.Info` (denied by default to non-dom0 qubes).
  - `ZFSPool.init_volume` (`zfs.py:610`): caches volume objects in `_volume_objects_cache` and cleans them up via `notify_volume_deleted` (`zfs.py:741-742`) on `ZFSVolume.remove` (`zfs.py:2320`).
- **Found:** No untrusted-qube-triggerable resource exhaustion or error-path security defects.

## (i) Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-078` (`qubes-secpack/QSBs/qsb-078-2022.txt`): Linux PV driver issues and dom0 LVM/device-probing isolation; motivates `volmode=dev` and `org.qubes-os:part-of-qvm-pool` udev ignore isolation on ZFS volumes.
  - `ADV:42-MEDIUM-...` (`qubes-core-admin#1009`): checked `revert()` revision validation in `lvm.py` and `zfs.py` (in `ZFSVolume.revert` at `zfs.py:2818`, outside chunk lines 1-891).
  - `ADV:76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools` / `QubesOS/qubes-issues#11424` / `QubesOS/qubes-zfs#5`: `zpool import -a` in dom0 importing/mounting ZFS pools written by qubes into their volumes (OpenZFS / `qubes-zfs` import search, outside `zfs.py`).
  - `AUDIT:exp-u49-2026-12-14` (`tracker/docs/audits/exp-u49-2026-12-14.md`) and `tracker/proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/README.md`: **Finding 04** already identified and verified the exact `ZFSPool.__init_container` adopted-dataset `volmode=full`/`mountpoint`/`snapdev` gaps, the `ZFSPool.init_volume:608` `snap_on_start_forensics` bug, and the `ZFSPool.destroy:718-731` root-pool `zfs inherit` hazard (rated `bug:low`, kept in tracker, not yet fixed upstream in `r43` or `r44`).
  - Checked `r43` vs `r44`: lines 1-891 of `qubes-core-admin/qubes/storage/zfs.py` are byte-for-byte identical between `r43` and `r44` (the only r43->r44 deltas in `zfs.py` are in lines 1428-2735 for volume shrinking and `asyncio.to_thread`).
- **Found:** Lead `Q44-G-0124-01` is a duplicate of `AUDIT:exp-u49-2026-12-14` Finding 04 (still unfixed in both `r43` and `r44`); no new unreported cross-boundary vulnerabilities were found in lines 1-891.
