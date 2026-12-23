# Bug-Class Sweep Checklist: Q44-G-0156

Files reviewed in full in source order (571 lines, 15 functions, tree `r44`):
- `qubes-core-agent-linux/qubes-rpc/vm-file-editor.c` (lines 1-231; identical to `r43`)
- `qubes-core-agent-linux/qubes-rpc/vm-log.c` (lines 1-319; new in `r44`, absent from `r43`)
- `qubes-core-agent-linux/qubes-rpc/xdg-icon` (lines 1-21; identical to `r43`)

## a. C memory & integer safety
- **`vm-file-editor.c`**:
  - `gettime` (`34-42`): `snprintf(retbuf, sizeof(retbuf), "%lld.%06lld", ...)` into 60-byte static buffer is bounded; unreachable in production builds (`#ifdef DEBUG` at line 178 is disabled; `DEBUG` commented out at line 15 and not defined in `Makefile`/packaging).
  - `get_directory` (`44-81`): `len = strlen("/tmp/-XXXXXX") + strlen(remote_domain) + 1` (line 60); `QREXEC_REMOTE_DOMAIN` is bounded by kernel `ARG_MAX` and dom0 Qubes VM name rules (<= 31 bytes). Checks `malloc` (line 62), exact `snprintf` return length `len - 1` (line 66), and `mkdtemp` NULL return (line 70). `strdup(ret)` at line 74 is unchecked on OOM, safe because `cleanup_file` checks `if (cleanup_dirname)`.
  - `get_filename` (`83-130`): `char buf[DVM_FILENAME_SIZE]` (256 bytes, `dvm2.h:1`); `read_all(0, buf, sizeof(buf))` (line 93, verified in `qubes-linux-utils/qrexec-lib/ioall.c:69-95`) guarantees either all 256 bytes read or exit; `buf[DVM_FILENAME_SIZE-1] = 0` (line 95) guarantees NUL termination; `prefix_len = strlen("view-only-")` (10) < 256; loop index `i <= 255` cannot overflow `int`; `len = strlen(directory) + 1 + i + 1` (line 118) cannot overflow; `malloc` and exact `snprintf` return length checked (lines 120-126). `static char *retname` is called once and freed at `main:229`.
  - `copy_file_by_name` (`132-145`) and `send_file_back` (`147-158`): delegate streaming to `copy_fd_all` (`ioall.c:97-115`), which loops on a 4096-byte buffer handling `EINTR` and partial writes.
  - `main` (`160-231`): `char cmd[512]` formatted with `%d` (`int status`), return value checked `count <= 0 || (size_t)count >= sizeof(cmd)` (lines 210-218). No format string or buffer overflow.
  - **Result**: Clean for cross-boundary memory/integer safety.
- **`vm-log.c`**:
  - `extract_priority` (`69-75`): `int severity = pri % 8; if (severity >= 0 && severity <= 7)` safely bounds-checks indexing into 8-element `SEV2SYSLOG_ARRAY` (lines 36-45) for all `int` values (including `INT_MIN` where `INT_MIN % 8 == 0`).
  - `open_log_backend` (`86-148`): `qdb_read(qdb, "/vm-config/log-backend", NULL)` (line 96) is freed on every return path (lines 106, 112, 128, 137, 146). `ident` passed to `openlog` (line 87) lives on `handle_untrusted`'s stack (line 244) until `close_log_backend` calls `closelog()` (line 184) before returning; no dangling pointer.
  - `write_log` (`157-176`): literal format strings `"%s"`, `"%s <%d> %s\n"`, and `"<%d> %s\n"` prevent format-string vulnerabilities.
  - `sanitize` (`195-241`): `char prio_str[4] = {0}` (line 199); `len_signed = matches[1].rm_eo - matches[1].rm_so` checked `> 0` and `(size_t)len_signed < sizeof(prio_str)` before `strncpy` + NUL termination (lines 212-223). `regfree(&regex)` always called on successful `regcomp`. `qubes_pure_sanitize_string_safe_for_display(untr_msg_in, msg_out, msg_out_size)` (verified in `qubes-linux-utils/qrexec-lib/unicode.c:331-365`) always writes at most `msg_out_size - 1` (4095) bytes plus NUL and does not read past NUL in invalid UTF-8 sequences (`unicode.c:58-106`).
  - `handle_untrusted` (`243-297`): `ident[256]` holds `"qubes.Log(%s)"` where `vm` is <= 31 bytes (`qubes_pure_is_valid_qube_name`); `buffer[MAX_LINE_SIZE + 2]` (4098); `trusted_msg[MAX_LINE_SIZE + 4]` (4100). `sanitize` writes <= 4095 chars + NUL, and `strcat(trusted_msg, "...")` (line 286) appends 3 bytes + NUL (total <= 4099 <= 4100). Minor off-by-one: a 4096-byte line + `\n` (`len == 4097`, `buffer[4096] == '\n'`) skips `truncated = 1` at line 262, strips `\n` to 4096 bytes, and `sanitize(..., 4096)` silently drops the 4096th byte without `"..."`.
  - **Result**: Clean for C memory/integer safety (non-security off-by-one truncation indicator noted).
- **`xdg-icon`**: Python 3 script; no C memory safety surface.

## b. Shared memory & double-fetch
- **`vm-file-editor.c`**, **`vm-log.c`**, **`xdg-icon`**: No Xen grant rings, vchan ring memory, X11 SHM, or XenStore reads. `vm-log.c:96` reads QubesDB `/vm-config/log-backend` once at startup and closes QubesDB immediately; `/vm-config/*` is written by dom0 (`qubes-core-admin/qubes/ext/vm_config.py`), not peer qubes.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- **`vm-file-editor.c`**:
  - `get_directory` (`44-81`): validates `QREXEC_REMOTE_DOMAIN` is non-NULL, non-empty, contains no `'/'`, and is not `"."` or `".."`; creates `/tmp/<remote_domain>-XXXXXX` via `mkdtemp()` (atomic, mode `0700`).
  - `get_filename` (`83-130`): rejects `'/'` with `errx` (line 111) and allowlists `[0-9a-zA-Z._-+@]` (lines 103-116), replacing other bytes with `'_'`. Empty string, `"."`, and `".."` stay within `directory` and fail atomically on `open(..., O_WRONLY | O_CREAT | O_EXCL, 0600)` in `copy_file_by_name:134` (which prevents symlink following and creates a non-executable regular file).
  - `send_file_back` (`147-158`): `open(filename, O_RDONLY)` has no `O_NOFOLLOW`, but `filename` resides in a private `0700` directory owned by the local VM user (any process able to swap it with a symlink already runs as that user and can overwrite `filename` directly).
  - `main:195`: `open("/tmp/mimeopen.log", O_CREAT | O_APPEND | O_NOFOLLOW, 0666)` uses `O_NOFOLLOW` (prevents symlink attacks), but omits `O_WRONLY`/`O_RDWR`, opening `/tmp/mimeopen.log` read-only (functional bug, already noted in tracker advisory `12-LOW`, no cross-boundary impact).
  - **Result**: Clean for cross-boundary filesystem security.
- **`vm-log.c`**:
  - `open_log_backend:118-137`: `fopen(path, "a")` uses `/vm-config/log-backend` from dom0 QubesDB (trusted admin config; relative paths open relative to `$HOME` — admin footgun, not peer-controlled).
  - **LEAD (`Q44-G-0156-01`)**: `open_log_backend:134` calls `setbuf(f, NULL)` on the shared `O_APPEND` `FILE *`, disabling stdio buffering. Consequently, `write_log:166` (`fprintf(backend.handle.file, "%s <%d> %s\n", vm, prio, msg)`) emits separate `write(2)` syscalls per format component (`vm`, `" <"`, `prio`, `"> "`, `msg`, `"\n"`). `O_APPEND` atomicity applies only to a single `write(2)` syscall, not across 6 calls, enabling a single untrusted sender with two concurrent `qubes.Log` connections to interleave a newline before `write(msg)` and forge column-0 log lines attributed to arbitrary VMs (e.g., `dom0 <6> ...`).
- **`xdg-icon`**:
  - Calls `xdg.IconTheme.getIconPath(sys.argv[1], theme=theme, size=int(sys.argv[2]))` (`14-16`). `pyxdg` returns absolute paths verbatim (`if os.path.isabs(iconname): return iconname`), and resolves relative names strictly via exact `os.listdir` matches in `icondirs` (no `..` traversal). Checked caller `qubes.GetImageRGBA:7-20`: `qubes.GetImageRGBA` already accepts arbitrary readable paths directly when `xdgicon:` is omitted, so `pyxdg`'s absolute-path passthrough does not widen file-read access or enable `-`-option/GraphicsMagick-coder injection (absolute paths always start with `/`).
  - **Result**: Clean.

## d. Protocol framing & escaping
- **`vm-file-editor.c`**: Fixed 256-byte filename header via `read_all` (`93`) followed by raw file stream to EOF (`142`), and edited file stream back to EOF (`154`). Clean.
- **`vm-log.c`**:
  - `sanitize:236-237` uses `qubes_pure_sanitize_string_safe_for_display` to replace `\n`, `\r`, ESC (`0x1b`), all C0/C1 controls, invalid UTF-8, and unsafe Unicode (bidi overrides) with `'_'`, blocking classic newline/terminal-escape log injection.
  - **LEAD (`Q44-G-0156-01`)**: Unbuffered multi-`write(2)` `fprintf` in `BACKEND_FILE` (`open_log_backend:134`, `write_log:166`) breaks line framing across concurrent connections without needing `\n` in `msg`.
  - Minor framing defect (`handle_untrusted:257-279`): `size_t len = strlen(buffer)` stops at embedded NUL bytes; if a >4096-byte line contains `\0`, `len == sizeof(buffer) - 1` is false, bypassing line draining and splitting one input line into multiple log records; if `\0` is at byte 0, `len == 0` hits `continue` without emitting `"OK\n"`, desynchronizing the ACK protocol.
  - Cosmetic: `sanitize` leaves `<NNN>` in `msg_out`, duplicating `<prio>` in `BACKEND_FILE` (`vm <6> <6>msg`).
- **`xdg-icon`**: Caller `qubes.GetImageRGBA:3` uses `read -r filename` (single line); `xdg-icon` prints one resolved path line. Clean.

## e. Command & option injection (Shell/C/Python)
- **`vm-file-editor.c`**:
  - `main:202`: `execl("/usr/bin/qubes-open", "qubes-open", filename, (char*)NULL)` executes without a shell; `filename` always begins with `/tmp/<remote_domain>-XXXXXX/`, preventing leading-`-` option injection into `qubes-open` or `xdg-open`. Checked `qubes-open:25` (`pidwait -A -f "$1"`): `get_filename`'s allowlist excludes POSIX ERE alternation/grouping (`|()*?[]^$\`) and the `mkdtemp` prefix anchors matching strictly to `/tmp/<remote_domain>-XXXXXX/...`.
  - `main:210-219`: `system(cmd)` formats only numeric `int status` (`%d`) with absolute binary path (`/usr/bin/zenity`, or `/usr/bin/kdialog` under unused `USE_KDIALOG`, which has a non-security `> /def/null` typo at line 211).
- **`vm-log.c`**: No shell, `exec*`, `system`, or `popen` calls.
- **`xdg-icon`**: No shell/subprocess calls; indexes `sys.argv[1]`/`sys.argv[2]` directly without option parsing.
- **Result**: Clean.

## f. Policy, authorization & state machine
- **`vm-file-editor.c` (`qubes.OpenInVM`)**: `90-default.policy:48-49` allows `@anyvm -> @dispvm` and asks `@anyvm -> @anyvm`. `view-only` is enforced on the calling side (`qopen-in-vm.c:113-119` discards returned bytes to `/dev/null`). Clean.
- **`vm-log.c` (`qubes.Log`)**: No default allow policy in `90-default.policy` (requires admin policy for a log VM). `main:310-314` validates `QREXEC_REMOTE_DOMAIN` via `qubes_pure_is_valid_qube_name`.
  - **LEAD (`Q44-G-0156-02`)**: `extract_priority:69-75` and `write_log:161` accept untrusted severity `0` (`LOG_EMERG`, via `<0>`, `<8>`, ...) from peer stdin and pass it to `syslog(LOG_EMERG, "%s", msg)` (with `openlog(..., LOG_PID | LOG_CONS, LOG_USER)` at `open_log_backend:87`). Under default `systemd-journald` (`ForwardToWall=yes`), `LOG_EMERG` broadcasts untrusted peer messages via `wall` to every terminal in the log VM (and `LOG_CONS` allows fallback writes to `/dev/console`).
- **`xdg-icon` (`qubes.GetImageRGBA`)**: `90-default.policy:41-42` allows `@anyvm -> @dispvm` and asks `@anyvm -> @anyvm`. Clean.

## g. Network & firewall
- Not applicable to any of the three files in chunk `Q44-G-0156` (no networking, routing, nftables, DNS, or proxy logic).
- **Result**: Clean (not applicable).

## h. Error paths & resource exhaustion
- **`vm-file-editor.c`**:
  - Minor non-security error-path defects: `atexit(cleanup_file)` is registered only in `copy_file_by_name:141` after `get_directory:70` (`mkdtemp`), so early failures leak an empty `/tmp/<remote_domain>-XXXXXX` directory (under defaults, DispVM shuts down on exit and AppVM requires per-call `ask`); fork child calls `err(1, ...)` instead of `_exit(1)` at lines 189/191/193 (would invoke `atexit(cleanup_file)` on local `/dev/null` error); unchecked `dup2`/`waitpid`/`close`; `/tmp/mimeopen.log` opened read-only at line 195.
  - Unbounded `copy_fd_all(fd, 0)` stops on `ENOSPC` and unlinks the temp file on exit via `atexit`.
- **`vm-log.c`**:
  - **LEAD (`Q44-G-0156-03`)**: `handle_untrusted:255-294` loops indefinitely with no rate limit, byte/line quota, or per-VM cap, allowing a single permitted untrusted qube to fill the log VM's disk (`BACKEND_FILE`) or trigger `systemd-journald` rate-limit suppression / rotation (`BACKEND_SYSLOG`) that drops logs from other qubes. Moreover, `write_log:166-175` ignores `fprintf()` errors (`ENOSPC`/`EIO`) and `handle_untrusted:292` replies `"OK\n"` unconditionally, silently losing logs. `sanitize:207` also runs `regcomp`/`regfree` on every line.
- **`xdg-icon`**: Minor non-security bug: `os.listdir("/usr/share/icons")` (line 7) raises unhandled `FileNotFoundError` if `/usr/share/icons` is absent.

## i. Historical QSB & duplicate check
Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
- `QSB-009` (`qubes.OpenInVM` uninitialized stack buffer leak) and `QSB-119` (`qvm-open-in-vm` `gui_nonfatal` format string): both were in `qopen-in-vm.c` (sender side), not `vm-file-editor.c`; both fixed in `r44`.
- `QubesOS/qubes-issues#11364` / `QubesOS/qubes-core-agent-windows#21`: Windows QWT `vm-file-editor` running `.bat` files; does not apply to Linux `vm-file-editor.c`.
- `ADV:12-LOW` (`tracker/advisories/02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md:60`): already documents `vm-file-editor` opening `/tmp/mimeopen.log` read-only as a non-cross-boundary bug.
- `AUDIT:exp-u36-2026-12-14` (`tracker/docs/audits/exp-u36-2026-12-14.md` and `tracker/proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/README.md`): previously tested `vm-log.c` (tracker-only Finding 6, not filed upstream, unfixed in `r44`):
  - Observed concurrent line mixing and `unprefixed=1` in `file://` mode, but explicitly noted "the split remains unexplained" and concluded "no line started with a false sender name". **LEAD Q44-G-0156-01** identifies the exact root cause (`setbuf(f, NULL)` + 6-`write(2)` `fprintf`) and demonstrates single-sender column-0 VM attribution forgery.
  - Observed `LOG_EMERG` (`<0>`) terminal wall output and priority-0 storage (**LEAD Q44-G-0156-02**, previously tracked only internally, unfixed upstream).
  - Observed 603 MB/25s file growth, silent `"OK"` on `ENOSPC`, and journald suppression (**LEAD Q44-G-0156-03**, previously tracked only internally, unfixed upstream).
