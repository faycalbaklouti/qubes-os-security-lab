# Bug-Class Audit Checklist — Chunk Q43-D-0037

Target: `qubes-core-admin/qubes/__init__.py:1-873` (`tree=r43`, `class=R43D`, 37 functions, 873 lines).

## a. C memory & integer safety
- **Checked:** Full module (`qubes/__init__.py:1-873`). Pure Python; no C code, `ctypes`, `struct`, `memoryview`, or raw buffer arithmetic.
- **Integer conversions inspected:**
  - `Label.fromxml` (`qubes/__init__.py:82`): `int(xml.get("id").split("-", 1)[1])` operates only on dom0-owned `qubes.xml` (`qubes/app.py:1119`).
  - `property.sanitize` (`qubes/__init__.py:424-435`): `self.type(untrusted_newvalue)` parses `int` properties (`memory`, `maxmem`, `vcpus`, `qrexec_timeout`, `shutdown_timeout`, `stubdom_mem`, `backup_timestamp`). Python's default `int_max_str_digits` (4300) raises `ValueError` on >4300 digits, caught and converted to `QubesValueError`. Values up to 4300 digits are accepted by `int()` and `_setter_positive_int` (no upper bound), which saves cleanly in `qubes.xml` (`str(val)` <= 4300 digits) and does not break `_default_maxmem` (`qubes/vm/qubesvm.py:290` clamps via `min(..., memory_total / 1024 / 2)`); only rendering `vm.memory * 1024` in Jinja when starting that specific VM would raise `ValueError` (single-VM failure, not cross-VM or `qubesd` DoS).
- **Result:** Clean for memory safety; no integer vulnerability in this chunk.

## b. Shared memory & double-fetch
- **Checked:** Full module (`qubes/__init__.py:1-873`) and Admin API entry path (`qubes/api/__init__.py:271-418`, `qubes/api/admin.py:309-319`).
- **Details:** `qubesd` runs single-threaded asyncio Python in dom0 without shared memory or xen grant rings in this module. `property.sanitize` (`qubes/__init__.py:409-443`) decodes and returns an immutable Python `str`/`int`/`bool` before `fire_event_for_permission` and `setattr` (`qubes/api/admin.py:314-318`), preventing TOCTOU double-fetch of the incoming payload.
- **Result:** Clean.

## c. Path, filename & filesystem safety
- **Checked:** `Label.icon_path` (`qubes/__init__.py:112-122`), `Label.icon_path_dispvm` (`qubes/__init__.py:124-136`), and all `os`/`os.path` calls in the chunk.
- **Details:** `Label.icon_path` and `Label.icon_path_dispvm` join `qubes.config.system_path["qubes_icon_dir"]` with `"appvm-" + self.name + ".png"` / `"dispvm-" + self.name + ".png"`. Both properties are deprecated since Qubes 2.0, have zero callers in `r43`, and were removed in `r44`. Even if invoked externally, `admin.label.Create` (`qubes/api/admin.py:906-940`) is denied by default (`admin-global-rwx` is empty) and restricts label names to `ascii_letters + digits + "-_."` (no `/`), while the `"appvm-"`/`"dispvm-"` prefix prevents `..` traversal. No other filesystem operations exist in `qubes/__init__.py`.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:** `Label.__xml__` (`qubes/__init__.py:89-94`), `Label.fromxml` (`qubes/__init__.py:75-87`), `property.sanitize` (`qubes/__init__.py:409-443`), `property.bool` (`qubes/__init__.py:483-502`), `PropertyHolder.load_properties` (`qubes/__init__.py:737-757`), `PropertyHolder.xml_properties` (`qubes/__init__.py:759-790`), plus callers in `qubes/api/admin.py`, `qubes/api/__init__.py:442-455`, and `qubes/app.py:1028-1036`.
- **Findings:**
  - **LEAD `Q43-D-0037-01` (`qubes/__init__.py:438-443`, `property.sanitize`):** For `str` and untyped properties, `property.sanitize` allows `string.printable`, which includes XML-1.0-illegal control characters `\x0b` (VT) and `\x0c` (FF). Under default `/etc/qubes/policy.d/85-admin-backup-restore.policy:17`, an untrusted paranoid backup restore DispVM (`@tag:backup-restore-mgmt`) can call `admin.vm.property.Set` on newly created `@tag:backup-restore-in-progress` qubes with `bootmode`, `appvm_default_bootmode`, or `kernelopts` set to `\x0b`/`\x0c`. `property.sanitize` accepts the value, `property.__set__` mutates `qubesd` in-memory state, and `PropertyHolder.xml_properties` (`qubes/__init__.py:786`) raises `lxml.etree` `ValueError` during `Qubes.save()`, persistently breaking all subsequent `qubesd` saves.
  - **Other checks clean / non-security:**
    - NUL (`\x00`) is excluded from `string.printable`, preventing framing injection into `QubesDaemonProtocol.send_event` (`qubes/api/__init__.py:451`).
    - XML injection is prevented by structured `lxml.etree.Element` construction in `Label.__xml__:90` and `PropertyHolder.xml_properties:782-787`, and by Jinja2 `autoescape=True` in `qubes/app.py:1036`.
    - `\t`, `\n`, `\r` are valid XML 1.0 characters and `\n` is escaped in `admin.py:_property_get_all:244`.
    - Minor dom0/non-default reliability quirks noted (not cross-boundary security defects under defaults): `admin.label.Create` does not reject empty `self.arg=""` (which saves `<label/>` and reloads `xml.text=None`, triggering `TypeError` in `Label.__init__:68` on restart; `admin.label.Create` is denied by default via empty `admin-global-rwx`); `PropertyHolder.load_properties:750` evaluates `node.get("ref") or node.text` to `None` on empty `<property/>`, which `type=str` coerces to `"None"` if no setter intercepts it (`bootmode`, `appvm_default_bootmode`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Full module (`qubes/__init__.py:1-873`) and downstream property hooks (`qubes/vm/qubesvm.py:1257-1340`).
- **Details:** `qubes/__init__.py` executes no shell commands, subprocesses, `eval`/`exec`, or environment lookups. Downstream `on_property_pre_set_autostart` (`qubes/vm/qubesvm.py:1281`) interpolates only `self.name`, which is validated by `validate_name` (`qubes/vm/__init__.py:44-95`, `^[a-zA-Z][a-zA-Z0-9_.-]*$`, no leading `-`).
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:** `property.__set__` (`qubes/__init__.py:259-310`), `property.__delete__` (`qubes/__init__.py:312-369`), `property._enforce_write_once` (`qubes/__init__.py:401-407`), `property.forbidden` (`qubes/__init__.py:464-481`), `stateless_property` (`qubes/__init__.py:505-516`), `PropertyHolder.__init__` (`qubes/__init__.py:603-628`), `property_dict` (`qubes/__init__.py:631-660`), `property_list` (`qubes/__init__.py:662-678`), `property_get_def` (`qubes/__init__.py:716-735`), `clone_properties` (`qubes/__init__.py:793-818`).
- **Details:**
  - `write_once=True` (`uuid`, `name`, `qid`, `dispid`) is enforced at entry to both `__set__` (`:260`) and `__delete__` (`:313`) via `property_is_default(self)`.
  - `property_dict` / `property_list` / `property_get_def` strictly allowlist registered `qubes.property` descriptors on `cls.__mro__`, preventing arbitrary attribute read/write (e.g., `__class__`, `__dict__`, `events_enabled`) through `admin.vm.property.*` or `Rule.from_api_rule`.
  - `property.forbidden` unconditionally blocks writes to read-only and `@stateless_property` descriptors. Minor quirk: `property.__delete__` does not block `self._setter is property.forbidden`, allowing `admin.vm.property.Reset` to emit no-op `property-reset`/`property-del` events without mutating any stored attribute; `admin.vm.property.Reset` is denied by default (not in `85-admin-backup-restore.policy`).
  - `PropertyHolder.clone_properties` copies `_attr_name` via `_property_init` (bypassing setters/events) only from trusted dom0 sources (`DispVM.__init__` filtering `prop.clone` and non-default props from the disposable template; `Firewall.clone` copying validated `Rule` instances).
- **Result:** Clean (no authorization/state-machine bypass found in this chunk).

## g. Network & firewall
- **Checked:** Interaction with `qubes/firewall.py` (`Rule(qubes.PropertyHolder)` at `qubes/firewall.py:270-480`).
- **Details:** No network/firewall rules live in `qubes/__init__.py`. `Rule.from_api_rule` validates every option key against `Rule.property_list()`, parses values with typed option classes (`Action`, `Proto`, `DstHost`, `DstPorts`, `IcmpType`, `SpecialTarget`, `Expire`, `Comment`), delegates to `PropertyHolder.__init__`, and enforces `property_require("action", False, True)` (`qubes/__init__.py:820-847`).
- **Result:** Clean.

## h. Error paths & resource exhaustion
- **Checked:** `property.__set__` (`qubes/__init__.py:259-310`), `property.sanitize` (`qubes/__init__.py:409-443`), `PropertyHolder.xml_properties` (`qubes/__init__.py:759-790`), `PropertyHolder.close` (`qubes/__init__.py:849-860`), plus `qubes/api/admin.py:309-319`, `qubes/api/__init__.py:272,395-408`, and `qubes/app.py:1213-1240`.
- **Findings:**
  - **LEAD `Q43-D-0037-01` (persistent DoS / unrolled-back partial state & leaked lock):** Because `property.sanitize:438` admits `\x0b`/`\x0c`, `admin.py:_property_set:318` mutates `dest` in `qubesd` memory before `self.app.save()` fails with `lxml` `ValueError` at `xml_properties:786`. The mutated property is not rolled back, and `Qubes.save()` (`qubes/app.py:1213-1239`) lacks a `try/finally` around `self._release_lock()`, leaving `qubesd` holding the `qubes.xml` lock and failing every subsequent `save()` system-wide until `qubesd` restarts or the poisoned property/qube is cleared.
  - Payload sizes are capped at 64 KiB by `QubesDaemonProtocol.buffer_size = 65536` (`qubes/api/__init__.py:272`), bounding `property.sanitize` CPU/memory work to O(n) over <=64 KiB.
  - `PropertyHolder.close:849-860` breaks reference cycles cleanly on teardown.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/`.
- **Relevant historical items:**
  - `QSB-013` (2015, Python API inconsistency) and `QSB-066` (2021, XML injection through libvirt domain configuration): verified `qubes/__init__.py` uses `lxml.etree.Element` (`:90`, `:782`) and `qubes/app.py:1036` enables Jinja2 `autoescape=True`.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md:116`): already identified the `string.printable` (`\x0b`/`\x0c`) bug at `qubes/__init__.py:438-439` and wrote a local tracker patch, **but never submitted it upstream** because it misclassified the bug as requiring dom0 or manually delegated admin rights, overlooking the default cross-boundary path via `85-admin-backup-restore.policy:17` (`@tag:backup-restore-mgmt` paranoid backup restore DispVM) and the leaked `qubes.xml` lock in `Qubes.save()`.
  - `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`: documented paranoid backup restore tag persistence (`backup-restore-mgmt`) and `net.fake-ip` via `admin.vm.tag.Set`/`feature.Set`, not `property.sanitize` `\x0b`/`\x0c` save-DoS.
