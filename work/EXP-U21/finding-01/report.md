# finding-01: qrexec client never exits after the remote qube dies, if its local reader went away first

A qrexec client (dom0's `qrexec-client`, which `qvm-run --pass-io` uses, and the client side in qubes)
keeps running forever when two things happen in this order during a call:

1. the program reading the client's output goes away while output is still buffered for it
   (for example `qvm-run -p vm 'cat big' | head -1`, once the pipe has filled), and
2. the remote side then disappears without sending an exit code (the qube is killed or crashes,
   or its qrexec-agent process is killed).

Instead of exiting, the client wakes up every 10 seconds and goes back to sleep until someone kills it.

This is a reliability bug, not a security issue. A remote qube that wants to keep a client waiting can
already do that by never closing the connection, so the bug gives no new capability to anyone. Only the
calling process hangs. It does not spin the CPU and does not keep the dead qube's memory: the stuck
dom0 client is the vchan server, sharing its own pages, so `xl list` showed no leftover `(null)` domain.

| | |
|---|---|
| Component | `qubes-core-qrexec`, `libqrexec/process_io.c` (`qrexec_process_io()`) |
| Versions | upstream `main` `af105736` (4.4.2) and `v4.3.15` `205db68a`, the version in Qubes OS 4.3.2 dom0 and the fedora-44 template |
| Attacker / victim | none; a killed or crashed remote qube, or a buggy service, leaves the caller hanging |
| Configuration | default |
| Severity | low (reliability). No security impact. |
| Evidence tier | live on a nested Qubes OS 4.3.2 lab (KSM on at L0) with the stock signed packages vs packages built from `v4.3.15` plus the fix; plus harness (ASan/UBSan, libFuzzer) before/after |
| Found by | EXP-U21 harness H2 (`h2_process_io`), whose livelock oracle stopped the input |
| Duplicate check | no report found. qubes-issues#9884 (and #4433, closed as its duplicate) is a different hang: a blocking handshake read after the domain died. qubes-issues#7693 is about a disposable outliving its opener. Neither involves the buffered-stdin exit condition. |
| Upstream | tracker-only (fuzzing/code analysis, no user report), per the qubes-devel steer |

## Why it happens

`qrexec_process_io()` buffers data for the local output in `stdin_buf` when the reader is slow. When the
reader goes away (`POLLHUP`/`POLLERR`, a failed flush with `EPIPE`, or the local process exiting),
`close_stdin()` closes the descriptor but leaves the buffer. Two exit conditions then can't become true:

```c
/* process_io.c, "if all done": a client also needs the remote exit code */
if ((!local_pid || local_status >= 0) && remote_status >= 0)
    break;
...
/* process_io.c, vchan closed: waits for the stdin buffer to drain */
if (!libvchan_is_open(vchan) &&
    !libvchan_data_ready(vchan) &&
    !buffer_len(stdin_buf)) {
```

The buffer can never drain because its descriptor is closed, and no exit code arrives because the remote
is gone, so the loop keeps calling `ppoll()` with its 10 s timeout.

## Fix

Drop buffered stdin data when stdin is closed, because nothing can deliver it any more
(`patch/0001-process_io-drop-buffered-stdin-data-{main,v4.3.15}.patch`, 2 added lines):

```diff
 #define close_stdin() do {                                      \
+    /* Data buffered for stdin can never be delivered now */    \
+    buffer_free(stdin_buf);                                     \
     if (exit_on_stdin_eof) {                                    \
```

`buffer_free()` resets the buffer (`buffer_init()`), so the extra `close_stdin()` in the cleanup at the end
of `qrexec_process_io()` is harmless, and no caller frees `stdin_buf` after `qrexec_process_io()`.
`close_stdin()` runs only when the data can no longer reach the local side: after `POLLHUP`/`POLLERR`, a
failed flush, the local process exiting, or the final cleanup. A remote EOF is read only once the buffer is
empty, because `handle_remote_data_v2()` flushes first and stops reading while data is still buffered.

## Reproducer (dom0, any test qube)

```
qvm-create --class AppVM --template fedora-44-xfce --label red e2e-test
qvm-start e2e-test
( qrexec-client -d e2e-test 'user:cat /dev/zero' < /dev/null; echo "exit $?" ) | (sleep 3; exit 0) &
sleep 6; qvm-kill e2e-test
sleep 60; pgrep -af 'qrexec-client -d e2e-test'     # 4.3.15: still there; fixed: gone, "exit 255"
```

## Evidence

Live, nested Qubes OS 4.3.2 lab (dom0 `qubes-core-qrexec{,-libs,-dom0}`, Xen 4.19.6-7, KSM on at L0),
`poc/lab/k1-stock.log` and `poc/lab/k1-patched.log`:

| dom0 packages | qrexec-client after `qvm-kill` |
|---|---|
| stock `4.3.15-1.fc41` (signed) | still running after 60 s, state `S` in `ppoll` (syscall 271), fds 0 and 1 already closed; gone only after `kill` |
| `4.3.15-1.fc41u21k1` (v4.3.15 + fix, built with the spec in a Fedora 41 container) | exited 9 s after the kill with status 255, logging `vchan connection closed early (fds: -1 -1 -1, status: -1 -1)` |

The 9 s is the existing 10 s poll interval in which the client notices the dead peer.

Normal use with the fix, `poc/lab/regression-patched.log` (same checks on stock in
`poc/lab/regression-stock.log`): dom0 to qube output and exit code, 5 MiB stdin and 20 MiB stdout
checksums, a qube calling a dom0 service (dom0 runs `process_io` as the service side), and an early-closing
reader while the qube stays alive. All five give the same result on stock and patched.

Qube side, second lab (`poc/lab-qube-side/`): a template clone with the patched qube packages
(`qubes-core-qrexec{,-libs,-vm,-vm-selinux}-4.3.15-1.fc44u21k1`) against stock `fedora-44-xfce`
(`4.3.15-1.fc44`), same scenario with `qrexec-client-vm` calling a test service that streams `/dev/zero`:

| client qube packages | `qrexec-client-vm` after the target qube is killed | qvm-copy, 3 MiB |
|---|---|---|
| stock `4.3.15-1.fc44` | still running about 3 minutes later, state `S`, blocked in `evtchn_read`, no exit status | checksums match |
| `4.3.15-1.fc44u21k1` | exited 10 s after the kill with status 255, `vchan connection closed early (fds: -1 -1 -1, status: -1 -1)` | checksums match |

In the stock qube the stuck client ended up in a blocking event-channel read rather than the 10 s poll: once the
loop fails to exit, it keeps calling vchan functions on a dead peer. The fix removes the loop condition, so the
client leaves at the vchan-closed check. The qube-side `.log` files are transcriptions of the printed run output
(see that directory's README for why).

Harness (`poc/harness-k1-*.log`, ASan/UBSan): the saved input `poc/k1-first-input.bin` hits the hang on
stock `main` and `v4.3.15` and not on the fixed trees; replaying the 529-input H2 campaign corpus gives
28 hanging inputs on stock `main` and 0 with the fix, with no sanitizer reports either way.

Upstream's own socket test suite (`./run-tests -v qrexec/tests/socket`: the real agent, daemon and clients over
`qubes-core-vchan-socket` `e1da6dac`, Fedora 41 container, run as an unprivileged user like upstream CI):
125 passed on stock `main` (`af105736`) and 125 passed with the fix (`b62851da`), `poc/upstream-tests/`.
