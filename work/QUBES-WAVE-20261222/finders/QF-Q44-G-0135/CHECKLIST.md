# Bug-Class Audit Checklist: Q44-G-0135

- **Chunk:** `Q44-G-0135` (`r44`, class `G`, 822 lines, 10 functions)
- **File & range:** `qubes-core-admin/qubes/vm/qubesvm.py:403-1224`
  - Lines 403-802: `QubesVM` class declaration and event docstrings.
  - Lines 803-1082: Per-class attributes (`libvirt_event_dict`, `dir_path_prefix`) and 25 `qubes.property` / `qubes.VMProperty` declarations (`bootmode`, `guivm`, `audiovm`, `virt_mode`, `installed_by_rpm`, `memory`, `maxmem`, `stubdom_mem`, `vcpus`, `kernel`, `kernelopts`, `debug`, `default_user`, `qrexec_timeout`, `shutdown_timeout`, `autostart`, `allowed_reboots`, `allowed_reboots_counter`, `include_in_backups`, `backup_timestamp`, `default_dispvm`, `management_dispvm`, `updateable`, `devices_denied`, `keyboard_layout`).
  - Lines 1083-1224: 10 methods/properties (`__str__`, `xid`, `stubdom_uuid`, `stubdom_xid`, `bootmode_kernelopts`, `libvirt_domain`, `block_devices`, `untrusted_qdb`, `dir_path`, `conf_file`).

---

## (a) C Memory & Integer Safety
- **Checked:** Python module; checked native C/C-extension boundary calls made from the chunk:
  - `qubesdb.QubesDB(self.name)` (`qubesvm.py:1209`) -> `qubes-core-qubesdb/python/qubesdb.c:494-546` (`qdbhandle_init` parses `|s`, calls `qdb_open(vmname)`, sets `qdb_error` on failure; `qdbhandle_dealloc` closes `self->qdb` on GC).
  - `self.libvirt_domain.ID()` (`qubesvm.py:1099`) and `self.app.vmm.libvirt_conn.lookupByUUID(self.uuid.bytes)` (`qubesvm.py:1186`) -> dom0 libvirt bindings receiving dom0-generated 16-byte `uuid.UUID.bytes`.
  - `self.app.vmm.xs.read(...)` (`qubesvm.py:1120-1121`, `:1144-1146`) -> dom0 XenStore bindings returning `bytes | None`; integer conversion `int(stubdom_xid_str)` (`:1150`) is guarded by `stubdom_xid_str is None or not stubdom_xid_str.isdigit()` (`:1147`), and the node is dom0-owned `(n0, r<xid>)`.
  - Positive/non-negative/reboot integer properties in lines 859-1025 (`memory`, `maxmem`, `stubdom_mem`, `vcpus`, `qrexec_timeout`, `shutdown_timeout`, `allowed_reboots`, `allowed_reboots_counter`, `backup_timestamp`): setters checked in `qubesvm.py:101-130` and `qubes/ext/admin.py:37-40`.
- **Result:** Clean. No memory corruption, buffer overflow, signedness bug, or attacker-controlled integer overflow in this chunk.

## (b) Shared Memory & Double-Fetch / TOCTOU
- **Checked:**
  - `QubesVM.stubdom_xid` (`qubesvm.py:1128-1152`) reads XenStore `/local/domain/{self.xid}/image/device-model-domid`. Live Qubes 4.3.2 XenStore permission dumps (`ref/tracker/work/EXP-U29/raw-u29/xs-dump-2.txt:1013,1431` and `ref/tracker/work/XL-054/LAB.md:25,189`) confirm permissions `(n0, r<xid>)`: dom0-owned, read-only to the HVM guest, unwritable by guest or stubdom.
  - `QubesVM.stubdom_uuid` (`qubesvm.py:1111-1126`) reads XenStore `/local/domain/{stubdom_xid}/vm`. Live dumps (`xs-dump-2.txt:864,1042,1309,1468`) confirm permissions `(n0, r<stubdom_xid>)`: dom0-owned, read-only to the stubdom, inaccessible to the HVM guest.
  - **TOCTOU / teardown race (non-security reliability bug):** `QubesVM.stubdom_uuid` (`qubesvm.py:1117-1124`) calls `self.stubdom_xid` (which returns cached `self._stubdom_xid` without checking `is_running()`) and then reads `/local/domain/{stubdom_xid}/vm` without checking `if stubdom_uuid_bytes is None:`. Because `libxl__domain_destroy()` destroys the stubdom before the HVM domain (removing `/local/domain/<stubdom_xid>/vm` first) and `self._stubdom_xid` is only cleared asynchronously in `_domain_stopped_coro` (`qubesvm.py:1965`, outside this chunk), `xs.read` can return `None`, causing `_vm_uuid_re.match(None)` at line 1123 to raise unhandled `TypeError`. In `qubesd`, `QubesDaemonProtocol.respond()` (`qubes/api/__init__.py:514-525`) catches `Exception` and aborts only that single client RPC connection (`admin.vm.property.Get +stubdom_uuid` / `GetAll`), leaving `qubesd` and all other qubes unaffected. Not a cross-boundary security vulnerability.
  - `QubesVM.xid` (`qubesvm.py:1088-1109`) checks `self.is_running()` then calls `self.libvirt_domain.ID()`; if the domain stops in between, libvirt returns `-1` (so `self._id` remains `-1`) or raises `VIR_ERR_NO_DOMAIN` (caught at line 1104, returning `-1`).
- **Result:** Clean for security; non-security teardown `TypeError` in `stubdom_uuid` noted above.

## (c) Path, Filename & Filesystem Safety
- **Checked:**
  - `QubesVM.dir_path` (`qubesvm.py:1215-1220`): `os.path.join(qubes.config.qubes_base_dir, self.dir_path_prefix, self.name)`.
    - `qubes_base_dir` is fixed to `"/var/lib/qubes"` (`qubes/config.py:52`).
    - `dir_path_prefix` is fixed to relative `"appvms"` (`qubesvm.py:811`, `qubes/config.py:60`) or `"vm-templates"` (`qubes/vm/templatevm.py:41`, `qubes/config.py:61`).
    - `self.name` is `write_once=True` (`qubes/vm/__init__.py:260-266`) and validated by `validate_name()` (`qubes/vm/__init__.py:44-93`, called at `qubes/api/admin.py:1641` and `qubes/api/__init__.py:153`) to `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, length <= 31, prohibiting `/`, leading `.`, `..` traversal, NUL, and `-dm` suffix.
  - `QubesVM.conf_file` (`qubesvm.py:1222-1224`): `os.path.join(self.dir_path, "libvirt.xml")` (also no in-tree callers in `r44`).
  - `QubesVM.untrusted_qdb` (`qubesvm.py:1209`): passes validated `self.name` to `qubesdb.QubesDB(self.name)` to open `/var/run/qubes/qubesdb.<name>.sock`; no path traversal possible.
  - `kernel` property (`qubesvm.py:907-916`): uses `_setter_kernel` (`qubesvm.py:69-81`, forbidding `/`) plus `on_property_pre_set_kernel` (`qubesvm.py:1400-1403`, `validate_kernel`).
- **Result:** Clean.

## (d) Protocol Framing & Escaping
- **Checked:**
  - `QubesVM.bootmode_kernelopts` (`qubesvm.py:1154-1170`) flows into `templates/libvirt/xen.xml:65,67,69,71` (`<cmdline>...{{ vm.bootmode_kernelopts }}</cmdline>`).
    - `qubes/app.py:1386-1394` renders `xen.xml` with `jinja2.Environment(..., autoescape=True)`, escaping XML metacharacters (`<`, `>`, `&`, `"`, `'`).
    - Untrusted `qubes.FeaturesRequest` (`qubes/api/misc.py:54-79`) restricts values to `string.ascii_letters + string.digits + "-.,_= "` (no XML chars, no `\n`/`\r`/`\0`), and `qubes-core-qubesdb/daemon/db-cmds.c:36-71` restricts QubesDB key paths to `[a-zA-Z0-9_/.:@-]`.
    - `admin.vm.feature.Set` (`qubes/api/admin.py:1552`) restricts feature values to `\A[\x20-\x7E]*\Z` (forbidding newlines that could otherwise split `IFS=$'\n'` `dm_args` in `qubes-vmm-xen-stubdom-linux/rootfs/init:21,186-191`).
  - `QubesVM.bootmode` (`qubesvm.py:816-822`) and `QubesVM.kernelopts` (`qubesvm.py:920-928`) via `admin.vm.property.Set`:
    - `qubes.property.sanitize()` (`qubes/__init__.py:438-442`, outside this chunk) still uses `string.printable`, which permits `\x0b`/`\x0c` (causing `lxml` serialization failure on `app.save()`). This is a known, already-reported issue (`history.tsv`: `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`; `ref/tracker/audit/phase1/core-admin.md:M3`) and requires `admin.vm.property.Set` permission (denied to unprivileged qubes by default).
  - `QubesVM.stubdom_uuid` (`qubesvm.py:1123-1124`): regex `_vm_uuid_re` (`qubesvm.py:67`: `rb"\A/vm/[0-9a-f]{8}(?:-[0-9a-f]{4}){4}[0-9a-f]{8}\Z"`) matches exact 36-char lowercase hex UUIDs (`8-4-4-4-12` since 3×`-4` + `-4` + `8` = `-4-4-4-12`) with strict ASCII decoding; prevents argument injection into `qrexec-daemon -u <uuid>` (`qubesvm.py:2597`).
  - `QubesVM.devices_denied` (`qubesvm.py:1058-1064`) and `QubesVM.keyboard_layout` (`qubesvm.py:1067-1073`): strictly regex-validated in `_setter_denied_list` (`qubesvm.py:148-174`) and `_setter_kbd_layout` (`qubesvm.py:196-228`).
- **Result:** Clean (known `string.printable` issue in `qubes/__init__.py` is outside this chunk and already in `history.tsv`).

## (e) Command & Option Injection (Shell / C / Python)
- **Checked:**
  - No `subprocess`, `os.system`, `eval`, or `exec` calls exist inside lines 403-1224.
  - Checked downstream command sinks consuming outputs of chunk methods:
    - `QubesVM.stubdom_uuid` and `QubesVM.stubdom_xid` -> `start_qrexec_daemon(stubdom=True)` (`qubesvm.py:2595-2603`): passed via `asyncio.create_subprocess_exec` (`start_daemon`), with `--` before positional args, UUID regex-checked, xid `int`-checked.
    - `QubesVM.xid` -> `start_qrexec_daemon` (`:2608`), `start_qubesdb` (`:2658`), `qubes/ext/pci.py:503` (`xl pci-list str(vm.xid)`): `int`-typed, no shell.
    - `QubesVM.bootmode_kernelopts` -> `<cmdline>` in `xen.xml`: no `\n` allowed via `FeaturesRequest` or `admin.vm.feature.Set`, so cannot split `dm_args` in `stubdom-linux/rootfs/init`.
- **Result:** Clean.

## (f) Policy, Authorization & State Machine
- **Checked:**
  - Read-only enforcement: `xid`, `stubdom_uuid`, `stubdom_xid` use `@qubes.stateless_property` (`qubes/__init__.py:474-485`), which sets `setter=property.forbidden` and `saver=property.dontsave`. `updateable` (`qubesvm.py:1050-1056`) uses `setter=qubes.property.forbidden`.
  - `allowed_reboots_counter` (`qubesvm.py:1004-1010`): blocked from Admin API modification by `PROHIBITED_PROPERTIES` in `qubes/ext/admin.py:37-40,67-79`.
  - Default qrexec policy (`qubes-rpc-policy/91-admin-default-deny.policy:8-12`): denies `admin.vm.property.GetAll` and `admin.property.GetAll` to `@anyvm`; `90-default.policy:25` allows `qubes.FeaturesRequest` to `dom0`, where `CoreFeatures.qubes_features_request` (`qubes/ext/core_features.py:34`) ignores template-based VMs (`AppVM`, `DispVM`), restricting `boot-mode.*` advertisement to `TemplateVM` and `StandaloneVM`.
  - Paranoid backup restore policy (`qubes-rpc-policy/85-admin-backup-restore.policy:20`): grants `@tag:backup-restore-mgmt` `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`; checked all 25 properties in lines 816-1073 (`guivm` loop checks in `qubes/ext/gui.py:47-105`, `default_dispvm`/`management_dispvm` checked by `setter_disposable_template`, `devices_denied` and `keyboard_layout` strictly regex-checked; dotted-name `guivm`/`audiovm` and `\x0b`/`\x0c` `save()` issues already reported in `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`; `default_dispvm` in restore closed as intended in `#11414`).
  - Cached state lifecycle (`_id`, `_stubdom_xid`, `_stubdom_uuid`, `_libvirt_domain`, `_qdb_connection`): `r44` added caching to `xid`, `stubdom_xid`, and `stubdom_uuid`. `_domain_stopped_coro` (`qubesvm.py:1964-1966`) clears them, while `_ensure_shutdown_handled` (`qubesvm.py:1479-1511`) and `on_domain_stopped` (`qubesvm.py:2009-2019`) do not (both outside this chunk and already noted in `ref/tracker/docs/audits/upstream-delta-2026-12-14.md`). Stale cached IDs only affect that own qube's restart/queries and do not cross a trust boundary.
- **Result:** Clean for this chunk.

## (g) Network & Firewall
- **Checked:** No firewall rules, nftables/iptables generation, routing, VIF handling, or DNS/proxy configuration exist in `qubesvm.py:403-1224` (`QubesVM` inherits `NetVMMixin`, whose methods live in `qubes/vm/mix/net.py`).
- **Result:** Clean (not applicable to this chunk).

## (h) Error Paths & Resource Exhaustion
- **Checked:**
  - `QubesVM.untrusted_qdb` (`qubesvm.py:1202-1213`): caches a single `qubesdb.QubesDB` connection per VM; catches `qubesdb.Error` and returns `None`; `qubesdb.c:538` (`qdbhandle_dealloc`) closes the socket FD when `self._qdb_connection` is cleared (`on_domain_stopped`, `start_qubesdb`, `close`), preventing FD leaks across VM restarts.
  - `QubesVM.libvirt_domain` (`qubesvm.py:1172-1193`): caches one libvirt domain handle per VM, returns `None` in offline mode or on `VIR_ERR_NO_DOMAIN`, and is cleared on `close()` and `libvirt_undefine()`.
  - `QubesVM.bootmode_kernelopts` (`qubesvm.py:1154-1170`): `boot-mode.kernelopts.<mode>` from `qubes.FeaturesRequest` lacks `_setter_kernelopts`'s 512-char length cap (`qubesvm.py:91-98`) and can be up to QubesDB's `QDB_MAX_DATA` (~3072 bytes), capped to 64 boot-mode features per VM (`core_features.py:168`). Only a `TemplateVM` or `StandaloneVM` can set it, and it affects only VMs already trusting that template/standalone rootfs; Xen PV safely truncates/NUL-terminates `cmd_line[MAX_GUEST_CMDLINE]` and PVH allocates dynamically. No dom0 crash or cross-qube DoS.
  - `QubesVM.stubdom_uuid` (`qubesvm.py:1120-1123`): unhandled `TypeError` when `xs.read` returns `None` is caught per-RPC in `qubes/api/__init__.py:514` and does not wedge `qubesd` or affect other qubes (non-security reliability bug).
- **Result:** Clean for security.

## (i) Historical QSB, Tracker & `r43` Delta Check
- **Checked `history.tsv` and `ref/tracker/`:**
  - **QSB-066 (`qsb-066-2021.txt`) — XML injection through libvirt domain configuration:** Verified that although `qubes.FeaturesRequest` now allows `TemplateVM`/`StandaloneVM` to set free-text `boot-mode.kernelopts.<mode>` values that reach `<cmdline>` in `xen.xml` via `QubesVM.bootmode_kernelopts`, the fix (`autoescape=True` in `qubes/app.py:1394`) plus strict allow-list filtering (`qubes/api/misc.py:68-75`, `qubes/api/admin.py:1552`) remains complete with no XML injection regression.
  - **QSB-038 (`qsb-038-2018.txt`) — Qube name / qrexec handling:** Verified `validate_name()` (`qubes/vm/__init__.py:44-93`) strictly constrains `self.name` used by `__str__`, `dir_path`, `conf_file`, and `untrusted_qdb`.
  - **`ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`audit/phase1/core-admin.md:M2,M3`):** Already tracks `string.printable` allowing `\x0b`/`\x0c` in `bootmode`/`kernelopts` (root cause in `qubes/__init__.py:438`) and dotted names in `guivm`/`audiovm` (root cause in `qubes/ext/{gui,audio}.py` + `Tags`).
  - **`AUDIT:upstream-delta-2026-12-14`:** Already tracks `#810` (`allowed_reboots`, `allowed_reboots_counter`, and `_domain_stopped_coro` xid reset ordering in lines 1941-1981).
  - **`AUDIT:upstream-delta-2026-12-22`:** Tracks `get_vm_stats()` regressions (`qubes/app.py`, `qubesvm.py:3131-3157`), outside this chunk.
  - **`QubesOS/qubes-core-admin#1018`:** Docstring-only PR outside this chunk.
- **Checked `r43` vs `r44` delta (`qubes-core-admin/qubes/vm/qubesvm.py`):**
  - Material additions in `r44` within lines 403-1224:
    1. `libvirt_event_dict = _get_libvirt_event_dict()` (line 808).
    2. `default_with_template(..., active=True/False)` updates on `memory`, `vcpus`, `kernel`, `default_user`, `qrexec_timeout`, `shutdown_timeout`, `management_dispvm` (deferred template support).
    3. `allowed_reboots` (991-1002) and `allowed_reboots_counter` (1004-1010), protected by `PROHIBITED_PROPERTIES` in `qubes/ext/admin.py:38`.
    4. `setter=qubes.vm.setter_disposable_template` added to `default_dispvm` and `management_dispvm`.
    5. Caching added to `xid` (`self._id`), `stubdom_uuid` (`self._stubdom_uuid`), and `stubdom_xid` (`self._stubdom_xid` + `self.virt_mode != "hvm"` guard); `attached_volumes` property removed.
    6. `untrusted_qdb` (1202-1213) wrapped `qubesdb.QubesDB(self.name)` in `try/except qubesdb.Error: return None`.
  - Notably, the non-security `stubdom_uuid` missing-`None` check (`assert _vm_uuid_re.match(stubdom_uuid_bytes)`) exists in **both** `r43` and `r44`, and `r44`'s `self._stubdom_xid` caching widens the window in which `stubdom_xid` can return a stale domid while `/local/domain/<stubdom_xid>/vm` is already absent.
- **Cross-repo variant checks (`qubesidx.py similar` / `query`):**
  - Checked top matches for `stubdom_uuid`, `stubdom_xid`, `bootmode_kernelopts`, `untrusted_qdb`, and `dir_path`, including `QubesHost.get_vm_stats.query_stubdom_xid` (`qubes/app.py:555-562`, checks `is not None and isdigit()`), `Qubes.get_name_from_domid` (`qubes/app.py:2156-2175`, checks `if name is None: return None`), `AdminVM.xid`/`libvirt_domain`/`untrusted_qdb` (`qubes/vm/adminvm.py`), and `CoreFeatures.qubes_features_request` (`qubes/ext/core_features.py`). No cross-boundary security variants found.
