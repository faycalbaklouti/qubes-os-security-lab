# Findings — Chunk Q44-G-0107

## LEAD Q44-G-0107-01 | qubes-core-admin/qubes/api/misc.py:56 | Unvalidated QubesDB feature keys in qubes.FeaturesRequest allow any qube to poison dom0 vm.features with /, :, @ and break Admin API management

- **Trust boundary & call chain**:
  - `guest -> dom0` (any untrusted AppVM, DispVM, TemplateVM, or StandaloneVM attacking dom0 `qubesd` and Admin API management tools).
  - Guest writes QubesDB path `/features-request/supported-rpc.<name>` containing `/`, `:`, or `@` with value `"1"` -> accepted by `qubesdb-daemon` `verify_hdr()` -> `verify_path()` (`qubes-core-qubesdb/daemon/db-cmds.c:38-72`, lines 61-64) and stored by `handle_write()` (`qubes-core-qubesdb/daemon/db-cmds.c:405-450`).
  - Guest invokes `qubes.FeaturesRequest` (`qubes-core-admin/qubes-rpc-policy/90-default.policy:25`: `qubes.FeaturesRequest * @anyvm dom0 allow`) -> `/etc/qubes-rpc/qubes.FeaturesRequest:3-4` -> `qubesd-query -c /var/run/qubesd.misc.sock` -> `QubesMiscAPI.qubes_features_request()` (`qubes-core-admin/qubes/api/misc.py:36-80`).
  - `misc.py:77` fires `features-request` -> `SupportedFeaturesExtension.supported_rpc()` (`qubes-core-admin/qubes/ext/supported_features.py:76-106`, which runs for all VM classes including AppVMs and DispVMs) -> `vm.features[feature] = True` (`qubes-core-admin/qubes/features.py:59-95`) -> `self.app.save()` (`misc.py:79`) persists it in `/var/lib/qubes/qubes.xml`.
  - For TemplateVMs and StandaloneVMs, `SupportedFeaturesExtension.supported_features()` (`supported_features.py:34-74`), `ServicesExtension.supported_services()` (`services.py:224-275`), and `CoreFeatures.qubes_features_request()` (`core_features.py:123-165` for `boot-mode.{kernelopts,name,default-user}.*`) likewise store unvalidated key names containing `/`, `:`, or `@`.

- **Attacker control, vulnerable code, and failure mode**:
  - The attacker controls both the QubesDB key suffix (up to 45 characters from `[a-zA-Z0-9-_/.:@]`, including `/`, `:`, `@`) and value under `/features-request/`.
  - Vulnerable code (`qubes-core-admin/qubes/api/misc.py:56-79`):
    ```python
        keys = self.src.untrusted_qdb.list(prefix)
        try:
            untrusted_features = {
                key[len(prefix) :]: self.src.untrusted_qdb.read(key).decode(
                    "ascii", errors="strict"
                )
                for key in keys
            }
        except UnicodeDecodeError:
            raise qubes.exc.ProtocolError(
                "Feature value contains non-ASCII characters"
            )

        safe_set = string.ascii_letters + string.digits + "-.,_= "
        for untrusted_key in untrusted_features:
            untrusted_value = untrusted_features[untrusted_key]
            self.enforce(
                all((c in safe_set) for c in untrusted_value),
                reason="Value outside safe set: " + safe_set,
            )

        await self.src.fire_event_async(
            "features-request", untrusted_features=untrusted_features
        )
        self.app.save()
    ```
  - `misc.py` validates `untrusted_value` against `safe_set`, but **never validates `untrusted_key`**, nor does `qubes/ext/supported_features.py:76-106` or `qubes/features.py:59-95`.
  - Meanwhile, `AbstractQubesAPI.__init__` (`qubes-core-admin/qubes/api/__init__.py:209-215`) restricts every API `arg` to `_allowed_arg_chars = string.ascii_letters + string.digits + "-+_."`, and `_validate_feature_name()` (`qubes-core-admin/qubes/api/admin.py:105-114`, called by `admin.vm.feature.Remove` at `:1526` and `admin.vm.feature.Set` at `:1543`) restricts feature names to `\A[a-zA-Z0-9_.+-]+\Z`. Neither allows `/`, `:`, or `@`.
  - However, `admin.vm.feature.List` (`qubes/api/admin.py:1403-1405`) returns all stored `vm.features.keys()` verbatim, including the poisoned key.
  - As a result, every Admin API client that enumerates `vm.features` (`qvm-features <vm>` in `qubesadmin/tools/qvm_features.py:67`, `qvm-clone` in `qubesadmin/app.py:509`, `qubesadmin/backup/restore.py:2143`, and dom0 Salt modules `ext_module_qvm.py:1327,1541` and `qvm_features.py:29`) fetches the key via `admin.vm.feature.List` and immediately crashes with `ProtocolError: Argument contains characters outside safe set` when calling `admin.vm.feature.Get+<poisoned_key>`.
  - Worse, an administrator **cannot remove** the poisoned feature using `qvm-features --unset` or `admin.vm.feature.Remove`, because both `AbstractQubesAPI.__init__` and `_validate_feature_name` reject `/`, `:`, and `@` with `ProtocolError`. Once saved to `qubes.xml`, the denial of management persists across reboots (until `qubes.xml` is manually edited or the guest sends a replacement `supported-rpc.*` list).

- **Preconditions & unverified assumptions**:
  - Default Qubes OS configuration only: `90-default.policy:25` allows `@anyvm -> dom0` for `qubes.FeaturesRequest`. No opt-in features or elevated privileges required.
  - Unverified assumption: `qubes-core-admin-client` is not in `/srv/lanes/qubeswave/trees/r44`; client call sites (`qubesadmin/features.py`, `qvm_features.py`, `app.py`, `backup/restore.py`) were inspected in the shipped Qubes 4.3/4.4 packages under `/srv/lanes/qubeswave/ref/tracker/work/EXP-U7/shipped/`.

- **Decisive verification observation**:
  - In a unit test or live VM, write `/features-request/supported-rpc.test/bad` (or `supported-rpc.test:bad` / `supported-rpc.test@bad`) with value `1` in an AppVM's QubesDB and invoke `qubes.FeaturesRequest`.
  - Observe that `qubes.FeaturesRequest` succeeds and `admin.vm.feature.List` includes `supported-rpc.test/bad`, while subsequent `admin.vm.feature.Get+supported-rpc.test/bad`, `admin.vm.feature.Remove+supported-rpc.test/bad`, `qvm-features <vm>`, and `qvm-clone <vm>` all fail with `ProtocolError`. After adding key validation in `misc.py` (matching `_validate_feature_name` or rejecting illegal feature names), `qubes.FeaturesRequest` should reject the request with `ProtocolError` and store no illegal key.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. **New**.
  - `QubesOS/qubes-core-admin#1023` (`EXP-U7`) only adds a key-count limit (`MAX_FEATURES_REQUEST = 1024`) to `misc.py` and explicitly did not notice missing key character validation (`work/EXP-U7/covered-clean.md:24`). `work/ENTRY-ADMINAPI-20261217/FINDINGS.md:87` only noted `+` in `_validate_feature_name`.

- **r43 tree check**:
  - Same vulnerability is present in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/api/misc.py:51-69` (and `r43/qubes-core-admin/qubes/api/admin.py` is even stricter on feature names, also excluding `+` alongside `/`, `:`, `@`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_features_request` hits checked:
    - `qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_notify_tools` (82-124): safe (uses fixed 5-key allowlist `expected_features`).
    - `qubes-core-admin/qubes/ext/core_features.py:CoreFeatures.qubes_features_request` (31-235): **affected downstream** (`boot-mode.{kernelopts,name,default-user}.*` at lines 123-165 checks only `split(".")` length 3, allowing `/`, `:`, `@` in `bootmode_name` from TemplateVM/StandaloneVM).
    - `qubes-core-admin/qubes/ext/supported_features.py:SupportedFeaturesExtension.supported_features` (34-74) and `supported_rpc` (76-106): **affected downstream** (neither validates key characters; `supported_rpc` accepts requests from `@anyvm`).
    - `qubes-core-admin/qubes/ext/services.py:ServicesExtension.supported_services` (224-275): **affected downstream** (no key character check for `supported-service.*` from TemplateVM/StandaloneVM).
    - `qubes-core-admin/qubes/ext/windows.py:WindowsFeatures.qubes_features_request` (27-64): safe (checks only fixed keys `"os"` and `"qrexec"`).
  - `qubesidx.py query --tree r44 "untrusted_qdb list read features-request validate feature key name"` hits checked: returned the same `misc.py`, `core_features.py`, `supported_features.py`, `admin.py` (`vm_feature_get`), and guest-side `qvm-features-request` (client-side only, untrusted); no other dom0 endpoint imports untrusted QubesDB keys directly into `vm.features`.

- **Confidence**: `high` — every link in the chain (`verify_path` in `db-cmds.c`, missing key check in `misc.py`, unconditional storage in `supported_features.py`/`features.py`, and `ProtocolError` rejection in `qubes/api/__init__.py` and `admin.py`) is directly confirmed in source.

---

## LEAD Q44-G-0107-02 | qubes-core-admin/qubes/api/misc.py:79 | Unconditional synchronous app.save() in @anyvm misc API endpoints allows any qube to stall qubesd and saturate dom0 disk I/O

- **Trust boundary & call chain**:
  - `guest -> dom0` (any untrusted AppVM, DispVM, TemplateVM, or StandaloneVM attacking dom0 `qubesd` availability for all other qubes and dom0 storage I/O).
  - Under default policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy:25,28,45`), `@anyvm` is allowed to invoke `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates` on `dom0` without prompt or rate limit.
  - `/etc/qubes-rpc/qubes.FeaturesRequest:3-4` -> `QubesMiscAPI.qubes_features_request()` (`qubes-core-admin/qubes/api/misc.py:36-80`) -> `self.app.save()` (`misc.py:79`).
  - `/etc/qubes-rpc/qubes.NotifyTools:3-4` -> `QubesMiscAPI.qubes_notify_tools()` (`qubes-core-admin/qubes/api/misc.py:82-124`) -> `self.app.save()` (`misc.py:124`).
  - `/etc/qubes-rpc/qubes.NotifyUpdates:3-4` -> `QubesMiscAPI.qubes_notify_updates()` (`qubes-core-admin/qubes/api/misc.py:126-175`) -> `self._feature_of_update()` -> `self.app.save()` (`misc.py:162,175`).
  - `Qubes.save()` (`qubes-core-admin/qubes/app.py:1533-1574`) -> `qubes.utils.replace_file()` (`qubes-core-admin/qubes/utils.py:225-264`), which synchronously serializes all domains to XML (`lxml`), calls blocking `os.fsync(tmp.fileno())` (`utils.py:244`), renames `/var/lib/qubes/qubes.xml`, and calls a second blocking `fsync_path(dst_dir)` (`utils.py:261`) on `qubesd`'s single-threaded asyncio event loop.

- **Attacker control, vulnerable code, and failure mode**:
  - The attacker controls invocation rate and concurrency of all three `@anyvm -> dom0` RPCs (even with zero QubesDB entries in `/features-request/` or `/qubes-tools/`, or payload `b"1"` to `qubes.NotifyUpdates`).
  - Vulnerable code (`qubes-core-admin/qubes/api/misc.py:77-79`, `121-124`, `160-175`):
    ```python
        await self.src.fire_event_async(
            "features-request", untrusted_features=untrusted_features
        )
        self.app.save()
    ```
    ```python
        await self.src.fire_event_async(
            "features-request", untrusted_features=untrusted_features
        )
        self.app.save()
    ```
    ```python
        if self.src.updateable:
            # Just trust information from VM itself
            self._feature_of_update(self.src, bool(update_count))
            self.app.save()
        elif updateable_template is not None:
            ...
            if update_count > 0:
                if self.src.storage.outdated_volumes:
                    return
                self._feature_of_update(updateable_template, bool(update_count))
                self.app.save()
    ```
  - `qubes_features_request` and `qubes_notify_tools` call `self.app.save()` unconditionally even when `untrusted_features` is empty and no extension modified any feature (including every call from template-based AppVMs/DispVMs where extensions return immediately). `qubes_notify_updates` unconditionally updates `last-updates-check` (to the current second) and calls `self.app.save()` on every `b"1"` call from any non-outdated AppVM/DispVM while its template is halted (or any `0`/`1` call from a StandaloneVM/TemplateVM).
  - Because `qubesd` executes `self.app.save()` synchronously on its single asyncio event loop with full XML serialization and two `fsync()` calls per RPC, a single compromised qube sending back-to-back empty `qubes.FeaturesRequest` / `qubes.NotifyTools` calls (completely bypassing `QubesOS/qubes-core-admin#1023`'s entry-count cap) or `qubes.NotifyUpdates` calls stalls `qubesd` for all other qubes (`internal.GetSystemInfo` for qrexec policy evaluation, VM start/stop, Admin API calls) and hammers dom0 disk I/O.

- **Preconditions & unverified assumptions**:
  - Default Qubes OS policy (`90-default.policy:25,28,45`); any running AppVM or DispVM suffices.
  - Unverified assumption: exact `qubesd` event-loop latency per `self.app.save()` depends on live dom0 storage latency (LUKS + LVM/ext4 `fsync` overhead) and `qubes.xml` size, which cannot be measured in a source-only review.

- **Decisive verification observation**:
  - Measure `qubesd` response latency for an unrelated qube (or `qvm-ls` / `internal.GetSystemInfo` in dom0) and count `qubes.xml` rewrites/fsyncs while a single untrusted AppVM repeatedly calls `qubes.NotifyTools` or empty `qubes.FeaturesRequest`.
  - Observe continuous `qubes.xml` rewrites and elevated/stalled `qubesd` response latency despite zero feature changes; after skipping `self.app.save()` when no state changed (and throttling/coalescing `last-updates-check` saves), empty/no-op calls should produce zero `qubes.xml` writes.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. **New** as a distinct defect from `QubesOS/qubes-core-admin#1023` (`EXP-U7`), which caps QubesDB key count in `qubes.FeaturesRequest` at `1024` but does not eliminate unconditional `self.app.save()` on empty `qubes.FeaturesRequest`, empty `qubes.NotifyTools`, or repeated `qubes.NotifyUpdates`.

- **r43 tree check**:
  - Identical unconditional `self.app.save()` calls exist in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/api/misc.py:69,103,131,144`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_notify_tools` and `qubes_notify_updates` hits checked: `qubes_features_request` (same issue, included here), `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_feature_set` (1534-1561, restricted to Admin API authorized callers, not `@anyvm`).
  - `qubesidx.py query --tree r44 "qubesd api handler calls self.app.save unconditionally from guest vm"` hits checked: `qubes/app.py:Qubes.save` (1533-1574) and `qubes/vm/appvm.py:apply_deferred_template` (79-100, dom0-triggered on VM start/shutdown); no other `@anyvm -> dom0` RPC in `qubes/api/` calls `self.app.save()`.

- **Confidence**: `medium` — the synchronous double-`fsync` path on `qubesd`'s single event loop from `@anyvm` is 100% source-verified, rated `medium` because real-world stall severity depends on live dom0 storage latency and qrexec dispatch rate.

---

## LEAD Q44-G-0107-03 | qubes-core-admin/qubes/api/internal.py:103 | SystemInfoCache does not invalidate on property-reset:default_guivm, leaving stale guivm routing for qrexec ask prompts

- **Trust boundary & call chain**:
  - `GuiVM -> dom0 / AppVM` (opt-in `sys-gui` configuration after an administrator resets global `default_guivm` back to `dom0`).
  - `Qubes.default_guivm` defaults to `dom0` (`qubes-core-admin/qubes/app.py:1162-1168`); `QubesVM.guivm` defaults to `lambda self: self.app.default_guivm` (`qubes-core-admin/qubes/vm/qubesvm.py:824-828`).
  - Admin resets `default_guivm` (`qubes-prefs -D default_guivm` -> `admin.property.Reset+default_guivm` -> `del app.default_guivm`) -> `property.__delete__` (`qubes-core-admin/qubes/__init__.py:310-340`) fires only `"property-reset:default_guivm"` (and deprecated `"property-del:default_guivm"`), **not** `"property-set:default_guivm"`.
  - `GUI.on_property_set_default_guivm()` (`qubes-core-admin/qubes/ext/gui.py:132-143`) listens only to `"property-set:default_guivm"`, so it does **not** fan out `property-set:guivm`/`property-reset:guivm` to VMs inheriting `default_guivm`.
  - `SystemInfoCache.register_events()` (`qubes-core-admin/qubes/api/internal.py:103-108`) listens only to `"domain-add"` and `"domain-delete"` on `app`, so `SystemInfoCache.cache` is never invalidated.
  - Subsequent `internal.GetSystemInfo` (`internal.py:180-188`) returns stale `"guivm": "sys-gui"` to `qrexec-policy-exec`, which delegates qrexec `ask` prompts and allow/deny notifications to `system_info["domains"][source]["guivm"]` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:64,132-149,404-415`).

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised `sys-gui` that an administrator has just decommissioned as `default_guivm` via `qubes-prefs -D default_guivm` retains control over qrexec `ask` authorization dialogs (and receives policy notifications) for all qubes using the default `guivm`, until an unrelated cached VM event invalidates `SystemInfoCache.cache` (and note `ext/gui.py` also leaves `guivm-sys-gui` tags stale).
  - Vulnerable code (`qubes-core-admin/qubes/api/internal.py:103-108`, paired with `qubes-core-admin/qubes/ext/gui.py:132-143`):
    ```python
    @classmethod
    def register_events(cls, app):
        app.add_handler("domain-add", cls.on_domain_add)
        app.add_handler("domain-delete", cls.on_domain_delete)
        for vm in app.domains:
            cls.register_events_vm(vm)
    ```
    Compare with `Qubes.on_property_set_default_dispvm` (`qubes/app.py:2070-2071`), which handles both `"property-set:default_dispvm"` and `"property-reset:default_dispvm"`.

- **Preconditions & unverified assumptions**:
  - Requires opt-in GUI domain (`default_guivm` previously set to `sys-gui`), `SystemInfoCache.cache` already populated, and the administrator resetting `default_guivm` via `qubes-prefs -D default_guivm` (rather than explicitly running `qubes-prefs default_guivm dom0` or deleting the `sys-gui` VM, which fires `domain-delete`).
  - Stale cache persists only until any VM event in `SystemInfoCache.vm_events` or `domain-add`/`domain-delete` fires (though `guivm-sys-gui` tags remain stale permanently in `ext/gui.py` even after cache invalidation!).

- **Decisive verification observation**:
  - Set `app.default_guivm = sys_gui`, call `internal.GetSystemInfo` to populate `SystemInfoCache.cache`, then execute `del app.default_guivm` (`admin.property.Reset+default_guivm`) and call `internal.GetSystemInfo` again.
  - Observe that `domains[appvm]["guivm"]` still equals `"sys-gui"` instead of `"dom0"` (and `guivm-sys-gui` remains in `domains[appvm]["tags"]`). After subscribing to `property-reset:default_guivm` in both `ext/gui.py:132` (fanning out `property-reset:guivm` / updating tags) and `SystemInfoCache.register_events`/`unregister_events`, `internal.GetSystemInfo` immediately returns `"guivm": "dom0"` and updated tags.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`ADV:84`, `ADV:89`, `ADV:92`, `QubesOS/qubes-core-admin#1014`). **New** — none cover `property-reset:default_guivm` failing to invalidate `SystemInfoCache` or `guivm-*` tags.

- **r43 tree check**:
  - Identical code in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/api/internal.py:104-109` and `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/ext/gui.py:181-182`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/internal.py:SystemInfoCache.register_events` hits checked: `unregister_events` (96-101, mirrors `register_events`), `QubesMgmtEventsDispatcher.on_domain_add` (96-98, subscribes to `"*"`), `Qubes.register_event_handlers` (1898-1928).
  - `qubesidx.py query --tree r44 "property-reset default_guivm SystemInfoCache event handler invalidate cache"` hits checked:
    - `qubes-core-admin/qubes/ext/gui.py:132` (`GUI.on_property_set_default_guivm`): **root fan-out omission** (handles only `property-set:default_guivm`, not `property-reset:default_guivm`).
    - Sibling check in `qubes-core-admin/qubes/ext/audio.py:147` (`Audio.on_property_set_default_audiovm`): **same omission** — handles only `"property-set:default_audiovm"`, missing `"property-reset:default_audiovm"`, leaving stale `audiovm-*` tags in `vm.tags` and `SystemInfoCache`.

- **Confidence**: `medium` — the stale cache and prompt-routing chain are fully source-verified, rated `medium` because it requires an opt-in `sys-gui` setup plus `qubes-prefs -D default_guivm`, and the primary event fan-out bug sits outside this chunk in `qubes/ext/gui.py:132`.

---

## LEAD Q44-G-0107-04 | qubes-core-admin/qubes/api/internal.py:346 | Timed-out qubes.SuspendPreAll and qubes.SuspendPostAll qrexec-client subprocesses are never terminated, leaking dom0 processes and vchan client slots

- **Trust boundary & call chain**:
  - `guest -> dom0` (any running untrusted qube with `qrexec` enabled attacking dom0 process/FD/vchan-slot resources during host suspend/resume cycles).
  - Dom0 suspend/resume hook (`qubes-suspend.service` -> `52qubes-pause-vms`) invokes `internal.SuspendPre` and `internal.SuspendPost` over `/var/run/qubesd.internal.sock`.
  - `QubesInternalAPI.suspend_pre()` (`qubes-core-admin/qubes/api/internal.py:293-383`, lines 331-359) spawns `proc = await vm.run_service("qubes.SuspendPreAll", user="root", ...)` (`qubes-core-admin/qubes/vm/qubesvm.py:2250-2325`, creating a dom0 `qrexec-client` subprocess) and waits with `asyncio.wait_for(p.wait(), qubes.config.suspend_timeout)`.
  - `QubesInternalAPI.suspend_post()` (`qubes-core-admin/qubes/api/internal.py:385-470`, lines 434-462) does the identical wait for `qubes.SuspendPostAll`.

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised guest controls `/etc/qubes-rpc/qubes.SuspendPreAll` and `/etc/qubes-rpc/qubes.SuspendPostAll` inside the guest and can make them hang indefinitely instead of exiting.
  - Vulnerable code (`qubes-core-admin/qubes/api/internal.py:346-359`; identical pattern at `internal.py:450-462`):
    ```python
        if processes:
            done, _ = await asyncio.wait(
                [
                    asyncio.create_task(
                        asyncio.wait_for(p.wait(), qubes.config.suspend_timeout)
                    )
                    for p in processes
                ]
            )
            for task in done:
                try:
                    task.result()
                except asyncio.TimeoutError:
                    self.app.log.warning(
                        "some qube timed out after %d seconds on %s call",
                        qubes.config.suspend_timeout,
                        "qubes.SuspendPreAll",
                    )
    ```
  - When `qubes.config.suspend_timeout` (default 60 s) elapses, `asyncio.wait_for(p.wait(), ...)` cancels only the `p.wait()` coroutine and raises `asyncio.TimeoutError`. Neither `suspend_pre` nor `suspend_post` calls `p.terminate()`/`p.kill()` or reaps `p`.
  - Every host suspend/resume cycle leaks up to two live dom0 `qrexec-client` processes (plus two more from the sibling leak in `QubesVM.suspend`/`QubesVM.resume` below), holding dom0 PIDs, pipes/FDs, and `qrexec-daemon` client/vchan slots until the guest closes them or shuts down.

- **Preconditions & unverified assumptions**:
  - Default Qubes OS configuration with any running untrusted qube (with `qrexec` enabled) and user/system triggering host suspend/resume cycles.
  - Does not immediately exhaust dom0 resources in a single suspend cycle; impact accumulates across repeated host suspend/resume cycles.

- **Decisive verification observation**:
  - Mock or configure a guest's `qubes.SuspendPreAll` / `qubes.SuspendPostAll` to sleep longer than `qubes.config.suspend_timeout` (set low in test), invoke `internal.SuspendPre` and `internal.SuspendPost`, and inspect `proc.returncode` / dom0 `qrexec-client` process table after the calls return.
  - Observe that the `qrexec-client` child processes remain alive (`returncode is None`) after `suspend_pre` and `suspend_post` finish; after calling `p.terminate()`/`p.kill()` and `await p.wait()` in the `TimeoutError` handler, no child process survives past timeout.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. **New** — tracker previously documented unawaited `remove_preload_excess(0)` in `suspend_pre` (`04-cross-software-interactions.md:364`), `52qubes-pause-vms` `tr` exit masking (`03-gpt62-astra-cross-component-invariants.md:248`), and `#1036` (firewall expiry on resume), but did not report unkilled `qrexec-client` subprocesses on timeout.

- **r43 tree check**:
  - Identical vulnerable code exists in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/api/internal.py:319-336` and `417-434`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/internal.py:QubesInternalAPI.suspend_pre` and `suspend_post` hits checked:
    - `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.suspend` (2154-2170) and `QubesVM.resume` (2212-2230): **confirmed sibling variant** — both wrap `self.run_service_for_stdio("qubes.SuspendPre"/"qubes.SuspendPost", ...)` in `asyncio.wait_for(..., qubes.config.suspend_timeout)`, and `run_service_for_stdio()` (`qubesvm.py:2346-2350`) awaits `p.communicate()` with no `CancelledError` cleanup to terminate `p`, leaking `qrexec-client` processes on timeout there as well.
  - `qubesidx.py query --tree r44 "asyncio.wait_for process wait suspend_timeout without terminating subprocess"` hits checked: `qubes/utils.py:run_program` (335-343, no timeout), `qubes/backup.py:Backup._monitor_process` (790-808, explicitly handles cancellation/termination), `qubes/vm/dispvm.py:DispVM.wait_operational_preload` (648-694, uses `run_service_for_stdio` under timeout, shares the `run_service_for_stdio` sibling behavior).

- **Confidence**: `low` — the subprocess leak on timeout is 100% source-verified, rated `low` because exploiting it for resource exhaustion requires many host suspend/resume cycles triggered by the user.

---

## LEAD Q44-G-0107-05 | qubes-core-admin/qubes/api/misc.py:59 | QubesDB list/read TOCTOU in qubes.FeaturesRequest triggers unhandled NoneType AttributeError in qubesd

- **Trust boundary & call chain**:
  - `guest -> dom0` (any untrusted qube under default policy `qubes-core-admin/qubes-rpc-policy/90-default.policy:25`: `qubes.FeaturesRequest * @anyvm dom0 allow`).
  - Guest writes keys under `/features-request/` in its QubesDB, invokes `qubes.FeaturesRequest`, and concurrently sends `QDB_CMD_RM` over vchan to delete those keys while `QubesMiscAPI.qubes_features_request()` (`qubes-core-admin/qubes/api/misc.py:36-80`) runs.
  - `misc.py:56` calls `self.src.untrusted_qdb.list("/features-request/")`, then `misc.py:59` calls `self.src.untrusted_qdb.read(key).decode("ascii", errors="strict")`.
  - When a key was removed between `list()` and `read()`, `qdbpy_read()` (`qubes-core-qubesdb/python/qubesdb.c:100-113`) returns `None` (`errno == ENOENT`).

- **Attacker control, vulnerable code, and failure mode**:
  - The attacker fully controls concurrent writes and deletes in its own QubesDB `/features-request/` subtree over vchan while `qubesd` iterates `keys` synchronously.
  - Vulnerable code (`qubes-core-admin/qubes/api/misc.py:56-66`):
    ```python
        keys = self.src.untrusted_qdb.list(prefix)
        try:
            untrusted_features = {
                key[len(prefix) :]: self.src.untrusted_qdb.read(key).decode(
                    "ascii", errors="strict"
                )
                for key in keys
            }
        except UnicodeDecodeError:
            raise qubes.exc.ProtocolError(
                "Feature value contains non-ASCII characters"
            )
    ```
  - Calling `.decode(...)` on `None` raises an unhandled `AttributeError: 'NoneType' object has no attribute 'decode'` inside `qubesd`. `QubesDaemonProtocol.respond()` (`qubes/api/__init__.py:528-538`) catches `Exception`, logs a full traceback at error level to dom0 journald, and aborts the connection (it does not crash `qubesd`). Compare `QubesMiscAPI.qubes_notify_tools()` (`misc.py:101-104`), which checks `if untrusted_value:` before decoding.

- **Preconditions & unverified assumptions**:
  - Default Qubes OS configuration (`@anyvm` can call `qubes.FeaturesRequest` and concurrently mutate its QubesDB).
  - Impact is limited to unhandled-exception tracebacks (dom0 log spam) and aborted `qubes.FeaturesRequest` calls; `qubesd` remains running.

- **Decisive verification observation**:
  - In a unit test, mock `untrusted_qdb.list("/features-request/")` to return `["/features-request/foo"]` and `untrusted_qdb.read("/features-request/foo")` to return `None` (matching `qdbpy_read` on `ENOENT`), then call `qubes.FeaturesRequest`.
  - Observe `AttributeError: 'NoneType' object has no attribute 'decode'` instead of cleanly skipping vanished keys (or using atomic `untrusted_qdb.multiread(prefix)`).

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. **New** — not previously reported (analogous in severity to `audit/phase1/core-admin.md:89` for `misc.py:145` >4300-digit `ValueError`).

- **r43 tree check**:
  - Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/api/misc.py:53-59`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_features_request` hits checked: `qubes_notify_tools` (`misc.py:104`) checks `if untrusted_value:` before decoding (safe).
  - `qubesidx.py query --tree r44 "untrusted_qdb list read decode without checking None TOCTOU"` and `rg untrusted_qdb.list(` across `r44` checked:
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:624-648`: lists `/qubes-usb-devices/`, parses key names only (does not immediately call `.read(key).decode()` without `None` check).
    - `qubes-core-qubesdb/python/qubesdb.c:212-256` (`qdbpy_multiread`): QubesDB already exposes atomic `multiread(prefix)`, which avoids the `list()` + `read()` race altogether.

- **Confidence**: `low` — the TOCTOU `AttributeError` is 100% source-verified, rated `low` because `QubesDaemonProtocol.respond` catches it without crashing `qubesd`, limiting impact to unhandled-exception tracebacks and connection aborts.
