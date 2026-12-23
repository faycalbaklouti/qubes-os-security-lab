# Bug-Class Sweep Checklist: Q43-D-0039

Chunk: `Q43-D-0039` (`qubes-core-admin/qubes/app.py:736-1602`, tree `r43`, 25 functions + class `Qubes` property descriptors).

## a. C memory & integer safety
- **Scope**: Pure Python module; no C buffers, pointer arithmetic, `ctypes`, or native memory writes in `qubes/app.py:736-1602`.
- **Integer handling checked**:
  - `Qubes.get_label` (`qubes/app.py:1456`): converts `str` to `int(label)` inside `with suppress(KeyError, ValueError):`. In Python 3.11+, >4300-digit strings raise `ValueError` which is caught cleanly and mapped to `QubesLabelNotFoundError` (`app.py:1460`), avoiding unhandled exceptions.
  - `Qubes.default_qrexec_timeout` (`app.py:944-951`), `default_shutdown_timeout` (`app.py:953-960`), `stats_interval` (`app.py:962-968`): `type=int` global properties (`admin.property.Set`, `scope="global", write=True`), dom0/global-admin only (no lower-bound check on negative values, dom0-only).
  - `Qubes.add_new_vm` (`app.py:1419-1420`): delegates QID allocation to `self.domains.get_new_unused_qid()` bounded by `qubes.config.max_qid` (10000).
- **Result**: Clean.

## b. Shared memory & double-fetch
- **Scope**: No vchan/Xen grant rings or X11 SHM handling in `qubes/app.py:736-1602`.
- **File lock TOCTOU / double-fetch checked**:
  - `Qubes._acquire_lock` (`qubes/app.py:1281-1330`): checks `os.fstat(fd) != os.stat(self._store)` (`app.py:1303`) and mtime (`app.py:1308`) *before* calling `fcntl.lockf(fd, fcntl.LOCK_EX)` (`app.py:1317`), rather than acquiring the lock first and re-verifying the linked inode afterward.
  - `Qubes.save` (`qubes/app.py:1232-1236`): replaces `self._store` via `replace_file(..., close_on_success=False)`, closes `self.__locked_fh`, and sets `self.__locked_fh = fh_new` without ever locking `fh_new` with `fcntl.lockf`, leaving `qubes.xml` unlocked after the first save.
  - **Threat-model assessment**: Dom0-only concurrency/reliability defect. `/var/lib/qubes/qubes.xml` is `0660 root:qubes` in dom0 and normal dom0 CLI clients talk to `qubesd` over Unix sockets rather than opening `qubes.xml` directly; untrusted qubes cannot open or race on `qubes.xml`. Noted as a dom0-only reliability bug, not a cross-boundary security lead.
- **Async TOCTOU checked**:
  - `Qubes.add_pool` (`app.py:1471-1479`): `if name in self.pools:` precedes `await coro_maybe(pool.setup())`, so concurrent `admin.pool.Add` calls with the same name could race; global-admin-only (`scope="global", write=True`).
  - `Qubes.remove_pool` (`app.py:1487-1507`): checks in-use volumes before `await self.fire_event_async("pool-pre-delete", ...)`; global-admin-only.
- **Result**: Clean for cross-boundary security; two dom0-only locking bugs noted above.

## c. Path, filename & filesystem safety
- **Store path & file replacement checked**:
  - `Qubes.__init__` (`app.py:1012-1020`): `self._store` comes from explicit `store` arg (`qubes/tools/__init__.py:425` or `qubes/backup.py:852` copying dom0's own `self.app.store` into `tempfile.mkdtemp()`), `QUBES_XML_PATH` dom0 env var, or `qubes.config.qubes_base_dir` + `"qubes.xml"`. No untrusted guest controls `self._store`.
  - `Qubes.save` (`app.py:1216-1228`): uses `qubes.utils.replace_file(self._store, permissions=0o660, close_on_success=False)` (`qubes/utils.py:247-275`), which creates `NamedTemporaryFile` (`0600`) in the same directory (`/var/lib/qubes`), writes XML, `os.fchown(..., -1, qubes_gid)` (`app.py:1227`), `os.fchmod(..., 0o660)`, `os.fsync`, and atomic `os.rename` + dir `fsync`. No world-readable permission window, no predictable temp filename, and cleans up temp file on exception.
  - `Qubes.load_initial_values` (`app.py:1357-1362`): `os.makedirs(config["dir_path"], exist_ok=True)` uses static `qubes.config.defaults["pool_configs"]` during `qubes-create` only.
  - `Qubes.__init__` (`app.py:1027-1037`): Jinja2 `FileSystemLoader` restricted to root-owned `/etc/qubes/templates` and `/usr/share/qubes/templates`.
- **Result**: Clean.

## d. Protocol framing & escaping
- **XML parsing & serialization checked**:
  - `Qubes.__init__` (`app.py:1027-1037`): sets `autoescape=True` and `undefined=jinja2.StrictUndefined` on the libvirt XML Jinja2 environment (QSB-066 mitigation intact).
  - `Qubes.load` (`app.py:1113`): parses dom0-owned `qubes.xml` with `lxml.etree.parse(fh)`. Never invoked on untrusted backup-restore XML (verified across all repos in `r43`; `backup.py:852` only loads a copy of dom0's own `self.app.store`).
  - `Qubes.__xml__` (`app.py:1173-1193`) and `Qubes.xml_labels` (`app.py:1384-1393`): construct XML exclusively via `lxml.etree.Element` API, preventing XML markup injection and rejecting NUL / XML-invalid control bytes. Guest-controlled feature strings reaching `vm.__xml__()` via `qubes.FeaturesRequest` / `qubes.NotifyTools` are pre-filtered by QubesDB `verify_path` (`[a-zA-Z0-9_/.:@-]`) and `QubesMiscAPI` `safe_set` (printable ASCII subset, no control chars). (Pre-existing `ADV:11` covers `\x0b`/`\x0c` in dom0/admin-set text properties via `qubes/__init__.py:438-439`.)
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Scope**: No `subprocess`, `os.system`, `popen`, `eval`, `exec`, or dynamic imports from untrusted strings in `qubes/app.py:736-1602`.
- **Dynamic class loading checked**:
  - `Qubes.get_vm_class` (`app.py:1395-1413`) and `Qubes._get_pool` (`app.py:1521-1545`) resolve classes strictly through `qubes.utils.get_entry_point_one` (`importlib.metadata.entry_points` for `qubes.vm` and `qubes.storage`), so only dom0-installed package entry points can be loaded.
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Global properties (`app.py:837-978`)**:
  - All `Qubes` properties are modified only via `admin.property.Set` / `admin.property.Reset` (`scope="global", write=True`), denied to `@anyvm` and `@tag:backup-restore-mgmt` under default policies.
  - Note: in `r43`, `Qubes.default_dispvm` (`app.py:889-895`) and `Qubes.management_dispvm` (`app.py:897-903`) lack `setter=qubes.vm.setter_disposable_template` (added in `r44`); however, `DispVM.can_gen_disposable` (`dispvm.py:800-804`) and `DispVM._setter_template` (`dispvm.py:64-72`) still enforce `template_for_dispvms=True` when instantiating a `DispVM`, and setting global properties requires global admin rights.
- **VM creation (`Qubes.add_new_vm`, `app.py:1416-1439`)**:
  - Checked all callers: `QubesAdminAPI._vm_create` (`admin.py:1310`, reachable by `@tag:backup-restore-mgmt` for `AppVM`/`StandaloneVM`/`TemplateVM` under `85-admin-backup-restore.policy`) and `DispVM.gen_disposable` (`dispvm.py:831`, reachable by `@anyvm` via `@dispvm` services).
  - `_vm_create` whitelists `kwargs` to `name`, `label`, and `template`; `validate_name`, `AppVM.template` (`vmclass=TemplateVM`), `DispVM._setter_template`, and `VMCollection.add` enforce class, template, and uniqueness invariants synchronously (no `await` between `get_new_unused_qid` and `domains.add`).
- **Storage pool management (`add_pool`, `remove_pool`, `get_pool`, `_get_pool`, `app.py:1468-1545`)**:
  - Reachable only via `admin.pool.Add`, `admin.pool.Remove`, and `admin.vm.CreateInPool.*` (`scope="global", write=True`), none of which are granted to untrusted qubes or `@tag:backup-restore-mgmt` under default policies.
- **Load stage ordering (`Qubes.load`, `app.py:1104-1171`)**:
  - Verified all `load_stage` values across `qubes/`; `template_for_dispvms` and `provides_network` use default `load_stage=2` (loaded before stage 4 `DispVM.template` and `netvm` setters), `vm.events_enabled` remains `False` until stage 5 (`app.py:1163`), and `QubesVM.on_domain_init_loaded` handles child-before-template storage init cleanly.
- **Libvirt reconnect reconciliation (`Qubes.register_event_handlers`, `app.py:1574-1602`)**:
  - Deregisters old callback, registers `VIR_DOMAIN_EVENT_ID_LIFECYCLE`, and reconciles stopped domains (`RemoteVM.is_running()` returns `True`, so `RemoteVM` is skipped). Minor dom0-only edge case: if reconnect occurred before `_domain_event_callback_id` was initialized, `domainEventDeregisterAny(None)` would raise `TypeError`.
- **Result**: Clean for cross-boundary security.

## g. Network & firewall
- **Scope**: `qubes/app.py:736-1602` defines `default_netvm` (`app.py:853-860`, setter `_setter_default_netvm` in earlier chunk) and migrates legacy `default_fw_netvm` (`app.py:1048-1092`). No netfilter/nftables rules, conntrack logic, or per-interface packet filtering live in this chunk.
- **Result**: Clean (no firewall/netvm security defects in chunk).

## h. Error paths & resource exhaustion
- **LEAD Q43-D-0039-01 (`Qubes.save`, `qubes/app.py:1198-1239`)**:
  - `Qubes.save()` runs synchronously inside `qubesd`'s single-threaded `asyncio` event loop, serializing the full `qubes.xml` DOM (`self.__xml__()`) and calling `qubes.utils.replace_file()` which performs two synchronous `fsync()` calls (`os.fsync(tmp.fileno())` and `fsync_path(dst_dir)`) on every invocation with no dirty check, write coalescing, or per-caller rate limit.
  - Under Qubes OS 4.3.2 defaults (`90-default.policy`), any unprivileged qube (`@anyvm`) is allowed to call `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates` targeting `dom0`. Both `QubesMiscAPI.qubes_features_request` (`qubes/api/misc.py:69`) and `QubesMiscAPI.qubes_notify_tools` (`qubes/api/misc.py:103`) call `self.app.save()` unconditionally even on 0-key no-op calls from template-based AppVMs/DispVMs, and `qubes_notify_updates` (`qubes/api/misc.py:131,144`) stamps `last-updates-check` and calls `self.app.save()`.
  - Flooding these default-allowed RPCs causes repeated synchronous full-store rewrites and double-`fsync()` stalls on `qubesd`'s single event loop, starving `qubesd` for all other qubes and causing sustained dom0 disk write amplification.
- **Other error paths checked (non-security / dom0-only)**:
  - `Qubes.load` (`app.py:1112-1171`) and `Qubes.save(lock=False)` (`app.py:1214-1239`): do not release `self.__locked_fh` in a `finally:` block on exception (`qubesd` keeps `lock=True` on save and exits on load failure).
  - `Qubes.remove_pool` (`app.py:1485-1510`): `except KeyError: pass` wraps the whole method including `pool-pre-delete` / `pool-delete` event handlers (global-admin-only).
  - `Qubes._get_pool` (`app.py:1535-1545`): `except KeyError:` wraps `klass(**kwargs)`, masking internal `KeyError`s from pool constructors as `"No driver ..."` (global-admin-only), and `assert name` raises `AssertionError` if `admin.pool.Add` receives `name=""` (global-admin-only).
  - `Qubes.stop_storage` (`app.py:1547-1572`): properly isolates per-VM exceptions and extends systemd timeout every 30s; runs before API servers open.
- **Result**: 1 lead (`Q43-D-0039-01` in `Qubes.save`).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-066** (XML injection in libvirt domain XML): `Qubes.__init__` (`app.py:1027-1037`) retains `autoescape=True` and `StrictUndefined`. Clean.
  - **ADV:04 / QubesOS/qubes-issues#11318** (named disposable loses firewall on `qubesd` restart) and **ADV:05 / #11319** (expiring firewall rule survives restart): defects live in `qubes/vm/dispvm.py` and `qubes/firewall.py`, not `Qubes.load()`.
  - **ADV:11** (`11-LOW-dom0-qubesd-startup-and-save-failures.md`): covers dotted `guivm`/`audiovm` tag crash (`qubes/ext/audio.py`, `qubes/ext/gui.py`), `\x0b`/`\x0c` property sanitization (`qubes/__init__.py:438-439`), and >4300-digit ints (`qubes/api/misc.py:117`). None is in `qubes/app.py:736-1602`.
  - **QubesOS/qubes-core-admin#1022** (`features-request` event stream `LimitOverrunError`): lives in `qubes/api/admin.py` / `qubes/api/__init__.py`.
  - **QubesOS/qubes-core-admin#1023** (`Limit the number of features in qubes.FeaturesRequest`): caps `len(keys) > 1024` in `qubes/api/misc.py:qubes_features_request` to prevent single-call `qubes.xml` bloat, but does **not** address repeated unconditional synchronous `Qubes.save()` + double-`fsync()` storms via 0-key `qubes.FeaturesRequest`, `qubes.NotifyTools`, or `qubes.NotifyUpdates` (Lead `Q43-D-0039-01` is distinct / unmitigated by `#1023`).
