I'm closing this pull request without merging it, because it breaks qrexec for a qube that still runs an older agent. On 16 December I put a reworked version of this change in dom0 on a bare-metal Qubes OS 4.3.2 machine, with the official 4.3.15 agent in the target qube, and a call with a 4,500-byte argument from another qube made the target's qrexec-daemon exit, so the target had no qrexec until it was restarted. I didn't run this branch (head 2e2737bf) in that test, but it probably behaves the same, because it also sends the command line to the agent in parts. With the official dom0 packages such a call makes only the calling qube lose qrexec, while with the change one qube can make another lose it, and a dom0 and templates with different versions are normal during an update and for qubes whose templates update later. The description is also wrong that long dom0 command lines already worked with the official packages: the earlier run used `qvm-run`, which passes the command to `qubes.VMShell` on standard input, and on 16 December `qrexec-client -d` with a 5013-byte command line made the official 4.3.15 daemon exit. QubesOS/qubes-issues#11377, which tracks the underlying bug, stays open.

```
# change in dom0, official 4.3.15 agent in the target: a 4,500-byte call from another qube
qrexec-daemon[3582251]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting
# official 4.3.15 packages: qrexec-client -d with a 5013-byte command line
qrexec-daemon[3581821]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting
```

Full log: PROOF_URL
