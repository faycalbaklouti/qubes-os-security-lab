# Second-Pass Bug-Class Sweep — Chunk `Q44-G-0102`

Target: `qubes-core-admin/qubes/api/__init__.py:1-674` (tree `r44`, 27 functions).

## a. C memory & integer safety
- **Status:** Not applicable to C memory safety (pure Python module). Integer parsing checked in `AbstractQubesAPI.validate_number` (`qubes/api/__init__.py:357-379`).
- **Details checked:**
  - `validate_number`: enforces `isinstance(untrusted_number, bytes)` (`:362`), optional single leading `b"-"` when `allow_negative=True` (`:368-370`), ASCII-only `bytes.isdigit()` (`:372`), length `< 20` decimal digits (`:374`, bounding parsed magnitude to `< 10^19`, though slightly above `2^63 - 1 = 9,223,372,036,854,775,807` if callers pass to signed 64-bit sinks; callers in `admin.py:672,734,1101` and `internal.py:231` pass sizes/revisions to storage drivers/LVM), and rejects spurious leading zeros except `b"0"` (`:376`). Accepts `b"-0"` when `allow_negative=True` (`int(b"0") * -1 == 0`, benign).
  - `QubesDaemonProtocol.data_received` (`:415-422`): integer accounting uses Python arbitrary-precision `int` (`self.len_untrusted_buffer + len(untrusted_data) > self.buffer_size`, `buffer_size = 65536`); no overflow or truncation.
  - `QubesDaemonProtocol.header = struct.Struct("Bx")` (`:384`) and `write` (`:543-544`): packs a single constant byte (`0x30`, `0x31`, `0x32`) plus a NUL byte; callers never pass attacker-controlled header integers.

## b. Shared memory & double-fetch
- **Status:** Clean (no shared memory, Xen grant rings, or QubesDB/XenStore reads in this file).
- **Details checked:**
  - `QubesDaemonProtocol.data_received` (`:415-422`) copies socket chunks into a per-connection `io.BytesIO` buffer and `eof_received` (`:426-448`) extracts `getvalue()` once and closes `untrusted_buffer` in `finally:` (`:448`), eliminating double-read of request bytes.
  - `decode_vm` (`:142-163`) handles the TOCTOU window where a VM is deleted between qrexec policy evaluation and `qubesd` dispatch by catching `KeyError` on `domains[lookup]` and raising `QubesVMNotFoundError` (`:155-163`).

## c. Path, filename & filesystem safety
- **Status:** Clean (no untrusted paths reach filesystem operations in this file).
- **Details checked:**
  - `cleanup_socket` (`:591-610`) and `create_servers` (`:613-674`) operate exclusively on hardcoded class-level `SOCKNAME` paths in root-owned `/var/run` (`/var/run/qubesd.sock`, `/var/run/qubesd.internal.sock`, `/var/run/qubesd.misc.sock`) at `qubesd` startup (`qubes/tools/qubesd.py:72`).
  - `create_servers` sets `os.umask(0o007)` (`:631`) before `create_unix_server` and restores `old_umask` in `finally:` (`:672`), then `shutil.chown(..., group="qubes")` (`:652`), ensuring sockets are created with `0660 root:qubes` and never world-accessible.
  - Note (non-security): `cleanup_socket` (`:599-605`) does not explicitly call `sock.close()` in the `ConnectionRefusedError` branch (relies on GC); startup-only, no untrusted trigger.

## d. Protocol framing & escaping
- **Status:** **Leads found** (`Q44-G-0102-01` and `Q44-G-0102-02` in `send_event` `:563-577` and `write` `:543-544`); request framing and response/exception framing clean.
- **Details checked:**
  - **Incoming framing (`eof_received`, `:426-448`):** splits on first NUL (`split(b"\0", 1)`, `:429`) and first 3 spaces (`split(b" ", 3)`, `:431`), rejects anything other than `dest_type == b"name"` (after translating `keyword adminvm` -> `name dom0`, `:432-438`), and splits `meth_arg` on first `+` (`:439-442`). Because `dest` is the last space-delimited field, embedded spaces in `dest` would fail `decode_vm` (`validate_name` / `_uuid_regex`).
  - **Outgoing event framing (`send_event`, `:563-577`):**
    1. **Unbounded event field size (existing upstream bug / open PR `QubesOS/qubes-core-admin#1022`):** `send_event` serializes every `k\0{v}\0` pair into a single `0x31` frame with no maximum field or frame size. Downstream `qubesadmin.events.EventsDispatcher` reads each NUL-delimited field with `asyncio.StreamReader.readuntil(b"\0")` (default 64 KiB limit). In `r44` (`qubes/api/admin.py:70-87` and `qubes/api/misc.py:55-79`), any unprivileged qube can call `qubes.FeaturesRequest` (allowed by `90-default.policy:25`) with `>64 KiB` of `/features-request/*` QubesDB keys, causing `send_event` to emit an oversized `untrusted_features` field that crashes dom0 `qvm-start-daemon` and `qui-*` event listeners with `asyncio.LimitOverrunError`. Recorded as **LEAD `Q44-G-0102-02`** (duplicate of open PR `#1022`, still unmerged in both `r44` and `r43`).
    2. **Lack of NUL/ASCII sanitization in `send_event` (`:569-576`):** `f"{k}\0{v}\0"` does not strip/reject `\0` in `str(subject)`, `event`, `k`, or `str(v)` and uses strict `.encode("ascii")`. An exhaustive scan of all `fire_event`/`fire_event_async` call sites across `qubes-core-admin`, `qubes-app-linux-usb-proxy`, and `qubes-gui-daemon` found that guest-reachable event values currently pass ASCII/non-NUL filters (`qubes/api/misc.py:59,72`, `qubes/api/admin.py:1545,1552`, `qubes/vm/__init__.py:669`, `qubes/vm/qubesvm.py:1534`, `qubes/ext/block.py:111,300`, `qubesusbproxy/core3ext.py:325`). Non-ASCII strings can only enter `domain-shutdown-failed` (`qubesvm.py:2102`, if a localized exception message occurs, though `qubesd.service` forces `LC_ALL=C.UTF-8`). Flagged as defense-in-depth hardening inside `Q44-G-0102-02` rather than a separate high-confidence exploit.
  - **`decode_vm` regex (`:139,148`):** `_uuid_regex = re.compile(rb"\Auuid:[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]*")` omits `\Z` after `[0-9a-f]*`, so a 41-byte string starting with `uuid:<8>-<4>-<4>-<4>-` followed by uppercase hex or non-hex bytes passes line 148 and reaches `uuid.UUID(vm[5:])` (`:150`). `uuid.UUID` raises unhandled `ValueError` (caught by `respond`'s generic `except Exception:` -> abort) on non-hex, and accepts uppercase hex or trailing `\n` padding on zero-padded UUIDs. Cross-boundary impact is blocked because `qrexec/policy/parser.py:453` (`IntendedTarget.verify`) checks exact membership in `system_info["domains"]` (lowercase canonical `uuid:<uuid>` keys only) and replaces non-matching targets with `@default` before forwarding to `qubesd`. Non-security hygiene bug on local dom0 socket calls only.
  - **Outgoing response/exception framing (`send_response` `:546-552`, `send_exception` `:579-588`):** Single frame followed immediately by `write_eof()` and `close()`/`abort()`; tracebacks are sent only when `self.debug` is True (default False in `qubesd.service`).

## e. Command & option injection (Shell/C/Python)
- **Status:** Clean.
- **Details checked:**
  - No `subprocess`, `os.system`, `popen`, `eval`, or shell invocation occurs in `qubes/api/__init__.py`.
  - `AbstractQubesAPI.__init__` (`:207-218`) strictly validates `self.arg` against `string.ascii_letters + string.digits + "-+_."` (matching `sanitize_name()` in `qrexec-daemon.c:861`).
  - `method_name` (`:221,229-236`) is matched strictly against registered `func.rpcnames` returned by `list_methods`.

## f. Policy, authorization & state machine
- **Status:** Clean in `qubes/api/__init__.py`.
- **Details checked:**
  - `AbstractQubesAPI.execute` (`:279-312`): enforces `api_wants_payload`, `api_wants_arg` (deleting `self.arg` when `False` so handlers cannot accidentally read an empty arg), and `api_dest_adminvm` (`self.dest.klass == "AdminVM"`).
  - `fire_event_for_permission` (`:319-327`) and `fire_event_for_filter` (`:329-331`) + `apply_filters` (`:130-134`): invoke all synchronous `admin-permission:<method>` pre-events on `self.src` and compose all returned filter predicates with AND semantics.
  - `enforce_arg` (`:333-342`) and `enforce` (`:344-355`): fail closed with `PermissionDenied` and `ProtocolError`, respectively; `enforce` is unaffected by `-O` optimization (note `enforce_arg` uses `assert` only for developer invariants on `self.arg` type and `short_reason`, not for the security check `if self.arg not in wants`).
  - `method` / `method.decorator` (`:41-127`): validates `scope`, `read`, `write`, `execute` classifiers consumed by `qubes-rpc-policy/generate-admin-policy` so policy generation cannot misclassify methods via invalid types.
  - Disconnect / cancellation ordering (`eof_received` `:450-455` -> `watch_hangup` `:554-561` -> `respond` `:459-541` -> `connection_lost` `:404-412`): verified against CPython `asyncio.BaseEventLoop._run_once` and `_SelectorSocketTransport._force_close`; because `ensure_future(respond)` runs before the next `select(0)` delivers `hangup_watch`, and `transport.abort()` defers `_call_connection_lost` via `call_soon` after `ensure_future(handler)`, `events()`/`vm_stats()` always execute their first line (`self.cancellable = True`) before `connection_lost` calls `self.mgmt.cancel()`. No leaked handler task occurs.
  - Minor non-security control-flow bug noted in `respond` (`:500-516` + `:537-541`): `except qubes.exc.QubesException` calls `self.transport.close()` then `return`, which executes `finally:` with `success=False` and `self.transport` still non-None (since `close()` schedules `_call_connection_lost` asynchronously), causing `self.transport.abort()` to immediately override `close()`. Under normal small error replies `send()` writes straight to the kernel socket buffer before `close()`, so it does not cross a security boundary.

## g. Network & firewall
- **Status:** Not applicable (no networking, nftables, or routing code in `qubes/api/__init__.py`).

## h. Error paths & resource exhaustion
- **Status:** **Lead found** (`Q44-G-0102-01` in `QubesDaemonProtocol.write` `:543-544` & `send_event` `:563-577`).
- **Details checked:**
  - **Unbounded asyncio write buffer in `QubesDaemonProtocol.write` / `send_event` (`:543-544`, `:563-577`):** `QubesDaemonProtocol` inherits `asyncio.Protocol` without implementing `pause_writing()` or enforcing a write-buffer high-water cap (`transport.get_write_buffer_size()`). For streaming RPCs (`admin.Events`, `admin.vm.Stats`), if a client allowed to call `admin.Events` or `admin.vm.Stats` (e.g., a compromised GuiVM, MgmtVM, or any qube granted `admin.Events`/`admin.vm.Stats` in policy) opens the stream and stops reading from vchan, `qrexec`'s `process_io.c:280-291` stops reading from the Unix socket once the vchan ring fills, the kernel AF_UNIX send buffer fills (~212 KiB), and every subsequent `send_event()` appends directly to `asyncio._SelectorSocketTransport._buffer` in `qubesd` with no bound and no abort. Combined with high-frequency events (e.g., `qubes.FeaturesRequest` payloads or `admin.vm.Stats` / device events), this grows `qubesd` memory in dom0 until OOM. Recorded as **LEAD `Q44-G-0102-01`**.
  - **Incoming request buffering (`data_received`, `:415-422`):** Capped at 64 KiB (`buffer_size = 65536`) per connection and aborted immediately on overflow. No read timeout exists for half-open sockets that send `< 64 KiB` without EOF, which could hold `256 * 64 KiB = 16 MiB` + 256 FDs per qube with direct `qubesd.sock` access (bounded by qrexec `MAX_FDS = 256`); default-allowed `qubes.FeaturesRequest`/`NotifyTools`/`NotifyUpdates` invoke `qubesd-query`, which reads stdin before connecting to `qubesd.misc.sock` and redirects stdout to `/dev/null`, so ordinary AppVMs under default policy cannot hold an open `qubesd.misc.sock` connection without EOF.
  - **`watch_hangup` epoll FD (`:554-561`):** Allocates 1 `select.epoll()` FD per active request after EOF, always closed in `connection_lost` (`:406-408`). Bounded by qrexec `MAX_FDS = 256` per client qube; default `qubesd.service` does not lower `LimitNOFILE` (systemd default 524288 on Fedora 41).
  - **`AbstractQubesAPI.list_methods` (`:263`):** Decorated with unbounded `@functools.cache` (introduced in `r44`, absent in `r43`). Would retain arbitrary unknown `select_method` strings if an attacker could supply arbitrary method names to `qubesd.sock`, but remote qubes can only invoke installed `/etc/qubes-rpc/<service>` symlinks after qrexec policy approval, bounding the distinct keys to the fixed set of installed RPC methods.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`:
  - **`QubesOS/qubes-core-admin#1022`** (open PR, `[bug:mid] api/admin: do not send features-request on admin.Events`): covers the exact `qubes.FeaturesRequest` -> `send_event` -> `StreamReader.readuntil(b'\0')` `LimitOverrunError` crash of dom0 `qvm-start-daemon` and `qui-*` listeners (confirmed still unmerged in both `r44` and `r43` snapshots). Documented in `Q44-G-0102-02` as an existing open submission with the chunk-local root cause in `send_event`.
  - **`QubesOS/qubes-core-admin#1023`** (open PR, `[bug:low]`): limits `/features-request/` entry count in `qubes/api/misc.py` (outside this chunk).
  - **`QubesOS/qubes-core-admin#1019`** / **`qubes-issues#11400`** (merged/closed): `wants_payload=None` for `firewall.Set` and `notes.Set` (already reflected in `r44`).
  - **`ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes`**: `admin.Events` / `admin.vm.Stats` scope filtering in `qubes/ext/admin.py` and `qubes/api/admin.py` (outside this chunk).
  - **`ADV:35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks`**: sibling backpressure bug in `qubes-notification-proxy`, not in `qubesd`/`qubes/api/__init__.py`.
  - **No prior QSB or advisory** covers `Q44-G-0102-01` (unbounded `asyncio` write buffer in `QubesDaemonProtocol.write` / `send_event` for stalled `admin.Events` / `admin.vm.Stats` readers).
