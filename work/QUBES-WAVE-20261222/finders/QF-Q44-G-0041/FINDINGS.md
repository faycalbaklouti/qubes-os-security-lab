# Findings: Q44-G-0041 (`r44`, `qubes-core-qrexec/libqrexec`)

## LEAD Q44-G-0041-01 | qubes-core-qrexec/libqrexec/write-stdin.c:37 | `flush_client_data()` returns `WRITE_STDIN_OK` without freeing `stdin_buf` when `fd == -1`, trapping `qrexec_process_io()` in an indefinite hang after peer vchan disconnect

### Trust boundary and call chain

- Trust boundaries:
  - `guest -> dom0` (compromised AppVM/DispVM targeted by dom0 `qrexec-client`, e.g., `qvm-run --pass-io`, `qrexec-client -k` DispVM runs, or dom0 helpers reading guest output into a pipe or `-l` local command; also `run_qrexec_to_dom0` when a dom0 service closes stdin early while keeping stdout open)
  - `cross-qube RPC` / `guest -> VaultVM` (compromised target qube called by `qrexec-client-vm` in a calling AppVM/VaultVM)
- Call chain (`r44`):
  1. `qubes-core-qrexec/daemon/qrexec-client.c:425` (`main`) -> `daemon/qrexec-daemon-common.c:583` (`handshake_and_go`) -> `daemon/qrexec-daemon-common.c:495` (`select_loop`) -> `libqrexec/process_io.c:93` (`qrexec_process_io`, `is_service = false`)
     - Or peer-qube client path: `qubes-core-qrexec/agent/qrexec-agent-data.c:410` (`handle_data_client`) -> `libqrexec/process_io.c:93` (`qrexec_process_io`, `is_service = false`)
     - Or service path: `daemon/qrexec-daemon-common.c:565` (`run_qrexec_to_dom0`) or `agent/qrexec-agent-data.c:310` (`handle_new_process_common`) -> `libqrexec/process_io.c:93` (`qrexec_process_io`, `is_service = true`)
  2. `libqrexec/process_io.c:318` calls `handle_remote_data_v2(vchan, stdin_fd, &remote_status, stdin_buf, ...)` (`libqrexec/remote.c:35`).
  3. `libqrexec/remote.c:94` calls `write_stdin(stdin_fd, buf, hdr.len, stdin_buf)` (`libqrexec/write-stdin.c:65`), which appends unwritten bytes to `stdin_buf` on `EAGAIN` (`write-stdin.c:84-85`).
  4. Local consumer closes its read end or exits -> `close_stdin()` at `libqrexec/process_io.c:216`, `314`, or `334` closes/shuts down `stdin_fd` and sets `stdin_fd = -1` without freeing `stdin_buf`.
  5. Subsequent iterations call `handle_remote_data_v2()` -> `libqrexec/remote.c:53` -> `flush_client_data(stdin_fd, stdin_buf)` (`libqrexec/write-stdin.c:35-38`) with `fd == -1`.
  6. `libqrexec/process_io.c:248` checks `!libvchan_is_open(vchan) && !libvchan_data_ready(vchan) && !buffer_len(stdin_buf)` to break on peer vchan close.

### Attacker control, vulnerable code, and failure mode

An untrusted peer qube controls the `MSG_DATA_STDOUT` (or `MSG_DATA_STDIN`) data rate over `data_vchan` and whether it closes `data_vchan` without sending `MSG_DATA_EXIT_CODE`.

Vulnerable code in `qubes-core-qrexec/libqrexec/write-stdin.c:35-59`:
```c
int flush_client_data(int fd, struct buffer *buffer)
{
    if (fd == -1)
        return 0;
    int ret;
    int len;
    for (;;) {
        len = buffer_len(buffer);
        if (!len) {
            return WRITE_STDIN_OK;
        }
        ret = write(fd, buffer_data(buffer), len);
        if (ret == -1) {
            if (errno != EAGAIN)
                return WRITE_STDIN_ERROR;
            else
                return WRITE_STDIN_BUFFERED;
        }
        // we previously called buffer_remove(buffer, len)
        // it will be wrong if we change MAX_DATA_CHUNK to something large
        // as pipes writes are atomic only to PIPE_MAX limit 
        buffer_remove(buffer, ret);
    }

}
```

Interacting loop exit guard in `qubes-core-qrexec/libqrexec/process_io.c:247-256` and `296-299`:
```c
        if (!libvchan_is_open(vchan) &&
                !libvchan_data_ready(vchan) &&
                !buffer_len(stdin_buf)) {
            ...
            break;
        }
```
```c
        if ((prefix.len && have_vchan_buffer_space) ||
                (!buffer_len(stdin_buf) && libvchan_data_ready(vchan) > 0))
            /* check for other FDs, but exit immediately */
            ret = ppoll(fds, FD_NUM, &zero_timeout, &pollmask);
        else
            ret = ppoll(fds, FD_NUM, &normal_timeout, &pollmask);
```

When the peer streams enough data to fill the local pipe/socket buffer (`EAGAIN`), `write_stdin()` buffers up to 64 KiB in `stdin_buf`. If the local reader then closes or exits (`POLLHUP`/`POLLERR`, `EPIPE`, or `SIGCHLD`), `close_stdin()` sets `stdin_fd = -1` without freeing `stdin_buf`. On every later loop iteration, `flush_client_data(-1, stdin_buf)` returns `0` (`WRITE_STDIN_OK`) immediately at `write-stdin.c:37-38` without calling `buffer_free(buffer)`. Because `buffer_len(stdin_buf)` stays positive permanently:

1. Once the peer closes `data_vchan` cleanly without sending `MSG_DATA_EXIT_CODE` (`remote_status == -1`), neither the normal client exit check (`process_io.c:222-235`, requiring `remote_status >= 0`) nor the disconnect exit guard (`process_io.c:247-249`, requiring `!buffer_len(stdin_buf)`) can become true.
2. When the peer closes `data_vchan` while the remote VM remains alive, `libvchan_wait(vchan)` (`process_io.c:310`) unmasks the close notification and returns `0`, leaving `qrexec_process_io()` stuck in a 10-second `ppoll()` loop indefinitely:
   - In dom0 (`qrexec-client`), the client stays wedged until the remote VM is destroyed (or manually killed), holding vchan grant pages, XenStore/evtchn/epoll/xenctrl FDs, the leaked `stdin_buf`, and a `qrexec-daemon` client/port slot; if invoked with `-k` (`qrexec-client.c:427`), `admin.vm.Kill` is never reached.
   - In an unprivileged peer qube (`qrexec-client-vm`, where `libvchan` has no `@releaseDomain` death watch), the client stays wedged indefinitely even after the remote VM is destroyed.
3. While `vchan` is still open after `stdin_fd` closes, `process_io.c:297` also evaluates false because `buffer_len(stdin_buf) > 0`, adding up to 10-second `ppoll` stalls on buffered vchan messages.

Fix: call `buffer_free(buffer)` in `flush_client_data()` when `fd == -1` (before returning `WRITE_STDIN_OK`), and/or call `buffer_free(stdin_buf)` in `close_stdin()` (`process_io.c:180-198`).

### Preconditions and unverified assumptions

- Preconditions under Qubes OS defaults:
  - A higher-trust caller (`qrexec-client` in dom0 or `qrexec-client-vm` in a peer qube) invokes a command/service in an untrusted qube whose local stdout consumer closes early (or a `-l` local command exits) while unread output is buffered in `stdin_buf` (requires >= pipe buffer + partial chunk, ~64 KiB on Linux).
  - The remote peer closes `data_vchan` without sending `MSG_DATA_EXIT_CODE` (either intentionally by a compromised guest or via crash/kill of `qrexec-agent-data` / the VM).
- Unverified assumptions: None regarding the hang mechanism itself (pure source review here; live reproduction already exists in the tracker proof cited below). Note that in dom0, if the peer VM is destroyed after `qrexec-client` wedges, `libvchan`'s `@releaseDomain` watch is only checked if `death_xs` fires `fds[FD_VCHAN].revents`; if the peer VM was already dead before `death_xs` fired or on older `libvchan` without `death_xs` (as in `r43` stock `4.3.15` or unprivileged qubes), the hang persists even after `qvm-kill`.

### Decisive verification observation

Run `qrexec-client` (dom0) or `qrexec-client-vm` (peer qube) against a service that streams > 64 KiB of stdout into a local reader that closes its read end after the pipe fills, then terminate the remote `data_vchan` without sending `MSG_DATA_EXIT_CODE` (or kill the target qube). Observe whether `qrexec-client` / `qrexec-client-vm` exits with status `255` and logs `vchan connection closed early (fds: -1 -1 -1, status: -1 -1)` after the next poll wakeup (fixed), versus remaining alive indefinitely sleeping in `ppoll` / `evtchn_read` with `stdin_buf->buflen > 0` (vulnerable).

### Duplicate check

- `/srv/lanes/qubeswave/history.tsv`: no QSB or prior advisory matches `flush_client_data`, `write-stdin.c`, or this hang.
- `/srv/lanes/qubeswave/ref/tracker/`: **already reported internally** in `ref/tracker/proofs/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies/README.md` (found by the 13 Dec 2026 fuzzing round, reproduced live on Qubes OS 4.3.2 dom0 and Fedora 44 qube, held in tracker as a `bug:low` reliability issue with a 2-line `close_stdin()` fix in `libqrexec/process_io.c`, not yet fixed upstream in `r43` or `r44`). Our audit independently identified the same hang from the companion invariant violation in `flush_client_data()` at `write-stdin.c:37-38`.

### Comparison with `r43`

`diff -u` between `/srv/lanes/qubeswave/trees/r43` and `/srv/lanes/qubeswave/trees/r44` returns empty (0-byte diff) for `qubes-core-qrexec/libqrexec/write-stdin.c`, `remote.c`, and `process_io.c`. **`r43` has the exact same vulnerable code.**

### Cross-repo variant check

Ran:
- `qubesidx.py similar -k 10 r44:qubes-core-qrexec/libqrexec/write-stdin.c:flush_client_data`
- `qubesidx.py query --tree r44 -k 10 "flush buffered data to non-blocking fd returns without freeing buffer when fd is -1 or closed"`

Checked top hits:
- `qubes-core-qrexec/libqrexec/write-stdin.c:write_stdin` (65-92): only called when `stdin_fd >= 0` (`remote.c:84`); clean.
- `qubes-core-qubesdb/daemon/db-cmds.c:write_client_buffered` (332-381): asserts `client != NULL` and explicitly clears `client->write_queue` via `buffer_substract(client->write_queue, buf_datacount)` on non-`EAGAIN` write error (`db-cmds.c:350-353`), and client teardown frees `write_queue`; no sibling bug.
- `qubes-core-qubesdb/daemon/db-cmds.c:write_vchan_or_client` (162-231): returns `1` without touching `d->vchan_buffer` if `!d->vchan`, and returns `0` on write errors so caller closes the client/vchan; no equivalent disconnect-exit deadlock.
- `qubes-core-qrexec/libqrexec/ioall.c:write_all`, `qubes-linux-utils/qrexec-lib/ioall.c:write_all`, `qubes-app-linux-input-proxy/src/common.c:write_all`, `qubes-gui-daemon/gui-daemon/xside.c:write_all`, `qubes-gui-daemon/gui-common/txrx-vchan.c:write_data_exact`, `qubes-core-vchan-xen/vchan/io.c:libvchan_write`: unbuffered blocking/exact write loops without a persistent caller buffer; no sibling bug.

### Confidence

**`low` (for cross-boundary security impact; high certainty for the underlying reliability bug).** The code defect and hang mechanism are 100% confirmed (and independently verified in the tracker proof), but under the Qubes OS threat model a compromised remote qube can already keep a single `qrexec-client` / `qrexec-client-vm` call waiting indefinitely simply by leaving `data_vchan` open. This bug extends the hang past peer vchan disconnect (and past peer VM destruction for `qrexec-client-vm`, or prevents `qrexec-client -k` cleanup), making it a real reliability bug with minor cross-boundary DoS impact (`bug:low`).
