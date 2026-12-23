# Whole-Chunk Bug-Class Sweep Checklist — Q44-G-0118

- **Chunk:** `Q44-G-0118` (`r44`, class `G`, 673 lines, 59 functions)
- **Target file:** `qubes-core-admin/qubes/storage/callback.py:1-673`
- **Threat model:** Untrusted qube / stubdom / USBVM / NetVM / peer qube -> dom0 (`qubesd` storage pool driver) under Qubes OS defaults.
- **Result:** 0 cross-boundary security leads across all 9 bug classes (dom0-only functional/reliability caveats noted separately below).

## a. C Memory & Integer Safety
- **Checked:** Whole file (`qubes-core-admin/qubes/storage/callback.py:1-673`) — pure Python module, no C extensions, ctypes, or raw memory operations.
- **Integer conversions & bounds checked:**
  - `callback.py:266`: `int(bdriver_args.get("revisions_to_keep", 1))` — sourced strictly from dom0-owned `/etc/qubes_callback.json`.
  - `callback.py:531-534` (`CallbackVolume.resize`) and `callback.py:549-552` (`CallbackVolume.import_data`): `size` arrives as an `int` validated by `AbstractQubesAPI.validate_number` (`qubes/api/__init__.py:357-379`, non-negative ASCII integer `< 20` digits; additionally bounded to 21 bytes in `qubes-rpc/admin.vm.volume.Import:43`), and is passed as `str(size)` via `shlex.quote` and forwarded to backend `resize`/`import_data`.
  - `callback.py:461-466` / `callback.py:660-664` (`__setattr__`): `revisions_to_keep` validated as `int >= -1` in `qubes/api/admin.py:735-738,1102-1105` and `qubes/storage/__init__.py:818`.
- **Finding:** Clean (no memory corruption, integer overflow, truncation, or signedness defect).

## b. Shared Memory & Double-Fetch
- **Checked:** Whole file (`callback.py:1-673`) for vchan, Xen grant rings, X11 SHM, QubesDB, XenStore, or guest-mutable memory accesses. None exist in `callback.py`.
- **Concurrency & TOCTOU checked:**
  - `callback.py:208-210`: `/etc/qubes_callback.json` is opened once in `CallbackPool.__init__` and cached in `self._cb_conf` and `self._cb_cmd_arg`; file is dom0 root-owned and absent in default Qubes OS installs.
  - `callback.py:256-258,280-292`: lazy one-time initialization (`pre_sinit`) uses double-checked locking with `asyncio.Lock` (`self._cb_init_lock`) and resets `self._cb_requires_init = False` only after `await self._callback("pre_sinit")` succeeds.
  - `callback.py:368-370`: `_process_signals` intentionally calls `self._cb_impl.setup()` rather than `self.setup()` to avoid self-deadlocking on `self._cb_init_lock`.
  - `callback.py:518-565,603-620`: `CallbackVolume` async methods invoke callbacks outside `Volume._lock` while backend methods retain their own `@Volume.locked` locks; VM start/stop is serialized by `vm.startup_lock`. No cross-boundary TOCTOU or privilege escalation arises.
- **Finding:** Clean.

## c. Path, Filename & Filesystem Safety
- **Checked:**
  - `callback.py:208-209`: hardcoded path `config_path = "/etc/qubes_callback.json"`, read-only, root-owned in dom0, not created by default (only `/usr/share/doc/qubes/qubes_callback.json.example` is packaged per `rpm_spec/core-dom0.spec.in:408`).
  - `callback.py:393-396,405-410,481-498`: volume paths and `vid`s are constructed and validated by the underlying backend (`FilePool`, `ThinPool`, `ReflinkPool`, `ZFSPool`, `LinuxKernel`), never constructed by string concatenation in `callback.py`.
  - `callback.py:608-612` (`CallbackVolume.export_end`): `path` is the dom0 export path produced by `export()`, delegated to `self._cb_impl.export_end(path)` and shell-quoted for `post_volume_export_end`.
  - `callback.py:672-673` (`CallbackVolume.encrypted_volume_path`): delegates to `self._cb_impl.encrypted_volume_path(qube_name, device_name)` (which uses injective escaping in `qubes/storage/__init__.py:455-470` or LVM vid escaping in `qubes/storage/lvm.py:871-877`).
- **Finding:** Clean (no path traversal, symlink following, temp-file race, or ownership defect in `callback.py`).

## d. Protocol Framing & Escaping
- **Checked:**
  - `callback.py:235-237`: `json.dumps(self._cb_conf, sort_keys=True, indent=2)` serializes dom0 JSON config.
  - `callback.py:317-319`: `shlex.quote(str(a))` escapes every element of `args` before joining into the `/bin/bash -c` command line; verified Python `shlex.quote` (`re.ASCII`) single-quotes whitespace, newlines, non-ASCII, and all shell metacharacters.
  - `callback.py:331-333`: decodes subprocess `stdout`/`stderr` with `locale.getpreferredencoding()` (dom0-only reliability caveat if a user script prints non-UTF-8 bytes; no cross-boundary input reaches callback stdout).
  - `callback.py:334-341`: `subprocess.CalledProcessError` includes `cmd`/`output`/`stderr`, which is caught by `AbstractQubesAPI.respond` (`qubes/api/__init__.py:518-528`), logged in dom0 only, and NOT serialized to the Admin API client.
  - `callback.py:355-370` (`_process_signals`): requires explicit `"signal_back": true` in dom0 JSON and checks exact line equality `line == "SIGNAL_setup"` on `out.splitlines()`. No attacker-controlled argument (`pool.name`, `vm.name`/`vid`, `volume.name`, `size`, `success`) can contain newlines (`\n`/`\r`), preventing line-splitting signal injection even if a user callback echoes arguments.
- **Finding:** Clean.

## e. Command & Option Injection (Shell/C/Python)
- **Checked:**
  - `callback.py:294-356` (`CallbackPool._callback`) and `callback.py:504-509` (`CallbackVolume._callback`): the sole subprocess execution site in the chunk is `asyncio.create_subprocess_exec("/bin/bash", "-c", cmd, stdout=PIPE, stderr=PIPE)` (`callback.py:326-328`).
  - Command prefix `cmd` comes exclusively from dom0-owned `/etc/qubes_callback.json` (`self._cb_conf.get(cb)` or `self._cb_conf.get("cmd")`).
  - Specific hook overrides (`pre_*`/`post_*`) receive zero appended arguments (`callback.py:305`: `args = []`).
  - Generic `cmd` receives `[self.name, bdriver, cb, conf_id, cmd_arg, *cb_args]` where every item is individually quoted with `shlex.quote(str(a))` (`callback.py:317`).
  - Traced every caller's `cb_args` and metadata: `self.name` (`[A-Za-z0-9-_.]` in `api/admin.py:1019`), `bdriver` (dom0 JSON), `cb` (hardcoded literal), `conf_id` (key present in dom0 JSON), `cmd_arg` (dom0 JSON), `vol.name` (`root`/`private`/`volatile`/`kernel`), `vol.vid` (backend-derived from `validate_name` `^[a-zA-Z][a-zA-Z0-9_-]{0,30}$`, cannot start with `-`), `vol.source` (`None` or vid), `size` (non-negative int), `success` (`bool`), `src_volume.vid` (existing pool vid), `path` (dom0 export path). None can inject shell syntax, NUL bytes, newlines, or leading `-` options into positional args `$6..$9`.
  - No `eval`, `exec`, `os.system`, or environment variable smuggling (`QREXEC_*`/`LD_*`/`PATH`) exists in `callback.py`.
- **Finding:** Clean.

## f. Policy, Authorization & State Machine
- **Checked:**
  - Entry point registration: `qubes-core-admin/setup.py:97,106` registers `callback = qubes.storage.callback:CallbackPool`.
  - Admin API policy reachability under Qubes OS defaults:
    - `admin.pool.Add`, `Remove`, `Set.ephemeral_volatile`, `Set.revisions_to_keep` (`qubes/api/admin.py:977-1134`) are `scope="global", write=True` -> gated by `include/admin-global-rwx`, which is empty (deny all non-dom0) by default (`qubes-rpc-policy/admin-global-rwx`).
    - `admin.pool.List`, `ListDrivers`, `Info`, `UsageDetails`, `volume.List` are `scope="global", read=True` -> gated by `include/admin-global-ro`, empty by default.
    - `admin.vm.volume.Resize`, `Revert`, `CloneFrom`, `CloneTo`, `Clear`, `Set.rw`, `Set.ephemeral` are `scope="local", write=True` -> gated by `include/admin-local-rwx`, empty by default.
    - `85-admin-backup-restore.policy` allows `@tag:backup-restore-mgmt` (paranoid backup restore DispVM) to call `admin.vm.Create[InPool].*`, `admin.vm.volume.Import[WithSize]`, `Info`, `List`, and `Set.revisions_to_keep` on `@tag:backup-restore-in-progress` VMs; all parameters reaching `CallbackVolume` are strictly validated (`validate_name`, `validate_number`, strict `bool`, fixed volume names) and shell-quoted.
    - Ordinary AppVMs/DispVMs/NetVMs/USBVMs have no Admin API access to `CallbackPool`/`CallbackVolume`; guest shutdown can trigger `CallbackVolume.stop` via libvirt lifecycle event with zero guest-controlled data.
  - Delegation & descriptor interactions (`callback.py:436-472, 623-673`): verified `_cb_*` isolation in `__setattr__`/`__delattr__`, `Pool.volumes` via `super().__init__` overwriting `_cb_impl._volumes_collection` to `VolumesCollection(self)`, `CallbackVolume.import_volume` returning `self` (`callback.py:565`), `CallbackVolume.encrypted_volume_path` delegation (`callback.py:672-673`), and `Volume.start_encrypted`/`stop_encrypted`/`ephemeral` resolution.
  - **Non-security dom0-only state/persistence caveats noted:**
    1. `CallbackPool.config` (`callback.py:379-385`) omits `ephemeral_volatile` and `revisions_to_keep` and `CallbackPool.__init__` (`264-270`) ignores them from `qubes.xml`, so `qvm-pool --set <cb_pool> ephemeral_volatile=True` (or `revisions_to_keep=...`) succeeds via `__setattr__` (`461-466`) but silently reverts on `qubesd` restart/reboot; additionally `callback.py:267` uses `bool(...)` rather than `qubes.utils.parse_bool(...)`.
    2. `CallbackPool.list_volumes` (`405-407`), `CallbackPool.get_volume` (`409-410`), and `CallbackVolume.revisions` (`579-581`) lack the `_cb_requires_init` guard present on `included_in`/`size`/`usage`/`usage_details`/`is_dirty`/`is_outdated`/`block_device`, causing failures if queried before `pre_sinit` on an unmounted pool (including `admin.vm.volume.Revert` checking `volume.revisions` before awaiting `revert()`).
    3. `CallbackPool.destroy` (`387-391`) has no production caller in `Qubes.remove_pool` (`qubes/app.py:1807-1834`), so `post_destroy` does not execute during `qvm-pool -r`.
    4. Wrapping `ZFSPool` in `CallbackPool` breaks `ZFSVolume.is_outdated` (`zfs.py:2744` checks `isinstance(self.source, ZFSVolume)`).
- **Finding:** Clean against the cross-boundary threat model (above items are dom0-only functional/persistence defects on an opt-in driver, not triggerable by an untrusted qube).

## g. Network & Firewall
- **Checked:** Whole file (`callback.py:1-673`). No networking, sockets, netfilter/nftables rules, DNS, routing, or proxy code exists in this storage driver.
- **Finding:** Clean (not applicable).

## h. Error Paths & Resource Exhaustion
- **Checked:**
  - `callback.py:209-215`: missing or malformed `/etc/qubes_callback.json` raises `FileNotFoundError`/`JSONDecodeError` (dom0 config only; tested in `TC_93_CallbackPool`).
  - `callback.py:220-250`: invalid `conf_id` or `bdriver` raises `StoragePoolException` cleanly; missing `bdriver_args` raises `TypeError` (dom0 config only).
  - `callback.py:284-288`: if `pre_sinit` raises, `_cb_requires_init` remains `True` and `_cb_init_lock` is released cleanly.
  - `callback.py:327-333`: `proc.communicate()` has no timeout and buffers full stdout/stderr in memory, and `decode(encoding)` can raise `UnicodeDecodeError` — however, the executed binary and its output are dom0-configured scripts, not untrusted qube data.
  - `callback.py:398-403`: `setup()` clears `_cb_requires_init` before `pre_setup` runs (if `add_pool` fails, the pool object is discarded; if `setup_pools` fails, `_cb_requires_init` remains `False`).
  - `callback.py:518-523,536-541`: failing `post_volume_create`/`post_volume_start` leaves the newly created/started backend volume in place without rollback (dom0 hook error path).
  - No leaked locks or file descriptors on error (`async with self._cb_init_lock`, `with open(...)`).
- **Finding:** Clean against cross-boundary DoS / resource exhaustion under Qubes OS defaults.

## i. Historical QSB & Duplicate Check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv`: searched for `callback`, `storage/`, `admin.pool`, `pool.Add`, and `qubes-core-admin`; zero QSBs or advisories involve `qubes/storage/callback.py`.
  - `/srv/lanes/qubeswave/ref/tracker/`: grepped for `callback.py`, `CallbackPool`, `CallbackVolume`, `storage/callback`, `admin.pool.Add`; only packaging/lint/build log mentions exist, zero prior advisories or reports.
  - `r43` vs `r44` comparison (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/storage/callback.py` vs `r44`): the only difference is removal of unused `UnhandledSignalException` (lines 35-40 in `r43`); all 59 audited functions are identical across `r43` and `r44`.
  - Cross-repo semantic search via `qubesidx.py similar` (on `CallbackPool._callback` and `CallbackPool.__init__`) and `qubesidx.py query` (subprocess `bash -c`/`shlex.quote` and pool `ephemeral_volatile`/`revisions_to_keep` persistence): confirmed no sibling callback storage driver exists in `r44` and all other storage pools (`file.py`, `lvm.py`, `reflink.py`, `zfs.py`) properly include `ephemeral_volatile` and `revisions_to_keep` in their `config` property.
- **Finding:** Clean (no incomplete QSB fixes or cross-boundary variants in this chunk).
