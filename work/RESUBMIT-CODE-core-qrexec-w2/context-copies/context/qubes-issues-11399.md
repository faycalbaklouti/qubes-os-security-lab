# qubes-issues#11399: qrexec-daemon: call waits forever if its policy handler is killed by a signal [bug:low]
author faycalbaklouti, state OPEN, labels ['C: core', 'P: minor', 'needs diagnosis', 'pr submitted', 'affects-4.3']

### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1.fc41`). The code is the same on `main` (`af10573692`).

### Brief summary

If the handler process that `qrexec-daemon` forks to get the policy decision for a call is killed by a signal (SIGKILL, the OOM killer) before it answers, the daemon never answers the calling qube. The caller keeps waiting and the `policy_pending` slot is never freed.

`reap_children()` in `daemon/qrexec-daemon.c` skips any child that didn't exit normally (`if (!WIFEXITED(status)) continue;`, line 822), so it neither sends `MSG_SERVICE_REFUSED` nor clears the slot.

Only something in dom0 can kill that process, so this is a reliability bug, not a security one. Split out of #11331.

### Steps to reproduce

1. In dom0, add a rule such as `test.Ask * work personal ask` to a file in `/etc/qubes/policy.d/`.
2. In `work`, run `qrexec-client-vm personal test.Ask` and leave the confirmation prompt unanswered.
3. In dom0, kill the handler, which is a child of the qube's `qrexec-daemon`: `sudo pkill -9 -P "$(pgrep -f 'qrexec-daemon .* work ' | head -1)"`.
4. Watch the call in `work`.

### Expected behavior

The call fails with `Request refused`, the slot is freed, and the daemon logs that the handler was killed.

### Actual behavior

The call in `work` is still waiting after 60 seconds and nothing is logged. Later calls from the same qube still work.

### Additional information

Seen live on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), stock daemon next to a build with the fix from QubesOS/qubes-core-qrexec#256. In that run the GuiVM's `policy.Ask` service was replaced by a script that only sleeps, so the call stayed pending without a dialog on screen. With an actual dialog left open the behavior should be the same, but that wasn't tested.

```text
stock: caller exit=124 after 60 s (124 = still waiting at 60 s)
PR:    caller exit=126 after 4 s
         out: Request refused
         qrexec-daemon.c:848:reap_children: Handler for connection SOCKET13 killed by signal 9
```

Script, raw output and build details: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md

Fix: QubesOS/qubes-core-qrexec#256. It also covers #11331.

Written with AI assistance.


## Comments
