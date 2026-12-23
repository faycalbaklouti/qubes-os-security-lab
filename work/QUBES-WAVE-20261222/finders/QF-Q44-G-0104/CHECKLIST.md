# Bug-Class Audit Checklist: Q44-G-0104

Target chunk: `qubes-core-admin/qubes/api/admin.py:893-1786` (`r44`, class `G`, 894 lines, 34 functions).

## a. C memory & integer safety

- **Scope checked**: Pure Python module (`admin.py:893-1786`); no C code or `ctypes` calls appear in this range (`CDLL(LIBQUBES_PURE)` is imported at `admin.py:34,62` and used only at `admin.py:2753`, outside this chunk).
- **Integer parsing & bounds checked**:
  - `pool_set_revisions_to_keep` (`admin.py:1101-1105`): uses `AbstractQubesAPI.validate_number(..., allow_negative=True)` (`qubes/api/__init__.py:345-369`), enforcing ASCII digits, <=19 digits, no leading zeros, and `newvalue >= -1`. Setting `> 1` on `FilePool` raises `NotImplementedError` (`qubes/storage/file.py:162-165`), which is unhandled by `QubesDaemonProtocol.respond` (aborts single RPC connection; dom0-only by default).
  - `label_create` (`admin.py:1211-1213`): `new_index = max(qubes.config.max_default_label, *self.app.labels.keys()) + 1` safely allocates monotonically above built-in labels (Python arbitrary-precision int).
  - `QubesDaemonProtocol` framing (`qubes/api/__init__.py:424-431`): inbound request buffer capped at `buffer_size = 65536` bytes.
- **Finding**: No C memory or integer safety vulnerabilities in this chunk.

## b. Shared memory & double-fetch / TOCTOU

- **Scope checked**: All `await` suspension points and `untrusted_qdb` reads triggered by functions in `admin.py:893-1786`:
  - `pool_add` (`admin.py:1021,1054` -> `qubes/app.py:1795-1804`): `if name in self.pools:` runs before `await pool.setup()`, so two concurrent `admin.pool.Add` calls with the same `name` could race `pool.setup()` and overwrite `self.pools[name]`. Non-default (`admin-global-rwx` is empty / dom0-only).
  - `_vm_create` (`admin.py:1704,1730-1739`): no `await` between name-collision check (`1704`), `add_new_vm` (`1730`), and `vm.tags.add("created-by-" + str(self.src))` (`1732`), so domain registration and creator tagging are atomic across tasks in single-threaded asyncio. Between `1732` and `await vm.create_on_disk(...)` (`1736`), the newly added VM is visible in `self.app.domains` while disk volumes are still being created; on exception `1738` removes it.
  - `create_disposable` (`admin.py:1780-1783`): `await DispVM.from_appvm(appvm)` runs before adding `created-by-<src>` and `disp-created-by-<src>`, and `self.app.save()` is not called afterwards (persisted only if `use_preload`/`gen_disposable` saved earlier or a later `start()` saves). Non-default (`admin-global-rwx` is empty / dom0-only).
  - `events` (`admin.py:1365-1393`): dynamically attaches/detaches `vm_handler` via `domain-add`/`domain-delete` handlers while awaiting cancellation; cleanup executes on `CancelledError`.
- **Finding**: No cross-boundary shared-memory/TOCTOU security defect under defaults.

## c. Path, filename & filesystem safety

- **Scope checked**:
  - `pool_add` (`admin.py:1012-1017`): `pool_name` charset is `a-zA-Z0-9-_.`, which omits a non-empty check (`""`, `"."`, and `".."` pass `all(...)`); `pool_config` values such as `dir_path` pass straight to `FilePool.setup()` / `ReflinkPool.setup()` (`os.makedirs`). Denied by default (`admin-global-rwx` empty).
  - `label_get`, `label_index`, `label_create`, `label_remove` (`admin.py:1149-1244`): `qubes.utils.validate_label_name` (`qubes/utils.py:556-568`) forbids empty names, all-digit creation names, and slashes (`/`), restricting to `[a-zA-Z0-9-_.]`; icon names are prefixed (`appvm-<name>`, `dispvm-<name>`).
  - `_vm_create` (`admin.py:1639-1645`): VM names validated via `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-80`: max 31 chars, cannot start with `[0-9_.-]`, alphanumeric + `-_.`); volume pool keys strictly allow-listed to `["root", "private", "volatile", "kernel"]` (`admin.py:1669-1673`).
  - `vm_feature_remove` / `vm_feature_set` (`admin.py:1526,1544`): `_validate_feature_name` (`admin.py:103-112`) restricts names to `[a-zA-Z0-9_.+-]+` (no `/`); downstream extensions validate `service.*` (`qubes/ext/services.py:120-140`), `vm-config.*` (`qubes/ext/vm_config.py:52-68`), and `custom-persist.*` (`qubes/ext/custom_persist.py:44-88`).
- **Finding**: No default-reachable path traversal in this chunk; `pool_add` empty/dot `pool_name` and arbitrary `dir_path` are non-default (dom0-only).

## d. Protocol framing & escaping

- **Scope checked**:
  - `events` (`admin.py:1349-1393`) -> `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-86`) -> `QubesDaemonProtocol.send_event` (`qubes/api/__init__.py:563-577`):
    - **LEAD Q44-G-0104-02**: `vm_handler` does not suppress the internal `features-request` event, forwarding the entire `untrusted_features` dict from `qubes.FeaturesRequest` (`qubes/api/misc.py:77-79`). A single `untrusted_features` kwarg exceeding 64 KiB overflows `asyncio.StreamReader.readuntil(b"\0")` in `qubesadmin.events.EventsDispatcher._listen_for_events`, killing dom0 `qvm-start-daemon` and `qui-*` widgets with `LimitOverrunError`.
    - **LEAD Q44-G-0104-01**: `send_event` calls `str(v)` on every event kwarg inside `fire_event` with no exception isolation. On `device-added:block`, `str(BlockDevice)` evaluates `BlockDevice.device_id` (`qubes/ext/block.py:271-287`), which recurses without cycle detection on guest-controlled `/qubes-block-devices/<dev>/parent` QubesDB entries, raising `RecursionError` inside dom0 `qubesd`.
  - `pool_info` (`admin.py:944-950`), `pool_usage` (`admin.py:967-974`), `pool_listdrivers` (`admin.py:905-910`), `label_list` (`admin.py:1147`), `vm_feature_list` (`admin.py:1405`): newline-delimited responses; `pool_add` splits payload with `splitlines()` and `vm_feature_set` enforces `[\x20-\x7E]*` (no CR/LF/NUL).
  - `templates/libvirt/xen.xml` feature rendering: Jinja2 environment sets `autoescape=True` (`qubes/app.py:1394`), preventing raw XML tag/attribute breakout from `vm_feature_set` values (QSB-066 mitigation intact).
- **Finding**: Two high-confidence leads on `QubesAdminAPI.events` (`Q44-G-0104-01` and `Q44-G-0104-02`).

## e. Command & option injection (Shell/C/Python)

- **Scope checked**:
  - No direct `subprocess`, `os.system`, `eval`, or `exec` calls exist inside `admin.py:893-1786`.
  - Indirect command/option sinks reachable from chunk methods:
    - `vm_feature_set` (`admin.py:1534-1561`) -> `qemu-extra-args` (`templates/libvirt/xen.xml:189-217` -> `qubes-vmm-xen-stubdom-linux/rootfs/init:21-192`): printable ASCII feature value is interpolated into `<emulator cmdline="..."/>` and parsed by stubdom `rootfs/init` (`-qubes-audio:`, `-qubes-net:`, `$dm_args` passed to `qemu`). Included in **LEAD Q44-G-0104-04**.
    - `vm_feature_set` (`admin.py:1534-1561`) -> `input-dom0-proxy` (`qubes/ext/gui.py:231-234`): truthy value causes dom0 to execute `/usr/bin/qubes-input-trigger --all --dom0` on domain start. Included in **LEAD Q44-G-0104-04**.
    - `pool_add` (`admin.py:976-1056`) -> `ZFSPool.__init_container` (`qubes/storage/zfs.py:615-653`): passes `self.container` to `zfs list`/`zfs set`/`zfs create` without `--` option terminator. Non-default (`admin.pool.Add` is denied by default to non-dom0 qubes).
    - `vm_shutdown` (`admin.py:1276-1283`): splits `self.arg` on `+` and allow-lists every token to `("force", "wait")`.
- **Finding**: Indirect feature-driven option/exec triggers via `vm_feature_set` in paranoid backup restore (`LEAD Q44-G-0104-04`); ZFS missing `--` in `pool_add` is non-default.

## f. Policy, authorization & state machine

- **Scope checked**:
  - **LEAD Q44-G-0104-03**: `_get_template_feature_options` (`admin.py:1425-1433`), called by `vm_feature_checkwithtemplate` (`admin.py:1435-1456`) and `vm_feature_checkwithtpladminvm` (`admin.py:1494-1515`), splits `self.arg` on `+` and checks `if untrusted_options == "deferred": active = False`, silently ignoring any other trailing `+option` (leaving `active = True`) and allowing empty feature names (`+` or `+deferred`). Under any policy with a per-feature `deny` rule before a wildcard `* allow`, calling `+<feature>+<arbitrary>` bypasses the deny rule and reads the active feature.
  - **LEAD Q44-G-0104-04**: `vm_feature_set` (`admin.py:1534-1561`) is granted with wildcard `*` in default `qubes-rpc-policy/85-admin-backup-restore.policy:18` from `@tag:backup-restore-mgmt` to `@tag:backup-restore-in-progress`. `AdminExtension.on_feature_set_or_remove` (`qubes/ext/admin.py:29-34,81-92`) blocks only 4 features (`deferred-netvm-original`, `preload-dispvm`, `preload-dispvm-completed`, `preload-dispvm-in-progress`), leaving `preload-dispvm-max`, `tag-created-vm-with`, `set-created-guivm`, `qemu-extra-args`, `input-dom0-proxy`, and `internal` unrestricted.
  - `_vm_create` (`admin.py:1647-1652,1695-1699,1707,1718-1722`): in `r44`, catching `QubesLabelNotFoundError` sets `invalid_label = True` without populating `kwargs["label"]`, so line `1696` (`self.enforce(required_key in kwargs)`) raises `ProtocolError("Creation requested without key: label")` *before* `fire_event_for_permission` (`1707`), making lines `1718-1722` unreachable for a single `label=` option and leaking label existence before custom `admin-permission` hooks. No default extension hooks `admin-permission:admin.vm.Create.*`, so non-security functional bug under defaults.
  - `pool_volume_list` (`admin.py:1074-1088`): calls `fire_event_for_filter(pool.volumes.keys())`, but `AdminExtension` registers no `admin-permission:admin.pool.volume.List` handler, exposing all VM volume names to an opt-in limited GuiVM with `admin-global-permissions: ro` (already tracked in Advisory 89 as opt-in `bug:low`; denied by default).
  - `vm_start`, `vm_shutdown`, `vm_pause`, `vm_unpause`, `vm_suspend`, `vm_resume`, `vm_kill` (`admin.py:1246-1347`): all use `dest_adminvm=None`, and `AdminVM` (`qubes/vm/adminvm.py:262-318`) unconditionally refuses all lifecycle operations on dom0; all are denied by default (`admin-local-rwx` empty).
  - `vm_create` / `vm_create_in_pool` / `_vm_create` (`admin.py:1563-1742`): `AppVM.template` enforces `vmclass=TemplateVM` (`qubes/vm/appvm.py:119`); `DispVM.template` enforces `template_for_dispvms=True` (`qubes/vm/dispvm.py:86-94`); `pool:kernel=<pool>` replaces the guest modules disk pool only (`vm.kernel_path` still loads dom0 kernels from `/var/lib/qubes/vm-kernels/`).
  - `create_disposable` (`admin.py:1744-1786`): `DispVM.can_gen_disposable` enforces `template_for_dispvms=True`; denied by default (`admin-global-rwx` empty).
- **Finding**: Two leads (`Q44-G-0104-03`, `Q44-G-0104-04`) plus non-default/functional defects noted above.

## g. Network & firewall

- **Scope checked**: No nftables, iptables, routing, DNS, or proxy rules are implemented in `admin.py:893-1786`.
- **Indirect network feature surface**: `vm_feature_set` (`admin.py:1534-1561`) allows `@tag:backup-restore-mgmt` to set `net.fake-ip`, `net.fake-gateway`, `net.fake-netmask`, `whonix-gw`, `whonix-ws` without format validation (previously assessed in Advisory 02 as affecting only the restored qube's own network settings).
- **Finding**: No new cross-boundary firewall/network leak in this chunk.

## h. Error paths & resource exhaustion

- **Scope checked**:
  - `events` (`admin.py:1349-1393`):
    - Unfiltered `features-request` > 64 KiB causes persistent DoS of dom0 `qvm-start-daemon` and `qui-*` widgets (**LEAD Q44-G-0104-02**).
    - Uncaught `RecursionError` from `BlockDevice.device_id` during `send_event` aborts `fire_event("device-added:block")` and prevents `ext.devices_cache[vm.name]` from updating (**LEAD Q44-G-0104-01**).
  - `vm_feature_set` (`admin.py:1534-1561`): toggling `preload-dispvm-max` on a restored `template_for_dispvms=True` AppVM triggers repeated concurrent `DispVM.from_appvm(..., preload=True)` volume creation + failed-start cleanup storms in dom0 during restore (**LEAD Q44-G-0104-04**).
  - `_vm_create` (`admin.py:1632`): payload lacking `=` (e.g., `b""` allowed by `wants_payload=None`) raises uncaught `ValueError` (aborts only the single RPC connection). Also `vm.tags.add("created-by-" + str(self.src))` (`admin.py:1732`) sits outside the `try/except: del self.app.domains[vm]` cleanup block (`1734-1739`), so an exception in a `domain-tag-add` handler leaves a half-created VM registered without disk volumes.
  - `create_disposable` (`admin.py:1775-1779`): if `self.arg == "preload"`, `self.dest.name == "dom0"`, and `self.src.default_dispvm is None`, `await appvm.fire_event_async(...)` raises uncaught `AttributeError` (dom0-only / global-write callers only).
- **Finding**: Persistent dom0 DoS paths captured in `Q44-G-0104-01`, `Q44-G-0104-02`, and `Q44-G-0104-04`; remaining error-path issues are single-connection or non-default robustness bugs.

## i. Historical QSB & duplicate check

- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`**:
  - **QSB-038** (VM name validation): `decode_vm` (`qubes/api/__init__.py:153`) and `_vm_create` (`admin.py:1640`) both enforce `qubes.vm.validate_name`; intact.
  - **QSB-066** (XML injection via features in libvirt XML): `qubes/app.py:1394` enforces `autoescape=True`; intact.
  - **Advisory 33 (`qubes-video-companion` `WebcamDevice` self-parent `RecursionError`)**: sibling defect in `qubes-core-admin` (`BlockDevice.device_id` triggered automatically via `QubesAdminAPI.events` -> `send_event`) was **never reported** and remains vulnerable in both `r44` and `r43` (**LEAD Q44-G-0104-01**, NEW).
  - **`QubesOS/qubes-core-admin#1022`**: open PR fixing `features-request` forwarding in `QubesMgmtEventsDispatcher.vm_handler`; still unpatched in both `r44` and `r43` (**LEAD Q44-G-0104-02**, already reported).
  - **`QubesOS/qubes-issues#11374` / `QubesOS/qubes-core-admin#1017`**: open issue/PR fixing unknown `+option` handling in `_get_template_feature_options`; still unpatched in `r44` (not present in `r43`) (**LEAD Q44-G-0104-03**, already reported).
  - **Advisory 02 / `WORKAROUNDS.md:553-575` / `#11317` / `#1010` (closed) / `#11358` / `#1032` (open, tags only)**: `admin.vm.feature.Set` remains completely unrestricted for `@tag:backup-restore-mgmt` in `r44` and `r43` with no upstream `qubes-core-admin` PR; `qemu-extra-args` and `input-dom0-proxy` are absent from `history.tsv` and `WORKAROUNDS.md` (**LEAD Q44-G-0104-04**, partially reported / unpatched with new feature sinks).
  - **Advisory 89**: `admin.pool.volume.List` missing filter for opt-in read-only GuiVM (already documented as opt-in `bug:low`).
