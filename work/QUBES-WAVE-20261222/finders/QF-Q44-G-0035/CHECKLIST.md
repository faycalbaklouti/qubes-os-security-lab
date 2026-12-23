# Whole-Chunk Security Checklist — Q44-G-0035

Chunk: `Q44-G-0035` | Tree: `r44` | File: `qubes-core-qrexec/libqrexec/exec.c:1-774` (18 functions)
Comparison tree `r43`: identical to `r44` except line 227 (`_exit(125)` -> `_exit(QREXEC_EXIT_PROBLEM)`).

## a. C memory & integer safety
- **Checked `exec_qubes_rpc2` (`exec.c:63-220`)**:
  - `env_amount` starts at `MAX_ADDED_ENV_VARS` (5) and adds one per `envp` entry (`exec.c:70-80`); `calloc(env_amount + 1, sizeof(char *))` cannot overflow because `envp` already resides in memory.
  - Non-stripped `envp` entries plus at most 5 appended `QREXEC_*` strings fit strictly within `env_amount`, guarded by `EXTEND`/`EXTEND_RAW` (`if (iterator >= env_amount) abort()`) and `assert(iterator <= env_amount)` before `buf[iterator] = NULL` (`exec.c:81-91, 132-154`).
  - `argv[10]` bounds check at `exec.c:110` (`i >= sizeof(argv)/sizeof(argv[0])`) prevents overflow during `strtok_r`; `i == 3 || i == 5` check at `exec.c:121` guarantees `argv[1..2]` (and `argv[3..4]` when `i == 5`) are initialized.
  - `asprintf` format strings in `exec.c:133-147` and `exec.c:179-203` are compile-time constants (`-Wformat=2` enabled in `libqrexec/Makefile:6`); no attacker-controlled format strings.
- **Checked `qubes_connect` (`exec.c:302-341`)**:
  - `static_assert(sizeof buf <= sizeof remote.sun_path)` (`exec.c:307`: 33 <= 108) verifies fallback path fits `sockaddr_un.sun_path`.
  - When `total_path_length < sizeof remote.sun_path` (`exec.c:311`), `memcpy` copies `total_path_length` bytes and writes `remote.sun_path[total_path_length] = '\0'` in bounds.
- **Checked `find_file` (`exec.c:356-451`)**:
  - `name_length > NAME_MAX` returns `-1` (`exec.c:369-370`); `path_length + name_length + 1 >= buffer_size` returns `-2` (`exec.c:387-391`), ensuring exact room for `path` + `'/'` + `name` + `'\0'`.
  - `readlink(buffer, buf, buffer_size)` checks `res < 0` and `target_len >= buffer_size` (`exec.c:402-415`) before writing `buffer[target_len] = '\0'`.
  - `memcmp` sizes against `"/dev/tcp/"` (`sizeof("/dev/tcp") == 9` and `sizeof("/dev/tcp") - 1 == 8`, `exec.c:409-418`) are exact; bare `"/dev/tcp/"` (len 9) is rejected, `"/dev/tcp"` (len 8) and `"/dev/tcp/<host>..."` (len >= 10) are copied with NUL termination.
- **Checked `memdupnul`, `parse_qubes_rpc_command`, `destroy_qrexec_parsed_command` (`exec.c:525-657`)**:
  - `memdupnul` allocates `len + 1` where `len` is always a slice of an existing C string (`<= MAX_QREXEC_CMD_LEN`), checks `NULL`, and writes `buf[len] = '\0'`.
  - `parse_qubes_rpc_command` checks `cmd->command[RPC_REQUEST_COMMAND_LEN] != ' '` only after `strncmp` matched 8 non-NUL bytes (`exec.c:575-580`), checks `end <= start` (`exec.c:590, 629`), `descriptor_len > MAX_SERVICE_NAME_LEN` (`exec.c:595`), `name_len > NAME_MAX` and `name_len < 1` (`exec.c:604-611`). When `plus == NULL`, `memdupnul(start, descriptor_len + 1)` reads `start[descriptor_len]` which is the matched `' '` delimiter inside `cmdline`, then overwrites it with `'+'` (`exec.c:617-621`).
  - `destroy_qrexec_parsed_command` frees only owned heap buffers (`username`, `service_descriptor`, `service_name`, `source_domain`, `cmd`) and never frees aliased `arg` or borrowed `cmdline`/`command`.
- **Checked `validate_port` (`exec.c:704-721`)**:
  - Handles empty string (`*port == '\0' < '1'`), rejects non-digits and leading `'0'`, checks length `<= 5` via `ptrdiff_t`, and uses `memcmp(port, "65535", 5) <= 0` for length 5.
- **Known dead-code memory defect noted (`load_service_config`, `exec.c:510-518`)**:
  - `exec.c:515` calls `free(user)` on `char **user` (the caller's out-parameter pointer, typically a stack address -> CWE-590 invalid free). Verified zero callers across `r44` and `r43` (`unreachable` in Qubes OS); already documented in tracker Advisory 16 (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md`) and `audit/phase1/qrexec.md` #6.
- **Result**: Clean for all reachable functions; known CWE-590 in unreachable deprecated `load_service_config`.

## b. Shared memory & double-fetch
- **Checked all 18 functions (`exec.c:1-774`)**:
  - No direct Xen grant rings, X11 SHM, QubesDB, or XenStore shared-memory reads occur in `exec.c`.
  - All inputs arrive as local heap/stack C strings already copied out of vchan by callers (`qrexec-daemon.c`, `qrexec-agent.c`, `qrexec-fork-server.c`, `qrexec-client.c`).
- **Result**: Clean (not applicable to this file's abstraction layer).

## c. Path, filename & filesystem safety
- **Checked `find_file` (`exec.c:356-451`) and `load_service_config_raw` (`exec.c:453-475`)**:
  - Guest-controlled `service_descriptor` and `service_name` pass `qrexec-daemon.c:sanitize_name(..., "+")` (`daemon/qrexec-daemon.c:861-879`), which replaces every byte outside `[A-Za-z0-9_.-+]` with `'_'`; `'/'` and NUL bytes cannot reach `find_file` from an untrusted qube.
  - Note: literal `"."` and `".."` pass `sanitize_name` and `validate_service_name` (`daemon/qrexec-daemon.c:1432-1444`) and are not rejected by `parse_qubes_rpc_command` or `find_file`. However, no default policy has a `* * ... allow` rule, and without `'/'` they can only resolve to the parent directory itself (`S_ISDIR`), where `execve` fails closed with `EACCES` (`QREXEC_EXIT_PROBLEM`) and `qubes_toml_config_parse` gets `EISDIR` on `getline()` leaving default config flags intact.
  - Symlinks in `QREXEC_SERVICE_PATH` / `QUBES_RPC_CONFIG_PATH` are trusted root-owned service/config entries; `find_file` checks `lstat` then `readlink` (for `/dev/tcp*`) or `stat`, failing closed (`-2`) on errors other than `ENOENT` (such as `ELOOP` or `EACCES`).
- **Checked `qubes_connect` (`exec.c:302-341`)**:
  - For paths `>= sizeof(remote.sun_path)` (108 bytes), `mkdtemp("/tmp/qrexec-XXXXXX")` creates a mode `0700` directory with `O_EXCL` semantics, creates the `qrexec-socket` symlink inside it, and unlinks/rmdirs on both success and failure while preserving `errno`. No `/tmp` symlink race against a peer qube.
- **Checked `exec_qubes_rpc2` (`exec.c:117-120`)**:
  - Enforces `program[0] == '/'` before executing either directly or via `/bin/sh -lc`, preventing relative-path execution and option injection into `exec "$1"`.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked `parse_qubes_rpc_command` (`exec.c:536-643`)**:
  - Delimiter checks require exact single-space separation after `QUBESRPC`, non-empty `service_descriptor` (`end > start`), non-empty `service_name` (`name_len >= 1`), and non-empty `source_domain` (`end > start`).
  - `qrexec-daemon.c:1513-1521` and `1559-1567` reject embedded NUL bytes and enforce NUL termination before `parse_qubes_rpc_command`; `qrexec-fork-server.c:83-94` enforces the same on the local Unix socket.
- **Checked `qubes_tcp_connect` (`exec.c:723-774`)**:
  - **LEAD Q44-G-0035-01**: While `validate_port` (`exec.c:704-721`) canonicalizes TCP ports to strict decimal `1..65535`, `qubes_tcp_connect` (`exec.c:730-748`) passes `host` directly to glibc `getaddrinfo(..., AI_NUMERICHOST)`. Verified on Linux glibc that this accepts non-canonical IPv4 `inet_aton` encodings (`0177.0.0.1`, `127.1`, `0177.1`, `2130706433`, `0x7f000001`), IPv4-mapped IPv6 (`::ffff:127.0.0.1`, which connects to IPv4-only `127.0.0.1` listeners), and non-RFC-5952 IPv6 spellings (`0:0:0:0:0:0:0:1`), all representable in `RPCNAME_ALLOWED_CHARSET` (`+` mapped to `:`). For opt-in bare `/dev/tcp` services with denylist qrexec policy rules on host arguments, this allows policy canonicalization bypass.
- **Result**: 1 low-confidence lead (`LEAD Q44-G-0035-01`).

## e. Command & option injection (Shell/C/Python)
- **Checked `exec_qubes_rpc2` (`exec.c:63-220`) and `should_strip_env_var` (`exec.c:54-61`)**:
  - Direct path (`!use_shell`, `exec.c:130-163`): calls `execve(program, argv, buf)` directly without a shell; passes non-empty service argument as `argv[1]` (leading `-` in service argument is documented Qubes RPC behavior for individual services, `doc/execution.rst:180-184`).
  - Login-shell path (`use_shell`, `exec.c:166-217`, used only in target VM via `qrexec-agent.c:313,355`, never in dom0): the shell script passed to `/bin/sh -lc` is built exclusively from compile-time string literals; `program`, `full_name`, `remote_domain`, `arg`, and `requested_target` are passed as positional parameters `$1`..`$5` and double-quoted (`"$1"`, `"$2"`, `"$3"`, `"$4"`, `"$5"`). Verified that because `program[0] == '/'` (`exec.c:117`), `exec "$1" "$4"` never treats a leading `-` in `$4` as an option to `exec`, and POSIX double-quoted parameter expansion performs no word splitting, globbing, or command substitution.
  - `should_strip_env_var` (`exec.c:54-61`) and the shell `unset` statement (`exec.c:183-184`) strip/unset all `QREXEC_*` metadata variables (`QREXEC_SERVICE_FULL_NAME`, `QREXEC_REMOTE_DOMAIN`, `QREXEC_REQUESTED_TARGET_TYPE`, `QREXEC_SERVICE_ARGUMENT`, `QREXEC_REQUESTED_TARGET`, `QREXEC_REQUESTED_TARGET_KEYWORD`) before setting fresh values, retaining only `QREXEC_SERVICE_PATH` and `QREXEC_AGENT_PID` from the trusted local environment.
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked `qrexec_cmd_use_fork_server` (`exec.c:477-482`) and `load_service_config_v2` (`exec.c:484-508`)**:
  - `load_service_config_v2` enforces mutual exclusion between `force-user` and socket-service options (`skip-service-descriptor`, `exit-on-client-eof`, `exit-on-service-eof`).
  - `qrexec_cmd_use_fork_server` returns `false` whenever `nogui` or any socket-service option is set, preventing `qrexec-fork-server` (which does not reload rpc-config) from ignoring those flags. When `force-user` changes `cmd->username`, `qrexec-agent.c:480` targets that user's fork-server socket (falling back to PAM `do_exec` as `cmd->username` if absent).
- **Checked `qubes_tcp_connect` (`exec.c:723-774`)**:
  - Non-canonical host representations bypass exact-string qrexec policy deny rules on opt-in bare `/dev/tcp` services (see `LEAD Q44-G-0035-01`).
- **Result**: 1 low-confidence lead (`LEAD Q44-G-0035-01`); fork-server and config state transitions clean.

## g. Network & firewall
- **Checked `qubes_tcp_connect` (`exec.c:723-774`) and `validate_port` (`exec.c:704-721`)**:
  - `exec.c` contains no nftables/iptables/vif+ firewall rules.
  - Its sole network surface is TCP client connection setup for `/dev/tcp*` qrexec services (`qubes.UpdatesProxy -> /dev/tcp/127.0.0.1/8082`, `qubes.ConnectTCP -> /dev/tcp/127.0.0.1`, and optional custom `/dev/tcp` symlinks).
  - `AI_NUMERICHOST | AI_NUMERICSERV` prevents DNS lookups (no DNS leak); `validate_port` prevents port wrap-around/leading-zero mismatch; however, `getaddrinfo(AI_NUMERICHOST)` permits non-canonical IPv4 and IPv4-mapped IPv6 addresses for opt-in bare `/dev/tcp` symlinks (`LEAD Q44-G-0035-01`).
  - `qubes_connect` (`exec.c:302-341`) operates on local `AF_UNIX` sockets only; verified blocking `SOCK_STREAM` `connect()` sleeps on full backlog rather than spinning on `EAGAIN`.
- **Result**: 1 low-confidence lead (`LEAD Q44-G-0035-01`).

## h. Error paths & resource exhaustion
- **Checked `do_fork_exec` (`exec.c:249-300`)**:
  - If the second `socketpair()`, `pipe2()`, or `fork()` fails (`exec.c:259-275`), earlier created pipe/socket FDs are not closed before returning `-2`. Verified every in-tree caller (`qrexec-agent-data.c:handle_new_process`, `qrexec-daemon.c:handle_execute_service_child`, `qrexec-client.c:main`) runs in a dedicated per-request child/process that exits immediately on failure; no persistent daemon FD leak.
- **Checked `load_service_config_v2` (`exec.c:484-508`)**:
  - If a local root-owned rpc-config file sets both `force-user` and a conflicting socket option (`exec.c:488-503`), `tmp_user` is not freed before returning `-1`. Not triggerable by an untrusted qube (requires misconfigured local rpc-config).
- **Checked `fix_fds` (`exec.c:222-247`)**:
  - Uses `SYS_close_range(3, ~0U, 0)` (aborting on errors other than `ENOSYS`) so arbitrary inherited FDs >= 3 cannot leak into executed RPC services. Checked all in-tree callers keep FDs 0, 1, 2 open so `O_CLOEXEC` descriptors are not allocated at 0/1/2.
- **Checked `parse_qubes_rpc_command` (`exec.c:536-643`)**:
  - All failure branches jump to `err:` and call `destroy_qrexec_parsed_command(cmd)`; no partial-parse leaks.
  - Note: when a guest sends a `service_name` > `NAME_MAX` (255 bytes), `parse_qubes_rpc_command` properly returns `NULL` (`exec.c:604-607`). The downstream NULL dereference in `daemon/qrexec-daemon-common.c:579` is outside this chunk and already recorded in tracker Advisory 16.
- **Checked `qubes_tcp_connect` (`exec.c:723-774`)**:
  - `freeaddrinfo(addrs)` is reached on all post-`getaddrinfo` paths; `close(sockfd)` is called if `connect()` fails. Blocking `connect()` runs in per-request forked children bounded by `MAX_CLIENTS`/`MAX_FDS`.
- **Result**: Clean (only benign error-path leaks in short-lived/local-config paths; no cross-boundary DoS in `exec.c`).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-qrexec`, `exec.c`, `libqrexec`, and all 18 symbols:
  - **QSB-038 (2018)** (qube name / policy bypass): `parse_qubes_rpc_command` and `exec_qubes_rpc2` now enforce strict space-delimited tokenization and non-empty checks after `qrexec-daemon.c:sanitize_name`; no sibling variant found in `exec.c:1-774`.
  - **QSB-087 (2022)** (unsanitized log injection in qrexec): guest-controlled `service_descriptor` and `target_domain` are sanitized to `[A-Za-z0-9_.-+@:]` in `qrexec-daemon.c` before reaching `exec.c` logging statements; no sibling log-injection variant found in `exec.c:1-774`.
  - **QSB-089 (2023)** (memory corruption in service request handling): message size and NUL-termination checks occur in `qrexec-daemon.c` and length bounds (`MAX_SERVICE_NAME_LEN`, `NAME_MAX`) are enforced in `parse_qubes_rpc_command` and `find_file`; no sibling variant found in `exec.c:1-774`.
  - **Tracker Advisory 16 (`16-LOW-qrexec-policy-and-daemon-robustness.md`) & `audit/phase1/qrexec.md`**:
    - Already recorded `load_service_config()` invalid `free(user)` (`exec.c:515`, dead code, 0 in-tree callers, not sent upstream).
    - Already recorded downstream NULL dereference in `daemon/qrexec-daemon-common.c:579` when `parse_qubes_rpc_command` returns `NULL` on `name_len > NAME_MAX` (outside this chunk).
  - **`QubesOS/qubes-doc#1787` / `audit/phase1/core-admin.md` L4 (`qubes.ConnectTCP`)**:
    - Covered `qubes.ConnectTCP` documentation rules and the dom0 bash script `qubes-core-admin/qubes-rpc/qubes.ConnectTCP` port check. Neither reported the `qubes_tcp_connect` non-canonical IPv4/IPv6 host parsing issue (`LEAD Q44-G-0035-01`), which is new.
- **Result**: All historical QSB fixes hold in `exec.c:1-774`; `load_service_config` CWE-590 is a known unreachable duplicate; `LEAD Q44-G-0035-01` is new.
