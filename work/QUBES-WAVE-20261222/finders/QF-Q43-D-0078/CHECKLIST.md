# Bug-Class Audit Checklist: Q43-D-0078

Chunk: `Q43-D-0078` (`r43`, class `R43D`, 639 lines, 35 functions)
Files:
- `qubes-core-admin/qubes/vm/adminvm.py:1-491` (29 functions)
- `qubes-core-admin/qubes/vm/appvm.py:1-148` (6 functions)

## a. C memory & integer safety
- **Checked:** Pure Python modules (no C code, `ctypes`, `cffi`, or struct packing). Checked integer/float parsing and arithmetic in `adminvm.py:189-192` (`AdminVM.get_mem` parsing `/proc/meminfo`), `adminvm.py:201-208` (`AdminVM.get_mem_static_max`), `adminvm.py:216-220` (`AdminVM.get_cputime`), `adminvm.py:396-400` (`preload-dispvm-threshold` `.isdigit()`), and `adminvm.py:415-424` (`preload-dispvm-delay` `float(value)`).
- **Found:** No cross-boundary memory or integer safety defects. Minor dom0-only validation notes (unreachable by untrusted qubes under default policy): `adminvm.py:420` (`float(value)`) accepts `nan`/`inf`/`-inf` (lacks `math.isfinite`), and `adminvm.py:397` (`value.isdigit()`) accepts non-ASCII Unicode digits if called directly from dom0 Python API (`admin.vm.feature.Set` at `qubes/api/admin.py:1178-1187` restricts payloads to printable ASCII).

## b. Shared memory & double-fetch
- **Checked:** QubesDB and XenStore interactions in `adminvm.py:97-104` (`AdminVM.__init__` -> `start_qdb_watch()`), `adminvm.py:284-291` (`AdminVM.untrusted_qdb`), and `adminvm.py:140-149` (`AdminVM.libvirt_domain`).
- **Found:** Clean. `AdminVM.untrusted_qdb` opens dom0's own local QubesDB (`qubesdb.QubesDB("dom0")`), which guests cannot write to; `start_qdb_watch()` watches only dom0's local QubesDB. Neither file reads guest shared memory, grant rings, or untrusted guest QubesDB/XenStore keys.

## c. Path, filename & filesystem safety
- **Checked:** All filesystem paths in `adminvm.py:189` (`/proc/meminfo` fixed path), `adminvm.py:346` (`qubes.config.system_path["qrexec_rpc_multiplexer"]`), and volume configuration handling in `appvm.py:31-40` (`template_changed_update_storage`), `appvm.py:55-83` (`default_volume_config`), and `appvm.py:97-112` (`AppVM.__init__`).
- **Found:** Clean. `AdminVM.get_mem` reads only the constant path `/proc/meminfo`. `AdminVM.run_service` invokes `/usr/lib/qubes/qubes-rpc-multiplexer` with `service`; traced all in-tree callers reaching `AdminVM` (`qubesappmenusext/__init__.py:74,100`, `qubesguidaemon/mic.py:139,174`, `qubesusbproxy/core3ext.py:786`, `qubes/api/admin.py:1910`) and verified every caller passes either a constant service name or a constant prefix plus a `validate_name`-validated VM name (`[a-zA-Z][a-zA-Z0-9_-]*`) or an existing dom0 `/etc/qubes/backup/<arg>.conf` profile checked for `"/" not in self.arg` (`qubes/api/admin.py:1979,1986`). In `appvm.py:107-110`, copying extra template volumes strips `"vid"` so AppVMs cannot alias template volume IDs; `template_changed_update_storage` updates only `snap_on_start=True, source=None` default volumes (`root`), and `lvm.py:486` blocks committing imports to `save_on_stop=False` volumes.

## d. Protocol framing & escaping
- **Checked:** XML property migration in `appvm.py:87-95` (`dispvm_allowed` -> `template_for_dispvms`), property definitions and setters in `adminvm.py:42-94` (`_setter_denied_list`, `_setter_kbd_layout`), and argument forwarding in `adminvm.py:317-353`.
- **Found:** Clean. `appvm.py:87-95` runs only on dom0 `qubes.xml` load and parses `node_dispvm_allowed.text` strictly through `qubes.property.bool`. `adminvm.py:79-94` delegates `devices_denied` and `keyboard_layout` to strict regex/ASCII setters (`qubes/vm/qubesvm.py:138-219`), and dom0 properties are not writable by guests under defaults.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Subprocess execution in `adminvm.py:293-353` (`AdminVM.run_service`) and `adminvm.py:355-381` (`AdminVM.run_service_for_stdio`), plus downstream execution in `qubes-core-qrexec/lib/qubes-rpc-multiplexer` and `qubes-desktop-linux-common/qubesappmenus/qubes.UpdateAppMenusFor`.
- **Found:** Clean. `AdminVM.run_service` uses `asyncio.create_subprocess_exec(*cmd, **kwargs)` with no shell, uses `--` after `runuser -u <user>`, resolves `source` through `self.app.domains[source].name`, and no untrusted caller controls `user`, `source`, or arbitrary `service` strings. Non-security dom0-local note: `adminvm.py:326-330` catches only `KeyError` (fixed in `r44` to `(KeyError, IndexError)`) when looking up `grp.getgrnam("qubes").gr_mem[0]` and falls back to `"root"` on `KeyError`, which is unreachable/uncontrollable by guests.

## f. Policy, authorization & state machine
- **Checked:** All `AdminVM` lifecycle overrides (`adminvm.py:226-282`), `AdminVM` immutable properties (`adminvm.py:42-77`), `AdminVM` preload feature handlers (`adminvm.py:383-491`), `AppVM` template property and handlers (`appvm.py:48-53,114-148`), default policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `admin-local-rwx`, `90-default.policy`), and `qubes/ext/admin.py` / `qubes/ext/backup_restore.py`.
- **Found:** Clean across all cross-boundary attacker models.
  - `AdminVM` lifecycle methods (`start`, `suspend`, `shutdown`, `pause`, `unpause`, `resume`, `kill`) unconditionally raise `QubesVMNotHaltedError`/`QubesVMError`, and `is_halted()` returns `False` so halted-only mutations reject dom0.
  - `admin.vm.Create.AdminVM` is excluded from installed RPC services (`Makefile:216`); `admin.vm.feature.Set`/`Remove` and `admin.vm.property.Set`/`Reset` on `dom0` are denied to all guests under default policy (`admin-local-rwx` is empty; `85-admin-backup-restore.policy` targets only `@tag:backup-restore-in-progress`; `qubes.FeaturesRequest` targets `self.src` and ignores `preload-dispvm-*`).
  - For `@tag:backup-restore-mgmt` (paranoid backup restore DispVM): `admin.vm.Create.AppVM` enforces `VMProperty(vmclass=TemplateVM)` (`allow_none=False`), `BackupRestoreExtension` blocks starting `@tag:backup-restore-in-progress` qubes, `AppVM.on_property_pre_reset_template` unconditionally forbids unsetting `template`, and `AppVM.on_property_pre_set_template` forbids changing `template` while running.
  - Non-security dom0-only notes: (1) `adminvm.py:456-467` (`on_feature_pre_set_preload_dispvm_max`) skips validating `value` when `self.app.default_dispvm` is `None`; (2) `adminvm.py:55-61` (`AdminVM.default_dispvm`) lacks `setter_disposable_template` in `r43` (added in `r44`, though `DispVM._setter_template` still checks `template_for_dispvms`); (3) `appvm.py:131-148` with `dvmtemplate.py:458` can touch a preloaded `DispVM`'s storage while its async removal runs (dom0-only, redesigned via `active_template` in `r44`).

## g. Network & firewall
- **Checked:** Whole chunk (`adminvm.py:1-491`, `appvm.py:1-148`).
- **Found:** Clean. Neither file defines, parses, or applies network, routing, DNS, or firewall rules (`AdminVM` has no network interface/netvm; `AppVM` inherits networking from `QubesVM`/`NetMixin` outside this chunk).

## h. Error paths & resource exhaustion
- **Checked:** Exception handling and state cleanup in `adminvm.py:140-149,178-220,293-381,426-491` and `appvm.py:85-148`, plus caller error handling in `qubes/api/__init__.py:340-409` and `qubes/app.py:1416-1440`.
- **Found:** Clean.
  - Passing a non-`QubesVM` domain (e.g. `dom0` or a `RemoteVM`) as `self.arg` to `admin.vm.Create.AppVM+<arg>` from `@tag:backup-restore-mgmt` hits `AttributeError` on `template.volume_config` at `appvm.py:104` before `super().__init__` runs `VMProperty.__set__`. Because this happens before `self.domains.add()` (`qubes/app.py:1439`) and before `create_on_disk()`, and `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:399`) catches `Exception` and aborts only that client connection, no state leaks and `qubesd` is unaffected.
  - `AdminVM.get_mem_static_max` and `AdminVM.get_cputime` catch `libvirt.libvirtError` with safe defaults.
  - `AdminVM.run_service_for_stdio` invokes only dom0-local services (`UpdateAppMenusFor` with `--quiet`, `AudioInput*`, `USBDetach`, `BackupPassphrase`) where guests do not stream arbitrary unbounded output directly into `qubesd`.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/` against `adminvm.py`, `appvm.py`, `preload-dispvm-*`, `run_service`, `template_changed_update_storage`, and paranoid backup restore.
- **Found:** No missed QSB regressions or unpatched sibling variants in `adminvm.py` or `appvm.py`. Prior tracker items touching nearby code (`ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic` referencing `AdminVM.untrusted_qdb` via `mic.py`; `AUDIT:upstream-delta-2026-12-22` referencing `r44` `AdminVM.get_mem`/`get_cputime` refactor; `QubesOS/qubes-core-admin#1041` referencing `r44` `active_template`; `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation` and `QubesOS/qubes-core-admin#1032`/`#1033`) all lie in other files/modules or `r44`-only changes.
