# Bug-Class Sweep Checklist: Q44-G-0038

Chunk: `Q44-G-0038` (`r44`, class `G`, 611 lines, 7 functions)
Files:
- `qubes-core-qrexec/libqrexec/libqrexec-utils.h:1-469`
- `qubes-core-qrexec/libqrexec/log.c:1-97`
- `qubes-core-qrexec/libqrexec/open_logger.c:1-38`
- `qubes-core-qrexec/libqrexec/private.h:1-7`

## a. C memory & integer safety
- Checked `libqrexec-utils.h:274-279` (`max_data_chunk_size`): returns compile-time constants `MAX_DATA_CHUNK_V2` (`4096`) or `MAX_DATA_CHUNK_V3` (`65536`) as `size_t`; both fit safely in `int` (`struct buffer.buflen` at `libqrexec-utils.h:50`, `process_io.c:130`). Callers `handle_agent_handshake` (`daemon/qrexec-daemon-common.c:339-346`) and `handle_handshake` (`agent/qrexec-agent-data.c:130-136`) clamp `uint32_t info.version` against `QREXEC_PROTOCOL_VERSION` (4) and reject `< QREXEC_DATA_MIN_VERSION` (2). Clean.
- Checked `libqrexec-utils.h:280` (`ARRAY_SIZE`), `:378-383` (`LOG`/`LOGE`/`PERROR`), `:388-389` (`qrexec_log` format attribute): `-Wformat=2 -Werror` and `__attribute__((format(printf, 6, 7)))` / `format(printf, 6, 0)` enforce format-string safety; verified all 300+ `LOG`/`LOGE`/`PERROR` call sites across `qubes-core-qrexec` pass compile-time string literals. Clean.
- Checked `libqrexec-utils.h:132-134` (`load_service_config` deprecated declaration), `:32,37` (duplicate `#include <libvchan.h>`), `:262,272` (duplicate `set_nonblock`), `:404,420` (duplicate `qubesd_call`): harmless header duplicates; note the invalid `free(user)` bug in deprecated `load_service_config()` lives in `libqrexec/exec.c:515` (outside this chunk and already recorded in `ref/tracker/audit/phase1/qrexec.md`).
- Checked `log.c:36-52` (`log_time`): 32-byte stack buffer `buf[32]` holds `"%Y-%m-%d %H:%M:%S"` (19 bytes + NUL = 20 bytes). `strftime` return value is unchecked, which could leave `buf` uninitialized only if the kernel wall clock had an implausibly large (>15-digit) year; unreachable from untrusted guests. Clean.
- Checked `log.c:54-73` (`qrexec_logv`): `buf[64]` passed to GNU `strerror_r(errnoval, buf, 64)` (`-D_GNU_SOURCE` in `libqrexec/Makefile:6`) safely returns a NUL-terminated string. Non-security functional defect noted: `_errno = errno` is saved at `log.c:61`, then `log_time()` and two `fprintf()` calls run before `vfprintf(stderr, fmt, ap)` at `log.c:66`, so callers using `%m` (e.g., `exec.c:98,404,437`, `ioall.c:230,301`, `qrexec-daemon-common.c:250`) can log a clobbered `errno`.
- Checked `open_logger.c:20-21` (`asprintf` with `(int)command->service_descriptor_len`): `parse_qubes_rpc_command` (`libqrexec/exec.c:595`) caps `service_descriptor_len <= MAX_SERVICE_NAME_LEN` (`65000`), so casting `size_t` to `int` cannot overflow or become negative; `%.*s` safely stops at any embedded NUL (e.g., after `/dev/tcp` in-place mutation in `exec.c:864`). Both callers (`agent/qrexec-agent-data.c:176,308`) check `cmd->service_descriptor != NULL`, which guarantees `cmd->source_domain != NULL` (`exec.c:628-635`). Clean.
- Checked `private.h:1-7`: prototype of `qubes_toml_config_parse` matches `libqrexec/toml.c:174-175` and `libqrexec/exec.c:471-474` in both types and parameter ordering (`exit_on_stdout_eof` = `exit_on_service_eof`, `exit_on_stdin_eof` = `exit_on_client_eof`) with hidden visibility. Clean.

## b. Shared memory & double-fetch
- Checked all 4 files: none directly accesses Xen grant rings, X11 SHM, QubesDB, or XenStore shared memory. `max_data_chunk_size` takes a by-value `int`; `qrexec_logv` and `open_logger` read only local process memory already copied from vchan by callers. Clean.

## c. Path, filename & filesystem safety
- Checked `open_logger.c:31`: invokes `execvp("logger", buf)` without an absolute path. In `qrexec-agent`, `PATH` is systemd's root service `PATH` in the target VM; in `qrexec-fork-server`, `PATH` belongs to the logged-in user in the target VM. Neither is controllable by a remote peer qube across a trust boundary. No temp files or filesystem opens in this chunk. Clean.
- Checked `log.c`: writes to `stderr` (opened by `qrexec-daemon.c:374` at `/var/log/qubes/qrexec.<vm>.log` with `umask(0007)` and `0660`, using trusted `remote_domain_name` from `qubesd`). No path traversal or symlink following in this chunk. Clean.

## d. Protocol framing & escaping
- Checked `log.c:54-73` (`qrexec_logv`) against `QSB-087` (log injection of terminal control codes): `qrexec_logv` does not strip control characters itself, so we audited all `%s`/`%.*s` `LOG`/`LOGE`/`PERROR` call sites across `daemon/`, `agent/`, and `libqrexec/`. Every guest-originated string (`service_name`, `target_domain`, `source_domain`, `request_id.ident`) is sanitized by `daemon/qrexec-daemon.c:sanitize_name` (`[A-Za-z0-9_.-+]` / `[A-Za-z0-9_.-@:]`) or validated by `validate_request_id` (`[0-9A-Za-z_.- ]`) before reaching `LOG(...)`. No unsanitized guest bytes reach `qrexec_logv`. Clean.
- Checked `open_logger.c:20-21`: tag `%.*s-%s` contains only sanitized `service_descriptor` (`[A-Za-z0-9_.-+]`) and `source_domain` (`[A-Za-z0-9_.-@:]`). Verified `util-linux logger` handles up to 65,000-byte `-t` tags without error or option confusion. Clean.

## e. Command & option injection (Shell/C/Python)
- Checked `open_logger.c:14-31`: `buf` is `{"logger", "-t", tag, NULL}` passed directly to `execvp("logger", buf)` without a shell. Because `"-t"` consumes `buf[2]` as its mandatory option-argument and `buf[3]` is `NULL`, even a leading `"-"` in `tag` cannot be parsed as an option to `logger`. Clean.
- No `system()`, `popen()`, or shell execution in this chunk. Clean.

## f. Policy, authorization & state machine
- Checked `libqrexec-utils.h`, `log.c`, `open_logger.c`, `private.h`: no policy evaluation or authorization logic resides in this chunk.
- Checked signal safety of `log.c`: `qrexec_logv` and `log_time` are not async-signal-safe (`localtime_r`, `fprintf`, `vfprintf`, `fflush`), so we audited every `signal()`/`sigaction()` handler in `qubes-core-qrexec` (`qrexec-daemon.c:780`, `qrexec-daemon-common.c:366`, `qrexec-agent.c:764,770`, `qrexec-agent-data.c:63,68`). None invokes logging. Clean.

## g. Network & firewall
- Not applicable to this chunk: `libqrexec-utils.h`, `log.c`, `open_logger.c`, and `private.h` contain no network, routing, conntrack, DNS, or firewall rules. Clean.

## h. Error paths & resource exhaustion
- **LEAD FOUND (`LEAD Q44-G-0038-01`)** at `libqrexec/log.c:54-73` (`qrexec_logv`): `qrexec_logv` unconditionally formats, writes, and `fflush(stderr)`s every log call with zero rate limiting, zero repeated-message suppression, zero file-size cap, and ignores `level` (`__attribute__((unused))`). In dom0, `qrexec-daemon` redirects `stderr` directly to `/var/log/qubes/qrexec.<vm>.log` on dom0's root filesystem (`daemon/qrexec-daemon.c:368-384`) with no `RLIMIT_FSIZE` (`qubes-core-admin/qubes/vm/qubesvm.py:2561-2645`). Any untrusted guest can trigger continuous `LOG(ERROR, ...)` writes without disconnecting on the control vchan (`daemon/qrexec-daemon.c:1422,1436,1439,1514,1519,1560,1565,1291` inside `while (libvchan_data_ready(vchan))` at `:1798`) or with ~13.6x byte amplification on the data vchan to default-allowed dom0 services like `qubes.WindowIconUpdater` (`libqrexec/remote.c:111,125`), exhausting dom0's root disk space and causing persistent cross-boundary DoS for dom0 and all other qubes.
- Minor non-security error-path leaks checked in `open_logger.c:20-28`: on `asprintf` failure (`:20-23`), `pipes[0]` and `pipes[1]` are not closed; on `fork()` failure (`:25-28`), `pipes[0]`, `pipes[1]`, and `buf[2]` are not closed/freed. Both callers (`agent/qrexec-agent-data.c:176,308`) run in short-lived per-request forked children (`handle_just_exec` exits immediately on `< 0`, `handle_new_process_common` exits after one connection), so no persistent FD/memory leak occurs in long-lived `qrexec-agent` or `qrexec-fork-server`.
- Checked FD inheritance in `open_logger.c:10,30,34-36`: `pipe2(pipes, O_CLOEXEC)` sets `O_CLOEXEC` on both ends, child runs `fix_fds(pipes[0], 1, 2)` (dup2s `pipes[0]` to FD 0, closes all FDs >= 3 via `close_range`), and parent closes `pipes[0]` and frees `buf[2]`. Clean.
- Checked `setup_logging` (`log.c:83-97`): fails closed (`errx(QREXEC_EXIT_PROBLEM, ...)`) if FD 0, 1, or 2 is closed, preventing accidental FD-0/1/2 reuse bugs. Clean.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-087` (2022): `MSG_DATA_STDERR` from a client qube injected raw bytes into `/var/log/qubes/qrexec.*.log`. The fix added `if (is_service) { LOG(ERROR, "client sent MSG_DATA_STDERR"); continue; }` (`libqrexec/remote.c:110-112`), which stopped raw byte injection but introduced an unthrottled, non-deduplicated `LOG(ERROR, ...)` loop feeding directly into `qrexec_logv` (whereas `MSG_DATA_STDOUT` at `remote.c:79-83` uses `msg_data_warned`).
  - `QSB-089` (2023): memory corruption in service request handling (unrelated to `log.c`/`open_logger.c`).
  - `ADV:25` / `QubesOS/qubes-issues#11331` / `QubesOS/qubes-core-qrexec#256`: `policy_pending[i].params.ident` OOB read logged via `LOG(ERROR, ...)` in `daemon/qrexec-daemon.c:611` (outside this chunk).
  - `ADV:60`: unbounded `xenconsoled` guest console logs filling dom0 root disk (`guest-*.log`, different component/repo; `qrexec.<vm>.log` via `qrexec_logv` is not covered).
  - `ref/tracker/audit/phase1/qrexec.md`: noted deprecated `load_service_config()` invalid `free(user)` (`exec.c:515`, declared in `libqrexec-utils.h:132-134`) and `req.logger_fd = 0` for non-RPC commands (`agent/qrexec-agent-data.c:212,307-308`, outside this chunk). Neither covers `LEAD Q44-G-0038-01`.
