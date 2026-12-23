# Bug-Class Security Sweep — Q44-G-0120

Chunk: `Q44-G-0120` (`r44`, class `G`, 243 lines, 35 functions)
File: `qubes-core-admin/qubes/storage/kernels.py:1-243`
Comparison vs `r43`: byte-for-byte identical (`r43-delta.tsv`: `+0/-0`).

## a. C memory & integer safety
- **Not applicable (pure Python):** `qubes/storage/kernels.py` contains no C code, ctypes, FFI, struct packing, or manual buffer/integer-size arithmetic.
- Checked integer inputs reaching `LinuxModules.revisions_to_keep` setter (`kernels.py:124-129`) and `LinuxKernel.revisions_to_keep` setter (`kernels.py:210-215`): `qubes/api/admin.py:732` and `1101` validate decimal integer payloads via `validate_number(..., allow_negative=True)` (max 19 digits) and `qubes/storage/__init__.py:822` enforces `>= -1`; both setters check `if value:` and reject any non-zero value (including `-1`) with `QubesValueError`.

## b. Shared memory & double-fetch
- **No shared memory / grant rings / X11 SHM / XenStore / QubesDB reads** in `kernels.py`.
- Checked filesystem TOCTOU: `LinuxModules.verify` (`kernels.py:148-150` -> `_check_path`, `kernels.py:238-243`) and `LinuxModules.block_device` (`kernels.py:152-159`) call `os.path.exists()` on files under `self.target_dir` (`/var/lib/qubes/vm-kernels`, mode `2770 root:qubes` per `rpm_spec/core-dom0.spec.in:561`). Untrusted qubes cannot write to dom0's `/var/lib/qubes/vm-kernels`, so no cross-boundary TOCTOU exists.
- Checked dynamic lambda binding in `LinuxKernel.init_volume` (`kernels.py:185`): `LinuxModules(self.dir_path, lambda: vm.kernel, **volume_config)` evaluates `vm.kernel` dynamically on every access to `vid`/`kernels_dir`/`path`/`vmlinuz`. Every write to `vm.kernel` passes through `_setter_kernel` (`vm/qubesvm.py:69-81`) and `on_property_pre_set_kernel` -> `validate_kernel` (`app.py:988-1012`) before `_property_init` commits the attribute (`qubes/__init__.py:254-272`).

## c. Path, filename & filesystem safety
- Checked `os.path.join` in `LinuxModules.kernels_dir` (`kernels.py:54-59`), `LinuxModules.path` (`kernels.py:61-66`), `LinuxModules.vmlinuz` (`kernels.py:68-73`), and `LinuxModules.initramfs` (`kernels.py:75-80`):
  - `kernels_dir` joins `self.target_dir` and `self.vid` without local path-traversal filtering.
  - Traced all inputs to `self.vid`:
    1. `vm.kernel` (via `admin.vm.property.Set+kernel`, reachable by `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` qubes under `qubes-rpc-policy/85-admin-backup-restore.policy:20`, or by a configured admin VM): `qubes.property.sanitize` (`qubes/__init__.py:380-414`) restricts to ASCII printable characters (no NUL); `_setter_kernel` (`vm/qubesvm.py:76`) forbids any `'/'` (blocking absolute paths and multi-segment traversal such as `../foo`); `on_property_pre_set_kernel` -> `validate_kernel` (`app.py:988-1012`) checks `os.path.exists('/var/lib/qubes/vm-kernels/<kernel>/vmlinuz')`.
    2. Checked edge cases `.` and `..`: neither `/var/lib/qubes/vm-kernels/vmlinuz` (for `.`) nor `/var/lib/qubes/vmlinuz` (for `..`) exists on a standard Qubes OS dom0, so `validate_kernel` rejects both with `QubesPropertyValueError` ("missing 'vmlinuz' file"). Even if someone manually dropped a dom0-owned `vmlinuz` there, untrusted qubes cannot write to `/var/lib/qubes` or `/var/lib/qubes/vm-kernels`.
    3. `LinuxKernel.list_volumes` (`kernels.py:224-235`) iterates `os.listdir(self.dir_path)` (dom0-owned `vm-kernels`), which never yields `.`, `..`, or strings containing `/`.
  - Checked `self.dir_path` in `LinuxKernel.__init__` (`kernels.py:167-169`): set from dom0 `qubes/config.py:83-89` (`/var/lib/qubes/vm-kernels`) or `qubes.xml`, or via `admin.pool.Add` (`api/admin.py:977-1055`), which has `scope="global", write=True` (`include/admin-global-rwx`, empty/denied by default; not granted to `@tag:backup-restore-mgmt`). Note (non-security / dom0-only): unlike `FilePool.__init__` (`os.path.normpath`) and `ReflinkPool.__init__` (`os.path.abspath`), `LinuxKernel.__init__` stores `dir_path` verbatim without normalizing or validating existence, and `LinuxKernel.setup` (`kernels.py:203-204`) is a no-op; if a dom0 admin passes a non-existent `dir_path`, `list_volumes()` later raises `FileNotFoundError`. Not triggerable by an untrusted qube under defaults.
  - Checked `LinuxKernel.included_in` (`kernels.py:217-222`): delegates to `qubes.storage.search_pool_containing_dir` (`storage/__init__.py:1165-1193`), which canonicalizes paths with `os.path.realpath()` and `os.path.commonpath()`.
  - Checked `LinuxModules.remove` (`kernels.py:111-112`) and `LinuxKernel.destroy` (`kernels.py:197-198`): both are no-ops, preventing deletion of shared dom0 kernel files.

## d. Protocol framing & escaping
- Checked how `LinuxModules` and `LinuxKernel` outputs flow into API responses and libvirt XML:
  - `LinuxModules.block_device` (`kernels.py:152-159`) returns a `BlockDevice(path=self.path, name=self.name, script=None, rw=False, domain=None, devtype='disk')` rendered into `<source dev="{{ device.path }}" />` and `<readonly />` in `templates/libvirt/xen.xml:130-154`. Because `vm.kernel` is verified to exist under `/var/lib/qubes/vm-kernels` in dom0, an untrusted qube cannot inject XML metacharacters (`"`, `<`, `>`) via `vm.kernel`.
  - `LinuxModules.path`, `vid`, `rw`, `revisions_to_keep`, `ephemeral` serialized in `admin.vm.volume.Info` (`api/admin.py:486-515`) and `LinuxKernel.config` serialized in `admin.pool.Info` (`api/admin.py:944-949`): all values come from dom0 filesystem names or constants.
  - `_check_path` (`kernels.py:238-243`) formats `"Missing file: %s" % path` using `%s` (safe in Python; no format-string injection).

## e. Command & option injection (Shell/C/Python)
- **No subprocess, shell, `eval`, `exec`, or environment variable handling** anywhere in `qubes/storage/kernels.py`.
- Checked indirect shell invocation via `admin.vm.volume.Import` (`qubes-rpc/admin.vm.volume.Import` -> `internal.vm.volume.ImportBegin` -> `Storage.import_data` -> `Volume.import_data`): `LinuxModules` intentionally does NOT implement `import_data()`, so `Volume.import_data` (`storage/__init__.py:338-354`) raises `NotImplementedError` before `dd` is ever executed. Thus neither `@tag:backup-restore-mgmt` nor any other caller can overwrite `/var/lib/qubes/vm-kernels/*/modules.img` via `admin.vm.volume.Import` or `admin.vm.volume.Clear`.
- Checked indirect `cryptsetup` invocation via `Volume.start_encrypted` (`storage/__init__.py:217-259`): `LinuxModules.ephemeral` is hardcoded `False` (`kernels.py:101-103`) and its setter unconditionally raises `QubesValueError` (`kernels.py:105-109`), so `Storage.start` (`storage/__init__.py:846`) never calls `start_encrypted()` on a `LinuxModules` volume.

## f. Policy, authorization & state machine
- Checked all qrexec policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `90-default.policy`, `admin-*-*`):
  - Default untrusted qubes (`@anyvm`) can only reach `LinuxModules.is_outdated` (indirectly via `qubes.NotifyUpdates` -> `Storage.outdated_volumes`, `api/misc.py:172`), which returns constant `False`.
  - Paranoid backup restore disposable (`@tag:backup-restore-mgmt`, active only during `qvm-backup-restore --paranoid`) can reach:
    - `admin.vm.CreateInPool.{AppVM,StandaloneVM,TemplateVM}` -> `LinuxKernel.init_volume` (`kernels.py:171-187`) if it requests `pool=linux-kernel` or `pool:<vol>=linux-kernel`. For any writable volume (`root`/`private`/`volatile`), `assert not volume_config["rw"]` (`kernels.py:172`) raises `AssertionError` (and even with `python3 -O`, `LinuxModules.rw` setter at `kernels.py:135-140` raises `QubesValueError`, and `save_on_stop=True` raises `NotImplementedError` at `kernels.py:180-183`). `QubesAdminAPI` catches `Exception` (`api/__init__.py:518`), logs it, and `create_on_disk` / `_vm_create` (`api/admin.py:1739-1744`) cleans up the domain entry cleanly without crashing `qubesd`.
    - `admin.vm.property.Set+kernel` on `@tag:backup-restore-in-progress` qube -> validated by `_setter_kernel` and `validate_kernel`; can only select an already-installed dom0 kernel or empty string `""`.
    - `admin.vm.volume.Info` / `List` -> read-only metadata (`vid`, `path`, `rw=False`, `revisions_to_keep=0`, `ephemeral=False`, `is_outdated=False`).
    - `admin.vm.volume.Set.revisions_to_keep` -> rejects any non-zero value with `QubesValueError` (`kernels.py:124-129`); value `0` is a no-op.
    - `admin.vm.volume.Import` / `ImportWithSize` -> raises `NotImplementedError` via inherited `Volume.import_data`.
  - All `admin.pool.*` endpoints (`Add`, `Remove`, `Info`, `UsageDetails`, `List`, `ListDrivers`, `volume.List`, `Set.revisions_to_keep`, `Set.ephemeral_volatile`) and `admin.vm.volume.{CloneFrom,CloneTo,Set.rw,Set.ephemeral,Clear,Resize,Revert}` require `admin-global-*` or `admin-local-rwx`, which are denied by default to all qubes.
- Checked `LinuxModules.rw` / `revisions_to_keep` / `ephemeral` invariants: cannot be mutated from `False` / `0` / `False` respectively. Even `LinuxModules.import_volume` (`kernels.py:89-96`) is a no-op only for another `LinuxModules` instance and raises `StoragePoolException` for all other volume types.
- Checked `LinuxKernel.init_volume` (`kernels.py:175-178`) migrating `snap_on_start=True` without `source` to `snap_on_start=False`: if `source` IS set with `snap_on_start=True` on a `LinuxKernel` pool, `Volume.__init__` requires `source.pool == self` (also a `LinuxModules`), and `LinuxModules` ignores `snap_on_start` for all runtime behavior (`start`, `stop`, `remove` are no-ops, `rw=False`).
- Note (non-security / unreachable dead code): `LinuxModules.initramfs` (`kernels.py:75-80`) and `LinuxKernel.import_volume` (`kernels.py:200-201`) have no callers anywhere in `r44`. Note also `LinuxKernel.init_volume` (`kernels.py:172`) uses `assert not volume_config["rw"]` instead of raising `QubesValueError`/`StoragePoolException` (covered in `qubes/tests/storage_kernels.py:109`, and safely backed up by `LinuxModules.rw` setter raising `QubesValueError` if Python runs with `-O`).

## g. Network & firewall
- **Not applicable:** `qubes/storage/kernels.py` performs no networking, firewall, routing, DNS, or proxy operations.

## h. Error paths & resource exhaustion
- Checked every method for unbounded memory/CPU/FD consumption or leaked locks/state:
  - All `LinuxModules` methods are O(1) with no loops, locks, file opens, or allocations beyond small path strings.
  - `LinuxModules.is_outdated` (`kernels.py:117-118`, the only method reachable by `@anyvm` via `qubes.NotifyUpdates`) is a single `return False`.
  - `LinuxKernel.list_volumes` (`kernels.py:224-235`) runs `os.listdir(self.dir_path)` on dom0's `/var/lib/qubes/vm-kernels` (typically a few installed kernel packages; not writable by guests and not callable by guests under default policies).
  - Checked `Volume.state_file` (`storage/__init__.py:534-542`) interaction when `Storage.start` / `Storage.stop` run on a VM with `vm.kernel == ""`: `state_file` is `/var/run/qubes/volume-running-linux-kernel:` (a shared dom0 file across all `kernel=""` VMs), touched on start and removed on stop; however `LinuxModules.snapshots_disabled` is always `False` (`revisions_to_keep == 0`, `save_on_stop == False`) and `LinuxModules` never calls `is_running()`, so no lock/state corruption or security impact occurs.
  - Checked exception handling when `LinuxKernel.init_volume` raises `AssertionError` (`kernels.py:172`) or `NotImplementedError` (`kernels.py:181`): `QubesAdminAPI` catches `Exception` (`api/__init__.py:518-531`) and `_vm_create` deletes `self.app.domains[vm]` (`api/admin.py:1742-1744`), leaving no leaked domain state or daemon crash.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) for `kernels.py`, `LinuxKernel`, `LinuxModules`, `vm-kernels`, `qubes/storage`, `admin.pool`, and paranoid backup restore advisories:
  - No historical QSB or prior advisory targets `qubes/storage/kernels.py`.
  - Related paranoid backup restore advisories (`ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`, `ADV:67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore`, `QubesOS/qubes-issues#11358`, `#11412`, `#11414`) were checked to ensure no sibling bypass exists via `admin.vm.CreateInPool`, `admin.vm.property.Set+kernel`, or `admin.vm.volume.*` on `LinuxKernel`/`LinuxModules`; all paths into `kernels.py` fail closed.
  - Related storage audit `AUDIT:exp-u49-2026-12-14` (`qubes/storage/zfs.py`) involves dom0 mounting guest-controlled ZFS pools; not applicable to `kernels.py` (which only reads dom0-installed `/var/lib/qubes/vm-kernels` and attaches `modules.img` read-only).
