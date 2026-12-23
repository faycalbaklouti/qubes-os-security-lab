# Whole-Chunk Security Checklist — Q43-D-0071

Chunk: `qubes-core-admin/qubes/storage/zfs.py:1-891` (`tree r43`, `class R43D`, 43 functions, 891 lines).
Comparison check: lines 1-891 of `qubes-core-admin/qubes/storage/zfs.py` are byte-identical between `r43` and `r44` (the r43-vs-r44 delta begins at line 1428).

## a. C memory & integer safety
- **Checked:** Pure Python module (no C code, `ctypes`, `cffi`, or native extensions). Checked all numeric conversions and arithmetic in the chunk: `timestamp_to_revision` (`zfs.py:143`, `float(timestamp)`), `timestamp_from_revision` (`zfs.py:169`, `float(...)`), `retry_async` (`zfs.py:98-103`, `counter = counter - 1; if counter < 1: raise`), `ZFSPool.__init__` (`zfs.py:529`, `int(self.revisions_to_keep)`), and `ZFSPool.size`/`usage` (`zfs.py:756-778`, timestamp addition and size subtraction).
- **Found:** Clean. No memory corruption, integer overflow/truncation, or attacker-controlled allocation sizes exist in this chunk. Upstream callers passing sizes (`admin.vm.volume.Resize`, `admin.vm.volume.ImportWithSize`, `admin.pool.Set.revisions_to_keep`) validate decimal ASCII digits bounded to 19 digits via `QubesAPI.validate_size` (`qubes/api/__init__.py:249-263`).

## b. Shared memory & double-fetch
- **Checked:** No Xen grant rings, vchan shared memory, X11 SHM, or QubesDB/XenStore reads exist in `zfs.py:1-891`. Checked async/sync concurrency and time-of-check/time-of-use behavior in:
  - `fail_unless_exists_async` (`zfs.py:73-77`) and `wait_for_device_async` (`zfs.py:108-115`): polls `os.path.exists(devpath)` under dom0-root-owned `/dev/zvol`.
  - `ZFSPool.size` (`zfs.py:748-761`) and `ZFSPool.usage` (`zfs.py:763-778`): 30-second wall-clock (`time.time()`) caching.
  - `ZFSPropertyCache` (`zfs.py:805-891`): async lock `self.__lock` (`zfs.py:828,830-834`) versus sync callers in `ZFSAccessor` (`zfs.py:1080-1758`).
- **Found:** No cross-boundary shared-memory or TOCTOU vulnerability. Reliability/concurrency bug noted in `ZFSPropertyCache` (`zfs.py:819-821`): the docstring assumes sync callers do not need `self.__lock` because `qubesd` is single-threaded, but async methods such as `snapshot_volume_async` (`zfs.py:1663-1669`) and `rollback_to_snapshot_async` (`zfs.py:1684-1691`) invalidate the cache *before* `await zfs_async(...)` without re-invalidating afterwards; a concurrent sync read (`get_volume_snapshots`, `volume_exists`, `is_volume_dirty`) running while the async coroutine is suspended at `await` can re-populate `self._cache` with stale pre-operation metadata. No cross-boundary privilege escalation or isolation break is demonstrated from this stale-cache condition under Qubes OS defaults.

## c. Path, filename & filesystem safety
- **Checked:**
  - `dataset_in_root` (`zfs.py:118-129`): string containment check `dataset == root or (dataset + "/").startswith(root + "/")`.
  - `Vid.make` (`zfs.py:379-381`), `Volume.make` (`zfs.py:385-388`), `VolumeSnapshot.make` (`zfs.py:405-409`).
  - `duplicate_disk` (`zfs.py:172-211`): `dd` copy between dom0 paths `source.export()` and freshly created thin ZVOL `/dev/zvol/<container>/.tmp/<vid>`.
  - `ZFSPool.__init_container` (`zfs.py:613-653`): ZFS container creation/adoption and isolation properties (`mountpoint=none`, `volmode=dev`, `org.qubes-os:part-of-qvm-pool=true`, missing `snapdev=hidden`).
  - `ZFSPool.destroy` (`zfs.py:660-731`): recursive destroy on child datasets (`"/" in self.container`) vs property `zfs inherit` on root-pool containers.
- **Found:**
  - **Lead (`LEAD Q43-D-0071-01`, low confidence, duplicate of tracker `exp-u49` Finding 04):** `ZFSPool.__init_container` (`zfs.py:613-653`) skips setting `volmode=dev`, `mountpoint=none`, and `snapdev=hidden` when an existing container dataset already has `org.qubes-os:part-of-qvm-pool=true` (`zfs.py:623-624`), omits `mountpoint=none` and `snapdev=hidden` when adopting an unflagged dataset (`zfs.py:629-636`), and omits `snapdev=hidden` even on fresh creation (`zfs.py:640-652`). If `volmode=full` remains active on an adopted container, OpenZFS parses guest-controlled partition tables on qube ZVOLs and exposes `/dev/zdXp1..p9`, which dom0's zvol udev helper fails to ignore (probing guest filesystems in dom0).
  - **Unreachable latent hazard (`zfs.py:660-731`):** `ZFSPool.destroy()` is never called by `Qubes.remove_pool()` (`qubes/app.py:1483-1510`), but if ever called on a root ZFS pool with default `DESTROY_ROOT_POOLS = False` (`zfs.py:55`), lines `718-731` run `zfs inherit volmode` and `zfs inherit org.qubes-os:part-of-qvm-pool` while leaving child qube ZVOLs intact, stripping dom0 isolation flags.
  - **Latent check limitations (clean under defaults):** `dataset_in_root` (`zfs.py:129`) does not reject `..` segments and returns `False` for `root@snap` (latent mismatch with `ZFSPropertyCache.invalidate_recursively` at `zfs.py:886` if `VolumeSnapshot` keys were ever cached, though all 23 `_cache.set` sites only store `Volume` keys). Reachable VM names (including from `backup-restore-mgmt` via `admin.vm.Create*`) are strictly validated by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-96`) to `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` (max 31 chars, cannot contain `/`, `@`, whitespace, or start with `.` or `-`, preventing collisions with `.exported`/`.importing`/`.tmp` and preventing path traversal). Volume names are fixed (`root`, `private`, `volatile`, `kernel`).

## d. Protocol framing & escaping
- **Checked:**
  - `_process_zfs_output` (`zfs.py:340-375`): `shlex.quote` used only for debug/warning logging (`zfs.py:347`); `stderr.decode()` / `stdout.decode()` strict UTF-8 decoding; suffix checks against English error messages (`"dataset is busy"`, `"has dependent clones"`, `"dataset does not exist"`).
  - `ZFSPool.__init_container` (`zfs.py:623`): `ret.splitlines()[0].split("\t")[1]` parsing `zfs list -H -o name,org.qubes-os:part-of-qvm-pool`.
  - `VolumeSnapshot.snapshot` (`zfs.py:413`), `VolumeSnapshot.volume` (`zfs.py:417`), `timestamp_from_revision` (`zfs.py:169`): `@` and `:` splitting on dom0 ZFS snapshot names.
- **Found:** Clean for cross-boundary security. No untrusted guest data reaches stdout/stderr parsers or delimiter splitting. (Note: strict UTF-8 decoding assumes dom0 ZFS output is UTF-8; `LC_ALL` bug in `_generate_zfs_command` noted under item e.)

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `duplicate_disk` (`zfs.py:172-211`): uses `asyncio.create_subprocess_exec(*thecmd)` (no shell), passes `"--"` after `ionice -c3`, prefixes operands as `"if=" + inpath` and `"of=" + outpath`.
  - `zfs` (`zfs.py:264-296`) and `zfs_async` (`zfs.py:299-324`): use `subprocess.run` / `asyncio.create_subprocess_exec` with `shell=False`, `stdin=subprocess.DEVNULL`, `close_fds=True`.
  - `_generate_zfs_command` (`zfs.py:327-337`): constructs argv using hardcoded binary names (`zfs`, `zpool`, `sudo`) and `environ = {"LC_ALL": "C.UTF-8", **os.environ}`.
  - All `zfs_async` calls in `ZFSPool.__init_container` (`zfs.py:615,629,640`) and `ZFSPool.destroy` (`zfs.py:665,679,696,708,718,725`): pass `self.container` without `"--"`.
- **Found:** Clean under Qubes OS defaults (no shell invocation anywhere, and all default-reachable guest inputs—VM names, numeric sizes, existing snapshot names—cannot start with `-` or inject flags). Two non-default/functional observations:
  1. **Functional bug (`zfs.py:336`):** `environ = {"LC_ALL": "C.UTF-8", **os.environ}` places `**os.environ` second, so an existing `LC_ALL` in dom0's environment overwrites `"C.UTF-8"` instead of being overridden by it, breaking English stderr classification in `_process_zfs_output` (`zfs.py:364-373`) on non-English dom0 locales. Dom0-only; no untrusted qube controls `qubesd`'s environment.
  2. **Defense-in-depth gap (`zfs.py:514-550, 613-653`):** `ZFSPool.__init__` does not validate `self.container` (nor does `admin.pool.Add` in `qubes/api/admin.py:748-803`). If a non-default policy delegated `admin.pool.Add` (`scope="global", write=True`, denied by default via empty `include/admin-global-rwx`) to a semi-trusted qube, a leading-`-` value (e.g. `container=-H`) or a dom0 system dataset name could be passed directly to `zfs list`/`set`/`create`. Not reachable under Qubes OS defaults.

## f. Policy, authorization & state machine
- **Checked:**
  - Mapped all `qubes-rpc-policy` rules in `r43`: `admin.pool.*` endpoints use `include/admin-global-rwx` / `include/admin-global-ro` (empty/deny by default). `admin.vm.volume.*` endpoints use `include/admin-local-rwx` / `include/admin-local-ro` (empty/deny by default), EXCEPT `85-admin-backup-restore.policy` which grants `@tag:backup-restore-mgmt` `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}` on `dom0` and `admin.vm.volume.{Import,ImportWithSize,Info,List,Set.revisions_to_keep}` on `@tag:backup-restore-in-progress`.
  - Checked `ZFSPool.init_volume` (`zfs.py:570-611`), `ZFSPool.get_volume` (`zfs.py:733-739`), `ZFSPool.notify_volume_deleted` (`zfs.py:741-742`), `ZFSPool.list_volumes` (`zfs.py:744-746`), and `ZFSPool.destroy` (`zfs.py:660-731`).
- **Found:**
  - Under Qubes OS defaults, the only untrusted-qube admin API paths reaching `zfs.py:1-891` are paranoid backup restore (`@tag:backup-restore-mgmt` creating VMs with `validate_name`-checked names and importing/querying volumes) and normal guest block writes to ZVOLs (covered by `LEAD Q43-D-0071-01`).
  - Functional/contract bugs with no cross-boundary security impact under defaults:
    - `ZFSPool.init_volume` (`zfs.py:608`) passes `cfg.get("snap_on_start_forensics", False)` instead of defaulting to `self.snap_on_start_forensics` (previously noted in `exp-u49` Finding 04; fails toward wiping AppVM root volumes on stop).
    - `ZFSPool.get_volume` (`zfs.py:733-739`) never raises `KeyError`, returning `ZFSVolume("unconfigured", self, vid)` (same pattern as `lvm.py:160-172`). Consequently `src_volume in pool.volumes` in `admin.vm.volume.CloneTo` (`qubes/api/admin.py:497`) always returns `True` even if `src_volume` was removed; however `CloneTo` is `admin-local-rwx` (denied by default) and the subsequent ZFS clone fails with `DatasetDoesNotExist`.
    - `Volume.snapshot` (`zfs.py:394-395`) and `ZFSPool.destroy` (`zfs.py:660-731`) have zero callers in production `qubes-core-admin`.

## g. Network & firewall
- **Checked:** Entire chunk `zfs.py:1-891`.
- **Found:** Not applicable; this module is a dom0 ZFS storage pool driver with no network interfaces, sockets, routing, firewall rules, conntrack, or DNS handling.

## h. Error paths & resource exhaustion
- **Checked:**
  - `retry_async` (`zfs.py:90-105`) and `wait_for_device_async` (`zfs.py:108-115`): bounded retries (1000 x 10ms = 10s; 20 x 250ms = 5s).
  - `_enoent_is_spe` (`zfs.py:253-261`): converts `FileNotFoundError` to `StoragePoolException`.
  - `ZFSPool.__init_container` (`zfs.py:613-653`): broad `except qubes.exc.StoragePoolException:` at line 638 catches failures from *both* `zfs list` (line 615) and `zfs set` (line 629), masking a `zfs set` error by falling through to `zfs create` instead of catching only `DatasetDoesNotExist` around `zfs list`.
  - `zfs` (`zfs.py:264-296`): runs blocking `subprocess.run` on the `qubesd` event loop, mitigated by 30s caching on `ZFSPool.size`/`usage` (`zfs.py:748-778`) and `ZFSPropertyCache` on `ZFSVolume` properties (`size`, `usage`, `revisions`, `is_dirty`).
  - `duplicate_disk` (`zfs.py:172-211`): uses `bs=64M` in `dd`, only invoked on cross-pool clones (`admin-local-rwx` / dom0 `qvm-clone`).
- **Found:** No guest-triggerable persistent DoS or FD/lock leak under Qubes OS defaults. Broad exception catch at `zfs.py:638` noted as part of `LEAD Q43-D-0071-01` / reliability issue.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `zfs`, `zvol`, `zpool`, `QSB-078`, `storage`, and `qubes-core-admin`.
- **Found:**
  - **QSB-078** (`qubes-secpack/QSBs/qsb-078-2022.txt`): historical dom0 LVM/block-device probing vulnerability (same threat class as dom0 udev/kernel parsing guest-controlled block device metadata on ZVOLs).
  - **ADV:76 / `QubesOS/qubes-issues#11424` / `QubesOS/qubes-zfs#5`**: `zpool import -a` in dom0 importing/mounting ZFS pools written by qubes to their own volumes (`sec:mid`, open upstream; lives in OpenZFS/`qubes-zfs`, outside `zfs.py:1-891`).
  - **AUDIT:`exp-u49-2026-12-14`** (`tracker/docs/audits/exp-u49-2026-12-14.md`, Finding 04) and `tracker/proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/README.md`: already identified and documented the exact `ZFSPool.__init_container` property-retention issue (`volmode=full`, `mountpoint`, `snapdev`), `ZFSPool.init_volume` ignoring `snap_on_start_forensics`, and `ZFSPool.destroy` stripping `volmode` and `QUBES_POOL_FLAG` on root pools; kept in tracker as `bug:low`, not yet fixed in `r43` or `r44`.
  - **ADV:42 (`s5b`)**: `ZFSVolume.revert()` revision membership check (`zfs.py:2846`, outside chunk 1-891).
  - **`QubesOS/qubes-issues#9855`**: empty ZFS parent dataset cleanup on disposable removal (outside chunk 1-891).
  - **New non-security observations not in `exp-u49`:** `_generate_zfs_command` line 336 `LC_ALL` dict-merge order bug; `ZFSPropertyCache` sync/async lock bypass around `await zfs_async`; `dataset_in_root` mismatch for `VolumeSnapshot` (`root@snap`); `ZFSPool.get_volume` never raising `KeyError`. None of these four cross a security boundary under Qubes OS defaults.
