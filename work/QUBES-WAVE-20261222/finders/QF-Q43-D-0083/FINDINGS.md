# Security Audit Findings - Chunk Q43-D-0083

Chunk: `Q43-D-0083` (`qubes-core-admin/qubes/vm/qubesvm.py:1224-2082`, tree `r43`).

## LEAD Q43-D-0083-01 | qubes-core-admin/qubes/vm/qubesvm.py:1934 | Unbounded stdout/stderr buffering and leaked qrexec-client subprocesses on timeout in run_service_for_stdio/run_for_stdio allow untrusted guests to OOM-kill dom0 qubesd

- **Trust boundary & call chain:**
  - `guest -> dom0` (any running AppVM, DispVM, TemplateVM, NetVM, or StandaloneVM with `qrexec` enabled -> root `qubesd` in dom0):
    - Host sleep/wake: `internal.SuspendPre` (`qubes/api/internal.py:347`) -> `QubesVM.suspend` (`qubes/vm/qubesvm.py:1744-1747`) -> `QubesVM.run_service_for_stdio("qubes.SuspendPre", user="root")` (`qubesvm.py:1912-1941`) -> `QubesVM.run_service` (`qubesvm.py:1901-1909`) -> `qrexec-client` -> `p.communicate(input=b"")` (`qubesvm.py:1934`).
    - Host wakeup: `internal.SuspendPost` (`qubes/api/internal.py:387`) -> `QubesVM.resume` (`qubes/vm/qubesvm.py:1798-1805`) -> `QubesVM.run_service_for_stdio("qubes.SuspendPost", user="root", ...)` (`qubesvm.py:1912-1941`) -> `p.communicate(input=b"")` (`qubesvm.py:1934`).
    - Online volume resize: `admin.vm.volume.Resize` -> `Storage.resize` (`qubes/storage/__init__.py:709-711`) -> `self.vm.run_service_for_stdio("qubes.ResizeDisk", ...)` (no timeout).
    - PCI detach: `PCIExtension.on_device_unassign` (`qubes/ext/pci.py:506-510`) -> `vm.run_service_for_stdio("qubes.DetachPciDevice", ...)` (no timeout).
    - Deferred NetVM update: `QubesVM.unpause` (`qubesvm.py:1831`) -> `NetworkedMixin.on_domain_unpaused_net` -> `apply_deferred_netvm` (`qubes/vm/mix/net.py:394-399`) -> `self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root")` (10s timeout).
  - `USBVM -> dom0` and `guest -> dom0`: `qubesusbproxy/core3ext.py:744-750` (`vm.run_service_for_stdio("qubes.USBAttach", ...)`, no timeout) and `qubesusbproxy/core3ext.py:786-790` (`backend.run_service_for_stdio("qubes.USBDetach", ...)`, no timeout).
  - `AudioVM -> dom0` / `GuiVM -> dom0`: `qubesguidaemon/mic.py:139-141, 174-176` (`audiovm.run_service_for_stdio(...)`, no timeout) and `qubesappmenusext/__init__.py:74, 81, 100, 107` (`guivm.run_service_for_stdio(...)` and `guivm.run_for_stdio(...)`, no timeout).

- **Attacker control, vulnerable code, and failure mechanics:**
  An untrusted guest (or compromised `sys-usb`, `sys-net`, AudioVM, or GuiVM) controls the service handler inside the VM (e.g., `/etc/qubes-rpc/qubes.SuspendPre`, `qubes.SuspendPost`, `qubes.USBAttach`, `qubes.USBDetach`, `qubes.ResizeDisk`, `qubes.DetachPciDevice`, `qubes.WaitForNetworkUplink`) and can emit an arbitrary volume of bytes to `stdout` and `stderr` over the Xen vchan, or hold the service open past `asyncio.wait_for`'s timeout.

  Vulnerable code in `qubes-core-admin/qubes/vm/qubesvm.py:1925-1941` (`QubesVM.run_service_for_stdio`):
  ```python
        kwargs.setdefault("stdin", subprocess.PIPE)
        kwargs.setdefault("stdout", subprocess.PIPE)
        kwargs.setdefault("stderr", subprocess.PIPE)
        if kwargs["stdin"] == subprocess.PIPE and input is None:
            # workaround for https://bugs.python.org/issue39744
            input = b""
        p = await self.run_service(*args, **kwargs)

        # this one is actually a tuple, but there is no need to unpack it
        stdouterr = await p.communicate(input=input)

        if p.returncode:
            raise subprocess.CalledProcessError(
                p.returncode, args[0], *stdouterr
            )

        return stdouterr
  ```
  Identical pattern in `qubes-core-admin/qubes/vm/qubesvm.py:1966-1980` (`QubesVM.run_for_stdio`):
  ```python
        kwargs.setdefault("stdin", subprocess.PIPE)
        kwargs.setdefault("stdout", subprocess.PIPE)
        kwargs.setdefault("stderr", subprocess.PIPE)
        if kwargs["stdin"] == subprocess.PIPE and input is None:
            # workaround for https://bugs.python.org/issue39744
            input = b""
        p = await self.run(*args, **kwargs)
        stdouterr = await p.communicate(input=input)
  ```
  And callers inside this chunk (`qubesvm.py:1744-1760` and `qubesvm.py:1798-1816`):
  ```python
                await asyncio.wait_for(
                    self.run_service_for_stdio("qubes.SuspendPre", user="root"),
                    qubes.config.suspend_timeout,
                )
  ```
  ```python
                    await asyncio.wait_for(
                        self.run_service_for_stdio(
                            "qubes.SuspendPost",
                            user="root",
                            connection_timeout=qubes.config.suspend_timeout,
                        ),
                        qubes.config.suspend_timeout,
                    )
  ```
  Two distinct flaws combine here:
  1. **Unbounded dom0 memory exhaustion:** Both `run_service_for_stdio` and `run_for_stdio` default `stdout` and `stderr` to `subprocess.PIPE` and call `await p.communicate(input=input)`, which calls `StreamReader.read(-1)` until EOF with no byte cap. Callers such as `QubesVM.suspend`, `QubesVM.resume`, `apply_deferred_netvm`, `Storage.resize`, `PCIExtension`, and `qubesusbproxy` do not override `stdout=subprocess.DEVNULL` (even when `stdout` is discarded completely and `stderr` is later truncated to 4096 bytes by `sanitize_stderr_for_log`). Because `qubesd` runs in dom0 (which typically has 2-4 GiB of RAM), an untrusted guest streaming data over Xen vchan (64 KiB ring, hundreds of MB/s) forces `qubesd` to allocate gigabytes of heap memory well within `suspend_timeout = 60` seconds (or indefinitely for callers without timeouts), triggering the dom0 OOM killer to kill `qubesd` or destabilize dom0 and all qubes.
  2. **Leaked `qrexec-client` subprocess on timeout/cancellation:** Neither `run_service_for_stdio` nor `run_for_stdio` wraps `await p.communicate(...)` in a cancellation cleanup handler (`try ... except BaseException: p.kill(); await p.wait(); raise`). When `asyncio.wait_for(...)` cancels `run_service_for_stdio` on timeout (in `QubesVM.suspend`, `QubesVM.resume`, `apply_deferred_netvm`, and `DispVM._wait_for_preload_service`), `p.communicate()` cancels its reader coroutines and returns without terminating or reaping the dom0 `qrexec-client` child process, leaving an orphan `qrexec-client` holding its pipe FDs and Xen vchan open in dom0.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any running compromised qube on a default Qubes OS 4.3 installation when the user suspends/resumes the system (`internal.SuspendPre`/`SuspendPost`), attaches/detaches a USB device, resizes a running VM's volume, detaches a PCI device, or triggers deferred NetVM update. No special configuration is needed for `suspend`/`resume`, `USBAttach`/`USBDetach`, `ResizeDisk`, or `DetachPciDevice`.
  - Unverified assumption: Exact sustained vchan-to-pipe throughput into `qubesd` and the exact OOM-killer target in a default 4 GiB dom0 have not been measured live (source-only audit), though `StreamReader.read(-1)` inside `asyncio.subprocess.Process.communicate()` is provably unbounded by Python's stdlib implementation (`asyncio/subprocess.py`).

- **Decisive verification observation:**
  In a controlled test (unit test with a mocked `run_service` child writing to stdout/stderr, or a throwaway test qube during `qvm-suspend`), measure `qubesd` RSS growth and child process state when a guest service outputs a large stream (e.g., 512 MiB) or sleeps past the timeout:
  - Pre-fix: `qubesd` RSS grows linearly without bound with the guest's stdout/stderr volume (despite `stdout` being discarded and `stderr` being capped to 4 KiB only after `communicate()` returns), and after `asyncio.wait_for` times out, the spawned `qrexec-client` PID remains alive (`returncode is None`).
  - Post-fix (bounded stream reads + `stdout=DEVNULL` where unused + killing/reaping `p` on cancellation): `qubesd` RSS stays bounded by the configured cap (e.g., a few KiB), and the `qrexec-client` process is terminated and reaped immediately when `wait_for` times out.

- **Duplicate check:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `work/`) for `run_service_for_stdio`, `run_for_stdio`, `SuspendPre`, `SuspendPost`, `ResizeDisk`, `DetachPciDevice`, `WaitForNetworkUplink`, `p.communicate`, and `qubesd` OOM.
  - Result: **New** (no existing QSB, advisory, issue, or PR covers unbounded stdout/stderr buffering or leaked `qrexec-client` on timeout in `run_service_for_stdio`/`run_for_stdio`). Prior DoS advisory `06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` targets `qubesdb-daemon` and `qmemman`, not `qubesd`'s `run_service_for_stdio`.

- **`r44` tree status:**
  - **Still vulnerable in `r44`.** `r44/qubes-core-admin/qubes/vm/qubesvm.py:2154-2157` (`suspend`), `2212-2219` (`resume`), `2327-2356` (`run_service_for_stdio`), and `2375-2395` (`run_for_stdio`) contain the exact same unbounded `p.communicate(input=input)` and missing cancellation cleanup.

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_service_for_stdio:1912` and `qubesidx.py query "subprocess communicate pipe unbounded stdout stderr memory timeout cancel kill qrexec"`.
  - Checked hits:
    1. `qubes-core-admin/qubes/vm/adminvm.py:355-381` (`AdminVM.run_service_for_stdio`): identical unbounded `await p.communicate(input=input)` and missing cancellation cleanup, though it runs dom0->dom0 (same trust domain).
    2. `qubes-core-admin/qubes/api/internal.py:307-335, 405-425` (`suspend_pre`/`suspend_post` for `qubes.SuspendPreAll`/`qubes.SuspendPostAll`): passes `stdout=DEVNULL, stderr=DEVNULL` (not OOM-vulnerable), **but** `asyncio.wait_for(p.wait(), qubes.config.suspend_timeout)` does not kill `p` on `TimeoutError`, sharing the orphan `qrexec-client` leak on timeout.
    3. `qubes-core-qrexec/qrexec/client.py:36-97` (`call` / `call_async`): uses unbounded `subprocess.check_output` / `await process.communicate()` with `stdout=PIPE`, intended for Policy API calls to `dom0` (lower risk unless used from higher-trust to lower-trust domain).
    4. Cross-repo `qubesd` extensions invoking `QubesVM.run_service_for_stdio` / `QubesVM.run_for_stdio` without `DEVNULL` or timeouts: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:744,786`, `qubes-gui-daemon/qubesguidaemon/mic.py:139,174`, `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,81,100,107` — all inherit this bug directly from `QubesVM.run_service_for_stdio`/`run_for_stdio`.

- **Confidence:** `high` — both the unbounded `StreamReader.read(-1)` buffering inside `asyncio.subprocess.Process.communicate()` and the absence of subprocess termination on cancellation are directly verified in the Python stdlib and `qubesvm.py`, reachable on default Qubes OS 4.3 and 4.4 installs via host suspend/resume and USB/storage/PCI operations.

---

## LEAD Q43-D-0083-02 | qubes-core-admin/qubes/vm/qubesvm.py:1698 | Unshielded asyncio.wait_for on shared self.__waiter lets an untrusted guest permanently break shutdown(wait=True), kill(), and stop cleanup in r43 until qubesd restarts

- **Trust boundary & call chain:**
  - `guest -> dom0` (any running untrusted qube ignoring ACPI shutdown -> `qubesd` in dom0):
    - `admin.vm.Shutdown+wait` (`qubes/api/admin.py:984-993`, called by `qvm-shutdown --wait`, Qubes Manager, `qubes-vm@.service`, `qvm-backup`, updates) -> `QubesVM.shutdown(wait=True)` (`qubes/vm/qubesvm.py:1663-1707`) -> creates/reuses shared `self.__waiter` (`qubesvm.py:1685-1687`) -> `await asyncio.wait_for(waiter, timeout=timeout)` (`qubesvm.py:1698`).
    - Subsequent `admin.vm.Kill` (`qubes/api/admin.py:1033`) or `QubesVM.start` rollback (`qubesvm.py:1594`) -> `QubesVM.kill` (`qubesvm.py:1709-1730`) -> reuses cancelled `self.__waiter` -> `await waiter` (`qubesvm.py:1730`).
    - When the guest eventually stops/is destroyed: `Qubes._domain_event_callback` (`qubes/app.py:1618`) -> `QubesVM.on_libvirt_domain_stopped` (`qubesvm.py:1602-1626`) -> `QubesVM._domain_stopped_coro` (`qubesvm.py:1628-1649`) -> `self.__waiter.set_result(None)` (`qubesvm.py:1643`) and `self.__waiter.set_exception(e)` (`qubesvm.py:1647`).
    - If `QubesVM.start` (`qubesvm.py:1418`) or `QubesVM.remove_from_disk` (`qubesvm.py:2275`) runs before `_domain_stopped_coro` finishes -> `QubesVM._ensure_shutdown_handled` (`qubesvm.py:1359-1395`) -> `self.__waiter.set_result(None)` (`qubesvm.py:1389`) and `self.__waiter.set_exception(e)` (`qubesvm.py:1393`).

- **Attacker control, vulnerable code, and failure mechanics:**
  Any untrusted running guest can ignore the Xen/ACPI shutdown request sent by `self.libvirt_domain.shutdown()` (`qubesvm.py:1692`) for `self.shutdown_timeout` seconds (default 60s).

  Vulnerable code in `qubes-core-admin/qubes/vm/qubesvm.py`:
  - `QubesVM.shutdown` (`qubesvm.py:1685-1700`):
    ```python
            if self.__waiter is None:
                self.__waiter = asyncio.get_running_loop().create_future()
            waiter = self.__waiter

            if self.is_paused():
                self.libvirt_domain.destroy()
            else:
                self.libvirt_domain.shutdown()

            if wait:
                if timeout is None:
                    timeout = self.shutdown_timeout
                try:
                    await asyncio.wait_for(waiter, timeout=timeout)
                except asyncio.TimeoutError:
                    raise qubes.exc.QubesVMShutdownTimeoutError(self)
    ```
  - `QubesVM.kill` (`qubesvm.py:1719-1730`):
    ```python
        if self.__waiter is None:
            self.__waiter = asyncio.get_running_loop().create_future()
        waiter = self.__waiter

        try:
            self.libvirt_domain.destroy()
        except libvirt.libvirtError as e:
            if e.get_error_code() == libvirt.VIR_ERR_OPERATION_INVALID:
                raise qubes.exc.QubesVMNotStartedError(self)
            raise

        await waiter
    ```
  - `QubesVM._domain_stopped_coro` (`qubesvm.py:1638-1649`; identical logic in `QubesVM._ensure_shutdown_handled` at `qubesvm.py:1384-1395`):
    ```python
            try:
                await self.fire_event_async("domain-stopped")
                await self.fire_event_async("domain-shutdown")

                if self.__waiter is not None:
                    self.__waiter.set_result(None)
                    self.__waiter = None
            except Exception as e:
                if self.__waiter is not None:
                    self.__waiter.set_exception(e)
                    self.__waiter = None
                raise
    ```
  What goes wrong step by step:
  1. When `shutdown(wait=True)` times out at `qubesvm.py:1698`, `asyncio.wait_for(waiter, timeout=timeout)` cancels the underlying shared `self.__waiter` future (because it is not wrapped in `asyncio.shield(waiter)`), and `except asyncio.TimeoutError` raises `QubesVMShutdownTimeoutError` while leaving `self.__waiter` pointing to the cancelled `Future`.
  2. When the user or automation subsequently calls `vm.kill()` (`admin.vm.Kill`, e.g., `qvm-kill` or `qvm-shutdown --wait --force`), `if self.__waiter is None:` is `False`, so `kill()` destroys the domain and executes `await waiter` (`qubesvm.py:1730`) on the already-cancelled future, immediately raising `asyncio.CancelledError` before `_domain_stopped_coro` completes `domain-stopped` (`storage.stop()`) and `domain-shutdown` cleanup. Because `asyncio.CancelledError` inherits from `BaseException` (not `Exception`), `QubesDaemonProtocol.respond()` (`qubes/api/__init__.py:399`) does not catch it and aborts the Admin API connection with no reply.
  3. When `_domain_stopped_coro()` runs (`qubesvm.py:1642-1648`), `self.__waiter.set_result(None)` raises `asyncio.InvalidStateError` because `self.__waiter` is cancelled. The `except Exception as e:` block catches `InvalidStateError` and immediately calls `self.__waiter.set_exception(e)` — which raises `asyncio.InvalidStateError` a second time, **preventing `self.__waiter = None` from ever executing**.
  4. As a result, `self.__waiter` remains permanently stuck as a cancelled `Future` for that qube across restarts until `qubesd` itself is restarted: every subsequent `shutdown(wait=True)` and `kill()` fails immediately with `CancelledError`, and if `_ensure_shutdown_handled()` runs during `start()` or `remove_from_disk()`, it crashes them with `InvalidStateError` as well.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Default Qubes OS 4.3 (`r43`). Any running untrusted qube that ignores ACPI shutdown during any `qvm-shutdown --wait` (or `admin.vm.Shutdown+wait`) call triggers this reliably on timeout. No non-default configuration is required.
  - Unverified assumption: None on the core Python `asyncio` mechanics (the identical bug on `r44` was already reproduced and tested in upstream commit `c4116451`).

- **Decisive verification observation:**
  Against an `r43` `QubesVM` instance (or live R4.3 qube configured to ignore ACPI poweroff):
  1. Call `vm.shutdown(wait=True, timeout=0.1)` and observe `QubesVMShutdownTimeoutError`.
  2. Call `vm.kill()` (or trigger `on_libvirt_domain_stopped()` -> `_domain_stopped_coro()`).
  - Pre-fix (`r43`): `vm.kill()` immediately raises `asyncio.CancelledError` (before `_domain_stopped_coro` finishes), `_domain_stopped_coro()` fails with unhandled `asyncio.InvalidStateError`, `vm._QubesVM__waiter` remains non-`None` and cancelled, and every later `shutdown(wait=True)` / `kill()` after restarting the qube continues raising `asyncio.CancelledError` until `qubesd` restarts.
  - Post-fix (`asyncio.shield(waiter)` in `shutdown()` and `kill()`, plus clearing `self.__waiter = None` before checking `if not waiter.done():` in `_domain_stopped_coro()` and `_ensure_shutdown_handled()`): `vm.kill()` waits cleanly for stop cleanup and returns normally, `_domain_stopped_coro()` clears `self.__waiter` without `InvalidStateError`, and subsequent restarts/shutdowns work cleanly.

- **Duplicate check:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - Result: **Known on `r44`, missed backport on `r43` (unfixed in `r43`).** Upstream commit `c41164514b6f3a997fcf3dc0dac0c5190e813c2a` ("vm: do not cancel the shared lifecycle waiter on timeout", 2026-11-03) fixed this on `main` (`r44`), where the waiter had been refactored to `self._lifecycle_waiter` inside `change_libvirt_state()`. In `/srv/lanes/qubeswave/ref/tracker/work/N2-core-fresh/results.json:354`, the prior audit explicitly skipped backporting `c4116451` to `release4.3` as `"not_applicable": ["c4116451 (no _lifecycle_waiter on release4.3)"]`, overlooking that `release4.3` still carries the identical shared-future bug under `self.__waiter`.

- **`r44` tree status:**
  - **Fixed in `r44`.** `r44/qubes-core-admin/qubes/vm/qubesvm.py:1808` (`change_libvirt_state`) uses `await asyncio.wait_for(asyncio.shield(waiter), timeout=timeout)`.

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.shutdown:1663` and `qubesidx.py query "asyncio wait_for shared future waiter cancelled InvalidStateError set_result"`.
  - Checked hits:
    1. `r44` `qubes-core-admin/qubes/vm/qubesvm.py:1790-1822` (`change_libvirt_state` / `end_lifecycle_waiter`): fixed via `asyncio.shield(waiter)` (commit `c4116451`); note `end_lifecycle_waiter` still calls `set_result`/`set_exception` before clearing `self._lifecycle_waiter[event] = None`, which is safe only while all awaits remain shielded.
    2. `r43` `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:517-529` (`RPCConfirmationWindow._wait_for_close`): creates a fresh local `asyncio.Future()` per invocation (not shared/cached), so not vulnerable.
    3. `r43` `qubes-core-admin/qubes/vm/qubesvm.py:1388-1394, 1642-1648, 1685-1699, 1719-1730`: all four methods sharing `self.__waiter` in `r43` are part of this lead.

- **Confidence:** `high` — deterministic `asyncio.wait_for` cancellation of an unshielded shared `Future`, confirmed by the upstream `r44` fix commit `c4116451` and exact verbatim presence of the unpatched `self.__waiter` code in `r43`.
