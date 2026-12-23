# Chunk Q44-G-0129 Bug-Class Audit Checklist

Target: `qubes-core-admin/qubes/vm/__init__.py:1-779` (tree `r44`, 42 functions)

## a. C memory & integer safety
- Checked: Pure Python module; inspected integer conversions (`setter_label` at `:100-107`, `_setter_qid` at `:110-120`) and C-extension boundary calls (`qubesdb.QubesDB` in `LocalVM.watch_qdb_path`, `_qdb_watch_reader`, `start_qdb_watch` at `:636-694`).
- Found: `_setter_qid` bounds `qid` to `[0, qubes.config.max_qid]` and is write-once (`:271`). `setter_label` parses `label-<int>` and looks up fixed `app.labels`; non-integer input raises `ValueError` caught by `QubesDaemonProtocol` (`qubes/api/__init__.py:518`). Across the C boundary, `qubesdb-daemon` validates paths to `< QDB_MAX_PATH` printable ASCII (`daemon/db-cmds.c:38-72`), but when `_qdb_watch_reader` falls behind guest watch floods, `qubesdb-daemon` appends watch packets to an unbounded `client->write_queue` with signed `int newsize` math (`daemon/buffer.c:61-81`) (see LEAD Q44-G-0129-01).

## b. Shared memory & double-fetch
- Checked: All QubesDB reads/watches and state accesses in `qubes/vm/__init__.py` (`:636-694`).
- Found: No Xen grant rings, X11 SHM, or direct guest memory accesses in this chunk. `_qdb_watch_reader` (`:650-669`) receives watch path notifications from trusted dom0 `qubesdb-daemon` over a local Unix socket; downstream extension handlers (`block.py:363`, `core3ext.py:607`, `mic.py:273`) perform separate QubesDB reads on the untrusted guest store.

## c. Path, filename & filesystem safety
- Checked: `validate_name` (`:44-97`), `BaseVM.init_log` (`:363-367`), `LocalVM.create_config_file` (`:620-634`), `VMProperty.sanitize` (`:769-779`).
- Found: `validate_name` enforces `len <= 31`, rejects leading `[0-9_.-]`, enforces `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` (no `/`, `\`, NUL, newline, or leading `.`), and rejects `Domain-0`, `Dom0`, `none`, `default`, and `*-dm`. `LocalVM.create_config_file:628` formats `"libvirt/xen/by-name/{}.xml".format(self.name)` safely without path traversal. No direct file opens, symlinks, temp files, or permission changes exist in this chunk.

## d. Protocol framing & escaping
- Checked: `BaseVM.__xml__` (`:369-389`), `LocalVM.__xml__` (`:593-614`), `LocalVM.create_config_file` (`:620-634`), `Tags.add` (`:209-217`), `Tags.validate_tag` (`:228-234`), `BaseVM.__repr__` (`:391-411`).
- Found:
  - `BaseVM.__xml__` and `LocalVM.__xml__` build XML using `lxml.etree.Element`. Untrusted feature inputs are restricted to printable ASCII by `qubes/api/admin.py:1552` and `qubes/api/misc.py:69`; device options are restricted to printable ASCII without control characters by `DeviceSerializer.unpack_properties` (`qubes/device_protocol.py:74-77,94-135`).
  - `LocalVM.create_config_file` renders via `self.app.env` configured with `autoescape=True` and `StrictUndefined` (`qubes/app.py:1386-1395`), and `templates/libvirt/xen.xml` uses no `|safe` bypass.
  - Character-set mismatch between `validate_name` (`:76`, allows `.`) and `Tags.add` (`:211`, rejects `.`) breaks `guivm-*`/`audiovm-*` tag creation and `qubesd` startup (LEAD Q44-G-0129-02).

## e. Command & option injection (Shell/C/Python)
- Checked: Full file (`:1-779`) for `subprocess`, `os.system`, `popen`, `eval`, `exec`, `pickle`, `ctypes`, and option handling.
- Found: Clean. None of those primitives appear in `qubes/vm/__init__.py`.

## f. Policy, authorization & state machine
- Checked: `validate_disposable_template` (`:123-145`), `setter_disposable_template` (`:148-150`), `Tags.*` (`:153-234`), `BaseVM.icon` (`:326-341`), `BaseVM.on_property_pre_reset_label` (`:429-436`), `LocalVM.get_provided_assignments` (`:572-591`), `VMProperty.__init__`/`__set__`/`sanitize` (`:707-779`).
- Found:
  - LEAD Q44-G-0129-02 (`Tags.add:209-217` + `validate_name:76` + `VMProperty.__set__:767`): `qubes.property.__set__` mutates `_qubesprop_guivm`/`_qubesprop_audiovm` before firing `property-set:*`. When `gui.py:130` or `audio.py:66` calls `Tags.add("guivm-<dotted>")`, `Tags.add` raises `ValueError` while leaving the dotted reference in memory; any subsequent `app.save()` persists it to `qubes.xml`, crashing `qubesd` on every restart. Reachable via default `85-admin-backup-restore.policy` from `@tag:backup-restore-mgmt`.
  - Minor non-security API bug (`validate_disposable_template:128` + `VMProperty.__init__:707`): `default_dispvm` and `management_dispvm` inherit `vmclass=LocalVM`, and `AdminVM` (`dom0`) is a `LocalVM`, so setting either to `dom0` hits `assert isinstance(value, qubes.vm.qubesvm.QubesVM)` (`AssertionError`, caught by `QubesDaemonProtocol` without state change; under `-O`, `:129` still rejects `dom0` via `QubesPropertyValueError`).
  - `Tags.add:216` mutates the set before firing `domain-tag-add:*`, but `qubes/ext/admin.py:116` blocks protected tag prefixes (`created-by-`, `guivm-`, `audiovm-`, `relayvm-`) for non-dom0 callers.
  - `BaseVM.icon` (`:326-341`) relies only on `self.label.name`, `self.klass`, and dom0-managed `servicevm` (`qubes/ext/core_features.py:237`).
  - `VMProperty.__set__` (`:747-765`) distinguishes missing vs wrong-class VMs in error text; under defaults `@tag:backup-restore-mgmt` already holds `admin.vm.List @anyvm` (`85-admin-backup-restore.policy:13`), and setting `default_dispvm` to an existing disposable template was closed as intended behavior (`QubesOS/qubes-issues#11414`).

## g. Network & firewall
- Checked: Full file (`:1-779`).
- Found: Clean (not applicable; no firewall, routing, netvm, or conntrack rules live in `qubes/vm/__init__.py`).

## h. Error paths & resource exhaustion
- Checked: `LocalVM.close` (`:477-490`), `LocalVM.load_extras` (`:492-570`), `LocalVM.watch_qdb_path` (`:636-648`), `LocalVM._qdb_watch_reader` (`:650-669`), `LocalVM.start_qdb_watch` (`:671-694`).
- Found:
  - LEAD Q44-G-0129-01 (`LocalVM._qdb_watch_reader:650-669`):
    1. No rate-limiting, debouncing, or coalescing of guest-triggered QubesDB watch notifications. Any running VM can flood 0-byte overwrites of `/qubes-block-devices` (bypassing `qubes-core-qubesdb#88` stored-entry/byte quotas), synchronously executing `BlockDeviceExtension.on_qdb_change` (`libvirt_domain.XMLDesc()` + XML parse across all running VMs) per packet inside single-threaded dom0 `qubesd` while piling unread watch headers into `qubesdb-daemon`'s unbounded `client->write_queue`.
    2. Exception handler at `:660` catches only `qubesdb.DisconnectedError` (`errno == EPIPE`); any non-`EPIPE` `qubesdb.Error` or `OSError` from `read_watch()` leaves `watch_fd()` registered in `asyncio`, causing an unbounded callback spin loop.
    3. `:664` iterates `self._qdb_watch_paths` directly while firing events rather than a snapshot tuple.
  - Minor non-security error-path quirk in `LocalVM.start_qdb_watch` (`:678-694`): line `:679` calls `asyncio.get_event_loop().remove_reader(...)` instead of using the `loop` parameter, and if `watch(path)` raises after `:690`, the added reader is not removed on exception; not guest-triggerable before domain resume (`qubesvm.py:1706-1711`).

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- Found:
  - `QSB-038` (qube name handling): `validate_name` (`:44-97`) mitigations intact (`r44` also adds `"Dom0"` to disallowed names).
  - `QSB-066` (libvirt XML injection): `create_config_file` (`:620-634`) uses `autoescape=True` and `StrictUndefined` (`qubes/app.py:1393-1394`).
  - `ADV:06-LOW` / `QubesOS/qubes-core-qubesdb#88`: covers QubesDB stored-data exhaustion (`db-core.c`) and `qmemman` overflow, not `_qdb_watch_reader` watch flooding / `qubesd` starvation / `write_queue` growth.
  - `AUDIT:entry-points-2026-12-17.md`: noted only the r44-only `/audio-input-request/` QubesDB read overhead (`bug:low`), not `_qdb_watch_reader` flooding via `/qubes-block-devices` (`XMLDesc()` x all running VMs) affecting both r43 and r44.
  - `ADV:11-LOW`: already recorded the `validate_name` (`.`) vs `Tags.add` (no `.`) `qubesd` startup failure (`qubes/vm/__init__.py:79,211`), still unpatched in both r43 and r44; LEAD Q44-G-0129-02 adds the untrusted paranoid-backup-restore trigger under default `85-admin-backup-restore.policy`.
  - `ADV:02-MEDIUM` (`QubesOS/qubes-issues#11358`, `#11412`, `#11414`): `backup-restore-*` tag protection sits in `qubes/ext/admin.py` (outside this chunk), and `#11414` was closed as intended behavior.
