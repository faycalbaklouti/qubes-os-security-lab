# Chunk Q44-G-0167 Bug-Class Audit Checklist

Chunk: `Q44-G-0167` (`r44`, class `G`, 420 lines, 8 functions)
Files:
- `qubes-app-linux-split-gpg/src/gpg-server.c:1-95`
- `qubes-app-linux-split-gpg/src/multiplex.c:1-287`
- `qubes-app-linux-split-gpg/src/multiplex.h:1-38`

## a. C memory & integer safety

- **Checked `gpg-server.c:25-27, 44-57, 72-73` (`main`)**:
  - `untrusted_hdr.len` is `uint32_t` (`gpg-common.h:13`), checked `>= COMMAND_MAX_LEN` (1024) at `gpg-server.c:44`, bounding `len` to `[0, 1023]`.
  - `untrusted_hdr.command[len]` is verified to be NUL (`0`) at `gpg-server.c:49`, guaranteeing every split element `&untrusted_hdr.command[i + 1]` for `i < len` is within `command[0..1023]` and NUL-terminated at or before `command[len]`.
  - Worst-case `len == 1023` with all-NUL `command[0..1023]` produces `remote_argc == 1024` (indices `0..1023`), leaving static `untrusted_remote_argv[1024] == NULL` (`COMMAND_MAX_LEN + 1 == 1025`).
  - `memcpy(remote_argv + 6, untrusted_remote_argv + 1, sizeof(untrusted_remote_argv) - sizeof(untrusted_remote_argv[0]))` copies exactly `1024` pointers (`[1..1024]`) into `remote_argv[6..1029]` (`COMMAND_MAX_LEN + 6 == 1030`), preserving the trailing `NULL` at `remote_argv[1029]`. No OOB write or missing NULL terminator.
- **Checked `gpg-server.c:36-43` (`main`)**:
  - Single `read(0, &untrusted_hdr, sizeof(untrusted_hdr))` (1028 bytes) does not loop on partial reads or `EINTR`; however, any `len != 1028` immediately exits with status `1` (fail-closed, reliability wart only).
- **Checked `multiplex.h:26-29` (`struct header`)**:
  - `struct header { int fd_num; unsigned int len; };` is 8 bytes with no internal or trailing padding on x86_64; no uninitialized stack padding can leak across domains when `process_out` writes `&hdr`.
- **Checked `multiplex.c:88-116` (`process_in`)**:
  - Header read loop uses `((void *)&untrusted_hdr) + total_read_len` (`multiplex.c:90`), confirming the prior pointer-arithmetic stack OOB write (fixed upstream in v2.0.88 commit `9502b1c` / PR #123) is NOT present in `r44`.
  - `untrusted_hdr.len` is `unsigned int` checked `> BUF_SIZE` (`4096`) at `multiplex.c:103`, preventing negative-length bypasses and bounding body reads into `char buf[4096]` (`multiplex.c:126-139`).
  - `untrusted_hdr.fd_num` is signed `int` checked `>= write_fds_len` (`multiplex.c:108`) and `< 0` (`multiplex.c:114`) before indexing `write_fds[hdr.fd_num]`. At `multiplex.c:116`, `-(hdr.fd_num + 1)` does not overflow even for `hdr.fd_num == INT_MIN` (`-(-2147483647) == INT_MAX`).
  - Minor non-security defects: `%d` format specifier used for `unsigned int` `len` (`multiplex.c:105, 136`); unsigned wraparound trick `total_write_len = total_read_len - write_len` when `write_len == -1` (`multiplex.c:156, 163`) is well-defined because `total_write_len` and `total_read_len` are `unsigned`.
- **Checked `multiplex.c:47-55` (`sigchld_handler`)**:
  - Minor non-security defect: `wait(&stat_loc)` return value is unchecked (`multiplex.c:50`) and `errno` is not saved/restored; if `wait()` failed with `ECHILD`, `stat_loc` would be uninitialized. Not triggerable across a trust boundary because `gpg-server` spawns only one child (`gpg2`) and untrusted clients cannot inject `SIGCHLD`.
- **Checked `multiplex.c:171-257` (`process_out`)**:
  - `assert(read_fds_len < MAX_FDS)` (`multiplex.c:183`) holds because `add_fd_to_list` (`gpg-common.c:75`) enforces `*list_count < MAX_FDS - 1` (`15 < 16`).
  - Minor non-security defect: `write(fd_output, &hdr, sizeof(hdr))` and `write(fd_output, buf, read_len)` (`multiplex.c:201, 227, 241, 249`) check `< 0` only and do not loop on short writes. On Linux blocking pipes with `BUF_SIZE == 4096 == PIPE_BUF` and `SIGCHLD` masked outside `ppoll`, writes are atomic; in `gpg-server`, `fd_output` goes toward the untrusted client anyway.
- **Checked `multiplex.c:259-287` (`process_io`)**:
  - Stack-allocated `thread_in_args` stays live for process lifetime because `process_out` is `_Noreturn`. Minor ISO C pedantry: function pointer cast `(void * (*)(void *))process_in` (`multiplex.c:282`) has matching ABI on x86_64 Linux.

## b. Shared memory & double-fetch

- **Checked all files in chunk**:
  - No Xen grant ring / shared memory / X11 SHM / QubesDB / XenStore direct access in this chunk; all untrusted data is copied out of kernel pipes/sockets via `read()` into local variables (`untrusted_hdr`, `buf`) and copied to sanitized `hdr` before use (`multiplex.c:112`). No TOCTOU double-fetch.

## c. Path, filename & filesystem safety

- **Checked `gpg-server.c:15-95` (`main`)**:
  - No filesystem operations performed directly in `gpg-server.c`. `argv[1]` (`/usr/bin/gpg2`) comes from VaultVM's `qubes.Gpg.service:40` (trusted).
  - Non-option arguments from the client are filtered via `parse_options()` (`gpg-common.c:250-468`) and `gpg-server.c:62-70`, permitting only a single trailing `"-"` (plus `/dev/fd/<3..1023>` validated by `handle_opt_verify` for `--verify`, or user IDs for `userid_args` commands).
  - No symlink/traversal/temp-file handling in `multiplex.c` or `multiplex.h`.

## d. Protocol framing & escaping

- **Checked `gpg-server.c:44-57` (`main`)**:
  - Command-line framing uses length-prefixed NUL-delimited buffer (`struct command_hdr`). Trailing NUL at `command[len]` is verified before scanning for NUL delimiters. Non-NUL prefix before the first NUL is ignored identically by `parse_options` and `execv`.
  - No shell/XML/Assuan/regex escaping in this chunk.
- **Checked `multiplex.c:88-165` (`process_in`)**:
  - Binary 8-byte `struct header` + `hdr.len` byte framing; body read loops until `total_read_len == hdr.len` and exits on premature EOF (`multiplex.c:126-139`).
  - Minor protocol asymmetry: `process_in` honors negative `hdr.fd_num` (`exit(-(hdr.fd_num + 1))`, `multiplex.c:114-116`) even on the server side (`!is_client`), allowing the client to terminate `gpg-server` with an arbitrary exit status returned to the client's own qrexec call (same lifecycle effect as client sending EOF on `fd_input`, no VaultVM security impact because `qubes.Gpg.service` does not act on `gpg-server`'s exit status).

## e. Command & option injection (Shell/C/Python)

- **Checked `gpg-server.c:61-93` (`main`)**:
  - Invokes `prepare_pipes_and_run(argv[1], remote_argv, ...)` which uses `execv()` (`gpg-common.c:550`), never `system()`/`popen()`/shell.
  - Prepends five hardening flags (`--no-tty`, `--disable-dirmngr`, `--photo-viewer=/bin/true`, `--batch`, `--exit-on-status-write-error`, `gpg-server.c:77-86`) before `untrusted_remote_argv[1..]`; none of those five flags has a counter-option in `gpg_allowed_options` (`gpg-common.h:112-222`).
  - Note (outside chunk, already tracked): `--trusted-key` in `gpg-common.h` is already reported as `QubesOS/qubes-app-linux-split-gpg#125` / `qubes-issues#11398` (`ADV:07`).

## f. Policy, authorization & state machine

- **Checked `gpg-server.c:29-35`, `qubes.Gpg.service:1-40`, `multiplex.c:171-287`**:
  - `gpg-server.c` relies on dom0 qrexec policy + `qubes.Gpg.service` `zenity` prompt (default 300s `QUBES_GPG_AUTOACCEPT` window in `qubes.Gpg.service:20-38`). `argv[2]` (`$QREXEC_REMOTE_DOMAIN`) is checked only via `argc < 3` and unused in `gpg-server.c`.
  - Signal state machine in `process_io` / `process_out` (`multiplex.c:191-212, 236-246, 275-286`): `SIGCHLD` is blocked before `pthread_create`, inherited blocked by `process_in`, and unblocked atomically only inside `ppoll()` in `process_out`, avoiding lost-wakeup races between `SIGCHLD` and `ppoll()`.
  - State machine flaw on client disconnect when `process_in` blocks in `write()`: see Section h and `LEAD Q44-G-0167-01`.

## g. Network & firewall

- **Checked**: Not applicable — `gpg-server` and `multiplex.c` operate strictly on local pipes and qrexec stdio in VaultVM/AppVM, with no network sockets, netfilter/nftables rules, or routing logic.

## h. Error paths & resource exhaustion

- **LEAD FOUND — `LEAD Q44-G-0167-01` (`multiplex.c:145` in `process_in` and `multiplex.c:191` in `process_out`)**:
  - `process_in` (`multiplex.c:145`) performs a synchronous blocking `write(write_fds[hdr.fd_num], ...)` onto `pipes_in[hdr.fd_num][1]` (created blocking in `gpg-common.c:520`) while demultiplexing multiple input FDs over one qrexec stream.
  - `process_out` (`multiplex.c:191`) calls `ppoll(fds, read_fds_len, NULL, &empty_set)` polling only `pipes_out` (`gpg2` output pipes) and never monitoring `fd_output` (`POLLERR`/`POLLHUP`) or `fd_input` (`POLLHUP`).
  - Trigger: An untrusted client AppVM sends `--verify /dev/fd/3 -` (allocating `pipes_in[0]` for stdin and `pipes_in[1]` for `/dev/fd/3`), sends >64 KB (e.g., 17 x 4096-byte frames) to `fd_num = 0` without sending data/EOF to `fd_num = 1`, and disconnects. `gpg2` blocks in `read(3, ...)` before reading stdin; `process_in` blocks permanently in `write(pipes_in[0][1], ...)` and never sees EOF on `fd_input`; `process_out` blocks permanently in `ppoll(pipes_out)` and never sees `qrexec-agent` closing `fd_output`.
  - Cross-boundary persistent DoS escalation: `qrexec_process_io` (`qubes-core-qrexec/libqrexec/process_io.c:382-396`) closes stdio and blocks permanently in `waitpid(local_pid, &status, 0)` before calling `libvchan_close(data_vchan)` (`qrexec-agent-data.c:319`), never freeing VaultVM's `qrexec-agent` `connection_info[256]` slot or sending `MSG_CONNECTION_TERMINATED` to free dom0's `qrexec-daemon` `used_vchan_ports[256]` port (`qrexec.h:34`, `qrexec-daemon.c:104, 634`). Repeating 256 times during a single 5-minute `QUBES_GPG_AUTOACCEPT` window (or under an `allow` policy) permanently exhausts all qrexec ports/slots to VaultVM even after the attacker disconnects or shuts down, blocking `qubes.Gpg` for other qubes and `qvm-run`/qrexec from dom0 until VaultVM is manually recovered or killed.
- **Minor non-security observation (`multiplex.c:93, 116`)**:
  - When `process_in` exits on EOF or `hdr.fd_num < 0`, it calls `exit()` without explicitly sending `SIGTERM` to `gpg2` (though closing `pipes_in`/`pipes_out` delivers EOF/`SIGPIPE` to `gpg2` for normal operations).

## i. Historical QSB & duplicate check

- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-037`: speculative execution (unrelated).
  - `QSB-071` (2021): option-filtering bypass in `gpg-common.h`/`gpg-common.c` (fixed; outside this chunk).
  - `QSB-084` (2022): `--command-fd` file existence leak and duplicate `--*-fd` FD confusion in `gpg-common.c` (fixed; outside this chunk).
  - `QSB-124` (2026): `split-gpg2` Assuan filtering bypass (different codebase).
  - `ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning` / `QubesOS/qubes-app-linux-split-gpg#123` (merged 2026-11-30, v2.0.88 commit `9502b1c`): stack OOB write in `process_in` (`&untrusted_hdr + total_read_len`). Verified fixed in `r44` (`((void *)&untrusted_hdr)+total_read_len` at `multiplex.c:90`).
  - `ADV:07` / `QubesOS/qubes-app-linux-split-gpg#125` / `qubes-issues#11398`: `--trusted-key` trustdb poisoning in `gpg-common.h` (outside this chunk).
  - `ADV:58` / `QubesOS/qubes-app-linux-split-gpg2#43` / `ADV:88` (Ansible playbook): unrelated to `gpg-server.c` / `multiplex.c`.
  - **No prior QSB, advisory, PR, or issue covers `LEAD Q44-G-0167-01` (multi-FD blocking-write / unmonitored-disconnect deadlock in `multiplex.c` exhausting VaultVM/dom0 qrexec slots).**
