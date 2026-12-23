# Chunk Q43-D-0080 Bug-Class Security Checklist

- **Chunk:** `Q43-D-0080` (`r43`, class `R43D`)
- **File & lines:** `qubes-core-admin/qubes/vm/dispvm.py:896-1014` (119 lines, 6 functions)
- **Functions covered:** `DispVM.use_preload` (897-931), `DispVM._preload_cleanup` (933-946), `DispVM._delete_domain` (948-967), `DispVM.cleanup` (969-987), `DispVM.start` (989-1010), `DispVM.create_qdb_entries` (1012-1014)

## a. C memory & integer safety
- **Checked:** `qubes-core-admin/qubes/vm/dispvm.py:896-1014` (pure Python 3 running in dom0 `qubesd`).
- **Findings:** Clean (N/A for C memory safety). No `ctypes`, CFFI, raw struct packing, manual buffer management, or integer truncation/allocation arithmetic exists in this chunk. Only numeric check is `delay < 0` (`dispvm.py:925`), where `delay` is a Python `float` validated by `on_feature_pre_set_preload_dispvm_delay` (`dvmtemplate.py:198-203`, `adminvm.py:419-424`) and comes from dom0-only features.

## b. Shared memory & double-fetch
- **Checked:**
  - `DispVM.create_qdb_entries` (`dispvm.py:1012-1014`): writes only static `"none"` to `self.untrusted_qdb` key `"/qubes-vm-persistence"` during `QubesVM.start()` (`qubesvm.py:1558`) while the domain is still `VIR_DOMAIN_START_PAUSED` (before `libvirt_domain.resume()` at `qubesvm.py:1566`). No reads from guest QubesDB, XenStore, or shared memory occur in this chunk.
  - Async TOCTOU / re-entrancy across `await` boundaries in `use_preload` (`dispvm.py:905-922`), `_delete_domain` (`dispvm.py:954-967`), `cleanup` (`dispvm.py:979-987`), and `start` (`dispvm.py:994-1010`).
- **Findings:** Clean for shared-memory/double-fetch. In `use_preload()`, `self.preload_requested = False` (`dispvm.py:909`) and `appvm.remove_preload_from_list([self.name], ...)` (`dispvm.py:918`) execute synchronously before `await self.apply_deferred_netvm()`, clearing `self.is_preload` before yielding. In `_delete_domain()`, `del self.app.domains[self]` (`dispvm.py:965`) executes synchronously immediately after checking `self not in self.app.domains` (`dispvm.py:963`) and before `await self.remove_from_disk()` (`dispvm.py:966`), preventing double deletion.

## c. Path, filename & filesystem safety
- **Checked:**
  - `DispVM._delete_domain` (`dispvm.py:966-967`): calls `await self.remove_from_disk()` (`qubesvm.py:2261-2285`, which runs `self.storage.remove()` and `shutil.rmtree(self.dir_path)`) and `self.app.save()` (`app.py:1198-1239`, atomic temp-file replacement via `qubes.utils.replace_file` with `0o660` permissions and file locking).
  - `DispVM.use_preload` (`dispvm.py:923`): calls `self.app.save()`.
- **Findings:** Clean. No untrusted paths, filenames, symlinks, or guest-controlled directory entries enter any function in this chunk. `self.dir_path` is constructed solely from dom0-validated VM names (`disp<dispid>` or admin-created names).

## d. Protocol framing & escaping
- **Checked:**
  - `DispVM.start` (`dispvm.py:997-1000`): formats `QubesException` message with dom0-validated `self.template.name`.
  - `DispVM._preload_cleanup` (`dispvm.py:943-946`) and `DispVM.use_preload` (`dispvm.py:918-920`): pass dom0-validated `[self.name]` to `remove_preload_from_list`, which serializes space-separated VM names into `preload-dispvm`.
  - `DispVM.create_qdb_entries` (`dispvm.py:1014`): writes constant `"/qubes-vm-persistence"` = `"none"`.
- **Findings:** Clean. No untrusted bytes, newlines, NULs, XML, desktop entries, regexes, or globs are formatted or parsed in this chunk.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - Direct calls in `dispvm.py:896-1014`: zero `subprocess`, `os.system`, `eval`, `exec`, or shell invocations.
  - Indirect qrexec call from `DispVM.use_preload` (`dispvm.py:911,921`) -> `NetVMMixin.apply_deferred_netvm` (`net.py:394-399`): invokes `self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root")` with hardcoded service name and user.
- **Findings:** Clean. No attacker-controlled arguments, flags, or environment variables are passed to commands or RPC invocations.

## f. Policy, authorization & state machine
- **Checked:**
  - Feature protection (`qubes/ext/admin.py:30-35`): `PROHIBITED_FEATURES` blocks `admin.vm.feature.Set`/`Remove` on `deferred-netvm-original`, `preload-dispvm`, `preload-dispvm-completed`, and `preload-dispvm-in-progress`; all `features-request` handlers (`core_features.py`, `supported_features.py`, `windows.py`, `services.py`) ignore these features and `"internal"`.
  - Admin API policies (`qubes-rpc-policy/90-default.policy`, `90-admin-default.policy.header`, `generate-admin-policy`): untrusted AppVMs can trigger `admin.vm.CreateDisposable` and `admin.vm.Start` via `@dispvm` qrexec services (`qubes.VMShell`, `qubes.VMExec`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.GetImageRGBA`), whereas `admin.vm.Unpause`, `admin.vm.Kill`, `admin.vm.Remove`, and `admin.vm.property.Set` require `admin-local-rwx`/`admin-global-rwx` (dom0-only by default).
  - `domain-unpaused` handler concurrency (`events.py:239-242`): `NetVMMixin.on_domain_unpaused_net` (`net.py:402-409`) and `DispVM.on_domain_unpaused` (`dispvm.py:672-683`) run via `asyncio.wait`; reversed MRO runs `NetVMMixin` first while `self.is_preload` is still `True` (so `apply_deferred_netvm()` returns early at `net.py:362`), and even if reversed `apply_deferred_netvm()` deletes `deferred-netvm-original` synchronously at `net.py:392` before awaiting.
  - `DispVM.start` (`dispvm.py:996-1010`): verifies `self.template.template_for_dispvms`; relies on `super().start()` returning early for non-Halted VMs (`qubesvm.py:1413-1414`), and only calls `_delete_domain()` on startup failure when `self.auto_cleanup` is `True` (preserving named disposables).
  - `DispVM.cleanup` (`dispvm.py:969-987`): not exposed as an Admin API method; only called by dom0 preload management paths on template-owned preloads.
  - `DispVM.use_preload` (`dispvm.py:897-931`): state-machine transition deletes `internal` (lines 907, 917) and clears `preload_requested` / `preload-dispvm` (lines 909, 918) before awaiting `self.apply_deferred_netvm()` (lines 911, 921), and only clears `preload-dispvm-in-progress` (lines 912, 922), saves `qubes.xml` (line 923), and fires `domain-preload-dispvm-used` (line 928) after it returns.
- **Findings:** **LEAD Q43-D-0080-01** (`dispvm.py:911,921`). An exception from `await self.apply_deferred_netvm()` leaves the disposable half-transitioned (unpaused, running, `internal` removed, `preload-dispvm-in-progress` still set, unsaved `qubes.xml`, no refill event, uncleaned and unreturned to caller). All other state-machine checks are clean.

## g. Network & firewall
- **Checked:**
  - `DispVM.use_preload` (`dispvm.py:911,921`) -> `NetVMMixin.apply_deferred_netvm` (`net.py:359-400`) -> `on_property_pre_set_netvm` (`net.py:600-632`), `on_property_set_netvm` (`net.py:634-656`), `on_net_domain_connect` (`net.py:658-662`), `reload_firewall_for_vm` (`net.py:506-525`), `qubes-core-agent-linux/qubes-rpc/qubes.WaitForNetworkUplink`, and `network/vif-route-qubes`.
  - Verified that when a NetVM (`sys-firewall`) shuts down while a preloaded disposable is paused, `on_domain_shutdown_net` (`net.py:313-330`) -> `detach_network` (`net.py:474-487`) sets `deferred-netvm-original`. Because `is_preload_outdated()` (`dispvm.py:449-481`) checks only volumes and properties, such a preload is still selected by `request_preload()`.
  - Verified that on successful `apply_deferred_netvm()`, old interface is detached, new interface is attached, `reload_connected_ips()` and `reload_firewall_for_vm()` run, and `deferred-netvm-original` is deleted. If `self.netvm` is stopped during `use_preload()`, `apply_deferred_netvm()` returns early at `net.py:373-377` without attaching an unfirewalled link (deferred until `netvm` starts).
  - Verified failure behavior when a compromised `netvm` (`sys-firewall`) restarts and either fails `vif-route-qubes` hotplug (`libvirtError` in `attachDevice`) or drops `vif` carrier so `qubes.WaitForNetworkUplink` exits `3` (`subprocess.CalledProcessError`).
- **Findings:** **LEAD Q43-D-0080-01** (`dispvm.py:911,921`). No firewall bypass or fail-open packet leak was found in this chunk (the stale-firewall preload issue in `is_preload_outdated()` is outside this chunk and already tracked as `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` / `qubes-issues#11372`).

## h. Error paths & resource exhaustion
- **Checked:**
  - `DispVM.use_preload` (`dispvm.py:897-931`): missing error handling around `await self.apply_deferred_netvm()` (lines 911, 921) combined with `DispVM.get_preload()` (`dispvm.py:876`) catching only `asyncio.TimeoutError` causes `CalledProcessError` / `libvirtError` / `QubesException` to abort `admin.vm.CreateDisposable` and leak an unpaused, running, uncleaned DispVM in dom0 (**LEAD Q43-D-0080-01**). Also checked `del self.features["internal"]` (lines 907, 917): raises `KeyError` if dom0 manually deleted `internal`, not reachable by untrusted qubes. Checked `domain-preload-dispvm-used` refill concurrency (`dvmtemplate.py:478-560`): bounded by `preload-dispvm-max` because `mark_preload()` updates `preload-dispvm` synchronously before awaiting `create_on_disk()`.
  - `DispVM._preload_cleanup` (`dispvm.py:933-946`): guards missing attributes; line 946 repeats `remove_preload_from_list([self.name])` redundantly (idempotent no-op, no leak or crash).
  - `DispVM._delete_domain` (`dispvm.py:948-967`): `asyncio.wait([self._domain_stopped_future])` does not re-raise exceptions from the stopped future; synchronous `del self.app.domains[self]` prevents double delete. Minor dom0-only error-path note: if `remove_from_disk()` raises, `self.app.save()` is skipped (unlike `vm_remove` in `api/admin.py:1381-1388`), not guest-triggerable under defaults.
  - `DispVM.cleanup` (`dispvm.py:969-987`): handles `QubesVMNotStartedError` cleanly for both `auto_cleanup=True` and `auto_cleanup=False`, and preserves the domain on unexpected `kill()` errors.
  - `DispVM.start` (`dispvm.py:989-1010`): bare `except:` catches `BaseException` including `asyncio.CancelledError` (which bypasses `QubesVM.start()`'s `except Exception:` at `qubesvm.py:1582`), kills and deletes failed `auto_cleanup=True` starts cleanly; `admin.vm.Start` also has `self.cancellable = False` (`qubes/api/__init__.py:178`).
- **Findings:** **LEAD Q43-D-0080-01** (`dispvm.py:911,921`). All other error paths and resource bounds in this chunk are clean under the Qubes OS threat model.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-admin`, `dispvm.py`, `use_preload`, `_preload_cleanup`, `_delete_domain`, `apply_deferred_netvm`, `deferred-netvm-original`, `WaitForNetworkUplink`, `preload-dispvm-in-progress`, and `qubes-vm-persistence`.
- **Relevant historical items reviewed:**
  - `QSB-047` (2019): default DispVM networking configuration (unrelated to `use_preload` deferred-netvm error handling).
  - `QSB-066` (2021): XML injection via `qubes.FeaturesRequest` (not applicable to this chunk; preload features are prohibited).
  - `ADV:04-HIGH-named-disposable-loses-inherited-firewall`: firewall loss across `qubesd` restart (outside this chunk).
  - `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` (`qubes-issues#11372` / `qubes-core-admin#1015`): stale firewall/tags in `DispVM.is_preload_outdated()` (outside lines 896-1014).
  - `ref/tracker/work/FINDINGS-EXP-U36-A2`: `r44`-only `AttributeError` on `TemplateVM` in `DispVM.start` / `_preload_cleanup` during deferred template switch (`active_template` is absent from `r43`).
- **Findings:** `LEAD Q43-D-0080-01` is not present in `history.tsv` or `ref/tracker/` (new finding).
