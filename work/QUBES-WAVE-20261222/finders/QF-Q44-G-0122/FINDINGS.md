# Security Audit Findings - Chunk Q44-G-0122

## LEAD Q44-G-0122-01 | qubes-core-admin/qubes/storage/lvm.py:975 | Unbounded `blkdiscard -p 1G` loop on untrusted thin-volume virtual size causes persistent dom0 CPU and dm-thin DoS

- **Trust boundary:** `guest -> dom0` (untrusted paranoid-mode backup-restore DispVM tagged `backup-restore-mgmt`, or a malicious backup archive parsed by it, attacking dom0 `qubesd` and the shared `qubes_dom0` LVM thin pool; also reachable from any delegated local-admin qube granted `admin-local-rwx`).
- **Call chain:**
  1. Default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5-10,23` allows `@tag:backup-restore-mgmt` to call `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}` on `dom0` (newly created VMs automatically receive tag `backup-restore-in-progress` via `qubes-core-admin/qubes/ext/admin.py:228-235`) and `admin.vm.volume.ImportWithSize` on `@tag:backup-restore-in-progress`.
  2. `qubes-core-admin/qubes-rpc/admin.vm.volume.Import:43,47-51` accepts a first-line size up to 21 bytes (`--single-line --max-bytes=21`) and forwards it to `internal.vm.volume.ImportBegin`.
  3. `qubes-core-admin/qubes/api/internal.py:198-237` (`vm_volume_import`) parses `requested_size` via `validate_number()` (`qubes-core-admin/qubes/api/__init__.py:352-372`, permitting any unsigned integer up to 19 decimal digits, i.e., `9,999,999,999,999,999,999` bytes / ~8.67 EiB with no upper bound) and calls `self.dest.storage.import_data(self.arg, requested_size)`.
  4. `qubes-core-admin/qubes/storage/__init__.py:910-920` -> `qubes-core-admin/qubes/storage/lvm.py:644-662` (`ThinVolume.import_data`) runs `qubes_lvm_coro(["create", self.pool._pool_id, self._vid_import.split("/")[1], str(size)], self.log)` -> `_get_lvm_cmdline()` (`lvm.py:915-926`) runs `lvm lvcreate --thin --setactivationskip=n --activate=y --name=vm-<vm>-<vol>-import --virtualsize=<size>B -- <vg>/<thin_pool>`.
  5. When the caller immediately closes stdin (0 bytes written), `qubes-core-admin/qubes-rpc/admin.vm.volume.Import:77-81,92-104` detects `bytes_copied != size` and invokes `internal.vm.volume.ImportEnd` with `fail\n...`.
  6. `qubes-core-admin/qubes/api/internal.py:258-274` (`vm_volume_import_end`) calls `self.dest.storage.import_data_end(self.arg, success=False)` -> `qubes-core-admin/qubes/storage/lvm.py:665-681` (`ThinVolume.import_data_end`) calls `qubes_lvm_coro(["remove", self._vid_import], self.log)`.
  7. `qubes-core-admin/qubes/storage/lvm.py:971-983` (`qubes_lvm_coro`) executes `blkdiscard -p 1G /dev/<vg>/<lv>-import` before running `lvremove`.
  (Alternative delegated path: `qubes-core-admin/qubes/api/admin.py:667-679` `admin.vm.volume.Resize` -> `ThinVolume.resize` -> `lvresize`, then `stop`/`remove`/`clear` -> `qubes_lvm_coro(["remove", ...])`, if `admin-local-rwx` is granted.)
- **Attacker control and vulnerable code:**
  The untrusted `@tag:backup-restore-mgmt` DispVM controls both the number of VMs created (`admin.vm.Create.AppVM`) and `requested_size` in `admin.vm.volume.ImportWithSize` (up to 19 decimal digits). Creating an LVM thin LV with a multi-PiB `--virtualsize` (up to LVM2's 4 MiB-extent ceiling of `16 PiB - 4 MiB`, i.e., `17,592,186,040,221,696` bytes) allocates zero physical data blocks and succeeds rapidly, while `_process_lvm_output()` (`lvm.py:955`) suppresses LVM's `"exceeds the size of thin pool"` warning. On removal, `qubes_lvm_coro()` unconditionally invokes `blkdiscard -p 1G` over the full virtual size:
  ```python
  # qubes-core-admin/qubes/storage/lvm.py:971-983
  if cmd[0] == "remove":
      if not os.path.exists("/dev/" + cmd[1]):
          # ignore errors if the file does not exist
          return None
      pre_cmd = ["blkdiscard", "-p", "1G", "/dev/" + cmd[1]]
      p = await asyncio.create_subprocess_exec(
          *pre_cmd,
          stdout=subprocess.DEVNULL,
          stderr=subprocess.DEVNULL,
          close_fds=True,
          env=environ
      )
      _, _ = await p.communicate()
  ```
  `blkdiscard -p 1G` iterates linearly from offset `0` to the full virtual block-device size in `1 GiB` steps, issuing `virtual_size / 1 GiB` sequential `ioctl(fd, BLKDISCARD, ...)` calls (up to `16,777,215` ioctls for a single `16 PiB - 4 MiB` sparse LV with 0% allocated blocks). Each ioctl enters the kernel `dm-thin` worker for the shared `qubes_dom0` thin pool, contending on thin-pool metadata locks while `ThinVolume._lock` remains held. Because `internal.vm.volume.ImportEnd` is non-cancellable (`self.cancellable = False` in `qubes/api/__init__.py:227`) and `@tag:backup-restore-mgmt` can create multiple VMs and launch failed imports in parallel, multiple root `blkdiscard` processes persist in dom0 even after the backup-restore DispVM exits or is killed, starving dom0 CPU and thin-pool I/O for other qubes. Even if `ImportEnd` is skipped, deleting the partially restored VM later (`ThinVolume.remove()`, `lvm.py:555-557`) hits the same `blkdiscard -p 1G` loop.
- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: LVM thin default storage pool (`lvm_thin`, the Qubes OS default) and a user running `qvm-backup-restore --paranoid-mode` on an untrusted backup archive (activating `85-admin-backup-restore.policy`).
  - Unverified assumptions: Exact wall-clock runtime of `blkdiscard -p 1G` on a 0%-allocated `16 PiB - 4 MiB` (or maximum LVM2/dm-thin accepted virtual size) thin LV on Qubes OS 4.3/4.4's kernel and `dm-thin` chunk size (e.g. 64 KiB) has not been measured live in this source-only review, nor has the exact degree of thin-pool metadata lock contention on concurrent qube I/O.
- **Decisive verification observation:**
  In a test LVM thin pool on a Qubes OS dom0 (or matching Linux kernel + `lvm2` + `dm-thin` setup), create an empty thin LV with the maximum `--virtualsize` accepted by `lvcreate --thin` (or via `admin.vm.volume.ImportWithSize` with immediate EOF), time `blkdiscard -p 1G /dev/<vg>/<lv>` (measuring total wall-clock duration, `BLKDISCARD` ioctl count, dom0 CPU usage, and concurrent I/O latency on another thin LV in the same thin pool), and compare against removing the same 0%-allocated thin LV without running `blkdiscard -p 1G` (or when `data_percent == 0` / virtual size is capped).
- **Duplicate check:**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `patches/`). Prior paranoid-restore items (`ADV:02`, `ADV:67`, `ADV:87`, `#11358`, `#11412`, `#11414`) address tags/names/properties/SR-IOV, and `docs/uncovered-territories-coverage-2026-12-12.md` (U1b) checked only `dd` byte-count enforcement on `ImportWithSize`. Neither `blkdiscard` nor unbounded virtualsize discard DoS appears anywhere in `history.tsv` or `ref/tracker/`.
- **Status in r43:**
  Identical vulnerable code is present in `r43/qubes-core-admin/qubes/storage/lvm.py:985-1000` (`blkdiscard -p 1G` at line 992), `r43/qubes-core-admin/qubes/api/internal.py`, and `r43/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/storage/lvm.py:qubes_lvm_coro` (top hits checked: `_get_lvm_cmdline`, `ThinVolume._remove_if_exists`, `_process_lvm_output`, `init_cache_coro`, `ThinVolume._discard_import`, `ThinVolume.export`, `ThinVolume._remove_revisions`, `ThinVolume._reset`, `ThinVolume.remove`, `ThinVolume.import_data_end`, `Storage.remove`, `ThinVolume.resize`, `ThinVolume.create`): all LVM removal paths funnel through `qubes_lvm_coro`.
  - `qubesidx.py query 'blkdiscard remove lvm thin volume discard block device'` and whole-tree `grep -rn 'blkdiscard' r44/`: `qubes-core-admin/qubes/storage/lvm.py:975` is the sole `blkdiscard` invocation in `r44`. Checked other storage drivers' `import_data` / removal paths: `file.py:429-446` (`create_sparse_file` + `os.unlink`), `reflink.py:373-384` (`_create_sparse_file` + `_remove_file`), and `zfs.py:2638-2675` (`zfs create -V` + `zfs destroy`) do not run `blkdiscard`; `file.py:277-281` (`FileVolume._destroy_blockdev`) tears down loop/dm devices under an `asyncio.Lock` without a virtual-size discard loop.
- **Confidence:**
  `medium` — the untrusted-input path under default `85-admin-backup-restore.policy` and the unbounded `blkdiscard -p 1G` loop over virtual size are verified directly in source, but exact severity depends on live measurement of `lvm2`'s max thin `--virtualsize` and `dm-thin`'s per-ioctl latency/lock contention on Qubes OS's kernel.

---

## LEAD Q44-G-0122-02 | qubes-core-admin/qubes/storage/lvm.py:1002 | Unserialized async `reset_cache_coro()` clobbers module-global `size_cache` with stale `lvs` snapshot, causing cross-qube snapshot commit loss and data deletion

- **Trust boundary:** `guest -> dom0` (any untrusted AppVM under default policy triggering `@dispvm` creation/start/stop/remove, or `@tag:backup-restore-mgmt` triggering volume operations, attacking dom0 `qubesd`'s shared LVM metadata cache to corrupt state transitions of other qubes on the same `lvm_thin` pool).
- **Call chain:**
  1. Default policy `qubes-core-admin/qubes-rpc-policy/90-default.policy:56,64,68,75,112,139,143` grants `@anyvm @dispvm allow` for `qubes.GetImageRGBA`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.VMShell`, `qubes.VMExec`, and `qubes.VMExecGUI`.
  2. Each `@dispvm` qrexec request runs `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:310-313` (or `qubes-core-qrexec/daemon/qrexec-daemon-common.c:139,171`), calling `admin.vm.CreateDisposable` (`qubes-core-admin/qubes/api/admin.py:1745-1786` -> `DispVM.from_appvm()` -> `DispVM.gen_disposable()` at `qubes/vm/dispvm.py:1038` -> `create_on_disk()` -> `ThinVolume.create()`) and `admin.vm.Start` (`qubes/vm/qubesvm.py:1622` -> `ThinVolume.start()`), followed on exit by `on_domain_stopped` (`qubes/vm/qubesvm.py:2013` -> `ThinVolume.stop()`) and `remove_from_disk` (`qubes/vm/qubesvm.py:2711` -> `ThinVolume.remove()`).
  3. Each of those `ThinVolume` operations (`lvm.py:541, 566, 818, 835` — plus 12 other call sites including `ThinPool.setup`, `_commit`, `import_data`, `import_data_end`, `import_volume`, `resize`, `revert`) awaits `reset_cache_coro()` (`lvm.py:1002-1004`).
  4. In parallel, `@tag:backup-restore-mgmt` can also invoke `admin.vm.volume.Info` (`85-admin-backup-restore.policy:24` -> `ThinVolume.usage` at `lvm.py:882` -> `refresh_cache()` at `lvm.py:1007-1010` -> synchronous `reset_cache()` at `lvm.py:997-999`).
- **Attacker control and vulnerable code:**
  An untrusted AppVM controls the timing and concurrency of DispVM volume lifecycles in dom0, keeping `reset_cache_coro()` coroutines repeatedly in flight while a victim qube (e.g. `work`, `vault`, or a `TemplateVM`) executes `start()`, `stop()`, `create()`, `import_data()`, or `remove()`. `Volume._lock` (`qubes-core-admin/qubes/storage/__init__.py:164, 278-286`) is per-volume, whereas `qubes.storage.lvm.size_cache` and `size_cache_time` are module-global and updated without any lock or sequence number:
  ```python
  # qubes-core-admin/qubes/storage/lvm.py:997-1004
  def reset_cache():
      qubes.storage.lvm.size_cache = init_cache()
      qubes.storage.lvm.size_cache_time = time.monotonic()


  async def reset_cache_coro():
      qubes.storage.lvm.size_cache = await init_cache_coro()
      qubes.storage.lvm.size_cache_time = time.monotonic()
  ```
  Trace of the stale-cache clobber:
  1. At `t0`, Task A (attacker's DispVM lifecycle) calls `reset_cache_coro()`, spawning `lvs` subprocess #1 before victim qube V starts (`vm-V-private-snap` does not exist yet in `lvs` #1's snapshot).
  2. At `t1`, victim qube V starts: `ThinVolume.start()` creates `vm-V-private-snap` and calls `reset_cache_coro()` (`lvs` #2 completes at `t2`, populating `size_cache` with `vm-V-private-snap`). (Alternatively, synchronous `reset_cache()` via `refresh_cache()` runs at `t2` while Task A's `lvs` #1 is already in flight; in that case Task A is guaranteed to resume after `reset_cache()` returns.)
  3. At `t3`, Task A's `await init_cache_coro()` (`lvs` #1) finishes and executes `lvm.py:1003-1004`, unconditionally overwriting `qubes.storage.lvm.size_cache` with the stale `t0` dictionary (missing `vm-V-private-snap`) and setting `size_cache_time = t3` (blocking `refresh_cache()` from repairing it for 30 seconds).
  4. Downstream impact on victim qube V:
     - **Silent non-commit and permanent data loss:** When V shuts down, `ThinVolume.stop()` -> `ThinVolume._commit()` (`lvm.py:496-498`: `if vid_to_commit not in size_cache: return False`) silently skips committing `vm-V-private-snap` and returns `changed = False`, so `ThinVolume.stop()` (`lvm.py:834`) does not even refresh `size_cache`. If V is then started before `size_cache` is refreshed, `is_dirty()` (`lvm.py:706`) returns `False`, causing `ThinVolume.start()` -> `_snapshot()` (`lvm.py:774-775`) to execute `lvremove --force` on `vm-V-private-snap` — permanently destroying all uncommitted data from V's previous session.
     - **Silent failed import / stuck volume:** During `admin.vm.volume.Import`, a stale overwrite dropping `_vid_import` causes `ThinVolume.import_data_end(True)` -> `_commit(self._vid_import)` (`lvm.py:496`) to silently return `False` without committing imported data, leaving `-import` dangling and blocking future starts/imports once cache refreshes (`abort_if_import_in_progress`, `lvm.py:696`).
     - **Failed VM start / leaked snapshot on remove:** A stale overwrite dropping a newly created volume makes `ThinVolume.verify()` (`lvm.py:849`) fail VM startup with `StoragePoolException("volume ... missing")`; dropping `_vid_snap` before `ThinVolume.remove()` (`lvm.py:548`) leaks the `-snap` LV on disk.
- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: Default `lvm_thin` storage pool and default `90-default.policy` (`@anyvm @dispvm allow`, requiring the attacking AppVM to have a `default_dispvm` configured, which is the Qubes OS default for standard AppVMs).
  - Unverified assumptions: Exploiting the race across two pure async `reset_cache_coro()` calls requires the earlier `lvs` subprocess (#1) to return its output to the asyncio loop after the later `lvs` subprocess (#2) completes (non-deterministic OS scheduling / LVM lock ordering, though repeatable under concurrent DispVM churn); the sync `reset_cache()` vs in-flight `reset_cache_coro()` interleaving is deterministic once timed during a 30s `refresh_cache()` tick. Live reproduction rate under real dom0 `qubesd` load has not been measured in this source-only review.
- **Decisive verification observation:**
  Under a unit test or live dom0 `qubesd` test with `ThinVolume`, start coroutine 1 calling `reset_cache_coro()` (taking an `lvs` snapshot before victim volume V's `start()` creates `vm-V-private-snap`), hold coroutine 1's subprocess completion until after V's `start()` and its `reset_cache_coro()` finish, then allow coroutine 1 to finish and verify: (1) `vm-V-private-snap` disappears from `qubes.storage.lvm.size_cache`, (2) `V.volumes['private'].is_dirty()` falsely returns `False`, (3) `V.volumes['private'].stop()` returns without committing `vm-V-private-snap`, and (4) a subsequent `V.volumes['private'].start()` deletes `vm-V-private-snap` via `_snapshot()`, losing data written to it.
- **Duplicate check:**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `size_cache`, `reset_cache_coro`, and `lvm.py`. No QSB, advisory, issue, or PR in the tracker reports this unserialized `size_cache` race.
- **Status in r43:**
  Identical vulnerable code is present in `r43/qubes-core-admin/qubes/storage/lvm.py:1014-1021` (`reset_cache` at 1014-1016, `reset_cache_coro` at 1019-1021).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/storage/lvm.py:reset_cache_coro` and `qubesidx.py query 'async reset cache refresh global cache subprocess overwrite race'` returned:
    - `qubes-core-admin/qubes/storage/zfs.py:826-891` (`ZFSPropertyCache`): explicitly protects its cache with `self.__lock = asyncio.Lock()` and `@contextlib.asynccontextmanager async def locked(self)` — **not vulnerable** to the same unlocked pattern.
    - `qubes-core-admin/qubes/storage/reflink.py:178-198` (`ReflinkVolume._update_precache`, `_remove_stale_precache`): per-volume on-disk precache files protected by `@qubes.storage.Volume.locked`, no module-global cache dict — **not vulnerable**.
    - `qubes-core-admin/qubes/api/internal.py:68-72` (`SystemInfoCache.event_handler`): synchronous event-driven invalidation (`cls.cache = None`), no async subprocess refresh overwrite — **not vulnerable**.
    - `qubes-core-admin/qubes/app.py:386-401` (`QubesHost.check_stats_cache_validity`): synchronous Xen stats cache read — **not vulnerable**.
- **Confidence:**
  `medium` — the missing synchronization/monotonic ordering in `reset_cache_coro()` and the resulting silent non-commit/data-loss path in `_commit()` -> `_snapshot()` are unambiguous in source (and directly contrast with `ZFSPropertyCache`'s `asyncio.Lock`), while practical cross-qube trigger reliability depends on winning the `lvs` completion race against a victim qube's lifecycle.
