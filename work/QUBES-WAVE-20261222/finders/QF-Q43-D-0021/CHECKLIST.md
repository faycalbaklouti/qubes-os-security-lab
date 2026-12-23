# Bug-Class Sweep Checklist — Chunk Q43-D-0021

Chunk: `Q43-D-0021` (`r43`, class `R43D`)
File: `qubes-core-qrexec/libqrexec/exec.c:775-950` (176 lines, 2 functions: `find_qrexec_service` 776-929, `exec_wait_for_session` 931-949)
Comparison with `r44`: lines 775-950 are byte-for-byte identical between `r43` and `r44` (only diff in `exec.c` is at line 227 outside this chunk: `_exit(125)` -> `_exit(QREXEC_EXIT_PROBLEM)`).

## a. C memory & integer safety
- Checked `find_qrexec_service` (`exec.c:776-929`):
  - Preconditions (`exec.c:780-781`): `assert(cmd->service_descriptor)` and `assert(path_buffer->buflen > NAME_MAX)`. All callers (`exec.c:682`, `agent/qrexec-agent-data.c:146`, `daemon/qrexec-client.c:327`) pass `char file_path[QUBES_SOCKADDR_UN_MAX_PATH_LEN]` (1024 > 255) and check `cmd->service_descriptor != NULL`.
  - Buffer bounds in `find_file` calls (`exec.c:792-798`): `(size_t)path_buffer->buflen` is positive (> `NAME_MAX`); `find_file` (`exec.c:369,388,412`) rejects `name_length > NAME_MAX`, `path_length + name_length + 1 >= buffer_size`, and `target_len >= buffer_size`, always NUL-terminating `buffer`.
  - `AF_UNIX` connect (`exec.c:817`): `strlen(path_buffer->data)` matches NUL-terminated buffer; `qubes_connect` handles `total_path_length >= sizeof(remote.sun_path)` safely via temporary symlink (`exec.c:311-323`).
  - `buffer_append` (`exec.c:826,889`): `strlen(desc) + 1` is passed as `int`. `desc` (`cmd->command`) is bounded by `MAX_SERVICE_NAME_LEN` (65000) + domain/target tokens (~65 KB total, well below `BUFFER_LIMIT` = 50,000,000 and `INT_MAX`). No integer overflow or truncation.
  - `/dev/tcp` pointer arithmetic (`exec.c:836-885`): `find_file` guarantees `path_buffer->data` is NUL-terminated and either `"/dev/tcp"` or `"/dev/tcp/<nonempty>"`. `address = path_buffer->data + 8` stays in bounds. `strchr(host, '/')` and `strrchr(cmd->arg, '+')` operate on NUL-terminated strings; `*slash = '\0'` and `*port = '\0'` write inside mutable buffers (`path_buffer->data` and heap-allocated `cmd->service_descriptor`).
  - **Defect noted (side effect / mutation)**: `exec.c:864,871` mutates `cmd->arg` (which aliases `cmd->service_descriptor`) in place (`*port = '\0'` and `'+' -> ':'`), truncating `cmd->service_descriptor` and corrupting `cmd->service_descriptor` vs `cmd->service_descriptor_len` (which `open_logger` uses at `libqrexec/open_logger.c:20` with `%.*s` — after mutation a NUL byte sits inside `cmd->service_descriptor` at the port separator, though `asprintf` stops at NUL so it does not OOB-read, only truncates the syslog tag). Also `buffer_append` uses `cmd->command` (not `cmd->service_descriptor`), so the descriptor sent to the TCP service is unaffected.
  - Format strings (`exec.c:801,803,852,861,867,880,902,907,913,921,925`): all format strings are string literals; `%.*s` at `exec.c:921,925` passes `(int)path_buffer->buflen` and NUL-terminated `path_buffer->data` (safe, no OOB read).
  - Uninitialized memory / UAF / double-free: none. `statbuf` is only inspected when `find_file` returns `0`.
- Checked `exec_wait_for_session` (`exec.c:931-949`):
  - `char service_full_path[256]` (`exec.c:938`) passed with `sizeof(service_full_path)` to `find_file` (`exec.c:940-941`) with `statbuf = NULL` and constant `service_name = "qubes.WaitForSession"` (len 20). `find_file` rejects paths `>= 256` bytes and NUL-terminates on success. No overflow.
  - `execl(service_full_path, service_name, NULL)` (`exec.c:948`) properly NULL-terminated. No format string or memory bug.

## b. Shared memory & double-fetch
- Neither `find_qrexec_service` nor `exec_wait_for_session` accesses Xen grant pages, vchan rings, X11 SHM, QubesDB, or XenStore directly.
- Filesystem TOCTOU (`exec.c:792-899`): `find_file` runs `lstat`/`readlink`/`stat`, and `find_qrexec_service` later calls `qubes_connect`, `qubes_tcp_connect`, or `euidaccess` followed by `execve` in the caller. Directories in default `QREXEC_SERVICE_PATH` (`/run/qubes-rpc`, `/usr/local/etc/qubes-rpc`, `/etc/qubes-rpc`) are root-owned (`0755`), so an untrusted peer qube cannot modify them. Not a cross-boundary TOCTOU.

## c. Path, filename & filesystem safety
- `find_qrexec_service` (`exec.c:792-798`): passes `cmd->service_descriptor` and `cmd->service_name` to `find_file`.
  - Upstream sanitization in `daemon/qrexec-daemon.c:861-881` (`sanitize_name`) and `daemon/qrexec-daemon.c:1436-1449` (`validate_service_name`) restricts untrusted guest service strings to `[A-Za-z0-9_.-+]` and rejects leading `+` or empty strings. `/` is replaced by `_`, preventing directory traversal via slash.
  - What about `.` and `..` as service names? `service_name = ".."` or `"."` passes `sanitize_name` and `validate_service_name`, and in `find_file` matches `/run/qubes-rpc/..` (a directory, `S_ISDIR`). In `find_qrexec_service`: `S_ISSOCK` is false, `S_ISLNK` is false, **WAIT**: `euidaccess("/run/qubes-rpc/..", X_OK)` returns `0` because directories have the execute (search) bit set! However, `do_fork_exec` -> `execve` on a directory fails with `EACCES`, and policy rules in `qrexec/policy/parser.py` deny arbitrary service names unless a wildcard `* * ... allow` rule exists (none exists in defaults). Checked and verified no traversal or code execution occurs even if a wildcard policy existed, because `execve` cannot execute a directory and `S_ISSOCK`/`S_ISLNK` are false for directories.
  - Symlink handling (`exec.c:831-896`): `find_file` only leaves `S_ISLNK(statbuf.st_mode)` true when `readlink()` starts with `"/dev/tcp/"` or equals `"/dev/tcp"`. All other symlinks are resolved via `stat()`, so a non-`/dev/tcp` symlink never hits the `S_ISLNK` branch.
  - `exec_wait_for_session` (`exec.c:936-948`): hardcoded `"qubes.WaitForSession"`, `statbuf = NULL` (so `/dev/tcp` symlink magic is disabled in `find_file`), no attacker-controlled path component.

## d. Protocol framing & escaping
- Socket/TCP service descriptor framing (`exec.c:823-827`, `exec.c:886-890`): when `cmd->send_service_descriptor` is true, appends `cmd->command` plus its NUL terminator (`strlen(desc) + 1`) to `stdin_buffer`. In `qrexec-daemon.c`, `cmd->command` is constructed from sanitized `target_service_name`, `source_domain`, and (for dom0) `type` + `target_domain`, with no embedded NULs or spaces inside tokens.
- **`/dev/tcp` host+port argument encoding/parsing (`exec.c:857-875` + `exec.c:723-744`) — LEAD FOUND (`Q43-D-0021-01`)**:
  - When a service symlink points to `/dev/tcp` (no host and no port in the symlink target), `find_qrexec_service` extracts `host` and `port` from `cmd->arg` by splitting at the last `+`, rejecting `'_'` in `host`, translating all remaining `'+'` in `host` to `':'`, and calling `qubes_tcp_connect(host, port)`.
  - `qubes_tcp_connect` (`exec.c:738-743`) passes `host` directly to `getaddrinfo(host, port, &hints, &addrs)` with `AI_NUMERICHOST | AI_NUMERICSERV` (and `AF_INET6` only if `:` or `%` is in `host`, else `AF_UNSPEC`).
  - **Gap**: Unlike `validate_port()` (which strictly rejects leading zeros so `080` cannot bypass `+80` policy rules), `find_qrexec_service` / `qubes_tcp_connect` performs **no canonical IP-address validation** on `host`. Because glibc's `getaddrinfo(..., AI_NUMERICHOST)` uses `inet_aton`-style parsing for IPv4 and accepts non-canonical IPv6 spellings, multiple distinct qrexec service arguments resolve to the exact same IP address:
    - IPv4 octal: `0177.0.0.1+80` -> `127.0.0.1:80`
    - IPv4 hex: `0x7f000001+80`, `0x7f.0.0.1+80` -> `127.0.0.1:80`
    - IPv4 shorthand / decimal integer: `127.1+80`, `2130706433+80`, `0+80` -> `127.0.0.1:80` / `0.0.0.0:80`
    - IPv4-mapped IPv6 / non-compressed IPv6: `++ffff+127.0.0.1+80`, `++ffff+7f00+1+80`, `0+0+0+0+0+0+0+1+80`, `++01+80` -> `::ffff:127.0.0.1:80` / `::1:80`
    - Note that all characters in those payloads (`[0-9a-fA-Fx.+]`) are in `RPCNAME_ALLOWED_CHARSET` and pass `sanitize_name` unchanged.
  - Consequently, any qrexec policy that uses exact-argument `deny` rules before a wildcard `allow` rule for a `/dev/tcp` service (e.g., denying `+127.0.0.1+...` or `+169.254.169.254+...` or `+++1+...` and allowing `*`) can be trivially bypassed by a compromised client qube using an alternative numeric representation of the denied IP address.
  - Also verified `doc/execution.rst:237` vs `exec.c:878-884`: doc claims `/dev/tcp/HOST/PORT` "ignores the service argument", whereas `exec.c:878-884` actually rejects non-empty `cmd->arg` with `return -2` (fail-closed, not a security flaw; matches `qubes.UpdatesProxy` behavior).

## e. Command & option injection (Shell/C/Python)
- `find_qrexec_service`: never invokes a shell or external command; only opens sockets or returns path in `path_buffer` for caller (`exec_qubes_rpc2`).
- `exec_wait_for_session` (`exec.c:947-948`): calls `setenv("QREXEC_REMOTE_DOMAIN", source_domain, 1)` and `execl(service_full_path, service_name, NULL)` directly (no shell).
  - Checked consumers of `QREXEC_REMOTE_DOMAIN` during `exec_wait_for_session`:
    - `qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession` (`r43` dom0 script): quotes `"$QREXEC_REMOTE_DOMAIN"` everywhere (`qrexec_name_sock="/var/run/qubes/qrexec.$QREXEC_REMOTE_DOMAIN"`), and `source_domain` comes from dom0's verified VM name (sanitized / validated against `system_info["domains"]` in `Request.__init__`).
    - `qubes-core-agent-linux/qubes-rpc/qubes.WaitForSession` (`r43` VM script): does not read `QREXEC_REMOTE_DOMAIN` at all.
  - Checked `QREXEC_SERVICE_PATH` (`exec.c:783,932`): read from process environment (`qrexec-agent` / `qrexec-daemon` / `qrexec-client`). `exec_qubes_rpc2` inherits `QREXEC_SERVICE_PATH` from parent env, never from attacker input. No environment smuggling from an untrusted peer qube.

## f. Policy, authorization & state machine
- **Policy bypass via non-canonical IP encoding in `/dev/tcp` (`exec.c:857-875` -> `exec.c:738-743`)**: documented as Lead `Q43-D-0021-01` (see section d above and `FINDINGS.md`).
- **`find_qrexec_service` fallback order (`exec.c:792-798`)**: looks up `cmd->service_descriptor` (`SERVICE+ARG`) first, then falls back to `cmd->service_name` (`SERVICE`). Matches `load_service_config_raw` (`exec.c:462-466`) and documented precedence in `doc/execution.rst:155-158`. Note: if `SERVICE+ARG` exists in `/etc/qubes-rpc` and `SERVICE` exists in `/run/qubes-rpc`, `SERVICE+ARG` wins across all search paths before `SERVICE` is checked (matching `load_service_config_raw`).
- **Executable fallback ignoring socket-only rpc-config options (`exec.c:901-917`)**: logs warnings and clears `exit_on_stdout_eof` / `exit_on_stdin_eof` (preventing assertion failure in `process_io.c:167-170`), safe fail-forward behavior.
- **`dom0 -> dom0` socket/TCP rejection (`exec.c:809-811,832-834,924-928`)**: when `socket_fd == NULL` (only `daemon/qrexec-client.c:338`), rejects socket and `/dev/tcp` services with `-2`.
- **Note on caller outside chunk (`daemon/qrexec-daemon-common.c:407`)**: `wait_for_session_maybe()` forks and calls `exec_wait_for_session(cmd->source_domain)` storing the child PID in `pid`, then erroneously calls `waitpid(local_pid, &status, 0)` where `local_pid` is `0` (global static initialized to 0). In `dom0` when `wait-for-session=1` is set (such as `qubes.WindowIconUpdater`), `waitpid(0, ...)` waits for any process in the same process group (which works only by coincidence if `qubes.WaitForSession` is the sole child, or reaps an unrelated child / leaves a zombie if not). Outside chunk `Q43-D-0021`, noted for completeness only (not an `exec_wait_for_session` defect).

## g. Network & firewall
- `find_qrexec_service` establishes outbound TCP connections from the target VM (typically `127.0.0.1` for `qubes.ConnectTCP` / `qubes.UpdatesProxy`, or arbitrary IP for a `/dev/tcp` symlink service) via `qubes_tcp_connect()`.
- Checked IPv4 vs IPv6 symmetry (`exec.c:857-875`, `exec.c:730-743`):
  - For `/dev/tcp/127.0.0.1` (`qubes.ConnectTCP`): host is fixed by symlink, only `port` comes from `cmd->arg`, and `validate_port()` strictly enforces decimal `1..65535` with no leading zeros or sign. Safe against host redirection or port aliasing.
  - For `/dev/tcp/127.0.0.1/8082` (`qubes.UpdatesProxy`): both host and port come from symlink, non-empty `cmd->arg` is rejected at `exec.c:879-883`. Safe.
  - For `/dev/tcp` (host + port from `cmd->arg`): non-canonical IPv4 and IPv6 addresses (including IPv4-mapped IPv6 `::ffff:x.x.x.x` reaching dual-stack IPv4 listeners) bypass exact-argument string policy rules (Lead `Q43-D-0021-01`). Also note `qubes_tcp_connect` sets `SO_REUSEADDR` on an outbound client socket (`exec.c:760`), which has no security impact.
  - Note: `find_qrexec_service` does not touch `nft`/`iptables`/routing rules.

## h. Error paths & resource exhaustion
- `find_qrexec_service`:
  - Socket FD leak check: if `qubes_connect` fails (`exec.c:817-820`), `close(s)` is called before returning `-2`. If `qubes_tcp_connect` fails (`exec.c:892-894`), `qubes_tcp_connect` already closes `sockfd` and calls `freeaddrinfo(addrs)`. No FD leak inside `find_qrexec_service`.
  - **Order-of-operations quirk (`exec.c:886-894`)**: `buffer_append(stdin_buffer, desc, strlen(desc) + 1)` is called *before* `qubes_tcp_connect(host, port)`. If `qubes_tcp_connect` fails and returns `-1`, `find_qrexec_service` returns `-2` while leaving `desc` allocated in `stdin_buffer` (unlike the `AF_UNIX` branch at `exec.c:817-827`, which connects first and appends only after success). All callers exit immediately on error (`qrexec-agent-data.c` child process, `qrexec-daemon-common.c` child process), so it is not a persistent memory leak across requests, only a minor hygiene inconsistency.
  - Blocking `connect()` (`exec.c:817,892`): in `handle_new_process` / `run_qrexec_to_dom0`, `find_qrexec_service` runs inside a per-connection forked child process (not the main `qrexec-agent` or `qrexec-daemon` event loop), so a slow/hanging TCP `connect()` to a blackholed IP blocks only that connection's child process (bounded by `MAX_FDS` = 256 in `qrexec-agent.c` / `policy_pending` in `qrexec-daemon.c`).
- `exec_wait_for_session`:
  - Runs only in a forked child process (`qrexec-agent.c:575`, `qrexec-daemon-common.c:397`), which immediately calls `_exit(1)` if `exec_wait_for_session` returns.
  - `setenv("QREXEC_REMOTE_DOMAIN", source_domain, 1)` (`exec.c:947`) does not check its return value (could fail only on `ENOMEM` or invalid name, impossible for literal `"QREXEC_REMOTE_DOMAIN"` unless OOM, in which case `QREXEC_REMOTE_DOMAIN` might retain an old value if any; `qrexec-agent` does not have a stale `QREXEC_REMOTE_DOMAIN`, and `qrexec-daemon-common.c:507` already called `set_remote_domain(src_domain_name)` with the same domain).
  - Buffer size `char service_full_path[256]` (`exec.c:938`) is smaller than `QUBES_SOCKADDR_UN_MAX_PATH_LEN` (1024), but default `QREXEC_SERVICE_PATH` entries are <= 24 bytes + 1 + 20 = 45 bytes, well within 256.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038` (qube name handling / policy bypass), `QSB-087` (`MSG_DATA_STDERR` log injection), `QSB-089` (`MSG_TRIGGER_SERVICE3` off-by-one length check in `qrexec-daemon.c`), `QSB-099` (`policy.RegisterArgument` debug leak): none cover `libqrexec/exec.c:find_qrexec_service` or `exec_wait_for_session`.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md:68`) covered a **different** bug in the bash script `qubes-core-admin/qubes-rpc/qubes.ConnectTCP` (`[[ "$PORT" -ge 1 ]]` reading leading-zero ports as octal in dom0) and explicitly noted that C `validate_port()` already rejects leading zeros. It did **not** cover non-canonical IPv4/IPv6 host parsing in `/dev/tcp` symlink services in `find_qrexec_service` / `qubes_tcp_connect`.
  - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` covered `qrexec/policy/admin.py`, `parser.py`, `qrexec-daemon.c`, `qrexec-daemon-common.c` (`#11331`, `#11399`, `#11378`), and dead-code `load_service_config` wrong `free(user)` at `exec.c:515` (outside this chunk). Nothing in `history.tsv` or `ref/tracker/` reports Lead `Q43-D-0021-01`.
  - Tracker CSV `STYLE-PROSE-ISSUES` mentions upstream issue `#11187` ("qrexec refuses `/dev/tcp/host/port` symlink from `/etc/qubes-rpc/service+arg`"), which is the functional bug at `exec.c:878-884` (rejecting `cmd->arg != '\0'` even when the symlink itself was matched by `service+arg`), distinct from the non-canonical IP host policy bypass in Lead `Q43-D-0021-01`.
