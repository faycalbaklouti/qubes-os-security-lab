# Security Audit Checklist — Chunk Q44-G-0026

Chunk scope:
- `qubes-core-qrexec/agent/qrexec-agent.h:1-60` (`<header-defs>`)
- `qubes-core-qrexec/agent/qrexec-client-vm.c:1-348` (`handle_vchan_error`, `do_exec`, `connect_unix_socket`, `get_program_name`, `convert_target_name_keyword`, `usage`, `main`)
- `qubes-core-qrexec/agent/qrexec-fork-server.c:1-157` (`do_exec`, `handle_vchan_error`, `handle_single_command`, `main`)

Comparison with `r43`:
- `qrexec-client-vm.c`: identical between `r43` and `r44`.
- `qrexec-agent.h:44` and `qrexec-fork-server.c:101`: `r44` adds `const char *cmdline_for_logging` parameter to `handle_new_process()` and passes `cmdline` from `qrexec-fork-server.c:101` (used for error logging in `qrexec-agent-data.c:262`).

---

## (a) C Memory & Integer Safety

Checked locations:
- `qrexec-agent.h:52-58`: `struct qrexec_cmd_info` consists of four 32-bit fields (`int type`, `int connect_domain`, `int connect_port`, `unsigned int cmdline_len`) plus flexible array member `char cmdline[]`. Total size is 16 bytes with no internal padding on 32-bit or 64-bit Linux ABIs, and the sole sender (`qrexec-agent.c:503`) zeroes it with `memset(&info, 0, sizeof info)` before sending. No uninitialized padding leaks across domains.
- `qrexec-client-vm.c:51-71` (`connect_unix_socket`): `struct sockaddr_un remote;` is uninitialized on the stack. Line 63 calls `strncpy(remote.sun_path, path, sizeof(remote.sun_path) - 1)` without setting `remote.sun_path[sizeof(remote.sun_path) - 1] = '\0'`. If a local caller supplies `-a`/`--agent-socket` with a path of length >= 107 bytes, line 65 (`strlen(remote.sun_path)`) performs a stack out-of-bounds read into uninitialized stack memory and passes a corrupted length to `connect()`. Also, if `socket()` fails at line 57, it returns `-1` and `main()` at line 259 does not check `trigger_fd < 0` before calling `write_all()`. **Assessment:** Local-only reliability/memory-safety bug inside the calling VM; no production caller in `r44` passes untrusted cross-boundary input to `-a` or unguarded `target_vmname` without `--` (checked all callers; `qubes.USBAttach` stdin comes only from trusted `dom0`). Not a cross-boundary security issue.
- `qrexec-client-vm.c:85-93` (`convert_target_name_keyword`): loop bounded by `strlen(target)`, single-byte replacement `$` -> `@`. No OOB access.
- `qrexec-client-vm.c:165-183` (`--buffer-size`): rejects leading non-digit (preventing empty string, `-`, `+`, whitespace), checks `res > INT_MAX`, `errno`, and `*endptr` trailing characters before casting to `int`. No integer overflow or signedness bug.
- `qrexec-client-vm.c:255-285`: `service_name_len = strlen(service_name) + 1`, `hdr.len = sizeof(params) + service_name_len`. Bounded by Linux `MAX_ARG_STRLEN` (128 KiB << `INT_MAX` / `UINT32_MAX`), and `qrexec-agent.c:901` / `qrexec-daemon.c:1378` enforce `MAX_SERVICE_NAME_LEN` (65000). `memset(&params, 0, sizeof(params))` at line 264 guarantees NUL termination of `params.source_domain[64]`, `params.target_domain[64]`, and `params.request_id.ident[32]` after `strncpy(..., sizeof(...) - 1)` and `memcpy(..., "SOCKET", 7)`.
- `qrexec-client-vm.c:287-296`: `read(trigger_fd, &exec_params, sizeof(exec_params))` uses raw `read()` (8 bytes over local `AF_UNIX` `SOCK_STREAM` written atomically by `qrexec-agent.c:673`) and rejects `ret == 0` (refused) or `ret < 0 || ret != sizeof(exec_params)` (exit 1). Partial-read risk is theoretical on 8-byte AF_UNIX stream; fails closed with exit(1).
- `qrexec-client-vm.c:328`: `abs_exec_path = strdup(argv[optind + 2]);` lacks an explicit NULL check; on OOM, `execv(NULL, ...)` fails with `EFAULT` and child exits. No security impact.
- `qrexec-fork-server.c:70-95` (`handle_single_command`): checks `cmdline_len > (unsigned int)INT_MAX` and `cmdline_len < 1` before `malloc(cmdline_len)` and `read_all(fd, cmdline, cmdline_len)` (avoiding `malloc(0)`, `cmdline[cmdline_len - 1]` underflow, and `int` sign conversion in `read_all`). Checks `malloc` return, checks `read_all` return, checks trailing NUL (`cmdline[cmdline_len - 1] != 0`), and rejects interior NULs (`strlen(cmdline) != cmdline_len - 1`). Both `cmd` and `cmdline` are freed on all paths.
- Format strings checked across all 3 files: `qrexec-client-vm.c:42,47,117-131,226,244,289,316`, `qrexec-fork-server.c:65,72,76,82,89,93,120,125`. All format strings are compile-time string literals.

Finding: No cross-boundary memory or integer vulnerability. One local-only stack OOB read in `connect_unix_socket` (`qrexec-client-vm.c:63-65`) on >=107-byte local `-a` path.

## (b) Shared Memory & Double-Fetch

Checked locations:
- Neither `qrexec-client-vm.c` nor `qrexec-fork-server.c` directly maps or reads Xen grant rings, X11 SHM, QubesDB, or XenStore.
- Data vchan operations are delegated to `qrexec-agent-data.c:handle_data_client()` (`qrexec-client-vm.c:337,341`) and `qrexec-agent-data.c:handle_new_process()` (`qrexec-fork-server.c:100`), which copy vchan messages into local heap buffers via `libvchan_recv`/`read_vchan_all` (`libqrexec/remote.c:64-72`) before inspecting headers.

Finding: Clean (no shared-memory double-fetch in this chunk).

## (c) Path, Filename & Filesystem Safety

Checked locations:
- `qrexec-client-vm.c:51-71,209-214,259`: connects to local Unix socket (`QREXEC_AGENT_TRIGGER_PATH` or local `-a` path). No temp files or symlink dereferences beyond `connect()`.
- `qrexec-fork-server.c:116-129,154`: socket path is `argv[1]` (if `argc == 2`) or `asprintf(&socket_path, "/var/run/qubes/qrexec-server.%s.sock", getenv("USER"))`. Bound inside `/var/run/qubes` (`2770 root:qubes`) via `get_server_socket(socket_path)` (`libqrexec/unix-server.c:32`, which `unlink()`s and `bind()`s with `SOCK_CLOEXEC`). Runs as the VM desktop user (`uid=1000`); unlinking `socket_path` on exit (line 154) is local to the VM user session.
- Note on `getenv("USER")`: if `USER` is unset, `asprintf` in glibc formats `"(null)"` (minor intra-VM edge case; not cross-boundary).
- Service path resolution for incoming RPC calls happens in `libqrexec/exec.c:find_qrexec_service()` after dom0 `qrexec-daemon.c:861` restricts service names/arguments to `[a-zA-Z0-9_.-+]` and `parse_qubes_rpc_command()` enforces `name_len <= NAME_MAX` (no `/` allowed).

Finding: Clean (no cross-boundary path/filesystem vulnerability).

## (d) Protocol Framing & Escaping

Checked locations:
- `qrexec-client-vm.c:248-252`: enables `replace_chars_stdout` when `!start_local_process && isatty(1)` and `replace_chars_stderr` when `isatty(2)`, protecting the caller's terminal from malicious escape sequences sent by a remote peer qube (filtering performed by `libqrexec/replace.c:do_replace_chars()`).
- Minor local bug at `qrexec-client-vm.c:248-250`: when `--use-stdin-socket` sets `stdout_fd = 0`, line 249 still checks `isatty(1)` rather than `isatty(stdout_fd)`. If invoked interactively with a socket on FD 0 and a tty on FD 1, stdout escape filtering is inadvertently enabled on the socket stream. Not a security bypass (if anything, it over-filters data rather than under-filtering a tty, since FD 0 is verified to be `SOCK_STREAM`).
- `qrexec-client-vm.c:261-285`: sends `MSG_TRIGGER_SERVICE4` header + zero-padded `struct trigger_service_params4` + NUL-terminated `service_name` to local `qrexec-agent`. No length expansion or line-splitting.
- `qrexec-fork-server.c:70-98`: reads fixed 16-byte `struct qrexec_cmd_info` via `read_all()`, then exact `cmdline_len` bytes via `read_all()`, verifying strict trailing NUL and zero embedded NULs before `parse_qubes_rpc_command(cmdline, false)`.
- `qrexec-fork-server.c:101`: passes `cmdline` as `cmdline_for_logging` to `handle_new_process()`. For all cross-qube RPC calls, dom0 `qrexec-daemon.c:861,1262,1442` sanitizes `service_name` to `[a-zA-Z0-9_.-+]` and `source_domain` to `[a-zA-Z0-9_.-]`, preventing QSB-087-style control-character log injection into `cmdline_for_logging`.

Finding: Clean (no cross-boundary framing or escaping vulnerability).

## (e) Command & Option Injection (Shell/C/Python)

Checked locations:
- `qrexec-client-vm.c:161`: `getopt_long(argc, argv, "+tTa:p:s:h", longopts, NULL)`. The leading `+` enforces POSIX non-permuting option parsing, so options stop at the first positional argument (`target_vmname`) and `service_name` / `local_program` / local arguments cannot inject options into `qrexec-client-vm`. Audited every production caller in `r44`: `qvm-copy`, `qvm-open-in-vm`, and `qrexec/client.py` pass `--`; `split-gpg2-client` regex-validates the domain against `^[A-Za-z@][:0-9A-Za-z_-]*$`; `qubes.USBAttach` takes stdin exclusively from trusted `dom0`; `qubes-input-sender` gets `TARGET_DOMAIN=dom0` from its systemd unit; `qvm-run-vm`, `qvm-connect-tcp`, and `gpg-import-key`/`gpg-client.c` take only local VM user args/env.
- `qrexec-client-vm.c:312-331`: spawns `local_program` directly via `execv(abs_exec_path, argv + optind + 2)` (no shell, no `PATH` search). Only sets `SAVED_FD_0`, `SAVED_FD_1` (and `SAVED_FD_2` if `PASS_LOCAL_STDERR` is set in local env) and `QREXEC_AGENT_PID` via `prepare_child_env()`.
- `qrexec-fork-server.c:40-61` (`do_exec`): when `prog != NULL` (true for every `QUBESRPC` service call), invokes `_Noreturn exec_qubes_rpc2(prog, cmd, environ, false)` directly (which uses `execve` without a shell and strips inherited `QREXEC*` vars except `QREXEC_SERVICE_PATH` and `QREXEC_AGENT_PID` in `libqrexec/exec.c:55-156`). Because `exec_qubes_rpc2` is `_Noreturn` and always exits on `execve` error, control can never fall through to `execl(shell, basename(shell), "-c", cmd, NULL)` at line 58. The shell path (`prog == NULL`) is reachable only when `cmd->service_descriptor == NULL` (non-`QUBESRPC` legacy shell execution), which dom0 `qrexec-daemon.c:1262` never generates for peer-qube `MSG_TRIGGER_SERVICE*` requests (only dom0 `qrexec-client`/`qvm-run` can send non-`QUBESRPC` commands).

Finding: Clean (no cross-boundary command, option, or environment injection).

## (f) Policy, Authorization & State Machine

Checked locations:
- `qrexec-client-vm.c:198-202,266-267`: `--source-qube` populates `params.source_domain`, which dom0 `qrexec-daemon.c` forwards as `requested_source=` to policy evaluation (`qrexec/policy/parser.py:1049-1067`). Policy enforces that `requested_source` is only accepted if the calling qube is configured as `relayvm` for that `RemoteVM` (and non-RelayVMs cannot spoof `source_domain` to bypass policy).
- `qrexec-client-vm.c:269-270`: `convert_target_name_keyword()` translates legacy `$` to `@` before sending `target_domain` to dom0; dom0 `qrexec-daemon` performs authoritative sanitization and policy evaluation.
- `qrexec-fork-server.c:96-102`: does not re-read `rpc-config` TOML files via `load_service_config_v2()`, relying on `qrexec-agent.c:619,691` having already parsed `rpc-config` and gated fork-server dispatch on `qrexec_cmd_use_fork_server(cmd)` (`!nogui && send_service_descriptor && !exit_on_stdin_eof && !exit_on_stdout_eof`), which matches `parse_qubes_rpc_command(cmdline, false)` defaults (`send_service_descriptor = true`, `exit_on_*_eof = false`). Since `/etc/qubes/rpc-config` is root-owned inside the target VM, a peer qube cannot alter it between `qrexec-agent` and `qrexec-fork-server`.
- `qrexec-fork-server.c:69-105`: `info->type` is not checked against `MSG_SERVICE_CONNECT` before `handle_new_process()` (`assert(type != MSG_SERVICE_CONNECT)` in `qrexec-agent-data.c:329`), but `qrexec-agent.c:665-688` handles `MSG_SERVICE_CONNECT` directly and returns before `try_fork_server()`, so neither dom0 nor a peer qube can deliver `MSG_SERVICE_CONNECT` to `qrexec-fork-server`.

Finding: Clean (no cross-boundary policy or state-machine bypass).

## (g) Network & Firewall

Checked locations:
- Not applicable directly: this chunk implements VM-side qrexec client and fork-server Unix-socket / vchan plumbing with no nftables/iptables/routing/DNS rules. (TCP services invoked via `find_qrexec_service` live in `libqrexec/exec.c`, outside this chunk.)

Finding: Clean (no network/firewall surface in chunk).

## (h) Error Paths & Resource Exhaustion

Checked locations:
- `qrexec-client-vm.c:287-296,300-346`: on refusal (`ret == 0`), exits with `QREXEC_EXIT_REQUEST_REFUSED` (126) without spawning `local_program`. On pipe/fork/dup2 errors, exits cleanly. Parent closes `inpipe[0]` and `outpipe[1]` after fork and closes `trigger_fd` before returning.
- `qrexec-fork-server.c:63-67`: `handle_vchan_error` executes only inside a forked child (`handle_new_process`), so a peer closing the data vchan early terminates only that child, not the `qrexec-fork-server` daemon.
- `qrexec-fork-server.c:139-155`: sets `signal(SIGCHLD, SIG_IGN)` and `signal(SIGPIPE, SIG_IGN)` so forked `handle_new_process` children are auto-reaped without zombies and broken pipes cannot kill the daemon. Parent closes `fd` at line 152 on every iteration (and `handle_single_command` frees `cmd` and `cmdline` on both success and failure), so the parent holds only 1 listening socket + 1 transient connection FD and cannot leak FDs or memory.
- Minor local reliability note (`qrexec-fork-server.c:145-147`): `if (fd < 0) break;` exits the main loop and unlinks the socket on any `accept()` error (including `EINTR` or `ECONNABORTED`). However, `qrexec-fork-server` installs no signal handlers, only local root `qrexec-agent` connects (blocking without aborting), and the parent never leaks FDs (`EMFILE` is not reachable from a peer qube). Even if `qrexec-fork-server` exited, `qrexec-agent` falls back to PAM-based execution rather than crashing dom0 or leaking data.
- Minor local cosmetic note (`qrexec-client-vm.c:131`): `usage()` prints the `-s` help line to `stderr` instead of `stream`.

Finding: Clean (no cross-boundary DoS or resource leak in chunk).

## (i) Historical QSB & Duplicate Check

Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
- **QSB-038 (2018)** (`$...` shell expansion in qrexec service/target names): `qrexec-client-vm.c:85-93` (`convert_target_name_keyword`) converts `$` to `@` in target names, and `qrexec-fork-server.c:50` executes RPC services via `exec_qubes_rpc2(..., use_shell=false)` with no shell parameter expansion. Not regressed.
- **QSB-087 (2022)** (unsanitized log injection via `MSG_DATA_STDERR` from client): fixed in `libqrexec/remote.c:109-112` (outside chunk); `qrexec-fork-server.c:101` passes `cmdline` as `cmdline_for_logging`, which for peer-qube RPC calls contains only dom0-sanitized `[a-zA-Z0-9_.-+]` characters. Not regressed.
- **QSB-089 (2023)** (off-by-one memory corruption in `qrexec-daemon` `MSG_TRIGGER_SERVICE3` handling): fixed in `qrexec-daemon.c`; checked sibling length logic in `qrexec-fork-server.c:70-95` (`handle_single_command`) — `cmdline_len < 1`, `cmdline_len > INT_MAX`, `cmdline[cmdline_len - 1] != 0`, and `strlen(cmdline) != cmdline_len - 1` have no off-by-one bug.
- **Prior tracker items on `qrexec-client-vm` / `qrexec-fork-server`:**
  - `QubesOS/qubes-core-qrexec#257` (`bug:low`, open PR): fallback to default vchan buffer size on `libvchan_server_init` failure (in `qrexec-agent-data.c:handle_data_client`, outside chunk).
  - `docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md` (F3, `bug:low`): `qrexec-client-vm` hanging after remote qube killed when local reader exited with buffered stdout (in `libqrexec/process_io.c`, outside chunk).
  - `QubesOS/qubes-issues#11362` / `QubesOS/qubes-core-agent-windows#19`: Windows QWT `qrexec-client-vm.exe` / `qrexec-agent` local SYSTEM privilege escalation (Windows agent, not Linux `qubes-core-qrexec`).
  - `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm`: cites `agent/qrexec-client-vm.c:110,266-267` as the transport path for `--source-qube`, with the bug located in `qrexec/policy/parser.py` and `daemon/qrexec-daemon.c` (outside chunk).

Finding: No unaddressed QSB regression or sibling cross-boundary vulnerability in chunk Q44-G-0026.
