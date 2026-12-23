# Findings: Q44-G-0133 (`qubes-core-admin/qubes/vm/dispvm.py:881-1229`)

## LEAD Q44-G-0133-01 | qubes-core-admin/qubes/vm/dispvm.py:1206 | Permanent AB-BA deadlock in `qubesd` when a disposable halts or crashes during `DispVM.start()`

- **Trust boundary:** `guest -> dom0` (a compromised disposable guest, malicious guest kernel/initramfs, or a compromised peer qube triggering `@dispvm` services on a disposable template whose guest halts/crashes during startup -> dom0 `qubesd`, dom0 storage/LVM/dm-crypt resources, and `qrexec-daemon`/`qrexec-policy-exec`).
- **Call chain:**
  1. Untrusted guest invokes a default-allowed `@dispvm` service (`qubes.GetImageRGBA`, `qubes.OpenInVM`, `qubes.OpenURL` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:41,48,52`) -> `qrexec-daemon-common.c:139,171` (or `qrexec_policy_exec.py:310-313`) calls `admin.vm.CreateDisposable` then `admin.vm.Start` -> `QubesAdminAPI.vm_start` (`qubes/api/admin.py:1257`) -> `DispVM.start()` (`qubes/vm/dispvm.py:1191`) -> `QubesVM.start()` (`qubes/vm/qubesvm.py:1538`). (Also reached during background preload refill via `DispVM.gen_disposable(..., preload=True)` at `dispvm.py:1042`.)
  2. Inside `QubesVM.start()` (`qubesvm.py:1548-1549`), Task T acquires `self.startup_lock` and records `self.startup_task = asyncio.current_task()`. At `qubesvm.py:1690-1691` it sets `_domain_stopped_event_received = False` and `_domain_stopped_event_handled = False`, then resumes the domain (`qubesvm.py:1711`) and awaits `self.start_qrexec_daemon()` (`qubesvm.py:1720`) and `self.fire_event_async("domain-start")` (`qubesvm.py:1723` — which for preloads awaits guest RPCs `qubes.WaitForRunningSystem` and `qubes.WaitForSession` for up to `qrexec_timeout` = 60 s at `dispvm.py:712-757`, and for all disposables starts GUI/audio daemons).
  3. While Task T is still inside `QubesVM.start()` (lines 1711-1725), the booting guest shuts down or crashes (e.g., ACPI poweroff / Xen `SCHEDOP_shutdown`), or dom0 destroys it. Libvirt emits `VIR_DOMAIN_EVENT_STOPPED` -> `QubesVM.on_libvirt_domain_stopped()` (`qubesvm.py:1921-1937`) sets `_is_running = False`, `_power_state = "Halted"`, and spawns Task S = `QubesVM._domain_stopped_coro()` (`qubesvm.py:1939`).
  4. Task S acquires `self._domain_stopped_lock` (`qubesvm.py:1940`) and, **before** setting `self._domain_stopped_event_handled = True` (`qubesvm.py:1948`), calls `await self.cancel_start()` (`qubesvm.py:1944`).
  5. `QubesVM.cancel_start()` (`qubesvm.py:1524-1526`) cancels `self.startup_task` (Task T) and executes `await self.startup_task` while Task S still holds `self._domain_stopped_lock`.
  6. Inside Task T, `asyncio.CancelledError` is a `BaseException` (not `Exception`), so `QubesVM.start()`'s `except Exception:` (`qubesvm.py:1727`) does not catch it; `async with self.startup_lock:` exits (releasing `startup_lock`), and `CancelledError` propagates to `DispVM.start()` (`dispvm.py:1206`).
  7. `DispVM.start()` uses a **bare `except:`** (`dispvm.py:1206`), catching `CancelledError`! It executes `await self.kill()` (`dispvm.py:1215`). Because `startup_lock` is now unlocked, `cancel_start()` returns `False`, and because `_is_running` is `False`, `kill()` raises `QubesVMNotStartedError` (`qubesvm.py:2126`).
  8. `DispVM.start()` catches `QubesVMNotStartedError` (`dispvm.py:1216`) and, since `self.auto_cleanup` is `True`, calls `await self._delete_domain()` (`dispvm.py:1222`).
  9. `DispVM._delete_domain()` (`dispvm.py:1159-1160`) immediately removes the domain from `self.app.domains` (`del self.app.domains[self]`) and then awaits `self.remove_from_disk()`.
  10. `QubesVM.remove_from_disk()` (`qubesvm.py:2706-2707`) sees `self._domain_stopped_event_handled == False` and calls `await self._ensure_shutdown_handled()`, which blocks at `async with self._domain_stopped_lock:` (`qubesvm.py:1487`).
  11. **Permanent AB-BA deadlock:** Task S holds `_domain_stopped_lock` waiting for Task T (`await self.startup_task`), while Task T waits for `_domain_stopped_lock` held by Task S.
- **Attacker control and vulnerable code:**
  A guest running inside a disposable (during early boot before `qrexec-daemon` / `domain-start` finishes, or during the up-to-60 s `wait_operational_preload` window) controls its own power-off/crash/reboot hypercall (`SCHEDOP_shutdown`), which triggers `VIR_DOMAIN_EVENT_STOPPED` in dom0. Vulnerable code in `qubes-core-admin/qubes/vm/dispvm.py:1150-1161` and `1191-1223`:
  ```python
    async def _delete_domain(self) -> None:
        self._preload_cleanup()
        if not hasattr(self, "app"):
            return
        if self not in self.app.domains:
            return
        del self.app.domains[self]
        await self.remove_from_disk()
        self.app.save()
  ```
  ```python
    async def start(self, **kwargs):
        template = qubes.vm.qubesvm.get_active_template(self)
        try:
            if not template.template_for_dispvms:
                raise qubes.exc.QubesException(
                    "template for disposable ({}) needs to have "
                    "template_for_dispvms=True".format(template.name)
                )
            await self._update_ephemeral_storage()
            await super().start(**kwargs)
        except:
            if self not in self.app.domains:
                self.log.debug(
                    "Skipped startup failure handling as domain is not in "
                    "collection"
                )
                return
            try:
                self.log.info("Failed start, will kill the disposable")
                await self.kill()
            except qubes.exc.QubesVMNotStartedError:
                if self.auto_cleanup:
                    self.log.info(
                        "Failed startup of disposable with auto_cleanup=True "
                        "will delete the domain"
                    )
                    await self._delete_domain()
            raise
  ```
  Consequences of the deadlock:
  - Both `Task T` (`admin.vm.Start` handler, where `self.cancellable = False` at `qubes/api/__init__.py:227`) and `Task S` (`_domain_stopped_coro`) hang forever in `qubesd` until `qubesd` is restarted.
  - Because `del self.app.domains[self]` already executed at `dispvm.py:1159` before the hang at `dispvm.py:1160`, the domain is gone from `qubesd`'s domain list yet `domain-stopped`, `storage.stop()`, `domain-remove-from-disk`, `storage.remove()`, `shutil.rmtree(self.dir_path)`, `remove_logs()`, and `self.app.save()` **never execute**. Every occurrence permanently leaks LVM thin snapshots / dm-crypt ephemeral mappings, VM directories, open sockets/FDs, and stuck `qrexec-policy-exec` / `qrexec-daemon` worker processes (`qubesd_call` in `qrexec/utils.py:111` has no socket timeout).
  - For preloaded disposables (`gen_disposable(preload=True)` -> `dispvm.start()`), `DVMTemplateMixin.on_domain_preload_dispvm_used()` (`dvmtemplate.py:595`) also hangs forever inside `asyncio.gather(...)`.
- **Preconditions under Qubes OS defaults:**
  - Qubes OS 4.4 (`r44`) default configuration. No non-default policy required: any disposable whose guest powers off or crashes between `libvirt_domain.resume()` (`qubesvm.py:1711`) and the end of `QubesVM.start()` (`qubesvm.py:1725`) hits the deadlock.
  - Under Qubes OS defaults, a disposable template's root/private image is trusted until untrusted code runs in the disposable, so triggering this *from* an untrusted source requires either (a) a compromised template/disposable-template (or custom kernel/PVH/HVM disposable image), (b) a guest crash/OOM/panic induced during startup (e.g., via preloaded disposable startup or a guest-facing bug during boot), or (c) an external `xl destroy` / domain death during startup. Note that repeated hangs also act as a persistent dom0 resource leak / DoS when triggered repeatedly via `@dispvm` RPCs.
  - Unverified live on Qubes 4.4 (verified structurally from `r44` source and confirmed with a pure-Python asyncio control-flow model).
- **Decisive verification test:**
  Start an `auto_cleanup=True` `DispVM` via `admin.vm.Start` (or `DispVM.start()`), and deliver a libvirt `VIR_DOMAIN_EVENT_STOPPED` event (e.g., guest powers off or crashes) while `QubesVM.start()` is awaiting `start_qrexec_daemon()` or `fire_event_async("domain-start")`. Observe that: (1) `admin.vm.Start` never returns and `DispVM.start()` + `_domain_stopped_coro()` remain permanently pending with `_domain_stopped_lock.locked() == True`; (2) the disposable is already removed from `app.domains` while its LVM/file storage volumes are never stopped or removed (`storage.stop()` and `storage.remove()` never called) and `qubes.xml` still contains the stale entry until another `app.save()`.
- **Duplicate check:**
  - Not in `/srv/lanes/qubeswave/history.tsv` and no upstream GitHub issue or PR filed for `main` (`r44`).
  - Mentioned briefly as a code-reading remark (for `xl destroy` during a cherry-pick experiment on `release4.3`) in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/README.md:77-80` (for `QubesOS/qubes-core-admin#1045`, which only patches `release4.3`'s `DispVM.cleanup()`). The `r44` `DispVM.start()` bare-`except:` bug and guest-triggered mid-start shutdown/crash path have not been reported upstream.
- **r43 comparison:**
  `r43` does **not** have `cancel_start()` in `_domain_stopped_coro()` (`r43/qubes-core-admin/qubes/vm/qubesvm.py:1628-1650`), so `r43` does not have this exact `cancel_start()` -> `CancelledError` -> `_domain_stopped_lock` cycle (that was why `release4.3` rejected the cherry-pick in `#1045`). This is an `r44` regression introduced by `cancel_start()` combined with `DispVM.start()`'s bare `except:`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.start`: checked top hits including `DispVM.cleanup` (1163-1189), `QubesVM.start` (1538-1742), `QubesVM.kill` (2109-2140), `QubesVM.cancel_start` (1516-1529), `DispVM._delete_domain` (1150-1161). Notice `QubesVM.start` uses `except Exception as exc:` (not bare `except:`), so non-disposable VMs do not hit this cycle; only `DispVM.start()` uses bare `except:` and calls `_delete_domain()`.
  - `qubesidx.py query --tree r44 "cancel_start _domain_stopped_lock remove_from_disk deadlock"`: checked `QubesVM._domain_stopped_coro` (1939-1981), `QubesVM._ensure_shutdown_handled` (1483-1514), `QubesVM.remove_from_disk` (2693-2720), `DispVM.on_domain_shutdown` (860-869), `QubesVM.shutdown` (2021-2107). None of the other callers enter `remove_from_disk()` while `cancel_start()` awaits them.
- **Confidence:** `high` — every line of the lock cycle is deterministic in `r44` source and confirmed by exact asyncio control-flow tracing.

---

## LEAD Q44-G-0133-02 | qubes-core-admin/qubes/vm/dispvm.py:1073 | `DispVM.get_preload()` and `DispVM.use_preload()` mishandle guest `qubes.WaitForNetworkUplink` failure and non-usable unpause, leaking running disposables and stalling preload refill

- **Trust boundary:** `guest -> dom0` (a disposable guest whose `qubes.WaitForNetworkUplink` exits non-zero / hangs or whose `qrexec-agent` exits while paused -> dom0 `qubesd` preload state machine and disposable lifecycle).
- **Call chain:**
  1. Untrusted guest triggers an allowed `@dispvm` service (`90-default.policy:41,48,52`) -> `admin.vm.CreateDisposable` (`qubes/api/admin.py:1780`) -> `DispVM.from_appvm(appvm)` (`dispvm.py:963`) -> `appvm.request_preload()` (`dvmtemplate.py:757`) -> `dispvm.mark_preload_requested()` (`dispvm.py:1089`, removes `dispvm` from `appvm.features["preload-dispvm"]` and sets `preload_requested = True`) -> `await dispvm.get_preload()` (`dispvm.py:991, 1058`).
  2. Path A (`use_preload` -> `apply_deferred_netvm`): `get_preload()` calls `await self.unpause()` (`dispvm.py:1074`) -> `DispVM.on_domain_unpaused()` (`dispvm.py:858`) -> `await self.use_preload()` (`dispvm.py:1099`), or calls `await self.use_preload()` directly (`dispvm.py:1076`). Inside `use_preload()` (`dispvm.py:1110-1114`):
     - Deletes `self.features["internal"]` (`dispvm.py:1111`);
     - Sets `self.preload_requested = False` (`dispvm.py:1112`);
     - Calls `await self.apply_deferred_netvm()` (`dispvm.py:1113`), which when `deferred-netvm-original` is set (e.g. NetVM changed or restarted while the preload was paused) executes `await asyncio.wait_for(self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root"), timeout=10)` (`qubes/vm/mix/net.py:390-395`);
     - Only **after** `apply_deferred_netvm()` returns does `use_preload()` delete `self.features["preload-dispvm-in-progress"]` (`dispvm.py:1114`), call `self.app.save()` (`dispvm.py:1125`), and schedule `domain-preload-dispvm-used` refill (`dispvm.py:1129-1133`).
  3. Path B (`unpause` with `is_fully_usable() == False`): If the preloaded disposable is paused (`dispvm.py:1073`) and `self.is_fully_usable()` (`qubesvm.py:3107-3121`, checking `/var/run/qubes/qrexec.<name>`) is `False` (e.g. `qrexec-daemon` exited because the guest killed `qrexec-agent` before pause), `await self.unpause()` succeeds, `DispVM.on_domain_unpaused()` (`dispvm.py:856`) silently skips `self.use_preload()`, and `get_preload()` returns `True` (`dispvm.py:1077`)!
- **Attacker control and vulnerable code:**
  In Path A, `qubes.WaitForNetworkUplink` runs inside the disposable guest and exits `3` (`subprocess.CalledProcessError`) if the guest network interface fails to come up within 3 seconds (`qubes-core-agent-linux/qubes-rpc/qubes.WaitForNetworkUplink:13-21`), or times out after 10 s (`asyncio.TimeoutError`), or fails with `QubesException` if qrexec fails. Vulnerable code in `dispvm.py:1065-1087` and `dispvm.py:1108-1133`:
  ```python
        try:
            if not self.features.get("preload-dispvm-completed", False):
                self.log.info(
                    "Waiting preload completion with '%s' seconds timeout",
                    timeout,
                )
                async with asyncio.timeout(timeout):
                    await self.preload_complete.wait()
            if self.is_paused():
                await self.unpause()
            else:
                await self.use_preload()
            return True
        except asyncio.TimeoutError:
            self.log.warning(
                "Requested preloaded qube but failed to finish "
                "preloading after '%d' seconds, falling back to normal "
                "disposable",
                int(timeout),
            )
            # Delay to not affect this run.
            asyncio.ensure_future(self.delay(delay=2, coros=[self.cleanup()]))
            return False
  ```
  ```python
        if self.preload_requested:
            self.log.info("Using preloaded qube")
            if not appvm.features.get("internal", None):
                del self.features["internal"]
            self.preload_requested = False
            await self.apply_deferred_netvm()
            del self.features["preload-dispvm-in-progress"]
        else:
            ...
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
  What goes wrong:
  - On `CalledProcessError` or `QubesException` from `apply_deferred_netvm()`, neither `apply_deferred_netvm()`, `use_preload()`, nor `get_preload()` catches it. The exception aborts `use_preload()` after removing `dispvm` from the preload list and unpausing it, leaving `preload-dispvm-in-progress=True`, skipping `app.save()` and preload refill, and failing `admin.vm.CreateDisposable` while the unpaused disposable stays running and orphaned in dom0 (no client knows its name to call `admin.vm.Kill`).
  - Additionally, if `self.netvm` starts concurrently while `use_preload()` has already set `self.preload_requested = False` (`dispvm.py:1112`) and yields in `apply_deferred_netvm()`, `NetVMMixin.on_domain_started_net()` (`net.py:347-349`) can call `await vm.apply_deferred_netvm()` concurrently (because `deferred-netvm-original` is still present until `net.py:388`, or already deleted after `net.py:388` while `use_preload()` awaits `WaitForNetworkUplink`).
  - On Path B (`is_fully_usable() == False` during `unpause()`), `get_preload()` returns `True` without calling `use_preload()`, handing the caller a disposable that still has `internal=True`, `preload_requested=True`, `preload-dispvm-in-progress=True`, and unapplied `deferred-netvm-original`, and never triggers preload refill.
- **Preconditions under Qubes OS defaults:**
  - Preloaded disposables are enabled by default on Qubes OS 4.3/4.4 systems with >= ~15 GiB RAM (`preload-dispvm-max >= 1`).
  - Path A requires `deferred-netvm-original` to be set on the paused preloaded disposable (which happens whenever its NetVM shuts down/restarts or its `netvm` property is changed while paused) AND `qubes.WaitForNetworkUplink` to fail (exit 3, common under slow/broken uplink or compromised guest/NetVM).
  - Path B requires `qrexec-daemon` for the preloaded disposable to be absent when `unpause()` runs.
  - Unverified live (source-only analysis).
- **Decisive verification test:**
  1. Preload a disposable with `preload-dispvm-max=1`, restart or change its NetVM while paused so `deferred-netvm-original` is set, and make `qubes.WaitForNetworkUplink` exit non-zero (e.g. exit 3). Call `admin.vm.CreateDisposable` (or `qvm-run --dispvm=...`). Observe that `CreateDisposable` fails with an unhandled `CalledProcessError`, the previously preloaded disposable remains running and orphaned with `preload-dispvm-in-progress=1`, `qubes.xml` is not updated, and no preload refill runs.
  2. For Path B: stop the preloaded disposable's `qrexec-daemon` (or unlink its socket) while paused and call `admin.vm.CreateDisposable`. Observe `get_preload()` returning `True` while `internal=1`, `preload_requested=True`, and `deferred-netvm-original` remain untouched.
- **Duplicate check:**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`grep` for `use_preload`, `WaitForNetworkUplink`, `apply_deferred_netvm`, `on_domain_unpaused`): no prior advisory, issue, or PR covers uncaught `apply_deferred_netvm()` failure in `use_preload()`/`get_preload()` or `is_fully_usable()==False` bypass in `get_preload()`.
- **r43 comparison:**
  `r43` has the **exact same vulnerable code** in `r43/qubes-core-admin/qubes/vm/dispvm.py:856-931` (`get_preload` and `use_preload`) and `r43/qubes-core-admin/qubes/vm/mix/net.py` (`apply_deferred_netvm`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.use_preload` and `DispVM.get_preload`: checked `DispVM.on_domain_unpaused` (846-858), `DVMTemplateMixin.request_preload` (757-800), `DispVM.wait_operational_preload` (648-694). Note that `wait_operational_preload` explicitly catches `subprocess.CalledProcessError` and `asyncio.TimeoutError` (and wraps them in `QubesException`), whereas `apply_deferred_netvm()` / `use_preload()` does not.
  - `qubesidx.py query --tree r44 "apply_deferred_netvm domain-unpaused preload WaitForNetworkUplink"`: checked `NetVMMixin.on_domain_unpaused_net` (397-405), `NetVMMixin.apply_deferred_netvm` (355-395), `NetVMMixin.on_domain_started_net` (328-353). Note `on_domain_started_net` at `net.py:352` catches only `(QubesException, libvirtError)` — NOT `subprocess.CalledProcessError` or `asyncio.TimeoutError` from `WaitForNetworkUplink` either (sibling variant in `net.py:352`, outside this chunk).
- **Confidence:** `high` — error propagation and missing `use_preload()` call are directly verifiable from the Python source without race assumptions.

---

## LEAD Q44-G-0133-03 | qubes-core-admin/qubes/vm/dispvm.py:1174 | `DispVM.cleanup()` races `DispVM.start()` during `_update_ephemeral_storage()`, and `DispVM.start():1212` swallows exceptions as success

- **Trust boundary:** `guest -> dom0` (indirect DoS / dom0 storage/state corruption when untrusted guests trigger preload timeouts via `@dispvm` RPCs or concurrent preload refresh while an ephemeral-storage disposable starts -> dom0 `qubesd` and storage pool).
- **Call chain:**
  1. `DispVM.start()` (`dispvm.py:1191`) is invoked by `admin.vm.Start` (`admin.py:1257`) or `DispVM.gen_disposable(..., preload=True)` (`dispvm.py:1042`).
  2. At `dispvm.py:1204`, **before** `super().start()` acquires `self.startup_lock` (`qubesvm.py:1548`), `DispVM.start()` awaits `self._update_ephemeral_storage()` (`dispvm.py:498-540`), which asynchronously creates or resizes the `private-changes` volume (`await coro_maybe(changes.create())` at `dispvm.py:534`, `await self.storage.resize(...)` at `dispvm.py:540`) or removes it (`await coro_maybe(changes.remove())` at `dispvm.py:556`).
  3. Concurrently, `DispVM.cleanup()` (`dispvm.py:1163`, called from `get_preload()` timeout at `dispvm.py:1086`, `refresh_outdated_preload()` at `dvmtemplate.py:746`, or `remove_preload_excess()` at `dvmtemplate.py:851`) runs **without** holding `self.startup_lock`.
  4. `DispVM.cleanup()` calls `await self.kill()` (`dispvm.py:1175`) -> `cancel_start()` (`qubesvm.py:1519`) sees `self.startup_lock.locked() == False` and returns `False`; `kill()` raises `QubesVMNotStartedError`; `cleanup()` calls `await self._delete_domain()` (`dispvm.py:1182`), which removes `self` from `self.app.domains` and runs `remove_from_disk()` (`storage.remove()` + `rmtree(self.dir_path)`) **concurrently** with `_update_ephemeral_storage()` creating/resizing `private-changes`.
  5. When `_update_ephemeral_storage()` finishes, `DispVM.start()` proceeds to `await super().start()` (`dispvm.py:1205`), which checks `if self not in self.app.domains: raise QubesVMNotFoundError(self.name)` (`qubesvm.py:1551-1552`).
  6. `DispVM.start()` catches `QubesVMNotFoundError` in `except:` (`dispvm.py:1206`), sees `if self not in self.app.domains:` (`dispvm.py:1207`), and executes **`return`** (`dispvm.py:1212`) instead of `raise`, silently returning `None` (success) to `admin.vm.Start` and `gen_disposable()`.
- **Attacker control and vulnerable code:**
  Vulnerable code in `dispvm.py:1163-1189` and `dispvm.py:1204-1213`:
  ```python
    async def cleanup(self) -> None:
        self.log.info("Begin cleanup")
        if self not in self.app.domains:
            self.log.debug("Skipped cleanup as domain is not in collection")
            return
        try:
            await self.kill()
        except qubes.exc.QubesVMNotStartedError:
            if self.auto_cleanup:
                self.log.info(
                    "Cleanup of of disposable with auto_cleanup=True that isn't"
                    " running, will delete the domain"
                )
                await self._delete_domain()
        finally:
            if not self.auto_cleanup:
                self.log.info(
                    "Cleanup of disposable with auto_cleanup=False, will delete"
                    " the domain"
                )
                await self._delete_domain()
  ```
  ```python
            await self._update_ephemeral_storage()
            await super().start(**kwargs)
        except:
            if self not in self.app.domains:
                self.log.debug(
                    "Skipped startup failure handling as domain is not in "
                    "collection"
                )
                return
  ```
  Two defects compound here:
  - `_update_ephemeral_storage()` runs outside `self.startup_lock` while `cleanup()` also does not acquire `self.startup_lock`, creating an unlocked race window where `remove_from_disk()` tears down volumes/dir concurrently with `private-changes` creation/resize (potentially leaking an orphaned `private-changes` LV/file created after `storage.remove()`).
  - `DispVM.start():1212` changed `r43`'s `raise` (`r43/dispvm.py:1004`) to `return`, swallowing every exception whenever `self not in self.app.domains`, so `admin.vm.Start` replies `0\0` (success) for a deleted, failed disposable.
- **Preconditions under Qubes OS defaults:**
  - Requires `ephemeral-storage` enabled on the disposable or disposable template (new in Qubes 4.4) for the `_update_ephemeral_storage()` creation/resize race window; the `return`-instead-of-`raise` exception swallowing at `dispvm.py:1212` triggers whenever any `DispVM` is removed from `app.domains` before or during a failed `DispVM.start()` (e.g., via `cleanup()` or `admin.vm.Remove`).
  - Primitives are largely reliability / dom0 storage-leak bugs (lower direct security severity under default policies unless combined with guest-triggered preload timeout/churn).
  - Unverified live (source-only analysis).
- **Decisive verification test:**
  Pause inside `_update_ephemeral_storage()` during `DispVM.start()` on an `auto_cleanup=True` disposable with `ephemeral-storage=1`, invoke `DispVM.cleanup()`, then resume `_update_ephemeral_storage()`. Observe that: (1) `cleanup()` deletes the domain and removes storage concurrently with `changes.create()`, leaving a stray `private-changes` volume if created after `storage.remove()`; and (2) `DispVM.start()` returns `None` instead of raising `QubesVMNotFoundError`.
- **Duplicate check:**
  New for `r44`. `QubesOS/qubes-core-admin#1045` (`proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock`) targets `release4.3` (which lacked `cancel_start()` and lacked `ephemeral-storage`); neither `_update_ephemeral_storage()` running outside `startup_lock` nor `r44`'s `dispvm.py:1212` `return`-swallowing-exceptions has been reported in `history.tsv` or `ref/tracker/`.
- **r43 comparison:**
  `r43` does not have `_update_ephemeral_storage()`, and `r43/qubes-core-admin/qubes/vm/dispvm.py:1003-1004` properly executes `raise` (not `return`) when `self not in self.app.domains`. Both parts of this lead are `r44`-specific (while `r43` separately has `#1045`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.cleanup`: checked `QubesAdminAPI.vm_remove` (`qubes/api/admin.py:1804`), which properly wraps domain deletion in `async with self.dest.startup_lock:`, unlike `DispVM.cleanup()` and `DispVM._update_ephemeral_storage()`.
  - `qubesidx.py query --tree r44 "cancel_start _domain_stopped_lock remove_from_disk deadlock"`: checked `QubesVM.start` (`qubesvm.py:1548`), `Qubes.stop_storage` (`app.py:1877`), which both hold `startup_lock`.
- **Confidence:** `medium` — the race and exception-swallowing behavior are certain from source inspection, while direct cross-boundary security impact (beyond reliability / stray volume leak) is limited under defaults.

---

## LEAD Q44-G-0133-04 | qubes-core-admin/qubes/vm/dispvm.py:1033 | `DispVM.gen_disposable()` lacks rollback when `create_on_disk()` fails (and still omits `firewall.save()`)

- **Trust boundary:** `guest -> dom0` (untrusted guest driving repeated/concurrent `@dispvm` creation under low disk/thin-pool space -> dom0 `qubesd` domain list / preload queue poisoning; and for the unmerged firewall persistence defect, `disposable guest -> network` bypassing dom0 firewall after `qubesd` restart).
- **Call chain:**
  1. Untrusted guest invokes any allowed `@dispvm` service (`90-default.policy:41,48,52`) -> `admin.vm.CreateDisposable` (`admin.py:1780`) -> `DispVM.from_appvm()` (`dispvm.py:995`) -> `DispVM.gen_disposable()` (`dispvm.py:1019`), or preload refill via `DVMTemplateMixin.on_domain_preload_dispvm_used()` (`dvmtemplate.py:597`) -> `DispVM.from_appvm(self, preload=True)` -> `DispVM.gen_disposable(..., preload=True)`.
  2. `gen_disposable()` adds `dispvm` to `app.domains` (`dispvm.py:1034`), calls `dispvm.mark_preload()` if `preload` (`dispvm.py:1037`, adding `dispvm.name` to `appvm.features["preload-dispvm"]` and setting `preload-dispvm-in-progress=True`), and then executes `await dispvm.create_on_disk()` (`dispvm.py:1038`) **with no `try/except` rollback**.
- **Attacker control and vulnerable code:**
  Vulnerable code in `dispvm.py:1033-1044` (contrast `QubesAdminAPI._vm_create` at `qubes/api/admin.py:1735-1741`, which wraps `create_on_disk()` in `try: ... except: del self.app.domains[vm]; raise`):
  ```python
        app = appvm.app
        dispvm = app.add_new_vm(
            cls, template=appvm, auto_cleanup=True, **kwargs
        )
        if preload:
            dispvm.mark_preload()
        await dispvm.create_on_disk()
        # Save before a possible unclean shutdown.
        app.save()
        if preload:
            await dispvm.start()
            # Start method saves the qubes.xml.
        return dispvm
  ```
  What goes wrong:
  1. **Missing `create_on_disk()` rollback (new):** If `await dispvm.create_on_disk()` raises (e.g., `StoragePoolException` / `OSError` / `ENOSPC` / `domain-create-on-disk` hook error), `QubesVM.create_on_disk()` removes the partial disk files/directory (`qubesvm.py:2679-2688`), but `gen_disposable()` leaves `dispvm` registered in `app.domains` AND (when `preload=True`) listed in `appvm.features["preload-dispvm"]` with `preload-dispvm-in-progress=True` and `preload-dispvm-completed` unset. The next unrelated `app.save()` persists this broken ghost disposable into `qubes.xml`. Worse, if `preload=True`, the broken ghost disposable occupies a `preload-dispvm` slot: when the next caller invokes `from_appvm()` -> `request_preload()` -> `get_preload()`, `get_preload()` blocks for `1.2 * qrexec_timeout` (default **72 seconds**) awaiting `self.preload_complete.wait()` on a disposable that was never even started!
  2. **Missing `dispvm.firewall.save()` (known duplicate):** `DispVM.__init__` clones `template.firewall` into memory (`dispvm.py:441`) before `self.dir_path` exists, and `gen_disposable()` never calls `dispvm.firewall.save()` after `create_on_disk()`. Thus preloaded disposables and any disposable surviving a `qubesd` restart silently lose inherited firewall rules and revert to `0 accept` (already reported in `QubesOS/qubes-issues#11318`, `QubesOS/qubes-core-admin#1000`, `ADV:04-HIGH-named-disposable-loses-inherited-firewall`, still unmerged in `r44`).
- **Preconditions under Qubes OS defaults:**
  - Any condition causing `create_on_disk()` to fail (thin-pool/disk exhaustion, storage backend error, or `domain-create-on-disk` extension error) while a guest triggers `@dispvm` creation or preload refill.
  - Unverified live (source-only analysis).
- **Decisive verification test:**
  Make `dispvm.create_on_disk()` raise `StoragePoolException` (or `OSError`) during `DispVM.gen_disposable(appvm, preload=True)`. Observe that: (1) `dispvm` remains in `app.domains` and in `appvm.features["preload-dispvm"]` with no on-disk directory; and (2) a subsequent `DispVM.from_appvm(appvm)` selects this ghost entry in `request_preload()` and stalls for `int(qrexec_timeout * 1.2)` seconds in `get_preload()` before timing out.
- **Duplicate check:**
  - The missing `create_on_disk()` rollback is **new** (not in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`).
  - The missing `firewall.save()` is a **known open issue** (`ADV:04-HIGH-named-disposable-loses-inherited-firewall`, `QubesOS/qubes-issues#11318`, open PR `QubesOS/qubes-core-admin#1000`), noted for completeness because it remains unfixed in `r44`.
- **r43 comparison:**
  `r43` has the **exact same code** in `r43/qubes-core-admin/qubes/vm/dispvm.py:833-844` (missing both `create_on_disk()` rollback and `firewall.save()`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/dispvm.py:DispVM.gen_disposable` and `qubesidx.py query --tree r44 "add_new_vm create_on_disk rollback delete on failure"`: checked `QubesAdminAPI._vm_create` (`qubes/api/admin.py:1735-1741`), which **does** wrap `create_on_disk()` in `try: ... except: del self.app.domains[vm]; raise`, confirming `DispVM.gen_disposable()` is the inconsistent outlier.
- **Confidence:** `medium` — the missing rollback and 72 s preload stall are certain from code inspection, though triggering `create_on_disk()` failure requires storage/disk failure or exhaustion.
