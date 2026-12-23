# Chunk Q44-G-0167 Findings

## LEAD Q44-G-0167-01 | qubes-app-linux-split-gpg/src/multiplex.c:145 | Permanent VaultVM gpg-server deadlock and VaultVM/dom0 qrexec slot exhaustion via blocking multi-FD write and unmonitored disconnect

### Trust boundary & call chain
- **Trust boundary**: `guest (AppVM) -> VaultVM` (and secondary persistent DoS on VaultVM's dom0 `qrexec-daemon` vchan port pool affecting dom0 and all other peer qubes).
- **Exact call chain**:
  1. Untrusted client AppVM invokes `qubes.Gpg` targeting VaultVM -> dom0 `qubes-core-qrexec/daemon/qrexec-daemon.c:634` (`allocate_vchan_port` from `used_vchan_ports[MAX_CLIENTS]`, where `MAX_CLIENTS = MAX_FDS = 256` at `libqrexec/qrexec.h:34`).
  2. VaultVM `qubes-core-qrexec/agent/qrexec-agent.c:693-707` registers the connection in `connection_info[MAX_FDS]` (`MAX_FDS = 256`) and spawns `qrexec-fork-server` / `handle_new_process` -> `qrexec-agent-data.c:250, 310` -> `/etc/qubes-rpc/qubes.Gpg` (`qubes-app-linux-split-gpg/qubes.Gpg.service:40`) -> `/usr/lib/qubes-gpg-split/gpg-server /usr/bin/gpg2 "$QREXEC_REMOTE_DOMAIN"`.
  3. `qubes-app-linux-split-gpg/src/gpg-server.c:15-95` (`main`) reads `untrusted_hdr` from qrexec stdin (`fd 0`), splits `untrusted_remote_argv`, validates options via `parse_options()` (`src/gpg-common.c:250-468`), and permits `--verify /dev/fd/3 -` (`gpg-common.c:135-141, 452-458` + `gpg-server.c:62-70`), setting `input_fds = {0, 3}` (`input_fds_count = 2`) and `output_fds = {1, 2}` (`output_fds_count = 2`).
  4. `prepare_pipes_and_run()` (`src/gpg-common.c:498-567`) creates blocking pipes `pipes_in[0]` (gpg2 fd 0 = stdin), `pipes_in[1]` (gpg2 fd 3 = `/dev/fd/3`), `pipes_out[0]` (gpg2 stdout), `pipes_out[1]` (gpg2 stderr) via `pipe2(..., O_CLOEXEC)` without `O_NONBLOCK` (`gpg-common.c:520, 527`), forks and execs `gpg2 --no-tty --disable-dirmngr --photo-viewer=/bin/true --batch --exit-on-status-write-error --verify /dev/fd/3 -`, and calls `process_io(0, 1, pipes_out_for_multiplexer, 2, pipes_in_for_multiplexer, 2)` (`gpg-common.c:553-556`).
  5. `process_io()` (`src/multiplex.c:259-287`) spawns `thread_in` running `process_in()` (`src/multiplex.c:78-169`) on `fd_input = 0` and `write_fds = pipes_in_for_multiplexer`, and runs `process_out()` (`src/multiplex.c:171-257`) on `fd_output = 1` and `read_fds = pipes_out_for_multiplexer`.
  6. When the client disconnects, VaultVM's `qrexec_process_io()` (`qubes-core-qrexec/libqrexec/process_io.c:247, 382-396`) closes `stdin_fd`, `stdout_fd`, and `stderr_fd`, then blocks indefinitely in `waitpid(local_pid, &status, 0)` (`process_io.c:389`) before returning to `libvchan_close(data_vchan)` (`qrexec-agent-data.c:319`) and before `qrexec-agent` can release the `connection_info` slot and send `MSG_CONNECTION_TERMINATED` (`qrexec-agent.c:784-787`) to release dom0 `qrexec-daemon`'s `used_vchan_ports` entry (`qrexec-daemon.c:548, 1335`).

### Attacker control, vulnerable code, and failure mechanism
- **What the attacker controls**: The untrusted client AppVM fully controls the `command_hdr` argv passed over qrexec stdin (selecting `--verify /dev/fd/3 -`), the sequence and `fd_num` of all multiplexed `struct header` + data frames written to `fd_input`, and when to disconnect the qrexec connection.
- **Vulnerable code (verbatim)**:
  1. `qubes-app-linux-split-gpg/src/multiplex.c:142-164` (`process_in`):
     ```c
            total_write_len=0;
            while (total_write_len < total_read_len) {
                write_len = write(write_fds[hdr.fd_num],
                        buf+total_write_len,
                        total_read_len-total_write_len);
                if (write_len == -1) {
                    switch (errno) {
                        case EPIPE:
                            close(write_fds[hdr.fd_num]);
                            write_fds[hdr.fd_num] = -1;
                            __attribute__((fallthrough));
                        case EBADF:
                            /* broken pipes are not fatal,
                             * just discard all data */
                            total_write_len = total_read_len - write_len;
                            break;
                        default:
                            perror("write");
                            exit(EXIT_FAILURE);
                    }
                }
                total_write_len += write_len;
            }
     ```
  2. `qubes-app-linux-split-gpg/src/multiplex.c:187-214` (`process_out`):
     ```c
    for (i = 0; i < read_fds_len; i++)
        fds[i] = (struct pollfd) { .fd = read_fds[i], .events = POLLIN | POLLHUP, .revents = 0 };

    while (1) {
        if (ppoll(fds, read_fds_len, NULL, &empty_set) < 0) {
            if (errno != EINTR) {
                perror("ppoll");
                exit(EXIT_FAILURE);
            } else {
                //EINTR
                if (closed_fds_count == read_fds_len && !is_client) {
                    //if child status saved - send it to the other side
                    if (child_status >= 0) {
                        hdr.fd_num = -(child_status + 1);
                        hdr.len = 0;
                        if (write(fd_output, &hdr, sizeof(hdr)) < 0) {
                            perror("write");
                            exit(EXIT_FAILURE);
                        }
                    }
                    exit(EXIT_SUCCESS);
                } else {
                    // read remaining data and then exit
                    continue;
                }
            }
        }
     ```
- **What goes wrong**:
  - When invoked as `gpg2 ... --verify /dev/fd/3 -`, GnuPG opens `/dev/fd/3` (`pipes_in[1][0]`) and blocks reading the detached signature before reading stdin (`pipes_in[0][0]`) and before writing anything to stdout or stderr (`pipes_out`).
  - If the untrusted client sends more than the Linux default pipe buffer capacity (65,536 bytes, e.g., 17 frames of 4,096 bytes = 69,632 bytes) tagged with `hdr.fd_num = 0` (stdin) and sends nothing (and no EOF) to `hdr.fd_num = 1` (`/dev/fd/3`), `pipes_in[0]` fills completely and `process_in` blocks permanently inside the synchronous `write(write_fds[0], ...)` at `multiplex.c:145`.
  - Because `process_in` is blocked writing to `pipes_in[0][1]`, it can never read `fd_input` again — neither to demultiplex data/EOF for `fd_num = 1` nor to observe `EOF` on `fd_input` when the client closes the qrexec channel.
  - Meanwhile, `process_out` blocks permanently inside `ppoll(fds, read_fds_len, NULL, &empty_set)` (`multiplex.c:191`), which monitors only `pipes_out` (`gpg2`'s stdout and stderr) and does NOT monitor `fd_output` (for `POLLERR`/`POLLHUP`) or `fd_input` (for `POLLHUP`). Because `gpg2` is blocked reading `/dev/fd/3` (whose write end `pipes_in[1][1]` remains held open by `gpg-server`), `gpg2` never writes output and never exits.
  - When the client closes the qrexec connection, VaultVM's `qrexec_process_io` closes `gpg-server`'s `stdin`/`stdout`/`stderr` (`libqrexec/process_io.c:382-384`) and waits forever in `waitpid(local_pid, &status, 0)` (`process_io.c:389`) without sending any signal. Neither thread of `gpg-server` wakes up.
  - Because the attacker disconnects immediately after sending ~68 KB, the attacker consumes zero persistent client-side resources and can repeat this 256 times in rapid succession. Every iteration permanently pins 4 processes in VaultVM (`qrexec-fork-server` child, `/bin/sh`, `gpg-server`, `gpg2`), 1 unclosed Xen vchan (grant pages + event channel), 64 KB of kernel pipe memory, 1 of 256 `connection_info` slots in VaultVM's `qrexec-agent`, and 1 of 256 `used_vchan_ports` slots in dom0's `qrexec-daemon` for VaultVM.
  - Once 256 deadlocked calls accumulate, **all** new qrexec calls to VaultVM fail (`qrexec-daemon.c:636: "Failed to allocate new vchan port, too many clients?"`), persistently denying `qubes.Gpg` to other client qubes as well as `qvm-run`, `qubes.Filecopy`, `qubes.ClipboardPaste`, and qrexec-based shutdown from dom0 — surviving even if the attacking client AppVM is shut down or destroyed — until VaultVM is forcibly killed/restarted or an administrator kills the hung `gpg-server`/`gpg2` processes inside VaultVM.

### Preconditions & unverified assumptions
- **Preconditions under Qubes OS defaults**:
  - Classic Split-GPG (`qubes-gpg-split`, service `qubes.Gpg`) must be configured with a dom0 policy allowing the attacking client AppVM to call `qubes.Gpg` on VaultVM (`qubes-gpg-split-dom0` stopped shipping a default `qubes.Gpg` policy in Qubes OS 4.2, per `rpm_spec/gpg-split-dom0.spec.in:40-41`; users of classic Split-GPG configure an `ask` or `allow` rule in `/etc/qubes/policy.d/`).
  - Under `qubes.Gpg.service:20-38`, once the user approves a single `zenity` confirmation prompt for the client AppVM (or if `QUBES_GPG_AUTOACCEPT` is non-zero; default is `300` seconds), the client can invoke `qubes.Gpg` hundreds of times within the 5-minute auto-accept window with no further user interaction. (Under an `allow` dom0 policy + auto-accept or `QUBES_GPG_AUTOACCEPT`, no prompt occurs after initial approval; no key needs to exist in VaultVM's keyring and no pinentry prompt is triggered.)
  - Does NOT affect Split-GPG2 (`qubes.Gpg2`), which is a separate Python `asyncio` implementation (`qubes-app-linux-split-gpg2`).
- **Assumptions not yet runtime-verified (source review only)**:
  - Assumes the shipped `gpg2` binary in VaultVM reads `/dev/fd/3` to completion/EOF before reading `-` (stdin) when invoked with `--verify /dev/fd/3 -` (standard GnuPG `verify_signatures` behavior).
  - Assumes default Linux pipe capacity (64 KB) on VaultVM kernels (larger pipe sizes merely require sending proportionally more bytes before `write()` blocks).

### Decisive observation for verification testing
- Invoke `qubes.Gpg` from an authorized client qube to a throwaway VaultVM with a `command_hdr` encoding `--verify`, `/dev/fd/3`, `-`, send 17 frames of 4,096 bytes each (69,632 bytes) with `hdr.fd_num = 0`, and close the qrexec connection immediately without sending anything to `hdr.fd_num = 1`.
- **Pre-fix observation**: After the client process exits cleanly (even after shutting down the client qube), inspect VaultVM (`ps`, `/proc/<pid>/stack` or `wchan`, `ls -l /proc/<pid>/fd`) and dom0 (`qrexec-daemon` logs / running `qvm-run` after 256 iterations):
  1. One `qrexec-fork-server` child (in `waitpid`), `/bin/sh` (`qubes.Gpg`), `gpg-server` (`thread_in` stuck in `pipe_write`, main thread stuck in `do_sys_poll`), and `gpg2` (stuck in `pipe_read` on fd 3) remain permanently alive in VaultVM after the client disconnects.
  2. Repeating 256 times within the 300s `QUBES_GPG_AUTOACCEPT` window causes subsequent `qvm-run` from dom0 and `qubes.Gpg` from a second client qube to fail with dom0 `qrexec-daemon` logging `"Failed to allocate new vchan port, too many clients?"`.
- **Post-fix observation** (e.g., polling `fd_output` with `.events = 0` for `POLLERR`/`POLLHUP` and/or `fd_input` for `POLLHUP` in `process_out`, or using non-blocking/event-loop I/O across `fd_input` and `pipes_in` and terminating child `gpg2` on disconnect): Closing the client connection causes `gpg-server` and `gpg2` to exit promptly (within <1 second), zero wedged processes remain in VaultVM, and dom0 `qrexec-daemon` releases all vchan ports immediately.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **New finding (not previously reported or fixed).**
  - Prior `multiplex.c` issue (`ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning` / `QubesOS/qubes-app-linux-split-gpg#123`, fixed in v2.0.88 commit `9502b1c`) was an unrelated stack OOB write on fragmented header reads (`&untrusted_hdr + total_read_len`).
  - Prior split-gpg QSBs (`QSB-071`, `QSB-084`) and open PR `#125` (`--trusted-key`) concern option/FD filtering in `gpg-common.c`/`gpg-common.h`, not `multiplex.c` deadlock or qrexec port exhaustion.

### r43 tree check
- `/srv/lanes/qubeswave/trees/r43` only contains 11 core repositories and does not contain `qubes-app-linux-split-gpg` (`r43-delta.tsv` has 0 rows for `qubes-app-linux-split-gpg`).
- However, `ADV:07` confirms Qubes OS R4.3 ships `qubes-gpg-split` v2.0.87..v2.0.89 from the same upstream `qubes-app-linux-split-gpg` branch where `multiplex.c`'s `process_in`/`process_out` implementation has been unchanged since 2011 (aside from commit `9502b1c` fixing line 90). Thus R4.3 installations using classic Split-GPG are equally affected.

### Cross-repo variant check
- **`qubesidx.py similar -k 8 r44:qubes-app-linux-split-gpg/src/multiplex.c:process_in`** and **`process_out`**:
  - `qubes-core-qrexec/libqrexec/remote.c:handle_input_v2` — checked (lines 150-209): checks `libvchan_buffer_space` and handles `EAGAIN`/`EWOULDBLOCK` non-blockingly; not vulnerable.
  - `qubes-core-qrexec/libqrexec/process_io.c:qrexec_process_io` — checked (lines 93-407): sets `O_NONBLOCK` on stdio FDs (`set_nonblock` at lines 150-161) and uses `ppoll` + `stdin_buf` buffering; however, its uninterruptible `waitpid(local_pid, &status, 0)` after closing stdio (`lines 382-396`) is what turns `gpg-server`'s deadlock into a permanent `qrexec-agent` / dom0 `qrexec-daemon` slot leak.
  - `qubes-app-linux-input-proxy/src/input-proxy-sender.c:process_events` — checked (lines 119-143): runs on the untrusted USBVM sender side and polls both `fd 0` and device `fd` in one `poll()` loop; not a VaultVM/dom0 variant.
- **`qubesidx.py query --tree r44 -k 10 "multiplex blocking write pipe poll deadlock EOF disconnect"`**:
  - `qubes-core-qrexec/libqrexec/write-stdin.c:flush_client_data` — checked (lines 35-59): uses non-blocking writes (`EAGAIN` -> `WRITE_STDIN_BUFFERED`); not vulnerable.
  - `qubes-core-qubesdb/daemon/db-daemon.c:pipe_thread_client` — checked (lines 325-358): Windows QubesDB per-client thread handling a single client pipe (not multiplexing multiple child FDs); not vulnerable.
  - `qubes-app-linux-split-gpg2/splitgpg2/stdiostream.py` — checked (lines 1-76): Python `asyncio` non-blocking streams with `connection_lost()` waking paused drain waiters; not vulnerable.

### Confidence
- **Confidence**: `high`
- **Why**: Every step in the trigger and escalation path is statically verified directly from the `r44` source of `gpg-server.c`, `gpg-common.c`, `multiplex.c`, and `qubes-core-qrexec` (`qrexec-daemon.c`, `qrexec-agent.c`, `qrexec-fork-server.c`, `qrexec-agent-data.c`, `libqrexec/process_io.c`). Both `process_in`'s blocking write to an unbuffered pipe (`multiplex.c:145`) and `process_out`'s failure to poll `fd_output`/`fd_input` (`multiplex.c:191`) are unambiguous in the source, and `qrexec_process_io`'s blocking `waitpid()` before `libvchan_close()` directly couples any permanent service hang to permanent `qrexec-daemon` `used_vchan_ports[256]` exhaustion.
