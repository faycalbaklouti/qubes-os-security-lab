# Bug-Class Audit Checklist: Q43-D-0068 (`qubes-core-admin/qubes/storage/lvm.py:1-894`, tree `r43`)

## Scope Summary
- File audited: `qubes-core-admin/qubes/storage/lvm.py` lines 1-894 (45 functions/blocks; lines 895-1027 are in chunk `Q43-D-0069`, read only for callees `qubes_lvm_coro`, `_get_lvm_cmdline`, `_process_lvm_output`, `reset_cache_coro`, `refresh_cache`).
- Execution context: dom0 `qubesd` (privileged Python daemon executing `lvm`, `dd`, `blkdiscard`).
- Untrusted reachability under Qubes OS defaults:
  - Any unprivileged qube (`@anyvm`) can spawn and tear down DispVMs via default qrexec rules in `qubes-rpc-policy/90-default.policy` (`qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.GetImageRGBA`, `qubes.VMShell`, `qubes.VMExec` -> `@dispvm` allow), driving `qubes-core-qrexec/daemon/qrexec-daemon-common.c:138-181` (`admin.vm.CreateDisposable` -> `admin.vm.Start` -> teardown), which runs `ThinPool.init_volume`, `ThinVolume.verify`, `ThinVolume.start`, `ThinVolume._snapshot`, `ThinVolume._reset`, `ThinVolume.stop`, `ThinVolume._remove_if_exists`, `ThinVolume.remove`, and `init_cache_coro` / `reset_cache_coro`.
  - A paranoid backup-restore disposable (`@tag:backup-restore-mgmt`, `85-admin-backup-restore.policy:5-23`) can call `admin.vm.Create.*`, `admin.vm.volume.List`, `admin.vm.volume.Info`, `admin.vm.volume.Import`, `admin.vm.volume.ImportWithSize`, and `admin.vm.volume.Set.revisions_to_keep` on `@tag:backup-restore-in-progress` targets.
  - All other `admin.pool.*` and `admin.vm.volume.*` endpoints (`Add`, `Remove`, `Resize`, `Revert`, `CloneFrom`, `CloneTo`, `Clear`) require `admin-global-rwx`/`admin-local-rwx` or `ro` policy grants, denied to normal qubes by default.

## Per-Bug-Class Sweep

### a. C memory & integer safety
- Status: Not applicable to Python memory safety; checked integer conversions and arithmetic in Python.
- Checked locations:
  - `_parse_lvm_cache` (`lvm.py:272-284`): `int(size[:-1])`, `int(size / 100 * float(usage_percent))`, `int(metadata_size[:-1])`, `int(metadata_size / 100 * float(metadata_percent))`. Input is dom0 `lvm lvs --units b --reportformat=json` output.
  - `_revision_sort_key` (`lvm.py:349-351`) and `ThinVolume.revisions` (`lvm.py:402`): `int(revision_vid.split("-")[0])`. Only receives LV names matching `<vid>-<ts>-back` with `count("-") == 1`.
  - `ThinVolume._remove_revisions` (`lvm.py:449`): `revisions[: (-self.revisions_to_keep) or None]`. When `revisions_to_keep == -1` (allowed by `Storage.set_revisions_to_keep` and `admin.vm.volume.Set.revisions_to_keep`), `-(-1)` evaluates to `+1`, slicing `revisions[:1]` instead of removing all or keeping all; non-security reliability quirk (snapshots are disabled when `-1`, so `_commit` is skipped on `stop`, only reachable if `import_data_end`/`import_volume` runs with `revisions_to_keep == -1`).
  - `ThinVolume.resize` (`lvm.py:754-764`): `size` validated as non-negative integer <= 19 decimal digits by `QubesDaemonAPI.validate_size` (`qubes/api/__init__.py:249-263`), and shrinking is blocked (`size < self.size`).
  - `ThinVolume.import_data` (`lvm.py:643-662`): `size` validated by `validate_size` (`internal.py:224`).
- Result: No cross-boundary security defects.

### b. Shared memory & double-fetch / TOCTOU
- Checked locations:
  - Module-global `size_cache` read/written across `await` boundaries: `ThinPool.setup` (`lvm.py:148-156`), `ThinVolume._commit` (`lvm.py:496-522`), `ThinVolume.create` (`lvm.py:540-541`), `ThinVolume.remove` (`lvm.py:548-566`), `ThinVolume.import_volume` (`lvm.py:596-639`), `ThinVolume.import_data` (`lvm.py:659-660`), `ThinVolume.import_data_end` (`lvm.py:673-681`), `ThinVolume.revert` (`lvm.py:736-741`), `ThinVolume.resize` (`lvm.py:778`), `ThinVolume.start` (`lvm.py:813-826`), `ThinVolume.stop` (`lvm.py:834-843`), `init_cache_coro` (`lvm.py:318-335`) / `reset_cache_coro` (`lvm.py:1019-1021`).
  - **Finding (`LEAD Q43-D-0068-01`)**: `init_cache_coro()` / `reset_cache_coro()` has no lock or monotonic sequence guard. Two concurrent volume operations on *different* volumes (which hold distinct per-volume `self._lock` objects) spawn overlapping `lvm lvs` subprocesses. A slower `lvs` spawned *before* an LVM rename/create/remove finishes *after* a faster `lvs` spawned *after* the mutation and overwrites `qubes.storage.lvm.size_cache` with a stale snapshot. In `ThinVolume._commit` (`lvm.py:512-519`), this can directly fail `assert self._vid_current == self.vid` (lvm.py:519), aborting commit cleanup (leaving stale `-back` revisions or failing `import_data_end` and triggering `_discard_import`), or cause `is_dirty()` / `vid_to_commit not in size_cache` (`lvm.py:496`) to silently drop a running VM's committed volume changes on shutdown, or cause `verify()` (`lvm.py:857`) to fail spuriously. Because any unprivileged qube can trigger concurrent `reset_cache_coro()` calls at will via default `@anyvm -> @dispvm` qrexec services (`90-default.policy`), this crosses the `guest -> dom0` boundary to interfere with another qube's volume lifecycle.
  - Also checked `ThinVolume.remove` (`lvm.py:548-566`): checks `self._vid_snap in size_cache`, then `os.path.exists("/dev/" + self._vid_import)`, then `os.path.exists(self.path)` with an early return at line 562 that skips `reset_cache_coro()` and `_volume_objects_cache.pop()` for snap_on_start/volatile volumes (minor reliability/cache-staleness bug; bounded by `max_dispid = 10000`).
  - Also checked `ThinVolume.import_volume` (`lvm.py:617-621`): `os.access(...)` check before `dd` invocation only chooses whether to prepend `sudo`, no privilege boundary crossed.

### c. Path, filename & filesystem safety
- Checked locations:
  - `ThinPool.init_volume` (`lvm.py:136`): `vid = "{!s}/vm-{!s}-{!s}".format(self.volume_group, vm_name, volume_config["name"])`. `vm_name` validated by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-86`) to `^[a-zA-Z][a-zA-Z0-9_.-]*$`, length <= 31, rejecting `-dm`, `Domain-0`, `none`, `default`. No `/`, `..` path traversal, or leading `-` possible.
  - `ThinVolume.path` (`lvm.py:371-373`), `ThinVolume.block_device` (`lvm.py:870-872`), `ThinVolume.encrypted_volume_path` (`lvm.py:882-885`): all construct `/dev/mapper/...` with LVM hyphen-doubling (`replace("-", "--").replace("/", "-")`). `encrypted_volume_path` appends `@crypt` (`@` is invalid in LVM VG/LV names, preventing collisions with real LVs).
  - `ThinVolume.revisions` (`lvm.py:390-405`): checks `revision_vid.startswith(self.vid + "-")`, `endswith("-back")`, and `revision_vid.count("-") <= 1` (`#4680` prefix-collision fix). Because `self.vid` ends in `-root`/`-private`/`-volatile` and another VM whose name starts with `vm1-root-` would add additional hyphens, the `count("-") > 1` check prevents cross-VM revision matching.
  - `ThinVolume.revert` (`lvm.py:732`): `old_path = "/dev/" + self.vid + "-" + revision`. Caller `admin.vm.volume.Revert` (`admin.py:450`) enforces `revision in volume.revisions` before calling `volume.revert(revision)`. Direct Python callers passing an arbitrary `revision` string are not validated inside `revert()` (previously noted in tracker patch `s5b` for dom0-local callers; not reachable from unprivileged qubes).
  - `ThinVolume.import_data` (`lvm.py:661`): returns `"/dev/" + self._vid_import`; `internal.py:228` enforces `" " not in path` before returning to `qubes-rpc/admin.vm.volume.Import`.
- Result: No cross-boundary path traversal or symlink issues.

### d. Protocol framing & escaping
- Checked locations:
  - `_parse_lvm_cache` (`lvm.py:257`): `json.loads(lvm_output)` parses structured JSON from dom0 `lvm lvs --reportformat=json`.
  - `ThinPool.config` (`lvm.py:107-116`): serialized by `admin.pool.Info` as `key=value\n`; `admin.pool.Add` splits payload with `.splitlines()` so pool config strings cannot contain newlines.
  - `ThinVolume.import_data` (`lvm.py:661`): `internal.py:228` enforces no spaces in `path` before space-delimited `"{} {}".format(size, path)` framing to `qubes-rpc/admin.vm.volume.Import`.
  - `ThinVolume.resize` (`lvm.py:755-759`): uses `%`-formatting with integer/string args only in exception message; `_process_lvm_output` (`lvm.py:980`) escapes `%` -> `%%`.
- Result: No protocol framing or injection defects.

### e. Command & option injection (Shell/C/Python)
- Checked locations:
  - `_init_cache_cmd` (`lvm.py:238-252`), `init_cache` (`lvm.py:298-315`), `init_cache_coro` (`lvm.py:318-335`): constant argv list executed with `subprocess.Popen` / `asyncio.create_subprocess_exec` (`shell=False`). Note: `environ = {"LC_ALL": "C.UTF-8", **os.environ}` at lines 300 and 320 puts `LC_ALL` before `**os.environ`, so an existing `LC_ALL` in dom0's environment overrides `C.UTF-8` (dom0-local bug only).
  - All LVM commands go through `qubes_lvm_coro` -> `_get_lvm_cmdline` (`lvm.py:905-960`), which executes via `asyncio.create_subprocess_exec` (no shell) and places `"--"` before positional LV/VG arguments on every action (`remove`, `clone`, `create`, `extend`, `activate`, `rename`).
  - `ThinVolume.import_volume` (`lvm.py:611-624`): executes `dd` via `asyncio.create_subprocess_exec` with `if=<src_path>` and `of=/dev/<_vid_import>` (no shell; requires `admin-local-rwx`).
  - Note on `qubes_lvm_coro` (`lvm.py:992`, outside chunk range): `blkdiscard -p 1G /dev/<cmd[1]>` lacks `--` before `/dev/<cmd[1]>`, but the path always starts with `/dev/`, so option injection is impossible.
- Result: No command or option injection defects.

### f. Policy, authorization & state machine
- Checked locations:
  - `ThinPool.init_volume` (`lvm.py:121-145`) and `ThinPool.get_volume` (`lvm.py:160-172`): `get_volume` never raises `KeyError` for unknown `vid`s; it constructs an uncached `ThinVolume`. In `admin.vm.volume.CloneTo` (`admin.py:495`), `self.enforce(src_volume in self.app.pools[str(src_volume.pool)].volumes)` calls `VolumesCollection.__contains__` -> `ThinPool.get_volume(vid)` -> always returns a `ThinVolume` (not `None`), bypassing the existence check in `admin.py:495`. However, `CloneFrom`/`CloneTo` requires `admin-local-rwx` (not granted to normal qubes), and `import_volume` fails cleanly in `lvm`/`dd` if the source LV no longer exists.
  - `ThinVolume.import_volume` (`lvm.py:591-597`): fast-path clone checks `src_volume.pool.thin_pool == self.pool.thin_pool` without comparing `volume_group`. If two different VGs have a thin pool with the same name (e.g., `vm-pool`), cross-VG `lvcreate --snapshot` fails with `StoragePoolException` (functional bug only, requires `admin-local-rwx`).
  - `ThinVolume._remove_revisions` (`lvm.py:454`): `assert rev_id != self._vid_current` compares bare `rev_id` (e.g. `1700000000-back`) against full `self._vid_current` (`vg/vm-name-vol-1700000000-back`), so the safety assertion is ineffective (never trips). However, `_commit` asserts `self._vid_current == self.vid` at line 519 before calling `_remove_revisions()`, and `remove()` intends to remove all revisions anyway.
  - `ThinVolume.start` (`lvm.py:815-822`): when `save_on_stop=True` and `is_dirty()` is True, line 822 calls `self._activate()`, which activates `self._vid_current` instead of `self._vid_snap` (even though `block_device()` hands libvirt `self._vid_snap`). Also when `snapshots_disabled=True` (`revisions_to_keep == -1`), `start()` skips `_snapshot()` and never calls `_activate()` on `self.vid`. Both are dom0-local functional bugs, not cross-boundary security defects.
  - `ThinVolume._commit` (`lvm.py:473-523`) + `init_cache_coro` (`lvm.py:318-335`): cross-volume state-machine race via unsynchronized global `size_cache` -> recorded as **LEAD Q43-D-0068-01**.

### g. Network & firewall
- Status: Not applicable (`qubes/storage/lvm.py` performs no networking or firewall configuration).

### h. Error paths & resource exhaustion
- Checked locations:
  - `ThinVolume.remove` (`lvm.py:561-568`): returns early at line 562 when `not os.path.exists(self.path)`, skipping `reset_cache_coro()` (even if `_vid_snap` or `_vid_import` or revisions were removed above) and skipping `self.pool._volume_objects_cache.pop(self.vid, None)`. For every DispVM teardown (`root`/`private` are `snap_on_start` and have no `self.path`; `volatile` was removed in `stop()`), the 3 `ThinVolume` objects remain in `ThinPool._volume_objects_cache` until that `dispXXXX` ID is reused. Bounded by `qubes.config.max_dispid = 10000` (at most 30,000 dict entries), so not an unbounded OOM DoS, but a real reliability/memory-retention bug.
  - `ThinVolume.import_volume` (`lvm.py:607-639`) and `ThinVolume.import_data_end` (`lvm.py:671-676`): properly wrap commit/copy in `try/except` and call `_discard_import()`, and `import_volume` calls `src_volume.export_end(src_path)` in `finally`.
  - `ThinVolume.start` (`lvm.py:814-826`) and `ThinVolume.stop` (`lvm.py:833-843`): refresh cache in `finally`.
  - `ThinVolume.usage` (`lvm.py:890`) / `ThinPool.usage` (`lvm.py:205`): call synchronous `refresh_cache()` which blocks the `qubesd` asyncio event loop with `subprocess.Popen` (`init_cache`) if `size_cache_time + 30 < time.monotonic()`. Reachable by `backup-restore-mgmt` via `admin.vm.volume.Info`, but throttled to at most once per 30 seconds.
  - Concurrent `init_cache_coro` / `reset_cache_coro` race under DispVM churn: recorded as **LEAD Q43-D-0068-01**.

### i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-050`: TemplateVM reinstall not resetting private volume (unrelated).
  - `QSB-078` / `qubes-issues#11413` / `qubes-core-admin-linux#255`: LVM devices-file filtering against guest-forged PV/VG headers (lvm.conf / dracut layer, not `lvm.py` code).
  - `ADV:02-MEDIUM-paranoid-backup-restore...` / `qubes-core-admin#1032` / `qubes-issues#11358`: paranoid backup-restore tag persistence (orthogonal to `lvm.py`).
  - Tracker patch `patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-r43.patch` (Patch 5/7): validates `revision` against `self.revisions` inside `ThinVolume.revert()` (already tracked; dom0-local defense-in-depth since `admin.vm.volume.Revert` already checks `untrusted_revision in snapshots`).
  - No prior QSB, advisory, issue, or PR covers the unsynchronized global `size_cache` stale-overwrite race in `init_cache_coro` / `reset_cache_coro` / `ThinVolume._commit` (`LEAD Q43-D-0068-01`).
