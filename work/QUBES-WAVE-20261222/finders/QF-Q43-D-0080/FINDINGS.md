# Findings for Chunk Q43-D-0080

## LEAD Q43-D-0080-01 | qubes-core-admin/qubes/vm/dispvm.py:911 | Unhandled apply_deferred_netvm() failure in DispVM.use_preload() aborts disposable creation and leaks running DispVM

### Trust boundary and call chain
- **Trust boundary:** `NetVM/ProxyVM -> dom0` and `NetVM/ProxyVM -> peer qubes` (compromised `sys-firewall` or other NetVM serving as `default-dvm`'s `netvm`, causing dom0 `qubesd` to fail `admin.vm.CreateDisposable` and leak uncleaned running disposables in dom0).
- **Exact call chain:**
  1. Setup of `deferred-netvm-original` by compromised NetVM shutdown while preloaded disposable(s) are paused:
     - Compromised `sys-firewall` shuts down -> libvirt `VIR_DOMAIN_EVENT_STOPPED` -> `Qubes.libvirt_event_handler` (`qubes/app.py:1617-1618`) -> `QubesVM.on_libvirt_domain_stopped` (`qubes/vm/qubesvm.py:1602-1626`) -> `_domain_stopped_coro` (`qubes/vm/qubesvm.py:1628-1640`) fires `domain-shutdown`.
     - `NetVMMixin.on_domain_shutdown_net` (`qubes/vm/mix/net.py:313-330`) iterates `self.connected_vms`; paused preloaded `DispVM` returns `is_running() == True` (`qubes/vm/qubesvm.py:2534`) -> calls `vm.detach_network()` (`qubes/vm/mix/net.py:459-487`), which sees `self.is_paused() == True` and writes `self.features["deferred-netvm-original"] = str(backend_name)` (`net.py:486`).
     - When `sys-firewall` restarts (e.g., started by user, or automatically by `QubesVM.start()` at `qubes/vm/qubesvm.py:1468` when another VM or preload refill starts), `NetVMMixin.on_domain_started_net` (`net.py:346-348`) skips paused domains (`if not vm.is_running() or vm.is_paused(): continue`), leaving `deferred-netvm-original` set on the waiting preloaded `DispVM`.
  2. Trigger during disposable request (by user or any AppVM calling a `@dispvm` qrexec service):
     - `qrexec-daemon-common.c:138-140` or `qrexec_policy_exec.py:310-312` -> `QubesAdminAPI.create_disposable` (`qubes/api/admin.py:1322-1355`) -> `DispVM.from_appvm` (`qubes/vm/dispvm.py:761-794`) -> `DVMTemplateMixin.request_preload` (`qubes/vm/mix/dvmtemplate.py:723-766`; `is_preload_outdated()` at `dispvm.py:449-481` does not check `deferred-netvm-original`) -> `DispVM.mark_preload_requested` (`dispvm.py:887-895`) -> `DispVM.get_preload` (`dispvm.py:856-885`) -> `QubesVM.unpause` (`qubes/vm/qubesvm.py:1823-1833`) -> `DispVM.on_domain_unpaused` (`dispvm.py:671-683`) -> `DispVM.use_preload` (`dispvm.py:897-931`) -> `NetVMMixin.apply_deferred_netvm` (`qubes/vm/mix/net.py:359-400`).
     - Alternate unrequested-unpause branch: `admin.vm.Unpause` (`api/admin.py:1006-1009`) / `VIR_DOMAIN_EVENT_RESUMED` (`app.py:1633-1635`) -> `DispVM.on_domain_unpaused` (`dispvm.py:683`) -> `DispVM.use_preload` (`dispvm.py:913-922`, `else:` branch) -> `NetVMMixin.apply_deferred_netvm`.

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls:** Root inside a compromised NetVM (`sys-firewall`, or any NetVM configured for a preloading disposable template) controls (a) voluntary guest shutdown/poweroff to arm `deferred-netvm-original` on paused preloaded disposables, and (b) after the NetVM restarts, the Xen netback / hotplug side (`/etc/xen/scripts/vif-route-qubes` and the `vifX.0` interface state), allowing it to either fail/stall `libvirt_domain.attachDevice()` (`libvirt.libvirtError` at `net.py:455`) or keep the `vif` carrier down so `eth0` in the disposable never reaches `state UP`, causing `/etc/qubes-rpc/qubes.WaitForNetworkUplink` (`qubes-core-agent-linux/qubes-rpc/qubes.WaitForNetworkUplink:13-21`) to exit with code `3` (`subprocess.CalledProcessError` at `net.py:395`).
- **Vulnerable code (`qubes-core-admin/qubes/vm/dispvm.py:897-931`):**
```python
    async def use_preload(self) -> None:
        if not self.is_preload:
            raise qubes.exc.QubesException("Disposable is not preloaded")
        appvm = self.template
        if self.preload_requested:
            self.log.info("Using preloaded qube")
            if not appvm.features.get("internal", None):
                del self.features["internal"]
            self.preload_requested = False
            await self.apply_deferred_netvm()
            del self.features["preload-dispvm-in-progress"]
        else:
            # Happens when unpause/resume occurs without qube being requested.
            self.log.warning("Using a preloaded qube before requesting it")
            if not appvm.features.get("internal", None):
                del self.features["internal"]
            appvm.remove_preload_from_list(
                [self.name], reason="qube was used without being requested"
            )
            await self.apply_deferred_netvm()
            self.features["preload-dispvm-in-progress"] = False
        self.app.save()
        delay = appvm.get_feat_preload_delay()
        if delay < 0 and appvm.get_feat_preload():
            return
        asyncio.ensure_future(
            appvm.fire_event_async(
                "domain-preload-dispvm-used", dispvm=self, delay=delay
            )
        )
```
- **Relevant caller and callee context:**
  - `DispVM.get_preload` (`qubes-core-admin/qubes/vm/dispvm.py:871-885`) catches only `asyncio.TimeoutError`, not `subprocess.CalledProcessError`, `libvirt.libvirtError`, or `qubes.exc.QubesException`:
    ```python
            if self.is_paused():
                await self.unpause()
            else:
                await self.use_preload()
            return True
        except asyncio.TimeoutError:
            ...
            asyncio.ensure_future(self.delay(delay=2, coros=[self.cleanup()]))
            return False
    ```
  - `NetVMMixin.apply_deferred_netvm` (`qubes-core-admin/qubes/vm/mix/net.py:378-399`) runs `property-pre-set:netvm` (`detach_network`), `property-set:netvm` (`attach_network` -> `libvirt_domain.attachDevice`), `del self.features["deferred-netvm-original"]`, and `await asyncio.wait_for(self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root"), timeout=10)`.
- **What goes wrong:**
  1. When `await self.apply_deferred_netvm()` raises `subprocess.CalledProcessError` (exit 3 from `qubes.WaitForNetworkUplink`, after ~3.3s) or `libvirt.libvirtError` (hotplug failure in `attachDevice`), `DispVM.use_preload()` aborts at line 911 (or line 921 in the `else` branch) with no `try/except` or `try/finally`.
  2. By line 911, the disposable has already been unpaused and resumed (`qubesvm.py:1830`), its `"internal"` feature has already been deleted (`dispvm.py:907`), `self.preload_requested` has been set to `False` (`dispvm.py:909`), and its name was already removed from `appvm.features["preload-dispvm"]` (`dispvm.py:894`).
  3. Lines 912 (`del self.features["preload-dispvm-in-progress"]`), 923 (`self.app.save()`), and 927-931 (`domain-preload-dispvm-used`) never run.
  4. The exception propagates out of `unpause()` and past `get_preload()` (which only catches `asyncio.TimeoutError`), aborting `QubesAdminAPI.create_disposable` (`qubes/api/__init__.py:399-408` logs an unhandled exception and closes the connection with an empty response).
  5. Consequences: (a) `admin.vm.CreateDisposable` fails for the caller (breaking disposable launches including local/offline operations such as opening files in `@dispvm`, even though normal non-preloaded `DispVM.start()` does not call `qubes.WaitForNetworkUplink` and succeeds when `vif` carrier is down); (b) the unpaused, running, now-visible disposable is neither returned to the caller, nor tagged `created-by-*`/`disp-created-by-*` (`api/admin.py:1351-1352`), nor passed to `cleanup()`, leaking its RAM in dom0 indefinitely until manually killed; and (c) in-memory state (`preload-dispvm`, `internal`, `preload-dispvm-in-progress=1`, `deferred-netvm-original`) diverges from unsaved `qubes.xml`.

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:**
  1. Preloaded disposables are enabled (`preload-dispvm-max >= 1`, enabled by Qubes OS 4.3 initial setup on hosts with ~15 GiB RAM or more; `preload-dispvm-max = 2` on >= 32 GiB RAM) for `default-dvm` (default `netvm = sys-firewall`) or another networked disposable template.
  2. The NetVM (`sys-firewall`) is compromised and shuts down while preloaded disposable(s) are paused, then is started again (for example by the user, by another VM starting, or automatically via `QubesVM.start()` at `qubesvm.py:1468` when a second preload/disposable starts) while the compromise persists (persistent in `/rw` when `sys-firewall` is a standard AppVM; if `sys-firewall` is a named disposable, `/rw` resets on restart so persistence would require a separate precondition, unless a user-initiated `sys-firewall` restart or netvm change already armed `deferred-netvm-original`).
- **Unverified assumptions:**
  - Source-review-only audit: not yet verified live on Xen whether bringing `vifX.0` down inside `sys-firewall` alone clears `state UP` (`LOWER_UP`) on `eth0` in `xen-netfront` within the 3.3s `qubes.WaitForNetworkUplink` loop, vs. failing/delaying `vif-route-qubes` hotplug to raise `libvirt.libvirtError` in `attachDevice()` or returning non-zero from `qubes.WaitForNetworkUplink`. Both error paths propagate identically through `dispvm.py:911` and `dispvm.py:876`.

### Decisive observation for verification
- On a Qubes OS 4.3 host with `preload-dispvm-max >= 1` on `default-dvm` (`netvm = sys-firewall`): wait for a paused preloaded disposable (`dispXXXX`) to appear in `default-dvm`'s `preload-dispvm` feature; shut down `sys-firewall` and confirm `dispXXXX` acquires `deferred-netvm-original=sys-firewall`; restart `sys-firewall` with `vif` hotplug or carrier bringing up disabled for the newly attached interface; invoke a `@dispvm` request (`admin.vm.CreateDisposable`).
- **Observed defect:** `admin.vm.CreateDisposable` fails with an unhandled `CalledProcessError` (or `libvirtError`) in dom0 `qubesd` logs at `dispvm.py:911`; `dispXXXX` remains `Running` (unpaused, not cleaned up, `internal` removed, `preload-dispvm-in-progress=1` in memory, not listed in `preload-dispvm`, and missing `created-by-*` tags).
- **Expected after fix:** `use_preload()` / `get_preload()` handles `apply_deferred_netvm()` failures (`CalledProcessError`, `libvirtError`, `QubesException`, `TimeoutError`) cleanly—either completing/recovering state without aborting non-fatal uplink checks or cleaning up the failed preload and falling back to a fresh disposable without leaking a running VM.

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `use_preload`, `apply_deferred_netvm`, `deferred-netvm-original`, `WaitForNetworkUplink`, and `preload-dispvm-in-progress`.
- **Result:** New (not previously reported or fixed). Prior preload findings (`ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` / `qubes-issues#11372` / `qubes-core-admin#1015`) address stale firewall/tags in `is_preload_outdated()`, and `FINDINGS-EXP-U36-A2` addresses an `r44`-only `active_template` `AttributeError` in `start()`/`_preload_cleanup()`.

### Presence in r44
- **Yes, identical defect exists in `r44`:**
  - `r44/qubes-core-admin/qubes/vm/dispvm.py:1099-1133` (`DispVM.use_preload`, lines 1113 and 1123 call `await self.apply_deferred_netvm()` with no exception handling).
  - `r44/qubes-core-admin/qubes/vm/dispvm.py:1058-1087` (`DispVM.get_preload`, line 1078 catches only `asyncio.TimeoutError`).
  - `r44/qubes-core-admin/qubes/vm/mix/net.py:355-395` (`NetVMMixin.apply_deferred_netvm` is identical).

### Cross-repo variant check (`qubesidx.py`)
- **`qubesidx.py similar r43:qubes-core-admin/qubes/vm/dispvm.py:DispVM.use_preload`** checked hits:
  - `DispVM.get_preload` (`dispvm.py:856-885`): directly participates in this defect by catching only `asyncio.TimeoutError` (`dispvm.py:876`).
  - `DispVM.on_domain_unpaused` (`dispvm.py:671-683`): directly delegates to `await self.use_preload()` without catching errors.
  - `DispVM.on_domain_started_dispvm` (`dispvm.py:530-595`): wraps `wait_operational_preload` in `try/except` and propagates `QubesException` to `DispVM.start()`, which cleans up the failed preload; not vulnerable to the same orphan leak.
  - `DVMTemplateMixin.request_preload` (`dvmtemplate.py:723-766`), `on_domain_preload_dispvm_used` (`dvmtemplate.py:478-560`), `on_domain_loaded` (`dvmtemplate.py:65-122`), `remove_preload_excess` (`dvmtemplate.py:790-817`): do not call `apply_deferred_netvm()`.
- **`qubesidx.py query 'apply_deferred_netvm WaitForNetworkUplink preload unpause exception cleanup'`** checked hits (two sibling variants outside this chunk):
  1. `NetVMMixin.on_domain_started_net` (`r43` `qubes/vm/mix/net.py:346-357`; `r44` `net.py:342-353`): wraps `await vm.apply_deferred_netvm()` in `except (qubes.exc.QubesException, libvirt.libvirtError):`, omitting `subprocess.CalledProcessError` and `asyncio.TimeoutError`. If `qubes.WaitForNetworkUplink` fails/times out on one downstream VM (e.g., a compromised downstream VM refusing or exiting non-zero on `qubes.WaitForNetworkUplink`!), the uncaught exception aborts the `for vm in self.connected_vms:` loop and prevents network attachment for all remaining downstream VMs connected to that NetVM.
  2. `NetVMMixin.on_domain_unpaused_net` (`r43` `qubes/vm/mix/net.py:401-409`; `r44` `net.py:397-405`): calls `await self.apply_deferred_netvm()` with no exception handling, propagating `CalledProcessError` / `TimeoutError` out of `admin.vm.Unpause`.

### Confidence
- **Confidence:** `medium`
- **Rationale:** The unhandled exception propagation, skipped state cleanup (`preload-dispvm-in-progress`, `app.save()`, `domain-preload-dispvm-used`), `admin.vm.CreateDisposable` failure, and uncleaned running-DispVM leak are directly verified from `r43` and `r44` source code. Confidence is rated `medium` rather than `high` because (1) end-to-end exploitation relies on `preload-dispvm-max >= 1` (~15 GiB+ RAM default) plus a NetVM restart cycle (with attacker persistence across restart or an admin-triggered NetVM restart/switch) to arm `deferred-netvm-original`, (2) the exact Xen `vif` carrier/hotplug failure timing against `qubes.WaitForNetworkUplink` has not been verified live, and (3) security impact is cross-boundary DoS + dom0 VM/RAM leak rather than code execution or confidentiality bypass.
