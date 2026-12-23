# Security Findings: Q44-G-0116

## LEAD Q44-G-0116-01 | qubes-core-admin/qubes/storage/__init__.py:714 | Unsanitized guest stderr in Storage.resize enables dom0 terminal escape injection and Admin API NUL framing corruption

- **Trust boundary:** `guest -> dom0` (compromised running AppVM, DispVM, TemplateVM, or StandaloneVM attacking dom0 `qubesd` and dom0 admin tools/terminal).
- **Exact call chain:**
  1. Dom0 admin or Qubes Settings invokes `admin.vm.volume.Resize` (`qubes-core-admin/qubes/api/admin.py:667-679`), which calls `await self.dest.storage.resize(self.arg, size)` (`admin.py:677`).
  2. `Storage.resize` (`qubes-core-admin/qubes/storage/__init__.py:708-723`) resizes the backing volume (`__init__.py:711`) and, when `self.vm.is_running()` is true (`__init__.py:712`), invokes `await self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")` (`__init__.py:714-716`).
  3. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:2327-2356`) calls `self.run_service(*args, **kwargs)` (`qubesvm.py:2346`) with default `filter_esc=False` (`qubesvm.py:2257, 2322`), spawning `qrexec-client -d <vm> root:QUBESRPC qubes.ResizeDisk dom0` without `-t`/`-T`. In `qubes-core-qrexec/daemon/qrexec-client.c:179-180, 218-222` and `libqrexec/remote.c:92-93`, `replace_chars_stderr` stays `false`, so raw bytes from the guest's stderr pass untouched to dom0 `qubesd`.
  4. When the guest service exits non-zero, `Storage.resize` constructs `StoragePoolException` (`__init__.py:717-723`), which `QubesDaemonProtocol.send_exception` (`qubes-core-admin/qubes/api/__init__.py:579-588`) serializes into `b"\x32\x00" + exc_name + b"\x00" + traceback + b"\x00" + str(exc).encode("utf-8") + b"\x00"` and returns to the dom0 admin client (`qvm-volume resize`, Qubes Settings, or `qubesd` debug logs).
- **Attacker-controlled input, vulnerable code, and failure mode:**
  A compromised running guest controls `/etc/qubes-rpc/qubes.ResizeDisk` (or qrexec-agent), giving it full control over `e.stderr` and the exit status.

  ```python
  # qubes-core-admin/qubes/storage/__init__.py:712-723
        if self.vm.is_running():
            try:
                await self.vm.run_service_for_stdio(
                    "qubes.ResizeDisk", input=volume.name.encode(), user="root"
                )
            except subprocess.CalledProcessError as e:
                service_error = e.stderr.decode("ascii", errors="ignore")
                service_error = service_error.replace("%", "")
                raise StoragePoolException(
                    "Online resize of volume {} failed (you need to resize "
                    "filesystem manually): {}".format(volume, service_error)
                )
  ```

  Two security defects occur because `Storage.resize` neither enables `filter_esc=True` nor sanitizes `e.stderr` with `qubes.utils.sanitize_stderr_for_log(e.stderr)` (`qubes-core-admin/qubes/utils.py:377-388`):
  1. **Dom0 terminal escape / control-character injection:** `e.stderr.decode("ascii", errors="ignore").replace("%", "")` removes only `%` and bytes `>= 0x80`. All 7-bit ASCII control bytes `0x00..0x1F` and `0x7F` survive verbatim, including `0x1B` (`ESC`), `0x07` (`BEL`), `0x08` (`BS`), `0x0D` (`CR`), and `0x0A` (`LF`). When the returned `StoragePoolException` is printed by dom0 CLI tools (`qvm-volume resize`) or logged, raw ANSI/VT100 CSI/OSC/DCS escape sequences reach dom0's terminal emulator, enabling screen/output spoofing, window-title/clipboard manipulation (terminal-dependent), and log injection.
  2. **Admin API `0x32` NUL-delimiter framing corruption:** `QubesDaemonProtocol.send_exception` (`qubes/api/__init__.py:587`) uses `b"\0"` to delimit fields (`exc_type`, `traceback`, `format_string`, and format `args`). Because `0x00` is valid 7-bit ASCII, guest-injected `\x00` bytes in `e.stderr` pass into `str(exc)` and split the wire frame into extra NUL-terminated `args`. On the client side (`qubesadmin/base.py:126-141` and `qubesadmin/exc.py:31-34`, verified in reference extracts), `args = [arg.decode() for arg in args.split(b'\x00')[:-1]]` passes those guest-supplied strings to `format_string % tuple(args)`, raising an unhandled `TypeError: not all arguments converted during string formatting` in `qvm-volume` / `qubes-vm-settings` instead of `StoragePoolException`.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Preconditions: The attacker controls a running qube (root inside the qube, or modified guest qrexec-agent), and the user/admin resizes one of that running qube's writable volumes (`private` or `root`) via `qvm-volume resize` or Qubes Settings GUI — a standard, default Qubes OS workflow requiring no non-default configuration.
  - Unverified assumption: Exact terminal emulator response to specific OSC/CSI sequences depends on the dom0 terminal (default XFCE Terminal in Qubes dom0), and whether `qubes-vm-settings` renders `StoragePoolException` text as plain text or rich text in Qt was not verified because `qubes-manager` is outside the `r44` source tree.
- **Decisive observation for verification:**
  In a unit or live test of `Storage.resize` (and `admin.vm.volume.Resize`), have `qubes.ResizeDisk` return exit code 1 with `stderr` containing `\x1b[31mFAKE\x1b[0m\r\n` and separately `prefix\x00extra`. Observe that: (1) `StoragePoolException` message and the serialized `0x32` response contain raw `\x1b` and `\r\n` bytes instead of sanitized printable ASCII; and (2) with `\x00` in `stderr`, the `0x32` frame contains more than 4 NUL delimiters, causing client `0x32` decoding (`split(b'\x00', 4)` + `message_format % args`) to crash with `TypeError` instead of raising `StoragePoolException`. After fixing with `sanitize_stderr_for_log(e.stderr)` (and `filter_esc=True`), all control/ESC/NUL bytes are replaced with `_` and truncated to 4096 bytes.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  New. Neither `history.tsv` nor `ref/tracker/` reports unsanitized `qubes.ResizeDisk` stderr or `Storage.resize` escape/NUL injection. `AUDIT:exp-u62-2026-12-15` checked update tools (`qubes-vm-update`, `qubes.NotifyUpdates`) only; `QSB-118` covered `qvm-copy-to-vm` error reporting.
- **Presence in `r43`:**
  Yes. `r43/qubes-core-admin/qubes/storage/__init__.py:703-718` has the exact same vulnerable code.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/storage/__init__.py:Storage.resize`: top hits were storage driver `resize()` methods (`Volume.resize`, `ThinVolume.resize`, `ZFSVolume.resize`, `FileVolume.resize`, `ReflinkVolume.resize`, `CallbackVolume.resize`, `QubesAdminAPI.vm_volume_resize`) — none invoke guest qrexec services.
  - `qubesidx.py query --tree r44 -k 15 "run_service_for_stdio CalledProcessError stderr decode ascii unsanitized terminal escape unbounded"`: surfaced `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:2327`), `AdminVM.run_service_for_stdio`, `sanitize_stderr_for_log` (`qubes/utils.py:377`), and `Backup._monitor_process` (`qubes/backup.py:790`). Checked all non-test `run_service_for_stdio` / stderr-forwarding callers across `r44`:
    - `qubes-core-admin/qubes/vm/qubesvm.py:2163, 2224` (`qubes.SuspendPre`/`SuspendPost`): already uses `sanitize_stderr_for_log(e.stderr)`.
    - `qubes-desktop-linux-common/qubesappmenusext/__init__.py:77`: already uses `sanitize_stderr_for_log(e.stderr)`.
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:728-729, 760-761` (`qubes.USBAttach`/`USBDetach`): already uses `sanitize_stderr_for_log`.
    - `qubes-core-admin/qubes/backup.py:800-807` (`Backup._monitor_process`): filters to `c in string.printable and c not in "\r\n%{}"` (blocks ESC and NUL, though still allows `\t`/`\x0b`/`\x0c` and lacks a byte cap).
    - `qubes-core-admin/qubes/ext/pci.py:516-538` (`qubes.DetachPciDevice`): does not include `e.stderr` in the logged message (logs `CalledProcessError` object `e`, which prints only command and returncode).
  - Thus `Storage.resize` is uniquely missing `sanitize_stderr_for_log` among `qubesd`'s guest-stderr-forwarding callers.
- **Confidence:** `high` — directly proven from verbatim source across `Storage.resize`, `QubesVM.run_service`, `qrexec-client.c`, `QubesDaemonProtocol.send_exception`, and `qubesadmin/base.py`+`exc.py`, and clearly contrasted with every sibling `qubesd` caller that already calls `sanitize_stderr_for_log`.

---

## LEAD Q44-G-0116-02 | qubes-core-admin/qubes/storage/__init__.py:714 | Unbounded guest stdout/stderr buffering and missing timeout in Storage.resize enable dom0 qubesd OOM DoS and indefinite resize/save hang

- **Trust boundary:** `guest -> dom0` (compromised running qube triggering cross-boundary persistent denial of service against dom0 `qubesd` and admin callers).
- **Exact call chain:**
  1. Dom0 admin or Qubes Settings calls `admin.vm.volume.Resize` (`qubes-core-admin/qubes/api/admin.py:667-679`), which enters `try: await self.dest.storage.resize(self.arg, size) finally: self.app.save()`.
  2. `Storage.resize` (`qubes-core-admin/qubes/storage/__init__.py:708-723`) resizes the backing volume (`__init__.py:711`) and, when `self.vm.is_running()` is true (`__init__.py:712`), runs `await self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")` (`__init__.py:714-716`) with no `asyncio.wait_for` timeout, no `stdout=subprocess.DEVNULL`, and no output byte limit.
  3. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:2327-2356`) sets `stdout=subprocess.PIPE` and `stderr=subprocess.PIPE` (`qubesvm.py:2341-2342`), spawns `qrexec-client` (`qubesvm.py:2317-2325`), and executes `stdouterr = await p.communicate(input=input)` (`qubesvm.py:2349`), which reads both pipes into memory in the dom0 `qubesd` process until EOF with no byte cap and no timeout.
- **Attacker-controlled input, vulnerable code, and failure mode:**
  A compromised running guest controls `/etc/qubes-rpc/qubes.ResizeDisk` (running as root in the guest) and thus controls both the volume of data written to `stdout`/`stderr` and how long the service runs.

  ```python
  # qubes-core-admin/qubes/storage/__init__.py:708-723
    async def resize(self, volume, size):
        """Resizes volume a read-writable volume"""
        volume = self.get_volume(volume)
        await qubes.utils.coro_maybe(volume.resize(size))
        if self.vm.is_running():
            try:
                await self.vm.run_service_for_stdio(
                    "qubes.ResizeDisk", input=volume.name.encode(), user="root"
                )
            except subprocess.CalledProcessError as e:
                service_error = e.stderr.decode("ascii", errors="ignore")
                service_error = service_error.replace("%", "")
                raise StoragePoolException(
                    "Online resize of volume {} failed (you need to resize "
                    "filesystem manually): {}".format(volume, service_error)
                )
  ```

  1. **Dom0 `qubesd` OOM / memory exhaustion:** `Storage.resize` never uses `stdout`, yet does not pass `stdout=subprocess.DEVNULL`, and `p.communicate()` buffers both `stdout` and `stderr` without limit inside `qubesd`. Furthermore, on non-zero exit, `e.stderr` is decoded and embedded into `StoragePoolException` without truncation (and transmitted via `send_exception` over the admin socket). By streaming continuous output on `stdout` or `stderr` of `qubes.ResizeDisk`, a compromised guest grows `qubesd`'s resident memory in dom0 without bound until the Linux OOM killer terminates `qubesd` (or starves dom0), causing persistent denial of service across all qubes.
  2. **Indefinite hang and `qubes.xml` metadata desync:** Unlike sibling `qubesd` callers (`qubes.SuspendPre`/`SuspendPost` at `qubesvm.py:2154,2212`, preload at `dispvm.py:663`, `qubes.WaitForNetworkUplink` at `net.py:390`), `Storage.resize` does not wrap `run_service_for_stdio` in `asyncio.wait_for`. If the guest never exits `qubes.ResizeDisk`, `Storage.resize` awaits forever, wedging the `admin.vm.volume.Resize` request and dom0 caller (`qvm-volume resize` / Qubes Settings UI), leaking a dom0 `qrexec-client` process and coroutine, and preventing the `finally: self.app.save()` block in `admin.py:678-679` from persisting the already-resized volume size to `qubes.xml` (so a `qubesd` restart or dom0 reboot reverts `qubes.xml` to the old size while the backing LVM/reflink/file volume remains resized).
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Preconditions: Attacker controls a running qube and the user/admin resizes one of its volumes while it is running (standard Qubes OS operation). Default dom0 RAM allocation (typically 4 GiB) makes unbounded buffering in `qubesd` rapidly OOM-triggerable over high-throughput vchan/qrexec pipes.
  - Unverified assumption: Whether systemd restarts `qubesd` automatically after OOM kill or whether `MemoryMax` is set on `qubesd.service` in the shipped dom0 unit file was not checked in this source-only audit; either way, killing or hanging `qubesd` disrupts ongoing admin operations across all qubes.
- **Decisive observation for verification:**
  1. In a controlled test, have `qubes.ResizeDisk` emit a bounded large stream (e.g., 256 MiB) to `stdout` (or `stderr`) and monitor `qubesd` RSS during `Storage.resize`: observe `qubesd` RSS growing linearly with guest output (confirming unbounded buffering of both unused `stdout` and unclipped `stderr`).
  2. Have `qubes.ResizeDisk` sleep past any reasonable resize duration (e.g., 120 s) during `admin.vm.volume.Resize`: observe that `Storage.resize` never times out and `self.app.save()` in `admin.py:679` does not execute until the guest terminates.
  After fixing (`stdout=subprocess.DEVNULL`, bounded stderr read cap, and `asyncio.wait_for` timeout with subprocess termination on timeout), `qubesd` memory remains bounded and `admin.vm.volume.Resize` completes and saves `qubes.xml` within the timeout.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  New. Neither `history.tsv` nor `ref/tracker/` reports unbounded `stdout`/`stderr` buffering or missing timeout in `Storage.resize` / `qubes.ResizeDisk` (or `QubesVM.run_service_for_stdio`). (`ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` covered `qubesdb-daemon` and `qmemman`, not `qubesd`'s `Storage.resize` / `run_service_for_stdio`; `ADV:61` covered `qubes.GetDate` timeout.)
- **Presence in `r43`:**
  Yes. `r43/qubes-core-admin/qubes/storage/__init__.py:703-718` and `r43/qubes-core-admin/qubes/vm/qubesvm.py` have the same unbounded `run_service_for_stdio` call with no timeout and no `stdout=DEVNULL`/stderr cap.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/storage/__init__.py:Storage.resize`: returned storage-driver `resize` implementations only (none spawn guest qrexec services).
  - `qubesidx.py query --tree r44 -k 15 "run_service_for_stdio communicate timeout unbounded guest output OOM hang"`: surfaced `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:2327-2356`), `AdminVM.run_service_for_stdio`, `QubesVM.run_for_stdio`, and `qrexec_process_io`. Checked all non-test callers across `r44`:
    - **Shared root cause in `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:2349`):** `await p.communicate(input=input)` has no byte cap, so every caller invoking an untrusted guest shares the unbounded memory buffering risk (`qubes/vm/qubesvm.py:2155,2213`, `qubes/vm/dispvm.py:664`, `qubes/vm/mix/net.py:391`, `qubes/ext/pci.py:516`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714,752`, `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,100`).
    - **Missing timeout sibling variants:** `qubes-core-admin/qubes/ext/pci.py:516-520` (`qubes.DetachPciDevice`), `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714,752` (`qubes.USBAttach`/`qubes.USBDetach`), and `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,81,100,107` also lack `asyncio.wait_for` timeouts (in `pci.py:516`, a guest hanging `qubes.DetachPciDevice` blocks `libvirt_domain.detachDevice()` on line 521!). Also `qubes-core-admin/qubes/backup.py:800` performs unbounded `await proc.stderr.read()`.
    - By contrast, `qubes/ext/audio.py:109-115` explicitly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` (safe from OOM, though still lacks `wait_for`), and `qubesvm.py:2154,2212`, `dispvm.py:663`, `net.py:390` all wrap `run_service_for_stdio` in `asyncio.wait_for`.
- **Confidence:** `high` — the missing timeout, missing `stdout=subprocess.DEVNULL`, and unbounded `p.communicate()` in `Storage.resize` -> `QubesVM.run_service_for_stdio` are directly visible in source and directly contrast with `asyncio.wait_for` / `DEVNULL` used by sibling `qubesd` callers.
