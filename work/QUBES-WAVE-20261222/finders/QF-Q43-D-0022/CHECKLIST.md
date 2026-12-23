# Security Audit Checklist — Chunk Q43-D-0022

- **Target tree:** `r43` (`/srv/lanes/qubeswave/trees/r43`)
- **Comparison tree:** `r44` (`/srv/lanes/qubeswave/trees/r44`)
- **Files:** `qubes-core-qrexec/libqrexec/log.c:1-97`, `qubes-core-qrexec/libqrexec/open_logger.c:1-38`
- **Functions (5):** `log_time`, `qrexec_logv`, `qrexec_log`, `setup_logging`, `open_logger`
- **r43 vs r44 delta:** Two symbolic-constant replacements with identical runtime values: `log.c:88` (`125` -> `QREXEC_EXIT_PROBLEM`) and `open_logger.c:32` (`126` -> `QREXEC_EXIT_REQUEST_REFUSED`), where `libqrexec/qrexec.h:200-202` defines `QREXEC_EXIT_REQUEST_REFUSED = 126` and `QREXEC_EXIT_PROBLEM = 125`.

---

## Bug-Class Sweep

### a. C memory & integer safety
- **Checked:**
  - `log.c:37-50` (`log_time`): Stack buffer `buf[32]` filled by `strftime(buf, 32, "%Y-%m-%d %H:%M:%S", tm)` after `localtime_r(&tv.tv_sec, &tm_buf)`. For any valid `struct tm` from `localtime_r`, `tm_year` is a 32-bit `int` (max 11 chars with sign) plus 15 chars (`-MM-DD HH:MM:SS`) plus NUL = 27 bytes max (<= 32). `(int)(tv.tv_usec / 1000)` is in `[0, 999]`.
  - `log.c:54-73` (`qrexec_logv`): Stack buffer `buf[64]` passed to `strerror_r(errnoval, buf, 64)` when `errnoval >= 0`. `libqrexec/Makefile:6` passes `-D_GNU_SOURCE` (and `libqrexec-utils.h:29` defines `_GNU_SOURCE 1`), selecting GNU `char *strerror_r(int, char *, size_t)` which always returns a valid NUL-terminated string within `buf_len` or static storage. `qrexec_logv` and `qrexec_log` carry `__attribute__((format(printf, 6, 0)))` and `__attribute__((format(printf, 6, 7)))` respectively, compiled with `-Wformat=2 -Werror` (`libqrexec/Makefile:9`). Audited all 357 `LOG`/`LOGE`/`PERROR` call sites across `daemon/`, `agent/`, and `libqrexec/`; every `fmt` is a compile-time string literal (including the ternary of two literals at `libqrexec/remote.c:81`).
  - `log.c:75-81` (`qrexec_log`): Properly pairs `va_start`/`va_end` around `qrexec_logv`.
  - `open_logger.c:20-21` (`open_logger`): `(int)command->service_descriptor_len` in `asprintf(buf + 2, "%.*s-%s", ...)`. `parse_qubes_rpc_command()` (`libqrexec/exec.c:594-634`) enforces `1 <= service_descriptor_len <= MAX_SERVICE_NAME_LEN` (65000), ensuring `(int)` is strictly positive without overflow or truncation, and guarantees non-NULL NUL-terminated `service_descriptor` and `source_domain` whenever `service_descriptor != NULL`. Even when `find_qrexec_service()` (`libqrexec/exec.c:864`) inserts a NUL byte into `cmd->arg` (within `cmd->service_descriptor`) for `/dev/tcp` services, `%.*s` stops at the first NUL byte and never reads out of bounds.
  - `open_logger.c:34`: `free(buf[2])` only runs on the `default:` (parent) branch where `asprintf` succeeded; no double-free or UAF.
- **Findings:** Clean. No memory corruption, OOB read/write, integer overflow/truncation, or format-string defects.

### b. Shared memory & double-fetch
- **Checked:** Neither `log.c` nor `open_logger.c` touches Xen grant pages, vchan ring memory, X11 SHM, QubesDB, or XenStore directly. All data passed to `qrexec_log` and `open_logger` is already copied into process-local heap/stack buffers (`parse_qubes_rpc_command`, `qrexec-daemon.c` local structs).
- **Findings:** Clean (not applicable to direct shared memory; no double-fetch).

### c. Path, filename & filesystem safety
- **Checked:**
  - `log.c`: Does not open, stat, or manipulate filesystem paths (`stderr` is already opened by caller/systemd/`qrexec-daemon.c:init()`).
  - `open_logger.c:31`: Calls `execvp("logger", buf)` without a hardcoded absolute path, searching `PATH`. Checked callers: `qrexec-agent` runs under systemd with the target domain's root `PATH`, and `qrexec-fork-server` runs in the target domain's user session with local `PATH`. Neither `PATH` is controllable by a remote peer qube across a Qubes trust boundary.
- **Findings:** Clean across trust boundaries (using `/usr/bin/logger` would be minor defense-in-depth inside a domain, not a cross-boundary defect).

### d. Protocol framing & escaping
- **Checked:**
  - `log.c:63-70` (`qrexec_logv`): Does not strip control characters or escape sequences itself (`vfprintf(stderr, fmt, ap)`). Audited all callers passing `%s`/`%.*s`/`%c` arguments across `daemon/`, `agent/`, and `libqrexec/`:
    - In `daemon/qrexec-daemon.c`: `ident` is validated by `validate_request_id()` (`qrexec-daemon.c:1401-1431`) to `[0-9A-Za-z_-. ]` (invalid bytes are logged numerically as `%u`); `service_name`, `target_domain`, and `source_domain` are sanitized by `sanitize_name()` (`qrexec-daemon.c:861-879`) to `[a-zA-Z0-9_-.+]` (plus `@:` for domains) before policy evaluation or logging; `remote_domain_name` and `qubesd`/policy responses are trusted dom0 inputs.
    - In `agent/qrexec-agent.c`, `agent/qrexec-agent-data.c`, and `libqrexec/exec.c`: `cmdline`, `service_descriptor`, `arg`, and `source_domain` arrive from dom0 `qrexec-daemon` already sanitized to `[a-zA-Z0-9_-.+]` / `RPCNAME_ALLOWED_CHARSET` (`qrexec/__init__.py:50-52`).
    - Raw peer `MSG_DATA_STDERR` from a calling qube is rejected in `libqrexec/remote.c:109-112` (`if (is_service) { LOG(ERROR, "client sent MSG_DATA_STDERR"); continue; }`, QSB-087 fix).
  - `open_logger.c:20-21`: Tag is `"<service_descriptor>-<source_domain>"`, restricted to `[a-zA-Z0-9_-.+]` by dom0 sanitization and policy evaluation. Maximum tag length is `65000 + 1 + 63 = 65064` bytes, below Linux `MAX_ARG_STRLEN` (`131072` bytes), and handled cleanly by `util-linux` `logger -t`.
- **Findings:** Clean. No terminal escape or log-line injection across trust boundaries in `log.c` or `open_logger.c`.

### e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `open_logger.c:14-21,31`: Constructs `argv` directly as `{"logger", "-t", buf[2], NULL}` and invokes `execvp("logger", buf)` without a shell. Because `-t` requires an argument, `getopt_long` unconditionally consumes `buf[2]` as the tag value even if `buf[2]` starts with `-`, and `buf[3]` is `NULL` (no additional options or positional arguments possible). Confirmed with `util-linux` `logger` (`logger --no-act -s -t -n127.0.0.1` treats `-n127.0.0.1` strictly as the tag).
  - `open_logger.c`: Environment inherited by `logger` does not carry untrusted remote `QREXEC_*` values (`exec_qubes_rpc2` has not run in the parent; `prepare_child_env()` only sets `QREXEC_AGENT_PID` from `getpid()`).
- **Findings:** Clean. No command, shell, argument, or environment injection.

### f. Policy, authorization & state machine
- **Checked:**
  - `log.c`: Pure logging/stderr-setup helpers; no authorization or policy logic.
  - `open_logger.c`: Only creates a pipe and forks `logger` for local stderr logging of an already-authorized RPC call (`agent/qrexec-agent-data.c:176,303`). Both callers guard `cmd != NULL && cmd->service_descriptor != NULL`.
  - Note on `log.c:61-66`: `log_time()` and `fprintf()` run before `vfprintf(stderr, fmt, ap)` without restoring `_errno` in between; callers using `%m` (`exec.c:98,437`) could print a clobbered errno if `localtime_r`/`fprintf` set `errno`, though `errno = _errno` restores it on return. Non-security logging inaccuracy only.
- **Findings:** Clean.

### g. Network & firewall
- **Checked:** Neither `log.c` nor `open_logger.c` performs network I/O, socket operations, routing, or firewall management. (`logger` itself writes to local `/dev/log` without `-n`/`-P` options, and option injection is impossible.)
- **Findings:** Clean (not applicable).

### h. Error paths & resource exhaustion
- **Checked:**
  - `log.c:86-88` (`setup_logging`): Fails closed (`errx(125, ...)`) if FD 0, 1, or 2 is closed (`EBADF`), preventing later `pipe2`/`dup2` collisions with stdio.
  - `log.c:36-73` (`log_time`, `qrexec_logv`): Checked all signal handlers in `qubes-core-qrexec` (`daemon/qrexec-daemon.c:780`, `daemon/qrexec-daemon-common.c:366`, `agent/qrexec-agent.c:762,768`, `agent/qrexec-agent-data.c:63,68`); none invoke `qrexec_log`/`LOG`/`PERROR`, so non-async-signal-safe `localtime_r`/`fprintf`/`vfprintf`/`strerror_r` are never called in signal context.
  - `open_logger.c:20-28`: On `asprintf` failure (`open_logger.c:20-23`), `pipes[0]` and `pipes[1]` are not closed before returning `-1`. On `fork()` failure (`open_logger.c:26-28`), `pipes[0]`, `pipes[1]`, and `buf[2]` are not closed/freed before returning `-1`. Audited both callers:
    - `agent/qrexec-agent-data.c:176` (`handle_just_exec`): Runs in a forked child that immediately calls `_exit(QREXEC_EXIT_PROBLEM)` if `log_fd < 0`.
    - `agent/qrexec-agent-data.c:303` (`handle_new_process_common`): Runs once in a per-connection forked child (`handle_new_process`) that exits at connection end (`agent/qrexec-agent-data.c:340`).
    Because no long-lived process or loop calls `open_logger`, these error-path leaks cannot accumulate across requests and do not cause cross-boundary resource exhaustion.
  - `open_logger.c:30`: Child calls `fix_fds(pipes[0], 1, 2)` (`libqrexec/exec.c:222-247`), closing all FDs `>= 3` via `close_range(3, ~0U, 0)` (fallback loop `3..255`), preventing vchan/socket FD leaks to `logger`.
  - `open_logger.c:25-32`: `logger` inherits `SIGCHLD` blocked (from `agent/qrexec-agent.c:1052`) and `SIGPIPE` ignored (`qrexec-agent.c:1048`, `qrexec-fork-server.c:141`); harmless for `logger` in r43 (doesn't spawn children; `EPIPE` handled cleanly).
  - Note on `open_logger.c` return value handling in `handle_new_process_common`: `logger_pid` is not waited on explicitly, but `handle_new_process` exits on connection end, closing `pipes[1]` so `logger` gets EOF and exits (reaped by init).
- **Findings:** Clean of cross-boundary security defects (minor error-path FD/heap leak hygiene in `open_logger.c:20-28` is non-security because callers are single-shot forked children).

### i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` (`qubes-secpack` and `tracker`).
  - **QSB-087** (`qubes-secpack/QSBs/qsb-087-2022.txt`, "Qrexec: Injection of unsanitized data into log output"): Addressed remote peer sending `MSG_DATA_STDERR` to a service (`libqrexec/remote.c:109` now rejects it). Verified `log.c` and `open_logger.c` do not expose an analogous unsanitized cross-boundary log injection path.
  - **QSB-089** (`qubes-secpack/QSBs/qsb-089-2023.txt`): Service request handling memory corruption in `qrexec-daemon`; unrelated to `log.c`/`open_logger.c`.
  - **Prior tracker notes checked:**
    - `LHF-SWEEP-C-20261217-ver/raw/spotcheck/lane-triage.tsv:198,303,304`: Previously triaged `gcc-fanalyzer` (`open_logger.c:38` `-Wanalyzer-fd-leak`) and `flawfinder` (`log.c:66` `vfprintf`, `open_logger.c:31` `execvp`) as false positives / non-reachable cross-qube.
    - `RESUBMIT-CODE-core-qrexec-w2/PR-259`: Noted `open_logger()` inherits the signal mask when `qrexec-agent` blocks `SIGTERM` (handled in `handle_new_process()` at fork boundary in that PR; in r43 `qrexec-agent.c` only blocks `SIGCHLD`).
    - `STYLE-QREXEC-IPC/data/maintainer-comments.jsonl:309-313`: Historical upstream review of `setvbuf` in `log.c:92-94` (QubesOS/qubes-core-qrexec#167).
  - **Cross-repo similarity check (`qubesidx.py`):** Checked `similar r43:open_logger`, `similar r43:qrexec_logv`, `query 'open logger pipe fork execvp tag'`, and `query 'logging stderr fprintf vfprintf strerror_r'`; no security variants in chunk scope.
- **Findings:** Clean; no unfixed QSB regressions or sibling defects in `Q43-D-0022`.
