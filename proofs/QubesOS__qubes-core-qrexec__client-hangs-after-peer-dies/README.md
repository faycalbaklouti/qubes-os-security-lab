# qrexec client never exits after the remote qube dies, if its local reader went away first

A qrexec client hangs when: the program that reads the client's output goes away while output is still buffered for it (for example `qvm-run -p vm 'cat big' | head -1`, once the pipe has filled), and the remote side then disappears without sending an exit code (the qube is killed or crashes, or its agent process is killed). The client wakes every 10 seconds until someone kills it. This affects dom0's `qrexec-client`, which `qvm-run --pass-io` uses, and `qrexec-client-vm` inside qubes.

This is a reliability bug, not a security issue. A remote qube that wants to keep a client waiting can already do that by never closing the connection, so the bug gives nobody a new capability. Only the calling process hangs, without spinning the CPU, and the dead qube's memory is released (`xl list` showed no leftover `(null)` domain). Nobody has reported it, so it stays in this repository as `bug:low` ([audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md)), with a 2-line fix.

| | |
|---|---|
| Component | `qubes-core-qrexec`, `libqrexec/process_io.c`, `qrexec_process_io()` |
| Versions | upstream `main` at `af105736` (4.4.2) and `v4.3.15` at `205db68a`, the version in Qubes OS 4.3.2 dom0 and in the `fedora-44-xfce` template |
| Configuration | default |
| Found by | the data-stream harness of the [13 December fuzzing round](../QubesOS__qubes-core-qrexec__parser-fuzzing-2026-12-13/README.md), whose livelock oracle stopped the input |

## Why it happens

`qrexec_process_io()` buffers data for the local output when the reader is slow. When the reader goes away (`POLLHUP` or `POLLERR`, a failed flush with `EPIPE`, or the local process exiting), `close_stdin()` closes the descriptor but leaves the buffer. Two conditions then prevent exit: a client also waits for the remote exit code, and the vchan-closed check waits for the buffer to drain. With the descriptor closed and the remote gone, neither condition can hold. The loop calls `ppoll()` every 10 s.

## Fix

Drop the buffered data when stdin is closed, because nothing can deliver it any more ([`patch/`](patch/), one patch each for `main` and `v4.3.15`, 2 added lines): `close_stdin()` calls `buffer_free(stdin_buf)` first. `buffer_free()` resets the buffer, so the second `close_stdin()` during cleanup is harmless, and no caller frees the buffer afterwards. A remote EOF is read only once the buffer is empty, because the receive path flushes first and stops reading while data is still buffered, so the fix can't drop data that could still be delivered.

## Reproducer

In dom0, with any test qube:

```text
qvm-create --class AppVM --template fedora-44-xfce --label red test-vm
qvm-start test-vm
( qrexec-client -d test-vm 'user:cat /dev/zero' < /dev/null; echo "exit $?" > /tmp/k1.rc ) | (sleep 3; exit 0) &
sleep 6; qvm-kill test-vm
sleep 60; pgrep -af 'qrexec-client -d test-vm'; cat /tmp/k1.rc   # 4.3.15: still there, no file; fixed: gone, "exit 255"
```

## Results

The live runs used a private Qubes OS 4.3.2 system in a KVM virtual machine (Xen 4.19.6-7, dom0 kernel 6.18.64-1.qubes.fc41), on a host with kernel samepage merging on. No result here depends on timing or memory accounting beyond the 10 s poll interval. dom0 side ([`poc/lab/`](poc/lab/)): the signed stock packages `qubes-core-qrexec{,-libs,-dom0}-4.3.15-1.fc41` against `4.3.15-1.fc41u21k1`, built from `v4.3.15` plus the fix with the package's own spec files in a Fedora 41 container ([`poc/rpms.sha256`](poc/rpms.sha256), build log [`poc/build_k1.log`](poc/build_k1.log)). The swap was logged and reverted to the stock packages with `rpm -V` clean ([`poc/lab/SWAP.log`](poc/lab/SWAP.log), [`poc/lab/final-package-state.txt`](poc/lab/final-package-state.txt)).

| dom0 packages | `qrexec-client` after `qvm-kill` |
|---|---|
| stock `4.3.15-1.fc41` | still running 60 s later, sleeping in `ppoll` with file descriptors 0 and 1 already closed; gone only after `kill` ([`k1-stock.log`](poc/lab/k1-stock.log)) |
| `4.3.15-1.fc41u21k1` | exited 9 s after the kill with status 255, logging `vchan connection closed early (fds: -1 -1 -1, status: -1 -1)` ([`k1-patched.log`](poc/lab/k1-patched.log)) |

```text
killing test-vm at 00:54:46
RESULT: qrexec-client STILL RUNNING 60 s after the qube was killed
    PID STAT     ELAPSED WCHAN                    CMD
   6784 S          01:08 poll_schedule_timeout.co qrexec-client -d test-vm user:cat /dev/zero
```

```text
killing test-vm at 01:01:23
2026-12-13 01:01:33.249 qrexec-client[7997]: process_io.c:253:qrexec_process_io: vchan connection closed early (fds: -1 -1 -1, status: -1 -1)
RESULT: qrexec-client exited 9 s after the qube was killed
qrexec-client exit status 255
```

Normal use with the fix ([`regression-patched.log`](poc/lab/regression-patched.log), the same checks on stock in [`regression-stock.log`](poc/lab/regression-stock.log)): dom0-to-qube output and exit code, a 5 MiB stdin checksum, a 20 MiB stdout checksum, a qube calling a dom0 service, and a reader that closes early while the qube stays alive. All five results matched.

Qube side, on a second boot of the same lab ([`poc/lab-qube-side/`](poc/lab-qube-side/)): a template clone with the patched qube packages (`4.3.15-1.fc44u21k1`, built the same way for Fedora 44, [`poc/rpms-fc44/`](poc/rpms-fc44/)) against the stock `fedora-44-xfce` template, with `qrexec-client-vm` calling a test service that streams `/dev/zero`.

| Client qube packages | `qrexec-client-vm` after the target qube is killed | `qvm-copy`, 3 MiB |
|---|---|---|
| stock `4.3.15-1.fc44` | still running 87 s after the kill, and still there in a direct check about 3 minutes after it, blocked in `evtchn_read`, no exit status ([`vm-stock.log`](poc/lab-qube-side/vm-stock.log)) | checksums match |
| `4.3.15-1.fc44u21k1` | exited 10 s after the kill with status 255 ([`vm-patched.log`](poc/lab-qube-side/vm-patched.log)) | checksums match |

In the stock qube the stuck client ended up in a blocking event-channel read rather than the 10 s poll: once the loop fails to exit, it keeps calling vchan functions on a dead peer. The fix removes the loop condition, so the client leaves at the vchan-closed check. The qube-side `.log` files transcribe console output because copying the logs failed before the lab was destroyed. The directory's own README says what was transcribed.

Harness ([`poc/harness-k1-corpus-replay.log`](poc/harness-k1-corpus-replay.log), [`poc/harness-k1-single-input.log`](poc/harness-k1-single-input.log), ASan and UBSan): the saved input ([`poc/k1-first-input.bin.hex`](poc/k1-first-input.bin.hex)) hits the hang on stock `main` and `v4.3.15` and not on the fixed trees. Replaying the 529-input campaign corpus gives 28 hanging inputs on stock `main` and 0 with the fix, with no sanitizer report either way.

Upstream's own socket test suite (`./run-tests -v qrexec/tests/socket`: the real agent, daemon and clients over `qubes-core-vchan-socket`, Fedora 41 container, run as an unprivileged user like upstream CI): 125 passed on stock `main` and 125 passed with the fix ([`poc/upstream-tests/`](poc/upstream-tests/)).

## Duplicate check

No report of this hang was found. QubesOS/qubes-issues#9884 (and #4433, closed as its duplicate) is a different hang, a blocking handshake read after the domain died; #7693 is about a disposable outliving its opener. Neither involves the buffered-output exit condition. The tracker's advisories 16, 17, 18, 31, 41 and 50 and the audit's open qrexec PRs don't touch this path.

## Limits

The audit alone wrote and tested the fix. No independent review. No bare-metal run was done.

## Files

| Path | What |
|---|---|
| `patch/` | the fix for `main` and for `v4.3.15` |
| `poc/lab/` | the dom0 scenario and regression scripts, their logs, the package swap log and the final package state |
| `poc/lab-qube-side/` | the qube-side setup, stock and patched logs (transcriptions, see its README) |
| `poc/upstream-tests/` | upstream's socket test suite on stock and fixed `main` |
| `poc/harness-k1-*.log`, `poc/k1-first-input.bin.hex` | the harness runs and the saved input |
| `poc/build_k1.log`, `poc/rpms-fc44/build_k1_vm.log`, `poc/*.sha256`, `poc/source-head.txt` | package builds, their hashes and the source commits |

RPMs aren't included. In the logs, `build-host-1` replaces the build host's name, `kvm-host-1` the lab host's name, `/srv/audit/qrexec-fuzz` the internal work path, and the test qubes carry role names (`test-vm`, `test-template`, `stock-a`, `stock-b`, `patched-a`, `patched-b`). Nothing else was changed.

Models used: finding by Claude Opus 5.5, patch by Claude Opus 5.5, package builds and live runs by Claude Opus 5.5, verification by Claude Opus 5.5, text by Claude Fable 5.1.

Written with AI assistance.
