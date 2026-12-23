# Bug-Class Sweep Checklist — Chunk Q44-G-0117

Target chunk: `qubes-core-admin/qubes/storage/__init__.py:899-1277` (tree `r44`, 379 lines, 38 functions).

## a. C memory & integer safety
- **Checked:** Pure Python 3 module (`qubes/storage/__init__.py:899-1277`). Checked all integer handling and numeric conversions touching volume sizes, epoch timestamps, and Linux `st_dev` major/minor extraction:
  - `Storage.import_data` (`910-920`): `size` arrives from `QubesInternalAPI.vm_volume_import` (`qubes/api/internal.py:230-234`) after `validate_number()` (`qubes/api/__init__.py:357-382`, non-negative ASCII digits, `< 20` digits, no leading zeros) or from `volume.size` (`qubes/api/admin.py:701`, `__init__.py:918-919`). Python arbitrary-precision `int` prevents integer overflow/truncation; `0` is distinguished cleanly from `None` via `if size is None:` (`918`).
  - `isodate` (`1156-1162`): passes numeric epoch seconds from dom0 `stat` / LVM / ZFS snapshot metadata to `datetime.fromtimestamp(seconds, tz=timezone.utc)`.
  - `DirectoryThinPool._init` (`1229-1232`): computes `fs_major = (fs_stat.st_dev & 0xFF00) >> 8` and `fs_minor = fs_stat.st_dev & 0xFF` on trusted dom0 directory `st_dev`.
- **Found:** Clean for cross-boundary security. Non-security dom0-only nit: `DirectoryThinPool._init` (`1230-1231`) masks `st_dev` to 8-bit major/minor instead of `os.major()`/`os.minor()`, so Linux device-mapper minors `>= 256` would miss best-effort `included_in` thin-pool detection.

## b. Shared memory & double-fetch
- **Checked:** No Xen grant tables, vchan rings, X11 SHM segments, or QubesDB/XenStore reads appear in `899-1277`. Checked asynchronous state transitions across `await` boundaries in `Storage.export_end` (`900-908`), `Storage.import_data` (`910-920`), `Storage.import_data_end` (`922-926`), and `Storage.import_volume` (`928-942`), as well as two-step `ImportBegin` / `ImportEnd` (`qubes/api/internal.py:198-289`) and `CloneFrom` / `CloneTo` (`qubes/api/admin.py:580-658`).
- **Found:** Clean. `CloneTo` pops the single-use token from `self.app.api_admin_pending_clone` synchronously before any `await` (`qubes/api/admin.py:640-641`), re-verifies pool and volume membership via `VolumesCollection.__contains__` (`979-986`), and checks `self.dest.is_halted()`. `Storage.import_volume` (`930-934`) rejects running source volumes when `src_volume.snapshots_disabled` is true, and concrete volume drivers serialize concurrent imports via `@Volume.locked` / `abort_if_import_in_progress()`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `Storage.export_end` (`900-908`), `Storage.import_data` (`910-920`), `Storage.import_data_end` (`922-926`): volume resolution uses `Storage.get_volume` (`618-623`), which indexes `self.vm.volumes` (keys restricted to `self.dest.volumes.keys()` by `internal.py:211,266` and `admin.py:691`). Returned paths come from dom0 pool drivers, never untrusted guest strings.
  - `Pool.__init__` (`1008-1012`) & `Pool.__str__` (`1024-1025`): `admin.pool.Add` restricts `pool_name` to `string.ascii_letters + string.digits + "-_."` (`qubes/api/admin.py:1020-1024`).
  - `search_pool_containing_dir` (`1165-1192`): resolves symlinks on both paths via `os.path.realpath` (`1171, 1176`) and checks containment with `os.path.commonpath([pool_real_dir_path, real_dir_path]) == pool_real_dir_path` (`1178-1179`), avoiding string-prefix traversal (`startswith`) pitfalls on sibling paths such as `/var/lib/qubes2`. All inputs are dom0-configured pool `dir_path` values.
  - `VmCreationManager.__exit__` (`1206-1213`): calls `os.rmdir(self.vm.dir_path)` (`1213`), which only removes an empty directory and is reachable solely from dom0 Python API `QubesVM.clone_disk_files` (`qubes/vm/qubesvm.py:2797`).
  - `DirectoryThinPool._init` (`1254-1259`): opens `/sys/dev/block/{}/dm/name` using `thin_pool_devnum` (`major:minor`) parsed from dom0 kernel `dmsetup table` output (`1249-1253`).
- **Found:** Clean. No untrusted path traversal, symlink race, or ownership flaw exists.

## d. Protocol framing & escaping
- **Checked:**
  - `Pool.__xml__` (`1030-1032`) and `_sanitize_config` (`1118-1130`): `_sanitize_config` converts `bool` to `"True"`/`"False"` and other values via `str(value)`, passing keyword attributes to `lxml.etree.Element("pool", **config)` (`1032`, and `Volume.__xml__` at `180-181`). `lxml.etree` properly escapes XML special characters (`"`, `<`, `>`, `&`) and rejects illegal XML control characters, preventing `qubes.xml` or libvirt XML injection (cf. QSB-066).
  - `VolumesCollection.keys` (`988-990`), `Pool.__str__` (`1024-1025`), `Pool.size` (`1087-1090`), `Pool.usage` (`1092-1095`), `Pool.usage_details` (`1097-1109`), `pool_drivers` (`1133-1138`), `driver_parameters` (`1141-1153`), `isodate` (`1156-1162`): checked Admin API serialization in `qubes/api/admin.py:889-975, 1082-1088` and `525-537` (`ListSnapshots`) for newline or `key=value` injection. Pool names (`[A-Za-z0-9._-]`), entry-point names, Python identifier parameter names, integer sizes/usages, and UTC ISO-8601 timestamps from `isodate` contain no `\n` or `\0` delimiters; `admin.pool.Add` rejects non-ASCII bytes and splits lines before validating keys (`admin.py:989-1048`).
  - `Storage.import_data` (`910-920`) -> `internal.vm.volume.ImportBegin` (`qubes/api/internal.py:237-249`): `internal.py:238` enforces `" " not in path`, and `qubes-rpc/admin.vm.volume.Import:55-73` reads NUL-delimited `0\0<size> <path>\0`.
- **Found:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `DirectoryThinPool._init` (`1233-1247`): the only subprocess call in `899-1277`. Invokes `subprocess.check_output(sudo + ["dmsetup", "-j", str(fs_major), "-m", str(fs_minor), "table"], stderr=subprocess.DEVNULL)` without `shell=True`. `fs_major` and `fs_minor` are non-negative integers in `0..255` derived from `os.stat(dir_path).st_dev`, so leading-`-` option injection and shell metacharacter injection are impossible.
  - `driver_parameters` (`1141-1153`): resolves entry points strictly within group `STORAGE_ENTRY_POINT` (`"qubes.storage"`) via `qubes.utils.get_entry_point_one` (`1143-1145`) after `admin.py:986` enforces `self.arg in qubes.storage.pool_drivers()`, and inspects signature metadata via `inspect.signature(init_function)` without calling the constructor.
  - Checked `/etc/qubes-rpc/admin.vm.volume.Import` (`78-79`) consuming `Storage.import_data` output: invokes `sudo dd bs=128K of="$path" count="$size" ...` with quoted variables and dom0 driver-generated `path` and validated integer `size`.
- **Found:** Clean.

## f. Policy, authorization & state machine
- **Checked:** Audited all default qrexec policy files in `qubes-core-admin/qubes-rpc-policy/` and across all 14 repositories in `trees/r44`:
  - `admin.pool.*` (`List`, `ListDrivers`, `Info`, `UsageDetails`, `Add`, `Remove`, `volume.List`, `Set.revisions_to_keep`, `Set.ephemeral_volatile`) default to `include/admin-global-ro` or `include/admin-global-rwx`, which are empty (default-deny to all qubes) under Qubes OS defaults.
  - Under `85-admin-backup-restore.policy`, a paranoid-mode restore DisposableVM (`@tag:backup-restore-mgmt`) can invoke `admin.vm.volume.{Import,ImportWithSize,Info,List,Set.revisions_to_keep}` ONLY against target VMs carrying `@tag:backup-restore-in-progress` (which `BackupRestoreExtension.on_domain_pre_start` in `qubes/ext/backup_restore.py:34-40` prevents from starting while restore is in progress). In this chunk, that reaches `Storage.import_data` (`910-920`) and `Storage.import_data_end` (`922-926`), both of which only operate on `self.dest.volumes[self.arg]` after `dest.is_halted()`, `admin-permission`, and `validate_number` checks.
  - `Storage.import_volume` (`928-942`) checks `src_volume.is_running() and src_volume.snapshots_disabled` (`930-934`) and fires `domain-import-volume` (`939-941`) so extensions (e.g., `boot-mode` update on standalone clone) update VM state consistently.
- **Found:** Clean. Non-security notes:
  - `Pool.__init__` (`1011`) assigns `self.revisions_to_keep = revisions_to_keep` without `int()`, unlike `ephemeral_volatile` (`parse_bool` at `1012`) or `Volume.__init__` (`int()` at `143`); only reachable via `qubes.xml` or global-admin `admin.pool.Add`.
  - `Pool.__neq__` (`1021-1022`) is misnamed (`__neq__` vs Python `__ne__`) and dead (`unreachable`); Python `!=` uses `object.__ne__ -> Pool.__eq__`.

## g. Network & firewall
- **Checked:** `qubes/storage/__init__.py:899-1277` contains no network interfaces, IP/DNS handling, conntrack state, or nftables/iptables rules.
- **Found:** Clean (not applicable to storage pool/volume base abstractions in this chunk).

## h. Error paths & resource exhaustion
- **Checked:**
  - `Storage.import_data_end` (`922-926`) and `qubes/api/internal.py:272-282` / `qubes/api/admin.py:709-717`: exceptions during `import_data_end` still fire `domain-volume-import-end` with `success=False` before re-raising.
  - `DirectoryThinPool._thin_pool` cache (`1220, 1225-1271`): keyed only by `"/"` (`qubes/app.py:935`) or `os.path.realpath(pool.dir_path)` of already-registered dom0 pools (`1171, 1189`), so cache cardinality is bounded by `len(app.pools) + 1` and cannot be grown unboundedly by an authorized `admin.pool.Info` caller. Bare `except:` (`1270`) caches `(None, None)` on `dmsetup`/stat failure so repeated `admin.pool.Info` calls do not repeatedly spawn `dmsetup`.
  - `VmCreationManager.__exit__` (`1206-1213`): called on exception in `Storage.clone` (`753`). Because `__exit__` is synchronous and calls `volume.remove()` (`1210`) without awaiting, coroutine-based `Volume.remove()` implementations (`ThinPool`, `ReflinkVolume`, `ZFSVolume`, `CallbackVolume`) return an unawaited coroutine object instead of removing already-cloned volumes, and `os.rmdir(self.vm.dir_path)` (`1213`) raises `OSError` if `self.vm.dir_path` is non-empty. Verified via call-graph grep that `VmCreationManager` <- `Storage.clone` <- `QubesVM.clone_disk_files` (`qubes/vm/qubesvm.py:2797`) is only called by dom0 Python tests/scripts and is never invoked by `qubesd` Admin API (`admin.vm.Create*` / `admin.vm.volume.CloneTo`), so no untrusted qube can trigger volume leaks through it.
- **Found:** Clean for cross-boundary security (one dom0-only non-security cleanup bug in `VmCreationManager.__exit__` noted above).

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` (168 matches across `qubes-core-admin`, `storage`, `pool`, `volume`, `backup-restore`) and `/srv/lanes/qubeswave/ref/tracker/`, compared `trees/r43/qubes-core-admin/qubes/storage/__init__.py` against `trees/r44/qubes-core-admin/qubes/storage/__init__.py`, and queried `qubesidx.py similar` across key chunk functions:
  - `r43` vs `r44` diff: lines `899-1277` are byte-for-byte identical in `r43` and `r44` (the `+12/-13` delta in `r43-delta.tsv` is entirely in lines `238-895`: `--key-size=256` in `start_encrypted`, XPath `$vid` parameter binding in `_is_already_attached`/`detach`, and `unused_frontend`/`used_frontends`).
  - Checked QSB-050, QSB-051, QSB-066 (XML injection — mitigated here via `lxml.etree.Element` in `Pool.__xml__`), QSB-118 (command injection — mitigated here via argv-list `subprocess.check_output` with integer args in `DirectoryThinPool._init`), `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`, `ADV:76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools`, `QubesOS/qubes-issues#11413`, and `QubesOS/qubes-core-admin#1050`.
- **Found:** Clean; no historical regressions or unaddressed sibling vulnerabilities in `qubes/storage/__init__.py:899-1277`.
