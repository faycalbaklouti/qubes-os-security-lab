# Audit Summary: Q44-G-0032

- Chunk: `Q44-G-0032` (`r44`, class `G`, `qubes-core-qrexec/daemon/qrexec-daemon.c:1690-1814`, 125 lines)
- Comparison tree: `r43` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1698-1819`, byte-identical `main()`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Counts
- Total functions: `1`
- `clean`: `0`
- `lead`: `1`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence
- High (`0`): none
- Medium (`1`):
  - `LEAD Q44-G-0032-01` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1799`): Unbounded `while (libvchan_data_ready(vchan)) handle_message_from_agent()` drain loop allows any untrusted guest to spin dom0 CPU and starve `SIGTERM`/`SIGCHLD`/clients, drive unthrottled error logging into dom0 `/var/log/qubes/qrexec.<vm>.log` (dom0 `/` exhaustion), or wedge the daemon in blocking `libvchan_recv()` with a 1..7-byte partial header. (Availability/DoS only; non-QSB under Qubes OS policy; identical in `r43:1806-1807`.)
- Low (`0`): none

## Non-Security Observations (documented in `CHECKLIST.md`)
- `qrexec-daemon.c:1746-1749`: `main()` blocks `SIGCHLD` via `sigprocmask(SIG_BLOCK, ...)` and forked children (`handle_execute_service` -> fallback `qrexec-policy-exec` and `do_fork_exec` -> dom0 RPC services) never unblock `SIGCHLD` before `exec()`, unlike `qrexec-agent.c:170,571`. Functional/reliability bug with no demonstrated security impact.
- `qrexec-daemon.c:1698-1704`: `open("/dev/null", ...)` followed by `dup2(null_fd, 0)` and unconditional `close(null_fd)` closes fd 0 if stdin was closed at launch; immediately fails closed in `setup_logging()` at line `1707` and is not guest-reachable.
