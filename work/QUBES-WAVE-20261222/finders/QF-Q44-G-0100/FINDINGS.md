# Findings: Q44-G-0100 (`qubes-core-admin/qubes/utils.py:1-619`)

## LEAD Q44-G-0100-01 | qubes-core-admin/qubes/utils.py:604 | `async_shield` returns prematurely on cancellation without awaiting the shielded task

### Trust Boundary & Call Chain
- **Trust boundary**: `guest -> dom0` (compromised AppVM / StandaloneVM / TemplateVM / DispVM interacting with `qubesd` lifecycle management in `dom0`).
- **Call chain**:
  - **Self-cancellation path (deterministic on every post-resume startup failure)**:
    1. `QubesVM.start()` (`qubes-core-admin/qubes/vm/qubesvm.py:1548-1549`) acquires `self.startup_lock` and records `self.startup_task = asyncio.current_task()`.
    2. `qubesvm.py:1711` calls `self.libvirt_domain.resume()` so the untrusted guest begins executing.
    3. The guest causes a post-resume failure in lines `1693-1725`: e.g., refuses to connect `qrexec-agent` within `qrexec_timeout` -> `start_qrexec_daemon()` raises `QubesVMError` (`qubesvm.py:1720 -> 2634`), or triggers a `QubesException` / `qubesdb.Error` in `start_qubesdb` / `untrusted_qdb is None` (`qubesvm.py:1700-1706`) or a `domain-start` handler (`qubesvm.py:1723`, e.g., `DispVM.wait_operational_preload` at `qubes/vm/dispvm.py:676,688`).
    4. The `except Exception as exc:` handler (`qubesvm.py:1727-1738`) calls `await qubes.utils.async_shield(self.kill())` (`qubesvm.py:1735`) while still inside `async with self.startup_lock:` and with `self.startup_task` still set to the current task.
    5. `async_shield` (`qubes/utils.py:610-613`) creates a child task for `self.kill()` and awaits `asyncio.shield(awaitable)`.
    6. `QubesVM.kill()` (`qubesvm.py:2117`) calls `await self.cancel_start()`.
    7. `QubesVM.cancel_start()` (`qubesvm.py:1516-1529`) sees `self.startup_task` is non-None, `self.startup_lock.locked()` is `True`, and `not self.startup_task.done()`, so it calls `self.startup_task.cancel()` (`qubesvm.py:1524`) and `await self.startup_task` (`qubesvm.py:1526`).
    8. `asyncio.shield(awaitable)` immediately raises `asyncio.CancelledError` in `startup_task` without waiting for the `self.kill()` task. `async_shield` suppresses `CancelledError` (`qubes/utils.py:612`), calls `awaitable.result()` while `self.kill()` is still pending, catches `asyncio.InvalidStateError` (`qubes/utils.py:616`), and returns `None` immediately.
    9. `QubesVM.start()` executes `raise` (`qubesvm.py:1738`), releasing `self.startup_lock` and returning `exc` to the caller before `self.kill()` has destroyed the Xen domain.
    10. When `exc` is NOT a subclass of `qubes.exc.QubesVMError` (e.g., `QubesException`, `qubesdb.Error`, `libvirt.libvirtError`, `OSError`), `cancel_start()` (`qubesvm.py:1527`, catching only `(qubes.exc.QubesVMError, asyncio.CancelledError)`) re-raises `exc` out of `self.kill()`, aborting before `self.libvirt_domain.destroy()` (`qubesvm.py:2131`) and leaving the failed guest domain running in Xen (except for `DispVM`, whose `DispVM.start()` wrapper at `qubes/vm/dispvm.py:1215` invokes a second `self.kill()` after `startup_lock` is unlocked).
  - **External-cancellation path (guest-triggered shutdown/crash during startup cleanup)**:
    1. A guest crashes or halts itself during startup, causing libvirt to fire `VIR_DOMAIN_EVENT_STOPPED` -> `on_libvirt_domain_stopped` (`qubesvm.py:1921-1937`) -> `_domain_stopped_coro` (`qubesvm.py:1939-1944`) -> `await self.cancel_start()`.
    2. `cancel_start()` cancels `self.startup_task` while `start()` is awaiting `async_shield(self.notify_failed_startup(...))`, `async_shield(self.storage.stop())`, or `async_shield(self.kill())` (`qubesvm.py:1562,1584,1625,1672,1676,1679,1683,1728,1735`).
    3. `async_shield` suppresses `CancelledError`, catches `InvalidStateError` while the shielded cleanup coroutine (`storage.stop()` / `kill()` / `notify_failed_startup()`) is still running, and returns `None` immediately, releasing `self.startup_lock` while storage/domain teardown continues concurrently in an unawaited detached task whose exceptions are never retrieved.

### Attacker Control, Vulnerable Code & Failure Mechanism
- **Attacker control**: Under Qubes OS defaults, any running guest controls whether its `qrexec-agent` connects during `start_qrexec_daemon()` (causing `QubesVMError` timeout), whether its preload services `qubes.WaitForRunningSystem`/`qubes.WaitForSession` exit non-zero (causing `QubesException`), and when the guest powers off/crashes itself to trigger `VIR_DOMAIN_EVENT_STOPPED` -> `_domain_stopped_coro` -> `cancel_start()`.
- **Vulnerable code (`qubes-core-admin/qubes/utils.py:604-619`)**:
```python
async def async_shield(awaitable) -> Any:
    """
    Protect awaitable from being cancelled, skip raising
    ``asyncio.CancelledError`` and still retrieve any exception if it was
    raised, by awaiting for the cancellation to complete.
    """
    if not isinstance(awaitable, asyncio.Task):
        awaitable = asyncio.create_task(awaitable)
    with suppress(asyncio.CancelledError):
        await asyncio.shield(awaitable)
    try:
        return awaitable.result()
    except asyncio.InvalidStateError:
        # The task completion was already waited above, if it has no result,
        # waiting for it would block indefinitely.
        return None
```
- **What goes wrong**: The comment on lines 616-617 misstates how `asyncio.shield()` behaves. When the awaiting task is cancelled, `await asyncio.shield(awaitable)` does **not** wait for `awaitable` to complete; it cancels the outer shield wrapper and raises `asyncio.CancelledError` immediately while `awaitable` continues executing in the background. Suppressing `CancelledError` and immediately calling `awaitable.result()` always raises `asyncio.InvalidStateError` when `awaitable` is still running, causing `async_shield` to return `None` prematurely:
  1. The shielded cleanup task (`self.storage.stop()`, `self.kill()`, or `self.notify_failed_startup()`) is detached without being awaited, so `QubesVM.start()` exits `async with self.startup_lock:` while cleanup is still mutating storage/libvirt state.
  2. Any exception raised later by the detached task is never retrieved (`Task exception was never retrieved`), bypassing caller handlers such as `except qubes.exc.QubesVMNotStartedError:` at `qubesvm.py:1736`.
  3. On `qubesvm.py:1735`, `await async_shield(self.kill())` self-cancels `start()` via `kill() -> cancel_start() -> startup_task.cancel()`, releasing `startup_lock` before `libvirt_domain.destroy()` runs on `QubesVMError` (racing with subsequent `start()`/`remove()` calls) and completely aborting `libvirt_domain.destroy()` on non-`QubesVMError` exceptions (`QubesException`, `qubesdb.Error`, `libvirtError`), leaving the failed Xen domain running while `qubesd` reports startup failure.
  4. Note on remediation: fixing `async_shield` alone to loop `while not awaitable.done():` until completion would deadlock `qubesvm.py:1735` unless `QubesVM.start()` also clears `self.startup_task = None` (or bypasses `cancel_start()`) before calling `self.kill()`.

### Preconditions & Unverified Assumptions
- **Preconditions under Qubes OS defaults**:
  - Applies to Qubes OS `r44` (`main` branch, where `async_shield` and `cancel_start` were introduced).
  - For the `QubesVMError` premature-return / lock-release race: default Qubes OS AppVM/StandaloneVM/TemplateVM startup where the guest refuses/delays `qrexec-agent` connection past `qrexec_timeout`.
  - For the stranded live Xen domain (skipped `libvirt_domain.destroy()`): requires a non-`QubesVMError` exception inside `qubesvm.py:1693-1725` on a non-DispVM (e.g., `qubesvm.py:1702` `QubesException` when `untrusted_qdb is None` after guest dies/disconnects, `qubesvm.py:2662` `start_qubesdb` failure, `qubesdb.Error` in `domain-start` handlers `gui.py:227`/`audio.py:169`/`relay.py:40`, or `libvirtError` on `resume()`). On a `DispVM`, `DispVM.start()` (`dispvm.py:1215`) catches and runs a second `self.kill()`, which destroys the domain after `startup_lock` is released (while still leaking the unhandled exception from the first detached `kill()` task).
  - For `_domain_stopped_coro` racing with `storage.stop()` / `notify_failed_startup()`: requires guest self-halt/crash to deliver `VIR_DOMAIN_EVENT_STOPPED` while `start()` is parked inside `async_shield(...)`.
- **Assumptions not yet verified on live Xen**: Exact timing window for concurrent `storage.stop()` vs a re-invoked `start()` under real LVM/reflink storage pools and real libvirt event delivery has not been measured on a live Qubes OS host (source review only; the Python asyncio control-flow behavior was verified locally against the verbatim `async_shield` / `cancel_start` / `kill` / `start` logic).

### Decisive Verification Observation
- A unit/simulation test (and live Qubes `r44` `qubesd` test) should verify two binary observables:
  1. **Standalone `async_shield`**: create a task calling `await qubes.utils.async_shield(slow_coro())` where `slow_coro()` sets a flag `finished = True` after an `asyncio.sleep(0.1)` (or raises `RuntimeError`), cancel the outer task while `slow_coro` is mid-sleep, and assert that when `async_shield` returns, `finished` is `True` (currently `False`, returning `None` immediately with `slow_coro` still pending and its later exception unretrieved).
  2. **Integrated `QubesVM.start()` failure**: trigger a non-`QubesVMError` `QubesException` inside the `qubesvm.py:1693-1725` block on an `AppVM` (and separately trigger `QubesVMError` via qrexec timeout), and assert that (a) `libvirt_domain.destroy()` has already completed before `start()` releases `self.startup_lock` and returns, and (b) no running Xen domain remains and no `Task exception was never retrieved` is logged (currently `libvirt_domain.destroy()` is skipped entirely on `QubesException` and deferred past `startup_lock` release on `QubesVMError`).

### Duplicate Check
- **`/srv/lanes/qubeswave/history.tsv`**: No QSB or published advisory covers `qubes/utils.py:async_shield` or `cancel_start`.
- **`/srv/lanes/qubeswave/ref/tracker/`**:
  - **Partially overlapping prior internal work (not a full duplicate)**: `verification/verified-patches/post-saturation/reviews/verify-fable-p6.md:168-225` (`P6-3` / scenario `D1`) and `patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch` previously identified that a `QubesException` after domain creation in `QubesVM.start()` on `main` leaves the domain running because `kill()` cancels `startup_task` and aborts in `cancel_start()`, and proposed clearing `startup_task` in `qubes/vm/qubesvm.py`.
  - **What is new here**: That prior work did **not** diagnose or patch the defective `qubes/utils.py:async_shield()` primitive itself (the `p6-03` patch kept calling `qubes.utils.async_shield(self.storage.stop())` and `qubes.utils.async_shield(self.kill())`), leaving the premature-return / detached-task / lock-release defect on external cancellation completely unfixed in `qubes/utils.py`.

### Other Tree (`r43`) Parity
- **Not present in `r43`**: `qubes-core-admin/qubes/utils.py` in `r43` (532 lines) does not contain `async_shield`, and `qubes/vm/qubesvm.py` in `r43` does not contain `cancel_start()` or `startup_task`. This defect was newly introduced in `r44`.

### Cross-Repo Variant Check
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/utils.py:async_shield` and `qubesidx.py query "asyncio shield CancelledError suppress wait task cancel cleanup"`, plus `rg "asyncio\.shield"` across all 14 repositories in `trees/r44`:
  - `qubes-core-admin/qubes/vm/qubesvm.py:1790-1809` (`QubesVM.change_libvirt_state`): the only other `asyncio.shield` call in `r44` (`await asyncio.wait_for(asyncio.shield(waiter), timeout=timeout)`). Checked: intentionally shields a shared lifecycle `Future` from being cancelled on timeout while propagating `TimeoutError`/`CancelledError` to the caller; does not suppress `CancelledError` or return `None` on `InvalidStateError`. Clean.
  - `qubes-core-admin/qubes/backup.py:810-823` (`Backup._cancel_on_error`): awaits `future` and cancels `previous_task` on exception; no `shield` misuse. Clean.
  - `qubes-core-admin/qubes/api/__init__.py:314-317, 404-412, 554-561` (`AbstractQubesAPI.cancel`, `QubesDaemonProtocol.connection_lost`, `watch_hangup`): standard cancellable handler teardown; no `shield` misuse. Clean.
  - `qubes-desktop-linux-common/qubesappmenusext/__init__.py:122-129` (`AppmenusExtension.collect_pending_tasks`): awaits `asyncio.gather(*tasks, return_exceptions=True)`; waits for completion. Clean.
  - `qubes-core-admin/qubes/vm/qubesvm.py:3416-3429` (`QubesVM.delay`): awaits `asyncio.sleep` then `asyncio.gather(*coros)`; no `shield` misuse. Clean.
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:517-529` (`RPCConfirmationWindow._wait_for_close`): awaits a GTK `delete-event` `Future`; no `shield` misuse. Clean.
- No sibling variants of the `suppress(CancelledError)` + `asyncio.shield` + `InvalidStateError` anti-pattern exist in `r44`.

### Confidence
- **Confidence**: `medium`
- **Why**: The implementation flaw in `qubes/utils.py:604-619` (`async_shield` failing to await the shielded task on cancellation and returning `None` while detaching it) and the deterministic self-cancellation in `QubesVM.start()` (`qubesvm.py:1735`) are 100% confirmed in source and verified by executing the exact asyncio control flow in Python. Confidence is rated `medium` (rather than `high`) under the security threat model because the security impact is a `guest -> dom0` lifecycle state-desynchronization / stranded-domain / concurrent-storage-teardown DoS rather than code execution or privilege escalation, and the strongest trigger (leaving a non-DispVM running) requires a non-`QubesVMError` failure inside `qubesvm.py:1693-1725` or concurrent guest shutdown during startup cleanup.
