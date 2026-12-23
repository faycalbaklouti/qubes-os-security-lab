# Security Audit Findings — Chunk Q44-G-0137

Target: `qubes-core-admin/qubes/vm/qubesvm.py:2108-2844` (tree `r44`).

## LEAD Q44-G-0137-01 | qubes-core-admin/qubes/vm/qubesvm.py:2327 | Unbounded guest stdout/stderr buffering in run_service_for_stdio and run_for_stdio enables dom0 qubesd OOM DoS, and cancellation leaks qrexec-client subprocesses

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (also `USBVM -> dom0`, `NetVM -> dom0`, `AudioVM/GuiVM -> dom0`).
- **Call chain:**
  1. Compromised guest VM runs a dom0-invoked qrexec RPC service (or command via `run_for_stdio`), reached from `qubesd` in dom0 via multiple default paths:
     - Host suspend/resume (any running qube, 60 s timeout): `qubes-core-admin/qubes/api/internal.py:371,416` -> `qubes-core-admin/qubes/vm/qubesvm.py:2154-2157` (`qubes.SuspendPre`) and `qubesvm.py:2211-2218` (`qubes.SuspendPost`) -> `QubesVM.run_service_for_stdio` (`qubesvm.py:2327-2356`).
     - USB attach/detach (any AppVM or `sys-usb`, **no timeout**): `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714` (`qubes.USBAttach`) and `:752` (`qubes.USBDetach`) -> `QubesVM.run_service_for_stdio`.
     - Online disk resize (any running qube, **no timeout**): `qubes-core-admin/qubes/storage/__init__.py:714` (`qubes.ResizeDisk`) -> `QubesVM.run_service_for_stdio`.
     - PCI device detach (any PCI qube, **no timeout**): `qubes-core-admin/qubes/ext/pci.py:516` (`qubes.DetachPciDevice`) -> `QubesVM.run_service_for_stdio`.
     - Preloaded DispVM readiness (~60 s timeout): `qubes-core-admin/qubes/vm/dispvm.py:663-668` (`qubes.WaitForSession` / `qubes.WaitForRunningSystem`) -> `QubesVM.run_service_for_stdio`.
     - NetVM uplink wait (10 s timeout): `qubes-core-admin/qubes/vm/mix/net.py:390-394` (`qubes.WaitForNetworkUplink`) -> `QubesVM.run_service_for_stdio`.
     - Microphone attach/detach (`AudioVM`, **no timeout**): `qubes-gui-daemon/qubesguidaemon/mic.py:148,183` -> `QubesVM.run_service_for_stdio`.
     - AppMenu sync (`GuiVM`, **no timeout**): `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,100` (`run_service_for_stdio`) and `:81,107` -> `QubesVM.run_for_stdio` (`qubesvm.py:2375-2395`).
     - Backup passphrase (**no timeout**): `qubes-core-admin/qubes/api/admin.py:2448` -> `QubesVM.run_service_for_stdio`.
  2. `QubesVM.run_service_for_stdio` (`qubesvm.py:2338-2349`) and `QubesVM.run_for_stdio` (`qubesvm.py:2380-2388`) spawn `/usr/bin/qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c:395-426`) with `stdout=subprocess.PIPE` and `stderr=subprocess.PIPE` and call `await p.communicate(input=input)`.
  3. `qrexec-client` forwards all `MSG_DATA_STDOUT` and `MSG_DATA_STDERR` frames from the guest over Xen vchan (64 KiB ring buffer) directly to its stdout/stderr pipes without any byte cap.

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** The volume and rate of bytes written to stdout and stderr by the guest-side RPC handler (or shell command), and whether/when the guest closes the streams (causing `asyncio.wait_for` timeouts).
- **Vulnerable code (`qubes-core-admin/qubes/vm/qubesvm.py:2327-2356` and `2375-2395`):**
```python
    async def run_service_for_stdio(self, *args, input=None, **kwargs):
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
```python
    async def run_for_stdio(self, *args, input=None, **kwargs):
        kwargs.setdefault("stdin", subprocess.PIPE)
        kwargs.setdefault("stdout", subprocess.PIPE)
        kwargs.setdefault("stderr", subprocess.PIPE)
        if kwargs["stdin"] == subprocess.PIPE and input is None:
            # workaround for https://bugs.python.org/issue39744
            input = b""
        p = await self.run(*args, **kwargs)
        stdouterr = await p.communicate(input=input)

        if p.returncode:
            raise subprocess.CalledProcessError(
                p.returncode, args[0], *stdouterr
            )

        return stdouterr
```
- **What goes wrong:**
  1. **Dom0 `qubesd` OOM DoS:** `asyncio.subprocess.Process.communicate()` reads `p.stdout` and `p.stderr` to EOF into unbounded in-memory `bytearray` objects inside the single dom0 `qubesd` process. Even callers that discard `stdout` and truncate `stderr` to 4096 bytes via `sanitize_stderr_for_log()` (`qubesvm.py:2155,2213`; `core3ext.py:714,752`) leave both pipes enabled and only truncate *after* `p.communicate()` finishes buffering the full output. Over Xen vchan (hundreds of MiB/s), a compromised guest streaming zeros to stdout/stderr can allocate gigabytes in `qubesd` within seconds (within the 60 s `suspend_timeout`, or indefinitely on callers with no timeout such as `qubes.USBAttach`/`USBDetach`/`ResizeDisk`/`DetachPciDevice`), exhausting dom0 RAM (~4 GiB default) and triggering the dom0 OOM killer against `qubesd` or other critical dom0 daemons, causing persistent system-wide DoS across all qubes.
  2. **Orphan `qrexec-client` subprocess & vchan port leak on timeout:** Neither `run_service_for_stdio` nor `run_for_stdio` catches `BaseException` (`asyncio.CancelledError`) to kill and reap `p`. When a caller wraps `run_service_for_stdio` in `asyncio.wait_for(..., timeout)` (`qubesvm.py:2154`, `qubesvm.py:2211`, `dispvm.py:663`, `mix/net.py:390`) and the guest stalls past the timeout, `asyncio.wait_for` cancels `communicate()` without terminating `p`. The `qrexec-client` subprocess remains alive in dom0 holding open pipe FDs, a `qrexec-daemon` vchan data port (`MAX_CLIENTS`), and an unreaped child PID until the guest closes it or shuts down.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** Any compromised AppVM, DispVM, NetVM (`sys-net`), or USBVM (`sys-usb`) can trigger this whenever dom0 invokes any of the default `run_service_for_stdio` paths (host suspend/resume, USB attach/detach, disk resize, PCI detach, NetVM uplink wait, or preloaded DispVM startup). Root or write access to the guest's `/etc/qubes-rpc/*` handler (standard in a compromised guest; default Qubes VMs have passwordless sudo) is sufficient.
- **Unverified assumptions:** Exact vchan throughput and time-to-OOM in a default 4 GiB dom0 have not been measured live (source review only); however `asyncio.subprocess.Process.communicate()` unbounded buffering and failure to kill `p` on `asyncio.wait_for` timeout were directly verified against Python's stdlib implementation.

### Decisive verification observation
- Replace `/etc/qubes-rpc/qubes.SuspendPre` (or `qubes.USBAttach` / `qubes.ResizeDisk`) in a test qube with a handler that writes a large bounded test volume (e.g., 512 MiB of zeros) to stdout and/or sleeps past `suspend_timeout`. Measure dom0 `qubesd` RSS (`VmRSS` in `/proc/$(pidof qubesd)/status`) before and during the call, and check `pgrep -a qrexec-client` after `asyncio.wait_for` expires:
  - Pre-fix: `qubesd` RSS grows linearly with guest stdout/stderr volume (hundreds of MiB to OOM), and on timeout `qrexec-client` remains alive in `ps` after `suspend()` logs `"timed out ... suspending anyway"`.
  - Post-fix: `run_service_for_stdio` / `run_for_stdio` enforce a bounded read cap (and `suspend`/`resume` set `stdout=subprocess.DEVNULL`), keeping `qubesd` RSS flat, and terminate/kill and reap `p` in an `except BaseException:` block on timeout/cancellation so zero orphan `qrexec-client` processes remain.

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` targets `qubesdb-daemon` and `qmemman`, not `qubesd` `run_service_for_stdio`.
  - `ADV:60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap` targets `xenconsoled` log files, not `qubesd`.
  - `Rudd-O/ansible-qubes#22` targets third-party `ansible-qubes`.
- **Status:** New (not previously reported or fixed).

### Comparison with r43
- **Present in `r43`:** Yes — `qubes-core-admin/qubes/vm/qubesvm.py:1912-1941` (`run_service_for_stdio`) and `1960-1980` (`run_for_stdio`) are line-for-line identical in `r43`.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_service_for_stdio` and `qubesidx.py query --tree r44 "asyncio subprocess communicate unbounded stdout stderr from untrusted VM qrexec"`.
- Checked hits:
  - `qubes-core-admin/qubes/vm/adminvm.py:391-417` (`AdminVM.run_service_for_stdio`): same unbounded `await p.communicate(input=input)` without cancellation cleanup, though it runs services locally in dom0 rather than an untrusted guest.
  - `qubes-core-qrexec/qrexec/client.py:57-80` (`call_async`) and `:37-54` (`call`): `call_async` calls `await process.communicate(to_communicate)` and `call` calls `subprocess.check_output()` without an output byte cap (same pattern if ever called from dom0 against an untrusted VM).
  - `qubes-core-admin/qubes/api/internal.py:345-355,448-458` (`suspend_pre` / `suspend_post`): passes `stdout=DEVNULL, stderr=DEVNULL` (immune to OOM), but wraps `p.wait()` in `asyncio.wait_for(..., qubes.config.suspend_timeout)` without killing `p` on `TimeoutError` (same orphan `qrexec-client` subprocess leak).

### Confidence
- **high** — Every step from guest stdout/stderr over Xen vchan through `qrexec-client.c` into `qubesd`'s unbounded `p.communicate()` is verified directly in source, reaches `qubesd` across multiple default Qubes OS paths (several without timeouts), and the subprocess leak on `asyncio.wait_for` cancellation was directly verified in Python.

---

## LEAD Q44-G-0137-02 | qubes-core-admin/qubes/vm/qubesvm.py:2152 | Guest disconnecting qrexec-agent causes uncaught QubesVMError in suspend() and resume(), preventing VM suspend and skipping domain-resumed

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (any running AppVM, DispVM, NetVM, or USBVM with default `qrexec` feature enabled).
- **Call chain:**
  1. Inside the guest, attacker stops/kills `qubes-qrexec-agent` (closing the vchan control channel on port 512 without reconnecting, or reconnecting with an invalid `MSG_HELLO`).
  2. In dom0, `qrexec-daemon` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1784-1788`) detects `!libvchan_is_open(vchan)` and calls `handle_agent_restart()` (`qrexec-daemon.c:1592-1596`), which immediately calls `unlink_qrexec_socket()` (`qrexec-daemon.c:165-178`), unlinking `/var/run/qubes/qrexec.<name>`. (Sending a malformed `MSG_HELLO` on reconnect additionally makes `qrexec-daemon` exit immediately with the socket unlinked.)
  3. On host suspend (`internal.SuspendPre` at `qubes-core-admin/qubes/api/internal.py:371`) or `admin.vm.Suspend` (`qubes/api/admin.py:1323`), `qubesd` calls `QubesVM.suspend()` (`qubesvm.py:2142-2186`).
  4. `QubesVM.suspend()` (`qubesvm.py:2152-2170`) checks `self.features.check_with_template("qrexec", False)` (still `True`), calls `self.run_service_for_stdio("qubes.SuspendPre", user="root")` -> `QubesVM.run_service()` (`qubesvm.py:2308`), where `self.is_qrexec_running()` (`qubesvm.py:3108`, checking `os.path.exists("/var/run/qubes/qrexec.%s" % name)`) returns `False` and raises `qubes.exc.QubesVMError(self, "Domain ...: qrexec not connected")`.
  5. Symmetrically on resume (`internal.SuspendPost` at `qubes/api/internal.py:416` or `admin.vm.Resume` at `qubes/api/admin.py:1335`), `QubesVM.resume()` (`qubesvm.py:2210-2232`) calls `self.run_service_for_stdio("qubes.SuspendPost", ...)` without catching `qubes.exc.QubesVMError`, aborting before `await self.fire_event_async("domain-resumed")` (`qubesvm.py:2231`).

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** Liveness of the guest's own `qrexec-agent` vchan control connection.
- **Vulnerable code (`qubes-core-admin/qubes/vm/qubesvm.py:2152-2177` and `2207-2232`):**
```python
        if self.features.check_with_template("qrexec", False):
            try:
                await asyncio.wait_for(
                    self.run_service_for_stdio("qubes.SuspendPre", user="root"),
                    qubes.config.suspend_timeout,
                )
            except subprocess.CalledProcessError as e:
                self.log.warning(
                    "qubes.SuspendPre failed with %d (stderr: %s), suspending "
                    "anyway",
                    e.returncode,
                    qubes.utils.sanitize_stderr_for_log(e.stderr),
                )
            except asyncio.TimeoutError:
                self.log.warning(
                    "qubes.SuspendPre timed out after %d seconds, suspending "
                    "anyway",
                    qubes.config.suspend_timeout,
                )
        try:
            async with self.change_libvirt_state(event="PMSUSPENDED"):
                self.libvirt_domain.pMSuspendForDuration(
                    libvirt.VIR_NODE_SUSPEND_TARGET_MEM,
                    0,
                    0,
                )
```
```python
        if self.get_power_state() == "Suspended":
            async with self.change_libvirt_state(event="STARTED"):
                self.libvirt_domain.pMWakeup()
            if self.features.check_with_template("qrexec", False):
                try:
                    await asyncio.wait_for(
                        self.run_service_for_stdio(
                            "qubes.SuspendPost",
                            user="root",
                            connection_timeout=qubes.config.suspend_timeout,
                        ),
                        qubes.config.suspend_timeout,
                    )
                except subprocess.CalledProcessError as e:
                    self.log.warning(
                        "qubes.SuspendPost failed with %d (stderr: %s)",
                        e.returncode,
                        qubes.utils.sanitize_stderr_for_log(e.stderr),
                    )
                except asyncio.TimeoutError:
                    self.log.warning(
                        "qubes.SuspendPost timed out after %d seconds",
                        qubes.config.suspend_timeout,
                    )
            await self.fire_event_async("domain-resumed")
```
- **What goes wrong:**
  - Unlike `qubes/api/internal.py:330-341` (which catches `qubes.exc.QubesException` around `qubes.SuspendPreAll`) and unlike `suspend()`'s own explicit intent (`"suspending anyway"` on failure/timeout), `QubesVM.suspend()` fails to catch `qubes.exc.QubesVMError` (or check `self.is_qrexec_running()`).
  - A single compromised guest that stops `qrexec-agent` causes `QubesVM.suspend()` to abort **before** `pMSuspendForDuration()` or `pause()`. The guest stays running (unsuspended and unpaused), `admin.vm.Suspend` fails, and `internal.SuspendPre` (`qubes/api/internal.py:378-383`) raises `QubesException("Failed to suspend some qubes: ...")`. On systems where `52qubes-pause-vms` masks `qubesd-query`'s failure via `tr` (or when suspending individual qubes), the compromised guest prevents proper suspend/pause during host sleep; if sleep fails on the error, a single guest blocks host suspend (DoS).
  - In `QubesVM.resume()`, an uncaught `QubesVMError` when `qrexec-agent` is disconnected after wake skips `await self.fire_event_async("domain-resumed")` (`qubesvm.py:2231`), bypassing dom0 post-resume handlers such as `qubesusbproxy/core3ext.py:790` (`_auto_attach_devices`).

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** Any default Linux or Windows qube (`features["qrexec"] == True`) controlled by an attacker. Stopping `qubes-qrexec-agent` inside the guest requires only guest root (default passwordless sudo in Qubes AppVMs).
- **Unverified assumptions:** None in the core code path — `qrexec-daemon.c:1596`, `qubesvm.py:2152-2170`, `qubesvm.py:2210-2232`, `qubesvm.py:2308`, `qubesvm.py:3108`, and `internal.py:371-383` are all directly verified in `r44` source.

### Decisive verification observation
- In a running default AppVM, stop `qubes-qrexec-agent` (so `/var/run/qubes/qrexec.<vm>` disappears in dom0), then invoke `qvm-suspend <vm>` (or `internal.SuspendPre`):
  - Pre-fix: `QubesVM.suspend()` raises `QubesVMError("Domain '<vm>': qrexec not connected")`, `internal.SuspendPre` fails with `"Failed to suspend some qubes"`, and the VM remains in `Running` power state instead of `Suspended`/`Paused`.
  - Post-fix: `suspend()` (and `resume()`) either check `self.is_qrexec_running()` or catch `qubes.exc.QubesVMError`, log a warning, and proceed to `pMSuspendForDuration()`/`pause()` (and `domain-resumed` in `resume()`).

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `03-gpt62-astra-cross-component-invariants.md` (B4/B5/B6) noted `52qubes-pause-vms` masking `qubesd-query` exit codes; `04-cross-software-interactions.md` (#12) noted unawaited preload cleanup in `internal.SuspendPre`. Neither reported uncaught `QubesVMError` in `QubesVM.suspend()`/`resume()` when a guest disconnects `qrexec-agent`.
- **Status:** New.

### Comparison with r43
- **Present in `r43`:** Yes — `qubes-core-admin/qubes/vm/qubesvm.py:1732-1774` (`suspend`) and `1787-1821` (`resume`) have the exact same missing `QubesVMError` catch.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.suspend` and `qubesidx.py query --tree r44 "SuspendPre SuspendPost qrexec not connected QubesVMError suspend pause"`.
- Checked hits:
  - `qubes-core-admin/qubes/api/internal.py:330-341,433-444` (`suspend_pre` / `suspend_post`): properly catches `qubes.exc.QubesException` around `vm.run_service("qubes.SuspendPreAll"/"SuspendPostAll")`, confirming the omission in `QubesVM.suspend()` and `QubesVM.resume()`.
  - `qubes-core-admin/qubes/vm/adminvm.py:272-278` (`AdminVM.suspend`): raises `NotImplementedError` (not applicable).
  - `qubes-core-admin/qubes/vm/remotevm.py:90-91` (`RemoteVM.suspend`): raises `NotImplementedError` (not applicable).

### Confidence
- **high** — Every step from guest stopping `qrexec-agent` -> `qrexec-daemon` unlinking the socket -> `is_qrexec_running()` returning `False` -> uncaught `QubesVMError` aborting `suspend()` before `pMSuspendForDuration()`/`pause()` is directly proven in source.

---

## LEAD Q44-G-0137-03 | qubes-core-admin/qubes/vm/qubesvm.py:2832 | Unvalidated boot-mode.default-user feature in get_default_user() and missing '--' in run_service()/run() allow CLI option injection into dom0 qrexec-client

### Trust boundary and call chain
- **Trust boundary:** `StandaloneVM / TemplateVM -> dom0` (and delegated Admin API client with `admin.vm.feature.Set` -> dom0 / target VM).
- **Call chain:**
  1. Compromised StandaloneVM or TemplateVM writes to its QubesDB `/features-request/boot-mode.kernelopts.x = ""`, `/features-request/boot-mode.default-user.x = "-h"` (or `"-x"`, `"-l..."`, `""`, `"a b"`), and `/features-request/boot-mode.active = "x"` (and for a TemplateVM, optionally `/features-request/boot-mode.appvm-default = "x"`, propagating to all AppVMs/DispVMs using that template) and invokes `qubes.FeaturesRequest`.
  2. `QubesMiscAPI.qubes_features_request` (`qubes-core-admin/qubes/api/misc.py:52-75`) checks only `safe_set = string.ascii_letters + string.digits + "-.,_= "`, which permits empty strings, leading `-`, spaces, `,`, and `=`.
  3. `CoreFeatures.qubes_features_request` (`qubes-core-admin/qubes/ext/core_features.py:123-206`) accepts `boot-mode.kernelopts.x`, `boot-mode.default-user.x`, and `boot-mode.active = "x"` verbatim into `vm.features` with **no username validation** (unlike the `default_user` property, whose `on_property_pre_set_default_user` handler at `qubesvm.py:1381-1396` explicitly rejects empty strings, leading `-`, and characters outside `[a-zA-Z0-9_-.]`). (Separately, `boot-mode.default-user.*` is not in `PROHIBITED_FEATURES` at `qubes/ext/admin.py:30-35`, and `admin.vm.feature.Set` at `qubes/api/admin.py:1552` allows all printable ASCII `[\x20-\x7E]*` including `:`.)
  4. Because `QubesVM.bootmode` defaults to `_default_bootmode` (`qubesvm.py:231-257`), `self.bootmode` resolves to `"x"`, and `QubesVM.get_default_user()` (`qubesvm.py:2824-2837`) returns the unvalidated feature value directly.
  5. Any dom0 caller invoking `QubesVM.run_service(..., user=None)` (`qubesvm.py:2295-2325`) — e.g. `qubes.Backup` (`backup.py:876`), `qubes.BackupPassphrase` (`api/admin.py:2448`), `qubes.WaitForSession` (`dispvm.py:664`), `qubes.AudioInputEnable/Disable` (`mic.py:148,183`), `qubes.UpdateAppMenusFor/RemoveAppMenusFor` (`qubesappmenusext/__init__.py:74,100`), `qubes.GetAppmenus` (`receive.py:140`), `qubes.GetImageRGBA` (`qubesimgconverter/__init__.py:277`) — or `QubesVM.run(..., user=None)` (`qubesvm.py:2364-2373`) passes `"{}:QUBESRPC {} {}".format(user, service, source)` or `"{}:{}".format(user, command)` to `/usr/bin/qrexec-client` **without `"--"`**.

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** The `boot-mode.default-user.<mode>` string (characters in `[A-Za-z0-9-.,_= ]` from a StandaloneVM/TemplateVM via `qubes.FeaturesRequest`, or any printable ASCII including `:` from a delegated `admin.vm.feature.Set` caller).
- **Vulnerable code (`qubes-core-admin/qubes/vm/qubesvm.py:2824-2837`, `2295-2325`, `2364-2373`):**
```python
    def get_default_user(self):
        if self.bootmode == "default":
            return self.default_user
        bootmode_default_user = self.features.check_with_template(
            f"boot-mode.default-user.{self.bootmode}", None
        )
        if bootmode_default_user is None:
            return self.default_user
        return bootmode_default_user
```
```python
        if user is None:
            user = self.get_default_user()
...
        return await asyncio.create_subprocess_exec(
            qubes.config.system_path["qrexec_client_path"],
            "-d",
            str(name),
            *(("-w", str(connection_timeout)) if connection_timeout else ()),
            *(("-t", "-T") if filter_esc else ()),
            "{}:QUBESRPC {} {}".format(user, service, source),
            **kwargs,
        )
```
```python
        if user is None:
            user = self.get_default_user()

        return await asyncio.create_subprocess_exec(
            qubes.config.system_path["qrexec_client_path"],
            "-d",
            str(self.name),
            "{}:{}".format(user, command),
            **kwargs,
        )
```
- **What goes wrong:**
  - `qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c:188-253`) parses `argv` using `getopt_long(argc, argv, "hd:l:eEc:p:tTw:Wk", longopts, NULL)` with no `--` terminator from `run_service()`/`run()`.
  - When `user` starts with `"-h"` or any unknown short option such as `"-x"`, `qrexec-client.c:248-250` hits `case 'h': default: usage(argv[0], 0);`, printing usage text to stdout and **exiting with exit code 0** without contacting the VM (spoofing success of `run_service`/`run_service_for_stdio`/`run`/`run_for_stdio`).
  - When `user` starts with an argument-taking option (`-l`, `-d`, `-p`, `-w`, `-c`), `getopt_long` consumes the entire `"{}:..."` argument as `optarg`, leaving `optind == argc`, so `qrexec-client.c:252` exits with `usage(argv[0], 1)` — breaking every default-user `run_service`/`run` call. (Because `"{}:..."` is the final and sole remaining argv element, `-l <local_prog>` cannot currently reach `do_exec()` in dom0, so this does not yield dom0 RCE today.)
  - Additionally, if a delegated caller with `admin.vm.feature.Set` (which permits `:`) sets `boot-mode.default-user.<mode>` to `"user:evil"`, `get_default_user()` bypasses `_setter_default_user`'s prohibition on `:` (`qubesvm.py:135`) and injects an extra `:` into `"{}:..."` and `qrexec-daemon`'s `DEFAULT:` expansion.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** Attacker controls a StandaloneVM or TemplateVM (where `hasattr(vm, "template")` is False so `CoreFeatures` processes `qubes.FeaturesRequest`), or holds `admin.vm.feature.Set` permission on a target VM. Notice that because a compromised StandaloneVM/TemplateVM already controls its own RPC handlers, the immediate cross-boundary impact in dom0 is CLI option injection into a dom0 binary (`qrexec-client`) and violation of the `on_property_pre_set_default_user` security invariant, not dom0 code execution.
- **Unverified assumptions:** External repositories outside `trees/r44` (such as `qubes-core-admin-client` `qvm-run` or GUI tools) were not inspected to see whether any other consumer passes `boot-mode.default-user.*` before additional positional arguments or into a shell.

### Decisive verification observation
- Set `boot-mode.kernelopts.t = ""`, `boot-mode.default-user.t = "-h"`, and `boot-mode.active = "t"` via `qubes.FeaturesRequest` from a StandaloneVM/TemplateVM, then call `vm.run_service_for_stdio("qubes.WaitForSession")` (or any default-user `run_service` / `run` call) in dom0:
  - Pre-fix: `vm.get_default_user()` returns `"-h"`, `qrexec-client` parses `-h` as `--help`, prints its usage banner to stdout, and exits `0` without contacting the VM (and `"-l..."` exits `1` with usage error).
  - Post-fix: `core_features.py` and `get_default_user()` (or a `domain-feature-pre-set:boot-mode.default-user.*` handler) enforce the same username rules as `on_property_pre_set_default_user` (`qubesvm.py:1381-1396`), and `run_service()`/`run()` pass `"--"` before the `"{}:..."` argument to `qrexec-client`.

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: no prior QSB, advisory, or issue covers `boot-mode.default-user.*` validation bypass or missing `"--"` in `QubesVM.run_service()`/`run()`.
- **Status:** New.

### Comparison with r43
- **Present in `r43`:** Yes — `get_default_user` (`qubesvm.py:2347-2360`), `run_service` (`1835-1910`), and `run` (`1943-1958`) are identical in `r43`.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.get_default_user`, `similar ...:QubesVM.run_service`, and `qubesidx.py query --tree r44 "qrexec-client subprocess missing -- option injection default_user boot-mode"`.
- Checked hits:
  - `qubes-core-admin/qubes/vm/qubesvm.py:2587-2643` (`QubesVM.start_qrexec_daemon`): properly inserts `"--"` before `self.get_default_user()` (`:2606`), so `qrexec-daemon` is not option-injectable.
  - `qubes-core-admin/qubes/vm/adminvm.py:329-389` (`AdminVM.run_service`): passes `"--"` after `runuser -u user` (`:376`) and reads `user` from dom0 `grp.getgrnam("qubes")`, not `get_default_user()`.
  - `qubes-core-qrexec/qrexec/client.py:83-101` (`make_command`): omits `"--"` in the dom0 `qrexec-client` invocation (`:91-96`), though it hardcodes `"DEFAULT:QUBESRPC ..."` so leading `-` cannot enter through `user` there (while `QREXEC_CLIENT_VM` at `:98` does pass `"--"`).

### Confidence
- **medium** — Option injection into dom0 `qrexec-client` and bypass of `on_property_pre_set_default_user` are 100% source-verified, but direct dom0 code execution via `-l` is blocked by `optind >= argc` in `qrexec-client.c:252`, limiting immediate dom0 impact to defense-in-depth breakage / spoofed exit-0 usage output.

---

## LEAD Q44-G-0137-04 | qubes-core-admin/qubes/vm/qubesvm.py:2172 | Unbounded change_libvirt_state(event="PMSUSPENDED") wait in suspend() has no timeout and is never resolved if the guest stops or ignores S3

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (any running guest during host suspend or `admin.vm.Suspend`).
- **Call chain:**
  1. Host suspend invokes `internal.SuspendPre` (`qubes-core-admin/qubes/api/internal.py:371-373`), which schedules `asyncio.create_task(vm.suspend())` for every running VM and awaits `done, _ = await asyncio.wait(coros)` with **no timeout**.
  2. `QubesVM.suspend()` (`qubes-core-admin/qubes/vm/qubesvm.py:2171-2185`) enters `async with self.change_libvirt_state(event="PMSUSPENDED"):` (`timeout=None`) and calls `self.libvirt_domain.pMSuspendForDuration(libvirt.VIR_NODE_SUSPEND_TARGET_MEM, 0, 0)`.
  3. `QubesVM.change_libvirt_state()` (`qubesvm.py:1791-1807`) creates `self._lifecycle_waiter["PMSUSPENDED"]` and executes `await asyncio.wait_for(asyncio.shield(waiter), timeout=None)`.
  4. The waiter is only resolved by `on_libvirt_domain_pmsuspended()` (`qubesvm.py:1889-1900`). If the guest instead powers off, reboots, or crashes during/after `pMSuspendForDuration()`, libvirt delivers `VIR_DOMAIN_EVENT_STOPPED` -> `on_libvirt_domain_stopped()` -> `_domain_stopped_coro()` (`qubesvm.py:1935-1985`), which **only** calls `self.end_lifecycle_waiter(event="STOPPED")` (`:1975`) and never resolves or fails `"PMSUSPENDED"` (nor `"SUSPENDED"`, `"RESUMED"`, `"STARTED"`).

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** Guest ACPI/Xen S3 suspend cooperation and guest self-shutdown/crash timing (including scheduling a self-shutdown during `qubes.SuspendPre` right before `pMSuspendForDuration()`).
- **Vulnerable code (`qubes-core-admin/qubes/vm/qubesvm.py:2171-2185` and `1791-1807`):**
```python
        try:
            async with self.change_libvirt_state(event="PMSUSPENDED"):
                self.libvirt_domain.pMSuspendForDuration(
                    libvirt.VIR_NODE_SUSPEND_TARGET_MEM,
                    0,
                    0,
                )
        except libvirt.libvirtError as e:
            if e.get_error_code() == libvirt.VIR_ERR_OPERATION_UNSUPPORTED:
                # OS inside doesn't support full suspend, just pause it
                await self.pause()
            else:
                self.log.warning("Failed to suspend qube")
                raise
```
- **What goes wrong:**
  - New in `r44`, `suspend()` wraps `pMSuspendForDuration()` in `change_libvirt_state(event="PMSUSPENDED")` with `timeout=None`.
  - If `pMSuspendForDuration()` returns success asynchronously (e.g., after sending an ACPI sleep trigger / XenStore suspend request) and the untrusted guest either ignores S3 or triggers a self-poweroff/crash (`VIR_DOMAIN_EVENT_STOPPED`), `VIR_DOMAIN_EVENT_PMSUSPENDED` never arrives.
  - Because `change_libvirt_state` has `timeout=None` and `_domain_stopped_coro` never fails pending `"PMSUSPENDED"` waiters, `vm.suspend()` hangs **indefinitely** — and `internal.SuspendPre`'s unbounded `await asyncio.wait(coros)` wedges host suspend forever, even after the user destroys the offending VM with `qvm-kill`.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** Any running guest (HVM or PVH) during host suspend (`internal.SuspendPre`) or `admin.vm.Suspend`.
- **Unverified assumptions (must be verified against installed libvirt/Xen):** The libvirt `libxl_driver.c` implementation of `libxlDomainPMSuspendForDuration` is outside `/srv/lanes/qubeswave/trees/r44`. If libvirt's `libxlDomainPMSuspendForDuration` synchronously blocks until Xen confirms `SHUTDOWN_suspend` and always emits `VIR_DOMAIN_EVENT_PMSUSPENDED` before returning 0 (or raises `libvirtError` on guest timeout/shutdown), then the infinite-wait trigger window narrows to a race where `STOPPED` supersedes `PMSUSPENDED`; if `libxlDomainPMSuspendForDuration` returns 0 asynchronously after triggering ACPI S3 (e.g. `libxl_send_trigger(LIBXL_TRIGGER_SLEEP)`), any guest that ignores S3 or powers off deterministically hangs `vm.suspend()` and `internal.SuspendPre` forever.

### Decisive verification observation
- On a Qubes OS `r44` dom0, trigger `vm.suspend()` (or `internal.SuspendPre`) against a guest configured to (a) ignore ACPI S3 / Xen suspend requests and (b) immediately power off (`poweroff -f` / Xen `SHUTDOWN_poweroff`) as `qubes.SuspendPre` exits:
  - Pre-fix: observe whether `pMSuspendForDuration()` returns `0` without a subsequent `VIR_DOMAIN_EVENT_PMSUSPENDED`, leaving `vm.suspend()` and `internal.SuspendPre` hung indefinitely even after `qvm-kill`.
  - Post-fix: `change_libvirt_state(event="PMSUSPENDED", timeout=...)` uses a bounded timeout with fallback to `pause()` (or `QubesVMError`), and `_domain_stopped_coro` fails any pending non-`STOPPED` lifecycle waiters (`PMSUSPENDED`, `SUSPENDED`, `RESUMED`, `STARTED`) when the domain stops.

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch` fixed cancelled lifecycle waiters in `QubesVM.start()`, not unbounded `PMSUSPENDED` waiting or uncancelled non-`STOPPED` waiters on domain stop in `QubesVM.suspend()`.
- **Status:** New.

### Comparison with r43
- **Present in `r43`:** No — `r43` (`qubesvm.py:1759-1762`) calls `self.libvirt_domain.pMSuspendForDuration(...)` directly without `change_libvirt_state(event="PMSUSPENDED")`. This regression was introduced in `r44`.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py query --tree r44 "change_libvirt_state PMSUSPENDED lifecycle waiter timeout hang"`.
- Checked hits:
  - `qubes-core-admin/qubes/vm/qubesvm.py:2195` (`pause`), `:2208` (`resume`), `:2244` (`unpause`): also call `change_libvirt_state(...)` with `timeout=None` while `_domain_stopped_coro` only ends `"STOPPED"`; `resume()`/`:2208` (`pMWakeup()` -> `"STARTED"`) carries the same failure mode if a waking domain crashes/stops before `"STARTED"` arrives.
  - `qubes-core-admin/qubes/vm/qubesvm.py:2068` (`shutdown`): explicitly passes `timeout=timeout` (`self.shutdown_timeout`) when waiting on `STOPPED`, showing the bounded-timeout pattern already supported by `change_libvirt_state`.

### Confidence
- **medium** — Unbounded `timeout=None` on `change_libvirt_state(event="PMSUSPENDED")` and `_domain_stopped_coro` failing to end non-`STOPPED` waiters are 100% verified in `r44` source, while exploitability depends on whether libvirt's `libxlDomainPMSuspendForDuration` returns 0 asynchronously or races with `VIR_DOMAIN_EVENT_STOPPED` (libvirt source is outside `trees/r44`).
