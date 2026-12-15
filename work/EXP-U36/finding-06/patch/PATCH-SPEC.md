# EXP-U36 Finding 06 — Maintainer-View Patch Specification (for Fable 5.2 Writer / Tracker Note)

Per the 14 Dec rule, non-security findings become tracker notes and patches are authored by Claude Fable 5.2 rather than Gemini.

## Required code changes in `QubesOS/qubes-core-agent-linux` (`main`, `qubes-rpc/vm-log.c`)

1. **Atomic per-line `O_APPEND` write in `BACKEND_FILE` (eliminates mid-line splicing across concurrent `vm-log` processes):**
   - Replace `FILE *f` + `setbuf(f, NULL)` + multi-write `fprintf()` with an `open(path, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC, 0600)` file descriptor, format the complete line into a single stack buffer `char outbuf[MAX_LINE_SIZE + 64]` with `snprintf(outbuf, sizeof(outbuf), "%s <%d> %s\n", vm, prio, msg)`, and issue a single `write(fd, outbuf, outlen)` call (atomic at the inode lock under `O_APPEND` for lines `<= 4,160` bytes on local Linux filesystems).
   - Require `path[0] == '/'` for `file://<path>` (reject empty or relative paths with a `syslog(LOG_WARNING, ...)` fallback to `BACKEND_SYSLOG`).
2. **Error checking on `write()` (`ENOSPC` / I/O error):**
   - Have `write_log()` return `int` (`0` on success, `-1` on short write or `write() < 0`). On failure, log a rate-limited warning to `syslog` / fall back to `syslog(prio, "%s", msg)` or return an error line / close instead of acknowledging `OK\n` for a dropped record.
3. **Clamp or remap `LOG_EMERG` (`<0>`) / per-sender journald isolation:**
   - Either clamp untrusted remote `LOG_EMERG` (`0`) to `LOG_ALERT` (`1`) in `extract_priority()` so an untrusted qube cannot trigger `systemd-journald` `ForwardToWall` terminal broadcasts in `logvm`, or document `ForwardToWall=no` and per-connection systemd transient scopes (`systemd-run --scope`) for `sys-log` qubes so journald rate limits apply per sender qube rather than globally across `session-1.scope`.
