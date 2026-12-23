# Bug-Class Sweep Checklist — Chunk Q44-S-0018 (`qubes-core-admin/qubes/__init__.py:1-844`)

## a. C memory & integer safety
- **Checked**: `qubes-core-admin/qubes/__init__.py:1-844` is pure Python 3 with no C extensions, `ctypes`, FFI bindings, buffer arithmetic, or attacker-controlled format strings. All `.format()` calls (`qubes/__init__.py:88,97,224,344,347,375,402,449,470,595,706,798,805`) use constant template strings.
- **Integer parsing**:
  - `Label.fromxml` (`qubes/__init__.py:80`): `int(xml.get("id").split("-", 1)[1])` parses only dom0's trusted `/var/lib/qubes/qubes.xml`.
  - `property.sanitize` (`qubes/__init__.py:398-405`): `self.type(untrusted_newvalue)` for `type=int` converts `ValueError` (including non-digits and Python's 4300-digit `int_max_str_digits` limit) into `qubes.exc.QubesValueError`. RPC payloads are capped at 65,536 bytes (`qubes/api/__init__.py:383`).
- **Result**: Clean.

## b. Shared memory & double-fetch
- **Checked**: No vchan, Xen grant tables, X11 shared memory, XenStore, or QubesDB reads occur in `qubes/__init__.py:1-844`.
- **Concurrency/TOCTOU**: `property.__get__` (`204-219`), `property.__set__` (`230-281`), `property.__delete__` (`283-340`), and all `PropertyHolder` methods (`574-831`) are synchronous methods executing on `qubesd`'s single-threaded `asyncio` loop without `await` yield points between `_enforce_write_once`, pre-events, and `_property_init`/`delattr`.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- **Checked**: Compared `r44` against `r43`: deprecated `Label.icon_path` and `Label.icon_path_dispvm` (`r43` `qubes/__init__.py:112-136`) were removed in `r44`.
- `Label.__init__` (`qubes/__init__.py:65,69`) builds `"appvm-" + name` and `"dispvm-" + name`. Callers via `admin.label.Create` (`qubes/api/admin.py:1192`) enforce `qubes.utils.validate_label_name` (`[A-Za-z0-9-_.]+`, `qubes/utils.py:556-569`), disallowing `/` and NUL. No file I/O, symlink handling, or temp-file operations occur in this file.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**:
  - XML construction in `Label.__xml__` (`qubes/__init__.py:86-91`) and `PropertyHolder.xml_properties` (`qubes/__init__.py:730-761`) uses `lxml.etree.Element` attribute and `.text` assignment rather than string interpolation, preventing XML tag/attribute injection.
  - **Finding (`LEAD Q44-S-0018-01`)**: `property.sanitize` (`qubes/__init__.py:409-414`) checks `str` and untyped property inputs against `string.printable`, which includes `0x0b` (`\v`) and `0x0c` (`\f`). Both control characters are illegal in XML 1.0, so `PropertyHolder.xml_properties` (`qubes/__init__.py:755,758`) raises `ValueError` in `lxml.etree` during `app.save()`.
  - Also checked empty-string XML round-trip in `PropertyHolder.load_properties` (`qubes/__init__.py:722-728`): `<property name="bootmode"></property>` parses with `node.text is None`, causing `type=str` properties without an explicit empty-value guard in a setter (`bootmode`, `appvm_default_bootmode`) to reload as `'None'` (functional quirk only; `_setter_kernel`, `_setter_kernelopts`, and `_setter_denied_list` guard `if not value: return ""`).
- **Result**: 1 lead (`LEAD Q44-S-0018-01` at `qubes/__init__.py:409`).

## e. Command & option injection (Shell/C/Python)
- **Checked**: Zero `subprocess`, `os.system`, `popen`, `eval`, `exec`, or shell invocations in `qubes/__init__.py:1-844`.
- Checked all dynamic `getattr`/`setattr`/`delattr` calls (`qubes/__init__.py:216,239,287,307,588,659,676,728,743,785,797,829`). Internal storage attributes are prefixed with `"_qubesprop_" + name` (`qubes/__init__.py:202`), and `QubesAdminAPI` (`qubes/api/admin.py:220,318,371,407,444`) verifies `self.arg in dest.property_list()` via exact string equality (`property.__eq__` at `qubes/__init__.py:367-370`), preventing arbitrary attribute access or dunder pollution.
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - Audited default qrexec Admin API policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `91-admin-default-deny.policy`, `generate-admin-policy`) and `qubes/ext/admin.py` (`PROHIBITED_PROPERTIES`).
  - Under Qubes OS defaults, `85-admin-backup-restore.policy:20` grants `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0` to the untrusted disposable running `qvm-backup-restore --paranoid-mode`, making `property.sanitize` (`qubes/__init__.py:380-414`) and `property.__set__` (`230-281`) reachable across a cross-qube trust boundary (`@tag:backup-restore-mgmt -> dom0`).
  - `property._enforce_write_once` (`qubes/__init__.py:372-378`) blocks overwriting or resetting `write_once=True` properties (`name`, `qid`, `uuid`, `dispid`), all of which are populated during `add_new_vm` before `admin.vm.Create.*` returns.
  - `property.forbidden` (`qubes/__init__.py:435-452`) and `stateless_property` (`qubes/__init__.py:476-487`) block mutation of all computed/read-only properties; verified all `@stateless_property` return annotations across `qubes-core-admin` are in `{None, str, int, bool}` so `property.sanitize` never instantiates a `typing` generic.
  - `PropertyHolder.clone_properties` (`qubes/__init__.py:764-789`) skips `clone=False` descriptors (`dispid`), copies only immutable property objects, and fires `clone-properties`.
- **Result**: Clean aside from `LEAD Q44-S-0018-01` reachability via `85-admin-backup-restore.policy:20`.

## g. Network & firewall
- **Checked**: No firewall/nftables/routing rules are emitted in `qubes/__init__.py:1-844`.
- Checked `qubes.firewall.Rule(PropertyHolder)` (`qubes/firewall.py:270-445`): `Rule` uses `PropertyHolder.__init__`, `load_properties`, `xml_properties`, `clone_properties`, and `property_require("action", False, True)` (`qubes/__init__.py:791-818`). Every `Rule` property uses a dedicated `RuleOption` type (`Action`, `Proto`, `DstHost`, `DstPorts`, `IcmpType`, `SpecialTarget`, `Expire`, `Comment`), where `Comment` (`qubes/firewall.py:251`) restricts characters to `[A-Za-z0-9:;,./-_[\] ]` (excluding `0x0b`/`0x0c`), and `property_require` raises `ValueError` if `action` is missing before `dest.firewall.rules` is modified (`qubes/api/admin.py:2365-2375`).
- **Result**: Clean.

## h. Error paths & resource exhaustion
- **Checked**:
  - **Finding (`LEAD Q44-S-0018-01`)**: Because `property.sanitize` (`qubes/__init__.py:409`) admits `0x0b` and `0x0c`, `QubesAdminAPI._property_set` (`qubes/api/admin.py:375-380`) commits the unsavable string to `dest._qubesprop_<name>` via `property.__set__` (`qubes/__init__.py:267`) *before* `self.app.save()` invokes `PropertyHolder.xml_properties` (`qubes/__init__.py:758`) and raises unhandled `ValueError`. Without rollback, `dest` retains the poisoned in-memory value and every subsequent `self.app.save()` across dom0 fails with `ValueError` (cross-boundary persistent DoS on dom0 management operations).
  - Pre-events in `property.__set__` (`qubes/__init__.py:251-265`) and `property.__delete__` (`293-304`) run before `_property_init` / `delattr`, preventing partial state mutation when a `property-pre-set:*` or `property-pre-reset:*` handler raises.
  - Class-level memoization caches `_property_dict` (`qubes/__init__.py:611-630`) and `_property_list` (`641-648`) are keyed only by internal `load_stage` (`None` or integer stage `2..4`), so untrusted callers cannot grow them.
- **Result**: 1 lead (`LEAD Q44-S-0018-01`).

## i. Historical QSB & duplicate check
- **Checked**: Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-admin`, `qubes/__init__.py`, `PropertyHolder`, `Label`, `property`, `sanitize`, `clone_properties`, `QSB-013`, `QSB-038`, `QSB-051`, `ADV:04`, `ADV:11`, `ADV:42`, `ADV:67`, and PRs `#999`, `#1000`, `#1014`, `#1032`, `#1041`.
- **Findings**:
  - `LEAD Q44-S-0018-01` (`qubes/__init__.py:409`, `string.printable` allowing `0x0b`/`0x0c` in `property.sanitize`) matches an unsent local patch in `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`pass2-unified/qubes-core-admin-main.patch`), is still unfixed in `r44` and `r43`, and is reachable across the default `@tag:backup-restore-mgmt -> dom0` boundary (`85-admin-backup-restore.policy:20`), which `ADV:11-LOW` did not note.
  - `QubesOS/qubes-core-admin#1014` addresses missing `clone-properties` handlers in `qubes/ext/gui.py` and `qubes/ext/audio.py`; `PropertyHolder.clone_properties` (`qubes/__init__.py:764-789`) itself properly emits `clone-properties`.
