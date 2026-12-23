# Findings — Chunk Q43-D-0052

Target: `qubes-core-admin/qubes/api/__init__.py:1-556` (tree `r43`, 26 functions).

---

## LEAD Q43-D-0052-01 | qubes-core-admin/qubes/api/__init__.py:425 | Unbounded asyncio write buffer in `QubesDaemonProtocol.write()` enables dom0 `qubesd` memory exhaustion by a stalled streaming client

- **Trust boundary & call chain:**
  `guest / GuiVM / Admin-API qube -> dom0 (qubesd)`
  1. Guest initiates `admin.Events` or `admin.vm.Stats` via qrexec (`qubes-core-qrexec/daemon/qrexec-daemon.c:1244-1255`).
  2. `libqrexec/exec.c:809-830` opens a direct `AF_UNIX` connection to `/var/run/qubesd.sock` (symlinked by `/etc/qubes-rpc/admin.*`) and relays the vchan stream directly.
  3. `qubes-core-admin/qubes/api/__init__.py:331-336` (`QubesDaemonProtocol.eof_received`) schedules `respond()`, which invokes `QubesAdminAPI.events()` (`qubes/api/admin.py:1035-1076`) or `QubesAdminAPI.vm_stats()` (`qubes/api/admin.py:2102-2129`).
  4. On each event (`QubesMgmtEventsDispatcher.vm_handler`/`app_handler` at `qubes/api/admin.py:85, 92`) or every `stats_interval` tick (`_send_stats_single` at `qubes/api/admin.py:2090`), `qubesd` calls `QubesDaemonProtocol.send_event()` (`qubes/api/__init__.py:445-459`), which calls `QubesDaemonProtocol.write()` (`qubes/api/__init__.py:425-426`).

- **Attacker control, vulnerable code, and failure mode:**
  The client controls how fast (or whether) it drains stdout over its vchan, how many concurrent streaming connections it opens (up to `MAX_CLIENTS = MAX_FDS = 256` per VM in `qubes-core-qrexec/libqrexec/qrexec.h:34`), and for `admin.Events` can also trigger high-rate events on itself (e.g. via `qubes.NotifyUpdates`, `qubes.FeaturesRequest`, or QubesDB writes under `/qubes-block-devices`).

  ```python
  # qubes-core-admin/qubes/api/__init__.py:425-426
  def write(self, header: int, data: bytes):
      self.transport.write(self.header.pack(header) + data)
  ```

  `QubesDaemonProtocol` inherits `asyncio.Protocol` without overriding `pause_writing()`, without calling `transport.set_write_buffer_limits(...)`, and without checking `self.transport.get_write_buffer_size()` before writing. In CPython's `asyncio.selector_events._SelectorSocketTransport.write()`, once the Unix socket kernel send buffer fills (because the guest stopped reading its vchan and `qrexec-daemon` stopped draining the socket), every subsequent `transport.write()` appends `data` to `self._buffer` without any upper limit (calling the no-op base `pause_writing()`). `qubesd.service` has no memory limit, so a stalled streaming client (even one granted only read-only `admin.Events` or `admin.vm.Stats` scoped to itself) can multiply every event across up to 256 stalled streams and grow `qubesd`'s dom0 heap unboundedly until dom0 OOM-kills `qubesd` or other dom0 daemons, causing persistent cross-boundary DoS for all qubes.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Not triggerable by a stock default AppVM (normal AppVMs have no `admin.Events` or `admin.vm.Stats` policy allow rule by default).
  - Triggerable by any qube allowed `admin.Events` or `admin.vm.Stats`, including an opt-in GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`, even after lowering its permissions to read-only via `30-limit-gui-domain.policy`), a management VM, or any monitoring qube with read-only `admin-local-ro` / `admin-global-ro`.
  - Unverified assumption: exact dom0 OOM threshold and rate of memory growth through `qrexec-daemon` vchan backpressure on live Qubes 4.3.2 (the unbounded `_SelectorSocketTransport._buffer` growth was verified locally in CPython asyncio, reaching 1,874,286 bytes after 200 writes of 10 KiB with `transport.is_closing() == False`).

- **Decisive verification observation:**
  Connect a streaming `admin.Events` or `admin.vm.Stats` client to `QubesDaemonProtocol` without reading from the client socket, trigger repeated events or stats ticks, and observe `protocol.transport.get_write_buffer_size()` and `qubesd` RSS growing monotonically far past the 64 KiB asyncio high-water mark without the connection being aborted or events dropped; after a fix (checking a write-buffer cap or handling `pause_writing()` by aborting slow streaming consumers), `get_write_buffer_size()` must remain bounded and the stalled transport must be aborted cleanly.

- **Duplicate check:**
  **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: prior memory-exhaustion advisory `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (`qubes-core-qubesdb#88`) covers `qubesdb-daemon` and `qmemman`, not `QubesDaemonProtocol.write()` in `qubesd`.

- **Status in `r44`:**
  **Same vulnerable code.** `qubes-core-admin/qubes/api/__init__.py:543-544` (`write`) and `563-577` (`send_event`) in `r44` are identical and still omit `pause_writing()` and any `get_write_buffer_size()` check.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.write`: checked top hits `QubesDaemonProtocol.send_response` (`428-434`, single bounded response per call), `QubesDaemonProtocol.send_event` (`445-459`, same streaming call path), `QubesDaemonProtocol.send_exception` (`461-470`, single terminal frame), `qubes/qmemman/client.py:QMemmanClient._send` (`28-36`, dom0 client-side blocking send), `qubes-gui-daemon/gui-daemon/xside.c:write_all` (`1410-1424`, C blocking vchan writer), `qubes-core-qrexec/qrexec/utils.py:qubesd_call` (`86-120`, dom0 client).
  - `qubesidx.py query --tree r43 "asyncio Protocol transport.write without pause_writing or write buffer size limit unbounded memory"`: checked hits including `qubes-core-admin/qubes/backup.py:handle_streams` (`993-1026`, uses `await stream.drain()` for backpressure). No other asyncio `Protocol` in `r43` performs unbounded streaming `transport.write()` without `drain()` or buffer bounds.

- **Confidence:**
  `high` — the exact missing backpressure mechanism is directly visible in `qubes/api/__init__.py:425-426`, confirmed in CPython's `_SelectorSocketTransport.write()` implementation, and empirically reproduced in a local asyncio socket check.

---

## LEAD Q43-D-0052-02 | qubes-core-admin/qubes/api/__init__.py:445 | `QubesDaemonProtocol.send_event()` enforces no field length cap or exception isolation, enabling `LimitOverrunError` crash of dom0 `admin.Events` listeners (`qvm-start-daemon`, `qui-*`)

- **Trust boundary & call chain:**
  - Path A (`r43`, default AppVM -> dom0 desktop services):
    `AppVM -> dom0 (qubesd -> qvm-start-daemon, qui-domains, qui-devices, qui-updates)`
    1. Any default AppVM writes entries under `/features-request/` in its QubesDB and invokes `qubes.FeaturesRequest` (`qubes-rpc-policy/90-default.policy`: `@anyvm dom0 allow`).
    2. `qubes/api/misc.py:55-68` (`QubesMiscAPI.qubes_features_request`) fires `await self.src.fire_event_async("features-request", untrusted_features=untrusted_features)`.
    3. `qubes/api/admin.py:68-85` (`QubesMgmtEventsDispatcher.vm_handler`) forwards `features-request` to `QubesDaemonProtocol.send_event()` (`qubes/api/__init__.py:445-459`).
  - Path B (`r43` and `r44`, bypasses open PR #1022; GuiVM / Admin-API qube -> dom0 desktop services):
    `GuiVM / Admin-API qube -> dom0 (qubesd -> qvm-start-daemon, qui-domains, qui-devices, qui-updates)`
    1. A qube permitted `admin.vm.device.<bus>.Attach` or `admin.vm.device.<bus>.Assign` (e.g., `sys-gui` with `admin-local-rwx` on its displayed qubes) sends a `<= 64 KiB` payload containing device options (for example, `_a='\\...\\'` with 33,000 backslashes = 33,005 bytes, or ~9,000 short `_k=''` pairs = 64,503 bytes).
    2. `qubes/api/admin.py:1566, 1656` calls `DeviceAssignment.deserialize()` -> `DeviceSerializer.unpack_properties()` (`qubes/device_protocol.py:76-142`), which allows `\` in `ALLOWED_CHARS_PARAM` and constructs `assignment.options`.
    3. `qubes/devices.py:220` (`attach`) or `qubes/devices.py:258` (`assign`) fires `await self._vm.fire_event_async("device-pre-attach:" + self._bus, pre_event=True, device=device, options=assignment.options)` (or `device-pre-assign:` + `self._bus`).
    4. Because `pre_event=True` runs instance handlers (`self.__handlers__`) before class/extension handlers (`qubes/events.py:157-169`), `QubesMgmtEventsDispatcher.vm_handler` (`qubes/api/admin.py:68-85`, registered via `vm.add_handler("*", ...)` at `admin.py:1054`) executes **before** extension option validation (`qubes/ext/block.py:537-557`) can reject the bogus option, and forwards `options` to `QubesDaemonProtocol.send_event()` (`qubes/api/__init__.py:445-459`).

- **Attacker control, vulnerable code, and failure mode:**
  In Path A, an untrusted default AppVM controls the dict contents of `untrusted_features` (multiple 3 KB QubesDB values). In Path B, a qube with device Attach/Assign permission controls `assignment.options` inside the 64 KiB `QubesDaemonProtocol.buffer_size` payload.

  ```python
  # qubes-core-admin/qubes/api/__init__.py:445-459
  def send_event(self, subject, event, **kwargs):
      if self.transport is None:
          return
      self.event_sent = True
      header = 0x31
      data = b""
      if subject is not self.app:
          data += str(subject).encode("ascii")
      data += b"\0"
      data += event.encode("ascii") + b"\0"
      data += "".join(f"{k}\0{v}\0" for k, v in kwargs.items()).encode(
          "ascii"
      )
      data += b"\0"
      self.write(header=header, data=data)
  ```

  1. **Unbounded field expansion -> `LimitOverrunError` DoS:** `send_event()` formats every `v` via `str(v)` with no maximum field length check. For Python `dict` kwargs (`untrusted_features` in Path A; `options` in Path B), `dict.__str__()` calls `repr()` on keys and values, doubling every backslash (`\` -> `\\`, expanding a 33,005-byte payload to a 66,009-byte single field) or adding quotes/colons/commas (expanding 64,503 bytes of alphanumeric `_k=''` keys to 90,181 bytes). `qubesadmin.events.EventsDispatcher` reads each NUL-delimited field with `StreamReader.readuntil(b"\0")` using asyncio's default 65,536-byte limit; a field over 65,536 bytes raises `asyncio.LimitOverrunError`, which `EventsDispatcher.listen_for_events()` does not catch, terminating dom0 `qvm-start-daemon` (breaking GUI startup for all subsequently started qubes) and crashing `qui-domains` / `qui-devices` / `qui-updates` desktop widgets. Because Path B runs on `pre_event=True` before extension validation and is not filtered by `vm_handler`, it remains exploitable even after PR #1022 skips `features-request`.
  2. **Missing NUL sanitization and exception isolation:** `send_event()` runs synchronously inside `_fire_event()` (`qubes/events.py:169`) with no `try/except`, no `\0` check, and strict `.encode("ascii")`. Although current guest-facing validators restrict inputs to ASCII without `\0`, any event kwarg containing non-ASCII UTF-8 (for example, `reason=str(exc)` on `domain-start-failed` at `qubes/vm/qubesvm.py:1534` under `LC_ALL=C.UTF-8`) raises `UnicodeEncodeError` inside `send_event()`, aborting `_fire_event()` mid-loop before remaining extensions or cleanup (such as `await self.storage.stop()` at `qubesvm.py:1536`) execute.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Path A (`features-request` in `r43`): requires **no special privileges** — any default AppVM/DispVM/TemplateVM can trigger it against default dom0 `qvm-start-daemon` and `qui-*` widgets.
  - Path B (`device-pre-attach:*` / `device-pre-assign:*` in both `r43` and `r44`): requires a qube granted `admin.vm.device.<bus>.Attach` or `Assign` (e.g., opt-in `sys-gui` / `sys-gui-gpu` with default `admin-local-rwx` on its displayed qubes, or a MgmtVM); `Assign` does not even require a running target VM or a real attached device.
  - Unverified assumption: Path B's end-to-end crash of `qvm-start-daemon` was verified analytically and via `DeviceSerializer.unpack_properties()` expansion in Python (33,005 B -> 66,009 B), relying on the documented 65,536-byte `StreamReader.readuntil(b"\0")` limit observed in `EXP-U5-ver` / PR #1022 for `qubesadmin.events.EventsDispatcher`.

- **Decisive verification observation:**
  Invoke `admin.vm.device.block.Assign` (or `Attach`) with a ~34 KiB payload containing a single `_a='\\...\\'` option while an `admin.Events` listener using `qubesadmin.events.EventsDispatcher` (`qvm-start-daemon`) is connected; observe that before `BlockExtension` rejects option `a`, `send_event()` emits a `device-pre-assign:block` (or `device-pre-attach:block`) frame whose `options` field exceeds 65,536 bytes and triggers `asyncio.LimitOverrunError` in the listener. After a fix (capping or omitting oversized event fields in `send_event()` and/or filtering `device-pre-*` internal pre-events and isolating `send_event()` exceptions), the listener must stay connected and `qvm-start-daemon` must continue operating.

- **Duplicate check:**
  **Partial duplicate + new sibling vector.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - Path A (`qubes.FeaturesRequest` -> `features-request` -> `LimitOverrunError`) is **already reported** in open PR `QubesOS/qubes-core-admin#1022` (`api/admin: do not send features-request on admin.Events`) and paired client patch `EXP-U5-ver` (`qubes-core-admin-client`, reconnect on `LimitOverrunError`).
  - However, PR #1022 only blacklists `"features-request"` in `qubes/api/admin.py:80` and does not touch `QubesDaemonProtocol.send_event()` in `qubes/api/__init__.py`. Path B (`device-pre-attach:*` / `device-pre-assign:*` `options` dict expansion bypassing PR #1022) and the missing field-size cap / exception isolation in `send_event()` itself are **new**.

- **Status in `r44`:**
  **Same vulnerable code.** `qubes-core-admin/qubes/api/__init__.py:563-577` (`send_event`), `qubes/api/admin.py:68-85` (`QubesMgmtEventsDispatcher.vm_handler`), and `qubes/devices.py:238-278` (`attach`/`assign`) in `r44` have the exact same vulnerable code.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.send_event`: checked `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:68-85`, filters only `admin-permission:*`, `device-get:*`, `device-list:*`, `device-list-attached:*`, `domain-is-fully-usable` — does not filter `features-request`, `device-pre-attach:*`, or `device-pre-assign:*`), `QubesMgmtEventsDispatcher.app_handler` (`admin.py:87-92`), `QubesAdminAPI.events` (`admin.py:1035-1076`), `QubesDaemonProtocol.send_response` (`428-434`, UTF-8, single response read via `read()`, not `readuntil`), `QubesDaemonProtocol.send_exception` (`461-470`, UTF-8, terminal frame).
  - `qubesidx.py query --tree r43 "send_event null delimited framing ascii encode unbounded field length LimitOverrunError"`: checked all `qubes/api/__init__.py` framing functions and `qubes-gui-daemon/gui-daemon/xside.c:bad_length` (`3810-3824`) and `qubes-linux-utils/qrexec-lib/unpack.c:send_status_and_crc` (`102-121`); no other Python event serializer exists in `r43`.

- **Confidence:**
  `high` — Path A is already proven live in PR #1022, and Path B's exact `DeviceSerializer.unpack_properties` 2x expansion (33,005 B -> 66,009 B) and `pre_event=True` handler execution order were verified directly against the `r43` and `r44` source.

---

## LEAD Q43-D-0052-03 | qubes-core-admin/qubes/api/__init__.py:296 | Missing pre-EOF idle read timeout and per-domain connection cap in `QubesDaemonProtocol` permits socket and epoll FD exhaustion in dom0 `qubesd`

- **Trust boundary & call chain:**
  `guest / GuiVM / backup-restore-mgmt -> dom0 (qubesd)`
  1. A qube granted any direct-socket `admin.*` service (`/etc/qubes-rpc/admin.*` -> `/var/run/qubesd.sock`, `Makefile:207`) opens concurrent qrexec calls via `qrexec-daemon` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1244-1255`, up to `MAX_CLIENTS = MAX_FDS = 256` per VM).
  2. `libqrexec/exec.c:809-830` connects directly to `/var/run/qubesd.sock` and writes `connection_params\0`, then leaves the socket open waiting for guest stdin EOF.
  3. `qubes/api/__init__.py:529` accepts every connection with `QubesDaemonProtocol` (`connection_made` at `282-283`, `data_received` at `296-303`); post-EOF connections additionally allocate a per-connection `select.epoll()` FD in `watch_hangup()` (`436-443`).

- **Attacker control, vulnerable code, and failure mode:**
  The client controls how many concurrent `admin.*` connections it holds open (up to 256 per VM), whether it sends EOF, and up to 65,536 bytes buffered per pre-EOF connection.

  ```python
  # qubes-core-admin/qubes/api/__init__.py:296-303
  def data_received(self, untrusted_data):
      if self.len_untrusted_buffer + len(untrusted_data) > self.buffer_size:
          self.app.log.warning("request too long")
          self.transport.abort()
          self.untrusted_buffer.close()
          return

      self.len_untrusted_buffer += self.untrusted_buffer.write(untrusted_data)
  ```

  ```python
  # qubes-core-admin/qubes/api/__init__.py:436-443
  def watch_hangup(self):
      """Abort the connection when the client goes away."""
      # an empty mask reports hangup and errors only, not a half-close
      self.hangup_watch = select.epoll()
      self.hangup_watch.register(self.transport.get_extra_info("socket"), 0)
      asyncio.get_running_loop().add_reader(
          self.hangup_watch, self.transport.abort
      )
  ```

  Unlike `qubes-gui-daemon/window-icon-updater/icon-receiver:367-376` (which enforces `MAX_CONNECTIONS_PER_DOMAIN`), `QubesDaemonProtocol` enforces neither an idle read timeout before `eof_received()` nor a per-domain/global concurrent connection cap. A compromised qube with even a single read-only `admin.*` socket permission (such as `@tag:backup-restore-mgmt` on `admin.vm.List` or `sys-gui`) can pin up to 256 socket FDs and ~16 MiB indefinitely by never sending EOF; a qube with `admin.Events` or `admin.vm.Stats` can pin ~512 FDs (1 socket FD + 1 `select.epoll()` FD per connection). Because `qubesd.service` does not raise `LimitNOFILE` (inheriting the default soft limit, typically 1024 on systemd/Fedora), two such qubes — or one qube combined with existing QubesDB watches and dom0 listeners — can exhaust `qubesd`'s open file descriptors (`EMFILE`), preventing new Admin API / `qubesd.misc.sock` requests across the system.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Not reachable by a stock default AppVM without Admin API policy grants: default AppVMs can only call `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates`, all of which run `/usr/bin/qubesd-query`, which reads stdin to EOF before connecting to `/var/run/qubesd.misc.sock`.
  - Reachable by `@tag:backup-restore-mgmt` during paranoid backup restore (`85-admin-backup-restore.policy`, which allows `admin.vm.List`), `sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`, or any qube granted even one direct-socket `admin.*` service.
  - Unverified assumption: the effective `RLIMIT_NOFILE` soft limit of the `qubesd` Python process on Fedora 41 dom0 (systemd 256 sets `DefaultLimitNOFILE=1024:524288` by default, so Python processes inherit soft limit 1024 unless raised explicitly).

- **Decisive verification observation:**
  Check `/proc/$(pidof -x qubesd)/limits` for `Max open files` soft limit, open concurrent direct-socket `admin.*` connections without sending EOF (or streaming `admin.Events`/`admin.vm.Stats` connections), and monitor `/proc/$(pidof -x qubesd)/fd` count and whether `qubesd` hits `EMFILE` or stops accepting new `qubesd.sock` / `qubesd.misc.sock` connections while the idle connections remain open indefinitely.

- **Duplicate check:**
  **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **Status in `r44`:**
  **Same vulnerable code.** `qubes-core-admin/qubes/api/__init__.py:415-422` (`data_received`) and `554-561` (`watch_hangup`) in `r44` are identical and still lack an idle timeout and per-domain connection cap.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.data_received`: checked `QubesDaemonProtocol.__init__/eof_received/connection_lost/connection_made` (all in this chunk) and `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client` (`344-409`, bounded by `MAX_FDS`).
  - `qubesidx.py query --tree r43 "asyncio unix socket server Protocol data_received no timeout no connection limit per domain"`: checked `qubes-gui-daemon/window-icon-updater/icon-receiver:handle_clients/handle_client` (`334-376`, explicitly enforces `MAX_CONNECTIONS_PER_DOMAIN`), `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py` (`328-353`, `start_unix_server` for `policy.EvalSimple`/`policy.EvalGUI`, sibling candidate with no per-domain connection cap), and `qubes-core-qrexec/qrexec/server.py` (`50-60`, `reader.read()` with no timeout or size limit).

- **Confidence:**
  `medium` — missing timeout, missing connection cap, and 2-FD-per-streaming-connection accounting are confirmed directly in source, while full dom0 FD exhaustion from a single VM depends on the live `qubesd` soft `RLIMIT_NOFILE` value (1024 vs raised) and requires an `admin.*`-permitted source VM.

---

## LEAD Q43-D-0052-04 | qubes-core-admin/qubes/api/__init__.py:102 | Unanchored `_uuid_regex` in `decode_vm()` accepts arbitrary 12-byte suffixes, causing unhandled `ValueError` or case-folded UUID resolution

- **Trust boundary & call chain:**
  `Admin-API / socket caller -> dom0 (qubesd)`
  1. `QubesDaemonProtocol.eof_received()` (`qubes/api/__init__.py:307-336`) extracts `src` and `dest` bytes from `connection_params` and passes them to `respond()`.
  2. `respond()` (`qubes/api/__init__.py:342-344`) constructs `AbstractQubesAPI.__init__()` (`150-191`), which calls `decode_vm(src, app.domains)` (`163`) and `decode_vm(dest, app.domains)` (`166`).

- **Attacker control, vulnerable code, and failure mode:**
  If a caller supplies a 41-byte `uuid:...` string with valid lowercase hex in the first four groups (`8-4-4-4`), the final 12 bytes are not constrained by `_uuid_regex` because it lacks a `\Z` anchor and ends in `[0-9a-f]*`.

  ```python
  # qubes-core-admin/qubes/api/__init__.py:100-112
  # This regex allows incorrect-length UUIDs,
  # but there is an explicit length check to catch that.
  _uuid_regex = re.compile(rb"\Auuid:[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]*")


  def decode_vm(
      untrusted_input: bytes, domains: qubes.app.VMCollection
  ) -> qubes.vm.qubesvm.QubesVM:
      lookup: Union[uuid.UUID, str]
      vm = untrusted_input.decode("ascii", "strict")
      if untrusted_input.startswith(b"uuid:"):
          if len(untrusted_input) != 41 or not _uuid_regex.match(untrusted_input):
              raise qubes.exc.QubesVMInvalidUUIDError(vm[5:])
          lookup = uuid.UUID(vm[5:])
  ```

  Because `_uuid_regex.match()` checks only a prefix and `[0-9a-f]*` matches zero characters after the fourth hyphen:
  1. Non-hex trailing bytes (e.g., `b"uuid:00000000-0000-0000-0000-00000000000Z"`) pass both `len == 41` and `_uuid_regex.match()`, then raise an unhandled `ValueError` in `uuid.UUID(vm[5:])` instead of `QubesVMInvalidUUIDError` (causing `respond()` to log an unhandled exception traceback and abort the socket rather than returning a structured `QubesVMInvalidUUIDError`).
  2. Uppercase hex digits in the last 12 positions (e.g., `b"uuid:12345678-1234-1234-1234-1234567890AB"`) pass the check and are silently accepted and lowercased by `uuid.UUID(vm[5:])`, resolving to the domain in `app.domains`. In a policy engine that matches `uuid:` case-sensitively (`qrexec/policy/parser.py:223-236`), this creates a parser differential if raw `intended_target` ever reaches `qubesd`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Mitigated under default Qubes OS 4.3 (`qrexec-policy-daemon`):** `qrexec/policy/parser.py:1013` calls `IntendedTarget(target).verify(system_info=system_info)` (`parser.py:438-446`) before rule matching; because `system_info["domains"]` keys UUIDs strictly in lowercase, any uppercase or non-hex `uuid:` target is rewritten to `@default`, which `qrexec-daemon.c:1238-1244` sends as `keyword default` and `eof_received()` (`qubes/api/__init__.py:316`) rejects before `decode_vm()`.
  - Reachable via direct dom0/socket callers (`qubesd-query`) or via the deprecated `qrexec-policy-exec` CLI fallback (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:291-297`, which concatenates raw `intended_target` instead of `result["requested_target"]`) if `qrexec-policy-daemon` is unavailable and a policy rule matching `@default` (such as `*` or `@anyvm`) redirects with `allow target=dom0` after a VM-specific `deny` rule.

- **Decisive verification observation:**
  Call `decode_vm(b"uuid:00000000-0000-0000-0000-00000000000Z", app.domains)` and observe `ValueError` instead of `QubesVMInvalidUUIDError`, and call `decode_vm` with an existing VM's UUID having its final 12 hex characters uppercased and observe that it returns the VM instead of raising `QubesVMInvalidUUIDError`. After anchoring `_uuid_regex` with `[0-9a-f]{12}\Z`, both calls must raise `QubesVMInvalidUUIDError`.

- **Duplicate check:**
  **Already reported in tracker (unfixed upstream).** Mentioned and patched in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md` (line 22: "anchors `_uuid_regex` with `\Z`"), not yet merged into upstream `r43` or `r44`.

- **Status in `r44`:**
  **Same vulnerable code.** `qubes-core-admin/qubes/api/__init__.py:139-162` in `r44` is identical (`_uuid_regex` still omits `\Z`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/api/__init__.py:decode_vm`: checked `qubes/app.py:VMCollection.__getitem__` (`538-558`, compares `uuid.UUID` objects directly), `qubes/device_protocol.py:VirtualDevice.from_qarg/from_str` (`588-628`), `qubes/vm/qubesvm.py:stubdom_uuid` (`996-1005`), `qubes/tools/__init__.py:VmNameAction.parse_qubes_app` (`208-226`).
  - `qubesidx.py query --tree r43 "uuid regex match missing end anchor uuid.UUID validation"`: checked `qubes-core-qrexec/qrexec/policy/parser.py:match_strings` (`223-236`, exact string equality against lowercase `info[other]["uuid"]`), `qubes-core-qrexec/qrexec/utils.py:uuid_to_name` (`142-147`, dict lookup in lowercase-keyed `system_info`), `qubes-core-qrexec/qrexec/policy/parser.py:is_dom0` (`239-244`, exact string tuple check). No other unanchored UUID regex found in `r43`.

- **Confidence:**
  `low` — the missing `\Z` regex bug is certain, but cross-boundary security impact under Qubes OS 4.3 defaults is blocked by `qrexec-policy-daemon`'s `IntendedTarget.verify()` and requires either direct socket access or the deprecated `qrexec-policy-exec` fallback.
