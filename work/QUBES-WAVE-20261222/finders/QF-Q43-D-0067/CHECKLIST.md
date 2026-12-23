# Bug-Class Sweep Checklist: Q43-D-0067 (`qubes-core-admin/qubes/storage/file.py:1-739`)

## a. C memory & integer safety
- Checked: `bytes_used` (`:59-64`), `FilePool.revisions_to_keep` setter (`:171-178`), `FilePool.size`/`usage` (`:227-241`), `FileVolume.revisions_to_keep` setter (`:274-280`), `FileVolume._resize_snapshot_dev` (`:325-346`), `FileVolume.resize` (`:348-391`), `create_sparse_file` (`:643-653`), `get_disk_usage_one` (`:656-668`).
- Finding: Clean (no C code; Python arbitrary-precision integers prevent arithmetic overflow). `FilePool.revisions_to_keep.setter` (`:171-178`) lacks a `< -1` lower-bound check, but `admin.pool.Set.revisions_to_keep` (`api/admin.py:836`) and `FileVolume.revisions_to_keep.setter` (`:276`) enforce `>= -1`. `r43` rejects volume shrinking at `:366-372`.

## b. Shared memory & double-fetch / TOCTOU
- Checked: `FileVolume.start` (`:481-531`), `FileVolume._destroy_blockdev` (`:289-293`), `FileVolume.import_volume` (`:428-447`), `create_sparse_file` (`:643-653`), `get_disk_usage` (`:671-694`).
- Finding: Clean for cross-boundary attacks (no shared memory, grant rings, QubesDB, or XenStore reads; all files live in dom0-owned directories). Non-security reliability notes: `FileVolume.start` (`:506-515`) checks `path_source_cow` and computes `_block_device_path()` outside `async with _lock`, which can race with a concurrent template `commit()`; `FileVolume.import_volume` lacks `@Volume.locked` around `path_import` staging (requires local-rwx).

## c. Path, filename & filesystem safety
- Checked: `_dev_path` (`:50-53`), `FilePool.__init__` (`:106-115`), `FilePool.init_volume` (`:127-153`), `FilePool.setup` (`:183-188`), `FilePool._vid_prefix` (`:190-202`), `FileVolume.__init__` (`:259-268`), `FileVolume.create` (`:282-287`), `FileVolume.path`/`path_cow`/`path_import` (`:553-568`), `create_sparse_file` (`:643-653`), `get_disk_usage` (`:671-694`), `create_dir_if_not_exists` (`:697-703`), `_remove_if_exists` (`:727-732`).
- Finding: Clean. `vm.name` is strictly validated by `qubes.vm.validate_name` (`vm/__init__.py:44-95`: `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, max 31 chars, no `/`, no leading `.` or `-`), `subdir` is fixed (`appvms`/`vm-templates`), and volume names are fixed VM volume keys. `FilePool.dir_path` comes only from trusted `qubes.xml` or `admin.pool.Add` (global-rwx, dom0-only under defaults). `get_disk_usage` uses `os.lstat` and `os.walk(followlinks=False)`. `create_sparse_file` applies permissions via `os.fchmod` on the open fd.

## d. Protocol framing & escaping
- Checked: `FileVolume._resize_snapshot_dev` (`:325-346`), `FileVolume.resize` (`:377-387`), `FileVolume._block_device_path` (`:583-601`), `FileVolume.block_device` (`:603-610`), `FileVolume.revisions` (`:612-624`).
- Finding: Clean. No protocol parsers or shell/XML string interpolation. `resize` anchors loop-device extraction with `\A(/dev/loop\d+):\s` (`:382`). `_block_device_path` formats only stat integers or returns validated pool paths; `script` is always `None`, avoiding libvirt XML injection (QSB-066).

## e. Command & option injection (Shell/C/Python)
- Checked: `FileVolume._destroy_blockdev` (`:293`), `FileVolume._resize_snapshot_dev` (`:328,343,345`), `FileVolume.resize` (`:378,387`), `FileVolume.start` (`:515-529`), `copy_file` (`:719-720`), plus invoked scripts `linux/system-config/create-snapshot` and `destroy-snapshot`.
- Finding: Clean. All subprocess calls use argument lists without a shell. `CREATE_SCRIPT` and `DESTROY_SCRIPT` receive validated paths and use `--` with `stat`/`losetup`/`dmsetup`. Minor hardening notes (non-exploitable under default absolute dom0 `dir_path`): `copy_file` (`:719`), `resize` (`:378`), and `_resize_snapshot_dev` (`:328,343,345`) omit `--` before path arguments, and `FilePool.__init__` (`:114`) uses `normpath` rather than `abspath`.

## f. Policy, authorization & state machine
- Checked: default qrexec policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-default.policy`, `admin-global-rwx`, `admin-local-rwx`), `api/admin.py`, `api/internal.py`, `ext/backup_restore.py`, and all `FileVolume` state transitions (`:270-640`).
- Finding: Clean for cross-boundary security defects. Reachable untrusted paths under defaults are `@tag:backup-restore-mgmt` (`admin.vm.Create.*`, `admin.vm.volume.Import*`, `admin.vm.volume.Set.revisions_to_keep` on `@tag:backup-restore-in-progress`) and `@dispvm` creation (`admin.vm.CreateDisposable`); none allow escaping VM-scoped volume operations or affecting dom0/other qubes.
- Non-security state-machine defects noted:
  - `FileVolume.start` (`:489`) sets `_export_lock = _marker_running` before fallible calls and never clears it on error, while `QubesVM.start` (`vm/qubesvm.py:1477-1487`) does not call `storage.stop()` when `storage.start()` raises.
  - `FileVolume.is_outdated` (`:305-306`) always returns `False`, so `DispVM.is_preload_outdated()` (`vm/dispvm.py:465`) does not detect stale volumes on legacy `FilePool` with opt-in preloaded disposables.
  - `FileVolume.resize` (`:388`) invokes `_resize_snapshot_dev` when `save_on_stop=True` without checking `not self.snapshots_disabled`.
  - `FileVolume.import_data_end` (`:463`) replaces `self.path` without clearing any pre-existing `self.path_cow`.

## g. Network & firewall
- Checked: entire file `qubes/storage/file.py:1-739`.
- Finding: Not applicable; module contains only local dom0 file/device-mapper storage logic with no network, routing, or firewall code.

## h. Error paths & resource exhaustion
- Checked: `FilePool.init_volume` (`:152`), `FileVolume.remove` (`:295-303`), `FileVolume.is_dirty` (`:308-323`), `FileVolume.import_volume` (`:437-446`), `FileVolume.start` (`:481-531`), `create_sparse_file` (`:643-653`), `get_disk_usage` (`:671-694`).
- Finding: Clean for cross-boundary DoS. All open files use context managers; `FilePool._volumes` removes entries on `FileVolume.remove` (`:297`); `is_dirty()` reads at most 256 KiB; `create-snapshot` reuses existing loop devices via `losetup --nooverlap`. Minor local reliability defects: `create_sparse_file` (`:650-653`) leaves a 0-byte file if `fh.truncate(size)` fails (e.g. `EFBIG` on oversized `ImportWithSize`, confined to the restored VM); `FileVolume.remove` (`:298-303`) does not unlink `path_import` and aborts before unlinking `self.path` if `stop()` raises `FileNotFoundError` on a missing cow file (VM directory is still removed by `QubesVM.remove_from_disk`).

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `r43` vs `r44` diff for `qubes-core-admin/qubes/storage/file.py`.
- Finding: Clean. No historical QSB or tracker advisory applies to `qubes/storage/file.py`. Verified QSB-066 (libvirt XML injection) does not affect `FileVolume.block_device()`, verified paranoid backup restore paths (`85-admin-backup-restore.policy`, related to `#1032`/`#1033`) cannot cross dom0 boundaries in `file.py`, and confirmed `file.py` never mounts or parses guest filesystems (unlike the ZFS auto-import issue `ADV:76`). `r44` contains no security fixes absent from `r43` (only removes dead `check_block_dev_exists`, removes the shrink check in `resize`, and deduplicates `get_disk_usage*` into `qubes.utils`).
