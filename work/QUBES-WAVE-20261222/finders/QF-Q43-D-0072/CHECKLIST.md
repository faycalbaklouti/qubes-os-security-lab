# Bug-Class Sweep Checklist: Q43-D-0072

Target: `qubes-core-admin/qubes/storage/zfs.py:892-1791` (tree `r43`, class `R43D`, 900 lines, 36 functions in `ZFSAccessor`).

## a. C memory & integer safety
- **Scope**: Pure Python module (`qubes/storage/zfs.py`); no C buffers, pointer arithmetic, format strings, or manual memory management.
- **Integer parsing & validation checked**:
  - `volume_exists_async` (`zfs.py:1049`) and `volume_exists` (`zfs.py:1113`): `int(row["creation"])` guarded by `!= "-"`.
  - `create_volume_async` (`zfs.py:1393`) and `resize_volume_async` (`zfs.py:1440`): `size` is an `int` validated upstream by `validate_size()` (`qubes/api/__init__.py:249-263`, ASCII digits only, <= 19 decimal digits, `allow_negative=False` for `Resize` and `ImportWithSize`) and checked non-shrinking in `ZFSVolume.resize` (`zfs.py:2727`).
  - `get_volume_size` (`zfs.py:1459`), `get_volume_size_async` (`zfs.py:1474`), `get_volume_snapshots` (`zfs.py:1577`), `_get_volume_snapshots_async_nl` (`zfs.py:1641`), `get_volume_usage` (`zfs.py:1730`), `get_volume_creation` (`zfs.py:1755`), `get_volume_creation_async` (`zfs.py:1772`), `get_pool_available` (`zfs.py:1781`): integer conversions parse `zfs -Hp` / `zpool -Hp` exact numeric output from dom0 ZFS.
- **Findings**: None.

## b. Shared memory & double-fetch (TOCTOU / concurrency)
- **Checked**:
  - `ZFSPropertyCache` (`zfs.py:805-891`) uses an `asyncio.Lock` (`self._cache.locked()`).
  - All 6 synchronous read methods in `ZFSAccessor` (`volume_exists:1092`, `get_volume_size:1455`, `is_volume_dirty:1508`, `get_volume_snapshots:1551`, `get_volume_usage:1712`, `get_volume_creation:1751`) bypass the lock with `with contextlib.nullcontext():`, relying on the false assumption that *"async code cannot run concurrently with sync code"* in `qubesd`. In `asyncio`, any sync call invoked by another coroutine executes while an async holder of `self._cache.locked()` is suspended at `await zfs_async(...)` or `await wait_for_device_async(...)`.
  - Checked every async mutator for post-await cache overwrite/invalidation:
    - `_remove_volume_async_nl` (`1172-1177`), `_remove_with_promote_async` (`1266-1268`), `clone_snapshot_to_volume_async` (`1324-1325`), `rename_volume_async` (`1345-1350`), `rename_snapshot_async` (`1368-1369`, unreachable), `create_volume_async` (`1398-1404`), `set_volume_readonly_async` (`1419-1422`), `resize_volume_async` (`1439-1441`), `set_volume_dirty_async` (`1491-1494`): all overwrite or invalidate cache entries AFTER `await zfs_async(...)`, so sync reads during `await` do not permanently poison the cache.
    - **`snapshot_volume_async` (`zfs.py:1652-1669`)** and **`rollback_to_snapshot_async` (`zfs.py:1671-1691`)**: both invalidate `self._cache` ONLY BEFORE `await zfs_async(...)` (`zfs.py:1664`, `1685`) and NEVER re-invalidate after completion!
- **Findings**: **LEAD Q43-D-0072-02** (`snapshot_volume_async`, `rollback_to_snapshot_async`, and `get_volume_snapshots` / sync `nullcontext()` getters permanently poison `self._cache` when raced across `await zfs_async`).

## c. Path, filename & filesystem safety
- **Checked**:
  - `dataset_in_root(dataset, root)` (`zfs.py:118-130`): `dataset == root or (dataset + "/").startswith(root + "/")`. Enforced via `assert` in `volume_exists_async:1027`, `volume_exists:1091`, `_remove_volume_async_nl:1167`, `get_snapshot_clones_async:1195`, `clone_snapshot_to_volume_async:1318`, `rename_volume_async:1343`, `rename_snapshot_async:1365`, `create_volume_async:1391`, `set_volume_readonly_async:1417`, `resize_volume_async:1437`, `get_volume_size:1454`, `get_volume_size_async:1469`, `set_volume_dirty_async:1489`, `is_volume_dirty:1507`, `is_volume_dirty_async:1527`, `_get_volume_snapshots_async_nl:1613`, `snapshot_volume_async:1662`, `rollback_to_snapshot_async:1683`, `get_volume_usage:1711`, `get_volume_creation:1750`, `get_volume_creation_async:1767`.
  - Gaps noted: `get_volume_snapshots` (`zfs.py:1537`) omits `assert dataset_in_root(volume, self.root)`; `_remove_with_promote_async` (`zfs.py:1266`) does not check `dataset_in_root(clone, self.root)` before `zfs promote clone`; `clone_snapshot_to_volume_async` (`zfs.py:1318`) and `rename_volume_async` (`zfs.py:1343`) assert containment on `dest` only (callers only supply pool-local `source`).
  - `os.path.join(ZVOL_DIR, dest/volume)` (`zfs.py:1326`, `1351`, `1405`): `ZVOL_DIR = "/dev/zvol"`, dataset names combine dom0 `container` + validated VM name (`qubes/vm/__init__.py:44-90`, regex `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, max 31 chars, no `/` or leading `.`) + fixed volume names (`root`/`private`/`volatile`/`kernel`) or internal prefixes (`.tmp`, `.importing`, `.exported`). ZFS also rejects leading `/` and `..` before `os.path.join` runs.
  - `volmode` inheritance in `create_volume_async` (`zfs.py:1393-1401`) relies on container properties (already audited in `exp-u49` Finding 04, `bug:low`).
- **Findings**: No path traversal or symlink escape found in chunk.

## d. Protocol framing & escaping
- **Checked**:
  - Tab-delimited parsing of `zfs list -Hp` output in `_get_prop_table_async` (`zfs.py:926-935`), `_get_prop_table` (`zfs.py:969-978`), `get_volume_snapshots` (`zfs.py:1555-1584`), `_get_volume_snapshots_async_nl` (`zfs.py:1618-1648`).
  - Missing `-t filesystem,volume` in `volume_exists_async` (`zfs.py:1042`), `volume_exists` (`zfs.py:1106`), and `get_volume_usage` (`zfs.py:1722`): if a dom0 administrator sets `zpool set listsnapshots=on`, `zfs list -Hp -r` emits snapshot rows (`dataset@snap`) and `Volume.make()` (`zfs.py:387`) raises an uncaught `AssertionError`. Dom0-admin-config reliability bug only (no untrusted guest can set zpool `listsnapshots=on`).
  - `get_snapshot_clones_async` (`zfs.py:1203`): splits `clones` property on `,`; OpenZFS forbids commas in dataset names.
- **Findings**: Dom0-only reliability bug with `listsnapshots=on`; no cross-boundary framing/escaping flaw.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - Every command in `ZFSAccessor` executes via `zfs()` (`subprocess.run`, `zfs.py:282`) or `zfs_async()` (`asyncio.create_subprocess_exec`, `zfs.py:310`) with an argument list (`shell=False`, `LC_ALL=C.UTF-8`). No shell, `eval`, or `popen`.
  - Checked all 14 `zfs`/`zpool` invocation sites (`zfs.py:922, 965, 1006, 1172, 1266, 1324, 1345, 1368, 1398, 1557, 1620, 1665, 1686, 1782`). None pass `--` before dataset/pool arguments, and `admin.pool.Add` (`qubes/api/admin.py:777-801`) does not validate `container`, so a `-`-prefixed `container` would be parsed as a flag by `zfs`/`zpool`. However, `admin.pool.Add` is `scope="global", write=True` (dom0-only under Qubes OS defaults, `90-admin-default.policy`), and all VM/volume/snapshot names are appended after `self.root` (`<container>/<vm>/<vol>`), so untrusted callers cannot produce a leading `-` argument.
  - `_set_prop_async` (`zfs.py:1006`): `propname` is always a hardcoded literal (`readonly`, `volsize`, `org.qubes:dirty`) and `propval` is `"on"`, `"off"`, or `str(int)`.
  - `clone_snapshot_to_volume_async` (`zfs.py:1321-1322`) and `create_volume_async` (`zfs.py:1395-1396`): `dataset_options` is always `NO_AUTO_SNAPSHOT` or `DEF_AUTO_SNAPSHOT` (`zfs.py:67-68`).
- **Findings**: No exploitable command or option injection under Qubes OS defaults.

## f. Policy, authorization & state machine
- **Checked**:
  - Traced all Admin API policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `90-default.policy`) and handlers (`qubes/api/admin.py:373-599, 665-850`; `qubes/api/internal.py:190-273`).
  - Untrusted guest reachability under Qubes defaults:
    1. `@anyvm` -> `qubes.StartApp * @anyvm @dispvm allow` -> DispVM volume `start`/`stop`/`remove` (`get_volume_snapshots`, `clone_snapshot_to_volume_async`, `create_volume_async`, `rename_volume_async`, `remove_volume_retried_async`, `set_volume_dirty_async`, `set_volume_readonly_async`).
    2. `@tag:backup-restore-mgmt` (paranoid backup restore) -> `admin.vm.volume.Import`, `ImportWithSize`, `Info`, `List`, `Set.revisions_to_keep` on `@tag:backup-restore-in-progress` VMs.
    3. Delegated `GuiVM` / `MgmtVM` with `admin-local-rwx` on a subset of qubes -> `admin.vm.volume.ListSnapshots`, `Revert`, `Info`, `Resize`, `Clear`, `CloneFrom`/`CloneTo`.
  - **Checked `remove_volume_retried_async._remove_with_promote_async` (`zfs.py:1210-1282`)**:
    When a volume `volA` is removed (`qvm-remove`), cleared (`admin.vm.volume.Clear`), or overwritten (`admin.vm.volume.Import` / `import_volume`) while a dependent clone `volB` exists (from `qvm-clone` / `CloneTo` or AppVM/DispVM clone), `zfs promote volB` (`zfs.py:1266`) moves ALL snapshots of `volA` prior to and including the clone's origin — **including `volA`'s uncloned historical `@qubes:*` revision snapshots** — onto `volB`! Because `_remove_with_promote_async` neither destroys uncloned snapshots before promotion nor strips promoted revisions, `volA`'s pre-sanitization revisions survive deletion and appear in `volB.revisions` (`admin.vm.volume.ListSnapshots` / `admin.vm.volume.Revert`).
  - **Checked `rollback_to_snapshot_async` (`zfs.py:1671-1691`)**: uses `zfs rollback -r` (not `-R`), so it will not destroy dependent clones of other VMs; `admin.vm.volume.Revert` (`qubes/api/admin.py:450-452`) enforces `untrusted_revision in volume.revisions`.
- **Findings**: **LEAD Q43-D-0072-01** (`_remove_with_promote_async` transfers deleted/cleared source volume's historical `@qubes:*` revisions onto clone VM via `zfs promote`).

## g. Network & firewall
- **Scope**: Not applicable — `qubes/storage/zfs.py` performs local dom0 ZFS storage operations only, with no network sockets, netfilter/nftables rules, DNS, or proxy logic.
- **Findings**: None.

## h. Error paths & resource exhaustion
- **Checked**:
  - `remove_volume_retried_async` (`zfs.py:1289-1299`) holds the pool-wide `self._cache.locked()` across `retry_async(..., DatasetBusy, 20, 0.25)` (max 5s); `clone_snapshot_to_volume_async` (`1319-1327`), `rename_volume_async` (`1344-1352`), and `create_volume_async` (`1392-1406`) hold it across `wait_for_device_async` (max 10s). Wait times are bounded and not arbitrarily extendable by a guest (Xen/libvirt detaches `xen-blkback` before `ZFSVolume.stop()` runs, and dom0 udev creates `/dev/zvol/...` independently of guest behavior).
  - `remove_volume_retried_async._remove_with_promote_async` (`zfs.py:1238`): calls `_get_volume_snapshots_async_nl(volume_or_snapshot)` without `-r`; if invoked on a parent export container (`tank/qubes/.exported/<vid>`) whose child export zvol was previously promoted and has clones, `_get_volume_snapshots_async_nl` returns `[]` and removal fails with `DatasetHasDependentClones` (dom0-only edge-case reliability bug).
  - `get_volume_usage` (`zfs.py:1713-1737`): uses wall-clock `time.time()` (not `time.monotonic()`), so backward clock jumps extend the 30s cache window; also returns `None` (violating `-> int`) and re-runs recursive `zfs list` on every call if `volume` is absent from `usage_by_dataset`.
  - `volume_exists_async` (`zfs.py:1039`) and `volume_exists` (`zfs.py:1103`): query `"volsize"` during recursive initialization but discard it without caching (minor inefficiency).
  - Dead/unreferenced methods: `rename_snapshot_async` (`1354-1369`), `get_volume_size_async` (`1463-1476`), `get_volume_creation_async` (`1759-1774`).
  - `snapshot_volume_async` (`1664-1668`) + `get_volume_snapshots` (`1551-1585`) under `snapshots_disabled` (`revisions_to_keep == -1`): cache-poisoning race causes persistent DoS of DispVM/AppVM launches from the source volume (covered under **LEAD Q43-D-0072-02**).
- **Findings**: Persistent DoS path under `snapshots_disabled` captured in **LEAD Q43-D-0072-02**; remaining items are non-security dom0 reliability/efficiency defects.

## i. Historical QSB & duplicate check
- **Searched**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `proofs/`).
- **Prior ZFS items found**:
  - `ADV:76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools` / `QubesOS/qubes-issues#11424` / `QubesOS/qubes-zfs#5`: `zpool import -a` importing a ZFS pool written inside a qube's zvol (OpenZFS import search, unrelated to `ZFSAccessor`).
  - `AUDIT:exp-u49-2026-12-14` (`tracker/docs/audits/exp-u49-2026-12-14.md`): covered `zpool import` (#02), udev zvol helper fail-open (#01), LVM devices-file off (#03), `ZFSPool.__init_container` preserving existing dataset `mountpoint`/`volmode=full` + `snapdev` + `snap_on_start_forensics` + root-pool `destroy()` (#04, all outside `Q43-D-0072`), and systemd ordering cycle (#05).
  - `ADV:42-MEDIUM-...`: `qubes/storage/zfs.py` listed among storage drivers, issue was PCI boolean truthiness and backup device modes, unrelated to `ZFSAccessor`.
- **Duplicate check for new leads**: Zero hits in `history.tsv` or `ref/tracker/` for `promote` in ZFS storage, `nullcontext`, `snapshot_volume_async`, `rollback_to_snapshot_async`, `ZFSPropertyCache`, or `ZFSAccessor`. Both leads (`Q43-D-0072-01` and `Q43-D-0072-02`) are **new**.
