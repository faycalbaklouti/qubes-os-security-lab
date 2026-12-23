# Security Findings: Q43-D-0064 (`qubes-core-admin/qubes/storage/__init__.py:1-900`)

## LEAD Q43-D-0064-01 | qubes-core-admin/qubes/storage/__init__.py:709 | Unsanitized qubes.ResizeDisk stderr injects terminal escapes and Admin API NUL delimiters into dom0 StoragePoolException

- **Trust boundary:** `guest -> dom0` (compromised running AppVM, DispVM, or TemplateVM attacking dom0 `qubesd` and the dom0 caller terminal/client).
- **Exact call chain:**
  1. Dom0 admin or Qube Settings triggers `admin.vm.volume.Resize` -> `QubesAdminAPI.vm_volume_resize` (`qubes-core-admin/qubes/api/admin.py:511-519`).
  2. `admin.py:517` awaits `self.dest.storage.resize(self.arg, size)` (`qubes-core-admin/qubes/storage/__init__.py:703-718`).
  3. When `self.vm.is_running()` (`__init__.py:707`), `Storage.resize` calls `self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")` (`__init__.py:709-711`) without `filter_esc=True`.
  4. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:1912-1941`) delegates to `QubesVM.run_service` (`qubesvm.py:1835-1910`), where `filter_esc` defaults to `False` (`qubesvm.py:1842`), omitting `-t -T` from the `qrexec-client` argv (`qubesvm.py:1907`).
  5. `qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c:179-180,218-222`) therefore leaves `replace_chars_stderr = false`; `handle_remote_data_v2` (`qubes-core-qrexec/libqrexec/remote.c:115-118`) skips `do_replace_chars()` (`qubes-core-qrexec/libqrexec/replace.c:24-38`) and forwards raw guest stderr bytes verbatim to `qubesd`.
  6. When the guest exits non-zero, `Storage.resize` (`__init__.py:712-718`) decodes `e.stderr` as ASCII (`errors="ignore"`), strips only `%`, and raises `StoragePoolException` containing the raw `service_error`.
  7. `QubesDaemonProtocol.respond` (`qubes-core-admin/qubes/api/__init__.py:376-397`) logs `err` in debug mode (`__init__.py:383`) and serializes it via `send_exception` (`qubes-core-admin/qubes/api/__init__.py:461-470`) as `b"2\0StoragePoolException\0" + tb + b"\0" + str(exc).encode("utf-8") + b"\0"`.

- **Attacker-controlled input and vulnerable code:**
  A compromised guest controls `/etc/qubes-rpc/qubes.ResizeDisk` (running as `root` inside the guest) and therefore controls its exit status and every byte written to `stderr`.
  ```python
  # qubes-core-admin/qubes/storage/__init__.py:707-718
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
  `decode("ascii", errors="ignore").replace("%", "")` retains every 7-bit ASCII control byte (`0x00`–`0x1f`, `0x7f`), including:
  1. `ESC` (`0x1b`), `BEL` (`0x07`), `CR` (`0x0d`), `BS` (`0x08`), and `LF` (`0x0a`), allowing raw ANSI/CSI/OSC/DCS terminal escape sequence injection into the dom0 admin terminal when a CLI client (`qvm-volume resize`) prints the exception, and control-character/log injection into `qubesd` debug logs (`qubes/api/__init__.py:383`). Compare with `qubes/vm/qubesvm.py:1753,1810` (`qubes.utils.sanitize_stderr_for_log`, `qubes/utils.py:356-367`), which caps length at 4096 bytes and replaces every byte outside printable ASCII letters/digits/punctuation/space with `_`, and `qubes/backup.py:809-813`, which filters to `string.printable` minus `\r\n%{}`.
  2. `NUL` (`0x00`), which is the wire field delimiter in `QubesDaemonProtocol.send_exception` (`qubes/api/__init__.py:461-470`: `exc_type\0traceback\0message\0`). Injecting `\x00` into `service_error` splits the Admin API `0x32` exception response into extra NUL-separated fields, breaking protocol framing for Admin API clients.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS installation; a running qube is compromised; the dom0 user resizes one of its volumes online (e.g., `qvm-volume resize <vm>:private <size>` or Qube Settings -> Private storage max size), which is a normal supported user action.
  - Unverified assumption: `qubes-core-admin-client` (`qubesadmin/app.py` `_parse_qubesd_response` and `qvm_volume.py`) is not present in `/srv/lanes/qubeswave/trees/{r43,r44}`, so exact client behavior on receiving raw `\x1b` (terminal rendering) and extra `\x00` fields in a `0x32` response (protocol error vs message truncation) must be confirmed against the shipped `qubes-core-admin-client` package. The `qubesd` server-side emission of unsanitized `\x1b` and `\x00` on the `0x32` wire framing is directly proven from source.

- **Decisive verification observation:**
  Trigger an online resize of a running test qube whose `qubes.ResizeDisk` writes an ASCII payload containing an `ESC` sequence (e.g., OSC title or CSI color/cursor sequence) and a `NUL` byte (`\x00`) to `stderr` and exits with status `1`. Observe:
  1. On the raw `qubesd` Admin API socket response (`0x32` header), the payload contains the verbatim `\x1b` sequence and extra `\x00` field separators inside the `StoragePoolException` message.
  2. Running `qvm-volume resize` in a dom0 terminal emits the raw escape sequence to stderr (or fails protocol parsing when `\x00` is present), whereas after calling `qubes.utils.sanitize_stderr_for_log(e.stderr)` (and passing `filter_esc=True`), all control bytes are replaced with `_`, output is capped at 4096 bytes, and exactly three NUL delimiters appear in the `0x32` payload.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/{advisories,docs,work}` for `ResizeDisk`, `Storage.resize`, `storage/__init__.py`, `filter_esc`, `sanitize_stderr_for_log`, and `send_exception`; no prior QSB, advisory, or submission covers this issue. (`QSB-118` covers `qfile-dom0-agent.c`/`gui-fatal.c`; `ADV:11-LOW` covers control characters in `qubes.xml` save.)

- **Presence in `r44`:**
  Yes — identical vulnerable code is present at `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/storage/__init__.py:708-723`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/storage/__init__.py:Storage.resize` checked top 12 hits (`Volume.resize`, `ThinVolume.resize`, `FileVolume.resize`, `QubesAdminAPI.vm_volume_resize`, `ZFSVolume.resize`, `ReflinkVolume.resize`, `CallbackVolume.resize`, `ZFSAccessor.resize_volume_async`, `_resize_file`, `ThinVolume._reset`, `FileVolume._resize_snapshot_dev`): none invoke guest RPCs or echo guest stderr.
  - `qubesidx.py query --tree r43 "run_service_for_stdio CalledProcessError stderr decode exception escape"` + grep of all `run_service_for_stdio` callers in `r43/qubes-core-admin`:
    - `qubes/vm/qubesvm.py:1745-1754` (`qubes.SuspendPre`) and `1799-1811` (`qubes.SuspendPost`): properly use `qubes.utils.sanitize_stderr_for_log(e.stderr)` (clean for escape/NUL injection).
    - `qubes/backup.py:798-815` (`Backup._monitor_process`): filters `proc.stderr` to `c in string.printable and c not in "\r\n%{}"`, stripping `\x1b` and `\x00` (clean for escape/NUL injection, though note `proc.stderr.read()` is unbounded).
    - `qubes/ext/audio.py:109-115` and `qubes/vm/dispvm.py:507-511`: redirect `stderr=subprocess.DEVNULL` (clean).
    - `qubes/ext/pci.py:506-525` (`qubes.DetachPciDevice`) and `qubes/api/admin.py:1910-1921` (`qubes.BackupPassphrase`): do not include `e.stderr` in log/exception strings (clean for escape/NUL injection).
    - `Storage.resize` is the unique caller in `r43/qubes-core-admin` that embeds unsanitized guest `e.stderr` directly into a `QubesException`.

- **Confidence:** `high` — every hop inside `qubes-core-admin` and `qubes-core-qrexec` (`qrexec-client` default `replace_chars_stderr=false`, `Storage.resize` raw ASCII decode, and `send_exception` NUL-delimited serialization) is directly verified in source, and the exact fix helper (`qubes.utils.sanitize_stderr_for_log`) already exists in the same repository for sibling guest-RPC error paths.

---

## LEAD Q43-D-0064-02 | qubes-core-admin/qubes/storage/__init__.py:709 | Unbounded qubes.ResizeDisk stdout/stderr buffering and missing timeout let a running guest OOM-kill dom0 qubesd or stall resize

- **Trust boundary:** `guest -> dom0` (compromised running AppVM, DispVM, or TemplateVM causing persistent dom0 `qubesd` denial of service).
- **Exact call chain:**
  1. Dom0 admin or Qube Settings invokes `admin.vm.volume.Resize` -> `QubesAdminAPI.vm_volume_resize` (`qubes-core-admin/qubes/api/admin.py:511-519`).
  2. `admin.py:517` awaits `self.dest.storage.resize(self.arg, size)` (`qubes-core-admin/qubes/storage/__init__.py:703-718`); note `self.app.save()` is only called in the `finally:` block at `admin.py:518-519` *after* `storage.resize` returns.
  3. `Storage.resize` (`__init__.py:706`) expands the dom0 backing volume (`await volume.resize(size)`), then for a running VM (`__init__.py:707-711`) awaits `self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")`.
  4. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:1912-1941`) sets `stdout=subprocess.PIPE` and `stderr=subprocess.PIPE` (`qubesvm.py:1926-1927`), starts `qrexec-client`, and awaits `p.communicate(input=input)` (`qubesvm.py:1934`) with no read byte cap and no timeout.

- **Attacker-controlled input and vulnerable code:**
  A compromised running guest controls `/etc/qubes-rpc/qubes.ResizeDisk` and can write an unbounded stream to `stdout` and/or `stderr` over the qrexec data vchan, or block indefinitely without exiting.
  ```python
  # qubes-core-admin/qubes/storage/__init__.py:703-718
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
                  ...
  ```
  ```python
  # qubes-core-admin/qubes/vm/qubesvm.py:1925-1935
          kwargs.setdefault("stdin", subprocess.PIPE)
          kwargs.setdefault("stdout", subprocess.PIPE)
          kwargs.setdefault("stderr", subprocess.PIPE)
          ...
          p = await self.run_service(*args, **kwargs)

          # this one is actually a tuple, but there is no need to unpack it
          stdouterr = await p.communicate(input=input)
  ```
  What goes wrong:
  1. **Unbounded dom0 `qubesd` memory exhaustion (OOM DoS):** `Storage.resize` ignores `stdout` entirely, yet leaves `stdout=subprocess.PIPE` (unlike `qubes/ext/audio.py:113-114` and `qubes/vm/dispvm.py:509-510`, which pass `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`). `asyncio.subprocess.Process.communicate()` reads both `stdout` and `stderr` pipes into unbounded in-memory `bytearray` objects inside the single dom0 `qubesd` process until EOF. Streaming gigabytes from the guest over qrexec rapidly exhausts dom0 RAM (default ~4 GiB) or `qubesd`'s memory limit, causing the OOM killer to terminate `qubesd` and disrupting VM management across all qubes. Even sub-OOM multi-hundred-MB `stderr` payloads are then duplicated during `.decode("ascii")` and `send_exception` serialization.
  2. **Indefinite hang delaying `qubes.xml` persistence:** Unlike `qubesvm.py:1744,1798` (`SuspendPre`/`SuspendPost`), `dispvm.py:506` (preload startup), and `net.py:394` (`WaitForNetworkUplink`), `Storage.resize` has no `asyncio.wait_for(..., timeout=...)`. A compromised guest can keep `qubes.ResizeDisk` open forever, wedging the `admin.vm.volume.Resize` request and deferring `self.app.save()` (`admin.py:519`) so the resized volume size is not written to `qubes.xml` (causing on-disk LV/file size and `qubes.xml` metadata to diverge if `qubesd` restarts).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS installation; a running qube is compromised; the dom0 user triggers an online volume resize (`qvm-volume resize` or Qube Settings).
  - Unverified assumption: whether dom0's `qubesd.service` unit sets a systemd `MemoryMax` cap (bounding the OOM kill to `qubesd` alone) versus triggering a full dom0 kernel OOM event is not verified from this source tree alone; in either case `qubesd` terminates, producing a cross-boundary DoS affecting dom0 administration of all qubes.

- **Decisive verification observation:**
  Trigger an online resize of a running test qube whose `qubes.ResizeDisk` streams a large payload (e.g., 512 MiB to stdout or stderr) before exiting (or sleeps indefinitely). Observe:
  1. `qubesd` RSS in dom0 grows proportionally by >=512 MiB during the call (and continues growing without bound toward OOM if the stream continues).
  2. A sleeping guest causes `qvm-volume resize` to hang indefinitely without `qubes.xml` reflecting the new volume size until the guest exits or is killed.
  After fixing (`stdout=subprocess.DEVNULL`, bounded `stderr` read, and an `asyncio.wait_for` timeout), `qubesd` RSS stays constant (~KiB), excessive guest output is dropped/truncated, and a stalled guest times out cleanly with `qubes.xml` saved.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/{advisories,docs,work}` for `ResizeDisk`, `Storage.resize`, and `run_service_for_stdio`; `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` covers `qmemman` and `qubesdb-daemon`, not `qubesd` or `run_service_for_stdio`.

- **Presence in `r44`:**
  Yes — identical vulnerable code is present in `r44` at `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/storage/__init__.py:708-723` and `qubes/vm/qubesvm.py` (`run_service_for_stdio`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/storage/__init__.py:Storage.resize` checked top 12 hits (all storage pool `resize` drivers; none call `run_service_for_stdio`).
  - `qubesidx.py query --tree r43 "run_service_for_stdio communicate pipe timeout guest qrexec"` + full grep of `run_service_for_stdio` in `r43/qubes-core-admin` surfaced the following sibling variants outside this chunk:
    - `qubes-core-admin/qubes/vm/qubesvm.py:1912-1941` (`QubesVM.run_service_for_stdio` itself): root helper calls unbounded `p.communicate(input=input)` with default `stdout=PIPE, stderr=PIPE`.
    - `qubes-core-admin/qubes/ext/pci.py:506-510` (`qubes.DetachPciDevice`): same pattern — discards both stdout and stderr, yet calls `run_service_for_stdio` without `DEVNULL`, byte cap, or timeout when detaching a PCI device from a running qube.
    - `qubes-core-admin/qubes/vm/qubesvm.py:1744-1747` (`qubes.SuspendPre`) and `1798-1805` (`qubes.SuspendPost`): wrapped in `asyncio.wait_for(..., qubes.config.suspend_timeout)`, but still leave `stdout=PIPE` (unused) and unbounded `stderr=PIPE` during the timeout window (a guest can still flood dom0 RAM within `suspend_timeout`).
    - `qubes-core-admin/qubes/vm/mix/net.py:394-399` (`qubes.WaitForNetworkUplink`): wrapped in `asyncio.wait_for(..., timeout=10)`, but leaves `stdout=PIPE` and `stderr=PIPE` (both unused) unbounded during the 10-second window.
    - `qubes-core-admin/qubes/api/admin.py:1910-1912` (`qubes.BackupPassphrase`): unbounded `stdout`/`stderr` and no timeout, though invoked on a user-configured `passphrase_vm` rather than an arbitrary untrusted qube.
    - `qubes-core-admin/qubes/ext/audio.py:109-115` (`qubes.SetAudioVM`) and `qubes/vm/dispvm.py:506-512` (preload wait): pass `stdout=DEVNULL, stderr=DEVNULL` (immune to memory exhaustion; `audio.py:109` still lacks a timeout on stubdom).

- **Confidence:** `high` — `Storage.resize` (`__init__.py:709-711`), `QubesVM.run_service_for_stdio` (`qubesvm.py:1925-1935`), and `QubesAdminAPI.vm_volume_resize` (`admin.py:515-519`) are all directly verified in `r43` and `r44`, with zero byte cap and zero timeout on a guest-controlled `qrexec` stream buffered in dom0 `qubesd`.
