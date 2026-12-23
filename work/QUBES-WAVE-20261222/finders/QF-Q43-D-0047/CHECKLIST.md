# Bug-Class Audit Checklist: Q43-D-0047

Chunk: `Q43-D-0047` (tree `r43`, class `R43D`)
Files reviewed in full:
- `qubes-core-admin/qubes/events.py:1-247` (11 functions)
- `qubes-core-admin/qubes/exc.py:1-324` (26 functions + 10 bodyless exception class declarations)

Comparison checked against `/srv/lanes/qubeswave/trees/r44`:
- `qubes/events.py` differs from `r44` only in performance refactoring (splitting `_fire_event` into cached `_get_ordered_mro`, `_match_event_handlers`, `_get_handler_funcs`, `_get_event_funcs`, `_get_sync_effects`, `_get_async_effects`, switching `fnmatch.fnmatch` -> `fnmatch.fnmatchcase`, `asyncio.iscoroutinefunction` -> `inspect.iscoroutinefunction`, and rejecting async handlers in `fire_event` before running sync handlers). No security fix was backport-missing in `r43`.
- `qubes/exc.py` differs from `r44` in moving `ProtocolError` / `PermissionDenied` earlier (and changing `PermissionDenied` base class from `Exception` to `PermissionError`), changing `QubesPoolInUseError.__init__` argument from `pool` to `pool_name`, and adding new exception subclasses for r44 features. None represent a missing cross-boundary security fix in `r43`.

## Second-Pass Sweep by Bug Class

### a. C memory & integer safety
- **Checked:** `qubes/events.py:1-247`, `qubes/exc.py:1-324`.
- **Result:** Not applicable / clean. Both files are pure Python with no C code, ctypes, FFI, raw buffer indexing, or integer allocation math.

### b. Shared memory & double-fetch
- **Checked:** `qubes/events.py:1-247`, `qubes/exc.py:1-324`, and caller `qubes/vm/__init__.py:614-635` (`_qdb_watch_reader`).
- **Result:** Clean. Neither file reads shared memory, grant rings, XenStore, or QubesDB directly. In `events.py:154-165`, `handlers` is materialized into a local list per MRO class before invoking callbacks, avoiding dict-size-change iteration faults.

### c. Path, filename & filesystem safety
- **Checked:** `qubes/events.py:1-247`, `qubes/exc.py:1-324`.
- **Result:** Clean. Neither file performs filesystem, path, symlink, or temporary file operations.

### d. Protocol framing & escaping
- **Checked:**
  - `qubes/events.py:156-160` (`fnmatch.fnmatch(event, h_name)`): `event` is always the candidate string (first operand) and `h_name` is always the glob pattern (second operand). All callers of `@handler`, `@qubes.ext.handler`, and `Emitter.add_handler` (`qubes/events.py:93`, `qubes/ext/__init__.py:49,54`, `qubes/api/admin.py:96,1050-1056`, `qubes/api/internal.py:89,105-106`) supply hardcoded dom0 event pattern literals. Metacharacters (`*`, `?`, `[`) in an event suffix cannot be interpreted as glob patterns, and single-wildcard dom0 patterns cannot trigger regex backtracking.
  - `qubes/exc.py:33-276` paired with `QubesDaemonProtocol.send_exception` (`qubes/api/__init__.py:461-470`, NUL-delimited wire framing `0x32\0<type>\0<tb>\0<str(exc)>\0`):
    - `QubesVMNotFoundError.__init__` (`exc.py:34`), `QubesVMInvalidUUIDError.__init__` (`exc.py:49`), `QubesPropertyValueError.__init__` (`exc.py:187-190`), and `QubesNoSuchPropertyError.__init__` (`exc.py:201-203`) format external identifiers/values with `{!r}` (`repr`), escaping control chars and `\x00`.
    - `QubesFeatureNotFoundError.__init__` (`exc.py:243-245`), `QubesTagNotFoundError.__init__` (`exc.py:258`), and `QubesLabelNotFoundError.__init__` (`exc.py:271`) format `{}` without `repr`, but every caller enforces NUL-free ASCII/charset constraints first (`connection_params.split(b"\0", 1)` + `.decode("ascii")` at `api/__init__.py:310,169`, `Tags.validate_tag` at `api/admin.py:637`, `[a-zA-Z0-9-_.]` at `api/admin.py:1267`, `property.sanitize` ASCII printable check at `qubes/__init__.py:418-443`). Additionally, `send_exception` only returns the formatted error back to the caller that supplied the argument and immediately closes the transport.
    - All `QubesVM*Error` subclasses (`exc.py:56-164,233-236`) and `QubesPoolInUseError` (`exc.py:170-173`) format only dom0-validated `vm.name` or `pool.name` with `{!r}`.
- **Result:** Clean.

### e. Command & option injection (Shell/C/Python)
- **Checked:** `qubes/events.py:1-247`, `qubes/exc.py:1-324`.
- **Result:** Clean. No subprocesses, shell calls, `eval`/`exec`, or environment variable handling exist in either file.

### f. Policy, authorization & state machine
- **Checked:**
  - `qubes/events.py:73-93` (`EmitterMeta.__init__`), `qubes/events.py:103-110` (`Emitter.__init__`, `Emitter.close`), `qubes/events.py:139-247` (`_fire_event`, `fire_event`, `fire_event_async`).
  - Verified `events_enabled` starts `False` (`events.py:105-106`) so XML loading cannot prematurely trigger handlers, and `close()` sets `events_enabled = False` (`events.py:110`).
  - Verified `pre_event=True` traverses MRO from most-specific to base (`events.py:148-150`) and `ha_bound` class handlers precede extension handlers (`events.py:160-164`), and exceptions raised in `admin-permission:*` handlers (`qubes/ext/admin.py:62-232`) propagate immediately out of `_fire_event` -> `fire_event` -> `fire_event_for_permission` (`qubes/api/__init__.py:231`) without being swallowed.
  - Verified `ProtocolError(AssertionError)` (`exc.py:279`) and `PermissionDenied(Exception)` (`exc.py:283`) do NOT subclass `QubesException` (`exc.py:26`), so `QubesDaemonProtocol.respond` (`api/__init__.py:354-375`) catches them separately, logs a warning, and aborts the connection instead of leaking error text via `send_exception`. Checked all `except AssertionError` sites in `qubes-core-admin`: the only match (`qubes/storage/lvm.py:784`) immediately re-raises.
  - Verified via full-tree AST scan across `r43` that none of the 35 registered `async def` event handlers match any synchronous `fire_event(...)` call.
- **Result:** Clean.

### g. Network & firewall
- **Checked:** `qubes/events.py:1-247`, `qubes/exc.py:1-324`.
- **Result:** Not applicable / clean. No network interfaces, sockets, routing, or nftables/iptables rules appear in this chunk.

### h. Error paths & resource exhaustion
- **Checked:**
  - `qubes/events.py:112-137` (`add_handler`, `remove_handler`): `self.__handlers__` is a `defaultdict(set)` whose empty sets are not pruned on `remove_handler`, but every caller in `r43` (`qubes/api/admin.py:96,1050-1056,1068-1076`, `qubes/api/internal.py:89,94,98-99,105-106`) uses a small constant set of hardcoded event names (`*`, `domain-add`, `domain-delete`, `SystemInfoCache.vm_events`), so key count is strictly bounded and untrusted guests cannot allocate unbounded keys.
  - `qubes/events.py:139-247` (`_fire_event`, `fire_event`, `fire_event_async`): `fire_event_async` awaits `asyncio.wait(map(asyncio.create_task, async_effects))` with default `ALL_COMPLETED` (`events.py:240-243`), ensuring all spawned handler tasks complete before results or exceptions propagate. Checked all `self.cancellable = True` API handlers (`api/admin.py:1042` `admin.Events` and `api/admin.py:2108` `admin.vm.Stats`): neither calls `fire_event_async`, so client-disconnect cancellation cannot orphan async event tasks.
  - `qubes/exc.py:33-276`: All API-supplied arguments/payloads are bounded to `QubesDaemonProtocol.buffer_size = 65536` (`api/__init__.py:267,297`), preventing unbounded memory growth during exception string formatting.
  - Note (non-security): Four exception classes (`QubesVMNotSuspendedError`, `QubesNoTemplateError`, `QubesNotImplementedError`, `BackupCancelledError`) have zero callers across the entire `r43` tree (marked `unreachable` in `LEDGER.tsv`). Also `DeviceNotAssigned`, `DeviceNotFound`, `DeviceAlreadyAttached`, and `DeviceAlreadyAssigned` (`exc.py:287-309`) inherit `(QubesException, KeyError)` without overriding `__str__`, leaving `KeyError.__str__` quoting intact (cosmetic only).
- **Result:** Clean.

### i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker`.
- **Result:** Zero QSBs, prior advisories, or open submissions target `qubes/events.py` or `qubes/exc.py`. Historical `qubes-core-admin` QSBs (e.g., QSB-013, QSB-038, QSB-047, QSB-051, QSB-066) involved policy, XML templating, backup compression, and API semantics in other modules, not the event dispatcher or exception definitions in this chunk.
