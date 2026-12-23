# Bug-Class Sweep Checklist — Chunk Q44-G-0097

Scope:
- `qubes-core-admin/qubes/events.py:1-315` (16 functions, tree `r44`)
- `qubes-core-admin/qubes/features.py:1-226` (13 functions, tree `r44`)

## a. C memory & integer safety
- Pure Python modules (`events.py`, `features.py`); no C buffers, manual allocations, pointer arithmetic, or fixed-width integer truncation.
- Checked Python type/value coercion in `Features.__setitem__` (`qubes/features.py:60-63`): `None`/`False` -> `""`, `True` -> `"1"`, other values -> `str(value)`. This matches documented semantics (`qubes/features.py:31-38`) and tests (`qubes/tests/vm/init.py:354-377`).
- Result: clean.

## b. Shared memory & double-fetch
- Neither `events.py` nor `features.py` maps shared memory, Xen grant rings, or X11 SHM directly.
- Checked caller QubesDB access feeding `events.py`/`features.py` (`qubes/api/misc.py:56-63` for `qubes.FeaturesRequest`, `qubes/vm/__init__.py:659-669` for `_qdb_watch_reader`): `events.py` receives already-decoded Python strings/dicts.
- Checked handler-set mutation during event dispatch: `Emitter._get_event_funcs` (`qubes/events.py:226-243`) materializes `sync_funcs` and `async_funcs` into fresh lists before `_get_sync_effects` (`events.py:144-152`) or `_get_async_effects` (`events.py:154-168`) invokes handlers, so a handler calling `add_handler`/`remove_handler` does not cause `RuntimeError: Set changed size during iteration`.
- Checked `Features.clear` (`qubes/features.py:97-99`): snapshots `tuple(self)` before deleting keys.
- Result: clean.

## c. Path, filename & filesystem safety
- Neither `events.py` nor `features.py` performs filesystem operations directly.
- Checked untrusted feature key character validation: `QubesAdminAPI` (`qubes/api/admin.py:105-115`) restricts feature names to `\A[a-zA-Z0-9_.+-]+\Z` for `admin.vm.feature.Set`/`Remove`, whereas `qubes.FeaturesRequest` (`qubes/api/misc.py:56-75`) validates only values, relying on QubesDB's `verify_path` (`qubes-core-qubesdb/daemon/db-cmds.c:41-70`) which permits `[a-zA-Z0-9_/.:@-]` (max total path 63 chars, so feature key max 45 chars after `/features-request/`).
- Checked all consumers of guest-settable prefix families (`supported-rpc.*`, `supported-feature.*`, `supported-service.*`, `boot-mode.*`) across `r44`:
  - `qubes/vm/mix/dvmtemplate.py:866`, `qubesappmenusext/__init__.py:72,98`, `qubesguidaemon/mic.py:145,180`, `qubes/vm/qubesvm.py:2420-2497`, `qubes/vm/dispvm.py:510,719,899`, `qubes/ext/services.py:261,271` only query hardcoded suffixes.
  - `Features.__setitem__` (`features.py:59-95`) does not itself enforce `_validate_feature_name`; a guest-advertised key containing `/`, `:`, or `@` (e.g. `supported-rpc.a/b`) is accepted by `supported_rpc` (`ext/supported_features.py:82-104`) and later rejected by `admin.vm.feature.Remove` (`api/admin.py:1526`), which is a minor validation mismatch with no path/command-injection sink in `r44`.
- Result: clean for cross-boundary security (minor key-charset mismatch noted above).

## d. Protocol framing & escaping
- Checked `fnmatch.fnmatchcase(event, h_name)` at `qubes/events.py:185`: `event` is the target string (first argument) and `h_name` is the statically registered handler pattern (second argument), so guest-influenced `event` names cannot inject wildcards.
- Checked all registered `@qubes.events.handler` / `@qubes.ext.handler` patterns across `qubes-core-admin/qubes/` for multi-wildcard ReDoS patterns: none exist (`*`, `domain-feature-set:*`, `property-set:*`, `domain-tag-add:created-by-*`, etc. each contain at most one `*`).
- Checked XML serialization of features (`qubes/vm/__init__.py:376-381`, `lxml.etree.Element("feature", name=feature)`): QubesDB `verify_path` (`db-cmds.c:41-70`) and `misc.py:69` (`safe_set = ascii_letters + digits + "-.,_= "`) exclude control characters, NUL, newlines, and XML metacharacters (`<`, `>`, `&`, `"`, `'`).
- Checked `admin.vm.feature.CheckWithTemplate` option parsing (`qubes/api/admin.py:1425-1433`): splits `self.arg` on `+` to detect `+deferred` and passes `active=False` to `Features.check_with_template` (`features.py:193-200`) / `check_with_template_and_adminvm` (`features.py:214-226`).
- Result: clean.

## e. Command & option injection (Shell/C/Python)
- Neither `events.py` nor `features.py` invokes shells, subprocesses, `eval`, `exec`, or environment variables.
- Checked string formatting in `Emitter.fire_event` (`qubes/events.py:274`): uses a constant format string (`"unexpected async-handler(s) {!r} for sync event {!s}".format(...)`).
- Checked `Features._recursive_check` assertion formatting (`qubes/features.py:160-162`): uses `type(self.subject).__name__`.
- Result: clean.

## f. Policy, authorization & state machine
- Checked `Emitter.events_enabled` fail-closed initialization (`qubes/events.py:107-108`) and every assignment across `qubes-core-admin/qubes/`: `events_enabled` is always set to `True` before live VMs handle `admin-permission:*` events (`qubes/app.py:810,1400,1498`, `qubes/vm/qubesvm.py:1315`, `qubes/vm/remotevm.py:60`). Only temporary restore objects (`backup.py:846,851`), R3 migration (`r3compatibility.py:70-76`), and shutdown (`events.py:112`) set it `False`.
- Checked `Emitter.fire_event` (`qubes/events.py:269-281`): raises `RuntimeError` if any matching async handler is registered BEFORE executing sync handlers, preventing silent bypass of async handlers on sync security events.
- Checked `Emitter._get_ordered_mro` (`qubes/events.py:170-176`) and `_get_event_funcs` (`qubes/events.py:218-224`): preserves `r43` dispatch ordering (`(self,) + mro` for `pre_event=True`, `reversed(mro) + (self,)` for post-events, with `ha_bound` class handlers sorted before extension/instance handlers at each MRO level).
- Checked `Features.__delitem__` (`qubes/features.py:54-57`): **functional/reliability bug found (non-security under defaults)** — line 55 omits `pre_event=True` on `"domain-feature-pre-delete:" + key` (running in post-event order unlike `domain-feature-pre-set:` on lines 70-82) and fires `domain-feature-pre-delete:<key>` before checking membership (`super().__delitem__(key)` at line 56 raises `KeyError`). No default handler subscribes to `domain-feature-pre-delete:*` in `r44`, and `admin.vm.feature.Remove` is denied to `@anyvm` by default.
- Checked `Features` dict mutator overrides (`qubes/features.py:97-129`): `clear`, `update`, `__setitem__`, `__delitem__` route through events and `pop`/`popitem`/`setdefault` raise `NotImplementedError`. Noted Python 3.9+ `dict.__ior__` (`|=`) is not overridden, which would bypass `__setitem__` if ever used; verified zero occurrences of `features |=` in `r44`.
- Checked `Features._recursive_check`, `check_with_template`, `check_with_template_and_adminvm` (`qubes/features.py:135-226`): verified every VM subclass defining `template` (`AppVM` at `vm/appvm.py:124`, `DispVM` at `vm/dispvm.py:280`) also defines `active_template`, so `active=True` never drops template inheritance; verified template hierarchy (`DispVM -> AppVM -> TemplateVM`) is strictly acyclic (`vm/appvm.py:119`, `vm/dispvm.py:86-94`).
- Result: clean for cross-boundary security (functional bug in `Features.__delitem__` and missing `__ior__` override noted).

## g. Network & firewall
- No firewall/nftables/conntrack/routing rules in `events.py` or `features.py`.
- Checked all callers of `Features.check_with_netvm` (`qubes/features.py:202-205`):
  - `qubes/vm/mix/net.py:61,195,249` (`ipv6` feature) — NetVMs cannot set `ipv6` via `qubes.FeaturesRequest` (`qubes/ext/core_features.py` ignores it), and `_setter_netvm` (`qubes/vm/mix/net.py:80-84`) prevents `netvm` cycles.
  - `qubes/api/admin.py:1471` (`admin.vm.feature.CheckWithNetvm`, policy-gated).
  - `qubes-gui-daemon/qubesguidaemon/mic.py:144,179` (outside chunk; calls `audiovm.features.check_with_netvm("supported-rpc.qubes.AudioInputEnable/Disable", False)`).
- Result: clean.

## h. Error paths & resource exhaustion
- **LEAD Q44-G-0097-01 (`qubes/events.py:178-187`, `206-243`)**: `Emitter._match_event_handlers` uses an unbounded `@functools.cache` (`maxsize=None`) introduced in `r44`. Any untrusted qube allowed `qubes.FeaturesRequest` under default policy (`90-default.policy:25: @anyvm -> dom0 allow`) can rotate unique `supported-rpc.<nonce>` keys (`ext/supported_features.py:76-106` -> `features.py:55,57,78,93`), generating unbounded distinct `event` strings (`domain-feature-{pre-set,set,pre-delete,delete}:supported-rpc.<nonce>`) that are permanently cached across every MRO level + `self` in `qubesd`. `Emitter.close()` (`events.py:111-115`) is only called in `Qubes.close()` at `qubesd` exit (`app.py:1604`), never on VM shutdown or deletion (`VMCollection.__delitem__` at `app.py:837-848`). This causes persistent cross-boundary dom0 `qubesd` memory exhaustion (OOM) even if `qubes.FeaturesRequest` caps entries per call and even after the attacking qube is deleted.
- **LEAD Q44-G-0097-02 (`qubes/events.py:129-142`, `178-204`, `206-243`)**: `Emitter.remove_handler` removes a handler from `self.__handlers__[event]` without deleting empty sets or invalidating `_match_event_handlers` / `_get_handler_funcs` unbounded `@functools.cache` tables. Because `QubesAdminAPI.events` (`api/admin.py:1365-1393`) attaches per-connection `QubesMgmtEventsDispatcher` bound methods via `add_handler`/`remove_handler`, every `admin.Events` connection that sees any event permanently pins its `QubesMgmtEventsDispatcher`, `QubesDaemonProtocol`, `QubesAdminAPI`, `event_filters`, and transport references in memory, multiplies `_match_event_handlers` cache keys on every connect/disconnect, and defeats the `if not handlers_tuple: continue` check (`events.py:231`).
- Checked `Emitter._get_async_effects` (`qubes/events.py:154-168`): `asyncio.wait` does not cancel tasks if the outer coroutine is cancelled, but verified via grep that the only `cancellable = True` API endpoints (`admin.Events` at `api/admin.py:1359` and `admin.vm.Stats` at `api/admin.py:2669`) do not call `fire_event_async`.
- Checked `Features.__setitem__` (`qubes/features.py:85-95`): if a post-event `domain-feature-set:*` handler raises (e.g. `vm_config.py:55-68` or `custom_persist.py:115-116`, both dom0-only features), `super().__setitem__` has already mutated in-memory `self` while `self.app.save()` is skipped; not reachable from untrusted guests.
- Result: **2 leads found** (`Q44-G-0097-01`, `Q44-G-0097-02`).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `events.py`, `features.py`, `_match_event_handlers`, `_get_handler_funcs`, `_get_ordered_mro`, `QubesMgmtEventsDispatcher`, `domain-feature-pre-delete`, and `qubes.FeaturesRequest`.
- Checked QSB-066 (`qubes.FeaturesRequest` XML injection): fixed upstream by `safe_set` filtering in `qubes/api/misc.py:69-75`.
- Checked `EXP-U7` (`ref/tracker/work/EXP-U7/finding-01/report.md`): reported on Qubes 4.3 (`4.3.53`, where `events.py` has no `@functools.cache`) that `qubes.FeaturesRequest` lacked a key count limit per call causing synchronous event-loop stalls and `qubes.xml` growth; explicitly noted that removing the qube/features freed the state. Does NOT cover our `r44`-introduced permanent `events.py` `@functools.cache` OOM leak (`Q44-G-0097-01`), which persists even with 1 key rotated per call and after VM deletion.
- Checked `EXP-U5` / `PR#1022`: covered `QubesMgmtEventsDispatcher.vm_handler` forwarding `features-request` to `admin.Events` listeners; does NOT cover `remove_handler` / `@functools.cache` strong-reference leaks (`Q44-G-0097-02`).
- Checked `EXP-U63`: covered `active_template` deferred-template ordering in Whonix/Kicksecure add-ons; separate from `Q44-G-0097-01` and `Q44-G-0097-02`.
- Result: Both leads are **new** (unreported in `history.tsv` and `ref/tracker/`, and specific to `r44`).
