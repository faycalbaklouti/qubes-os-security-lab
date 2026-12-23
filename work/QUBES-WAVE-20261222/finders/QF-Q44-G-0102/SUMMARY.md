# Audit Summary — Chunk `Q44-G-0102`

- **Chunk:** `Q44-G-0102` (`qubes-core-admin/qubes/api/__init__.py:1-674`, tree `r44`, class `G`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Date (UTC):** 2026-12-23

## Function Verdict Counts
- **Total functions:** 27
- **clean:** 25
- **lead:** 2 (`QubesDaemonProtocol.write`, `QubesDaemonProtocol.send_event`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence

### High
- **`Q44-G-0102-02`** — `qubes-core-admin/qubes/api/__init__.py:563` (`QubesDaemonProtocol.send_event`): emits unbounded, unsanitized NUL-delimited event fields on `admin.Events`, allowing any unprivileged qube under default policy (`qubes.FeaturesRequest`) to crash dom0 `qvm-start-daemon` and `qui-*` listeners with `asyncio.LimitOverrunError` (duplicate of open unmerged PR `QubesOS/qubes-core-admin#1022`; `send_event` itself also lacks NUL/ASCII sanitization and per-field length caps as defense-in-depth). Present in both `r44` and `r43`.

### Medium
- **`Q44-G-0102-01`** — `qubes-core-admin/qubes/api/__init__.py:543` (`QubesDaemonProtocol.write`, invoked by `send_event`): unbounded `asyncio` transport write buffer with no `pause_writing()` backpressure or write-buffer ceiling allows a compromised qube permitted to call `admin.Events` or `admin.vm.Stats` (e.g., GuiVM/MgmtVM or any domain in `admin-global-ro`) to stall reading and grow dom0 `qubesd` heap memory without bound until OOM. New finding; present in both `r44` and `r43`.

### Low
- None.

## Notable Non-Security Hygiene Issues (Marked `clean`)
- `decode_vm` / `_uuid_regex` (`qubes/api/__init__.py:139,148`): missing `\Z` anchor after `[0-9a-f]*` lets 41-byte `uuid:` inputs with uppercase/non-hex trailing 12 chars bypass the regex and reach `uuid.UUID()` (blocked cross-boundary by `qrexec/policy/parser.py:453` `IntendedTarget.verify`).
- `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:500-516,537-541`): `except qubes.exc.QubesException` returns after `self.transport.close()` while `success=False`, so the `finally:` block subsequently calls `self.transport.abort()`.
- `AbstractQubesAPI.list_methods` (`qubes/api/__init__.py:263`): unbounded `@functools.cache` on `select_method` (introduced in `r44`); safe cross-boundary because remote callers can only invoke installed `/etc/qubes-rpc/*` symlinks.
- `cleanup_socket` (`qubes/api/__init__.py:599-605`): omits `sock.close()` on the `ConnectionRefusedError` path during dom0 startup.
