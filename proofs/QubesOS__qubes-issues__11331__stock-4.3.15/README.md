# qrexec-daemon logs the wrong identifier for an unmatched connect message (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331). The fix is [QubesOS/qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256).

The commands in [run.txt](run.txt) ran once on 14 Dec 2026, as the normal dom0 user of Qubes OS 4.3.2 in a virtual machine, with the stock package `qubes-core-qrexec-dom0-4.3.15-1.fc41` from the R4.3 current repository. `connect.py` sends the qrexec daemon of sys-firewall a connect message for the identifier `UNMATCHED`, which no call is waiting for.

The daemon's log line names `SOCKET15` instead, an identifier left over in its table of pending calls:

```
qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET15 not requested or already handled
```

KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0); nothing here depends on it. [run.txt](run.txt) is the complete output.
