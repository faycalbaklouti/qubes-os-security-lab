# Bug-Class Sweep Checklist: Q44-G-0100 (`qubes-core-admin/qubes/utils.py:1-619`)

Whole-chunk second-pass sweep across all 619 lines and 28 functions of `qubes-core-admin/qubes/utils.py` in tree `r44`.

## a. C Memory & Integer Safety (and Python Numeric / Buffer Analogs)
- **Scope**: Pure Python module (`qubes-core-admin/qubes/utils.py:1-619`); no C buffers, manual allocations, or FFI/ctypes.
- **Checked**:
  - `parse_size` (`qubes/utils.py:104-129`): suffix table lookup + `int()` parsing; called only on dom0 `/etc/qubes/qmemman.conf` (`qubes/tools/qmemmand.py:286,289`). No overflow or untrusted input.
  - `size_to_human` (`qubes/utils.py:132-141`): threshold arithmetic (`round()`), dom0 backup sizes only (`qubes/backup.py:524,558`).
  - `urandom` (`qubes/utils.py:155-159`): reads `os.urandom(size)` and returns 64-byte `hashlib.sha512(rand).digest()`; called only with `size=64` (`qubes/vm/qubesvm.py:3298`). Note: output length is always 64 bytes regardless of `size`, matching its sole caller.
  - `get_disk_usage_one` (`qubes/utils.py:286-298`): `st.st_blocks * 512` using arbitrary-precision Python `int`, fallback to `st.st_size`.
  - `sbdf_to_path` (`qubes/utils.py:437-450`) and `path_to_sbdf` (`qubes/utils.py:505-525`): hex/decimal bus arithmetic; `0xff` (`255`) failed PCI config space read explicitly handled (`return None`). `bus_num = int(part_match["bus"], 16) + bus_offset` cannot wrap; invalid paths return `None` at `os.path.lexists`.
  - `systemd_notify` (`qubes/utils.py:185-195`) and `systemd_extend_timeout` (`qubes/utils.py:198-211`): fixed short DGRAM payloads sent via `sock.sendall(...)` to dom0 `NOTIFY_SOCKET`.
- **Result**: Clean.

## b. Shared Memory & Double-Fetch / TOCTOU
- **Scope**: No Xen grant rings, vchan rings, or X11 SHM handling in `qubes/utils.py`.
- **Checked**:
  - `get_timezone` (`qubes/utils.py:48-72`): checks `os.path.islink("/etc/localtime")` then `os.readlink`, or `os.stat` then `find /usr/share/zoneinfo -inum`; operates exclusively on root-owned dom0 files.
  - `replace_file` (`qubes/utils.py:224-253`): creates temporary file in destination directory via `tempfile.NamedTemporaryFile(dir=tmp_dir, prefix=prefix, delete=False)` (`O_CREAT|O_EXCL`, mode `0o600`), applies `os.fchmod(tmp.fileno(), permissions)` and `os.fsync(tmp.fileno())` on the open FD before atomic `os.rename`, avoiding path-based TOCTOU.
  - `get_disk_usage` (`qubes/utils.py:301-324`): uses `os.lstat` and `os.walk` (`followlinks=False`). A concurrent dom0 deletion between `os.walk` and `os.lstat` at line 322 raises an unhandled `FileNotFoundError` (dom0-local reliability quirk, no cross-boundary attacker control).
  - `sbdf_to_path` / `path_to_sbdf` (`qubes/utils.py:421-455, 511-528`): reads dom0 `/sys/bus/pci/devices/...`; `FileNotFoundError` handled on readlink and `secondary_bus_number`.
- **Result**: Clean.

## c. Path, Filename & Filesystem Safety
- **Checked**:
  - `replace_file`, `rename_file`, `remove_file`, `fsync_path` (`qubes/utils.py:224-283`): callers (`qubes/app.py:1551`, `qubes/firewall.py:543`, `qubes/storage/reflink.py:444-489`, `qubes/storage/__init__.py:874`) pass only absolute dom0 config/storage paths (`/var/lib/qubes/...`, pool dirs). No untrusted path components reach these functions.
  - `get_disk_usage` (`qubes/utils.py:301-324`): `os.lstat` and `os.walk(..., followlinks=False)` do not traverse symlinks; callers pass dom0 home dir (`qubes/api/admin.py:2604`) or dom0 VM volume paths (`qubes/storage/file.py:617,619`, `qubes/backup.py:288`).
  - `sbdf_to_path` (`qubes/utils.py:402-427`): strictly anchored hex regex prevents `/` or `..` in `sbdf`; `os.path.normpath` assertion verifies sysfs target stays under `{SYSFS_BASE}/devices`.
  - `path_to_sbdf` (`qubes/utils.py:482-515`): `segment_re` and `regex` restrict every component to `[0-9a-f]+`, preventing `/`, `..`, or NUL in `{SYSFS_BASE}/bus/pci/devices/{current_dev}`.
  - `validate_label_name` (`qubes/utils.py:556-568`): `allowed_chars = string.ascii_letters + string.digits + "-_."` rejects `/`, `\`, NUL, and whitespace. Note: `"."`, `".."`, and leading `"-"` pass `validate_label_name(..., creation=True)`. Audited all callers (`qubes/api/admin.py:1158,1175,1192,1227,1645`) and all consumers (`qubes/__init__.py:65,69`, `qubes/vm/__init__.py:330-341`, `qubes/vm/mix/dvmtemplate.py:48`, `qubesappmenus/__init__.py:163`): `admin.label.Create` is `scope="global", write=True` (deny-all to non-admin qubes by default), `admin.vm.Create.*` only looks up existing labels via `self.app.get_label`, and every downstream icon consumer prepends a fixed literal prefix (`appvm-`, `dispvm-`, `templatevm-`, `servicevm-`, `standalonevm-`, `remotevm-`), preventing path traversal or option injection.
- **Result**: Clean (noted defense-in-depth observation on `.`/`..`/leading `-` in `validate_label_name`, no cross-boundary exploit path under defaults).

## d. Protocol Framing & Escaping
- **Checked**:
  - `format_doc` (`qubes/utils.py:75-101`): invokes `docutils.core.publish_programmatically` with `NullOutput`. Although docutils defaults leave `file_insertion_enabled=True`, its sole caller (`qubes/api/admin.py:417`) passes only trusted static dom0 property `__doc__` strings after checking `self.arg in dest.property_list()`.
  - `sanitize_stderr_for_log` (`qubes/utils.py:377-388`): truncates `untrusted_stderr` to 4096 bytes and strictly allowlists `string.ascii_letters + string.digits + string.punctuation + " "` (ASCII `0x20`..`0x7e`), replacing `\r`, `\n`, `\t`, `\x00`, ANSI escape `\x1b`, and all non-ASCII/Unicode bidi bytes with `_`. Verified all callers (`qubesappmenusext/__init__.py:77,84,103,110`, `qubesusbproxy/core3ext.py:728,729,760,761`, `qubes/vm/qubesvm.py:2094,2163,2224`, `qubes/vm/dispvm.py:692`) pass piped `bytes` and never interpolate the return value as a format template.
  - `validate_label_name` (`qubes/utils.py:556-568`): disallows `\r`, `\n`, spaces, `<`, `>`, `&`, `"`, `'`, preventing newline splitting in `admin.label.List` (`qubes/api/admin.py:1147`) and XML/desktop-entry injection.
  - `validate_label_value` (`qubes/utils.py:571-601`): requires non-empty `bytes`, strict ASCII decode + `.strip()`, exact length 8, `0x` prefix, and 6 hex digits (`string.hexdigits`), returning normalized `0xRRGGBB`.
  - `is_pci_path` (`qubes/utils.py:534-553`): anchored linear-time regex `\A(<root_buses>)_[0-9a-f]{2}\.[0-9a-f](-[0-9a-f]{2}_[0-9a-f]{2}\.[0-9a-f])*\Z`; no catastrophic backtracking (ReDoS).
- **Result**: Clean.

## e. Command & Option Injection (Shell/C/Python)
- **Checked**:
  - `get_timezone` (`qubes/utils.py:59-70`): `subprocess.Popen(["find", "/usr/share/zoneinfo", "-inum", str(tz_info.st_ino), "-print", "-quit"], stdout=subprocess.PIPE)` — list argv, no shell, numeric inode from dom0 `os.stat("/etc/localtime")`.
  - `run_program` (`qubes/utils.py:335-343`): `asyncio.create_subprocess_exec(*args, **kwargs)` — no shell. When `not _am_root and sudo`, prepends `"sudo"` without `"--"`, but all callers (`qubes/utils.py:365`, `qubes/storage/__init__.py:252`, `qubes/storage/file.py:281,497,503`) pass hardcoded dom0 executables (`"/usr/sbin/cryptsetup"`, `"dd"`, `CREATE_SCRIPT`, `DESTROY_SCRIPT`).
  - `cryptsetup` (`qubes/utils.py:361-374`): hardcodes `"/usr/sbin/cryptsetup"`, `cwd="/"`, `stdin=subprocess.DEVNULL`, `env={"LC_ALL": "C", **os.environ}`; callers (`qubes/storage/__init__.py:236,238,274`) pass `"--"` option terminator and assert `/dev/mapper/` prefix on dom0-generated volume paths.
- **Result**: Clean.

## f. Policy, Authorization & State Machine
- **Checked**:
  - `get_entry_point_one` (`qubes/utils.py:162-174`): always called with hardcoded trusted entry-point groups (`qubes.storage`, `qubes.vm`, `qubes.devices`).
  - `match_vm_name_with_special` (`qubes/utils.py:214-221`): exact `@tag:` membership, `@type:` class name equality, or exact `vm.name` equality; called only from `_load_backup_profile` (`qubes/api/admin.py:2477,2487`).
  - `validate_label_name` (`qubes/utils.py:556-568`): `creation=True` rejects digit-only names so label names cannot collide with positive numeric indices in `Qubes.get_label` (`qubes/app.py:1765-1784`). (`"-1"` bypasses `.isdigit()`, but `new_index` is strictly positive `>= 9` so no index collision occurs.)
  - `async_shield` (`qubes/utils.py:604-619`): **DEFECT FOUND (`LEAD Q44-G-0100-01`)**. `with suppress(asyncio.CancelledError): await asyncio.shield(awaitable)` followed by `awaitable.result()` catching `asyncio.InvalidStateError` returns `None` immediately when the calling task is cancelled instead of waiting for `awaitable` to complete. In `QubesVM.start()` (`qubes/vm/qubesvm.py:1548-1740`), this breaks the `self.startup_lock` critical section and interacts with `QubesVM.kill()` -> `QubesVM.cancel_start()` (`qubesvm.py:1735, 2117, 1516-1529`) to self-cancel `start()`, release `startup_lock` before `kill()` / `storage.stop()` completes, and abort `self.libvirt_domain.destroy()` on non-`QubesVMError` post-resume failures.
- **Result**: 1 lead (`LEAD Q44-G-0100-01`).

## g. Network & Firewall
- **Scope**: `qubes/utils.py` contains no iptables/nftables, routing, DNS, or packet-handling logic.
- **Checked**: `Firewall.save` (`qubes/firewall.py:543`) calls `replace_file` (`qubes/utils.py:224-253`) to durably and atomically write `firewall.xml` via `fsync` + `os.rename`, preventing truncated/empty firewall configs on crash or ENOSPC.
- **Result**: Clean.

## h. Error Paths & Resource Exhaustion
- **Checked**:
  - `get_entry_point_one` (`qubes/utils.py:162-174`): `@functools.cache` does not cache raised `KeyError`/`TypeError`, so invalid names cannot grow the cache unboundedly; valid entry points in dom0 are a small fixed set.
  - `systemd_notify` / `systemd_extend_timeout` (`qubes/utils.py:185-211`): socket closed after `sendall`; dom0 startup/shutdown only.
  - `replace_file` (`qubes/utils.py:239-253`): closes and removes temporary file on any exception (`except:`), including `BaseException`.
  - `fsync_path` (`qubes/utils.py:278-283`): always closes `fd` in `finally`.
  - `void_coros_maybe` (`qubes/utils.py:346-358`): `done` from `asyncio.wait` is an unordered set and raising on the first failure skips calling `.result()` on remaining tasks in `done` (minor non-security cleanup quirk on dom0 storage failures).
  - `sanitize_stderr_for_log` (`qubes/utils.py:377-388`): caps output to 4096 bytes.
  - `validate_label_value` (`qubes/utils.py:571-601`): caller `QubesDaemonProtocol.data_received` (`qubes/api/__init__.py:415-418`) bounds payload buffer size before invoking handlers.
  - `async_shield` (`qubes/utils.py:604-619`): **DEFECT FOUND (`LEAD Q44-G-0100-01`)** — detaches shielded cleanup tasks on cancellation without awaiting them, loses their exceptions (`Task exception was never retrieved`), releases `startup_lock` prematurely, and leaves Xen domains alive when `start()` fails with a non-`QubesVMError` exception after domain creation.
- **Result**: 1 lead (`LEAD Q44-G-0100-01`).

## i. Historical QSB & Duplicate Check
- Checked `/srv/lanes/qubeswave/history.tsv` (160 `qubes-core-admin` / `utils.py` entries, including QSB-038, QSB-066, QSB-118, and tracker advisories `ADV:01`..`ADV:91`): no QSB or published advisory targets `qubes/utils.py` or `async_shield`.
- Checked `/srv/lanes/qubeswave/ref/tracker/`:
  - `verification/verified-patches/post-saturation/reviews/verify-fable-p6.md:168-225` and `patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch` previously analyzed `QubesVM.start()` cancellation (`P6-3` / `D1`, where `kill()` cancels `startup_task` and aborts on a `QubesException` on `main`), noting it as a reliability bug and proposing to clear `self.startup_task = None` in `qubes/vm/qubesvm.py` — **however, that patch kept calling `qubes.utils.async_shield()` without fixing the broken `async_shield()` implementation in `qubes/utils.py:604-619` itself**, so external cancellation during `async_shield(self.storage.stop())`, `async_shield(self.notify_failed_startup(...))`, or `async_shield(self.kill())` still returns `None` prematurely and detaches the task.
  - `patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch:166` only touched `qubes/ext/pci.py` option validation adjacent to `path_to_sbdf`, not `qubes/utils.py`.
- Checked `r43` vs `r44` diff of `qubes-core-admin/qubes/utils.py`: `async_shield` (along with `validate_label_name`, `validate_label_value`, `get_disk_usage_one`, and `get_disk_usage`) was added in `r44` and does not exist in `r43`.
