# Whole-Chunk Security Sweep Checklist — Q43-D-0070

Target: `qubes-core-admin/qubes/storage/reflink.py:1-592` (tree `r43`, class `R43D`, 50 functions).
Cross-checked against `r44` (`qubes-core-admin/qubes/storage/reflink.py:1-586`), `qubes/storage/__init__.py`, `qubes/api/admin.py`, `qubes/api/internal.py`, `qubes-rpc/admin.vm.volume.Import`, `qubes-rpc-policy/*`, `qubes/ext/backup_restore.py`, `qubes/utils.py`, sibling storage drivers (`file.py`, `lvm.py`, `zfs.py`, `callback.py`), and `/srv/lanes/qubeswave/history.tsv`.

## a. C Memory & Integer Safety
- **Checked:** `reflink.py:1-592` (pure Python; no C/ctypes/FFI buffers). Inspected both `fcntl.ioctl` calls: `LOOP_SET_CAPACITY = 0x4C07` (`reflink.py:45,530`) and `FICLONE = {"x86_64": 0x40049409, "ppc64le": 0x80049409}[platform.machine()]` (`reflink.py:48-51,536`). Inspected `size` arithmetic/truncation in `ReflinkPool.usage_details` (`:148-149`), `ReflinkVolume.usage` (`:444`), `_resize_file` (`:503`), `_create_sparse_file` (`:510`), and `_copy_file` (`:572`), plus `revisions_to_keep` handling in `_add_revision` (`:313`) and `_prune_revisions` (`:325-327`).
- **Found:** No security defects. Both ioctl constants match Linux `<linux/loop.h>` and `<linux/fs.h>`. Out-of-range 64-bit `size` values (e.g., `> 2**63 - 1`, possible via 19-digit `validate_size` in `qubes/api/__init__.py:259` on `admin.vm.volume.ImportWithSize`) raise `OverflowError` in `tmp_io.truncate(size)`, cleanly caught by `qubes.utils.replace_file` (`qubes/utils.py:268-273`) which deletes the temp file.
- **Non-security functional bug noted:** When `revisions_to_keep == -1` (`snapshots_disabled`), `_add_revision` (`reflink.py:313`) checks `== 0` instead of `<= 0`, `_prune_revisions` (`reflink.py:327`) evaluates `[:-(-1) or None]` as `[:1]` (removing only 1 oldest revision instead of all), and `_import_data_end_unlocked` (`reflink.py:389`) invokes `_commit` unconditionally (unlike `stop()` at `:293-296`). Also `ReflinkPool.__init__` (`:73-89`) does not coerce `revisions_to_keep` to `int` (deferred until `Volume.__init__`). Neither crosses a security boundary.

## b. Shared Memory & Double-Fetch (TOCTOU)
- **Checked:** No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads exist in `reflink.py`. Audited filesystem TOCTOU windows in:
  - `_update_loopdev_sizes` (`reflink.py:521-530`): reads `/sys/block/loop[0-9]*/loop/backing_file` then opens `/dev/loopN` read-only for `LOOP_SET_CAPACITY`.
  - `_copy_file` (`reflink.py:555-573`): opens `src` as `src_io` for `FICLONE`, then passes path `src` to `cp --sparse=always -- src tmp_io.name` on fallback.
  - `ReflinkVolume.start` (`reflink.py:272-276`): hardlinks `self.source._path_clean` without holding `self.source._lock`.
  - `ReflinkVolume.import_data` / `import_data_end` (`reflink.py:377-392`): lock released between `import_data` and `import_data_end` while `qubes-rpc/admin.vm.volume.Import` runs `dd`.
- **Found:** No security defects. All file paths live in dom0-only directories inaccessible to guests. `source._path_clean` is replaced atomically via `os.rename`, and `start()` always creates a new CoW `_path_dirty` inode for guests. Concurrent `admin.vm.volume.Import` calls from `@tag:backup-restore-mgmt` can only target `@tag:backup-restore-in-progress` VMs (blocked from starting by `qubes/ext/backup_restore.py:37` and whose entire contents the caller already controls).
- **Non-security functional quirks noted:** (1) Unlike `ThinVolume.import_data` (`lvm.py:646-651`) and `ZFSVolume.import_data` (`zfs.py:2651-2656`), `ReflinkVolume.import_data` (`:379-385`) lacks `is_dirty()` and concurrent-import guards; importing into a halted-but-dirty crashed VM leaves stale `_path_dirty`. (2) If a `snapshots_disabled` source volume starts while a dependent `snap_on_start` volume is running, `source` mutates its inode in place (`reflink.py:269`), causing `ReflinkVolume.is_outdated` (`:250-258`) to falsely return `False`.

## c. Path, Filename & Filesystem Safety
- **Checked:** `ReflinkPool.__init__` (`:88`), `ReflinkPool.setup` (`:91-104`), `ReflinkPool.init_volume` (`:106-122`), `ReflinkVolume.__init__` (`:171-178`), `_remove_incomplete_images` (`:245-248`), `_path_revision` (`:411-417`), `revisions` (`:424-431`), `_replace_file` (`:448-452` + `qubes/utils.py:245-274`), `_hardlink_file` (`:464-469`), `_create_dir` (`:472-483`), `_remove_empty_dir` (`:486-497`), `is_supported` (`:581-592`).
- **Found:** Clean.
  - `init_volume` asserts `vm.dir_path_prefix in ["appvms", "vm-templates"]` (`:109-111`), `vm.name` is validated by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-89`: `^[a-zA-Z][a-zA-Z0-9_.-]*$`, len <= 31, no `/`, no leading `.`/`-`), and `volume_config["name"]` is class-defined (`root`, `private`, `volatile`, `kernel`), preventing path traversal or cross-qube `vid` collisions.
  - `glob.escape` is applied before wildcards in `_remove_incomplete_images` (`:246`) and `revisions` (`:427`).
  - `_path_revision` (`:413-416`) resolves revisions strictly through `self.revisions` keys (from dom0 directory listing), and `admin.vm.volume.Revert` (`qubes/api/admin.py:451`) checks membership beforehand.
  - `_replace_file` uses `tempfile.NamedTemporaryFile(delete=False)` in the destination directory, sets `0o600` via `os.fchmod`, fsyncs, and atomically renames; `is_supported` uses unlinked `tempfile.TemporaryFile`.
  - `_create_dir` uses non-recursive `os.mkdir` with `os.path.isdir` check; `_remove_empty_dir` uses `os.rmdir` only.
  - `admin.pool.Add` (`dir_path`) is denied by default (`qubes-rpc-policy/admin-global-rwx` is empty).

## d. Protocol Framing & Escaping
- **Checked:** `ReflinkPool.config` (`:133-141`), `ReflinkVolume.import_data` (`:377-385`) interaction with `qubes/api/internal.py:226-239` and `qubes-rpc/admin.vm.volume.Import:49-71`, and `admin.pool.Info` (`qubes/api/admin.py:722`).
- **Found:** Clean. No wire protocol parsing, XML generation, or regex construction inside `reflink.py`. `internal.py:227` enforces `" " not in path` before framing `"{} {}".format(size, path)`, and `admin.pool.Add` splits payload on line breaks (`admin.py:755`), preventing newline injection into `ReflinkPool.config`.

## e. Command & Option Injection (Shell/C/Python)
- **Checked:** All subprocess/exec/shell/eval surfaces in `reflink.py:1-592`.
- **Found:** Clean. Only one external command invocation exists: `_copy_file` (`reflink.py:563-568`) executes `subprocess.run(["cp", "--sparse=always", "--", src, tmp_io.name], stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False)` with argv list (`shell=False`), `--` option terminator, and dom0-controlled absolute paths. No `eval`, `exec`, `os.system`, `popen`, or untrusted environment variables.

## f. Policy, Authorization & State Machine
- **Checked:** Qrexec policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `admin-{global,local}-{ro,rwx}`), `qubes/api/admin.py`, `qubes/api/internal.py`, `qubes/ext/backup_restore.py`, `qubes/storage/__init__.py`, `qubes/vm/dispvm.py`, and decorator/lock ordering across all `ReflinkVolume` methods (`reflink.py:205-409`).
- **Found:** Clean.
  - All `admin.pool.*` and destructive `admin.vm.volume.*` (`Resize`, `Revert`, `CloneFrom`, `CloneTo`, `Clear`, `Set.rw`, `Set.ephemeral`) endpoints are denied by default.
  - Only `@tag:backup-restore-mgmt` (during paranoid backup restore) can reach `init_volume`, `create`, `import_data`, `import_data_end`, `size`, `usage`, `is_outdated`, and `set_revisions_to_keep`, scoped to `@tag:backup-restore-in-progress` VMs which `BackupRestoreExtension` prevents from starting.
  - Ordinary AppVMs can only trigger DispVM volume lifecycle (`init_volume`, `create`, `verify`, `start`, `stop`, `remove`) via allowed DispVM services; `start()` guarantees CoW isolation via `_copy_file` to `_path_dirty` (new inode) and `stop()`/`remove()` clean up all per-DispVM files, preventing guest-to-template writes and cross-DispVM data leakage.
  - `@qubes.storage.Volume.locked` correctly wraps `@_coroutinized` on all mutating volume methods (`create`, `remove`, `start`, `stop`, `revert`, `resize`, `import_data`, `import_data_end`, `import_volume`). `remove()` pops `self.vid` from `self.pool._volumes` (`:232`).

## g. Network & Firewall
- **Checked:** `reflink.py:1-592`.
- **Found:** Not applicable — no networking, routing, interface, conntrack, DNS, proxy, or firewall rules exist in this module.

## h. Error Paths & Resource Exhaustion
- **Checked:** Exception cleanup and FD/temp-file/directory handling in `ReflinkPool.setup` (`:93-103`), `ReflinkVolume._update_precache` (`:180-186`), `ReflinkVolume.import_volume` (`:394-409`), `_replace_file` (`:448-452` / `qubes/utils.py:259-273`), `_update_loopdev_sizes` (`:521-530`), `_attempt_ficlone` (`:533-546`), `_copy_file` (`:549-578`), and `is_supported` (`:581-592`).
- **Found:** Clean. Every file descriptor is managed by `with` blocks; temp files are unlinked on exception; `_update_precache` deletes `_path_precache` before `yield` so failures never leave stale precache; `import_volume` always runs `export_end` and `_import_data_end_unlocked` in `finally`; `_attempt_ficlone` propagates real I/O/space errors (`ENOSPC`, `EIO`, `EPERM`).
- **Minor non-security quirk noted:** `is_supported` (`reflink.py:591`) calls `src_io.write(b"foo")` without `src_io.flush()` before `ioctl(FICLONE)`, so buffered bytes are not yet flushed to the kernel fd during the probe.

## i. Historical QSB & Duplicate Check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/` (advisories and `audit/phase1/core-admin.md`), plus full `diff -u` between `r43` and `r44` of `qubes-core-admin/qubes/storage/reflink.py`.
- **Found:** No historical QSBs or tracker advisories target `qubes/storage/reflink.py`. Past related items (`QSB-050`, `QSB-051`, `QSB-066`, `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`, `ADV:67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore`, `ADV:76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools`, `QubesOS/qubes-issues#11413`) concern other components or storage drivers. The `r43` vs `r44` diff contains only Python modernization (`_coroutinized` -> `_async_thread`/`asyncio.to_thread`, f-strings, `dict` instead of `OrderedDict`, `capture_output=True`) and a no-op optimization (`size != self.size`) in `resize()`.
