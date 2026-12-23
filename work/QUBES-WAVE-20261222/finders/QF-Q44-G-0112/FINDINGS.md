# Findings — Chunk Q44-G-0112

## LEAD Q44-G-0112-01 | qubes-core-admin/qubes/ext/supported_features.py:81 | Untrusted qube can inject invalid feature names containing `/`, `:`, or `@` via `qubes.FeaturesRequest` (`supported_rpc` / `supported_features` / `supported_services`), breaking dom0 Admin API enumeration, cloning, and removal

- **Trust boundary:** `guest (any AppVM or DispVM for supported_rpc; StandaloneVM or TemplateVM for supported_features and supported_services) -> dom0 (qubesd, qubes.xml, Admin API tools such as qvm-features and qvm-clone)`.
- **Call chain:**
  1. Default qrexec policy `qubes-core-admin/qubes-rpc-policy/90-default.policy:25` allows any qube to invoke `qubes.FeaturesRequest` targeting `dom0`:
     `qubes.FeaturesRequest   *           @anyvm	        dom0	    allow`
  2. Inside the untrusted qube, any process (including an unprivileged user) can write QubesDB entries under `/features-request/` whose path passes `qubes-core-qubesdb/daemon/db-cmds.c:38-72` (`verify_path()`), which permits `[a-zA-Z0-9._:/@-]` up to 63 bytes — specifically allowing `/`, `:`, and `@` (e.g., `/features-request/supported-rpc.a/b` = `1`, `/features-request/supported-rpc.a:b` = `1`, `/features-request/supported-rpc.a@b` = `1`).
  3. `qubes-core-admin/qubes/api/misc.py:54-80` (`QubesMiscAPI.qubes_features_request`) lists `/features-request/`, validates **only the feature values** against `safe_set = string.ascii_letters + string.digits + "-.,_= "` (lines 69-75), never validates the feature **keys**, fires `features-request`, and calls `self.app.save()`.
  4. `SupportedFeaturesExtension.supported_rpc` (`qubes-core-admin/qubes/ext/supported_features.py:76-106`) has no template check, accepts every key starting with `"supported-rpc."` whose value is `"1"`, and stores it directly in `vm.features[feature] = True` (line 103). Sibling handlers `SupportedFeaturesExtension.supported_features` (`supported_features.py:34-74`, line 69) and `ServicesExtension.supported_services` (`qubes-core-admin/qubes/ext/services.py:224-275`, line 259) have the exact same missing key validation for StandaloneVMs and TemplateVMs.
  5. Later, any dom0 or GUI/management client using the Admin API to inspect, clone, or delete that VM's features hits `AbstractQubesAPI.__init__` (`qubes-core-admin/qubes/api/__init__.py:210-217`), which rejects any argument containing characters outside `string.ascii_letters + string.digits + "-+_."` (and `admin.vm.feature.Remove` / `admin.vm.feature.Set` additionally enforce `_validate_feature_name` at `qubes/api/admin.py:105-115` with `\A[a-zA-Z0-9_.+-]+\Z`), raising `ProtocolError`.

- **Attacker control and vulnerable code:**
  The untrusted qube controls the suffix of `requested_feature` / `requested_service` within QubesDB's allowed path charset `[a-zA-Z0-9._:/@-]` (up to 45 characters after `/features-request/`).

  `qubes-core-admin/qubes/ext/supported_features.py:76-106`:
  ```python
    @qubes.ext.handler("features-request")
    def supported_rpc(self, vm, event, untrusted_features):
        """Handle advertisement of supported rpc services"""
        # pylint: disable=unused-argument

        new_supported_rpc = set()
        for requested_feature in untrusted_features:
            if not requested_feature.startswith("supported-rpc."):
                continue
            if untrusted_features[requested_feature] == "1":
                # only allow to advertise feature as supported, lack of entry
                #  means feature is not supported
                new_supported_rpc.add(requested_feature)
        del untrusted_features
  ...
        for feature in new_supported_rpc.difference(old_supported_rpc):
            vm.features[feature] = True
  ```

  Identical pattern in `qubes-core-admin/qubes/ext/supported_features.py:45-69` (`supported_features`) and `qubes-core-admin/qubes/ext/services.py:235-259` (`supported_services`).

  What goes wrong:
  - `admin.vm.feature.List` (`qubes/api/admin.py:1403-1405`) takes no argument and returns all feature names, including the poisoned key `supported-rpc.a/b` (or `:`, `@`).
  - `qubesadmin.features.Features.items()` / `qvm-features <vm>` iterates over `admin.vm.feature.List` and immediately calls `admin.vm.feature.Get+<key>` (`qubesadmin/features.py:55-68`, `qubesadmin/tools/qvm_features.py:66`). On `r44`, `AbstractQubesAPI.__init__` (`qubes/api/__init__.py:210-217`) rejects `/`, `:`, and `@` with `ProtocolError`, so `qvm-features <vm>` aborts with an error and cannot display *any* features of the qube.
  - `qvm-clone <vm> <new>` (`qubesadmin/app.py:509-522`) iterates `src_vm.features.items()` and copies each feature with `admin.vm.feature.Set`; it fails with `ProtocolError` on `r44` (and `QubesValueError` on `r43` at `qubes/api/admin.py:1180`) unless `--ignore-errors` is passed.
  - A dom0 administrator cannot remove the poisoned feature using `qvm-features -D <vm> 'supported-rpc.a/b'` (`admin.vm.feature.Remove`), because both `AbstractQubesAPI.__init__` (`qubes/api/__init__.py:210-217`) and `_validate_feature_name` (`qubes/api/admin.py:111,1526`) reject `/`, `:`, and `@` with `ProtocolError`. The poisoned feature persists across reboots in `/var/lib/qubes/qubes.xml` unless manually edited in `qubes.xml` or cleared by sending another `qubes.FeaturesRequest` from the VM.
  - For remote Admin API callers (e.g., a GuiVM or management VM using `qrexec-client-vm`), `qrexec-daemon.c:861-879` (`sanitize_name`) rewrites `/`, `:`, and `@` in the service argument to `_`, so the remote caller cannot even address the feature via `Get` or `Remove` on either `r43` or `r44`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Zero non-default configuration needed: `qubes.FeaturesRequest` is allowed from `@anyvm` to `dom0` in `90-default.policy:25`, and any unprivileged user inside a default Linux AppVM or DispVM can write to `/features-request/*` in its own QubesDB and run `qrexec-client-vm dom0 qubes.FeaturesRequest`.
  - Unverified live assumption: whether Qube Manager GUI's Services/Features dialogs or Salt pillar (`qvm_features.py`) also crash or fail to open settings for a qube carrying such a poisoned feature name (needs live/client test).

- **Decisive observation for verification:**
  From an unprivileged user inside an AppVM (for `supported-rpc.bad/name`) and a StandaloneVM/TemplateVM (for `supported-service.bad/name` and `supported-feature.bad/name`), write `/features-request/supported-rpc.bad/name` = `1` to local QubesDB and invoke `qubes.FeaturesRequest` to `dom0`. In `dom0` on `r44`, observe:
  1. `qubes.xml` stores `<feature name="supported-rpc.bad/name">1</feature>`.
  2. `qvm-features <vm>` fails with `ProtocolError: Argument contains characters outside safe set` instead of printing the VM's feature table.
  3. `qvm-features -D <vm> 'supported-rpc.bad/name'` fails with `ProtocolError`, leaving the feature stuck in `qubes.xml`.
  4. `qvm-clone <vm> <clone>` fails when copying features.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **New.** Not reported in any QSB, advisory, `AUDIT:entry-points-2026-12-17`, or open PR (`QubesOS/qubes-core-admin#1022` filters `features-request` from `admin.Events`; `#1023` caps `len(keys) <= 1024` in `misc.py` without validating key characters; `qubes/api/admin.py` added `_validate_feature_name` and `qubes/api/__init__.py` added `_allowed_arg_chars` for `r44`, which is precisely what creates the strict mismatch with unvalidated `qubes.FeaturesRequest` keys).

- **Other tree (`r43`) comparison:**
  - `qubes/ext/supported_features.py` and `qubes/ext/services.py` are identical in `r43`, and `r43` `qubes/api/misc.py:55-68` also omits key-character validation, so untrusted qubes can inject `/`, `:`, `@` feature names into `qubes.xml` on `r43` as well.
  - Impact is **stronger on `r44`**: on `r43`, `AbstractQubesAPI.__init__` (`r43/qubes/api/__init__.py:169`) did not check `_allowed_arg_chars` and `admin.vm.feature.Remove` (`r43/qubes/api/admin.py:1166-1174`) did not call `_validate_feature_name`, so local dom0 `qvm-features <vm>` and `qvm-features -D` still worked on `r43`, whereas `qvm-clone` (which calls `r43` `admin.vm.feature.Set`, checking `\A[a-zA-Z0-9_.-]+\Z` at line 1180) and remote qrexec Admin API callers (`sanitize_name`) already fail on `r43`. On `r44`, local dom0 `qvm-features`, `qvm-features -D`, and `qvm-clone` all break.

- **Cross-repo variant check:**
  - Ran `qubesidx.py similar r44:qubes-core-admin/qubes/ext/supported_features.py:SupportedFeaturesExtension.supported_rpc`, `similar` on `ServicesExtension.supported_services`, and `query "features-request handler untrusted_features sets vm.features without validating key characters or count"`.
  - Checked top hits:
    - `qubes-core-admin/qubes/ext/supported_features.py:SupportedFeaturesExtension.supported_features` (lines 34-74): **same bug** (StandaloneVM/TemplateVM).
    - `qubes-core-admin/qubes/ext/services.py:ServicesExtension.supported_services` (lines 224-275): **same bug** (StandaloneVM/TemplateVM).
    - `qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_features_request` (lines 36-80): **root central entry point** — validates `untrusted_value` against `safe_set` (lines 69-75) but does not validate `untrusted_key` against feature-name rules.
    - `qubes-core-admin/qubes/ext/core_features.py:CoreFeatures.qubes_features_request` (lines 119-165): **sibling variant** on `boot-mode.kernelopts.<name>`, `boot-mode.name.<name>`, and `boot-mode.default-user.<name>` — checks `len(split(".")) == 3` and non-empty `bootmode_name`, so `/` (Wait: `/`, `:`, `@` contain no `.`!) ALSO pass `boot-mode.*` validation for StandaloneVMs/TemplateVMs, injecting `boot-mode.kernelopts.a/b`!
    - `qubes-core-admin/qubes/ext/windows.py:WindowsFeatures.qubes_features_request` (lines 27-64): clean — only accesses hardcoded keys (`"os"`, `"qrexec"`).
    - `qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_notify_tools` (lines 82-124): clean — only reads 5 hardcoded keys.

- **Confidence:** **high** — verified directly by tracing `db-cmds.c:38-72`, `qubes/api/misc.py:54-80`, `qubes/ext/supported_features.py:34-106`, `qubes/ext/services.py:224-275`, `qubes/api/__init__.py:210-217`, `qubes/api/admin.py:105-115,1526,1543`, and `qubesadmin/features.py:42-68`, and confirmed character-set disjunction directly against `r44` source logic.

---

## LEAD Q44-G-0112-02 | qubes-core-admin/qubes/ext/supported_features.py:102 | Unbounded/rotating `supported-rpc.*` (and `supported-service.*`/`supported-feature.*`) advertisements permanently grow dom0 `qubesd` memory via `Emitter._match_event_handlers`'s unbounded `@functools.cache` (bypassing PR #1023's 1024-key cap) and bloat `qubes.xml`

- **Trust boundary:** `guest (any AppVM or DispVM via supported_rpc; StandaloneVM or TemplateVM via supported_services / supported_features) -> dom0 (qubesd process memory and /var/lib/qubes/qubes.xml)`.
- **Call chain:**
  1. `qubes-core-admin/qubes-rpc-policy/90-default.policy:25` allows any qube (`@anyvm`) to call `qubes.FeaturesRequest` on `dom0` repeatedly without rate limiting.
  2. `qubes-core-admin/qubes/api/misc.py:54-80` (`QubesMiscAPI.qubes_features_request`) reads `/features-request/*` from `self.src.untrusted_qdb`, fires `features-request`, and saves `qubes.xml`.
  3. `SupportedFeaturesExtension.supported_rpc` (`qubes-core-admin/qubes/ext/supported_features.py:76-106`) accepts every `supported-rpc.*` key with value `"1"` from **any** VM (including AppVMs and DispVMs) with no count limit, adds new keys (`vm.features[feature] = True`, line 103), and deletes keys omitted from the latest request (`del vm.features[feature]`, line 106). Sibling handlers `ServicesExtension.supported_services` (`qubes/ext/services.py:224-275`, lines 259, 269) and `SupportedFeaturesExtension.supported_features` (`supported_features.py:34-74`, lines 69, 74) perform the same unbounded add/delete loop for StandaloneVMs and TemplateVMs.
  4. Each `vm.features[feature] = True` (`qubes/features.py:71-95`) fires two distinct event names carrying the untrusted key: `domain-feature-pre-set:<feature>` and `domain-feature-set:<feature>`. Each `del vm.features[feature]` (`qubes/features.py:55-57`) fires two more distinct event names: `domain-feature-pre-delete:<feature>` and `domain-feature-delete:<feature>`.
  5. On `r44`, `Emitter._get_event_funcs` (`qubes/events.py:226-235`) iterates through every class in `vm.__class__.__mro__` that has `__handlers__` (plus `self` when `self.__handlers__` is non-empty, e.g. with an `admin.Events` listener) and calls `Emitter._match_event_handlers(handlers_tuple=handlers_tuple, event=event)`.
  6. `Emitter._match_event_handlers` (`qubes/events.py:178-188`) is a `@staticmethod` decorated with `@functools.cache` (`maxsize=None` — unbounded). Every distinct `event` string permanently inserts `(handlers_tuple, event) -> matched_handlers` into a single process-wide dictionary inside dom0 `qubesd`.

- **Attacker control and vulnerable code:**
  An unprivileged process inside any running AppVM or DispVM controls the set of `/features-request/supported-rpc.<arbitrary>` keys in its own QubesDB and can rotate them across repeated `qubes.FeaturesRequest` calls (e.g., 1,000 fresh keys per call — remaining strictly below the 1,024-entry cap proposed in open PR `QubesOS/qubes-core-admin#1023`, and deleting the previous batch on every call so `vm.features` and `qubes.xml` stay small while the cache grows without bound).

  `qubes-core-admin/qubes/ext/supported_features.py:96-106`:
  ```python
        old_supported_rpc = set(
            feat
            for feat in vm.features
            if feat.startswith("supported-rpc.") and vm.features[feat]
        )

        for feature in new_supported_rpc.difference(old_supported_rpc):
            vm.features[feature] = True

        for feature in old_supported_rpc.difference(new_supported_rpc):
            del vm.features[feature]
  ```

  Paired with `qubes-core-admin/qubes/events.py:178-188` (`r44`):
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

  What goes wrong:
  - **Path A (NEW, `r44`-specific, bypasses PR #1023):** Every unique rotated `supported-rpc.<id>` key adds 4 unique event strings (`pre-set`, `set`, `pre-delete`, `delete`) × `N` MRO/instance handler tables (typically 4–6 levels on an `AppVM`: `AppVM`, `QubesVM`, `LocalVM`, `BaseVM`, `PropertyHolder`, and `self` when `admin.Events` listeners like `qvm-start-daemon` / `qui-*` are attached) = ~16–24 permanent cache entries per rotated key in `Emitter._match_event_handlers`. Even with PR #1023 applied (1024 keys/request), rotating 1000 keys per second inserts ~16,000–24,000 permanent dict entries + string keys + tuple values per second into dom0 `qubesd` RAM (~3–5 MB/s). Because `Emitter.close()` (`qubes/events.py:111-115`) is only called when a VM object is closed/removed (not while the attacker qube stays running), `qubesd` RSS grows monotonically until dom0 exhausts memory or the OOM killer terminates `qubesd` (breaking management of all qubes on the system). Note also that `supported_services` (`services.py:224-275`) and `supported_features` (`supported_features.py:34-74`) provide the same trigger for StandaloneVMs and TemplateVMs.
  - **Path B (already reported in open PR #1023, still unfixed in `r44` and `r43`):** Without a per-request/per-VM cap, a single `qubes.FeaturesRequest` with tens of thousands of `supported-rpc.*` keys stalls `qubesd`'s asyncio event loop for tens of seconds and permanently bloats `/var/lib/qubes/qubes.xml` by megabytes.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Zero non-default configuration needed: any default AppVM or DispVM can execute `qubes.FeaturesRequest` to `dom0` (`90-default.policy:25`) as an unprivileged user.
  - Verified offline directly against `r44`'s `qubes.events.Emitter` and `qubes.features.Features`: 5 rounds of 100 rotating `supported-rpc.*` keys kept `len(vm.features) == 100` while `Emitter._match_event_handlers.cache_info()` grew monotonically to `currsize=1800, maxsize=None` (with a single-class dummy emitter; real `AppVM` has multiple handler-bearing MRO classes plus instance handlers, multiplying entries by 4–6×).
  - Unverified live assumption: exact wall-clock throughput (calls/sec) of `qubes.FeaturesRequest` including `self.app.save()` on a live `r44` dom0 (each `app.save()` writes `qubes.xml`, which throttles call rate, though batching 1,000 rotating keys per `qubes.FeaturesRequest` multiplies cache entries by ~20,000 per single `app.save()` call, so even 1 call/sec leaks tens of thousands of cache entries/sec).

- **Decisive observation for verification:**
  On an `r44` dom0 (with or without PR #1023's 1024-key limit), record `qubesd` RSS and `Emitter._match_event_handlers.cache_info().currsize`. From an unprivileged user in a default AppVM, run a loop that writes 500 fresh `/features-request/supported-rpc.r<round>.k<i>=1` keys, removes the previous round's keys from `/features-request/`, and calls `qrexec-client-vm dom0 qubes.FeaturesRequest`. Observe:
  1. `len(vm.features)` and `qubes.xml` size remain bounded (500 keys).
  2. `Emitter._match_event_handlers.cache_info().currsize` increases linearly by thousands of entries on every iteration with zero eviction (`maxsize=None`).
  3. `qubesd` RSS grows monotonically with each iteration without being reclaimed after the call finishes.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **Path B (single-call stall & `qubes.xml` bloat):** Already reported in open PR `QubesOS/qubes-core-admin#1023` (`Limit the number of features in qubes.FeaturesRequest [bug:low]`), unmerged in `r44` and `r43`.
  - **Path A (rotating-key dom0 `qubesd` OOM via `r44` `Emitter._match_event_handlers` unbounded `@functools.cache`):** **New** — not present in `history.tsv`, `ref/tracker/`, or PR #1023 (and specifically **bypasses** PR #1023's 1024-key-per-request limit because each request stays under 1024 keys while rotating names).

- **Other tree (`r43`) comparison:**
  - `qubes/ext/supported_features.py` and `qubes/ext/services.py` are identical in `r43`.
  - Path B (unbounded single-request count / `qubes.xml` bloat) affects **both `r43` and `r44`**.
  - Path A (unbounded `@functools.cache` leak in `Emitter._match_event_handlers`) affects **`r44` only** — `r43/qubes/events.py:160-175` computes handler matching dynamically without `@functools.cache`.

- **Cross-repo variant check:**
  - Ran `qubesidx.py similar` on `SupportedFeaturesExtension.supported_rpc` and `ServicesExtension.supported_services`, and `qubesidx.py query "unbounded functools cache event handler memory exhaustion dom0 qubesd"`.
  - Checked hits:
    - `qubes-core-admin/qubes/ext/supported_features.py:SupportedFeaturesExtension.supported_features` (lines 34-74): **same bug** for StandaloneVMs/TemplateVMs.
    - `qubes-core-admin/qubes/ext/services.py:ServicesExtension.supported_services` (lines 224-275): **same bug** for StandaloneVMs/TemplateVMs.
    - `qubes-core-admin/qubes/ext/core_features.py:CoreFeatures.qubes_features_request` (lines 119-175): **sibling variant for Path A** — although capped at `<= 64` boot modes per call (`len(new_bootmode_info) <= 64`, line 170), rotating 64 `boot-mode.kernelopts.<nonce>` keys per call from a StandaloneVM/TemplateVM still leaks 4×64×(#MRO) entries per call into `Emitter._match_event_handlers`!
    - `qubes-core-admin/qubes/events.py:Emitter._match_event_handlers` (line 178-188): **root cache sink** — replacing `@functools.cache` with `@functools.lru_cache(maxsize=...)` (or caching only static/prefix-stripped event patterns) fixes the leak for all dynamic `domain-feature-*:<key>` events across extensions.
    - `qubes-core-admin/qubes/api/internal.py:SystemInfoCache` (lines 68-108): clean — stores a single invalidated snapshot, not keyed by untrusted strings.

- **Confidence:** **high** — verified directly in `r44` source (`supported_features.py:76-106`, `services.py:224-275`, `features.py:54-95`, `events.py:178-235`) and demonstrated monotonically growing `CacheInfo(maxsize=None, currsize=1800)` offline on the real `r44` `Emitter` + `Features` classes.
