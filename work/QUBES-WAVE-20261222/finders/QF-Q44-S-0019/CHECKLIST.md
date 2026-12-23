# Bug-Class Sweep Checklist: Q44-S-0019

Chunk: `Q44-S-0019` (`r44`, class `S`, 623 lines, 34 functions)
Files:
- `qubes-core-admin/qubes/config.py:1-129`
- `qubes-core-admin/qubes/exc.py:1-414`
- `qubes-core-admin/qubes/log.py:1-80`

## a. C memory & integer safety
- Checked: All three files in this chunk are pure Python (no C code, no ctypes/FFI, no struct packing, no manual buffer arithmetic).
- Checked integer limits in `qubes/config.py:78-79,93-94,98,106`: `private_img_size`, `root_img_size`, `max_qid = 10000`, `max_dispid = 10000`, `max_default_label = 8`, `suspend_timeout = 60`. Callers validate ranges (`qubes/vm/__init__.py:114` checks `0 <= value <= qubes.config.max_qid`; `qubes/app.py:892-893` uses `randrange(1, qubes.config.max_dispid)`).
- Result: Clean.

## b. Shared memory & double-fetch
- Checked: No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads/writes appear in `config.py`, `exc.py`, or `log.py`.
- Checked `qmemman_avail_mem_file = "/var/run/qubes/qmemman-avail-mem"` (`qubes/config.py:110`): constant dom0 path read/written solely inside dom0 by `qmemman` and `qubesd`.
- Result: Clean.

## c. Path, filename & filesystem safety
- Checked all paths defined in `qubes/config.py:52-88,101,110,117-129`:
  - `qubes_base_dir`, `system_path`, `defaults["pool_configs"]`, `backup_profile_dir`, `qmemman_avail_mem_file`, and `qube_log_files` are all static constants pointing to root/qubes-owned dom0 directories (`/var/lib/qubes`, `/usr/sbin/...`, `/usr/bin/...`, `/usr/lib/qubes/...`, `/var/run/qubes-service`, `/etc/qubes/backup`, `/var/run/qubes/qmemman-avail-mem`, `/var/log/{qubes,xen,xen/console,libvirt/libxl}`).
  - Checked caller of `qube_log_files` (`qubes/vm/qubesvm.py:2722-2762`): escapes each expanded filename with `re.escape(pattern.format(name))`, excludes `libxl-driver.log`, and checks `entry.is_file(follow_symlinks=False)` before `os.unlink`.
  - Checked caller of `backup_profile_dir` (`qubes/api/admin.py:2398-2404,2520-2523,2557-2560,2581-2584`): `self.arg` is restricted to ASCII `[A-Za-z0-9-+_.]` in `qubes/api/__init__.py:210-217`, `"/" not in self.arg` is enforced, and `admin.backup.*` requires `admin-permission` and `dest=dom0`.
  - Noted non-security caller bug outside this chunk: `qubes/backup.py:293` references `qubes.config.system_path["qubes_base_dir"]`, whereas `qubes_base_dir` is a module global (`qubes/config.py:52`) rather than a key in `system_path` (`qubes/config.py:54-65`). This path (`subdir is None` in `Backup.FileToBackup`) is dom0-only backup creation and not an untrusted-guest trigger.
- Checked `qubes/exc.py` and `qubes/log.py`: zero filesystem operations.
- Result: Clean.

## d. Protocol framing & escaping
- Checked Admin API exception serialization (`qubes/api/__init__.py:579-588`): `send_exception` frames exceptions with NUL separators: `b"2\0" + type(exc).__name__.encode() + b"\0" + traceback_if_debug + b"\0" + str(exc).encode("utf-8") + b"\0"`.
- Checked every exception constructor and `__str__` in `qubes/exc.py:55-414` for NUL-byte or control-character injection into `str(exc)` or logs:
  - `QubesVMNotFoundError.__init__` (`58-60`), `QubesVMInvalidUUIDError.__init__` (`71-75`), `QubesVMInUseError` (`93-94`), `QubesVMNotStartedError` (`104-107`), `QubesVMNotRunningError` (`117-124`), `QubesVMNotPausedError` (`133-136`), `QubesVMCancelledPauseError` (`146-149`), `QubesVMNotSuspendedError` (`159-162`), `QubesVMNotHaltedError` (`172-175`), `QubesVMShutdownTimeoutError` (`181-184`), `QubesNoTemplateError` (`190-193`), `QubesPoolInUseError` (`199-202`), `QubesPropertyValueError` (`214-223`), `QubesNoSuchPropertyError` (`229-234`), `QubesBackupProfileNotFoundError` (`247-250`), `QubesMemoryError` (`271-274`), `QubesVolumeCopyInUseError` (`373-381`), and `QubesLabelInUseError` (`411-414`) all format dynamic inputs via `{!r}` (escaping `\x00`, `\r`, `\n`, and non-printable bytes).
  - `QubesFeatureNotFoundError.__init__` (`280-285`), `QubesTagNotFoundError.__init__` (`295-298`), and `QubesLabelNotFoundError.__init__` (`308-310`) use `{}` without `!r`, so their callers were traced:
    - `QubesFeatureNotFoundError` (`qubes/api/admin.py:1422-1531`): receives `self.dest` (validated VM name) and `self.arg` (validated in `qubes/api/__init__.py:210-217` to `[A-Za-z0-9-+_.]`).
    - `QubesTagNotFoundError` (`qubes/api/admin.py:858`): receives `self.dest` and `self.arg` validated by `Tags.validate_tag` (`qubes/vm/__init__.py:229-234`) to `[A-Za-z0-9-_]`.
    - `QubesLabelNotFoundError` (`qubes/app.py:1784`, `qubes/api/admin.py:1726`): receives either `"untrusted label"` or label validated by `validate_label_name` (`qubes/utils.py:556-568`) to `[A-Za-z0-9-_.]` (or property-sanitized ASCII in `setter_label`).
  - `QubesVMNotFoundError.__str__`, `QubesFeatureNotFoundError.__str__`, `QubesTagNotFoundError.__str__`, `QubesLabelNotFoundError.__str__` (`62-64, 287-289, 300-302, 312-314`): delegate to `QubesException.__str__(self)` only to avoid `KeyError.__str__` adding outer quotes.
- Checked `qubes/log.py:32-43` (`Formatter.__init__`): pops any `fmt` kwarg and constructs a fixed Python `logging` format string (`%(asctime)s`, `%(levelname)s`, `%(name)s[%(process)d ...]`, `%(message)s`); `%`-style `logging.Formatter` substitutes `record.getMessage()` once and never re-parses format specifiers inside untrusted messages.
- Result: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked: No subprocess execution, shell invocation, `eval`/`exec`, or environment variable parsing exists in `config.py`, `exc.py`, or `log.py`.
- Checked `defaults["kernelopts*"]` (`qubes/config.py:71-77`): static kernel boot parameter strings (`swiotlb=2048`, `root=/dev/mapper/dmroot ... xen_privcmd.unrestricted `). `xen_privcmd.unrestricted` is intentionally enabled across Qubes guest kernels and stubdoms for inter-VM vchan/grant communication.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked exception inheritance in `qubes/exc.py:26-414` against `qubes/api/__init__.py:485-541` and `except` handlers across `qubes/`:
  - `ProtocolError(AssertionError)` (`30-42`) and `PermissionDenied(PermissionError)` (`45-52`): caught together at `qubes/api/__init__.py:485`, which logs a warning, calls `send_exception`, and aborts the connection in `finally`.
  - Checked all `except PermissionError` and `except OSError` blocks across `qubes/`: only local file/test helpers (`qubes/ext/services.py:46,61`, `qubes/app.py:1687`, `qubes/storage/*`, `qubes/vm/qubesvm.py:2746,2759`, `qubes/api/internal.py:403`); none wrap `fire_event_for_permission()`, so changing `PermissionDenied` from `Exception` (r43) to `PermissionError` (r44) does not allow any `PermissionDenied` to be swallowed as a benign `OSError`/`PermissionError`.
  - Checked `QubesPropertyValueError.__init__` (`214-223`): when `msg=None`, formats `holder` with `{!r}` (`BaseVM.__repr__` at `qubes/vm/__init__.py:391-411`, which includes the VM's non-default/set properties). In `qubes/vm/__init__.py:742` (`VMProperty.__set__`), this runs only inside `setattr(dest, self.arg, newvalue)` at `qubes/api/admin.py:379`, strictly after `self.fire_event_for_permission(newvalue=newvalue)` at `admin.py:377`. In default Qubes policies, untrusted guests do not have `admin.vm.property.Set` on arbitrary VMs (only `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress`), and `BaseVM.__repr__` exposes only properties of the target VM being mutated (which contains no dom0 secrets).
  - Checked non-security functional defects in `qubes/exc.py` (r44 changes vs r43):
    1. `QubesVolumeRevisionNotFoundError(KeyError)` (`384-385`), `QubesPoolNotFoundError(KeyError)` (`388-389`), and `QubesVolumeNotFoundError(KeyError)` (`392-393`) inherit only from `KeyError` and NOT from `QubesException` or `ProtocolError`. When raised by `admin.py:572,643,645`, `qubes/api/__init__.py:518` catches them as unhandled exceptions (`except Exception`), logs a traceback, sends no `0x32` exception response, and aborts the connection. Because these paths run only after `admin.vm.volume.Revert`/`CloneTo` permission checks (denied to untrusted qubes by default) and fail closed (before `volume.revert`/`import_volume` and `app.save()`), this is a functional error-reporting bug rather than a cross-boundary security vulnerability.
    2. `QubesPoolInUseError.__init__(self, pool_name, msg=None)` (`199-202`): r44 changed parameter `pool` (`pool.name`) to `pool_name` (`{!r}.format(pool_name)`), while `qubes/app.py:1819` still passes a `Pool` object (`raise qubes.exc.QubesPoolInUseError(pool)`). For LVM/ZFS pools, `Pool.__repr__` includes the Python object address (`id(self)`), volume group, and thin pool name. However, `admin.pool.Remove` (`admin.py:1066-1071`) requires global write permission on `dom0` (denied to all untrusted qubes under Qubes defaults), so no untrusted qube can trigger or observe this output.
- Result: Clean for cross-boundary security under Qubes OS defaults; two non-security r44 functional/reliability bugs noted above.

## g. Network & firewall
- Checked `qubes_ipv6_prefix = "fd09:24ef:4179:0000"` (`qubes/config.py:104`): static RFC 4193 ULA prefix formatted by `qubes/vm/mix/net.py:234,238` with `vm.dispid` (`a8a:{:x}`) and `vm.qid` (`a89:{:x}`). With `max_qid = 10000` (`0x2710`) and `max_dispid = 10000` (`0x2710`), the formatted interface IDs never overflow a 16-bit IPv6 hextet (`0xffff`) and cannot collide between regular VMs (`a89`) and DispVMs (`a8a`).
- No firewall rules, nftables/iptables templates, or routing logic live in this chunk.
- Result: Clean.

## h. Error paths & resource exhaustion
- Checked `qubes/exc.py`: all exception constructors do trivial string formatting and attribute assignment with no locks, FDs, loops, or unbounded allocations (request size is bounded at 65536 bytes by `QubesDaemonProtocol.buffer_size` at `qubes/api/__init__.py:383,416`).
- Checked `qubes/log.py`:
  - `enable()` (`46-70`) is idempotent (early return when `logging.root.handlers` is non-empty), avoiding duplicate handler attachment.
  - `get_vm_logger(vmname)` (`73-80`) inserts entries into `logging.Logger.manager.loggerDict`, which are never removed on VM deletion. However, VM names for unnamed DispVMs are strictly bounded to `disp1..disp9999` by `qubes.config.max_dispid = 10000` (`qubes/config.py:94`, `qubes/app.py:893`), and arbitrary named VM creation (`admin.vm.Create`) is denied to untrusted qubes by default. Therefore an untrusted qube cannot cause unbounded `loggerDict` memory growth in `qubesd`.
- Result: Clean.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` for `qubes/config.py`, `qubes/exc.py`, `qubes/log.py`, `qube_log_files`, and all symbols in this chunk.
- No historical QSBs or prior tracker advisories target `qubes/config.py`, `qubes/exc.py`, or `qubes/log.py`.
- Checked r43 vs r44 diffs for all three files (`qubes/config.py`: removed obsolete `qubes_icon_dir`, added `qube_log_files`; `qubes/exc.py`: changed `PermissionDenied` base to `PermissionError`, changed `QubesPoolInUseError` parameter to `pool_name`, added `QubesVMAlreadyExistsError`, `QubesBackupProfileNotFoundError`, `QubesUnrecognizedDeviceAssignmentMode`, `QubesVolumeCopy*`, `QubesVolumeRevisionNotFoundError`, `QubesPoolNotFoundError`, `QubesVolumeNotFoundError`, `QubesInvalid*`, `QubesLabelInUseError`; `qubes/log.py`: replaced `Formatter.formatMessage` with static `fmt` in `__init__` and added `time` / `enable_debug_libvirt`). No QSB regressions introduced.
- Result: Clean.
