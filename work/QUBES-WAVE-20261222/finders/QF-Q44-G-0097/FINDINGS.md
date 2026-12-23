# Findings — Chunk Q44-G-0097

## LEAD Q44-G-0097-01 | qubes-core-admin/qubes/events.py:178 | Unbounded @functools.cache in Emitter._match_event_handlers lets any untrusted qube exhaust dom0 qubesd memory (OOM)

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (any unprivileged process inside any AppVM or DispVM -> dom0 `qubesd`).
- **Call chain:**
  1. `qubes-core-admin/qubes-rpc-policy/90-default.policy:25`: `qubes.FeaturesRequest * @anyvm dom0 allow` permits any qube to invoke `qubes.FeaturesRequest` in dom0.
  2. `qubes-core-admin/qubes/api/misc.py:42-80` (`QubesMiscAPI.qubes_features_request`): reads `/features-request/*` keys from `self.src.untrusted_qdb`, validates values (not keys), and fires `await self.src.fire_event_async("features-request", untrusted_features=untrusted_features)` (`:77-79`).
  3. `qubes-core-admin/qubes/ext/supported_features.py:76-106` (`SupportedFeaturesExtension.supported_rpc`): intentionally has no template-based VM check (so AppVMs and DispVMs reach it); adds every new `supported-rpc.*` key with value `"1"` via `vm.features[feature] = True` (`:103`) and deletes previously stored `supported-rpc.*` keys absent from the current request via `del vm.features[feature]` (`:106`).
     - TemplateVMs and StandaloneVMs also reach `vm.features[...]` and `del vm.features[...]` with guest-chosen suffixes via `supported-feature.*` (`qubes/ext/supported_features.py:46-74`), `supported-service.*` (`qubes/ext/services.py:236-269`), and `boot-mode.kernelopts.*` (`qubes/ext/core_features.py:123-178`, even with its 64-entry cap at `:170`).
  4. `qubes-core-admin/qubes/features.py:54-95` (`Features.__delitem__`, `Features.__setitem__`): fires four events embedding the guest-controlled feature key in the event name:
     - `domain-feature-pre-set:<key>` (`:71`, `:79`)
     - `domain-feature-set:<key>` (`:87`, `:94`)
     - `domain-feature-pre-delete:<key>` (`:55`)
     - `domain-feature-delete:<key>` (`:57`)
  5. `qubes-core-admin/qubes/events.py:245-281` (`Emitter.fire_event`) -> `qubes/events.py:206-243` (`Emitter._get_event_funcs`) -> `qubes/events.py:178-187` (`Emitter._match_event_handlers`).

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker-controlled input:** An unprivileged process inside any AppVM or DispVM controls the `/features-request/supported-rpc.<suffix>` keys in its own QubesDB (up to 45 characters of `[a-zA-Z0-9_/.:@-]` per `qubes-core-qubesdb/daemon/db-cmds.c:41-70`) and can rotate to fresh `<suffix>` values across repeated `qubes.FeaturesRequest` calls while keeping only 1 (or a small fixed batch of) key(s) present in QubesDB and `qubes.xml` at any time.
- **Vulnerable code (`qubes-core-admin/qubes/events.py:178-187` and `226-238`):**
```python
    @staticmethod
    @functools.cache
    def _match_event_handlers(handlers_tuple: tuple, event: str) -> tuple:
        handlers = tuple(
            h_func
            for h_name, h_func_set in handlers_tuple
            for h_func in h_func_set
            if fnmatch.fnmatchcase(event, h_name)
        )
        return handlers
```
```python
        for i in order:
            handlers_tuple = tuple(
                (h_name, tuple(h_func_set))
                for h_name, h_func_set in i.__handlers__.items()
            )
            if not handlers_tuple:
                continue
            handlers = self._match_event_handlers(
                handlers_tuple=handlers_tuple, event=event
            )
            curr_sync_funcs, curr_async_funcs = self._get_handler_funcs(
                handlers
            )
```
- **What goes wrong:** `@functools.cache` is unbounded (`maxsize=None`). For every unique `supported-rpc.<suffix>` key that a guest sets and rotates out, four distinct `event` strings are passed to `_match_event_handlers`, multiplied by every class in the VM's MRO with non-empty `__handlers__` plus `self` (when instance handlers such as `SystemInfoCache` at `api/internal.py:89` or `QubesMgmtEventsDispatcher` at `api/admin.py:1371` are attached). Every `(handlers_tuple, event) -> handlers` entry is stored permanently in the process-global cache on `Emitter`.
- The only `.cache_clear()` call is in `Emitter.close()` (`qubes/events.py:111-115`), which in `qubesd` is called exclusively from `Qubes.close()` on daemon shutdown (`qubes/app.py:1588,1604`). Neither VM shutdown nor VM deletion (`VMCollection.__delitem__` at `qubes/app.py:837-848`) ever calls `vm.close()`.
- Consequently, a single unprivileged qube can grow dom0 `qubesd` RSS without bound until dom0 OOM-kills `qubesd` (or starves dom0 memory), causing a persistent cross-boundary denial of service for all qubes on the host. Crucially, this memory leak survives even if `qubes.FeaturesRequest` is capped to a small number of keys per call or per VM, and persists even after the attacking qube is shut down and deleted.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** None beyond code execution as an ordinary user inside any running AppVM, DispVM, TemplateVM, or StandaloneVM (`90-default.policy:25` allows `qubes.FeaturesRequest` from `@anyvm` to `dom0` by default).
- **Assumptions not yet verified:** Exact RSS-per-key growth rate and time-to-OOM in a live R4.4 `qubesd` process have not been measured dynamically (source review only); throughput is bounded by `qubes.FeaturesRequest` qrexec latency and `self.app.save()` (`qubes/api/misc.py:80`), though rotating modest batches (e.g., 50-100 fresh keys per call) amortizes `app.save()` across hundreds of cache insertions per call while keeping `qubes.xml` small.

### Decisive observation for verification
- In a test harness or live R4.4 `qubesd` instance, record `qubes.events.Emitter._match_event_handlers.cache_info().currsize` and `qubesd` RSS before and after an AppVM repeatedly writes a small fixed number of fresh `/features-request/supported-rpc.<counter>` keys (deleting the previous batch each iteration) and calls `qubes.FeaturesRequest`, then shuts down and deletes the VM.
- **Expected defective observation:** `len(vm.features)` and `qubes.xml` stay constant in size, yet `Emitter._match_event_handlers.cache_info().currsize` and `qubesd` RSS grow monotonically with total rotated keys across iterations and remain elevated after the attacking VM is shut down and deleted.
- **Expected post-fix observation:** Using a bounded `functools.lru_cache(maxsize=...)` (or caching only static class-level matching / non-dynamic event prefixes) bounds `cache_info().currsize` and keeps `qubesd` RSS flat across arbitrarily many rotated keys.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new**.
- Distinct from `EXP-U7` (`ref/tracker/work/EXP-U7/finding-01/report.md`): `EXP-U7` audited Qubes 4.3 (`4.3.53`, which lacks `@functools.cache` in `events.py`) and reported only missing per-call key limits in `qubes/api/misc.py` / `qubes/ext/supported_features.py` (causing synchronous event-loop stalls and `qubes.xml` growth that disappears when features/VM are removed). Even with `EXP-U7` fixed via a per-call or per-VM key cap, `Q44-G-0097-01` still causes permanent unbounded dom0 `qubesd` memory exhaustion in `r44`.

### Comparison with r43
- **`r43` is NOT affected.** `trees/r43/qubes-core-admin/qubes/events.py:139-175` uses `_fire_event` with no `@functools.cache` decorators. The unbounded caches were introduced in `r44`.

### Cross-repo variant check
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/events.py:Emitter._match_event_handlers`, `qubesidx.py query 'unbounded functools.cache lru_cache untrusted input memory exhaustion'`, and grepped all `@functools.cache` / `@functools.lru_cache` usages across `r44`:
  - `qubes-core-admin/qubes/events.py:171` (`Emitter._get_ordered_mro`): bounded by finite `Emitter` subclass MRO count x 2 (`pre_event` bool) -> clean.
  - `qubes-core-admin/qubes/events.py:190` (`Emitter._get_handler_funcs`): unbounded `@functools.cache`, affected by dynamic `handlers` tuples from `admin.Events` -> covered in `LEAD Q44-G-0097-02`.
  - `qubes-core-admin/qubes/api/__init__.py:246` (`AbstractQubesAPI.list_all_methods`): keyed only by `cls` -> bounded/clean.
  - `qubes-core-admin/qubes/api/__init__.py:263` (`AbstractQubesAPI.list_methods(cls, select_method=None)`): **sibling pattern (outside chunk)** — called with `self.list_methods(self.method)` (`qubes/api/__init__.py:229`) and returns `[]` (cached forever) on unknown method names; mitigated for default `@anyvm` by qrexec policy rejecting unknown methods before `qubesd`, but reachable from dom0 or any wildcard `admin.*` policy grant.
  - `qubes-core-admin/qubes/ext/pci.py:587` (`_cache_get(vm, port_id)`): **sibling pattern (outside chunk)** — uses `@functools.lru_cache(maxsize=None)` and catches `DeviceNotFound` to return (and cache forever until `qubes-close`) `UnknownDevice`; gated by policy on `admin.vm.device.pci.*` rather than `@anyvm`.
  - `qubes-core-admin/qubes/utils.py:162` (`get_entry_point_one(group, name)`): raises `KeyError` on unknown names (exceptions are not cached) -> bounded/clean.
  - `qubes-gui-daemon/window-icon-updater/icon-receiver:335` (`IconReceiver.cache_icon`): explicitly bounded to 5 entries (`[:5]`) -> clean.

### Confidence
- **High.** Default policy reachability from any unprivileged qube (`90-default.policy:25`), the `supported_rpc` path (`ext/supported_features.py:76-106`), dynamic event construction (`features.py:55-94`), unbounded `@functools.cache` (`events.py:179`), and absence of `Emitter.close()` during runtime (`app.py:837-848,1604`) are all directly verified in the `r44` source tree.

---

## LEAD Q44-G-0097-02 | qubes-core-admin/qubes/events.py:129 | Dynamic instance handlers removed via Emitter.remove_handler stay permanently pinned in unbounded _match_event_handlers and _get_handler_funcs caches

### Trust boundary and call chain
- **Trust boundary:** `GuiVM / admin.Events client -> dom0` (any domain permitted `admin.Events` in policy, such as a GuiVM, or dom0 management clients reconnecting while untrusted guests emit events -> dom0 `qubesd`).
- **Call chain:**
  1. `qubes-core-admin/qubes/api/admin.py:1357-1394` (`QubesAdminAPI.events`): creates a fresh per-connection `dispatcher = QubesMgmtEventsDispatcher(event_filters, self.send_event)` (`:1365`), where `self.send_event` is bound to the `QubesDaemonProtocol` instance (`qubes/api/__init__.py:475-477`, which also holds `self.mgmt` (`QubesAdminAPI`), `self.app`, and transport references).
  2. Registers per-connection bound methods on `app` and every VM (or `self.dest`) via `add_handler("*", dispatcher.app_handler)` / `add_handler("*", dispatcher.vm_handler)` / `add_handler("domain-add", ...)` / `add_handler("domain-delete", ...)` (`qubes/api/admin.py:1367-1373`).
  3. Whenever any event fires on `app` or a VM while connected, `Emitter._get_event_funcs` (`qubes/events.py:206-243`) includes `self` in `order` (`:220-223`), serializes `self.__handlers__` (embedding the per-connection bound method) into `handlers_tuple` (`:227-230`), and passes it to both `@functools.cache`-decorated static methods:
     - `Emitter._match_event_handlers(handlers_tuple=handlers_tuple, event=event)` (`qubes/events.py:178-187`, `:233-235`)
     - `Emitter._get_handler_funcs(handlers)` (`qubes/events.py:189-204`, `:236-238`)
  4. When the `admin.Events` client disconnects, `QubesAdminAPI.events` calls `remove_handler(...)` (`qubes/api/admin.py:1385-1393`) -> `Emitter.remove_handler` (`qubes/events.py:129-142`).

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker-controlled input:** A compromised GuiVM or any qube granted `admin.Events` permission controls connection/disconnection frequency (creating a new `QubesMgmtEventsDispatcher` + `QubesDaemonProtocol` + `QubesAdminAPI` per connection) and can pair each session with any triggered event (e.g. via `qubes.FeaturesRequest` or any VM activity). Even on default dom0-GUI systems, any event fired by an untrusted guest while dom0 `admin.Events` clients connect/disconnect multiplies cache entries keyed by each transient `handlers_tuple`.
- **Vulnerable code (`qubes-core-admin/qubes/events.py:129-142`, `178-204`, `226-238`):**
```python
    def remove_handler(self, event, func):
        # pylint: disable=no-member
        self.__handlers__[event].remove(func)
```
```python
    @staticmethod
    @functools.cache
    def _match_event_handlers(handlers_tuple: tuple, event: str) -> tuple:
        handlers = tuple(
            h_func
            for h_name, h_func_set in handlers_tuple
            for h_func in h_func_set
            if fnmatch.fnmatchcase(event, h_name)
        )
        return handlers

    @staticmethod
    @functools.cache
    def _get_handler_funcs(handlers) -> tuple[list, list]:
        sync_funcs = []
        async_funcs = []
        sorted_handlers = sorted(
            handlers,
            key=(lambda handler: hasattr(handler, "ha_bound")),
            reverse=True,
        )
        for func in sorted_handlers:
            if inspect.iscoroutinefunction(func):
                async_funcs.append(func)
            else:
                sync_funcs.append(func)
        return sync_funcs, async_funcs
```
```python
        for i in order:
            handlers_tuple = tuple(
                (h_name, tuple(h_func_set))
                for h_name, h_func_set in i.__handlers__.items()
            )
            if not handlers_tuple:
                continue
```
- **What goes wrong:**
  1. `Emitter.remove_handler` never invalidates `_match_event_handlers` or `_get_handler_funcs`. Because both caches have `maxsize=None` and store `handlers_tuple` / `handlers` (containing strong references to `dispatcher.vm_handler` and `dispatcher.app_handler`) as dictionary keys and return values, every disconnected `QubesMgmtEventsDispatcher`, its `event_filters` closures, its `QubesDaemonProtocol` (`send_event.__self__`), and `QubesAdminAPI` (`self.mgmt`) remain permanently pinned in memory and cannot be garbage collected until `qubesd` exits.
  2. Each distinct set of connected `admin.Events` clients produces a brand-new `handlers_tuple`, causing cache misses and new permanent entries across every event and VM while connected.
  3. `remove_handler` does not delete `self.__handlers__[event]` when its set becomes empty, so `handlers_tuple` becomes `(('*', ()),)` — which is truthy — permanently defeating the `if not handlers_tuple: continue` fast-path (`events.py:231`) and adding empty-match cache entries on subsequent events.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** `admin.Events` is not allowed to `@anyvm` by default; direct cross-boundary exploitation requires a non-dom0 domain granted `admin.Events` (such as `sys-gui` / `sys-gui-gpu` GuiVM or a delegated management qube). On default dom0-GUI systems, the leak still occurs naturally whenever dom0 `admin.Events` clients (`qvm-start-daemon`, `qubes-manager`, tray widgets, `qvm-* --wait` scripts) connect, observe events, and disconnect.
- **Assumptions not yet verified:** Exact retained bytes per disconnected `QubesDaemonProtocol` + `QubesMgmtEventsDispatcher` graph have not been measured dynamically; `QubesDaemonProtocol.connection_lost` clears `self.transport = None`, so the OS socket FD is released, while the Python protocol/API/dispatcher/filter objects and cache entries remain permanently leaked.

### Decisive observation for verification
- In a test against `r44` `qubes.events.Emitter` / `QubesAdminAPI.events`, hold a `weakref.ref(dispatcher)` across a connect -> fire one event -> disconnect cycle, run `gc.collect()`, and inspect `weakref()`, `_match_event_handlers.cache_info().currsize`, `_get_handler_funcs.cache_info().currsize`, and `vm.__handlers__["*"]`.
- **Expected defective observation:** After `remove_handler` and `gc.collect()`, `weakref()` is still alive (not `None`), both `_match_event_handlers` and `_get_handler_funcs` retain entries referencing the removed dispatcher's bound method, and `vm.__handlers__` still contains the empty `'*': set()` entry.
- **Expected post-fix observation:** `weakref()` becomes `None` after disconnect + `gc.collect()`, empty handler keys are deleted from `self.__handlers__`, and dynamic instance handlers are either not cached in process-global unbounded caches or evicted on `remove_handler` with bounded `lru_cache`.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new**. Not covered by `EXP-U5`/`PR#1022` (which only filtered `"features-request"` in `QubesMgmtEventsDispatcher.vm_handler`) or `EXP-U23`.

### Comparison with r43
- **`r43` is NOT affected.** `trees/r43/qubes-core-admin/qubes/events.py:139-175` does not cache `handlers_tuple` or `handlers`, so disconnected `QubesMgmtEventsDispatcher` instances are garbage collected normally.

### Cross-repo variant check
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/events.py:Emitter._get_handler_funcs` and `qubesidx.py query 'unbounded functools.cache lru_cache untrusted input memory exhaustion'`:
  - `qubes-core-admin/qubes/events.py:178` (`Emitter._match_event_handlers`): same defect (covered above and in `LEAD Q44-G-0097-01`).
  - `qubes-core-admin/qubes/api/__init__.py:263` (`AbstractQubesAPI.list_methods`): unbounded `@functools.cache` on `select_method` (primitive `str` key; does not pin per-connection objects, though caches unknown method names forever).
  - `qubes-core-admin/qubes/ext/pci.py:587` (`_cache_get(vm, port_id)`): **sibling strong-reference retention (outside chunk)** — `@functools.lru_cache(maxsize=None)` caches `(vm, port_id) -> PCIDevice/UnknownDevice` until `qubes-close`, pinning deleted `vm` objects if any PCI query ever targeted a VM that is later deleted before `qubesd` exits.
  - `qubes-core-admin/qubes/api/internal.py:68` (`SystemInfoCache`): single-slot cache explicitly invalidated on `domain-add`/`domain-delete`/property events -> clean.

### Confidence
- **High.** The strong-reference cycle through `QubesMgmtEventsDispatcher` -> `handlers_tuple` -> `@functools.cache` on `_match_event_handlers` and `_get_handler_funcs`, together with the absence of cache invalidation or empty-set cleanup in `Emitter.remove_handler`, is directly visible in `qubes/events.py` and `qubes/api/admin.py`. Cross-boundary triggerability requires `admin.Events` policy permission (e.g., GuiVM), while default dom0-GUI systems still suffer steady permanent memory retention on every `admin.Events` client reconnect.
