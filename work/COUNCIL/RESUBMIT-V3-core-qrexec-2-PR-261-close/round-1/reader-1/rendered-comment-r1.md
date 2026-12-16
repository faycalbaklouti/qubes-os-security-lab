I'm closing this PR without merging it because it breaks qrexec for qubes running older agents. On 16 December I tested a reworked version in dom0 with the official 4.3.15 agent in the target qube: a call from another qube with a 4,500-byte argument made the target's qrexec-daemon exit, leaving the target without qrexec until restart. I didn't test this branch (2e2737bf) in that run, but it probably behaves the same because it too sends the command line to the agent in parts. With the official dom0 packages only the caller loses qrexec; with this change the caller can disable qrexec in another qube. Different versions in dom0 and templates are normal during updates and when templates update later. I was wrong to say the official packages handled long dom0 command lines: the earlier `qvm-run` test sent the command to `qubes.VMShell` on standard input. On 16 December `qrexec-client -d` with a 5013-byte command line made the official 4.3.15 daemon exit. QubesOS/qubes-issues#11377, which tracks the underlying bug, stays open.

```
# change in dom0, official 4.3.15 agent in the target: a 4,500-byte call from another qube
qrexec-daemon[3582251]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting
# official 4.3.15 packages: qrexec-client -d with a 5013-byte command line
qrexec-daemon[3581821]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting
```

Full log: PROOF_URL

Written with AI assistance: Claude Opus 5.5 ran the 16 December tests on a bare-metal Qubes OS 4.3.2 machine and wrote this comment, a second model cut it, and nothing was checked by hand.
