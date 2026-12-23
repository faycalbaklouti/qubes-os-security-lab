# Security Audit Findings — Chunk `Q44-G-0102`

Chunk: `qubes-core-admin/qubes/api/__init__.py:1-674` (tree `r44`, 27 functions).

---

## LEAD Q44-G-0102-01 | qubes-core-admin/qubes/api/__init__.py:543 | Unbounded write buffer in `QubesDaemonProtocol.write` / `send_event` allows a stalled event/stats reader to exhaust dom0 `qubesd` memory

### Trust boundary and call chain
- **Trust boundary:** `GuiVM / MgmtVM (or any qube granted admin.Events or admin.vm.Stats) -> dom0 (qubesd)`.
- **Call chain:**
  1. Compromised qube opens an `admin.Events` or `admin.vm.Stats` qrexec socket service connection to dom0 (`/etc/qubes-rpc/admin.Events` -> `/var/run/qubesd.sock`, `qubes-core-admin/Makefile:178-181`).
  2. `qrexec-daemon` connects to `/var/run/qubesd.sock` (`qubes-core-qrexec/libqrexec/exec.c:807-830`) and relays vchan <-> Unix socket via `qrexec_process_io` (`qubes-core-qrexec/libqrexec/process_io.c:93-369`).
  3. `QubesDaemonProtocol.eof_received` (`qubes-core-admin/qubes/api/__init__.py:426-457`) schedules `respond` (`:459-541`), which executes `QubesAdminAPI.events` (`qubes/api/admin.py:1357-1393`) or `QubesAdminAPI.vm_stats` (`qubes/api/admin.py:2667-2698`).
  4. The compromised qube stops reading stdout from the qrexec vchan while keeping the connection open (no close/FIN). Once the vchan buffer fills, `have_vchan_buffer_space` becomes false in `qubes-core-qrexec/libqrexec/process_io.c:280-291`, so the dom0 qrexec helper stops polling `stdout_fd` (the Unix socket to `qubesd`), and the kernel AF_UNIX socket send buffer fills (~212 KiB).
  5. Every subsequent event or periodic stats update calls `QubesDaemonProtocol.send_event` (`qubes/api/__init__.py:563-577`) -> `QubesDaemonProtocol.write` (`qubes/api/__init__.py:543-544`) -> `self.transport.write(...)`.

### Attacker control and vulnerable code
The attacker controls:
- Read pacing (stalling reads to 0 bytes/s on up to `MAX_FDS` = 256 concurrent `admin.Events` / `admin.vm.Stats` connections, keeping the socket open so `watch_hangup` never triggers);
- Event generation rate on `admin.Events` (either by triggering `qubes.FeaturesRequest` with up to tens of KiB per call from itself or a colluding qube, or by generating VM/device/feature events, or passively accumulating `admin.vm.Stats` events across 256 parallel stalled connections).

Vulnerable code (`qubes-core-admin/qubes/api/__init__.py:382-399`, `543-544`, `563-577`):
```python
class QubesDaemonProtocol(asyncio.Protocol):
    buffer_size = 65536
    header = struct.Struct("Bx")
...
    def write(self, header: int, data: bytes):
        self.transport.write(self.header.pack(header) + data)
...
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

`QubesDaemonProtocol` inherits `asyncio.Protocol` but never overrides `pause_writing()`, never configures or checks `self.transport.get_write_buffer_size()`, and never aborts or drops events for a backed-up peer. In CPython's `asyncio._SelectorSocketTransport.write()`, once the kernel socket buffer fills and `send()` raises `BlockingIOError`, every further `transport.write()` appends unconditionally to an unbounded `collections.deque` (`self._buffer`) in `qubesd`'s process heap. Because `qubesd` is a single dom0 daemon managing all qubes and `watch_hangup` only triggers on peer close (`EPOLLHUP`/`EPOLLERR`), a stalled client causes `qubesd`'s dom0 RSS to grow without bound until the Linux OOM killer kills `qubesd` (or destabilizes dom0), causing a persistent dom0 denial of service across all qubes. (Opening multiple parallel stalled `admin.Events` streams multiplies the memory amplification by the number of streams, up to `MAX_FDS = 256` per client qube.)

### Preconditions and unverified assumptions
- **Precondition:** The attacking qube must be permitted by qrexec policy to call `admin.Events` or `admin.vm.Stats` (with `target=dom0`).
  - Under **default stock Qubes OS without GuiVM/MgmtVM**, `90-admin-default.policy` includes `include/admin-global-ro`, which is empty by default, so ordinary AppVMs are denied `admin.Events` and `admin.vm.Stats`.
  - Under **GuiVM (`sys-gui` / `sys-gui-gpu`)**, **MgmtVM**, or any user/enterprise policy granting read-only global Admin API access (`admin-global-ro`) to a less-trusted domain, the compromised domain is allowed `admin.Events` and `admin.vm.Stats` and can trigger this directly against dom0 `qubesd`.
- **Assumptions verified in local Python:** Confirmed with an in-process `asyncio.create_unix_server` test that `transport.write()` with an unread peer sets `_protocol_paused=True` and accumulates ~3.94 MiB in `get_write_buffer_size()` after 1,000 4 KiB writes with no exception or cap.
- **Unverified assumptions:** Exact OOM threshold and rate of memory growth on a live dom0 over real vchan + `qrexec_process_io` have not been measured (source review only).

### Decisive verification observation
On a live Qubes OS system (or isolated `qubesd` + `qrexec` test harness), open one or more `admin.Events` (or `admin.vm.Stats`) streams from a qube allowed in `admin-global-ro`, stop reading from the client side without closing the connection, trigger periodic or burst events (e.g., `admin.vm.Stats` ticks or `qubes.FeaturesRequest` calls), and observe `qubesd` RSS (`/proc/$(pidof qubesd)/status` `VmRSS`) and `transport.get_write_buffer_size()` growing monotonically well beyond the socket buffer without `qubesd` aborting the stalled client. After a fix enforcing a per-connection write-buffer cap (e.g., aborting in `pause_writing()` or when `get_write_buffer_size()` exceeds a ceiling), the stalled connection is aborted and `qubesd` RSS remains flat.

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** for `qubesd` / `qubes/api/__init__.py`.
- Related sibling finding in a different component: `ADV:35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks` noted missing per-qube backpressure in `qubes-notification-proxy`, not in `qubes-core-admin` / `qubesd`.

### `r43` status
- **Same vulnerable code present in `r43`** (`qubes-core-admin/qubes/api/__init__.py:424-425` `write` and `:445-459` `send_event` are identical to `r44`).

### Cross-repo variant check (`qubesidx.py`)
- Checked `qubesidx.py similar r44:qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.write` and `qubesidx.py query --tree r44 "unbounded write buffer memory exhaustion slow reader asyncio transport"`:
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py` (`handle_client_connection`, `handle_qrexec_connection`): uses `StreamWriter` with single short response followed by `await writer.drain()` and `writer.close()` (`:136-139,309`) — not vulnerable to streaming write accumulation.
  - `qubes-app-linux-split-gpg2/splitgpg2/stdiostream.py` (`StdoutWriterProtocol`): explicitly implements `pause_writing`/`resume_writing` and `_drain_helper` (`:31-72`) — properly backpressured.
  - `qubes-core-qubesdb/daemon/db-cmds.c` (`write_client_buffered`, `:332-381`): C-level client output buffer (previously audited under `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`).
  - `qubes-core-admin/qubes/tools/qubesd_query.py` (`qubesd_client`, `:75-109`): single-request client tool, not a persistent server.

### Confidence
- **Medium:** Mechanism is 100% certain and verified against CPython's `asyncio._SelectorSocketTransport.write` and `libqrexec/process_io.c`, but cross-boundary reachability requires a qube granted `admin.Events` or `admin.vm.Stats` (e.g., GuiVM/MgmtVM or custom `admin-global-ro` policy) rather than a default unprivileged AppVM.

---

## LEAD Q44-G-0102-02 | qubes-core-admin/qubes/api/__init__.py:563 | `QubesDaemonProtocol.send_event` emits unbounded, unsanitized NUL-delimited event fields, allowing any qube to crash dom0 `admin.Events` listeners (`qvm-start-daemon`, `qui-*`)

### Trust boundary and call chain
- **Trust boundary:** `guest (any unprivileged AppVM/DispVM) -> dom0 (qubesd -> qvm-start-daemon / qui-* admin.Events clients)`.
- **Call chain:**
  1. An unprivileged process inside any running qube writes >= 24 keys with 3,000-byte ASCII values under `/features-request/` in its local QubesDB (`qubes-core-qubesdb` allows up to `QDB_MAX_DATA = 3072` bytes per key).
  2. The qube invokes `qrexec-client-vm dom0 qubes.FeaturesRequest` (permitted for `@anyvm dom0 allow` by default in `qubes-core-admin/qubes-rpc-policy/90-default.policy:25`).
  3. `/etc/qubes-rpc/qubes.FeaturesRequest` executes `qubesd-query -c /var/run/qubesd.misc.sock -e --fail "$QREXEC_REMOTE_DOMAIN" qubes.FeaturesRequest dom0 ""`.
  4. `QubesMiscAPI.qubes_features_request` (`qubes/api/misc.py:55-79`) builds `untrusted_features` from all `/features-request/*` keys and fires `await self.src.fire_event_async("features-request", untrusted_features=untrusted_features)`.
  5. `QubesMgmtEventsDispatcher.vm_handler` (`qubes/api/admin.py:70-87`) does not filter out `"features-request"` and calls `self.send_event(subject, event, **kwargs)` for every active dom0 `admin.Events` subscriber (`qvm-start-daemon`, `qui-domains`, `qui-devices`, etc.).
  6. `QubesDaemonProtocol.send_event` (`qubes/api/__init__.py:563-577`) formats `f"{k}\0{v}\0"` for `untrusted_features` with no field-length limit, emitting a single NUL-terminated field > 64 KiB on the event stream.
  7. Downstream `qubesadmin.events.EventsDispatcher._listen_for_events` calls `await reader.readuntil(b"\0")` on an `asyncio.StreamReader` with the default 64 KiB limit, raising an uncaught `asyncio.LimitOverrunError` and terminating `qvm-start-daemon` (preventing GUI/audio startup for subsequently started qubes) and `qui-*` desktop widgets.

### Attacker control and vulnerable code
An unprivileged user in any AppVM/DispVM controls the number and size of `/features-request/*` entries in QubesDB (and thus the length of `str(untrusted_features)` serialized into the `0x31` event frame). In addition, `send_event` performs no NUL-byte sanitization and uses strict `.encode("ascii")` without exception isolation, meaning any event kwarg whose `str(v)` contains `\0` would split/forge subsequent `k\0v\0` fields or `0x31` frames, and any non-ASCII character (e.g., if a localized or non-ASCII exception string reaches `domain-shutdown-failed` at `qubes/vm/qubesvm.py:2102`) raises `UnicodeEncodeError` inside `QubesMgmtEventsDispatcher.vm_handler`, aborting synchronous event dispatch for remaining handlers in `qubes/events.py:148-151`.

Vulnerable code (`qubes-core-admin/qubes/api/__init__.py:563-577`):
```python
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

### Preconditions and unverified assumptions
- **Preconditions (for the oversized-field crash):** Default Qubes OS configuration only (`90-default.policy:25` allows `qubes.FeaturesRequest` from `@anyvm` to `dom0`, and dom0 runs `qvm-start-daemon --all --watch` and `qui-*` connected to `admin.Events`). No root inside the guest is required (normal guest user can write to local QubesDB and invoke `qrexec-client-vm`).
- **Preconditions (for NUL injection / `UnicodeEncodeError`):** No default guest-reachable `fire_event` call in `r44` was found to pass raw `\0` or non-ASCII bytes into `send_event` (all guest-controlled feature/device/QubesDB paths currently sanitize to ASCII without `\0`, and `qubesd.service` sets `LC_ALL=C.UTF-8`). Those two aspects are defense-in-depth hardening gaps in `send_event` unless another event emitter passes unsanitized data.

### Decisive verification observation
Inside a default AppVM, write 24 keys under `/features-request/` each with 3,000 ASCII bytes and invoke `qubes.FeaturesRequest` targeting `dom0`. Observe dom0's `qvm-start-daemon` and an `admin.Events` listener immediately exit with `asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit` (breaking GUI/audio daemon launch for newly started qubes). With field/event filtering or a per-field size bound/truncation in `send_event` (and/or filtering `features-request` in `QubesMgmtEventsDispatcher`), all dom0 listeners stay alive.

### Duplicate check
- **Already reported (still open / unmerged in `r44` and `r43`):** `QubesOS/qubes-core-admin#1022` (`[open/bug:mid] api/admin: do not send features-request on admin.Events`, proof at `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__features-request-events/README.md`).
- Note that PR `#1022` only filters `"features-request"` in `qubes/api/admin.py:QubesMgmtEventsDispatcher.vm_handler`; `QubesDaemonProtocol.send_event` itself (`qubes/api/__init__.py:563-577`) still lacks a per-field/frame size bound, NUL sanitization, and ASCII-error safety (which remain unpatched in `r44` and `r43`).

### `r43` status
- **Same vulnerable code present in `r43`** (`qubes-core-admin/qubes/api/__init__.py:445-459` `send_event` and `qubes/api/admin.py:70-85` `vm_handler` are identical to `r44`).

### Cross-repo variant check (`qubesidx.py`)
- Checked `qubesidx.py similar r44:qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.send_event` and `qubesidx.py query --tree r44 "NUL-delimited event stream framing unbounded write buffer LimitOverrunError"`:
  - `qubes-core-admin/qubes/api/admin.py` (`QubesMgmtEventsDispatcher.vm_handler` `:70-87` and `app_handler` `:89-94`): directly forwards unfiltered event kwargs (including `features-request`) to `send_event`.
  - `qubes-core-admin/qubes/api/__init__.py` (`QubesDaemonProtocol.send_response` `:546-552` and `send_exception` `:579-588`): single-shot responses terminated by EOF (do not stream multiple NUL-framed records via `readuntil(b"\0")`).
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py` (`_extract_qrexec_parameters`, `:158-177`): reads bounded qrexec headers sanitized by `qrexec-daemon.c`.
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py` (`GpgServer.agent_write`, `:1088-1095`): Assuan line protocol with explicit escaping (`percent_plus_escape`, `:878-889`).

### Confidence
- **High** for the default-policy `guest -> dom0` `admin.Events` listener crash via `features-request` (already verified live in tracker proof for open PR `#1022`, and still present verbatim in `r44`/`r43`); **Low** for NUL-injection / `UnicodeEncodeError` in `send_event` alone because no current default guest-controlled emitter bypasses upstream ASCII/non-NUL checks.
