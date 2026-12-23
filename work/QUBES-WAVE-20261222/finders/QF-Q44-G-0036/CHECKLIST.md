# Bug-Class Checklist - Chunk Q44-G-0036

Target: `qubes-core-qrexec/libqrexec/exec.c:775-950` (tree `r44`; identical in `r43`)
Functions audited:
- `find_qrexec_service` (`exec.c:776-929`)
- `exec_wait_for_session` (`exec.c:931-949`)

## a. C memory & integer safety
- **Checked:**
  - Buffer bounds and integer signedness in `find_qrexec_service` (`exec.c:780-781`, `792-798`): `assert(path_buffer->buflen > NAME_MAX)` guarantees positive `buflen > 255` before casting `(size_t)path_buffer->buflen`; all callers pass `QUBES_SOCKADDR_UN_MAX_PATH_LEN` (`1024`). `find_file` (`exec.c:356-451`) checks `name_length > NAME_MAX` and `path_length + name_length + 1 >= buffer_size`, and for `/dev/tcp` symlinks checks `target_len >= buffer_size`, always NUL-terminating `path_buffer->data`.
  - `qubes_connect` call (`exec.c:817`): `strlen(path_buffer->data)` operates on NUL-terminated output of `find_file`; `qubes_connect` (`exec.c:302-338`) handles `total_path_length >= sizeof remote.sun_path` safely via `mkdtemp` + symlink.
  - `buffer_append` calls (`exec.c:826`, `889`): implicit `size_t` -> `int` conversion on `strlen(desc) + 1`. Upstream bounds (`MAX_SERVICE_NAME_LEN = 65000` in `qrexec-daemon.c:1371,1385` and `exec.c:595`; `MAX_QREXEC_CMD_LEN = 65535` in `qrexec-daemon-common.c:115`) keep `strlen(desc) + 1` far below `INT_MAX` and `BUFFER_LIMIT` (`50000000`, `buffer.c:30`). `socket_fd == NULL` callers (`qrexec-client.c:338`) exit via `goto bad_socket_service` (`exec.c:809,832`) before reaching `buffer_append(stdin_buffer, ...)`.
  - `/dev/tcp` pointer arithmetic (`exec.c:836-877`): `find_file` (`exec.c:409-424`) guarantees `S_ISLNK` is preserved only for exact `"/dev/tcp"` (`target_len == 8`, `*address == '\0'`) or `"/dev/tcp/<nonempty>"` (`target_len >= 10`, `*address == '/'`). `strchr(host, '/')` and `*slash = '\0'; port = slash + 1;` stay strictly within `path_buffer->data`. When parsing `cmd->arg` (`exec.c:858-873`), `cmd->arg` is verified non-NULL and non-empty (`exec.c:851`), points into heap-allocated `cmd->service_descriptor` (`exec.c:623`), `strrchr(cmd->arg, '+')` is checked for `NULL`, `*port = '\0'` writes within bounds, `for (char *p = host; p < port; ++p)` stays strictly before `port`, and `port++` points at most to the existing NUL terminator (rejected by `validate_port` at `exec.c:705-720`).
  - `exec_wait_for_session` stack buffer (`exec.c:938-941`): `char service_full_path[256]` is passed with `sizeof(service_full_path)` to `find_file`, which checks `path_length + 20 + 1 >= 256` before writing.
  - Format strings: every `LOG(...)` and `PERROR(...)` call (`exec.c:801,803,814,818,852,861,867,880,902,907,913,921,925,943`) uses a compile-time literal format string; `%.*s` at `exec.c:921,925` is bounded by `path_buffer->buflen` and stops at NUL.
  - Use-after-free / double-free / uninitialized data: none.
- **Found:** No security defects. Non-security nits: (1) `exec.c:864,871` mutates `cmd->arg` (aliasing `cmd->service_descriptor`) in place without updating `cmd->service_descriptor_len`; downstream `open_logger` (`open_logger.c:20-21`) uses `%.*s` which stops safely at the inserted NUL (no OOB read, only drops the port from syslog tags on bare `/dev/tcp` services); (2) `exec.c:844` writes `*slash = '\0'` before `exec.c:880` logs `path_buffer->data`, truncating `/port` in that error log.

## b. Shared memory & double-fetch
- **Checked:** `exec.c:776-949` and callees (`find_file`, `qubes_connect`, `qubes_tcp_connect`, `buffer_append`).
- **Found:** Clean. Neither function reads vchan rings, Xen grant memory, X11 SHM, QubesDB, or XenStore; all inputs are local memory already copied by callers. Service lookup directories (`/run/qubes-rpc`, `/usr/local/etc/qubes-rpc`, `/etc/qubes-rpc`) are root-owned in the target domain, so remote untrusted qubes cannot race `lstat`/`stat`/`readlink` against `connect`/`euidaccess`/`execve`/`execl`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `find_qrexec_service` (`exec.c:792-798`, `899`): passes `cmd->service_descriptor` and `cmd->service_name` to `find_file`.
  - Upstream validation in `qrexec-daemon.c:861-879,1432-1444`: `sanitize_name(untrusted_service_name, "+")` maps every byte outside `[A-Za-z0-9._-+]` to `'_'`, so `'/'` cannot reach `find_file` from an untrusted qube. `qrexec/policy/parser.py:132-198` also restricts policy service/argument names to `RPCNAME_ALLOWED_CHARSET`.
  - Dotted names (`.` / `..`): no default Qubes policy allows wildcard `*` service names (`qubes-core-admin/qubes-rpc-policy/90-default.policy` and all shipped policies match explicit service names). Even under a hypothetical custom wildcard rule, `/etc/qubes-rpc/..` resolves to a directory; `euidaccess(path_buffer->data, X_OK)` at `exec.c:899` succeeds on directories (missing `S_ISREG(statbuf.st_mode)` check), causing `do_fork_exec` to spawn a child whose `execve` fails with `EACCES` and exits `QREXEC_EXIT_PROBLEM` (`125`), failing closed identically.
  - `exec_wait_for_session` (`exec.c:936-941`): hardcoded filename `"qubes.WaitForSession"` with `statbuf == NULL` (resolves symlinks via `stat`, skips `/dev/tcp` special case).
- **Found:** Clean (missing `S_ISREG` check at `exec.c:899` is only a minor non-security nit; kernel `execve` rejects non-regular files fail-closed).

## d. Protocol framing & escaping
- **Checked:**
  - Socket and TCP service descriptor framing (`exec.c:823-827`, `886-890`): prepends `cmd->command` + trailing NUL (`strlen(desc) + 1`) to `stdin_buffer` when `cmd->send_service_descriptor` is true.
  - Embedded NULs and whitespace injection: `qrexec-daemon.c:1513-1522,1552-1561` rejects embedded NULs, and `sanitize_name` replaces whitespace/control bytes with `'_'`; `source_domain` and `requested_target` come from trusted dom0 VM metadata and policy engine. Thus a calling qube cannot forge extra tokens or split the NUL-terminated header read by `qubesd.sock`, `icon-receiver.sock`, or `policy-agent.sock`.
  - `/dev/tcp` IPv6 `+` -> `:` translation (`exec.c:864-872`): modifies `cmd->service_descriptor` (via `cmd->arg`), NOT `cmd->command`, so the original descriptor in `cmd->command` is preserved if `send_service_descriptor` is true.
  - Log injection (QSB-087 check): `LOG(...)` calls at `exec.c:801,803,861,867,880` only print `cmd->service_descriptor`/`cmd->arg`, which dom0 `sanitize_name` restricts to `[A-Za-z0-9._-+]`, preventing terminal escape/newline injection.
- **Found:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `find_qrexec_service` (`exec.c:776-929`): does not spawn shells or processes; `QREXEC_SERVICE_PATH` (`exec.c:783`) comes from the local trusted process environment (`qrexec-daemon`, `qrexec-agent`, `qrexec-client`), not from untrusted peers.
  - `exec_wait_for_session` (`exec.c:931-949`): uses `execl(service_full_path, service_name, NULL)` directly with fixed `argv[0] = "qubes.WaitForSession"` and no shell. Sets `QREXEC_REMOTE_DOMAIN` via `setenv("QREXEC_REMOTE_DOMAIN", source_domain, 1)` where `source_domain` is dom0-trusted (`remote_domain_name` or verified RemoteVM name).
  - Inherited environment: unlike `exec_qubes_rpc2`, `exec_wait_for_session` does not strip `QREXEC_*` variables (e.g. `QREXEC_SERVICE_ARGUMENT`), which in a nested dom0->dom0 `qrexec-client` invocation could cause `qubes.WaitForSession` to exit without waiting; unreachable across trust boundaries, and `qubes-rpc-config/README` explicitly states `wait-for-session` is not a security control.
- **Found:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - Default `/dev/tcp` services across `r44`: only `qubes.UpdatesProxy -> /dev/tcp/127.0.0.1/8082` (host and port fixed; `exec.c:879-883` rejects any non-empty `cmd->arg`) and `qubes.ConnectTCP -> /dev/tcp/127.0.0.1` (host fixed; `qubes_tcp_connect` -> `validate_port` enforces canonical decimal `1..65535`; denied by default in `90-default.policy:22`). No bare `/dev/tcp` symlink ships in Qubes OS defaults.
  - Non-default bare `/dev/tcp` symlinks (`exec.c:856-873` -> `qubes_tcp_connect` `exec.c:723-774`, outside chunk): `getaddrinfo(..., AI_NUMERICHOST)` with `AF_UNSPEC` accepts glibc `inet_aton` forms (`127.1`, `0177.0.0.1`, `0x7f000001`, `2130706433`) and IPv4-mapped IPv6 (`::ffff:127.0.0.1`), which would bypass a hypothetical string-match denylist rule if an admin created a bare `/dev/tcp` service and wrote a denylist policy. Not reachable under Qubes OS defaults (no bare `/dev/tcp` service exists and Qubes policy is default-deny allowlist).
  - Executable service flag reset (`exec.c:901-918`): clears `cmd->exit_on_stdout_eof` and `cmd->exit_on_stdin_eof` so `qrexec_process_io` (`process_io.c:164-167`) cannot trip `assert(local_pid == 0)`.
  - `dom0 -> dom0` (`socket_fd == NULL`, `exec.c:809,832,924-928`): cleanly rejects socket and `/dev/tcp` services with `-2`.
  - `wait_for_session_maybe` state machine (`qrexec-agent.c:552-592,824-839`, `qrexec-daemon-common.c:372-414`): `exec_wait_for_session` runs in a forked child and exits cleanly on failure; per-VM `qrexec-daemon` caps concurrent calls via `MAX_CLIENTS = 256`.
- **Found:** Clean.

## g. Network & firewall
- **Checked:**
  - `find_qrexec_service` TCP service paths (`exec.c:831-897`) for `qubes.UpdatesProxy` (`TemplateVM -> sys-net`/`sys-whonix`) and `qubes.ConnectTCP`.
  - `qubes.UpdatesProxy` symlink `/dev/tcp/127.0.0.1/8082` sets `port != NULL`; any non-empty argument (including >255-byte args that fall back from `service_descriptor` to `service_name`) is rejected at `exec.c:879-883`. A TemplateVM cannot redirect `qubes.UpdatesProxy` to another host or port.
  - `qubes_tcp_connect` always sets `AI_NUMERICHOST | AI_NUMERICSERV`, preventing DNS leaks/resolution; `exec.c:866` rejects `'_'` in host arguments.
  - No nftables/routing rules exist in this chunk.
- **Found:** Clean.

## h. Error paths & resource exhaustion
- **Checked:**
  - `find_qrexec_service`: closes `s` if `qubes_connect` fails (`exec.c:817-820`); `qubes_tcp_connect` closes `sockfd` and calls `freeaddrinfo(addrs)` on connect error (`exec.c:752-763`); `find_file` frees its temporary `buf` via `goto done` on all exit paths (`exec.c:448`).
  - Minor ordering nit (`exec.c:886-895`): `buffer_append(stdin_buffer, ...)` executes before `qubes_tcp_connect(host, port)`, leaving `stdin_buffer` populated if `qubes_tcp_connect` returns `-1`; all callers (`run_qrexec_to_dom0`, `handle_new_process_common`, `handle_just_exec`, `qrexec-client -l`) immediately exit the child process on `-2` without reusing `stdin_buffer`.
  - Blocking `connect()` runs inside per-connection forked child processes (`handle_execute_service_child` in dom0, `handle_new_process` in target VM), never blocking the main `qrexec-daemon` or `qrexec-agent` event loops; default services connect only to local Unix sockets or `127.0.0.1`.
  - `exec_wait_for_session`: `find_file` `< 0` returns `-1` (caller `_exit(1)`); `setenv` return value (`exec.c:947`) is unchecked (minor nit, no cross-boundary impact); `execl` error returns `-1` (caller `_exit(1)`).
- **Found:** Clean.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/qsb-087-2022.txt`, `qsb-089-2023.txt`, `/srv/lanes/qubeswave/ref/tracker/`, and `r43` vs `r44` diff (`diff -u` on `libqrexec/exec.c` shows only line 227 changed in `fix_fds`; lines 775-950 are identical between `r43` and `r44`).
- **Historical QSBs reviewed for sibling variants:**
  - `QSB-038` (2018, qube name handling): `source_domain` in `exec_wait_for_session` and `cmd->command` is dom0-trusted.
  - `QSB-087` (2022, unsanitized data into log output via `MSG_DATA_STDERR`): checked all `LOG(...)` calls in `exec.c:776-949`; only sanitized `[A-Za-z0-9._-+]` descriptors/args and local paths are logged.
  - `QSB-089` (2023, zero-length `MSG_TRIGGER_SERVICE3` off-by-one OOB write): checked zero-length strings and pointer arithmetic (`*address`, `*cmd->arg`, `strrchr`, `service_full_path[256]`) in `exec.c:776-949`; no sibling off-by-one defects.
  - Prior tracker items (`QubesOS/qubes-issues#11377`, `#11378`, `#11399`, `#11331`, `ADV:16-LOW-qrexec-policy-and-daemon-robustness`) target `qrexec-daemon.c`, `qrexec-agent.c`, and `qrexec/policy/*`, not `exec.c:775-950`.
- **Found:** No regressions or sibling variants.
