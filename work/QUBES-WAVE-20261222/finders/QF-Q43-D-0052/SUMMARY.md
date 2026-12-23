# Summary — Chunk Q43-D-0052

- **Chunk:** `Q43-D-0052` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/api/__init__.py:1-556` (556 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)

## Function Verdict Counts
- Total functions: **26**
- `clean`: **22**
- `lead`: **4**
- `unreachable`: **0**
- `not-built`: **0**

## Leads Grouped by Confidence

### High (2)
- **LEAD Q43-D-0052-01** (`qubes-core-admin/qubes/api/__init__.py:425`, `QubesDaemonProtocol.write`): Unbounded asyncio write buffer in `QubesDaemonProtocol.write()` enables dom0 `qubesd` OOM via a stalled `admin.Events` or `admin.vm.Stats` client (new; same in `r44`).
- **LEAD Q43-D-0052-02** (`qubes-core-admin/qubes/api/__init__.py:445`, `QubesDaemonProtocol.send_event`): Unbounded event field serialization and lack of exception isolation in `send_event()` allow dict `repr` expansion past `qubesadmin`'s 64 KiB `StreamReader.readuntil(b"\0")` limit, terminating dom0 `qvm-start-daemon` and `qui-*` widgets via `qubes.FeaturesRequest` from any default AppVM in `r43` (already reported in open PR `QubesOS/qubes-core-admin#1022`) and via `admin.vm.device.<bus>.{Attach,Assign}` `options` on `device-pre-attach:*`/`device-pre-assign:*` in both `r43` and `r44` (new sibling vector bypassing PR #1022).

### Medium (1)
- **LEAD Q43-D-0052-03** (`qubes-core-admin/qubes/api/__init__.py:296`, `QubesDaemonProtocol.data_received`): Missing pre-EOF idle read timeout and per-domain connection cap on direct Unix socket services lets a qube with any `admin.*` permission pin up to `MAX_CLIENTS=256` FDs and 16 MiB indefinitely (or 512 FDs via `watch_hangup` `select.epoll()` FDs for streaming calls), risking `EMFILE` FD exhaustion in `qubesd` (new; same in `r44`).

### Low (1)
- **LEAD Q43-D-0052-04** (`qubes-core-admin/qubes/api/__init__.py:102`, `decode_vm`): Unanchored `_uuid_regex` (missing `\Z`) allows arbitrary 12-byte suffixes in `uuid:...` targets, causing unhandled `ValueError` on non-hex bytes or case-folded UUID resolution; blocked under default `qrexec-policy-daemon` by `IntendedTarget.verify()`, reachable via direct socket callers or deprecated `qrexec-policy-exec` (already tracked in `ref/tracker` advisory `42-MEDIUM`, still unfixed in `r43` and `r44`).

## Additional Non-Security Notes
- `QubesDaemonProtocol.respond()` (`qubes/api/__init__.py:340-423`) in `r43` lacks a `finally:` abort on `asyncio.CancelledError` (`BaseException`), leaking the transport if a handler is externally cancelled (fixed in `r44` commit `0124bd1b`, previously analyzed in `OPENQA-UPDATE-20261217`; no guest-triggerable external cancellation path exists in stock `r43`).
- `cleanup_socket()` (`qubes/api/__init__.py:482-486`) does not explicitly close its probe socket on `ConnectionRefusedError` at startup.
