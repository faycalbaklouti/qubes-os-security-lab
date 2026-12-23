# Audit Summary: Q44-G-0038

- **Chunk:** `Q44-G-0038` (`r44`, class `G`, 611 lines)
- **Files audited:**
  - `qubes-core-qrexec/libqrexec/libqrexec-utils.h:1-469`
  - `qubes-core-qrexec/libqrexec/log.c:1-97`
  - `qubes-core-qrexec/libqrexec/open_logger.c:1-38`
  - `qubes-core-qrexec/libqrexec/private.h:1-7`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts
- **Total functions:** 7
- **clean:** 6 (`max_data_chunk_size`, `log_time`, `qrexec_log`, `setup_logging`, `open_logger`, `<header-defs>`)
- **lead:** 1 (`qrexec_logv`)
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High
- None

### Medium
- `LEAD Q44-G-0038-01` | `qubes-core-qrexec/libqrexec/log.c:54` (`qrexec_logv`) — Unbounded, un-rate-limited `fflush(stderr)` log writes to dom0 `/var/log/qubes/qrexec.<vm>.log` allow any untrusted guest to exhaust dom0 root disk space over non-terminating control-vchan (`daemon/qrexec-daemon.c`) or data-vchan (`libqrexec/remote.c`) error loops (`guest -> dom0` persistent DoS; present in both `r44` and `r43`).

### Low
- None

## Non-Security Observations Noted in CHECKLIST.md
- `libqrexec/log.c:61-66`: `log_time()` and two `fprintf()` calls run before `vfprintf(stderr, fmt, ap)`, potentially clobbering `errno` for callers using `%m` in format strings.
- `libqrexec/open_logger.c:20-28`: error paths on `asprintf` failure and `fork()` failure leak `pipes[0]`/`pipes[1]` (and `buf[2]` on `fork()` failure), confined to short-lived per-request forked workers.
- `libqrexec/libqrexec-utils.h:32,37,262,272,404,420`: benign duplicate header include/declarations.
