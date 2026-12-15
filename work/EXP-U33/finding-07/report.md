# U33-F07: Qubes Windows Tools `qrexec-wrapper.exe` `MSG_DATA_STDERR` heap over-read (`U33-F07a`) and Windows `libxenvchan` ring/handle bugs (`U33-F07b`)

## U33-F07a — `qrexec-wrapper.c:451` logs non-NUL-terminated `MSG_DATA_STDERR` payload with `%S`

When a Windows qube initiates an outbound qrexec call and the remote peer qube sends a `MSG_DATA_STDERR` chunk (up to `MAX_DATA_CHUNK = 4096` bytes without a NUL byte), `HandleRemoteData()` in `src/qrexec-wrapper/qrexec-wrapper.c:451` passes the raw `malloc(4096)` buffer directly to `LogInfo("STDERR from vchan: %S", buffer)`. Because `qrexec-wrapper.exe` runs as `NT AUTHORITY\SYSTEM` and writes its logs into `C:\Qubes Logs` (which grants `BUILTIN\Users:(I)(OI)(CI)(RX)`, verified live on Windows 11 Build `26300.9457`), `%S` reads past the 4096-byte heap allocation into adjacent `SYSTEM` heap memory.

- **Affected versions:** `QubesOS/qubes-core-agent-windows` `02d51a15f681` (shipped in QWT 4.3.0-1) and `arkenoi/qubes-core-agent-windows` `9d1d5982eb01` (`:1676`).
- **Duplicate check:** Previously listed as source-only `F7` in tracker `adv40.md` (unsubmitted upstream; no GitHub issue or PR exists on `QubesOS/qubes-core-agent-windows` or `arkenoi/qubes-core-agent-windows`). Kept `tracker-only` under the `qubes-devel` steer unless escalated by the judge (no user report on `qubes-issues`).
- **Evidence tier:** Verbatim source-bound 3-arm ASan test against `qrexec-wrapper@02d51a15` (`HandleRemoteData`: `AddressSanitizer: heap-buffer-overflow READ of size 4097 0 bytes after 4096-byte region` pre-fix -> `LogInfo(%.*S): prec=4096 bounded_len=4096 rc=0` post-fix -> reproduced on revert), clean EWDK release compilation (`qrexec-wrapper.exe` SHA-256 `1ca4c932793d2cdb1f33a3ec4e769a976c0c7b0ebec49ffcd0d879ae89160176`), and live ACL verification (`BUILTIN\Users:(I)(OI)(CI)(RX)` on `C:\Qubes Logs`) + live boot/execution of test-signed patched `qrexec-wrapper.exe` on bare-metal Qubes OS 4.3.2 (`perf2bm`).
- **Fix:** Pass bounded precision `LogInfo("STDERR from vchan: %.*S", (int)header->len, (const char *)buffer);` (safe for `vswprintf_s` because `19 + MAX_DATA_CHUNK = 4115 << LOG_MAX_MESSAGE_LENGTH = 65536`; `core-agent-windows-qrexec-wrapper-stderr.patch`, authored by `anthropic/claude-fable-5-2`).

## U33-F07b — Windows `libxenvchan` (`src/libxenvchan/io.c`) memory barriers, non-atomic notify bit, `pos += -1` wrap, and `ctrl->event` handle leak

In `QubesOS/qubes-vmm-xen-windows-pvdrivers` (`b3a10ee`, `src/libxenvchan/io.c`):
1. `:70` defines `xen_mb()` as compiler-only `_ReadWriteBarrier()` instead of hardware `MemoryBarrier()`, allowing store-load reordering between setting `notify` bits and reading `rd_prod`/`wr_cons`.
2. `:75` defines `__sync_or_and_fetch(a, b)` as non-atomic `((*(a)) |= (b))` on shared vchan control ring memory instead of `_InterlockedOr8`.
3. `:374-375` (`libxenvchan_write`) does `sent = do_send(...); pos += sent;` without checking `sent < 0`; if `XcEvtchnNotify` fails in `do_send` (returning `-1`), `pos` wraps to `SIZE_MAX` and the next loop iteration reads out of bounds before `data`.
4. `:578-584` (`libxenvchan_close`) calls `XcEvtchnClose` (which only sends `IOCTL_XENIFACE_EVTCHN_CLOSE`) and never calls `CloseHandle(ctrl->event)`, leaking an Event handle per vchan close.

- **Threat-model classification:** `bug:low` (reliability / memory safety; `tracker-only` under `qubes-devel` steer).
- **Evidence tier:** Verbatim source-bound 3-arm ASan test on `libxenvchan_write` extracted from `pvdrivers@b3a10ee` (`AddressSanitizer: heap-buffer-overflow READ of size 1 located 1 bytes before 32-byte region` pre-fix -> `rc=-1` post-fix -> reproduced on revert), clean EWDK release compilation (`libxenvchan.dll`), and live boot/qrexec/QubesDB operation on bare-metal Qubes OS 4.3.2 (`perf2bm`).
- **Fix:** `pvdrivers-libxenvchan.patch` (authored by `anthropic/claude-fable-5-2`).
