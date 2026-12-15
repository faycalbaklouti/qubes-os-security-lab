### Qubes OS release

R4.3 (qubes-core-dom0 4.3.53; the code is the same on qubes-core-admin `main`)

### Brief summary

A temporary firewall rule ("Allow full access for N min", or `qvm-firewall ... expire=`) stays in force after a suspend for as long as the machine slept, up to the time it had left, while `qvm-firewall` and Qube Settings already show it as ended. The expiry timer runs on the monotonic clock, which stops during suspend. Fix and test traces: QubesOS/qubes-core-admin#NNN.

### Steps to reproduce

1. Give a qube that normally has restricted network access a temporary rule: `qvm-firewall <qube> add --before 0 accept expire=+600`.
2. Suspend the system right away, and resume it more than 10 minutes later.
3. Right after resume, compare `qvm-firewall <qube> list` with what its net qube enforces: `qvm-run -p -u root <netvm> "qubesdb-multiread /qubes-firewall/$(qvm-prefs <qube> ip)/"`.
4. From the qube, connect to a host its permanent rules block.

### Expected behavior

The temporary rule ends at its end time. After resume, the net qube no longer allows the qube's traffic beyond its permanent rules.

### Actual behavior

`qvm-firewall <qube> list` no longer lists the temporary rule, but the net qube still has `action=accept` for the qube, and connections to blocked hosts work, until the time that was left at suspend has passed again in awake time. In a test with a 6-minute suspend while about 7 minutes were left, blocked UDP, DNS and TCP traffic left the firewall qube for 364 s after the rule's end time.

### Additional information

`qubes/firewall.py` schedules the end with `loop.call_later()` (event loop clock, `CLOCK_MONOTONIC`, frozen during suspend), while `Expire.expired` compares with the wall clock, and `internal.SuspendPost` does not re-check the timers. Workaround: `qvm-firewall --reload <qube>` after resume. Related: #11319 (the same timer is lost when qubesd restarts).

Written with AI assistance.
