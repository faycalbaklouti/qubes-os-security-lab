# Bug-Class Sweep Checklist — Chunk Q43-D-0066

Target: `qubes-core-admin/qubes/storage/callback.py:1-681` (tree `r43`, class `R43D`, 60 functions).

## a. C memory & integer safety
- **Checked:** Full file (`callback.py:1-681`). Pure Python module with no C code, ctypes, CFFI, or raw memory/buffer operations.
- **Integer handling:** `CallbackPool.__init__` (`callback.py:274`) casts `bdriver_args.get("revisions_to_keep", 1)` to `int` from dom0 root-only `/etc/qubes_callback.json`. `CallbackVolume.resize` (`callback.py:539-542`) and `CallbackVolume.import_data` (`callback.py:557-560`) receive `size` validated upstream by `AbstractQubesAPI.validate_size()` (`qubes/api/__init__.py:249-263`, non-negative ASCII digits, max 19 digits, no leading zeros) or `None`.
- **Result:** Clean.

## b. Shared memory & double-fetch
- **Checked:** Full file (`callback.py:1-681`). No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads.
- **Concurrency / TOCTOU:** Lazy initialization uses double-checked locking via `self._cb_init_lock = asyncio.Lock()` (`callback.py:264-266`) in `CallbackPool._assert_initialized` (`callback.py:298-300`) and `CallbackPool._init` (`callback.py:288-296`). `self._cb_requires_init` is cleared only after `pre_sinit` succeeds.
- **Result:** Clean.

## c. Path, filename & filesystem safety
- **Checked:**
  - `CallbackPool.__init__` (`callback.py:216-233`): hardcodes `config_path = "/etc/qubes_callback.json"` (dom0 root-owned). `conf_id` is never joined into a path; it is only used as a dictionary key in `conf_all[self._cb_conf_id]` (`callback.py:225`).
  - `CallbackVolume.export_end` (`callback.py:616-620`): `path` comes from backend `export()` in dom0 (backup or `import_volume`), never from a guest.
  - `CallbackVolume.encrypted_volume_path` (`callback.py:680-681`): forwards `(qube_name, device_name)` to `self._cb_impl.encrypted_volume_path(...)`. `qube_name` is validated by `qubes/vm/__init__.py:44-85` (`^[a-zA-Z][a-zA-Z0-9_.-]*$`, len <= 31) and `device_name` is a fixed VM volume key.
  - No temporary files, symlinks, or chmod/chown operations exist in `callback.py`.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:**
  - `CallbackPool._callback` (`callback.py:323-324`): every argument in `args` is escaped with `shlex.quote(str(a))` before joining with `cmd` for `["/bin/bash", "-c", cmd]`.
  - `CallbackPool._process_signals` (`callback.py:366-378`): only executes when `self._cb_conf.get("signal_back", False) is True` (`callback.py:363`) and matches exact full lines (`line == "SIGNAL_setup"`, `callback.py:372`). Checked every caller providing values in `args` (`pool.name`, `vm.name`, `vol.name`, `vol.vid`, `vol.source`, `size`, `success`, `src_volume.vid`, `path`): none can carry guest-injected `\n`, `\r`, or `\x00`.
  - `CallbackPool.config` (`callback.py:387-393`): serializes only `name`, `driver`, and `conf_id`, never `bdriver_args` or shell commands from `/etc/qubes_callback.json`.
  - Format strings in `UnhandledSignalException.__init__` (`callback.py:38-39`) and `CallbackPool.__init__` (`callback.py:221, 230, 239, 252, 258`) and logging calls (`callback.py:327-333, 349-360, 374`) use constant format templates.
- **Result:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `CallbackPool._callback` (`callback.py:302-364`): runs `asyncio.create_subprocess_exec("/bin/bash", "-c", cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)`.
  - `cmd` comes exclusively from dom0 root-owned `/etc/qubes_callback.json` (specific event hook key or fallback `"cmd"`). Event-specific callbacks (`pre_sinit`, `pre_setup`, `post_destroy`, `pre_volume_*`, `post_volume_*`) pass `args = []` (`callback.py:311`).
  - Generic `cmd` passes `[self.name, self._cb_conf["bdriver"], cb, self._cb_conf_id, self._cb_cmd_arg, *cb_args]`, each escaped with `shlex.quote(str(a))` (`callback.py:323`). Single-quote escaping neutralizes all bash expansion and command separators.
  - Option injection (`-` prefix): `vm.name` rejects leading `-` (`qubes/vm/__init__.py:64`), `vol.name` is fixed (`root`, `private`, `volatile`, `kernel`), `vol.vid` begins with backend pool/directory prefix, and `size` is non-negative (`allow_negative=False` at `qubes/api/admin.py:514` and `qubes/api/internal.py:222`). `pool.name` could begin with `-` only if created via dom0 CLI or a non-default VM explicitly granted `admin.pool.Add` (`qubes/api/admin.py:772`, denied by default via empty `include/admin-global-rwx`).
  - Backend class loading (`callback.py:248-259`): uses `qubes.utils.get_entry_point_one(qubes.storage.STORAGE_ENTRY_POINT, bdriver)` from dom0 config and checks `issubclass(cls, qubes.storage.Pool)`.
  - Environment: inherits dom0 `qubesd` environment with no guest-controlled env vars.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - Default qrexec policies (`qubes-rpc-policy/admin-global-{ro,rwx}`, `admin-local-{ro,rwx}`, `85-admin-backup-restore.policy`, `90-admin-default.policy.header`):
    - All `admin.pool.*` methods are denied to untrusted qubes by default.
    - Regular AppVMs can trigger DispVM lifecycle on a `CallbackPool` via default `$anyvm $dispvm allow` services (`create`, `start`, `stop`, `remove`, `verify`, `block_device`, `encrypted_volume_path`, `is_dirty`, `is_outdated`), without controlling any callback parameters.
    - `@tag:backup-restore-mgmt` (paranoid backup restore DispVM) is allowed `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}` (`allow_pool=False`, `vm.name` validated), `admin.vm.volume.{Import,ImportWithSize}` (`size` validated), `admin.vm.volume.{Info,List}`, and `admin.vm.volume.Set.revisions_to_keep` (int >= -1). None bypass `CallbackPool`/`CallbackVolume` guards or inject into callbacks.
  - Proxy/delegation completeness across all 5 backends (`file.py`, `lvm.py`, `reflink.py`, `zfs.py`, `kernels.py`) via AST comparison against base `qubes.storage.Pool` and `qubes.storage.Volume`:
    - `CallbackVolume.encrypted_volume_path` (`callback.py:680-681`) correctly forwards to `self._cb_impl.encrypted_volume_path`, preserving `ThinVolume`'s `/dev/mapper/<vid>@crypt` naming.
    - `CallbackVolume.__setattr__` (`callback.py:668-672`) forwards all non-`_cb_` attribute writes to `self._cb_impl`, so backend setters (`Volume.ephemeral.setter`, `LinuxModules.ephemeral.setter`) run on `self._cb_impl`.
    - `Volume.start_encrypted`/`stop_encrypted` call `self.start()`/`self.stop()`/`self.block_device()` on `CallbackVolume`, preserving lazy init and callbacks.
    - `CallbackVolume.import_volume` (`callback.py:568-573`) returns `self` (keeping the `CallbackVolume` wrapper, matching `QubesOS/qubes-core-admin#937`).
  - Non-security functional quirks noted (dom0-only, no cross-boundary security impact):
    - `UnhandledSignalException` (`callback.py:35-40`) is unreachable dead code in `r43` (removed in `r44`).
    - `CallbackPool.__init__` (`callback.py:275-277`) passes `bool(bdriver_args.get("ephemeral_volatile", False))` rather than `qubes.utils.parse_bool(...)`; a dom0 string `"False"` in `/etc/qubes_callback.json` evaluates to `True` (fails closed, enabling ephemeral encryption rather than disabling it).
    - `CallbackPool.destroy` (`callback.py:395-399`) implements `Pool.destroy()`, though `Qubes.remove_pool` (`qubes/app.py:1483-1510`) emits `pool-delete` without directly calling `pool.destroy()`.
    - Synchronous accessors `list_volumes`/`get_volume`/`revisions`/`size`/`path`/`usage` do not guard on `_cb_requires_init`, while `is_dirty()`/`is_outdated()`/`block_device()` return `False`/`False`/`None` before lazy init; backend async mutators always invoke `_assert_initialized()` first.
    - The `@<prop>.setter` descriptors on `CallbackPool` (`private_img_size`, `root_img_size`) and `CallbackVolume` (`size`, `devtype`, `domain`, `path`, `usage`) are bypassed by `__setattr__` forwarding non-`_cb_` names directly to `self._cb_impl` (identical runtime effect).
- **Result:** Clean (no cross-boundary security defects).

## g. Network & firewall
- **Checked:** Full file (`callback.py:1-681`). Dom0 storage driver only; no networking, firewall, nftables, DNS, or conntrack code.
- **Result:** Not applicable / clean.

## h. Error paths & resource exhaustion
- **Checked:**
  - `CallbackPool._init` (`callback.py:288-296`): exception in `pre_sinit` releases `_cb_init_lock` and leaves `_cb_requires_init = True` so later calls retry cleanly. `_process_signals` (`callback.py:378`) invokes `self._cb_impl.setup()` directly to avoid deadlocking on `_cb_init_lock`.
  - `CallbackPool._callback` (`callback.py:341-348`): non-zero exit raises `subprocess.CalledProcessError` (containing `cmd`, `stdout`, `stderr`). Verified in `qubes/api/__init__.py:399-423` that non-`QubesException` exceptions are logged only to dom0's journal and abort the transport without returning exception text to the VM caller (no disclosure of `/etc/qubes_callback.json`).
  - `CallbackPool._callback` (`callback.py:338-340`): `await proc.communicate()` has no timeout and decodes stdout/stderr with `locale.getpreferredencoding()` without `errors="replace"`, but only runs dom0 admin-configured scripts.
  - `CallbackPool.setup` (`callback.py:406-411`): if `pre_setup` fails during `Qubes.add_pool`, `add_pool` (`qubes/app.py:1478-1479`) aborts before registering the pool in `self.pools`.
- **Result:** Clean.

## i. Historical QSB & duplicate check
- **Checked:**
  - Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/advisories/`: zero QSBs or advisories affect `qubes/storage/callback.py`.
  - Checked `/srv/lanes/qubeswave/ref/tracker/work/STYLE-CORE-ADMIN/data/maintainer-comments-core-admin-client.json`: found two merged functional PRs (`QubesOS/qubes-core-admin#935` and `#937`), both already incorporated in `r43`.
  - Diffed `r43` vs `r44` (`qubes-core-admin/qubes/storage/callback.py`): the only change in `r44` is deleting unused `UnhandledSignalException` (`callback.py:35-40`).
  - Checked `qubesidx.py similar r43:qubes-core-admin/qubes/storage/callback.py:CallbackPool._callback` and `qubesidx.py query "storage pool callback bash subprocess shlex quote"`: no unreviewed sibling callback storage drivers exist.
- **Result:** Clean.
