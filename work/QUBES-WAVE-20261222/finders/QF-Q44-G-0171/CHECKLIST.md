# Bug-Class Sweep Checklist — Chunk Q44-G-0171

Chunk: `Q44-G-0171` (`r44`, class `G`, 79 lines, 7 functions)
Files:
- `qubes-app-linux-split-gpg2/splitgpg2/__main__.py:1-3`
- `qubes-app-linux-split-gpg2/splitgpg2/stdiostream.py:1-76`

Trust boundary under review: `guest -> VaultVM` (untrusted client qube invoking `qubes.Gpg2` over qrexec, communicating via stdin/stdout pipes with the per-connection `splitgpg2` Python process in the VaultVM).

## a. C memory & integer safety
- **Checked:** Both files in the chunk (`splitgpg2/__main__.py:1-3`, `splitgpg2/stdiostream.py:1-76`) are pure Python using standard-library `collections` and `asyncio` primitives. No C code, ctypes, CFFI, buffer arithmetic, or format-string operations are present.
- **Result:** Clean (N/A for C memory safety; no integer truncation/overflow or partial-read/write framing errors inside `StdoutWriterProtocol`).

## b. Shared memory & double-fetch
- **Checked:** `splitgpg2/__main__.py:1-3` and `splitgpg2/stdiostream.py:13-76`. No Xen grant rings, vchan shared memory directly, X11 SHM, QubesDB, or XenStore access occurs in this chunk. I/O flows over standard UNIX pipes bridged by `qrexec-agent` (`libqrexec/process_io.c`) into CPython's `_UnixWritePipeTransport`.
- **Result:** Clean.

## c. Path, filename & filesystem safety
- **Checked:**
  - `splitgpg2/__main__.py:1-3`: relative import `from . import main` and call `main()`. Verified invocation in `qubes.Gpg2.service:12-21`, which passes `-P` to `/usr/bin/python3` (or executes `cd /` if `-P` is unsupported) so the current working directory is excluded from `sys.path`.
  - `splitgpg2/stdiostream.py:1-76`: performs zero filesystem, path, symlink, or permission operations.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:** `splitgpg2/stdiostream.py:13-76` does not parse, escape, or frame Assuan lines; it only implements the `asyncio.protocols.Protocol` flow-control and close-waiter callbacks for `StreamWriter` wrapping `sys.stdout.buffer` (`splitgpg2/__init__.py:1482-1485`). All Assuan line parsing/escaping lives outside this chunk in `splitgpg2/__init__.py`.
- **Result:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `splitgpg2/__main__.py:1-3`: no `subprocess`, `os.system`, `eval`, `exec`, or dynamic imports; calls `splitgpg2.main()`.
  - `splitgpg2/stdiostream.py:1-76`: no subprocesses, shell calls, environment reads, or dynamic execution.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:** Flow-control state machine across `StdoutWriterProtocol`:
  - `__init__` (`stdiostream.py:21-30`): initializes `_paused = False`, `_drain_waiters = collections.deque()`, `_connection_lost = False`, `_closed = self._loop.create_future()`.
  - `pause_writing` (`stdiostream.py:32-34`) and `resume_writing` (`stdiostream.py:36-42`): paired assertions (`assert not self._paused` / `assert self._paused`) match CPython's `asyncio.transports._FlowControlMixin._protocol_paused` guard (`_maybe_pause_protocol` / `_maybe_resume_protocol`), so duplicate calls cannot occur under CPython's `_UnixWritePipeTransport`. `resume_writing` checks `if not waiter.done()` before `set_result(None)`.
  - `connection_lost` (`stdiostream.py:44-60`): sets `_connection_lost = True`; if `_paused`, wakes all unfinished `_drain_waiters` with `None` or `exc`; always resolves `_closed` if `not self._closed.done()` (fixing the historical hang noted in `debian/changelog:104`, v1.1.6). Verified state invariant: `_drain_waiters` only receives entries while `_paused` is `True`, and `resume_writing()` resolves all entries before setting `_paused = False`, so no waiter can be stranded if `connection_lost()` runs while `_paused` is `False`.
  - `_drain_helper` (`stdiostream.py:62-72`): raises `ConnectionResetError` if `_connection_lost`, returns immediately if not `_paused`, otherwise appends a future and removes it in `finally:` even on task cancellation.
  - `_get_close_waiter` (`stdiostream.py:75-76`): returns `self._closed`, matching `asyncio.streams.StreamReaderProtocol._get_close_waiter`.
- **Result:** Clean.

## g. Network & firewall
- **Checked:** Neither `splitgpg2/__main__.py` nor `splitgpg2/stdiostream.py` touches networking, sockets, routing, nftables, DNS, or firewall rules.
- **Result:** Clean (N/A).

## h. Error paths & resource exhaustion
- **Checked:**
  1. **Unbounded stdout write buffer when client stops reading** (`stdiostream.py:32-34, 62-72` vs. caller `splitgpg2/__init__.py:647-649, 1120`): `StdoutWriterProtocol.pause_writing()` and `_drain_helper()` are implemented faithfully per CPython `FlowControlMixin`, but `GpgServer` in `splitgpg2/__init__.py` never calls `await self.client_writer.drain()`. Because the missing `drain()` call is in `splitgpg2/__init__.py` (chunks `Q44-G-0169`/`Q44-G-0170`) and already documented in the tracker (`ADV:14-LOW-split-gpg2-and-gpg-sign-filter-fixes`, `audit/phase2/split-gpg.md` F5), this is not a defect in `stdiostream.py`.
  2. **Stalled client holding stdout unread across `close()` / `wait_closed()`** (`stdiostream.py:44-60, 75-76`, caller `splitgpg2/__init__.py:443-444, 503`): If a client stalls reading stdout until `_UnixWritePipeTransport._buffer` is non-empty and then triggers a `Filtered` error (or closes stdin while keeping the qrexec connection open), `GpgServer.close()` calls `client_writer.close()` (`write_eof()`), which in CPython's `_UnixWritePipeTransport` defers `_call_connection_lost()` until `_buffer` drains or the read end closes (`POLLERR`/`POLLHUP`). Consequently `await self.client_writer.wait_closed()` awaits `StdoutWriterProtocol._closed` until the client reads or tears down its qrexec connection. Evaluated security impact: `qubes.Gpg2.service` is spawned per connection; a client that keeps its qrexec connection open already keeps its own `splitgpg2` process alive regardless (e.g., by simply sitting idle before sending `BYE`), no VaultVM-wide lock is held, `agent_writer` is already closed first (`splitgpg2/__init__.py:441-442`), and once the client closes the qrexec channel, `qrexec-agent` closes the pipe and `_closed` completes immediately. Moreover, graceful flushing on `close()` is standard `StreamWriter` / `_UnixWritePipeTransport` semantics (replacing `close()` with `abort()` on error paths would belong to `GpgServer.close()` in `splitgpg2/__init__.py:503`, not `StdoutWriterProtocol`). Not a cross-boundary security vulnerability.
  3. **`BrokenPipeError` propagated from `_closed` on peer disconnect** (`stdiostream.py:56-60, 75-76`): When the client closes its read end while data remains in `_UnixWritePipeTransport._buffer`, `_read_ready()` calls `_close(BrokenPipeError())`, setting `BrokenPipeError` on `self._closed`. `await self.client_writer.wait_closed()` in `GpgServer.run()` (`splitgpg2/__init__.py:444`) then raises `BrokenPipeError`, exiting the already-terminating per-connection process with a traceback on stderr. Note also that unlike `asyncio.streams.StreamReaderProtocol.__del__`, `StdoutWriterProtocol` has no `__del__` retrieving `self._closed.exception()`, so if `GpgServer.connect_agent()` fails before entering `try: ... finally:` while `BrokenPipeError` was already set on `_closed`, Python only logs `"Future exception was never retrieved"` at process exit. Neither causes a crash of another session, leak, or persistent DoS.
- **Result:** Clean (no security defect in chunk `Q44-G-0171`; cross-chunk caller observations noted above).

## i. Historical QSB & duplicate check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv` entries for `qubes-app-linux-split-gpg2` and `split-gpg`:
    - `QSB-037` (2018): speculative execution (unrelated).
    - `QSB-071` (2021), `QSB-084` (2022): classic `split-gpg` option filtering / FD confusion (unrelated repo).
    - `QSB-124` (2026): Assuan line-length / `unescape_D` filtering bypass in `splitgpg2/__init__.py` (fixed in v1.1.16; outside this chunk).
    - `ADV:14-LOW-split-gpg2-and-gpg-sign-filter-fixes` (`audit/phase2/split-gpg.md` F3–F7): five low-severity hardening items in `splitgpg2/__init__.py`, including F5 (caller never calls `client_writer.drain()`). None identify a defect in `splitgpg2/__main__.py` or `splitgpg2/stdiostream.py`.
    - `ADV:58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass` / `QubesOS/qubes-issues#11366` / `QubesOS/qubes-app-linux-split-gpg2#43`: RSA `PKDECRYPT` key-usage check in `splitgpg2/__init__.py` (outside this chunk).
  - `debian/changelog` (`qubes-app-linux-split-gpg2` v1.1.2 & v1.1.6): `StdoutWriterProtocol` was extracted from `asyncio.streams.FlowControlMixin` in v1.1.2 (`Convert FlowControlMixin to StdoutWriterProtocol`) and fixed in v1.1.6 (`Always set _closed future in StdoutWriterProtocol.connection_lost`, plus `test_termination.py` and `-P` / `cd /` in `qubes.Gpg2.service`). Verified the v1.1.6 `_closed` fix is present and complete at `stdiostream.py:56-60`.
  - `r43` comparison tree: `qubes-app-linux-split-gpg2` is absent from `/srv/lanes/qubeswave/trees/r43` (11 repos in `r43`, none `split-gpg*`), and `r43-delta.tsv` has no entries for this repo.
  - Cross-repo index (`qubesidx.py query` / `similar`): no duplicate copies of `StdoutWriterProtocol` or `connect_write_pipe` exist elsewhere in `r44`.
- **Result:** Clean; no unresolved QSB regressions or sibling variants in this chunk.
