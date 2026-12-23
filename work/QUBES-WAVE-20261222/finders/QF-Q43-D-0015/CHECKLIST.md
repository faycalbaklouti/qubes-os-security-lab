# Bug-Class Sweep Checklist: Q43-D-0015

Chunk: `Q43-D-0015` | Tree: `r43` | Class: `R43D`
Files:
- `qubes-core-qrexec/agent/qrexec-agent.h:1-60`
- `qubes-core-qrexec/agent/qrexec-fork-server.c:1-157`

## a. C memory & integer safety
- Checked `struct qrexec_cmd_info` (`qrexec-agent.h:52-58`): four 32-bit members (`int type`, `int connect_domain`, `int connect_port`, `unsigned int cmdline_len`) followed by flexible array `char cmdline[]`. Total size is 16 bytes with no struct padding; `qrexec-agent.c:499` zeroes `info` with `memset` before writing. No uninitialized stack leak across processes or domains.
- Checked `handle_single_command` (`qrexec-fork-server.c:69-105`):
  - `cmdline_len` is `unsigned int` and checked against `> (unsigned int)INT_MAX` (`:71`) and `< 1` (`:75`) before `malloc(cmdline_len)` (`:79`), `read_all(fd, cmdline, cmdline_len)` (`:84`, taking `int size`), and `cmdline[cmdline_len - 1]` (`:87`). No zero-size allocation, signedness wrap, or `len - 1` underflow.
  - Trailing NUL is enforced (`:87`) before `strlen(cmdline) != cmdline_len - 1` (`:91`), rejecting truncated or embedded-NUL payloads.
  - Both `cmd` (`:102`) and `cmdline` (`:104`) are freed on every exit path; `free(NULL)` is safe when `malloc` fails at `:80`.
- Checked format strings: `QREXEC_FORK_SERVER_SOCKET` (`qrexec-agent.h:28`) is a compile-time literal; all `LOG`, `PERROR`, `asprintf`, and `fprintf` calls in `qrexec-fork-server.c:59,65,72,76,81,88,92,120,121,125,133` use constant literal format strings.
- Checked `asprintf(&socket_path, QREXEC_FORK_SERVER_SOCKET, getenv("USER"))` (`qrexec-fork-server.c:120`): if `USER` is unset (`NULL`), passing `NULL` to `%s` is ISO C undefined behavior (glibc prints `"(null)"`). Local-only startup input (desktop session sets `USER`), not cross-boundary triggerable.
- Checked `basename(shell)` (`qrexec-fork-server.c:58`): compiled with `-D_GNU_SOURCE` (`agent/Makefile:11`) and `<string.h>` (not `<libgen.h>`), so GNU non-modifying `basename` is used safely on the `getenv("SHELL")` string.
- Checked partial reads (`qrexec-fork-server.c:84,149`): both use `read_all()` (`libqrexec/ioall.c:69-95`), which loops over partial reads and `EINTR`, switches to blocking mode after the first byte, and returns `0` on EOF or error.
- Result: Clean for cross-boundary security defects.

## b. Shared memory & double-fetch
- Checked all code in `qrexec-agent.h:1-60` and `qrexec-fork-server.c:1-157`: neither file maps Xen grant pages, shared memory, QubesDB, or XenStore keys directly.
- The parent `qrexec-fork-server` only reads a copied byte stream over a local `AF_UNIX` stream socket from `qrexec-agent`; data vchan interaction happens inside the forked `handle_new_process` child in `qrexec-agent-data.c` and `libqrexec`.
- Checked `cmdline` ownership across `fork()` in `handle_single_command` (`qrexec-fork-server.c:79-104`): `cmdline` is completely read and validated before `parse_qubes_rpc_command` (`:96`) and `handle_new_process` (`:100`), so no TOCTOU/double-fetch occurs.
- Result: Clean.

## c. Path, filename & filesystem safety
- Checked `QREXEC_FORK_SERVER_SOCKET` (`qrexec-agent.h:28`) and `main()` (`qrexec-fork-server.c:116-129,155`):
  - `qrexec-fork-server` runs unprivileged as the VM desktop user (launched via `/etc/xdg/autostart/qubes-qrexec-fork-server.desktop`) and binds `/var/run/qubes/qrexec-server.<user>.sock` via `get_server_socket()` (`libqrexec/unix-server.c:30-56`).
  - `get_server_socket()` calls `unlink(socket_address)` before `bind()` (unlink does not follow a final symlink) and NUL-terminates `sockname.sun_path` at `sizeof(sun_path) - 1`.
  - `/run/qubes` is `0775 root:qubes` (`qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh:22-24`). No cross-qube attacker can write to `/run/qubes` or influence `argv[1]` / `USER`. (Intra-VM `user -> root` via `/run/qubes/qrexec-server.root.sock` is outside the Qubes VM isolation boundary and would involve `try_fork_server` in `qrexec-agent.c:465-516`, outside this chunk.)
  - `unlink(socket_path)` at `qrexec-fork-server.c:155` only runs when the accept loop exits; stale-socket cleanup on `fork()` failure (`:132`) or dual-instance startup is a local lifecycle quirk only.
- Checked `do_exec` (`qrexec-fork-server.c:48-51`): passes `prog` (resolved and checked for `X_OK` by `find_qrexec_service()` in `libqrexec/exec.c:760-927` from `QREXEC_SERVICE_PATH` using policy-restricted `RPCNAME_ALLOWED_CHARSET` with no `/`) straight to `exec_qubes_rpc2()`, which verifies `program[0] == '/'` (`libqrexec/exec.c:120`).
- Result: Clean.

## d. Protocol framing & escaping
- Checked Unix socket framing between `qrexec-agent.c:499-511` (`try_fork_server`) and `qrexec-fork-server.c:69-105,149-151`:
  - Fixed 16-byte `struct qrexec_cmd_info` header followed by exact `info.cmdline_len` bytes including trailing NUL.
  - `handle_single_command` rejects `cmdline_len < 1`, `cmdline_len > INT_MAX`, short reads, missing trailing NUL (`:87`), and embedded NULs (`:91`).
  - `qrexec-agent.c:474` and `qrexec-daemon.c:574` bound total payload to `MAX_QREXEC_CMD_LEN` (65535), and `qrexec-agent.c:506` sends `colon + 1` verbatim, so `parse_qubes_rpc_command(cmdline, false)` in `qrexec-fork-server.c:96` parses the exact same RPC command as `qrexec-agent.c:613`.
- Checked log output in `qrexec-fork-server.c`: no attacker-controlled string is logged anywhere in the file (only integer lengths `%u` and compile-time literal strings).
- Result: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked `do_exec` (`qrexec-fork-server.c:40-61`):
  - For every cross-qube RPC call, dom0's `qrexec-policy-exec` (`qrexec_policy_exec.py:299-308`) constructs `"{user}:QUBESRPC {service_and_arg} {source}"` after validating `service_and_arg` against `RPCNAME_ALLOWED_CHARSET` (`[A-Za-z0-9+-._]`, `qrexec/__init__.py:47-49`).
  - `parse_qubes_rpc_command(cmdline, false)` sets `cmd->service_descriptor != NULL`, so `handle_just_exec` / `execute_parsed_qubes_rpc_command` always pass `prog != NULL` to `do_exec`.
  - `do_exec` line 48-51 calls `exec_qubes_rpc2(prog, cmd, environ, false)` with `use_shell = false`, which strips all `QREXEC*` env vars except `QREXEC_SERVICE_PATH` and `QREXEC_AGENT_PID` (`libqrexec/exec.c:52-58,98-102`) and runs direct `execve(program, argv, buf)` without invoking any shell (`libqrexec/exec.c:130-160`).
  - The `execl(shell, basename(shell), "-c", cmd, NULL)` branch (`qrexec-fork-server.c:54-58`) is reachable only when `prog == NULL` (dom0-originated legacy non-`QUBESRPC` shell commands such as `qvm-run`, never peer-qube RPC calls).
  - `qrexec-fork-server` never mutates its parent `environ`; `prepare_child_env()` sets `QREXEC_AGENT_PID` only in the forked per-connection child (`qrexec-agent-data.c:74-86,240`).
- Result: Clean.

## f. Policy, authorization & state machine
- Checked fork-server eligibility handoff between `qrexec-agent.c:613-700` and `qrexec-fork-server.c:96-102`:
  - `qrexec-fork-server` intentionally does not reload `/etc/qubes/rpc-config/*` (`qrexec_cmd_use_fork_server()` comment in `libqrexec/libqrexec-utils.h:460-467`).
  - `qrexec-agent.c:619-626,687` loads service config via `load_service_config_v2(cmd)` first, handles `wait-for-session`, applies `force-user` to `cmd->username` before connecting to `qrexec-server.<username>.sock`, and disables fork-server forwarding whenever `nogui`, `skip-service-descriptor`, `exit-on-client-eof`, or `exit-on-service-eof` is set (`libqrexec/exec.c:477-482`).
  - `qrexec-agent.c:663-684` handles `MSG_SERVICE_CONNECT` before `try_fork_server`, so only `MSG_EXEC_CMDLINE` and `MSG_JUST_EXEC` reach `qrexec-fork-server`.
  - Checked signal state: `main()` sets `SIGCHLD` and `SIGPIPE` to `SIG_IGN` (`qrexec-fork-server.c:140-141`); `prepare_child_env()` installs `sigchld_handler`/`sigusr1_handler` in the data-handler child (`qrexec-agent-data.c:77-82`); `do_exec` restores `SIGCHLD` and `SIGPIPE` to `SIG_DFL` (`qrexec-fork-server.c:44-45`).
  - Checked deployment scope: `qubes-vmm-xen-stubdom-linux/rootfs/gen:90` installs `/bin/qrexec-fork-server`, but `rootfs/init` never starts it (`rootfs/init:24-30` only starts `qrexec-agent`). `qrexec-fork-server` does not run in dom0.
- Result: Clean.

## g. Network & firewall
- Checked `qrexec-agent.h:1-60` and `qrexec-fork-server.c:1-157`: no network sockets, packet processing, nftables/iptables rules, DNS, or proxy logic exist in this chunk. Only local `AF_UNIX` `SOCK_STREAM` IPC is used.
- Result: Clean (not applicable).

## h. Error paths & resource exhaustion
- Checked memory and FD cleanup in `handle_single_command` (`qrexec-fork-server.c:69-105`) and `main` (`qrexec-fork-server.c:144-156`):
  - Parent `qrexec-fork-server` allocates `cmdline` per request and frees both `cmd` and `cmdline` on every path (`:102-104`), and closes `fd` on every loop iteration (`:152`).
  - If `handle_new_process()` fails (`fork()` returns `-1`), `main()` closes `fd`, causing `qrexec-agent` to receive EOF on `child_socket`, call `handle_terminated_fork_client()` -> `release_connection()` (`qrexec-agent.c:981-989`), and send `MSG_CONNECTION_TERMINATED` to dom0 without leaking slots.
  - Non-exec `handle_new_process` child intentionally keeps `fd` open until exit (so `qrexec-agent` detects completion) and inherits listening socket `s` (`SOCK_CLOEXEC` closes `s` on `execve`, and `fix_fds` closes all FDs >= 3 before `do_exec` and `logger`, so service processes do not inherit `s` or `fd`). Concurrent connections are capped by `MAX_FDS` (256) in `qrexec-agent` and `qrexec-daemon`.
  - `handle_vchan_error` (`qrexec-fork-server.c:63-67`) only runs inside a forked `handle_new_process` child (`qrexec-agent-data.c:246`), so a peer dropping the data vchan cannot terminate the parent `qrexec-fork-server`.
  - Minor local-only defensive gaps (not cross-boundary triggerable): `handle_single_command` accepts up to `INT_MAX` bytes and does not reject `info->type == MSG_SERVICE_CONNECT` before `handle_new_process`'s `assert(type != MSG_SERVICE_CONNECT)` (both filtered by root `qrexec-agent`; socket is owned by `user` with default umask blocking other users); `main()` breaks out of the accept loop on any `fd < 0` (`:147-148`) without retrying `EINTR` (no caught signals are installed, and Linux `unix_accept` does not return `ECONNABORTED`; even if exited, `qrexec-agent` falls back to direct execution).
- Result: Clean for cross-boundary security defects.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038` (2018): `$` shell expansion in qrexec RPC calls; fixed via `RPCNAME_ALLOWED_CHARSET` and no-shell `exec_qubes_rpc2(..., false)` in `qrexec-fork-server.c:50`. No regression or sibling variant in this chunk.
  - `QSB-087` (2022): unsanitized `MSG_DATA_STDERR` log injection into `~/.xsession-errors` / logs; handled in `libqrexec/remote.c` (outside chunk), and `qrexec-fork-server.c` logs no untrusted strings.
  - `QSB-089` (2023): off-by-one NUL-length validation in `qrexec-daemon`; checked sibling NUL validation in `handle_single_command` (`qrexec-fork-server.c:75-94`), which explicitly enforces `cmdline_len >= 1`, `cmdline[cmdline_len - 1] == 0`, and `strlen(cmdline) == cmdline_len - 1`. No sibling variant.
  - Tracker prior checks (`lane-17-obscure-m2-m8-format-signext.md`, `LHF-SWEEP-C-20261217`): confirmed `QREXEC_FORK_SERVER_SOCKET` is a compile-time literal and noted `getenv("USER")` at line 120 as local-only flawfinder notice.
- Checked `r43` vs `r44` delta:
  - `qubes-core-qrexec/agent/qrexec-agent.h:45` and `agent/qrexec-fork-server.c:101` differ between `r43` and `r44` only by a `+1/-1` addition of `const char *cmdline_for_logging` to `handle_new_process()` for error logging in `qrexec-agent-data.c`. Neither tree has a cross-boundary vulnerability in these two files.
- Result: Clean.
