# Audit Summary: Q44-G-0156

- **Chunk:** `Q44-G-0156` (`r44`, class `G`, 571 lines)
- **Files audited:**
  - `qubes-core-agent-linux/qubes-rpc/vm-file-editor.c` (lines 1-231, 7 functions; identical to `r43`)
  - `qubes-core-agent-linux/qubes-rpc/vm-log.c` (lines 1-319, 7 functions; new in `r44`, absent in `r43`)
  - `qubes-core-agent-linux/qubes-rpc/xdg-icon` (lines 1-21, 1 module block; identical to `r43`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 15
- **clean:** 10
- **lead:** 4 (`extract_priority`, `open_log_backend`, `write_log`, `handle_untrusted` in `vm-log.c`, mapping to 3 distinct leads in `FINDINGS.md`)
- **unreachable:** 1 (`gettime` in `vm-file-editor.c`, called only under disabled `#ifdef DEBUG`)
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 3 leads)

### High confidence (1)
- **Q44-G-0156-01** (`qubes-core-agent-linux/qubes-rpc/vm-log.c:134`, `166`): `open_log_backend()` disables stdio buffering with `setbuf(f, NULL)` on the shared `O_APPEND` file stream, causing `write_log()`'s `fprintf("%s <%d> %s\n", ...)` to issue separate `write(2)` syscalls per format piece. A single untrusted sender using two concurrent `qubes.Log` connections can interleave a newline before `write(msg)` and forge column-0 log lines attributed to arbitrary VMs (e.g. `dom0`). Identifies the exact root cause and single-sender attribution-forgery impact behind the previously unexplained line split in `AUDIT:exp-u36-2026-12-14` (opt-in `qubes.Log` policy + `file://` backend required; `r44`-only).

### Medium confidence (2)
- **Q44-G-0156-02** (`qubes-core-agent-linux/qubes-rpc/vm-log.c:70`, `87`, `161`): `extract_priority()` accepts untrusted severity `0` (`LOG_EMERG`) and `write_log()` passes it to `syslog()` (opened with `LOG_CONS`), triggering default `systemd-journald` `wall` broadcasts to all active terminals in the log VM (opt-in `qubes.Log` policy required; previously observed in tracker `exp-u36`, unfixed upstream; `r44`-only).
- **Q44-G-0156-03** (`qubes-core-agent-linux/qubes-rpc/vm-log.c:255`, `166`): `handle_untrusted()` processes unlimited lines without rate limits, per-VM quotas, or `write_log()` error checks, enabling disk exhaustion in `file://` mode, cross-qube log suppression in shared `systemd-journald` scope, and silent log loss with false `"OK"` replies on `ENOSPC` (opt-in `qubes.Log` policy required; previously observed in tracker `exp-u36`, unfixed upstream; `r44`-only).

### Low confidence (0)
- None.

## Minor Non-Security / Reliability Defects Observed
- `vm-file-editor.c:195`: `open("/tmp/mimeopen.log", O_CREAT | O_APPEND | O_NOFOLLOW, 0666)` omits `O_WRONLY`, opening the log file read-only (already documented in tracker advisory `12-LOW`).
- `vm-file-editor.c:70,141`: `atexit(cleanup_file)` is registered only after `open()`, so failures between `mkdtemp()` and `open()` leak an empty `/tmp/<remote_domain>-XXXXXX` directory.
- `vm-file-editor.c:189-193`: fork child calls `err(1, ...)` instead of `_exit(1)`, which would invoke `atexit(cleanup_file)` on local `/dev/null` error.
- `vm-file-editor.c:211`: unused `#ifdef USE_KDIALOG` branch redirects to `/def/null` instead of `/dev/null`.
- `vm-log.c:257-279`: `strlen(buffer)` on `fgets()` output lets embedded `\0` bytes bypass line-truncation draining and skip `"OK\n"` replies when `\0` is at byte 0; a 4096-byte line + `\n` silently drops its 4096th byte without `"..."`.
- `xdg-icon:7`: `os.listdir("/usr/share/icons")` raises `FileNotFoundError` if `/usr/share/icons` does not exist.
