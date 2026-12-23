# Bug-Class Sweep Checklist - Chunk Q44-G-0090

Target: `qubes-core-admin/qubes/app.py:890-1784` (tree `r44`, class `G`, 895 lines, 25 functions).

## a. C memory & integer safety
- Pure Python module (`qubes/app.py`); no direct C pointer/buffer manipulation, `ctypes`, or manual allocation in lines 890-1784.
- Integer/range math checked:
  - `VMCollection.get_new_unused_dispid` (`app.py:891-912`): `int(qubes.config.max_dispid**0.5)` = 100 iterations over `randrange(1, 10000)` (9,999 IDs), with `int(time.monotonic()) - self._recent_dispids[dispid] < 7 * 24 * 60 * 60`. No integer overflow, but sampling exhaustion causes `LookupError` DoS (see LEAD `Q44-G-0090-01`).
  - `_default_maxmem` (`app.py:1054-1056`): `self.host.memory_total // 1024`; host value from libvirt/xc.physinfo (or `2**64 - 1` in offline mode), arbitrary-precision Python int, safe.
  - `_default_no_cpus` (`app.py:1059-1060`): direct integer return from `self.host.no_cpus`.
  - `Qubes.get_label` (`app.py:1781-1782`): `int(label)` wrapped in `with suppress(KeyError, ValueError):`, catching both non-integer strings and Python 3.11+ `int()` digit-limit `ValueError`.
  - Global int properties (`app.py:1274-1306`): `default_qrexec_timeout`, `default_shutdown_timeout`, and `stats_interval` use `type=int` without a positive-value setter (`default_allowed_reboots` at `app.py:1290-1298` uses `setter_allowed_reboots`, enforcing `>= -1`). Setting `stats_interval <= 0` causes tight `asyncio.sleep(interval)` looping in `qubes/api/admin.py:2691-2696`, but `admin.property.Set` is global-rwx (denied to untrusted qubes by default).
- C-extension boundaries (`lxml.etree` at `app.py:1448,1509-1528,1558,1714` and `fcntl.lockf` at `app.py:1651`):
  - `lxml.etree.parse(fh)` (`app.py:1448`) reads only dom0's `0660 root:qubes` `qubes.xml`.
  - `lxml.etree` text/attribute serialization inside `Qubes.__xml__` / `Qubes.save` rejects XML-1.0-illegal control characters (`\x0b`, `\x0c`) with `ValueError` (see LEAD `Q44-G-0090-03`).

## b. Shared memory & double-fetch
- No Xen grant rings, vchan shared memory, X11 SHM, QubesDB, or XenStore reads occur directly in `app.py:890-1784`.
- Filesystem/lock TOCTOU checks in `qubes.xml` locking:
  - `Qubes._acquire_lock` (`app.py:1616-1654`): checks `os.fstat(fd) != os.stat(self._store)` (`app.py:1639`) and `os.path.getmtime(self._store) != self.__load_timestamp` (`app.py:1644`) *before* `break` and *before* `fcntl.lockf(fd, fcntl.LOCK_EX)` (`app.py:1651`). If another dom0 process replaces `qubes.xml` while waiting on `lockf`, the lock is taken on an unlinked inode.
  - `Qubes.save` (`app.py:1551-1572`): creates a new temp file via `qubes.utils.replace_file(..., close_on_success=False)`, renames it over `self._store`, closes the locked `self.__locked_fh`, and assigns `self.__locked_fh = fh_new` without calling `fcntl.lockf(fh_new.fileno(), fcntl.LOCK_EX)` on the new descriptor (contradicting the comment at `app.py:1568-1569`).
  - Both are dom0-local concurrency bugs (only `root`/group `qubes` in dom0 can access `/var/lib/qubes/qubes.xml`; `qubesd` is the single daemon). Not cross-boundary security defects.

## c. Path, filename & filesystem safety
- `validate_kernel` (`app.py:988-1012`) & `Qubes.default_kernel` (`app.py:1209-1213`):
  - **LEAD `Q44-G-0090-02`**: `os.path.join(qubes.config.qubes_base_dir, qubes.config.system_path["qubes_kernels_base_dir"], kernel)` does not reject absolute paths (`/`), path separators, or `..`/`.` traversal components. `Qubes.default_kernel` omits `setter=_setter_kernel`, and `_setter_kernel` (`qubes/vm/qubesvm.py:69-81`) only rejects `"/"` (allowing `"."` and `".."`). Distinct error messages (`"not installed"` vs `"missing 'vmlinuz' file"`) expose a root-privileged dom0 path-existence oracle to any caller permitted `admin.property.Set+default_kernel`, and any dom0 directory containing `vmlinuz` is accepted and propagated into `Storage.kernels_dir`, `QubesVM.kernel_path`, `QubesVM.initramfs_path`, `LinuxModules.path`, and `_default_kernelopts()` (`default-kernelopts-{pci,nopci}.txt`).
- `Qubes.__init__` (`app.py:1371-1380`): `self._store` comes from caller `store` argument or dom0 `QUBES_XML_PATH` env var; Jinja2 loader reads `/etc/qubes/templates` and `/usr/share/qubes/templates`. Dom0-only.
- `Qubes.save` (`app.py:1551-1563`): uses `qubes.utils.replace_file` (`qubes/utils.py:225-253`), which creates a `0600` temp file in the destination directory, applies `os.fchown(..., -1, qubes_gid)` while still `0600`, then `os.fchmod(..., 0o660)`, `os.fsync`, and atomic `os.rename` + dir `fsync`. No temp-file or permission race.
- `Qubes.load_initial_values` (`app.py:1682-1689`): `os.makedirs(config["dir_path"], exist_ok=True)` uses hardcoded `qubes.config.defaults["pool_configs"]` during `qubes-create`. Dom0-only.
- `Qubes.create_empty_store` (`app.py:1697`): checks `os.path.exists(self.store)` before creating store during `qubes-create`. Dom0-only.

## d. Protocol framing & escaping
- `Qubes.__init__` (`app.py:1387-1395`): configures `jinja2.Environment(..., undefined=jinja2.StrictUndefined, autoescape=True)`. `autoescape=True` unconditionally escapes XML metacharacters (`&`, `<`, `>`, `"`, `'`), mitigating QSB-066 XML injection in libvirt templates.
- `Qubes.__xml__` (`app.py:1508-1528`) & `Qubes.xml_labels` (`app.py:1708-1717`): construct XML via `lxml.etree.Element` (no manual string formatting, so no XML markup injection).
- `Qubes.save` (`app.py:1533-1574`): **LEAD `Q44-G-0090-03`** — `property.sanitize` (`qubes/__init__.py:409`) permits `string.printable`, which includes XML-1.0-illegal `\x0b` (VT) and `\x0c` (FF). Properties such as `kernelopts` (`qubesvm.py:84-98`) and `bootmode` (`qubesvm.py:816-822`) accept these characters via `admin.vm.property.Set` (allowed to `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` under default `85-admin-backup-restore.policy`). Once mutated in memory before `self.app.save()`, `lxml.etree` inside `Qubes.__xml__()` raises `ValueError: All strings must be XML compatible`, breaking every subsequent `Qubes.save()` globally and breaking `qubesd`'s `SIGTERM`/`SIGINT` `sighandler` (`qubes/tools/qubesd.py:26`).
- `Qubes.load` (`app.py:1448`): `lxml.etree.parse(fh)` uses default parser (`resolve_entities=True`), but input is strictly dom0 `0660 root:qubes` `qubes.xml` written exclusively by `Qubes.save()`.

## e. Command & option injection (Shell/C/Python)
- No `subprocess`, `os.system`, `popen`, `eval`, `exec`, or shell invocations appear in `app.py:890-1784`.
- Environment variables read: `DEFAULT_LVM_POOL` (`app.py:926`) and `QUBES_XML_PATH` (`app.py:1374`) — both are dom0 `qubesd` process environment variables, unreachable from untrusted qubes.
- `Qubes.get_vm_class` (`app.py:1719-1737`): resolves class names strictly via `qubes.utils.get_entry_point_one(qubes.vm.VM_ENTRY_POINT, clsname)` against dom0-installed setuptools entry points; Admin API `admin.vm.Create.{endpoint}` (`qubes/api/admin.py:1564-1570`) binds endpoints exclusively from installed `qubes.vm` entry points.

## f. Policy, authorization & state machine
- `VMCollection.get_new_unused_dispid` (`app.py:891-912`): **LEAD `Q44-G-0090-01`** — reachable from any default AppVM (`@anyvm @dispvm allow` in `90-default.policy`) without rate limit or per-VM quota; shares a single 9,999-entry global dispid space and 7-day `_recent_dispids` blacklist across the entire host (including dom0, management dispvms, and all other qubes).
- `_setter_default_netvm` (`app.py:967-985`): skips loop check when `not app.events_enabled` (during `Qubes.load`); at runtime checks all domains with default `netvm` against `value == vm` or `value in app.domains.get_vms_connected_to(vm)`. Only reachable via `admin.property.Set+default_netvm` (global-rwx, denied by default).
- `get_qube_prop_deps` (`app.py:1015-1051`): properly checks both `Qubes` global properties and non-default per-VM `VMProperty` references (including R4.4 `active_template`, `appvm.py:124-130`); skips only preloaded disposables' `template`/`default_dispvm`/`management_dispvm` references to their own disposable template.
- `Qubes._migrate_global_properties` (`app.py:1406-1427`): runs after stage 2 (where `template_for_dispvms` is loaded at default `load_stage=2`, `dvmtemplate.py:37`) and before stages 3/4, safely clearing invalid `default_dispvm`/`management_dispvm` entries.
- `Qubes.default_guivm` / `default_audiovm` (`app.py:1159-1174`): setting a dotted VM name as `default_guivm`/`default_audiovm` is a known open review point already documented in `ADV:11-LOW` (requires `admin.property.Set`, global-rwx, denied by default).
- `Qubes.add_new_vm` (`app.py:1740-1763`): synchronously allocates `qid` and calls `self.domains.add(...)` without `await` (no asyncio race in `qubesd`); enforces default template/dispvm presence and relies on `cls(...)` (`TemplateVM` / `template_for_dispvms=True`) and `domains.add` duplicate checks.
- `Qubes.get_label` (`app.py:1765-1784`): resolves only existing `qubes.Label` entries in `self.labels`.

## g. Network & firewall
- No nftables/iptables/conntrack/routing rules in `app.py:890-1784`.
- Network topology check in `_setter_default_netvm` (`app.py:967-985`) verified clean for cycle prevention (`value == vm` and `value in get_vms_connected_to(vm)` across all domains with default `netvm`); `on_property_pre_set_default_netvm` (`app.py:2018-2034`) also fires `property-pre-set:netvm` on affected domains.

## h. Error paths & resource exhaustion
- `VMCollection.get_new_unused_dispid` (`app.py:891-912`): **LEAD `Q44-G-0090-01`** — `max_dispid=10000`, 100 random trials, 7-day `_no_dispid_reuse_period`, no deterministic scan and no LRU eviction of `_recent_dispids`; failed `DispVM.start()` (e.g., `QubesMemoryError`) still calls `_delete_domain()` -> `VMCollection.__delitem__` (`app.py:846-847`), blacklisting the unused dispid for 7 days. Exhausting ~9,600-9,999 IDs triggers persistent system-wide `LookupError` DoS for up to 7 days even after the attacker qube is stopped/removed.
- `Qubes.save` (`app.py:1533-1574`): **LEAD `Q44-G-0090-03`** — if `self.__xml__()` raises `ValueError` (due to `\x0b`/`\x0c` in a VM text property), `replace_file` cleans up the temp file, but the poisoned in-memory property persists, `self.__locked_fh` is not released when `lock=False`, all future `Qubes.save()` calls across all qubes fail, and `qubesd`'s `SIGTERM`/`SIGINT` `sighandler` (`qubes/tools/qubesd.py:26`) fails before `loop.stop()`.
- `Qubes.load` (`app.py:1439-1506`): lacks `try...finally` around `_release_lock()` if `lxml.etree.parse` or stage loading fails with `lock=False` (dom0 startup error path only).
- `Qubes.stats_interval` (`app.py:1300-1306`): lacks positive-int check (`<= 0` causes tight loop in `admin.vm.Stats`, requires global-rwx `admin.property.Set`).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (advisories, docs, work):
  - **QSB-038** (qube names / qrexec policy): not in this chunk (`validate_name` is in `qubes/vm/__init__.py`).
  - **QSB-047** (DispVM networking): not in this chunk.
  - **QSB-066** (libvirt XML injection): mitigated in `Qubes.__init__` (`app.py:1394`, `autoescape=True`).
  - **ADV:11-LOW-dom0-qubesd-startup-and-save-failures**: covers `property.sanitize` (`qubes/__init__.py:409`) accepting `\x0b`/`\x0c` and breaking `qubesd` saves, plus dotted `default_guivm`/`default_audiovm`. Neither fix is applied in `r44` or `r43`. LEAD `Q44-G-0090-03` explicitly flags this overlap while documenting the unnoted default-policy `@tag:backup-restore-mgmt -> dom0` reachability (`85-admin-backup-restore.policy`) and `qubesd` `SIGTERM` `sighandler` failure (`qubesd.py:26`).
  - **ADV:78-LOW** (stale firewall rules in net qube), **ADV:89-LOW** (limited GUI domain info leak), **QubesOS/qubes-core-admin#1026** (paranoid restore reading default templates), **EXP-U51** (`sys-gui` `admin-global-rwx` permissions): verified distinct from LEAD `Q44-G-0090-01` and LEAD `Q44-G-0090-02`.
  - **LEAD `Q44-G-0090-01`** (`get_new_unused_dispid` / `_recent_dispids` 7-day DoS): **0 prior hits** in `history.tsv` and `ref/tracker/` — new.
  - **LEAD `Q44-G-0090-02`** (`validate_kernel` / `Qubes.default_kernel` path traversal & dom0 file-existence oracle): **0 prior hits** in `history.tsv` and `ref/tracker/` — new.
