# Bug-Class Sweep Checklist: Q44-G-0123 (`qubes-core-admin/qubes/storage/reflink.py:1-586`)

Whole-chunk second-pass review across all 586 lines and 50 functions of `qubes-core-admin/qubes/storage/reflink.py` (tree `r44`, compared with `r43`, sibling storage drivers `file.py`/`lvm.py`/`zfs.py`, `qubes/storage/__init__.py`, `qubes/api/admin.py`, `qubes/api/internal.py`, `qubes-rpc/admin.vm.volume.Import`, `qubes-rpc-policy/*`, `qubes/vm/dispvm.py`, `qubes/vm/templatevm.py`, and `qubes/utils.py`).

## a. C memory & integer safety
- **Scope:** Pure Python module (`reflink.py:1-586`). No C code, ctypes, or raw pointer math.
- **Checked:**
  - Hardcoded Linux `ioctl` constants (`reflink.py:43-50`): verified `LOOP_SET_CAPACITY = 0x4C07` against `/usr/include/linux/loop.h:111` and `FICLONE = 0x40049409` (`_IOW(0x94, 9, int)`) on `x86_64` against `/usr/include/linux/fs.h:195` and `0x80049409` on `ppc64le`. (Note: `platform.machine()` lookup lacks `aarch64`, raising `KeyError` on unsupported architectures; Qubes OS targets `x86_64`.)
  - Integer size arguments passed to `truncate(size)` in `_resize_file` (`reflink.py:494-498`), `_create_sparse_file` (`reflink.py:501-505`), and `_copy_file` (`reflink.py:565-566`): Admin API callers (`admin.py:670`, `internal.py:231-235`) validate non-negative integers via `validate_number`; `admin.vm.volume.ImportWithSize` caps payload size line to `--max-bytes=21`. Values exceeding `off_t` (`2^63-1`) raise `OverflowError` or `OSError(EFBIG)` cleanly inside `_replace_file`, which unlinks the temporary file in its `except:` handler (`qubes/utils.py:248-253`).
  - Integer revision parsing in `ReflinkVolume.revisions` (`reflink.py:424`) and `_next_revision` (`reflink.py:418`): only parses filenames created by dom0 in `/var/lib/qubes/...`.
- **Result:** Clean (no security defects).

## b. Shared memory & double-fetch
- **Scope:** No vchan, Xen grant tables, X11 SHM, QubesDB, or XenStore reads/writes.
- **Checked:**
  - Cross-domain backing image isolation in `ReflinkVolume.start` (`reflink.py:258-281`): `snap_on_start` volumes hardlink `self.source._path_clean` to `self._path_clean` and then copy `self._path_clean` to `self._path_dirty` via `_copy_file` (new inode with CoW extents or full copy); `save_on_stop` volumes run from `_path_dirty` (copied/renamed from precache or clean image) so `_path_clean` is never mutated while running under default `revisions_to_keep >= 0`.
  - `_update_loopdev_sizes` (`reflink.py:515-524`): reads kernel-owned dom0 `/sys/block/loop[0-9]*/loop/backing_file` and opens `/dev/loopN` for `LOOP_SET_CAPACITY`; untrusted guests cannot forge dom0 sysfs `backing_file` entries.
  - Guest disk contents are never parsed, mounted, or inspected by `reflink.py` (raw file syscalls and `cp --sparse=always` only).
- **Result:** Clean (no cross-boundary security defects).

## c. Path, filename & filesystem safety
- **Checked:**
  - Pool path (`ReflinkPool.__init__`, `reflink.py:85`): `os.path.abspath(dir_path)` from trusted `qubes.xml` or global-admin `admin.pool.Add` (denied to untrusted qubes by default `admin-global-rwx`).
  - Volume path construction (`ReflinkPool.init_volume`, `reflink.py:103-119`; `ReflinkVolume.__init__`, `reflink.py:169-176`):
    - `vm.dir_path_prefix` asserted in `["appvms", "vm-templates"]` (`reflink.py:106-108`) matching dom0 udev ignore rules.
    - `vm.name` validated by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-86`) to `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, length <= 31, cannot start with `.`, `-`, `_`, or digit, cannot contain `/`.
    - `volume_config["name"]` restricted to fixed VM volume names (`root`, `private`, `volatile`, `kernel`, `private-changes`); `vid` cannot be supplied by untrusted Admin API callers (`admin.py:1601-1695`).
  - Revision path construction (`ReflinkVolume._path_revision`, `reflink.py:407-413`; `revisions`, `reflink.py:420-425`): `admin.vm.volume.Revert` restricts chars to `[A-Za-z0-9:-_.]` and checks membership in `volume.revisions` (`admin.py:553-564`); `_path_revision` resolves timestamp through `self.revisions[revision]` (on-disk keys only), preventing path traversal.
  - Tempfile creation & permissions (`_replace_file`, `reflink.py:442-446`; `qubes/utils.py:225-254`; `is_supported`, `reflink.py:582-586`): `tempfile.NamedTemporaryFile(dir=tmp_dir, prefix=prefix, delete=False)` (O_CREAT|O_EXCL, 0600), explicit `os.fchmod(..., 0o600)`, `os.fsync`, atomic `os.rename`, and guaranteed removal on exception; `is_supported` uses unlinked `tempfile.TemporaryFile`.
  - Directory creation/removal (`_create_dir`, `reflink.py:466-477`; `_remove_empty_dir`, `reflink.py:480-491`): single-level `os.mkdir` (checks `os.path.isdir` on `FileExistsError`) and non-recursive `os.rmdir`.
  - Glob escaping (`_remove_incomplete_images`, `reflink.py:241`; `revisions`, `reflink.py:422`): both use `glob.escape(...)`.
  - **Non-security functional/reliability bug noted (`reflink.py:241`):** `_remove_incomplete_images` runs `glob.iglob(glob.escape(self._path_vid) + "*.img*~*")`. In R4.4, `DispVM._update_ephemeral_storage` (`qubes/vm/dispvm.py:525`) adds a `"private-changes"` volume in the same VM directory as `"private"`. Because `Storage.start()` (`qubes/storage/__init__.py:847-858`) runs all `vol.start()` coroutines concurrently via `void_coros_maybe` (`qubes/utils.py:346-358`) and each `ReflinkVolume.start()` executes in a thread under its own `Volume._lock`, `private`'s `private*.img*~*` glob matches `private-changes-dirty.img~<rand>` while `private-changes.start()` is creating it, causing `os.rename` to fail with `FileNotFoundError` and aborting DispVM startup. Not a security defect (does not fail open or leak data, affects only startup of the same opt-in `ephemeral-storage` DispVM).
- **Result:** Clean for security; one R4.4 functional concurrency bug noted above.

## d. Protocol framing & escaping
- **Checked:**
  - `ReflinkVolume.import_data` returns `self._path_import` to `internal.vm.volume.ImportBegin` (`qubes/api/internal.py:237-250`), which enforces `" " not in path` before formatting `"{} {}".format(size, path)` for `qubes-rpc/admin.vm.volume.Import`. Because `vm.name`, `dir_path_prefix`, and volume names forbid whitespace and newlines (and dom0 pool `dir_path` is trusted), no delimiter injection occurs.
  - `ReflinkPool.config`, `usage_details`, `ReflinkVolume.revisions`: formatted by `admin.py` using validated keys/numeric values without untrusted newline injection.
- **Result:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - Only one subprocess invocation exists in the entire chunk: `_copy_file` (`reflink.py:558-562`) runs `subprocess.run(["cp", "--sparse=always", "--", src, tmp_fh.name], capture_output=True, check=False)`.
  - Uses argv list (no `shell=True`), passes explicit `"--"` option terminator before `src` and `tmp_fh.name`, checks `returncode != 0`, and never incorporates untrusted arguments or environment variables.
  - No `os.system`, `popen`, `eval`, `exec`, or dynamic imports.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - Mapped all Admin API entry points in `qubes/api/admin.py`, `qubes/api/internal.py`, and `qubes-rpc-policy/*`:
    - `admin.pool.*` (`Add`, `Remove`, `Info`, `UsageDetails`, `Set.*`): `scope="global"` (`admin-global-rwx`/`ro`), denied to all untrusted qubes under Qubes OS defaults.
    - `admin.vm.volume.{Resize,Revert,CloneFrom,CloneTo,Clear,Set.rw,Set.ephemeral}`: `admin-local-rwx`, denied to untrusted qubes under defaults.
    - `85-admin-backup-restore.policy` allows untrusted `@tag:backup-restore-mgmt` DispVM during paranoid backup restore to call `admin.vm.Create*/CreateInPool*`, `admin.vm.volume.{Import,ImportWithSize,Info,List,Set.revisions_to_keep}` ONLY against newly created `@tag:backup-restore-in-progress` target VMs (which `BackupRestoreExtension` blocks from starting).
  - **Non-security functional/reliability bugs noted:**
    1. `_commit` / `_add_revision` / `_prune_revisions` (`reflink.py:298-320`): `_import_data_end_unlocked` (`reflink.py:382`) calls `self._commit(self._path_import)` without checking `self.snapshots_disabled` (unlike `stop()` at line 287). Inside `_add_revision` (line 306), `if self.revisions_to_keep == 0:` fails to catch `-1`, and `_prune_revisions` (line 319) slices `[: -keep or None]`, which evaluates to `[:1]` when `keep == -1`, leaving excess prior revisions on disk instead of pruning all. Same in `r43`. No cross-boundary security impact (`backup-restore-mgmt` can only call `Set.revisions_to_keep` and `Import*` on restored VMs it already controls).
    2. `import_data` (`reflink.py:371-379`) and `import_volume` (`reflink.py:388-405`): unlike `ThinVolume` (`lvm.py:582,646,651`) and `ZFSVolume` (`zfs.py:2615,2645,2650`), `ReflinkVolume` does not reject `self.is_dirty()` or concurrent imports on `self._path_import`. If a halted VM was left with a stale `_path_dirty` (e.g., after dom0 power loss or failed `stop()`), `import_data`/`Clear`/`import_volume` overwrites `_path_clean` while leaving `_path_dirty` intact, causing the next `start()` (`reflink.py:267`) to boot stale `_path_dirty`. Also, concurrent `admin.vm.volume.Import*` calls race on `_path_import` because `self._lock` is released while `dd` runs. No cross-boundary escape under defaults (`backup-restore-mgmt` only imports into newly created halted VMs).
    3. `is_outdated` (`reflink.py:245-253`) with non-default `TemplateVM` `snapshots_disabled`: `AppVM.start()` hardlinks `TemplateVM._path_clean` to `AppVM._path_clean`; unlike `dvmtemplate.py:124-143`, `TemplateVM` does not block starting while `AppVM`s run, so `TemplateVM` renaming `_path_clean -> _path_dirty -> _path_clean` mutates the same inode in place and causes `is_outdated()` (`st_ino`, `st_dev`) to return a false negative. Non-default config (`revisions_to_keep = -1` on TemplateVM) and `AppVM`'s running `_path_dirty` remains CoW-isolated.
- **Result:** Clean for security; three functional/reliability state-machine issues documented above.

## g. Network & firewall
- **Scope:** Not applicable (`reflink.py` performs local dom0 filesystem storage operations only; no networking, firewall, routing, DNS, or socket code).
- **Result:** Clean (N/A).

## h. Error paths & resource exhaustion
- **Checked:**
  - File descriptors: every `open()`, `TemporaryFile()`, and `_replace_file()` is managed via `with` context managers; `qubes.utils.fsync_path` closes its fd in `finally`.
  - Locks: all mutating volume operations (`create`, `remove`, `start`, `stop`, `revert`, `resize`, `import_data`, `import_data_end`, `import_volume`) serialize on `self._lock` (`@Volume.locked` outside `@_async_thread`), preventing concurrent lock release before worker thread completion.
  - Cleanup on error: `_replace_file` removes temporary files on exception (`utils.py:248-253`); `_update_precache` deletes `_path_precache` before `yield` so failures never leave stale precache (`reflink.py:180-183`); `import_volume` guarantees `src_volume.export_end(src_path)` and `_import_data_end_unlocked(success)` in nested `finally` blocks (`reflink.py:392-404`); `ReflinkPool.setup` removes a newly created empty pool dir if `is_supported` fails (`reflink.py:90-98`).
  - Minor error-path ordering note (non-security): `_commit` (`reflink.py:298-303`) calls `_add_revision()` and `_prune_revisions()` before `fsync_path(path_from)` and `_rename_file(path_from, self._path_clean)`, so a missing `path_from` (e.g., from concurrent `Import` race) mutates revisions before raising `FileNotFoundError`.
  - Resource exhaustion: ordinary guests cannot invoke `ImportWithSize` or create arbitrary revisions (`_prune_revisions` bounds revisions to `revisions_to_keep` on stop). `@tag:backup-restore-mgmt` is explicitly authorized to create VMs and import full disk images into dom0 storage during restore, so disk usage on the restore pool is inherent to its authorized role.
- **Result:** Clean for security.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-050` (TemplateVM reinstall not resetting private volume): unrelated to `reflink.py` internals.
  - `QSB-078` (Linux PV frontends & LVM misconfiguration scanning loop devices) and prior audit items `QubesOS/qubes-issues#11413` (`EXP-U25/finding-03`: Btrfs install missing `/etc/lvm/devices/system.devices`) and `EXP-U25/finding-04` (dracut/libblkid probing loop devices during dom0 kernel update): both concern dom0 LVM/libblkid configuration for loop-backed pools (Btrfs `file-reflink` and `file`), NOT defects inside `reflink.py`. `reflink.py:104-108` specifically enforces `vm.dir_path_prefix in ["appvms", "vm-templates"]` to stay within `/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules`.
  - `r43` vs `r44` diff (`reflink.py`, 592 lines in `r43` vs 586 in `r44`): refactoring from `_coroutinized` (`run_in_executor`) to `_async_thread` (`asyncio.to_thread`), f-strings, `dict` instead of `OrderedDict`, `size != self.size` skip in `resize`, and `capture_output=True` in `_copy_file`. No security regressions introduced in `r44`.
- **Result:** Clean; no unresolved QSB variants or duplicates in `reflink.py`.
