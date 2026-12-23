# Security Audit Leads — Q44-G-0136

Chunk: `Q44-G-0136` (`qubes-core-admin/qubes/vm/qubesvm.py:1225-2107`, tree `r44`).

## LEAD Q44-G-0136-01 | qubes-core-admin/qubes/vm/qubesvm.py:1732 | start() self-cancels via async_shield(self.kill()) -> cancel_start(), leaving failed untrusted VMs running and breaking teardown

- **Trust boundary**: `guest -> dom0` (compromised AppVM, DispVM, TemplateVM, StandaloneVM, or downstream AppVM triggering failure during `NetVM.start()` or its own `start()`).
- **Exact call chain**:
  - Path A (failed `start()` cleanup self-cancellation): `admin.vm.Start` (`qubes-core-admin/qubes/api/admin.py:1257`) or `QubesVM.run_service` (`qubesvm.py:2306`) or `QubesVM.start` netvm chain (`qubesvm.py:1613`) -> `QubesVM.start` (`qubesvm.py:1538-1742`, acquires `self.startup_lock` at `:1548`, sets `self.startup_task = asyncio.current_task()` at `:1549`) -> exception in lines `1693-1726` (e.g., `qubes/vm/mix/net.py:349,390-395` `apply_deferred_netvm` raising `asyncio.TimeoutError` or `subprocess.CalledProcessError` uncaught by `net.py:352`; `qubes/vm/dispvm.py:676,688,756` raising `QubesException`; `qubesvm.py:1702,2662` raising `QubesException`; or `qubesvm.py:2634` raising `QubesVMError` on guest qrexec timeout) -> `QubesVM.start` `except Exception` (`qubesvm.py:1727-1735`) -> `qubes.utils.async_shield(self.kill())` (`qubesvm.py:1732`, `qubes/utils.py:604-619`) -> `QubesVM.kill` (`qubesvm.py:2117`) -> `QubesVM.cancel_start` (`qubesvm.py:1516-1529`).
  - Path B (`_domain_stopped_coro` aborts outside `try:`): guest stops/crashes/reboots during startup -> `Qubes._domain_event_callback` (`qubes/app.py:1942`) -> `on_libvirt_domain_lifecycle` (`qubesvm.py:1849`) -> `on_libvirt_domain_stopped` (`qubesvm.py:1937`) -> `_domain_stopped_coro` (`qubesvm.py:1944`) -> `cancel_start()` (`qubesvm.py:1516-1529`).
  - Path C (`CancelledError` wedges `_power_state = "Transient"`): `shutdown()` (`qubesvm.py:2033`) or `kill()` (`qubesvm.py:2117`) -> `cancel_start()` cancels `start()` while awaiting `domain-pre-start` / `storage.verify` / `netvm.start` / `request_mem` / `storage.start` / `domain-pre-spawn` (`qubesvm.py:1577-1647`) -> `CancelledError` (`BaseException`) bypasses `except Exception` at `:1583,1624,1679`.
- **Attacker control and vulnerable code**:
  - An untrusted guest controls whether it responds to `qrexec-agent` startup (`start_qrexec_daemon`, `qubesvm.py:1720,2634`), whether it hangs or fails `qubes.WaitForNetworkUplink` when its NetVM starts with a deferred netvm change (`qubes/vm/mix/net.py:349,390-395`), whether it fails `qubes.WaitForRunningSystem`/`qubes.WaitForSession` during disposable preloading (`qubes/vm/dispvm.py:663-694,756`), and when it powers off/crashes/reboots during startup.
  - Vulnerable code verbatim (`qubes-core-admin/qubes/vm/qubesvm.py:1516-1529`, `1727-1735`, `1940-1950`):
    ```python
    async def cancel_start(self) -> bool:
        if self.startup_task is None:
            return False
        if not self.startup_lock.locked():
            return False
        if self.startup_task.done():
            return False
        self.log.info("Cancelling domain startup")
        self.startup_task.cancel()
        try:
            await self.startup_task
        except (qubes.exc.QubesVMError, asyncio.CancelledError):
            pass
        return True
    ```
    ```python
            except Exception as exc:  # pylint: disable=bare-except
                await qubes.utils.async_shield(
                    self.notify_failed_startup(exc=exc)
                )
                # This avoids losing the exception if an exception is
                # raised in self.kill(), because the vm is not
                # running or paused
                try:
                    await qubes.utils.async_shield(self.kill())
                except qubes.exc.QubesVMNotStartedError:
                    pass
                raise
    ```
    ```python
    async def _domain_stopped_coro(self, detail):
        async with self._domain_stopped_lock:
            assert not self._domain_stopped_event_handled

            # In case domain stop was triggered outside of qubesd.
            await self.cancel_start()

            # Set this immediately such that we don't generate events twice if
            # an exception gets thrown.
            self._domain_stopped_event_handled = True

            try:
    ```
  - **What goes wrong**:
    1. When `start()` enters `except Exception` at `:1727`, `self.startup_task` is still the active `start()` task and `self.startup_lock` is still locked. `async_shield(self.kill())` creates a child task for `self.kill()`, which immediately calls `self.cancel_start()` (`:2117`). `cancel_start()` sees `startup_task` running and `startup_lock.locked() == True`, so it calls `self.startup_task.cancel()` and awaits `self.startup_task`.
    2. Inside `start()`, `qubes.utils.async_shield` (`qubes/utils.py:612-619`) suppresses `CancelledError`, hits `InvalidStateError` on `awaitable.result()` because `kill()` is still awaiting `startup_task`, and immediately returns `None`. `start()` therefore re-raises `exc` and releases `self.startup_lock` **before `kill()` has called `self.libvirt_domain.destroy()`** (this occurs even on `QubesVMError`, e.g., any untrusted guest timing out qrexec startup).
    3. When `cancel_start()` resumes from `await self.startup_task`, it only catches `(qubes.exc.QubesVMError, asyncio.CancelledError)`. For any non-`QubesVMError` exception (such as `asyncio.TimeoutError` or `subprocess.CalledProcessError` from `net.py:349,390`, `QubesException` from `qubesvm.py:1702,2662` or `dispvm.py:756`, or `libvirt.libvirtError`), `cancel_start()` propagates `exc` and **aborts `self.kill()` before `self.libvirt_domain.destroy()` runs**, leaving the failed Xen domain alive and running while `start()` reported failure and fired `domain-start-failed`.
    4. In `_domain_stopped_coro` (`:1944`), `await self.cancel_start()` sits outside the `try:` block (`:1950`). If a guest stops/crashes/reboots while `start()` failed with a non-`QubesVMError` exception, `_domain_stopped_coro` aborts before setting `_domain_stopped_event_handled = True`, before calling `libvirt_domain.destroy()` (on reboot), before firing `domain-stopped` (`storage.stop()`) and `domain-shutdown` (`DispVM._delete_domain()`), and before calling `end_lifecycle_waiter(event="STOPPED")` (hanging any `STOPPED` waiter).
    5. In `start()` lines `1574-1689`, `self._power_state` is set to `"Transient"` at `:1574`, but `except Exception:` at `:1583,1624,1679` does not catch `asyncio.CancelledError` (`BaseException` in Python 3.8+). If `cancel_start()` cancels `start()` while awaiting a slow/stalled `netvm.start()`, `storage.verify()`, `request_mem()`, `storage.start()`, or `domain-pre-spawn`, `self._power_state` remains permanently `"Transient"` (never refreshed by `set_power_state` at `:3034`), wedging `start()`, `shutdown()`, `kill()`, and `remove_from_disk()`, and skipping `storage.stop()` and `qmemman_client.close()` (`:1629`).
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS 4.4 (`r44`) configuration; no non-default flags required for the `QubesVMError` early-return race (any guest refusing `qrexec-agent` connection during boot), the `CancelledError` `"Transient"` wedge (any `shutdown`/`kill` during startup while awaiting a stalled `netvm.start()`), or the `net.py:apply_deferred_netvm` `TimeoutError`/`CalledProcessError` path (occurs whenever a running downstream qube has a deferred netvm update when `sys-firewall` starts).
  - Preloaded disposables (`DispVM.start` at `dispvm.py:1215`) have an outer fallback `await self.kill()`, so `DispVM` does not leave the domain alive on `QubesException` alone (though `QubesVM.start` still leaks a concurrent background `kill()` task that crashes with an unretrieved task exception); non-`DispVM` `QubesVM` instances (`AppVM`, `StandaloneVM`, `TemplateVM`, `sys-firewall`) have no outer fallback.
  - Verified asyncio semantics in local Python 3 reproduction of `async_shield` + `cancel_start`; not executed on a live Xen/libvirt Qubes host.
- **Decisive verification observation**:
  - When `QubesVM.start()` raises a non-`QubesVMError` exception inside lines `1693-1726` (e.g., `TimeoutError` from `domain-start` or `QubesException` from `start_qubesdb()`), verify that (a) `start()` returns while `libvirt_domain.destroy()` has not been called, (b) the background `kill()` task terminates with an unhandled exception in `cancel_start()` without ever calling `libvirt_domain.destroy()`, and (c) on a `QubesVMError` (qrexec timeout), `start()` raises and releases `startup_lock` before `libvirt_domain.destroy()` runs. For the `CancelledError` path, cancel `start()` via `shutdown()` while blocked in `netvm.start()` or `storage.start()` and observe `vm.get_power_state() == "Transient"` afterward with `shutdown()` failing and subsequent `start()` silently returning `self` without booting the VM.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (0 matches for `cancel_start`, `async_shield`, `startup_task`, or `start()` self-cancellation).
- **Other tree (`r43`) check**:
  - **Not present in `r43`**. `r43` (`qubesvm.py:1397-1600`) lacks `cancel_start()`, `self.startup_task`, `async_shield(self.kill())`, and cached `self._power_state = "Transient"`. This is a regression introduced in `r44`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.cancel_start:1516` and `QubesVM.start:1538` checked: `DispVM.start` (`qubes/vm/dispvm.py:1191-1223`, has outer `await self.kill()` after `super().start()` returns), `QubesVM.kill` (`qubesvm.py:2109-2140`, calls `cancel_start()`), `QubesVM.shutdown` (`qubesvm.py:2021-2107`, calls `cancel_start()`), `QubesVM._domain_stopped_coro` (`qubesvm.py:1939-1981`, calls `cancel_start()` outside `try:`).
  - `qubesidx.py query "async_shield cancel task startup_lock kill cleanup"` checked: `qubes/utils.py:604-619` (`async_shield` — root helper that suppresses `CancelledError` and returns `None` on `InvalidStateError`), `qubes/backup.py:810-823` (`Backup._cancel_on_error` — cancels a distinct `previous_task`, not self), `qubes/app.py:1871-1896` (`Qubes.stop_storage` — awaits `startup_lock`, clean). No other callers in `r44` wrap `self.kill()` in `async_shield()`.
- **Confidence**: `high` — exact asyncio control-flow bug verified directly from source and pure-Python asyncio execution of the exact `async_shield` / `cancel_start` / `start` logic.

---

## LEAD Q44-G-0136-02 | qubes-core-admin/qubes/vm/qubesvm.py:2100 | Guest-timed poweroff during shutdown() permanently wedges VM _power_state at 'Running' and breaks DispVM disk cleanup

- **Trust boundary**: `guest -> dom0` (any untrusted AppVM, DispVM, TemplateVM, StandaloneVM, NetVM, or USBVM attacking dom0 `qubesd` VM lifecycle state).
- **Exact call chain**:
  - `admin.vm.Shutdown` (`qubes-core-admin/qubes/api/admin.py:1274-1287`) -> `QubesVM.shutdown` (`qubesvm.py:2021-2107`) sets `old_power_state = self._power_state` (`:2044`), sets `self._power_state = "Halting"` (`:2057`), enters `change_libvirt_state(event="STOPPED", wait=wait, timeout=timeout)` (`:2069`), runs `xl shutdown -F <name>` (`:2072`).
  - Concurrently, guest powers off -> Xen destroys domain -> libvirt emits `VIR_DOMAIN_EVENT_STOPPED` -> `Qubes._domain_event_callback` (`qubes/app.py:1942`) -> `on_libvirt_domain_lifecycle` (`qubesvm.py:1849`) -> `on_libvirt_domain_stopped` (`qubesvm.py:1921-1937`, sets `self._is_running = False`, `self._power_state = "Halted"`) -> `_domain_stopped_coro` (`qubesvm.py:1939-1981`, awaits `domain-stopped`/`storage.stop()` and `domain-shutdown`/`DispVM._delete_domain()` before `end_lifecycle_waiter("STOPPED")` at `:1978`).
  - `QubesVM.shutdown` catches `asyncio.TimeoutError` (`:2086`) or `subprocess.CalledProcessError` (`:2088`) -> outer `except Exception` (`:2099-2104`) overwrites `self._power_state = old_power_state` (`"Running"`).
- **Attacker control and vulnerable code**:
  - When dom0 runs `qvm-shutdown --wait <vm>` (e.g., normal VM shutdown, TemplateVM update shutdown, or `qvm-shutdown --all --wait`), `xl shutdown -F <vm>` writes `/control/shutdown = poweroff` to the guest's XenStore, giving the untrusted guest the exact start timestamp of `shutdown_timeout` (default 60s).
  - The guest controls when it actually powers off (`poweroff -f` / `SCHEDOP_shutdown(SHUTDOWN_poweroff)`). By waiting until `shutdown_timeout - delta` (where `delta` is shorter than `storage.stop()` + `domain-stopped` + `domain-shutdown` duration, typically 0.5–3s for LVM thin/ephemeral teardown), the guest ensures `on_libvirt_domain_stopped` runs and sets `_power_state = "Halted"` and `_is_running = False`, while `_domain_stopped_coro` is still inside `await self.fire_event_async("domain-stopped")` (`storage.stop()`) when `shutdown_timeout` expires.
  - Even with `wait=False`, if the guest stops between `shutdown()` line `2035` (`is_halted()`) and `xl shutdown -F` looking up the domain (during `domain-pre-shutdown` or subprocess spawn), `on_libvirt_domain_stopped` sets `"Halted"` and `xl` exits non-zero (`CalledProcessError`).
  - Vulnerable code verbatim (`qubes-core-admin/qubes/vm/qubesvm.py:2044`, `2069-2104`, `3034-3035`):
    ```python
        old_power_state = self._power_state
        try:
            ...
            try:
                async with self.change_libvirt_state(
                    event="STOPPED", wait=wait, timeout=timeout
                ):
                    proc = await asyncio.create_subprocess_exec(
                        *command,
                        stdin=asyncio.subprocess.DEVNULL,
                        stdout=asyncio.subprocess.PIPE,
                        stderr=asyncio.subprocess.STDOUT,
                    )
                    stdout, _ = await proc.communicate()
                    await proc.wait()
                    if proc.returncode:
                        raise subprocess.CalledProcessError(
                            proc.returncode,
                            command,
                            output=stdout,
                        )
            except asyncio.TimeoutError:
                raise qubes.exc.QubesVMShutdownTimeoutError(self)
            except subprocess.CalledProcessError as e:
                ...
                raise qubes.exc.QubesVMShutdownTimeoutError(self)

        except Exception as ex:
            self._power_state = old_power_state
            await self.fire_event_async(
                "domain-shutdown-failed", reason=str(ex)
            )
            raise
    ```
    ```python
    def set_power_state(self):
        ...
        if self._power_state not in [None, "NA"]:
            return
    ```
  - **What goes wrong**:
    1. Line `2100` unconditionally assigns `self._power_state = old_power_state` (`"Running"`), overwriting the `"Halted"` state already set by `on_libvirt_domain_stopped` (`:1928`) while `self._is_running` remains `False`.
    2. `_domain_stopped_coro` never sets `self._power_state = "Halted"` again, and `set_power_state()` (`:3034`) never queries libvirt while `self._power_state not in [None, "NA"]`.
    3. The halted VM is **permanently wedged** in `qubesd` until `qubesd` is restarted:
       - `start()` (`:1555`) checks `if self.get_power_state() != "Halted": return self` and silently refuses to start the VM.
       - `kill()` (`:2119`) checks `if not self.is_running() and not self.is_paused(): raise QubesVMNotStartedError` and refuses to kill it.
       - `shutdown()` (`:2035`) sees `is_halted() == False`, runs `xl shutdown -F` on the dead domain (fails), and restores `old_power_state = "Running"` again.
       - `remove_from_disk()` (`:2695`) raises `QubesVMNotHaltedError`.
    4. For a `DispVM` (`auto_cleanup=True`), when `_domain_stopped_coro` subsequently fires `domain-shutdown` -> `DispVM.on_domain_shutdown` (`qubes/vm/dispvm.py:869`) -> `_delete_domain()` (`dispvm.py:1159-1161`), it executes `del self.app.domains[self]`, then `await self.remove_from_disk()` raises `QubesVMNotHaltedError` because `is_halted()` is `False`, leaking the disposable's storage volumes on disk and skipping `self.app.save()` (desynchronizing in-memory `app.domains` from `qubes.xml`).
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS 4.4 (`r44`) configuration; triggered by any compromised guest during `qvm-shutdown --wait` (or `qvm-shutdown` racing `xl` spawn).
  - Assumes `storage.stop()` + `domain-stopped` takes non-zero wall time (typically hundreds of milliseconds to seconds on LVM thin / ephemeral dm-crypt) so the guest can reliably land its poweroff inside the timeout window after seeing `/control/shutdown` in XenStore.
  - Verified asyncio state transition logic in Python; not tested on live Xen/libvirt.
- **Decisive verification observation**:
  - Invoke `vm.shutdown(wait=True, timeout=T)` while the guest delays poweroff so `on_libvirt_domain_stopped` fires just before `T` while `storage.stop()` completes just after `T`. Verify that after `QubesVMShutdownTimeoutError` and `_domain_stopped_coro` finish: `vm._is_running` is `False`, `vm.get_power_state()` permanently returns `"Running"`, `vm.start()` returns without starting the Xen domain, `vm.kill()` raises `QubesVMNotStartedError`, and for a `DispVM`, `_delete_domain()` raises `QubesVMNotHaltedError` leaving its volumes on disk after removing it from `app.domains`.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (0 hits for `old_power_state` or `shutdown()` overwriting `"Halted"`).
- **Other tree (`r43`) check**:
  - **Not present in `r43`**. `r43` (`qubesvm.py:1663-1705`) did not cache `self._power_state` and did not restore `old_power_state` in `shutdown()`. Regression introduced in `r44`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.shutdown:2021` checked: `QubesVM.kill` (`qubesvm.py:2128-2139`, sets `self._power_state = "Halted"` on `VIR_ERR_OPERATION_INVALID` and `None` on other `libvirtError`, so it does not restore `"Running"`), `AdminVM.shutdown`, `RemoteVM.shutdown`, `QubesAdminAPI.vm_shutdown`.
  - `qubesidx.py query "restore old power_state exception handler shutdown timeout"` checked: `QubesVM.set_power_state` (`qubesvm.py:2846-3055`, line `3034` cache lock-in confirms the permanent wedge), `QubesVM._domain_stopped_coro` (`:1939-1981`). No other function saves and restores `old_power_state` across an async yield.
- **Confidence**: `high` — deterministic guest-observable timing trigger (`/control/shutdown` -> wide `storage.stop()` window) and verified state-machine lock-in at `qubesvm.py:2100` and `:3034`.

---

## LEAD Q44-G-0136-03 | qubes-core-admin/qubes/vm/qubesvm.py:1790 | Unbounded change_libvirt_state() wait for PMSUSPENDED and missing waiter cleanup on STOPPED allows an HVM guest to hang host suspend indefinitely

- **Trust boundary**: `guest -> dom0` (compromised HVM qube such as default `sys-net`, `sys-usb`, or any HVM AppVM/StandaloneVM attacking dom0 `qubesd` and host S3 suspend).
- **Exact call chain**:
  - Host sleep / `systemd-sleep` -> `internal.SuspendPre` (`qubes-core-admin/qubes/api/internal.py:294,371-373`: `coros.append(asyncio.create_task(vm.suspend()))` then `await asyncio.wait(coros)` with no timeout) or `admin.vm.Suspend` (`qubes/api/admin.py:1323`) -> `QubesVM.suspend` (`qubesvm.py:2142-2186`, line `:2172` `async with self.change_libvirt_state(event="PMSUSPENDED"): self.libvirt_domain.pMSuspendForDuration(...)`) -> `QubesVM.change_libvirt_state` (`qubesvm.py:1790-1809`, `timeout=None`).
  - If the guest instead powers off/crashes/is killed: `on_libvirt_domain_stopped` (`qubesvm.py:1921`) -> `_domain_stopped_coro` (`qubesvm.py:1939-1981`) only calls `self.end_lifecycle_waiter(event="STOPPED")` (`:1978,1980`) and never wakes or fails `_lifecycle_waiter["PMSUSPENDED"]`, `["SUSPENDED"]`, `["RESUMED"]`, or `["STARTED"]`.
- **Attacker control and vulnerable code**:
  - On default Qubes OS, `sys-net` and `sys-usb` run in HVM mode (as do Windows/standalone HVMs). Before `pMSuspendForDuration`, dom0 runs `qubes.SuspendPreAll` and `qubes.SuspendPre` inside the guest, alerting the compromised guest that suspend is starting.
  - For HVM guests, `pMSuspendForDuration` requests ACPI S3 sleep from the guest rather than forcibly pausing it (PV/PVH guests raise `VIR_ERR_OPERATION_UNSUPPORTED` and fall back to `pause()` at `:2179-2181`). If the compromised HVM guest ignores the ACPI S3 trigger or powers off/crashes instead of entering S3, `VIR_DOMAIN_EVENT_PMSUSPENDED` never arrives.
  - Vulnerable code verbatim (`qubes-core-admin/qubes/vm/qubesvm.py:1790-1809`, `1978-1981`, `2172-2177`; `qubes/api/internal.py:370-374`):
    ```python
    @asynccontextmanager
    async def change_libvirt_state(
        self,
        event: LibvirtEvents,
        wait: bool = True,
        timeout: int | float | None = None,
    ):
        """
        Asynchronously wait for libvirt method to complete.
        """
        if self._lifecycle_waiter[event] is None:
            self._lifecycle_waiter[event] = (
                asyncio.get_running_loop().create_future()
            )
        waiter = self._lifecycle_waiter[event]
        yield
        if wait:
            # The waiter is cached and reused by later calls; shield it so
            # a timeout or a cancel does not cancel it for them too.
            await asyncio.wait_for(asyncio.shield(waiter), timeout=timeout)
    ```
    ```python
        try:
            async with self.change_libvirt_state(event="PMSUSPENDED"):
                self.libvirt_domain.pMSuspendForDuration(
                    libvirt.VIR_NODE_SUSPEND_TARGET_MEM,
                    0,
                    0,
                )
    ```
    ```python
            if vm.is_running():
                coros.append(asyncio.create_task(vm.suspend()))
        if coros:
            done, _ = await asyncio.wait(coros)
    ```
  - **What goes wrong**:
    1. `change_libvirt_state(event="PMSUSPENDED")` has `timeout=None` (infinite wait), and `internal.SuspendPre` (`internal.py:373`) awaits `asyncio.wait(coros)` with no timeout.
    2. When an HVM guest ignores ACPI S3 sleep (or shuts down/crashes right after `pMSuspendForDuration` returns), `VIR_DOMAIN_EVENT_PMSUSPENDED` never fires.
    3. Even when the guest dies or the administrator runs `qvm-kill`, `_domain_stopped_coro` (`:1978`) only resolves `event="STOPPED"`, leaving `_lifecycle_waiter["PMSUSPENDED"]` (and similarly `"SUSPENDED"`, `"RESUMED"`, `"STARTED"` if a domain dies mid-transition) pending forever.
    4. Result: `vm.suspend()` and `internal.SuspendPre` hang indefinitely, preventing the entire Qubes OS system from completing suspend-to-RAM (and keeping the `internal.SuspendPre` handler coroutine and client stuck in `qubesd` even after killing the offending qube).
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS 4.4 (`r44`) configuration with at least one running HVM qube (`sys-net` and `sys-usb` are HVM by default).
  - **Assumption not yet verified against libvirt source**: Whether Qubes' `libvirt` `libxlDomainPMSuspendForDuration` returns `0` asynchronously after injecting the Xen/ACPI S3 trigger (so guest non-cooperation prevents `VIR_DOMAIN_EVENT_PMSUSPENDED`), or whether libvirt's `libxl` driver blocks internally on an S3 timeout before returning. Note that even if `pMSuspendForDuration` returns before `PMSUSPENDED` is emitted and the guest crashes/powers off instead of entering S3, `_domain_stopped_coro` still fails to abort pending non-`STOPPED` waiters in `_lifecycle_waiter`.
- **Decisive verification observation**:
  - On a running HVM qube with ACPI S3 ignored (or powering off immediately on `qubes.SuspendPre` / ACPI sleep trigger), invoke `vm.suspend()` (or `internal.SuspendPre`) and observe whether `pMSuspendForDuration()` returns `0` while `change_libvirt_state(event="PMSUSPENDED")` blocks past `suspend_timeout` and remains blocked even after `qvm-kill` triggers `VIR_DOMAIN_EVENT_STOPPED`.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (0 hits for `change_libvirt_state`, `_lifecycle_waiter`, or `pMSuspendForDuration`).
- **Other tree (`r43`) check**:
  - **Not present in `r43`**. In `r43` (`qubesvm.py:1762-1764`), `suspend()` called `self.libvirt_domain.pMSuspendForDuration(...)` without `change_libvirt_state(event="PMSUSPENDED")`. Regression introduced in `r44`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.change_libvirt_state:1790` checked: all callers of `change_libvirt_state` (`start:1640,1710`, `kill:2130`, `suspend:2172`, `pause:2195`, `resume:2208`, `unpause:2244`) pass `timeout=None` (only `shutdown:2069` passes a timeout); none of those non-`STOPPED` waiters are failed when `_domain_stopped_coro` runs.
  - `qubesidx.py query "change_libvirt_state wait_for shield lifecycle waiter timeout"` checked: `qubes/vm/qubesvm.py:1790-1822`, `qubes/vm/dispvm.py:648-694` (`wait_operational_preload`, has bounded `timeout`), `qubes-core-vchan-xen/vchan/io.c:320-407` (`libvchan_wait`, separate C domain-death wait already audited in tracker `upstream-delta-2026-12-14.md`).
- **Confidence**: `medium` — the missing cross-event waiter failure on `STOPPED` and unbounded `timeout=None` in `change_libvirt_state`/`internal.SuspendPre` are 100% confirmed in source, while the exact return behavior of libvirt's `libxlDomainPMSuspendForDuration` for non-cooperating HVM guests requires live/libvirt-source verification.

---

## LEAD Q44-G-0136-04 | qubes-core-admin/qubes/vm/qubesvm.py:1937 | on_libvirt_domain_stopped() drops _domain_stopped_future assignment and marks 'Halted' prematurely, causing AssertionError and preserved-domain collisions on guest reboot

- **Trust boundary**: `guest -> dom0` (compromised AppVM, DispVM, TemplateVM, or StandaloneVM triggering `VIR_DOMAIN_EVENT_STOPPED` — especially `VIR_DOMAIN_EVENT_STOPPED_REBOOT` under `<on_reboot>preserve</on_reboot>` — to race concurrent `start()` or `vm_remove()` in dom0 `qubesd`).
- **Exact call chain**:
  - Guest invokes `reboot` (`SCHEDOP_shutdown(SHUTDOWN_reboot)`) or `poweroff` -> Xen preserves domain on reboot (`templates/libvirt/xen.xml:114` `<on_reboot>preserve</on_reboot>`) and libvirt emits `VIR_DOMAIN_EVENT_STOPPED` -> `Qubes._domain_event_callback` (`qubes/app.py:1942`) -> `on_libvirt_domain_lifecycle` (`qubesvm.py:1849`) -> `on_libvirt_domain_stopped` (`qubesvm.py:1921-1937`) sets `self._is_running = False`, `self._power_state = "Halted"` (`:1927-1928`) and schedules `asyncio.ensure_future(self._domain_stopped_coro(detail=detail))` (`:1937`) without saving to `self._domain_stopped_future`.
  - Before `_domain_stopped_coro` acquires `self._domain_stopped_lock`, a concurrent `QubesVM.start()` (`qubesvm.py:1555-1558`) sees `get_power_state() == "Halted"` and enters `QubesVM._ensure_shutdown_handled()` (`qubesvm.py:1483-1514`), OR `admin.vm.Remove` (`qubes/api/admin.py:1804-1816`) enters `remove_from_disk()` (`qubesvm.py:2695`) seeing `is_halted() == True`.
- **Attacker control and vulnerable code**:
  - Any untrusted guest can emit `VIR_DOMAIN_EVENT_STOPPED_REBOOT` (with `<on_reboot>preserve</on_reboot>` enabled for all VMs in `r44`, regardless of `allowed_reboots=0`) or `VIR_DOMAIN_EVENT_STOPPED_SHUTDOWN` at arbitrary times.
  - Vulnerable code verbatim (`qubes-core-admin/qubes/vm/qubesvm.py:1483-1514`, `1921-1942`):
    ```python
    async def _ensure_shutdown_handled(self):
        async with self._domain_stopped_lock:
            self._domain_stopped_event_received = True

            if self._domain_stopped_future is not None:
                self._domain_stopped_future.cancel()
                self._domain_stopped_future = None

            if not self._domain_stopped_event_handled:
                self._domain_stopped_event_handled = True

                try:
                    await self.fire_event_async("domain-stopped")
                    await self.fire_event_async("domain-shutdown")
                    self.end_lifecycle_waiter(event="STOPPED")
                except Exception as e:
                    self.end_lifecycle_waiter(event="STOPPED", exc=e)
                    raise
    ```
    ```python
    def on_libvirt_domain_stopped(self, detail):
        self._is_running = False
        self._power_state = "Halted"
        self._start_time = None

        if self._domain_stopped_event_received:
            return
        self._domain_stopped_event_received = True

        asyncio.ensure_future(self._domain_stopped_coro(detail=detail))

    async def _domain_stopped_coro(self, detail):
        async with self._domain_stopped_lock:
            assert not self._domain_stopped_event_handled
    ```
  - **What goes wrong**:
    1. Because line `1937` no longer assigns `self._domain_stopped_future`, `_ensure_shutdown_handled()` lines `1493-1498` are dead code and never cancel `_domain_stopped_coro`.
    2. Because `on_libvirt_domain_stopped` immediately sets `self._power_state = "Halted"` and `self._is_running = False` before `_domain_stopped_coro` runs, a concurrent `start()` immediately passes `if self.get_power_state() != "Halted"` (`:1555`) and enters `_ensure_shutdown_handled()`.
    3. `_ensure_shutdown_handled()` sets `_domain_stopped_event_handled = True` and fires `domain-stopped`/`domain-shutdown`, **without** calling `self.libvirt_domain.destroy()` for a preserved rebooted domain and without clearing `self._id`, `self._stubdom_xid`, `self._stubdom_uuid`, or `allowed_reboots_counter`.
    4. When `_domain_stopped_coro` subsequently acquires `self._domain_stopped_lock`, it immediately crashes on `assert not self._domain_stopped_event_handled` (`:1941`) before calling `self.libvirt_domain.destroy()`, leaving the preserved Xen domain active so `start()` collides with it on `storage.stop()`/`createWithFlags()`.
    5. Similarly, `vm_remove()` (`qubes/api/admin.py:1804-1816`) does not call `_ensure_shutdown_handled()` and sees `is_halted() == True`, racing `remove_from_disk()` against an undestroyed preserved Xen domain and unstopped storage volumes.
    6. Note (related error path in `_domain_stopped_coro`, `:1958-1975`): when `allowed_reboots != 0`, `self._start_requested = True` is only cleared at `:1973` inside `try:`, not in a `finally:` block, so if `save_mem()` or `destroy()` or `domain-stopped` raises, `self._start_requested` remains `True` across the next normal shutdown (triggering an uncounted restart on a plain `poweroff`).
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS 4.4 (`r44`) configuration (`<on_reboot>preserve</on_reboot>` applies to all VMs even with `allowed_reboots=0`). Requires `start()` (e.g., an automated restart or qrexec autostart) or `vm_remove()` to execute in the event-loop window between `on_libvirt_domain_stopped` and `_domain_stopped_coro` acquiring `_domain_stopped_lock`.
  - Verified in pure-Python asyncio simulation; not run on live Xen/libvirt.
- **Decisive verification observation**:
  - Trigger `on_libvirt_domain_stopped(libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT)` and schedule `vm.start()` before `_domain_stopped_coro` acquires `_domain_stopped_lock`. Observe `_ensure_shutdown_handled()` running without cancelling `_domain_stopped_coro` or calling `libvirt_domain.destroy()`, followed by `_domain_stopped_coro` failing with `AssertionError` at `qubesvm.py:1941` while the preserved domain remains undestroyed.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** for the dropped `_domain_stopped_future` assignment, premature `"Halted"` transition, and `AssertionError`/preserved-domain race (note: `AUDIT:upstream-delta-2026-12-14` separately reported `save_mem` `IOError` and `destroy()` `libvirtError` skipping `domain-stopped`/`domain-shutdown` in `#810`, which is NOT claimed as a new lead here).
- **Other tree (`r43`) check**:
  - **Not present in `r43`**. In `r43` (`qubesvm.py:1624-1626`), `on_libvirt_domain_stopped` properly assigned `self._domain_stopped_future = asyncio.ensure_future(self._domain_stopped_coro())`, and `r43` used `<on_reboot>destroy</on_reboot>`. Regression introduced in `r44`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.on_libvirt_domain_stopped:1921` and `QubesVM._domain_stopped_coro:1939` checked: `Qubes.register_event_handlers` (`qubes/app.py:1898-1928`, calls `on_libvirt_domain_stopped` on libvirt reconnect), `Qubes._domain_event_callback` (`qubes/app.py:1930-1942`), `QubesVM._ensure_shutdown_handled` (`qubesvm.py:1483-1514`), `QubesVM.on_domain_stopped` (`qubesvm.py:2009-2019`).
  - `qubesidx.py query "domain_stopped_future cancel ensure_future stopped_coro"` checked: no other module manages `_domain_stopped_future` or an unstored shutdown coroutine.
- **Confidence**: `high` for the bug itself (direct regression from `r43` verified in code and asyncio simulation); `medium` for practical cross-boundary exploitability due to the narrow scheduling window between `on_libvirt_domain_stopped` and `_domain_stopped_coro` acquiring `_domain_stopped_lock`.
