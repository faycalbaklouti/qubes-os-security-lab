# Bug-Class Sweep Checklist: Q43-D-0065

Chunk: `Q43-D-0065` | tree `r43` | `qubes-core-admin/qubes/storage/__init__.py:901-1269` (369 lines, 37 functions; identical to `r44` lines 909-1277).

## a. C memory & integer safety
- Checked: Pure Python module; no C code, FFI, `ctypes`, or manual buffer management in lines 901-1269.
- Checked integer/bit operations at `qubes/storage/__init__.py:1221-1223` (`DirectoryThinPool._init`) and `qubes/storage/__init__.py:902-912` (`Storage.import_data`):
  - `Storage.import_data` forwards `size` unchanged (`int` from `qubes/api/__init__.py:249` `validate_size` or `volume.size`); `size is None` (not `if not size`) avoids confusing `0` with `None`.
  - **Dom0-only functional bug (not a security issue):** `DirectoryThinPool._init` at `qubes/storage/__init__.py:1222-1223` computes `fs_major = (fs_stat.st_dev & 0xFF00) >> 8` and `fs_minor = fs_stat.st_dev & 0xFF` instead of `os.major(fs_stat.st_dev)` / `os.minor(fs_stat.st_dev)`. On Linux `dev_t`, device minor numbers >= 256 (high bits stored in `(st_dev >> 12) & ~0xff`) wrap modulo 256, causing `dmsetup -j <major> -m <minor> table` to query the wrong dm device. Unreachable from untrusted qubes under Qubes OS defaults (`dir_path` is hardcoded `"/"` at `qubes/app.py:658` or dom0-configured pool `dir_path` via `admin.pool.Info` requiring `admin-global-ro`).

## b. Shared memory & double-fetch
- Checked: No Xen grant rings, vchan, X11 SHM, QubesDB, or XenStore shared-memory reads in lines 901-1269.
- `Storage.import_data` / `Storage.import_data_end` (`qubes/storage/__init__.py:902-918`) coordinate with `qubes/api/internal.py:194-273` and `qubes-rpc/admin.vm.volume.Import`; per-driver locks (`@Volume.locked` in `lvm.py`, `reflink.py`, `zfs.py`) and `abort_if_import_in_progress()` guard concurrent imports, and `internal.py:220` requires `self.dest.is_halted()`.
- `DirectoryThinPool._init` (`qubes/storage/__init__.py:1214-1263`) stats a dom0 filesystem path, queries `dmsetup table`, and reads `/sys/dev/block/<devnum>/dm/name`, all in dom0 on trusted kernel interfaces.

## c. Path, filename & filesystem safety
- Checked all filesystem operations in lines 901-1269:
  - `search_pool_containing_dir` (`qubes/storage/__init__.py:1163-1174`): canonicalizes both `dir_path` and `pool.dir_path` with `os.path.realpath` and compares containment with `os.path.commonpath([pool_real_dir_path, real_dir_path]) == pool_real_dir_path`, avoiding symlink and string-prefix confusion (`/var/lib/qubes` vs `/var/lib/qubes2`). Only dom0 pool `dir_path` values reach this function (`file.py:246`, `reflink.py:164`, `kernels.py:219`).
  - `VmCreationManager.__exit__` (`qubes/storage/__init__.py:1205`): calls `os.rmdir(self.vm.dir_path)` on dom0-only `QubesVM.clone_disk_files` failure; no traversal, though unguarded `OSError` can mask the original exception (see item h).
  - `DirectoryThinPool._init` (`qubes/storage/__init__.py:1221,1246-1250`): `os.stat(dir_path)` and `open("/sys/dev/block/{}/dm/name".format(thin_pool_devnum), ...)` where `dir_path` is dom0-only and `thin_pool_devnum` comes from dom0 kernel `dmsetup table` output.
  - `Storage.import_data` (`qubes/storage/__init__.py:902-912`): returns the driver-constructed import path; `internal.py:227` checks `self.enforce(" " not in path)` before passing to `qubes-rpc/admin.vm.volume.Import`. Driver import paths are built from strictly validated VM names and fixed volume names.

## d. Protocol framing & escaping
- Checked XML serialization and string formatting in lines 901-1269:
  - `Pool.__xml__` (`qubes/storage/__init__.py:1022-1024`) and `_sanitize_config` (`qubes/storage/__init__.py:1110-1122`): converts booleans to `"True"`/`"False"` and other values via `str(value)`, then constructs `lxml.etree.Element("pool", **config)` (and `Volume.__xml__` at line 180 uses the same helper). Verified all keys/values in `Volume.config` (`storage/__init__.py:491-510`: fixed volume names, validated VM/pool names, ints, bools) and all `Pool.config` overrides (`file.py`, `lvm.py`, `reflink.py`, `zfs.py`, `kernels.py`, `callback.py`: dom0/admin-global-rwx only). No untrusted guest can inject XML-incompatible control characters into `qubes.xml` via `_sanitize_config`.
  - `Pool._not_implemented` (`qubes/storage/__init__.py:1103-1107`) and `Storage.import_volume` (`qubes/storage/__init__.py:924-925`): format internal class/method names and `src_volume.vid` into exception messages only.
  - `DirectoryThinPool._init` (`qubes/storage/__init__.py:1244-1259`): `target_args.split(" ")` expects 2 space-separated fields and raises `ValueError` (caught by bare `except: pass`) if a dm-thin table includes an optional 3rd external-origin field; `--` to `=` unescaping is safe because LVM forbids `=` in VG/LV names.

## e. Command & option injection (Shell/C/Python)
- Checked subprocess invocation in lines 901-1269:
  - `DirectoryThinPool._init` (`qubes/storage/__init__.py:1225-1239`): invokes `subprocess.check_output(sudo + ["dmsetup", "-j", str(fs_major), "-m", str(fs_minor), "table"], stderr=subprocess.DEVNULL)`. Uses an argv list (no `shell=True`), passes only stringified non-negative integers derived from `os.stat(dir_path).st_dev`, and no untrusted guest controls `dir_path`.
  - No `os.system`, `popen`, `eval`, `exec`, or dynamic imports from untrusted input (`driver_parameters` at `qubes/storage/__init__.py:1133-1145` loads registered `qubes.storage` entry points after `admin.py:750` checks `self.arg in pool_drivers()`).

## f. Policy, authorization & state machine
- Checked all qrexec policies and Admin API callers reaching lines 901-1269:
  - `qubes-rpc-policy/85-admin-backup-restore.policy:19-23` grants `@tag:backup-restore-mgmt` -> `@tag:backup-restore-in-progress` access to `admin.vm.volume.Import` and `admin.vm.volume.ImportWithSize` (reaching `Storage.import_data` / `Storage.import_data_end` via `qubes/api/internal.py:194-273`). Verified `internal.py` enforces target volume key membership, permission event, `dest.is_halted()`, and `validate_size`, and verified drivers prevent importing into `save_on_stop=False` volumes (`file.py:450`, `reflink.py:380`, `lvm.py:366` missing `_vid_import`, `zfs.py:2657` scoped to `self.volume` rather than `self.source`), so a paranoid backup-restore DispVM cannot overwrite a TemplateVM's volume or break out of its target `@tag:backup-restore-in-progress` VM.
  - `admin.vm.volume.CloneTo`, `admin.vm.volume.Clear`, and all `admin.pool.*` endpoints (`List`, `ListDrivers`, `Info`, `UsageDetails`, `Add`, `Remove`, `volume.List`, `Set.*`) require `admin-local-rwx`, `admin-global-ro`, or `admin-global-rwx`, none of which are granted to untrusted qubes under Qubes OS defaults (`qubes-rpc-policy/90-admin-default.policy.header`, `admin-local-ro`, `admin-global-ro`).
  - `Storage.import_volume` (`qubes/storage/__init__.py:920-934`) rejects importing from a running volume when `src_volume.snapshots_disabled` is True, and fires `domain-import-volume` after `dst_volume.import_volume(src_volume)`.
  - `Pool.__neq__` (`qubes/storage/__init__.py:1013-1014`) is misspelled (Python uses `__ne__`), so it is unreachable dead code; Python 3 automatically implements `!=` via `not __eq__` without losing `NotImplemented` handling.

## g. Network & firewall
- Checked: Not applicable; lines 901-1269 contain only dom0 storage abstractions and helpers with no network sockets, firewall rules, DNS, or proxy logic.

## h. Error paths & resource exhaustion
- Checked all exception/cleanup paths and caches in lines 901-1269:
  - **Dom0-only functional/reliability bug (not a security issue):** `VmCreationManager.__exit__` (`qubes/storage/__init__.py:1198-1205`) calls `volume.remove()` synchronously without `await` inside a sync `__exit__`, even though `ThinVolume.remove`, `ReflinkVolume.remove`, `ZFSVolume.remove`, `CallbackVolume.remove`, and `LinuxModules.remove` are `async def` coroutines. On a `Storage.clone()` failure, those coroutines are created and immediately discarded unawaited, leaking partially cloned volumes. Additionally, `os.rmdir(self.vm.dir_path)` at line 1205 is not wrapped in `try/except`, so a non-empty or missing directory raises `OSError` and masks the original clone failure. Reachable only from dom0-internal `QubesVM.clone_disk_files` (`qubes/vm/qubesvm.py:2320`), not exposed over Admin API or untrusted guest RPC.
  - `DirectoryThinPool._thin_pool` (`qubes/storage/__init__.py:1212`) caches results unboundedly by `dir_path`, but callers only pass `"/"` or dom0-configured pool directories, so untrusted guests cannot grow this cache.
  - `Pool.usage_details` (`qubes/storage/__init__.py:1096-1101`) evaluates `self.usage` and `self.size` twice when non-None; minor dom0 inefficiency only (overridden in `ThinPool`, `ReflinkPool`, `CallbackPool`).
  - `Storage.import_data_end` (`qubes/storage/__init__.py:914-918`) is called unconditionally by `qubes-rpc/admin.vm.volume.Import` on `dd` failure/short-read/extra-data and cleans up via `volume.import_data_end(success=False)`.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for all chunk symbols (`Storage.import_data`, `Storage.import_volume`, `VolumesCollection`, `Pool`, `_sanitize_config`, `pool_drivers`, `driver_parameters`, `isodate`, `search_pool_containing_dir`, `VmCreationManager`, `DirectoryThinPool`, `st_dev`, `fs_minor`, `__neq__`).
- Related historical items checked:
  - `QSB-050` (TemplateVM reinstall not resetting private volume) and `QSB-066` (libvirt XML injection via features): unrelated to lines 901-1269 (`Pool.__xml__`/`_sanitize_config` only serialize dom0 pool/volume attributes to `qubes.xml`, not libvirt XML from guest features).
  - `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`, `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling`, `ADV:67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore`, `QubesOS/qubes-core-admin#1032` (backup-restore tag protection): confirmed paranoid backup restore's `admin.vm.volume.Import`/`ImportWithSize` path into `Storage.import_data`/`import_data_end` has no sibling defect in lines 901-918.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`: confirmed no untrusted guest input reaches `_sanitize_config` -> `lxml.etree.Element` with XML-incompatible characters.
  - `QubesOS/qubes-core-admin#1050` / `ex-pr-834.md` in `ref/tracker`: prior upstream fix to `_sanitize_config` keeping `"False"` boolean attributes is already present at `qubes/storage/__init__.py:1115-1119`.
  - No prior QSB or advisory matches any new cross-boundary security vulnerability in `qubes/storage/__init__.py:901-1269`.
