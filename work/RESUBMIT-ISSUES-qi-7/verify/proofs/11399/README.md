# QubesOS/qubes-core-qrexec#256: policy_pending bounds and signal-killed policy handlers

PR head: `0bc12b62`. Tested code: the PR commit applied to `v4.3.15` (lab commit `0ffb72a2`, `git patch-id` identical to the PR commit), built as `qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr256`. Stock: the official `qubes-core-qrexec-dom0-4.3.15-1.fc41`. See `BUILD.md`.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, Fedora 44 qubes with the stock agent. Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

## Setup

Script `t256.sh`, raw output `run.log`, daemon log excerpts `daemon-log-*.txt`, package swap log `swaplog-qrexec-256.log`.

- `e2e-l3-s256s` runs under the stock `qrexec-daemon` (`a6f5ca99...`); `e2e-l3-s256p` under the PR daemon (`099522ec...`, the hash of the binary in the PR RPM, read from `/proc/<pid>/exe`). The PR package was installed for 9 s under the host lock while `e2e-l3-s256p` started; stock was reinstalled (`rpm -V` clean).
- Both qubes have `guivm` set to `e2e-l3-gui`, whose `policy.Ask` service is a script that only sleeps, so a call with an `ask` rule (`test.L3Ask * @tag:e2e-l3 @tag:e2e-l3 ask`) stays pending and its handler process (forked by the qube's `qrexec-daemon`) stays alive. No dialog appears on the screen.

## Result

| Check | Stock 4.3.15 daemon | PR daemon |
|---|---|---|
| A: `qrexec-client-vm e2e-l3-b test.L3Ask` from the qube, then `kill -9` of the daemon's handler processes after 5 s | the caller is still waiting at 60 s (exit 124); nothing in the daemon log | the caller gets `Request refused` after 4 s (exit 126); log: `Handler for connection SOCKET13 killed by signal 9` |
| later normal call from the same qube | works | works |
| B: a dom0 client connects to `/var/run/qubes/qrexec.<qube>` and sends `MSG_SERVICE_CONNECT` with the unknown ident `L3UNMATCHED` (22 / 1 calls pending) | logs `Connection with ident SOCKET196 not requested or already handled`: the ident of an unrelated slot, not the one received | logs `Connection with ident L3UNMATCHED not requested or already handled` |

The second handler killed in A belonged to an earlier allowed call of the qube; the PR daemon logs it as `killed by signal 9, but the response (allow) was already sent`, stock says nothing.

Not covered: the out-of-bounds read itself needs all 256 `policy_pending` slots in use. Holding 256 `ask` calls open this way is not possible on a default dom0: each pending ask keeps a dom0 -> GuiVM `policy.Ask` connection, and dom0's `xen_gntalloc` limit (1024 pages, 33 per connection) is reached after about 30. B therefore ran with 22 (stock) and 1 (PR) pending calls, which shows the wrong-ident log line but not the read past the array. That case is covered by the PR's socket-backend tests only. While B ran, dom0's grant limit was exhausted for about 3 minutes (11:04 to 11:07 UTC), which may have made other dom0 -> qube calls on the host fail in that window.
