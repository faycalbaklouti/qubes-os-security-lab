<!-- DRAFT, NOT QUEUED: tracker-only under the qubes-devel steer (non-security, found by fuzzing, no user
report). Kept ready in case the orchestrator decides to submit. Prose must be polished by the prose
model and checked by a clarity judge first. Target: QubesOS/qubes-core-qrexec, base main (also applies
to release4.3 as 9d50f597 on v4.3.15). -->

Title: process_io: drop buffered stdin data once stdin is closed [bug:low]

`qrexec-client` (and so `qvm-run --pass-io`) never exits if the program reading its output goes away while
output is still buffered, and the remote qube then dies without sending an exit code. It wakes up every
10 seconds and goes back to sleep until someone kills it.

`qrexec_process_io()` keeps the buffered data after `close_stdin()`, and its exit check for a closed vchan
waits for that buffer to drain, which can't happen once stdin is closed. A client also needs the remote exit
code for the "all done" exit, which never comes from a dead qube. This commit frees the buffer when stdin is
closed, since nothing can deliver it any more.

Reproducer in dom0:

```
qvm-start e2e-test
( qrexec-client -d e2e-test 'user:cat /dev/zero' < /dev/null; echo "exit $?" ) | (sleep 3; exit 0) &
sleep 6; qvm-kill e2e-test
sleep 60; pgrep -af 'qrexec-client -d e2e-test'
```

| client | stock 4.3.15 | 4.3.15 + this commit |
|---|---|---|
| dom0 `qrexec-client` after `qvm-kill` of the target | still running after 60 s, in `ppoll` | exits 9 s later (next poll timeout), status 255 |
| `qrexec-client-vm` in a qube after the target qube is killed | still running after 3 minutes | exits 10 s later, status 255 |

Tested on Qubes OS 4.3.2 (nested, Xen 4.19.6) with the stock signed packages and with packages built from
`v4.3.15` plus this commit, for dom0 (fc41) and for a fedora-44 template clone. Normal use still works the
same: exit codes, 5 MiB stdin and 20 MiB stdout checksums, a qube calling a dom0 service, an early-closing
reader while the qube stays alive, and `qvm-copy` of a 3 MiB file between two qubes. `./run-tests -v
qrexec/tests/socket` passes 125/125 with this commit, as it does without it.

<details><summary>Before: stock 4.3.15-1.fc41</summary>

(paste finding-01/poc/lab/k1-stock.log)

</details>

<details><summary>After: 4.3.15 + this commit</summary>

(paste finding-01/poc/lab/k1-patched.log)

</details>

<details><summary>Qube side, stock and with this commit</summary>

(paste finding-01/poc/lab-qube-side/vm-stock.log and vm-patched.log)

</details>

<details><summary>Regression with this commit</summary>

(paste finding-01/poc/lab/regression-patched.log)

</details>

Written with AI assistance.
