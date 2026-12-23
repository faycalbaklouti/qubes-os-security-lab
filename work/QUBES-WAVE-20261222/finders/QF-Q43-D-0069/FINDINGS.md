# Security Leads — Chunk Q43-D-0069

Chunk: `Q43-D-0069` | tree `r43` | `qubes-core-admin/qubes/storage/lvm.py:895-1027`

---

## LEAD Q43-D-0069-01 | qubes-core-admin/qubes/storage/lvm.py:992 | Unbounded `blkdiscard -p 1G` loop on untrusted thin-volume virtual size causes dom0 storage/qubesd DoS

- **Trust boundary:** `guest -> dom0` (compromised paranoid backup-restore management disposable `@tag:backup-restore-mgmt` under default Qubes OS policy, or any delegated management qube granted `admin.vm.volume.ImportWithSize` / `admin.vm.volume.Resize`, attacking dom0 `qubesd` and the dom0 `lvm_thin` pool `qubes_dom0/vm-pool`).
- **Call chain:**
  1. `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5-7,20` allows `@tag:backup-restore-mgmt` to call `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}` on `dom0` and `admin.vm.volume.ImportWithSize` on any `@tag:backup-restore-in-progress` qube.
  2. `qubes-core-admin/qubes-rpc/admin.vm.volume.Import:43,47-52` reads a single line up to 21 bytes from guest stdin and passes it to `qubesd-query ... internal.vm.volume.ImportBegin`.
  3. `qubes-core-admin/qubes/api/internal.py:221-226` calls `self.validate_size(untrusted_payload)` (`qubes/api/__init__.py:249-263`, which permits any integer up to 19 decimal digits — up to `9999999999999999999` bytes — with no upper bound), then calls `self.dest.storage.import_data(self.arg, requested_size)`.
  4. `qubes-core-admin/qubes/storage/lvm.py:644-660` (`ThinVolume.import_data`) runs `await qubes_lvm_coro(["create", self.pool._pool_id, self._vid_import.split("/")[1], str(size)], self.log)` -> `_get_lvm_cmdline` (`lvm.py:932-943`) runs `lvm lvcreate --thin --setactivationskip=n --activate=y --name=vm-<vm>-<vol>-import --virtualsize=<size>B -- <vg>/<pool>`. Because thin provisioning allocates zero physical blocks on creation (and `_process_lvm_output` at `lvm.py:972` explicitly suppresses the `"exceeds the size of thin pool"` warning), a multi-TiB/PiB thin LV (up to LVM2's 32-bit extent cap of `16 PiB - 4 MiB` with default 4 MiB extents) is created in milliseconds.
  5. Guest immediately closes stdin (0 bytes written to `dd` in `qubes-rpc/admin.vm.volume.Import:75-86`), so the script detects `bytes_copied != size` and sends `fail\nnot enough data...` to `internal.vm.volume.ImportEnd` (`qubes/api/internal.py:241-254`).
  6. `ThinVolume.import_data_end(success=False)` (`lvm.py:678-680`) runs `await qubes_lvm_coro(["remove", self._vid_import], self.log)` while holding `@qubes.storage.Volume.locked` (`self._lock`).
  7. `qubes_lvm_coro` (`lvm.py:988-1000`) runs `blkdiscard -p 1G /dev/<vg>/vm-<vm>-<vol>-import` and awaits completion with no timeout.
- **Attacker-controlled input & vulnerable code:**
  The attacker controls the thin LV virtual size (`requested_size`, up to 19 decimal digits) and the number of newly created target VMs/concurrent imports. Vulnerable code in `qubes-core-admin/qubes/storage/lvm.py:985-1000`:
  ```python
  async def qubes_lvm_coro(cmd, log=logging.getLogger("qubes.storage.lvm")):
      """Call :program:`lvm` to execute an LVM operation"""
      environ = {"LC_ALL": "C.UTF-8", **os.environ}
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
  `util-linux` `blkdiscard -p 1G` iterates linearly from offset `0` to the device's full **virtual** size in `1 GiB` steps, issuing one `BLKDISCARD` ioctl per GiB regardless of whether any thin-pool blocks are allocated. On a `16 PiB - 4 MiB` thin LV, `blkdiscard -p 1G` issues **16,777,215** sequential `BLKDISCARD` ioctls (and over 1 million ioctls per PiB) to dm-thin's single-threaded pool workqueue (`pool->wq`). Because `import_data_end` runs with `self.cancellable = False` (`qubes/api/__init__.py:178`) and holds `ThinVolume._lock`, disconnecting or destroying the restore DispVM does not cancel `blkdiscard`; launching concurrent failed `ImportWithSize` calls across multiple created VMs spawns multiple persistent dom0 `blkdiscard` processes that consume dom0 CPU, saturate the thin-pool metadata workqueue for all other qubes, and leave created volumes locked against cleanup.
- **Preconditions & unverified assumptions:**
  - Under Qubes OS defaults, requires the user to run a paranoid backup restore (`qvm-backup-restore --paranoid-mode`) on an attacker-controlled backup (which spawns a DispVM tagged `backup-restore-mgmt`), or a custom Admin API policy granting `admin.vm.volume.ImportWithSize` or `admin.vm.volume.Resize` to a management qube.
  - Default storage pool must be `lvm_thin` (Qubes OS 4.3 default).
  - Unverified empirically (source-only audit): exact wall-clock time per `BLKDISCARD` 1 GiB ioctl on an unmapped dm-thin LV on Qubes 4.3's dom0 kernel (`dm-thin`), and LVM2's exact max accepted `--virtualsize` on Qubes 4.3's default `qubes_dom0/vm-pool` extent/chunk geometry (e.g., whether dm-thin or LVM2 caps virtual size at 16 PiB, 256 TiB, or another threshold — even 256 TiB requires 262,144 ioctls per volume, multiplied across arbitrary concurrently created VMs).
- **Decisive observation for verification:**
  In a live Qubes 4.3 dom0 with default `lvm_thin`, invoke `admin.vm.volume.ImportWithSize+private` on a test VM with a large thin virtual size accepted by `lvcreate --thin` (e.g., `109951162777600` = 100 TiB or the max accepted size) followed by immediate EOF (0 bytes payload), and measure (a) whether `lvcreate` succeeds immediately with 0 allocated blocks, (b) duration and CPU/I/O latency impact of the resulting `blkdiscard -p 1G` process in dom0, and (c) whether `blkdiscard` continues running and holds `ThinVolume._lock` after the caller disconnects.
- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/submissions.md`). Prior paranoid-restore advisories (`ADV:02-MEDIUM`, `ADV:67-LOW`, `ADV:87-MEDIUM`) address tag/feature/name filtering, not `ImportWithSize` size bounds or `blkdiscard -p 1G`; prior LVM items (`QSB-078`, `#11413`, `qubes-core-admin-linux#255`, `qubes-dist-upgrade#26`, `ADV:42-MEDIUM`) address guest PV scanning and `revert()`. **New** (not in `history.tsv` or `ref/tracker/`).
- **Other tree (`r44`) status:**
  **Same vulnerable code present in `r44`** at `qubes-core-admin/qubes/storage/lvm.py:971-983` (`pre_cmd = ["blkdiscard", "-p", "1G", "/dev/" + cmd[1]]`), with the same `validate_size()` (19 decimal digits) and `85-admin-backup-restore.policy` allowing `admin.vm.Create.*`, `admin.vm.CreateInPool.*`, and `admin.vm.volume.ImportWithSize` for `@tag:backup-restore-mgmt`.
- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/storage/lvm.py:qubes_lvm_coro` and `qubesidx.py query --tree all "blkdiscard thin volume remove virtualsize discard"` and `"subprocess create_subprocess_exec remove discard volume size"`.
  - Checked hits:
    - `qubes-core-admin/qubes/storage/reflink.py:379-392` (`ReflinkVolume.import_data` / `_import_data_end_unlocked`): creates a sparse file via `os.truncate` and removes via `os.unlink` — no `blkdiscard` loop, O(1) removal.
    - `qubes-core-admin/qubes/storage/file.py:449-466` (`FileVolume.import_data` / `import_data_end`): creates sparse file and removes via `os.unlink` — no `blkdiscard` loop, O(1) removal.
    - `qubes-core-admin/qubes/storage/zfs.py:2644-2685` (`ZFSVolume.import_data` / `import_data_end`): uses `zfs create -V` / `zfs destroy` — no `blkdiscard` loop.
    - `qubes-core-admin/qubes/api/admin.py:521-551` (`QubesAdminAPI.vm_volume_clear`): uses `volume.size` (existing volume size) rather than an untrusted payload, and is default-deny.
    - Grep across entire `r43` tree confirmed `qubes/storage/lvm.py:992` is the only call to `blkdiscard` in all repositories.
- **Confidence:** `medium` — the full source-level call chain under default `85-admin-backup-restore.policy` (`ImportWithSize` -> `validate_size` -> `lvcreate --thin --virtualsize` -> immediate EOF -> `ImportEnd(fail)` -> `blkdiscard -p 1G` with no timeout and `cancellable=False`) is directly verified in code; confidence is `medium` rather than `high` pending live measurement of LVM2's max accepted thin virtual size and `dm-thin` per-ioctl discard latency on Qubes 4.3 dom0, and because default triggerability requires paranoid backup restore mode.

---

## LEAD Q43-D-0069-02 | qubes-core-admin/qubes/storage/lvm.py:1019 | Unserialized `reset_cache_coro()` lets concurrent stale `lvs` overwrite global `size_cache` and drop/delete victim qube snapshots

- **Trust boundary:** `guest -> dom0` (any untrusted AppVM under default Qubes OS policy triggering concurrent `@dispvm` creation/start/stop/removal via `90-default.policy`, racing against dom0 `qubesd` storage operations of another higher-trust qube such as `vault` or `work`).
- **Call chain:**
  1. `qubes-core-admin/qubes-rpc-policy/90-default.policy:43,51,55,61,99,122,126` allows `@anyvm -> @dispvm` for `qubes.GetImageRGBA`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.VMShell`, `qubes.VMExec`, and `qubes.VMExecGUI`.
  2. `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:310-313` calls `admin.vm.CreateDisposable` and `admin.vm.Start` in dom0 `qubesd` for every request; when the disposable starts or exits, `ThinVolume.start()` (`lvm.py:826`), `ThinVolume.stop()` (`lvm.py:843`), and `ThinVolume.remove()` (`lvm.py:566`) each call `await reset_cache_coro()`.
  3. Concurrently, another victim qube (with `save_on_stop=True`, e.g., `private` volume of an AppVM or `root`/`private` of a TemplateVM/StandaloneVM) performs `ThinVolume.start()` (`lvm.py:826`), `ThinVolume._commit()` (`lvm.py:512,516`), `ThinVolume.import_data()` (`lvm.py:660`), or `ThinVolume.create()` (`lvm.py:541`), each mutating LVs under its own per-volume `self._lock` (`qubes/storage/__init__.py:160,282`) and then calling `await reset_cache_coro()`.
  4. `reset_cache_coro()` (`lvm.py:1019-1021`) spawns `lvm lvs --reportformat=json` via `init_cache_coro()` (`lvm.py:318-335`) with no cross-volume synchronization, no lock, and no ordering check.
- **Attacker-controlled input & vulnerable code:**
  The untrusted guest controls the timing and concurrency of `reset_cache_coro()` invocations in `qubesd` by launching and stopping disposables in parallel with victim qube lifecycle events. Vulnerable code in `qubes-core-admin/qubes/storage/lvm.py:1019-1021`:
  ```python
  async def reset_cache_coro():
      qubes.storage.lvm.size_cache = await init_cache_coro()
      qubes.storage.lvm.size_cache_time = time.monotonic()
  ```
  Because `Volume.locked` locks only `self._lock` (per `ThinVolume` instance) and `reset_cache_coro()` has no lock or monotonic sequence check:
  - At `T0`, attacker-triggered DispVM A calls `reset_cache_coro()`, spawning read-only `lvm lvs` subprocess #1 while victim qube V is halted (so `vm-V-private-snap` does not yet exist in subprocess #1's snapshot).
  - At `T1`, victim qube V starts: `ThinVolume.start()` creates `vm-V-private-snap` and calls `reset_cache_coro()` (subprocess #2 finishes at `T2` and populates `size_cache` with `vm-V-private-snap`).
  - At `T3`, the earlier subprocess #1 finishes `await p.communicate()` last and unconditionally overwrites `qubes.storage.lvm.size_cache` with its stale `T0` snapshot — erasing `vm-V-private-snap` from `size_cache` while V is running.
  - Because neither `ThinVolume._commit()` (`lvm.py:496`: `if vid_to_commit not in size_cache: return False`) nor `ThinVolume.is_dirty()` (`lvm.py:706`: `return self._vid_snap in size_cache`) refreshes `size_cache`, if V shuts down before another `reset_cache_coro()` runs, `_commit()` sees `vm-V-private-snap not in size_cache`, returns `False`, and `ThinVolume.stop()` (`lvm.py:842-843`) skips calling `reset_cache_coro()` because `changed` is `False`! On V's next `start()`, `is_dirty()` still returns `False`, causing `ThinVolume._snapshot()` (`lvm.py:782-783`) to run `lvremove --force` on `vm-V-private-snap`, **silently destroying V's entire previous session data**.
  - Similarly, a stale overwrite between `ThinVolume.import_data()` (`lvm.py:660`) and `import_data_end(success=True)` (`lvm.py:673`) causes `_commit(self._vid_import)` to return `False` silently, or causes `abort_if_import_in_progress()` (`lvm.py:696`) to miss an in-progress import, or causes `ThinVolume.start()` after a victim `_commit()` to falsely see `is_dirty() == True` and fail to create `-snap` (breaking victim startup).
- **Preconditions & unverified assumptions:**
  - Works under default Qubes OS 4.3 `lvm_thin` storage and default `90-default.policy` (any AppVM can spawn/stop `@dispvm`).
  - Requires winning a timing window where `lvm lvs` subprocess #1 (started before the victim's LV mutation) completes after `lvm lvs` subprocess #2 (started after the victim's LV mutation), and for the data-loss path no intervening `reset_cache_coro()` runs before the victim's `stop()` and next `start()`.
  - Unverified empirically (source-only audit): how frequently two concurrent `lvm lvs --reportformat=json` subprocesses reorder their `asyncio` completion under heavy I/O / DispVM churn on Qubes 4.3 dom0 (LVM2 2.03+ read-only `lvs` does not serialize readers, and `asyncio.create_subprocess_exec` pipe/reap ordering is unserialized).
- **Decisive observation for verification:**
  In a unit or live `qubesd` test using `qubes.storage.lvm`, delay completion of one `init_cache_coro()` call started before `victim.volumes["private"].start()` so it resolves immediately after `victim.volumes["private"].start()` finishes; observe that `victim.volumes["private"]._vid_snap` disappears from `qubes.storage.lvm.size_cache`, that `victim.volumes["private"].stop()` returns without committing (`_commit()` returns `False`) and leaves `size_cache` stale, and that the subsequent `victim.volumes["private"].start()` removes the uncommitted `-snap` LV and loses all writes from the first session.
- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`). Zero matches for `reset_cache_coro` or `size_cache` overwrite races. **New**.
- **Other tree (`r44`) status:**
  **Same vulnerable code present in `r44`** at `qubes-core-admin/qubes/storage/lvm.py:1002-1004` (`reset_cache_coro`) and identical callers (`ThinVolume._commit`, `is_dirty`, `stop`, `start`, `import_data`, `abort_if_import_in_progress`).
- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/storage/lvm.py:reset_cache_coro` and `qubesidx.py query --tree all "async reset cache global overwrite subprocess stale"` and `"cache refresh asyncio subprocess overwrite global"`.
  - Checked hits:
    - `qubes-core-admin/qubes/storage/zfs.py:826-892` (`ZFSPropertyCache`): protects cache operations with an explicit `asyncio.Lock` (`self.__lock`) and invalidates per-dataset entries rather than blindly replacing a global dict from unserialized async `lvs` snapshots — not vulnerable to this pattern.
    - `qubes-core-admin/qubes/api/internal.py:68-171` (`SystemInfoCache`): synchronous in-memory rebuild with synchronous event invalidation (`cls.cache = None`), no `await` across cache construction — not vulnerable to async out-of-order overwrite.
    - `qubes-core-admin/qubes/storage/reflink.py:188-203` (`ReflinkVolume._remove_stale_precache`): per-volume synchronous file `os.stat` check under `@Volume.locked` — not a global async cache.
    - `qubes-core-admin/qubes/storage/lvm.py:1014-1016` (`reset_cache`): synchronous `Popen` (`init_cache()`), cannot reorder against itself (though a synchronous `reset_cache()` running while an async `reset_cache_coro()` is mid-`await` can also have its fresher result overwritten when the older `reset_cache_coro()` resumes!).
- **Confidence:** `medium` — the missing synchronization in `reset_cache_coro()` and the full consequence chain (`_commit` returning `False` -> `stop` skipping `reset_cache_coro()` -> next `start` calling `lvremove` on uncommitted `-snap`) are exact and unambiguous in code, and any default AppVM can trigger `reset_cache_coro()` via `@dispvm`; confidence is `medium` because exploiting it across qubes requires winning a race window between concurrent `lvm lvs` subprocesses and having no intervening cache refresh before victim shutdown/restart.
