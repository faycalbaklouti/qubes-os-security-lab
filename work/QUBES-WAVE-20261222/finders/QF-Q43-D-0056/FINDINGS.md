# Security Audit Findings — Chunk Q43-D-0056

Chunk: `qubes-core-admin/qubes/api/internal.py:1-441; qubes-core-admin/qubes/api/misc.py:1-153` (`r43`, 17 functions, 594 lines).

---

## LEAD Q43-D-0056-01 | qubes-core-admin/qubes/api/internal.py:41 | SystemInfoCache omits pause/suspend/resume events, caching stale power_state for qrexec policy

- **Trust boundary & call chain:** `guest -> dom0` (indirect policy evaluation impact during host suspend/resume or admin pause).
  - `qubes-core-admin/qubes/api/internal.py:41-66` (`SystemInfoCache.vm_events`) -> `internal.py:86-89` (`SystemInfoCache.register_events_vm`) -> `internal.py:110-171` (`SystemInfoCache.get_system_info`, caching `"power_state": domain.get_power_state()` at line `163`) -> `internal.py:180-187` (`QubesInternalAPI.getsysteminfo`) -> `qubes-core-qrexec/qrexec/utils.py:164` (`get_system_info`) -> `qubes-core-qrexec/qrexec/policy/parser.py:1097-1106` (`allow_no_autostart` checking `system_info["domains"][target]["power_state"] == "Running"`).
  - Also called in-process by `qubes-core-admin/qubes/ext/admin.py:113` (`admin_vm_list`) and `164` (`admin_events`).
- **Attacker control, vulnerable code, and failure mode:**
  - `SystemInfoCache.vm_events` (`qubes/api/internal.py:41-66`):
    ```python
    vm_events = (
        "domain-spawn",
        "domain-start",
        "domain-shutdown",
        "domain-tag-add:*",
        "domain-tag-delete:*",
        "domain-feature-set:internal",
        "domain-feature-delete:internal",
        ...
    )
    ```
  - `SystemInfoCache.get_system_info()` (`qubes/api/internal.py:112-121, 163-171`):
    ```python
    if cls.cache_for_app is not app:
        cls.cache = None
        if cls.cache_for_app is not None:
            cls.unregister_events(cls.cache_for_app)
        cls.register_events(app)
    if cls.cache is not None:
        return cls.cache
    ...
                "power_state": domain.get_power_state(),
                "uuid": str(domain.uuid),
            }
            for domain in app.domains
        }
    }
    cls.cache_for_app = app
    cls.cache = system_info
    return system_info
    ```
  - `vm_events` does **not** include `"domain-paused"`, `"domain-unpaused"`, or `"domain-resumed"` (fired by `qubes/app.py:1621,1634` and `qubes/vm/qubesvm.py:1817,1831`).
  - During host suspend (`internal.SuspendPre`, `internal.py:280-359`), `remove_preload_excess(0)` deletes preloaded disposables (`domain-delete`, invalidating `SystemInfoCache.cache = None`) right as running VMs are suspended/paused. If any still-running untrusted qube triggers a qrexec policy check (causing `qrexec-policy-daemon` to query `internal.GetSystemInfo`) while a victim qube is already `Paused` or `Suspended`, `SystemInfoCache` caches `power_state: "Paused"` / `"Suspended"` for that victim. When `internal.SuspendPost` resumes all qubes (`vm.resume()` fires `domain-resumed` or `domain-unpaused`, never `domain-start`), `SystemInfoCache` is **not invalidated**, leaving the running victim qube cached as `"Paused"`/`"Suspended"` until an unrelated watched event occurs. Every qrexec policy rule with `autostart=no` targeting that running victim is then falsely denied (`parser.py:1106`). Conversely, when a running qube is paused, `SystemInfoCache` continues reporting `"Running"`.
  - Secondary code defects in the same class: (1) `cls.register_events(app)` runs at line 119 before `cls.cache_for_app = app` at line 169, so an exception during dict construction (e.g., transient libvirt error in `get_power_state()`) leaves handlers registered while `cache_for_app` remains stale; (2) changing a halted named `DispVM`'s `template` changes `default_dispvm` (`dispvm.py:283`) without firing any watched event.
- **Preconditions & unverified assumptions:** Requires host suspend/resume (or pausing/unpausing a qube) combined with an `internal.GetSystemInfo` query while a target qube is paused/suspended (or before pausing), and a policy rule using `autostart=no` (used in Qubes policies such as Split-GPG / clipboard / custom rules). Unverified dynamically whether `qubes-core-qrexec` `qrexec-policy-daemon` has any independent periodic cache refresh (static reading of `qrexec/utils.py:164` shows it fetches `internal.GetSystemInfo` from `qubesd`).
- **Decisive observation for verification:** On a running system with a cached `internal.GetSystemInfo`, pause a running qube `V`, call `internal.GetSystemInfo` and observe stale `power_state == "Running"`; then invalidate the cache (e.g., add/remove a tag on another VM), call `internal.GetSystemInfo` while `V` is paused (caches `"Paused"`), unpause/resume `V`, and confirm `internal.GetSystemInfo` still reports `power_state == "Paused"` and an `autostart=no` qrexec call to running `V` is denied.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - The halted named-`DispVM` `template` -> `default_dispvm` staleness is **already reported** in `ref/tracker/proofs/QubesOS__qubes-core-admin__system-info-cache-and-notify-updates/README.md` (`AUDIT:exp-u36-2026-12-14`, still unfixed in both `r43` and `r44`).
  - The missing **`domain-paused`, `domain-unpaused`, `domain-resumed`** events causing stale `power_state` across pause/suspend/resume (and the `cache_for_app` exception ordering) are **NEW** — not in `history.tsv` or `ref/tracker/`.
- **Present in `r44`:** Yes — `qubes-core-admin/qubes/api/internal.py:36-171` (`SystemInfoCache`) is byte-for-byte identical in `r44`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 "r43:qubes-core-admin/qubes/api/internal.py:SystemInfoCache.get_system_info"`: top hits checked — `QubesInternalAPI.getsysteminfo` (`internal.py:180`, caller), `qrexec/utils.py:get_system_info` (`150-175`, consumer), `qubes/qmemman/systemstate.py:refresh_mem_actual` (`120-150`, refreshes directly from Xen/XenStore, no stale cache).
  - `qubesidx.py query --tree r43 -k 10 "cache invalidated on domain events missing domain-paused domain-unpaused domain-resumed stale power_state"`: top hits checked — `qubes/vm/dispvm.py:on_domain_paused` (`659-669`) and `on_domain_unpaused` (`671-683`) handle pause/unpause explicitly for preloads; `qubes/app.py:_domain_event_callback` (`1604-1641`) confirms libvirt `VIR_DOMAIN_EVENT_SUSPENDED` fires `domain-paused` and `VIR_DOMAIN_EVENT_RESUMED` fires `domain-unpaused`.
- **Confidence:** `high` — directly proven from `internal.py:41-66,163`, `app.py:1619-1635`, `qubesvm.py:1817,1831`, and `qrexec/policy/parser.py:1106`.

---

## LEAD Q43-D-0056-02 | qubes-core-admin/qubes/api/internal.py:318 | suspend_pre and suspend_post leak unkilled dom0 qrexec-client subprocesses on guest timeout

- **Trust boundary & call chain:** `guest -> dom0` (persistent dom0 process/FD/vchan resource leak triggered by any untrusted qube during host sleep/wake).
  - Host suspend hook -> `/var/run/qubesd.internal.sock` -> `qubes-core-admin/qubes/api/internal.py:274-359` (`QubesInternalAPI.suspend_pre`, lines `307-335`) and `internal.py:361-441` (`QubesInternalAPI.suspend_post`, lines `405-433`) -> `qubes-core-admin/qubes/vm/qubesvm.py:1835-1910` (`QubesVM.run_service`, spawning dom0 `qrexec-client` subprocess at line `1902`) -> guest `/etc/qubes-rpc/qubes.SuspendPreAll` and `/etc/qubes-rpc/qubes.SuspendPostAll`.
- **Attacker control, vulnerable code, and failure mode:**
  - Any compromised running LocalVM with `qrexec` enabled (default for all AppVMs, DispVMs, TemplateVMs, StandaloneVMs, NetVMs, USBVMs) controls the execution duration of `qubes.SuspendPreAll` and `qubes.SuspendPostAll` inside the guest (e.g., via root modifying `/etc/qubes-rpc/qubes.SuspendPreAll` / `/etc/qubes/suspend-pre.d/` to block indefinitely).
  - Vulnerable code in `qubes/api/internal.py:318-335` (`suspend_pre`):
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
  - Identical vulnerable code in `qubes/api/internal.py:416-433` (`suspend_post`):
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
                        "qubes.SuspendPostAll",
                    )
    ```
  - In Python's `asyncio`, `asyncio.wait_for(p.wait(), timeout)` cancels the `p.wait()` coroutine on timeout, **not** the underlying OS process `p`. Neither `suspend_pre` nor `suspend_post` retains a reference to which `p` timed out or calls `p.terminate()` / `p.kill()` followed by `await p.wait()`.
  - As a result, every timed-out `qrexec-client -d <vm> root:QUBESRPC qubes.SuspendPreAll/SuspendPostAll dom0` process in dom0 remains alive indefinitely (holding a vchan/qrexec connection and dom0 PID/FDs) across host suspend/resume cycles, accumulating leaked dom0 child processes under `qubesd` on every sleep/wake cycle (and remaining unreaped until `qubesd` exits or the guest shuts down).
  - Note also that `qubes/api/internal.py:389` (`suspend_post`) calls `await asyncio.wait(coros)` without calling `coro.result()`, silently discarding `vm.resume()` exceptions.
- **Preconditions & unverified assumptions:** Default Qubes OS configuration; requires host suspend/resume while a compromised qube holds `qubes.SuspendPreAll` or `qubes.SuspendPostAll` open past `qubes.config.suspend_timeout` (60 seconds). Each single suspend/resume leaks up to 4 dom0 `qrexec-client` processes per malicious qube (2 here plus 2 in the sibling `vm.suspend()`/`vm.resume()` variant below).
- **Decisive observation for verification:** Configure a test AppVM's `qubes.SuspendPreAll` and `qubes.SuspendPostAll` to sleep indefinitely, invoke `internal.SuspendPre` and `internal.SuspendPost` (with shortened `suspend_timeout` in a unit/live test), and observe after `TimeoutError` is logged that the dom0 `qrexec-client` child processes spawned by `qubesd` are still running (not terminated/killed) and increase monotonically on repeated cycles.
- **Duplicate check:** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` — **NEW**. (Prior tracker notes only covered Whonix `sdwdate`'s guest-side suspend hook and `test_001_suspend_post` test ordering.)
- **Present in `r44`:** Yes — identical vulnerable code at `qubes-core-admin/qubes/api/internal.py:342-359` (`suspend_pre`) and `445-462` (`suspend_post`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 "r43:qubes-core-admin/qubes/api/internal.py:QubesInternalAPI.suspend_pre"`: checked `QubesVM.suspend` (`qubes/vm/qubesvm.py:1732-1774`) and `QubesVM.resume` (`qubesvm.py:1787-1821`) — **CONFIRMED SIBLING VARIANTS!** Both wrap `self.run_service_for_stdio("qubes.SuspendPre"/"qubes.SuspendPost", ...)` in `asyncio.wait_for(..., qubes.config.suspend_timeout)`, and `run_service_for_stdio` (`qubesvm.py:1931-1934`) awaits `p.communicate()` without a `try/except CancelledError` block to terminate/kill `p`!
  - `qubesidx.py query --tree r43 -k 10 "asyncio.wait_for subprocess wait timeout without terminate kill reaping leaked child process"`: checked `DispVM.wait_operational_preload` (`qubes/vm/dispvm.py:506-513`) — **CONFIRMED THIRD SIBLING VARIANT!** Wraps `self.run_service_for_stdio(service, ...)` in `asyncio.wait_for(..., timeout=timeout)`, leaking `qrexec-client` on preload timeout. Checked `qrexec/client.py:call_async` (`58-97`, no `wait_for`), `qubes/utils.py:run_program` (`314-322`, synchronous/no `wait_for`).
- **Confidence:** `high` — deterministic Python `asyncio.wait_for(p.wait(), ...)` semantics with no `terminate()`/`kill()` anywhere in `suspend_pre`, `suspend_post`, or `run_service_for_stdio`.

---

## LEAD Q43-D-0056-03 | qubes-core-admin/qubes/api/internal.py:339 | Guest self-shutdown or S3 failure during suspend_pre aborts host suspend after pausing other qubes

- **Trust boundary & call chain:** `guest -> dom0` (cross-boundary denial of service on host suspend affecting all running qubes).
  - Host sleep hook -> `/var/run/qubesd.internal.sock` -> `qubes-core-admin/qubes/api/internal.py:274-359` (`QubesInternalAPI.suspend_pre`, lines `280-282, 307-359`) -> `qubes-core-admin/qubes/vm/qubesvm.py:1732-1774` (`QubesVM.suspend`, running guest `qubes.SuspendPre` at `1745` then `self.libvirt_domain.pMSuspendForDuration(...)` at `1762`) and `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:790-817` (`remove_preload_excess`).
- **Attacker control, vulnerable code, and failure mode:**
  - `suspend_pre` explicitly notifies every running untrusted qube that host suspend is imminent via `qubes.SuspendPreAll` (`internal.py:307`), and then `vm.suspend()` notifies each qube a second time via `qubes.SuspendPre` (`qubesvm.py:1745`) **after** `suspend_pre` has already checked `if vm.is_running():` (`internal.py:346`).
  - Vulnerable code in `qubes/api/internal.py:280-282, 337-359`:
    ```python
        preload_templates = qubes.vm.dispvm.get_preload_templates(self.app)
        for qube in preload_templates:
            qube.remove_preload_excess(0, reason="system wants to suspend")
        ...
        coros = []
        # then suspend/pause VMs
        for vm in self.app.domains:
            if isinstance(vm, qubes.vm.adminvm.AdminVM):
                continue
            if not isinstance(vm, qubes.vm.LocalVM):
                continue
            if vm.name in previously_paused:
                continue
            if vm.is_running():
                coros.append(asyncio.create_task(vm.suspend()))
        if coros:
            done, _ = await asyncio.wait(coros)
            failed = ""
            for coro in done:
                try:
                    coro.result()
                except Exception as e:  # pylint: disable=broad-except
                    failed += f"\n{e!s}"
            if failed:
                raise qubes.exc.QubesException(
                    "Failed to suspend some qubes: {}".format(failed)
                )
    ```
  - Three failure triggers from an untrusted guest or concurrent preload teardown:
    1. **Guest self-shutdown race:** When notified via `qubes.SuspendPre` (or right after `qubes.SuspendPreAll`), an untrusted guest calls `poweroff -f` / `SCHEDOP_shutdown(SHUTDOWN_poweroff)`. `vm.suspend()` either hits `QubesVMNotRunningError` (`qubesvm.py:1740`) or calls `libvirt_domain.pMSuspendForDuration` (`qubesvm.py:1762`) on a dying/stopped domain, raising `libvirt.libvirtError` (`VIR_ERR_OPERATION_INVALID` / `VIR_ERR_NO_DOMAIN`, which does NOT match `VIR_ERR_OPERATION_UNSUPPORTED` at `qubesvm.py:1766`).
    2. **Guest S3 suspend failure:** If a compromised HVM/PVH guest ignores or rejects ACPI S3 suspend so libvirt returns a timeout/internal error instead of `VIR_ERR_OPERATION_UNSUPPORTED`, `vm.suspend()` re-raises the `libvirtError` without falling back to `libvirt_domain.suspend()` (pause).
    3. **Unawaited `remove_preload_excess(0)` race (lines `280-282`):** `remove_preload_excess` schedules `asyncio.ensure_future(dispvm.cleanup())` (`dvmtemplate.py:817`) without awaiting completion, so a preloaded disposable can still pass `if vm.is_running():` at line 346 and then be killed mid-`vm.suspend()`.
  - Because `suspend_pre` collects all `coro.result()` exceptions into `failed` and raises `QubesException` (lines `356-359`) **without ignoring `QubesVMNotRunningError`/already-halted VMs and without resuming already-suspended qubes or cleaning up `PREVIOUSLY_PAUSED`**, a single untrusted qube can fail `internal.SuspendPre` after all other qubes have already been suspended/paused, leaving the host in an inconsistent state (either failing sleep with all other qubes paused, or entering sleep with `SuspendPre` errored).
- **Preconditions & unverified assumptions:** Default Qubes OS configuration; triggered whenever host suspend occurs while an untrusted running qube powers itself off during `qubes.SuspendPreAll`/`qubes.SuspendPre`. Whether systemd's sleep hook aborts host sleep on non-zero `internal.SuspendPre` exit (or proceeds with an error) was not verified in this tree because the systemd-sleep wrapper resides outside the audited repos (`qubes-core-admin-linux` / dom0 sleep hook); either way, `internal.SuspendPre` raises `QubesException` after suspending all other qubes.
- **Decisive observation for verification:** Configure an AppVM's `/etc/qubes-rpc/qubes.SuspendPre` to immediately shut down the guest (`poweroff -f`), keep a second benign AppVM running, invoke `internal.SuspendPre`, and verify that `internal.SuspendPre` raises `QubesException("Failed to suspend some qubes: ...")` while the benign AppVM is already left in `Suspended`/`Paused` state and `/run/qubes/previously-paused.list` remains on disk.
- **Duplicate check:** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` — **NEW**.
- **Present in `r44`:** Yes — identical code at `qubes-core-admin/qubes/api/internal.py:304-306, 361-383`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 "r43:qubes-core-admin/qubes/api/internal.py:QubesInternalAPI.suspend_pre"`: checked `QubesVM.suspend` (`qubes/vm/qubesvm.py:1732-1774`, root cause of `QubesVMNotRunningError` and non-`UNSUPPORTED` `libvirtError` re-raise), `QubesAdminAPI.vm_suspend` (`qubes/api/admin.py:1011-1017`, single-VM admin call, expected to raise), `QubesInternalAPI.suspend_post` (`internal.py:361-441`, silently drops `vm.resume()` exceptions at line 389).
  - `qubesidx.py query --tree r43 -k 10 "asyncio.wait_for subprocess wait timeout without terminate kill reaping leaked child process"`: checked `DispVM.wait_operational_preload` (`dispvm.py:491-528`, preload lifecycle).
- **Confidence:** `medium` — the `QubesException` failure in `suspend_pre` when a guest shuts down during `qubes.SuspendPre` is certain from `internal.py:346-359` and `qubesvm.py:1739-1772`; impact severity depends on how the dom0 systemd-sleep caller handles a non-zero exit from `internal.SuspendPre`.

---

## LEAD Q43-D-0056-04 | qubes-core-admin/qubes/api/misc.py:53 | qubes_features_request omits key-name validation, entry-count cap, and QubesDB TOCTOU None check

- **Trust boundary & call chain:** `guest -> dom0` (any untrusted AppVM, DispVM, TemplateVM, or StandaloneVM attacking `qubesd` and `/var/lib/qubes/qubes.xml`).
  - Untrusted guest -> `qrexec-client-vm dom0 qubes.FeaturesRequest` (allowed for `@anyvm -> dom0` by default in `qubes-core-admin/qubes-rpc-policy/90-default.policy:25`) -> `qubes-core-admin/qubes-rpc/qubes.FeaturesRequest:3` -> `/var/run/qubesd.misc.sock` -> `qubes-core-admin/qubes/api/misc.py:35-69` (`QubesMiscAPI.qubes_features_request`) -> `qubes-core-admin/qubes/ext/supported_features.py:76-106` (`SupportedFeaturesExtension.supported_rpc`) -> `self.app.save()` (`qubes/app.py:1198-1239`).
- **Attacker control, vulnerable code, and failure mode:**
  - Any untrusted guest can write arbitrary entries into its own QubesDB under `/features-request/<key>`. QubesDB (`qubes-core-qubesdb/daemon/db-cmds.c:48-69`, `db-core.c:92-150`) imposes **no limit on entry count** and allows characters `a-zA-Z0-9-_/.:@` (including `/`, `:`, `@`) in keys up to 63 bytes, and values up to 3071 non-NUL bytes.
  - Vulnerable code in `qubes/api/misc.py:51-69`:
    ```python
        prefix = "/features-request/"

        keys = self.src.untrusted_qdb.list(prefix)
        untrusted_features = {
            key[len(prefix) :]: self.src.untrusted_qdb.read(key).decode(
                "ascii", errors="strict"
            )
            for key in keys
        }

        safe_set = string.ascii_letters + string.digits + "-.,_= "
        for untrusted_key in untrusted_features:
            untrusted_value = untrusted_features[untrusted_key]
            self.enforce(all((c in safe_set) for c in untrusted_value))

        await self.src.fire_event_async(
            "features-request", untrusted_features=untrusted_features
        )
        self.app.save()
    ```
  - Four concrete defects in this block:
    1. **Unvalidated `untrusted_key` allows illegal characters (`/`, `:`, `@`) into `vm.features` and `qubes.xml` (NEW):** Lines 61-65 validate only `untrusted_value`, never `untrusted_key`. `SupportedFeaturesExtension.supported_rpc` (`qubes/ext/supported_features.py:76-106`) has **no template-only gate** and **no key-charset validation** (only `startswith("supported-rpc.")`). Any untrusted AppVM or DispVM can therefore persist feature names such as `supported-rpc.foo/bar:baz@qux` into `vm.features` and `/var/lib/qubes/qubes.xml` (and templates/standalones can do the same for `supported-feature.*`, `supported-service.*`, and `boot-mode.*`). By contrast, `admin.vm.feature.Set` (`qubes/api/admin.py:1180`) strictly requires `\A[a-zA-Z0-9_.-]+\Z`, and `qrexec-daemon.c:861-879` (`sanitize_name`) rewrites `/`, `:`, `@` to `_` in qrexec arguments. Consequently, guest-injected features containing `/`, `:`, or `@` cannot be individually read or removed over qrexec Admin API (`admin.vm.feature.Get`/`Remove`), and restoring a backup of that VM via Admin API (`admin.vm.feature.Set`) fails with `QubesValueError("feature name contains illegal characters")`.
    2. **QubesDB `list()` -> `read()` TOCTOU `NoneType.decode` crash (NEW):** If an untrusted guest deletes a key under `/features-request/` between `untrusted_qdb.list(prefix)` (line 53) and `untrusted_qdb.read(key)` (line 55), `read(key)` returns `None`, raising unhandled `AttributeError: 'NoneType' object has no attribute 'decode'` inside `qubesd` (caught by `QubesDaemonProtocol.respond`, aborting the call and logging a full traceback; compare `qubes_notify_tools:92` which guards with `if untrusted_value:`).
    3. **Unhandled `UnicodeDecodeError` in `r43` (fixed in `r44`):** Non-ASCII bytes in `/features-request/<key>` raise unhandled `UnicodeDecodeError` at line 55 in `r43` (wrapped into `ProtocolError` in `r44` lines 57-67; same in `qubes_notify_tools:93-95`).
    4. **Unbounded entry count -> `qubesd` stall and persistent `qubes.xml` bloat (already reported as PR #1023):** Writing tens of thousands of `/features-request/supported-rpc.<n> = 1` keys and calling `qubes.FeaturesRequest` causes synchronous per-key QubesDB reads in the `qubesd` event loop and persists all entries into `vm.features` and `/var/lib/qubes/qubes.xml` via `supported_rpc` + `self.app.save()`.
- **Preconditions & unverified assumptions:** None beyond default Qubes OS configuration (`90-default.policy:25` allows `@anyvm -> dom0` for `qubes.FeaturesRequest`). Verified from source that `admin.vm.feature.Set` rejects `/`, `:`, `@` (`admin.py:1180`) and `qrexec-daemon` rewrites them to `_` (`qrexec-daemon.c:861-879`); live backup-restore behavior on a VM containing such a feature should be confirmed in verification.
- **Decisive observation for verification:** (1) From an unprivileged AppVM, write `/features-request/supported-rpc.test/a:b@c` = `1` to QubesDB, call `qubes.FeaturesRequest`, verify `supported-rpc.test/a:b@c` is persisted in `qubes.xml`, then attempt `admin.vm.feature.Get` / `Remove` over qrexec (fails because `/`/`:`/`@` become `_`) and `admin.vm.feature.Set` with that name (fails with `QubesValueError`). (2) Concurrently create and delete `/features-request/race` while calling `qubes.FeaturesRequest` and observe unhandled `AttributeError: 'NoneType' object has no attribute 'decode'` in `qubesd`'s journal.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - Entry-count DoS / `qubes.xml` bloat is **already reported** in `ref/tracker/work/EXP-U7-ver` / `QubesOS/qubes-core-admin#1023` (unmerged in `r43` and `r44`).
  - `features-request` event killing `qvm-start-daemon` over `admin.Events` is **already reported** in `QubesOS/qubes-core-admin#1022` (`EXP-U5-ver`, fix in `qubes/api/admin.py`).
  - Unhandled `UnicodeDecodeError` is **already fixed in `r44`** (unfixed in `r43`).
  - **NEW (not in `history.tsv`, `ref/tracker/`, or PR #1023):** (a) missing `untrusted_key` character validation allowing `/`, `:`, `@` into persisted `vm.features`/`qubes.xml`; (b) QubesDB `list()` -> `read()` `NoneType.decode` TOCTOU `AttributeError`.
- **Present in `r44`:** Yes — `r44` (`qubes/api/misc.py:54-80`) fixed only `UnicodeDecodeError`; unvalidated `untrusted_key`, missing `None` check on `read(key)`, and missing entry-count cap all remain in `r44`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 "r43:qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_features_request"`: checked `qubes_notify_tools` (`misc.py:71-103`, uses fixed 5-key allowlist and checks `if untrusted_value:`), `QubesAdminAPI.vm_feature_set` (`qubes/api/admin.py:1176-1193`, validates key with `\A[a-zA-Z0-9_.-]+\Z`), `CoreFeatures.qubes_features_request` (`qubes/ext/core_features.py:31-235`, restricts to template-less VMs and splits `boot-mode.*` on `.` without rejecting `/`/`:`/`@` in `bootmode_name`).
  - `qubesidx.py query --tree r43 -k 10 "untrusted_qdb list read decode ascii without None check key validation app.save"`: checked `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice._load_interfaces_from_qubesdb` (`244-261`) and `_load_desc_from_qubesdb` (`263-322`) — both properly check `if not untrusted_... : return result` before processing, confirming `misc.py:55` is an outlier.
- **Confidence:** `high` — every link (`90-default.policy:25`, `db-cmds.c:48-69`, `misc.py:53-68`, `supported_features.py:76-106`, `admin.py:1180`, `qrexec-daemon.c:861-879`) is directly verified in source.

---

## LEAD Q43-D-0056-05 | qubes-core-admin/qubes/api/misc.py:69 | Unconditional synchronous app.save() in FeaturesRequest, NotifyTools, and NotifyUpdates enables qubesd event-loop and disk-fsync DoS

- **Trust boundary & call chain:** `guest -> dom0` (any untrusted qube repeatedly blocking `qubesd`'s single-threaded asyncio event loop and thrashing dom0 disk I/O with full `qubes.xml` rewrites and `fsync`s).
  - Any untrusted qube (`@anyvm -> dom0 allow` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:25,28,45`) -> `qubes-rpc/qubes.FeaturesRequest`, `qubes.NotifyTools`, or `qubes.NotifyUpdates` -> `/var/run/qubesd.misc.sock` -> `qubes-core-admin/qubes/api/misc.py:69` (`qubes_features_request`), `misc.py:103` (`qubes_notify_tools`), and `misc.py:131,144` (`qubes_notify_updates`) -> `qubes-core-admin/qubes/app.py:1198-1239` (`Qubes.save`) -> `qubes-core-admin/qubes/utils.py:245-285` (`replace_file` / `rename_file`: full XML serialization via `lxml`, `os.fsync(tmp)`, `os.rename`, and `fsync_path(dst_dir)`).
- **Attacker control, vulnerable code, and failure mode:**
  - Any untrusted AppVM, DispVM, TemplateVM, or StandaloneVM can invoke `qubes.FeaturesRequest`, `qubes.NotifyTools`, or `qubes.NotifyUpdates` in a tight concurrent loop with empty QubesDB subtrees (or payload `b"1"` to `qubes.NotifyUpdates`).
  - Vulnerable code:
    - `qubes/api/misc.py:66-69` (`qubes_features_request`):
      ```python
        await self.src.fire_event_async(
            "features-request", untrusted_features=untrusted_features
        )
        self.app.save()
      ```
    - `qubes/api/misc.py:100-103` (`qubes_notify_tools`):
      ```python
        await self.src.fire_event_async(
            "features-request", untrusted_features=untrusted_features
        )
        self.app.save()
      ```
    - `qubes/api/misc.py:128-144` (`qubes_notify_updates`):
      ```python
        if self.src.updateable:
            # Just trust information from VM itself
            self._feature_of_update(self.src, bool(update_count))
            self.app.save()
        elif updateable_template is not None:
            if updateable_template.is_running():
                return
            if update_count > 0:
                if self.src.storage.outdated_volumes:
                    return
                self._feature_of_update(updateable_template, bool(update_count))
                self.app.save()
      ```
  - Even when **zero** features are requested or modified (e.g., an AppVM with empty `/features-request/` or `/qubes-tools/`, where all extensions are no-ops), `qubes_features_request` and `qubes_notify_tools` unconditionally execute `self.app.save()` synchronously inside the single-threaded `qubesd` event loop. Similarly, `qubes_notify_updates` unconditionally updates `last-updates-check` on the halted template (firing `domain-feature-set:last-updates-check` on every call) and calls `self.app.save()` even when `updates-available` is already `True` and was just checked.
  - Because `Qubes.save()` (`qubes/app.py:1198-1239`) synchronously walks every domain, volume, tag, feature, and device to build the full `qubes.xml` DOM, writes a temp file, calls `os.fsync()` on the file, renames it over `/var/lib/qubes/qubes.xml`, and calls `fsync()` on `/var/lib/qubes`, repeated calls from a single untrusted qube (especially on a system with many qubes, or combined with `supported-rpc.*` features up to even PR #1023's 1024-entry cap per VM) starve `qubesd`'s event loop for all other qubes and dom0 tools (causing qrexec policy queries via `internal.GetSystemInfo` and Admin API calls to stall) while hammering dom0 storage with continuous synchronous `fsync` writes.
  - Note also: in `r43`, `qubes_notify_tools:93-95` lacks `except UnicodeDecodeError` (fixed in `r44` lines 106-113), so non-ASCII bytes in `/qubes-tools/<feature>` also log unhandled exception tracebacks in `qubesd`.
- **Preconditions & unverified assumptions:** Default Qubes OS policy (`90-default.policy:25,28,45` allows `@anyvm -> dom0` with no rate limit). Exact latency/starvation impact depends on dom0 storage fsync latency and total `qubes.xml` size; not yet measured on live hardware.
- **Decisive observation for verification:** From an unprivileged AppVM with no `/features-request/` or `/qubes-tools/` keys, send 100 rapid `qubes.NotifyTools` (or `qubes.FeaturesRequest` or `qubes.NotifyUpdates` with `1`) calls while monitoring `/var/lib/qubes/qubes.xml` inode/mtime changes (`inotifywait` / `stat`) and measuring `internal.GetSystemInfo` / `qvm-ls` latency in dom0; observe 100 full `qubes.xml` temp-file creations, renames, and `fsync`s despite zero state changes.
- **Duplicate check:** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` — **NEW**. (PR #1023 / `EXP-U7-ver` only caps `/features-request/` entry count at 1024 and still calls `self.app.save()` unconditionally on every `FeaturesRequest`, `NotifyTools`, and `NotifyUpdates` call.)
- **Present in `r44`:** Yes — identical unconditional `self.app.save()` at `qubes-core-admin/qubes/api/misc.py:80, 124, 162, 175`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 "r43:qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_notify_tools"`: checked `qubes_features_request` (`misc.py:69`), `qubes_notify_updates` (`misc.py:131,144`) — all three share the same unconditional `self.app.save()` pattern on `@anyvm`-callable endpoints; `QubesAdminAPI.vm_feature_set` (`admin.py:1193`) requires Admin API write permission (not `@anyvm`).
  - `qubesidx.py query --tree r43 -k 10 "unconditional app.save qubes.xml write on every RPC call from untrusted guest"`: checked `Qubes.save` (`qubes/app.py:1198-1239`, confirmed synchronous XML serialization + `replace_file` double `fsync`), `Firewall.save` (`qubes/firewall.py:600-643`, Admin API only).
- **Confidence:** `high` — unconditional `self.app.save()` on `@anyvm`-allowed RPCs and synchronous `fsync`/`rename` in `Qubes.save()`/`replace_file()` are directly proven from source.

---

## LEAD Q43-D-0056-06 | qubes-core-admin/qubes/api/misc.py:114 | qubes_notify_updates converts unbounded digit payload with int(), raising unhandled ValueError in qubesd

- **Trust boundary & call chain:** `guest -> dom0` (any untrusted qube triggering unhandled exceptions and journal traceback spam in `qubesd`).
  - Any untrusted qube (`90-default.policy:45`: `qubes.NotifyUpdates * @anyvm dom0 allow`) -> `qubes-core-admin/qubes-rpc/qubes.NotifyUpdates:3` -> `/var/run/qubesd.misc.sock` -> `QubesDaemonProtocol` (`buffer_size = 65536`, `qubes/api/__init__.py:267`) -> `qubes-core-admin/qubes/api/misc.py:105-144` (`QubesMiscAPI.qubes_notify_updates`, lines `114-118`).
- **Attacker control, vulnerable code, and failure mode:**
  - Any untrusted qube controls up to ~65 KiB of `untrusted_payload` passed on stdin to `qubes.NotifyUpdates`.
  - Vulnerable code in `qubes/api/misc.py:105-118`:
    ```python
    @qubes.api.method("qubes.NotifyUpdates")
    async def qubes_notify_updates(self, untrusted_payload):
        ...
        untrusted_update_count = untrusted_payload.strip()
        self.enforce(untrusted_update_count.isdigit())
        # now sanitized
        update_count = int(untrusted_update_count)
        del untrusted_update_count
    ```
  - `untrusted_update_count.isdigit()` accepts arbitrarily many ASCII digit bytes (up to ~65,500 bytes), and line 117 immediately passes them to `int()` despite only needing `bool(update_count)` (or `any(b != ord('0') for b in ...)` / `self.validate_size()`). On Python 3.11+ (Qubes 4.3 dom0 uses Python 3.13), `int()` rejects inputs exceeding `sys.get_int_max_str_digits()` (4300 digits) with `ValueError: Exceeds the limit (4300 digits) for integer string conversion`, which escapes `qubes_notify_updates` as an unhandled exception logged with full traceback by `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:399-408`).
  - Additionally, in `r43` only, `qubes_notify_updates` omits `self.enforce(self.dest.name == "dom0")` and `self.enforce(not self.arg)` (present in `qubes_features_request:48-49` and `qubes_notify_tools:76-77`); this defense-in-depth omission is fixed in `r44` via `@qubes.api.method("qubes.NotifyUpdates", wants_payload=True, wants_arg=False, dest_adminvm=True)` and mitigated in `r43` because `qubes-rpc/qubes.NotifyUpdates` hardcodes `dom0 ""`.
- **Preconditions & unverified assumptions:** Default Qubes OS 4.3 (Python 3.13 in dom0) and `90-default.policy:45` (`@anyvm -> dom0 allow`). Does not crash `qubesd` (`QubesDaemonProtocol.respond` catches `Exception` and aborts only that client connection), so security impact is low (unhandled exception / dom0 journal log spam).
- **Decisive observation for verification:** From an unprivileged AppVM, send 4500 ASCII `'1'` bytes to `qubes.NotifyUpdates` in `dom0` and observe `ERROR ... unhandled exception ... ValueError: Exceeds the limit (4300 digits) for integer string conversion` in `qubesd`'s journal (instead of a clean `ProtocolError`/`PermissionDenied`).
- **Duplicate check:** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` — **ALREADY REPORTED** in `ref/tracker/proofs/QubesOS__qubes-core-admin__system-info-cache-and-notify-updates/README.md` (`AUDIT:exp-u36-2026-12-14`, Finding 5, live-verified on Qubes OS 4.4.1 with 4500 digits), still unfixed in both `r43` and `r44` trees.
- **Present in `r44`:** Yes — identical unbounded `int(untrusted_update_count)` at `qubes-core-admin/qubes/api/misc.py:140-147` (while `dest_adminvm=True, wants_arg=False` were added in `r44`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 "r43:qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_notify_updates"`: checked `_feature_of_update` (`misc.py:146-153`, clean), `qubes_notify_tools` (`misc.py:71-103`, no `int()`).
  - `qubesidx.py query --tree r43 -k 10 "untrusted_payload isdigit int conversion without length limit"`: checked `AbstractQubesAPI.validate_size` (`qubes/api/__init__.py:249-263`, properly caps `< 20` digits), `qubes/firewall.py:IcmpType.__init__` (`201-209`, caps `<= 3` digits), `qubes/firewall.py:Expire.__init__` (`225-232`, omits length cap before `int()`, though Admin API only), and `qubes/qmemman/algo.py:sanitize_and_parse_meminfo` (`37-44`, omits length cap before `int()`, bounded by XenStore quota).
- **Confidence:** `high` — already confirmed live in `ref/tracker` and directly evident at `misc.py:114-118`.
