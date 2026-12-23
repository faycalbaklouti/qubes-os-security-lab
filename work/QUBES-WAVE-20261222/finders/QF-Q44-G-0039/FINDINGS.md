# Security Audit Findings: Chunk Q44-G-0039

## LEAD Q44-G-0039-01 | qubes-core-qrexec/libqrexec/process_io.c:404 | Unvalidated 32-bit remote_status masks local program failures into exit status 0 via multiples of 256 and breaks exit logic on negative values

### Trust boundary and call chain
- **Trust boundaries**:
  1. `cross-qube RPC` (`compromised target qube -> higher-trust source qube`, e.g., `untrusted` or DispVM -> `vault` or `work` during `qvm-move`, `qvm-move-to-vm`, `qvm-move-to-vm.gnome`, `qvm-copy`, `qvm-open-in-vm`, `qvm-run-vm`).
  2. `guest -> dom0` (`compromised guest -> dom0` when dom0 invokes `qrexec-client -d <guest> -l <local_prog>`).
- **Exact call chain**:
  - Client in VM: `qubes-core-agent-linux/qubes-rpc/qvm-copy:111-116` (or `qvm-copy-to-vm.gnome:35-38,69-71`) -> `qubes-core-qrexec/agent/qrexec-client-vm.c:338` (`handle_data_client`) -> `agent/qrexec-agent-data.c:410` (`qrexec_process_io(&req, NULL)`) -> `libqrexec/process_io.c:322-329` (`handle_remote_data_v2`) -> `libqrexec/remote.c:123-139` (`MSG_DATA_EXIT_CODE`) -> `libqrexec/process_io.c:231,404-406` -> `agent/qrexec-client-vm.c:347` (`return (int)ret;`).
  - Client in dom0: `daemon/qrexec-client.c:423` (`handshake_and_go`) -> `daemon/qrexec-daemon-common.c:583` (`select_loop`) -> `daemon/qrexec-daemon-common.c:495-496` (`qrexec_process_io(&req, cmd)`) -> `libqrexec/process_io.c:322-329,231,404-406` -> `daemon/qrexec-client.c:432` (`return rc;`).

### Attacker-controlled input, vulnerable code, and failure mechanics
The remote peer controls the 4-byte payload of `MSG_DATA_EXIT_CODE` (`libqrexec/qrexec.h:177-178`, documented as `uint32_t`). Neither `handle_remote_data_v2()` nor `qrexec_process_io()` validates that the value fits in the POSIX exit-status range `0..255`.

Verbatim code in `qubes-core-qrexec/libqrexec/process_io.c:111-112,221-234,404-406`:
```c
    pid_t local_status = -1;
    pid_t remote_status = -1;
```
```c
        /* if all done, exit the loop */
        if (stdin_fd == -1 && stdout_fd == -1 && stderr_fd == -1) {
            if (is_service) {
                ...
            } else {
                /* wait for both local and remote process */
                if ((!local_pid || local_status >= 0) && remote_status >= 0)
                    break;
            }
        }
```
```c
    if (!is_service && remote_status)
        return remote_status;
    return local_pid ? local_status : 0;
```

With `libqrexec/remote.c:131-137`:
```c
                if (hdr.len < sizeof(*status)) {
                    LOG(ERROR, "MSG_DATA_EXIT_CODE too short: %u < %zu",
                        hdr.len, sizeof(*status));
                    *status = 255;
                } else
                    memcpy(status, buf, sizeof(*status));
```

Two bugs follow directly:
1. **Exit-code forgery / masking of local failure (`remote_status = 256 * k`, `k != 0`, e.g., `256` / `0x00000100`)**:
   - Suppose `qrexec-client-vm` (or `qrexec-client -l`) runs a local program (`local_pid > 0`) that fails with a non-zero exit code (`local_status != 0`).
   - Normally, even if the remote peer reports `0`, `if (!is_service && remote_status)` is false and `qrexec_process_io()` returns `local_status` (non-zero).
   - If the compromised remote peer instead sends `MSG_DATA_EXIT_CODE` carrying `256` (`0x00000100`, or any non-zero multiple of 256):
     - `remote_status >= 0` (`process_io.c:231`) is true, so the loop terminates cleanly with no error log.
     - `if (!is_service && remote_status)` (`process_io.c:404`) evaluates to true (`256 != 0`), so `qrexec_process_io()` returns `256` and discards `local_status`.
     - `qrexec-client-vm` (`qrexec-client-vm.c:347`) and `qrexec-client` (`qrexec-client.c:432`) return `256` from `main()`, which Linux/POSIX `_exit()` truncates modulo 256 (`256 & 0xff == 0`) to exit status `0` (success).
   - Under Qubes OS defaults, `qvm-move` / `qvm-move-to-vm` (`qubes-core-agent-linux/qubes-rpc/qvm-copy:111-116`) and `qvm-move-to-vm.gnome` / `.kde` (`qvm-copy-to-vm.gnome:35-38,69-71`) run `qrexec-client-vm ... /usr/lib/qubes/qfile-agent ...` and delete the source files (`rm -rf -- "${SOURCE[@]}"` / `trap '[[ $? == 0 ]] && rm -rf -- "$@"' EXIT`) whenever `qrexec-client-vm` exits `0`. If `qfile-agent` fails locally (for example, the user clicks Cancel in Zenity/KDialog causing `EPIPE` -> `exit(32)` at `qfile-agent.c:45-48`, or `qfile-agent` hits a read/permission/protocol error and calls `gui_fatal` -> `exit(1)`), a compromised target qube sending `MSG_DATA_EXIT_CODE = 256` forces `qrexec-client-vm` to exit `0`, silently destroying the user's source files in the higher-trust qube.
2. **Signedness corruption on negative 32-bit values (`>= 0x80000000`, e.g., `-1` or `-256`)**:
   - Because `remote_status` is signed (`pid_t`, 32-bit `int`), values with bit 31 set make `remote_status < 0`, causing `process_io.c:231` (`remote_status >= 0`) to stay false after all FDs close, `process_io.c:355` (`remote_status == -1`) to misclassify the remote as still running, and `process_io.c:250` to log a spurious early-disconnect error when the vchan closes. Sending `-256` (`0xffffff00`) followed by vchan close breaks out at line 246 and also returns `-256`, which truncates to `0` and masks `local_status`.

### Preconditions under Qubes OS defaults and unverified assumptions
- Works under default Qubes OS configuration whenever a higher-trust qube runs `qvm-move` / `qvm-move-to-vm` / `qvm-move-to-vm.gnome` (or any `qrexec-client-vm ... <local_prog>` or `qrexec-client -l <local_prog>`) against a compromised target qube whose `qrexec-agent` (or data vchan endpoint) sends a crafted `MSG_DATA_EXIT_CODE` frame, and the local program exits non-zero (e.g., user cancels the move or `qfile-agent` fails).
- Note: a compromised target qube already has the ability to accept and discard files during a normal `qvm-move`; this bug specifically gives it the extra capability to trigger source-file deletion (`rm -rf`) even when the transfer was locally aborted/cancelled or failed in `qfile-agent`, and lets any untrusted peer forge exit status `0` across all `qrexec-client -l` / `qrexec-client-vm <local_prog>` callers despite local failure.
- Assumption not yet verified at runtime (source-only audit): none on the C truncation path (standard POSIX `_exit(status & 0xff)` on Linux).

### Decisive verification observation
Invoke `qrexec-client-vm` (or `qrexec-client -l`) with a local command that unconditionally exits non-zero (e.g., `exit 32`), connected to a test vchan peer that sends `MSG_DATA_STDOUT` EOF and `MSG_DATA_EXIT_CODE` with little-endian 32-bit value `256` (`0x00000100`). Observe the client process's `waitpid` exit status (`WEXITSTATUS`): on vulnerable code it is `0` despite the local command exiting `32`; after fixing (rejecting/clamping out-of-range `remote_status` to `1..255` or checking `(remote_status & 0xff) != 0`), the observed exit status is non-zero (`255` or `32`).

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` (635 rows) and `/srv/lanes/qubeswave/ref/tracker/`: **new** (zero prior matches for `remote_status`, exit-code modulo-256 masking, or `MSG_DATA_EXIT_CODE` range validation).

### r43 tree check
- `diff -u /srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/libqrexec/process_io.c /srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/libqrexec/process_io.c` returned empty (identical); `remote.c` and `qrexec.h` are also identical in `r43`. **r43 has the exact same vulnerable code.**

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-qrexec/libqrexec/process_io.c:qrexec_process_io`: top hits checked (`daemon/qrexec-daemon-common.c:select_loop`, `libqrexec/remote.c:handle_remote_data_v2`, `agent/qrexec-client-vm.c:main`, `agent/qrexec-agent-data.c:handle_data_client`, `daemon/qrexec-client.c:main`, `vchan-socket-proxy.c:data_loop`). None of the callers (`qrexec-client-vm.c:347`, `qrexec-daemon-common.c:496`, `qrexec-client.c:432`) mask or clamp the returned exit code; `remote.c:135` is the partner read site that fails to validate `0..255`.
- `qubesidx.py query --tree r44 -k 10 "remote exit code status return truncation modulo 256 masking local exit status"`: checked hits (`qubes-linux-utils/qrexec-lib/unpack.c:do_exit` exits with local error enum; `libqrexec/remote.c:send_exit_code` sends local `WEXITSTATUS`/`128+sig`; `daemon/qrexec-daemon.c:daemon__exit`; `qubes-app-linux-split-gpg/src/multiplex.c:sigchld_handler`). No independent cross-repo duplicate of this remote-exit-status masking bug was found outside `libqrexec/{process_io.c,remote.c}`.

### Confidence
- **high**: Completely deterministic, zero race conditions, directly traced across `qrexec.h`, `remote.c`, `process_io.c`, `qrexec-client-vm.c`, `qrexec-client.c`, `qfile-agent.c`, `qvm-copy`, and `qvm-copy-to-vm.gnome`.

---

## LEAD Q44-G-0039-02 | qubes-core-qrexec/libqrexec/process_io.c:37 | Peer-triggerable handle_vchan_error() calls exit(1) directly, bypassing qrexec-client -k domain kill, waitpid, and stdio blocking restoration

### Trust boundary and call chain
- **Trust boundaries**:
  1. `guest -> dom0` (`compromised guest -> dom0` `qrexec-client` process).
  2. `cross-qube RPC` (`compromised target qube -> calling qube` `qrexec-client-vm` process).
- **Exact call chain**:
  - `daemon/qrexec-client.c:423` (`handshake_and_go`, with `-k` / `-l` / inherited stdio) -> `daemon/qrexec-daemon-common.c:583` (`select_loop`) -> `daemon/qrexec-daemon-common.c:495` (`qrexec_process_io`) -> `libqrexec/process_io.c:322-331` (`handle_remote_data_v2` returns `REMOTE_ERROR`) -> `libqrexec/process_io.c:37-41` (`handle_vchan_error("read")` -> `exit(1)`).
  - Same via `agent/qrexec-client-vm.c:338,342` -> `agent/qrexec-agent-data.c:410` (`qrexec_process_io`).

### Attacker-controlled input, vulnerable code, and failure mechanics
Any untrusted remote peer on a data vchan can trigger `REMOTE_ERROR` in `handle_remote_data_v2()` on demand by sending a single 8-byte `struct msg_header` with an unknown `hdr.type` (`remote.c:139-142`) or with `hdr.len > max_len` (`remote.c:63-67`).

Verbatim code in `qubes-core-qrexec/libqrexec/process_io.c:37-41,155-157,322-332,386-402`:
```c
static _Noreturn void handle_vchan_error(const char *op)
{
    LOG(ERROR, "Error while vchan %s, exiting", op);
    exit(1);
}
```
```c
    set_nonblock(stdin_fd);
    if (!use_stdio_socket)
        set_nonblock(stdout_fd);
```
```c
        switch (handle_remote_data_v2(
                    ...)) {
            case REMOTE_ERROR:
                handle_vchan_error("read");
                break;
```

And in `qubes-core-qrexec/daemon/qrexec-client.c:423-429`:
```c
            rc = handshake_and_go(&params, NULL);
cleanup:
            if (kill && domname) {
                size_t l;
                qubesd_call(domname, "admin.vm.Kill", "", &l);
            }
```

Because `handle_vchan_error()` calls `exit(1)` directly inside `libqrexec-utils.so` instead of breaking to the cleanup epilogue and returning an error code to the caller, an untrusted peer sending 8 invalid bytes bypasses three cleanup operations:
1. **`qrexec-client -k` domain kill bypass**: `qrexec-client.c:425-428` (`qubesd_call(domname, "admin.vm.Kill", "", &l)`) never executes, allowing a compromised disposable or target qube invoked via `qrexec-client -k -d <vm>` to evade termination and remain running.
2. **Inherited dom0/VM stdio left `O_NONBLOCK`**: `process_io.c:155-157` sets `O_NONBLOCK` on inherited FDs `0` and `1` (which mutates the shared open file description of the caller's terminal or pipe). Because `close_stdin()` / `close_stdout()` (lines 386-387, which invoke `set_block(fd)` at `process_io.c:67`) are skipped, the dom0/VM parent shell or terminal retains `O_NONBLOCK` after `qrexec-client` / `qrexec-client-vm` exits, causing subsequent blocking `read()`/`write()` calls in the parent shell or terminal to fail with `EAGAIN`.
3. **Orphaned local child process**: when `local_pid > 0` (`qrexec-client -l` or `qrexec-client-vm ... <local_prog>`), `waitpid(local_pid, ...)` at `process_io.c:393` is skipped, leaving the local process running asynchronously after `qrexec-client` / `qrexec-client-vm` has already exited.

### Preconditions under Qubes OS defaults and unverified assumptions
- Leaving inherited FD `0`/`1` in `O_NONBLOCK` and orphaning `local_pid` apply under default Qubes OS whenever dom0 (`qrexec-client`, e.g., `qvm-run -p`) or a higher-trust qube (`qrexec-client-vm`) interacts with a compromised peer over a data vchan.
- The `qrexec-client -k` bypass applies to direct `qrexec-client -k -d <vm> <cmd>` invocations (without `-c`); note that `qrexec_policy_exec.py:317` invokes `qrexec-client -EWkd <target> -c ...`, which takes the `if (request_id)` branch (`qrexec-client.c:359-364`) rather than `handshake_and_go()`.
- No unverified assumptions on the code path; `qrexec-client.c` and `qrexec-client-vm.c` register no `atexit` handler to restore `O_NONBLOCK` or invoke `admin.vm.Kill`.

### Decisive verification observation
Run `qrexec-client -k -d <target>` (or `qrexec-client -d <target>` with blocking pipe/TTY on FD 0/1) against a test peer that sends an 8-byte `msg_header` with `type = 0xdeadbeef, len = 0`. Observe: (a) `qrexec-client` exits `1` without issuing `admin.vm.Kill` to `qubesd`, and (b) after `qrexec-client` exits, `fcntl(0, F_GETFL)` / `fcntl(1, F_GETFL)` on the parent's shared FD still has `O_NONBLOCK` set (whereas on clean exit `O_NONBLOCK` is cleared).

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** (prior audit note in `02-opus-hostile-verdict-lanes-5-6.md:132` discussed `txrx-vchan.c:handle_vchan_error` in a separate component; no prior report covers `process_io.c:handle_vchan_error` bypassing `qrexec-client -k`, `waitpid`, or `set_block` on inherited stdio).

### r43 tree check
- Identical in `r43` (`process_io.c` and `qrexec-client.c` have 0 diff between `r43` and `r44`).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-qrexec/libqrexec/process_io.c:handle_vchan_error` and `qubesidx.py query --tree r44 -k 10 "vchan error exit(1) skipping cleanup or leaving stdin stdout non-blocking"`:
  - Checked `daemon/qrexec-daemon.c:182` (`handle_vchan_error` — per-domain control daemon, registers `atexit` cleanup for sockets, does not modify inherited terminal `O_NONBLOCK`).
  - Checked `agent/qrexec-agent.c:365` (`handle_vchan_error` — system daemon).
  - Checked `agent/qrexec-client-vm.c:40` (`handle_vchan_error` — unused in `process_io.c`, same `exit(1)` pattern).
  - Checked `qubes-gui-daemon/gui-common/txrx-vchan.c:45` (`handle_vchan_error` — exits per-VM GUI daemon on vchan error; no inherited terminal `O_NONBLOCK` or `-k` cleanup).
  - The `-k` cleanup bypass and inherited stdio `O_NONBLOCK` corruption are specific to `libqrexec/process_io.c:handle_vchan_error`.

### Confidence
- **medium**: The mechanism is 100% deterministic from source, while severity is bounded because `-k` without `-c` is not used by `qrexec_policy_exec.py` and the default-configuration impact is parent terminal/pipe `O_NONBLOCK` corruption and child orphaning rather than code execution.

---

## LEAD Q44-G-0039-03 | qubes-core-qrexec/libqrexec/process_io.c:349 | Early MSG_DATA_EXIT_CODE with prefix_data invokes handle_input_v2() on fd -1, sending data after EOF and aborting on EBADF

### Trust boundary and call chain
- **Trust boundaries**: `guest -> dom0` (`qrexec-client -p <prefix> -d <guest>`) and `cross-qube RPC` (`qrexec-client-vm -p <prefix> <target> <svc>`).
- **Exact call chain**:
  - `daemon/qrexec-client.c:214-216,421-423` -> `daemon/qrexec-daemon-common.c:487-495` (`req.prefix_data` populated, `qrexec_process_io(&req, cmd)`) -> `libqrexec/process_io.c:322-368`.
  - Or `agent/qrexec-client-vm.c:194-196,338-343` -> `agent/qrexec-agent-data.c:403-410` -> `libqrexec/process_io.c:322-368`.

### Attacker-controlled input, vulnerable code, and failure mechanics
The remote peer controls when `MSG_DATA_EXIT_CODE` is sent on the data vchan. In `qrexec_process_io()`, `handle_remote_data_v2()` runs before `handle_input_v2()`.

Verbatim code in `qubes-core-qrexec/libqrexec/process_io.c:335-368`:
```c
            case REMOTE_EXITED:
                /* Remote process exited, we don't need any more data from
                 * local FDs. However, don't exit yet, because there might
                 * still be some data in stdin_buf waiting to be flushed.
                 */
                if (stdout_fd != -1) {
                    /* Send EOF */
                    struct msg_header hdr = { .type = stdout_msg_type, .len = 0, };
                    libvchan_send(vchan, &hdr, (int)sizeof(hdr));
                }
                close_stdout();
                break;
        }
        if (prefix.len > 0 || (stdout_fd >= 0 && fds[FD_STDOUT].revents)) {
            switch (handle_input_v2(
                        vchan, stdout_fd, stdout_msg_type,
                        &prefix, &remote_buffer, -1)) {
                case REMOTE_ERROR:
                    if (!is_service && remote_status == -1) {
                        /* Even if sending fails, still try to read remaining
                         * data, if any - especially the exit code. But don't
                         * send anything anymore.
                         */
                        LOG(ERROR, "Error while vchan send (handle_input stdout), reading remaining data");
                        close_stdout();
                    } else {
                        handle_vchan_error("send(handle_input stdout)");
                    }
                    break;
                case REMOTE_EOF:
                    close_stdout();
                    break;
            }
        }
```

If the remote peer sends `MSG_DATA_EXIT_CODE` (for example with status `0` or any non-`-1` value) before `prefix` has been transmitted:
1. `handle_remote_data_v2()` sets `remote_status` (e.g., `0`) and returns `REMOTE_EXITED`.
2. Lines 342-346 send `MSG_DATA_STDIN` EOF (`len = 0`) and call `close_stdout()`, setting `stdout_fd = -1`, **without clearing `prefix.len = 0`**.
3. Line 349 still evaluates `prefix.len > 0` as true and calls `handle_input_v2(vchan, -1, stdout_msg_type, &prefix, &remote_buffer, -1)` — violating `libqrexec/remote.h:59` (`Handle data from the specified FD (cannot be -1)`).
4. Inside `handle_input_v2()` (`libqrexec/remote.c:167-194`), the first iteration of the `while` loop sends `prefix` bytes over vchan *after* EOF was already sent and sets `prefix.len = 0`. On the second iteration (while the vchan still has ring space), `prefix_data->len == 0` so it executes `read(-1, buf, len)`, which fails with `EBADF` and returns `REMOTE_ERROR`.
5. Back in `process_io.c:355`, `!is_service && remote_status == -1` is false because `remote_status` was already set by `MSG_DATA_EXIT_CODE`, so line 362 calls `handle_vchan_error("send(handle_input stdout)")` -> `exit(1)`.
6. As a result, any buffered output still in `stdin_buf` is dropped, `remote_status` is overwritten with `1`, `waitpid(local_pid)` is skipped, `set_block()` on inherited FDs `0`/`1` is skipped, and `qrexec-client -k` cleanup is bypassed. (A matching bug occurs if `close_stdin()` runs with `exit_on_stdin_eof == true` while `prefix.len > 0`, which sets `stdout_fd = -1` without clearing `prefix.len`.)

### Preconditions under Qubes OS defaults and unverified assumptions
- Requires the caller to supply non-empty `-p` / `--prefix-data` to `qrexec-client` or `qrexec-client-vm` (opt-in feature; `qrexec-daemon.c:1258` passes `NULL`, and default Qubes RPC wrappers in `r44` do not pass `-p`, though `qrexec-client` and `qrexec-client-vm` expose `--prefix-data` for callers such as `qubesadmin`).
- Also requires the peer to send `MSG_DATA_EXIT_CODE` before `prefix` is drained (trivial on the first loop iteration since `handle_remote_data_v2()` executes before `handle_input_v2()`).

### Decisive verification observation
Invoke `qrexec-client -p "prefix\n" -d <target> ...` (or `qrexec-client-vm -p "prefix\n" ...`) against a test peer that immediately sends `MSG_DATA_STDOUT` data plus `MSG_DATA_EXIT_CODE = 0` right after handshake while keeping the vchan buffer open. Observe `qrexec-client` sending `MSG_DATA_STDIN` len 0 (EOF) followed by `MSG_DATA_STDIN` `"prefix\n"`, then aborting with `Error while vchan send(handle_input stdout), exiting` (exit code `1`) instead of cleanly finishing with exit code `0`.

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** (zero prior hits).

### r43 tree check
- Identical in `r43` (`process_io.c` and `remote.c` are identical between `r43` and `r44`).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-qrexec/libqrexec/process_io.c:qrexec_process_io` and `qubesidx.py query --tree r44 -k 10 "prefix data sent after EOF or closed stdout fd calling read on -1 EBADF"`:
  - Checked `libqrexec/remote.c:handle_input_v2` (sole consumer of `struct prefix_data`, explicitly documents `fd` cannot be `-1` in `remote.h:59`), `libqrexec/write-stdin.c:flush_client_data` (explicitly guards `if (fd == -1) return 0;`), `libqrexec/ioall.c:read_all`, `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop` (no `prefix_data` concept). No sibling variant elsewhere.

### Confidence
- **medium**: Deterministic source-level state-machine bug (`read(-1)` -> `EBADF` -> `exit(1)`), rated medium because `--prefix-data` is opt-in and impact is premature exit / dropped output / skipped cleanup rather than memory corruption or privilege escalation.

---

## LEAD Q44-G-0039-04 | qubes-core-qrexec/libqrexec/process_io.c:171 | close_stdin() retains buffered stdin_buf data, permanently disabling vchan-disconnect exit and hanging qrexec_process_io (known duplicate of EXP-U21, still unfixed)

### Trust boundary and call chain
- **Trust boundaries**:
  1. `guest -> dom0` (`qrexec-client` calling a guest, or forked `qrexec-daemon` `run_qrexec_to_dom0` serving a guest).
  2. `cross-qube RPC` (`qrexec-client-vm` calling a peer qube, or `qrexec-agent` child serving a peer qube).
- **Exact call chain**:
  - `daemon/qrexec-client.c:423` / `daemon/qrexec-daemon.c:1252` -> `daemon/qrexec-daemon-common.c:495` (`qrexec_process_io`) -> `libqrexec/process_io.c:171-193,216,246-255,297-302,318-319,333-334`.
  - Same via `agent/qrexec-agent-data.c:310,410`.

### Attacker-controlled input, vulnerable code, and failure mechanics
An untrusted peer floods vchan output/input data so `write_stdin()` hits `EAGAIN` and buffers bytes in `stdin_buf` (`buffer_len(stdin_buf) > 0`). When `stdin_fd` subsequently closes (`POLLHUP`/`POLLERR` at line 319, `local_pid` exit at line 216, or `WRITE_STDIN_ERROR` -> `REMOTE_EOF` at line 334), `close_stdin()` closes `stdin_fd` and sets `stdin_fd = -1` without freeing `stdin_buf`.

Verbatim code in `qubes-core-qrexec/libqrexec/process_io.c:171-193,246-255`:
```c
#define close_stdin() do {                                      \
    if (exit_on_stdin_eof) {                                    \
        ...                                                     \
        stdin_fd = stdout_fd = -1;                              \
    } else {                                                    \
        /* if stdin_fd was actually closed, set saved_stdin_fd  \
         * to -1 to avoid use-after-close */                    \
        if (close_stdio(stdin_fd, SHUT_WR, use_stdio_socket))   \
            saved_stdin_fd = -1;                                \
        stdin_fd = -1;                                          \
    }                                                           \
} while (0)
```
```c
        if (!libvchan_is_open(vchan) &&
                !libvchan_data_ready(vchan) &&
                !buffer_len(stdin_buf)) {
            bool all_closed = stdin_fd == -1 && stdout_fd == -1 && stderr_fd == -1;
            if (is_service || !(all_closed && remote_status >= 0)) {
                LOG(ERROR,
                    "vchan connection closed early (fds: %d %d %d, status: %d %d)",
                    stdin_fd, stdout_fd, stderr_fd, local_status, remote_status);
            }
            break;
        }
```

Because `flush_client_data(-1, stdin_buf)` (`libqrexec/write-stdin.c:32-33`) immediately returns `0` without clearing `stdin_buf`, `buffer_len(stdin_buf)` remains permanently `> 0`. Consequently:
- For `is_service == false` (client in dom0 or peer qube): if the remote peer disconnects the vchan without sending `MSG_DATA_EXIT_CODE` (or sends a negative `remote_status`), neither line 231 (`remote_status >= 0`) nor line 246 (`!buffer_len(stdin_buf)`) can ever be true, hanging the process indefinitely in 10 s `ppoll()` cycles.
- For `is_service == true` (dom0 or target-VM service worker): if the remote peer also stops reading the return vchan ring (so `have_vchan_buffer_space == false` and `stdout_fd` is not polled and stays `>= 0`) and then disconnects the vchan, neither line 221 (`stdout_fd == -1`) nor line 246 (`!buffer_len(stdin_buf)`) can ever be true, leaving the dom0 service worker process hung with up to `BUFFER_LIMIT` (50 MB) retained in `stdin_buf`.
- Additionally, line 298 (`!buffer_len(stdin_buf) && libvchan_data_ready(vchan) > 0`) becomes permanently false, adding a 10 s delay before draining already-ready vchan data if the peer stays connected.

### Preconditions under Qubes OS defaults and unverified assumptions
- Default Qubes OS configuration; requires a slow or early-closing local reader on `stdin_fd` so `stdin_buf` becomes non-empty before `close_stdin()`, followed by vchan disconnect without `MSG_DATA_EXIT_CODE` (or with `stdout_fd >= 0` and full return ring for services).
- Security impact is low/reliability-focused because a malicious peer can already keep a qrexec client or service worker open simply by not closing the vchan; however, the bug persists even after the peer closes the vchan (or, on the VM side without `@releaseDomain`, even after the peer qube is killed).

### Decisive verification observation
Fill the local stdout pipe of `qrexec-client` or `qrexec-client-vm` so `stdin_buf` buffers data, close the local reader (triggering `POLLERR`/`EPIPE` -> `close_stdin()`), and have the remote peer close the vchan without sending `MSG_DATA_EXIT_CODE`. Observe that `qrexec-client` / `qrexec-client-vm` fails to exit and remains blocked in 10 s `ppoll()` calls indefinitely (whereas adding `buffer_free(stdin_buf)` in `close_stdin()` causes immediate exit at line 246).

### Duplicate check
- **Already reported in prior internal audit (still unfixed in `r44` and `r43`)**: found in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies/README.md` (EXP-U21, 2026-12-13, held in tracker as `bug:low`, not yet upstreamed). Not listed in `history.tsv` QSBs.

### r43 tree check
- Identical in `r43` (`process_io.c` and `write-stdin.c` are identical between `r43` and `r44`).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-qrexec/libqrexec/process_io.c:qrexec_process_io` and `qubesidx.py query --tree r44 -k 10 "buffered stdin data not freed on close causing hang after vchan disconnect"`:
  - Checked `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:280-350` (`discard_buffers` / `data_loop`): explicitly resets `insiz = 0; outsiz = 0;` and breaks on `!libxenvchan_is_open(state->ctrl)` (not vulnerable to this variant).
  - Checked `libqrexec/write-stdin.c:35-59` (`flush_client_data`): returns `0` immediately on `fd == -1` without freeing `buffer` (partner function to this bug).

### Confidence
- **low** (for new security impact): Confirmed real and unfixed in both `r44` and `r43`, but already known from prior audit EXP-U21 and rated a low-impact reliability/resource-retention defect rather than a new security capability.
