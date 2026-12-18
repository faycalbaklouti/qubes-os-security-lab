# A net qube with about 250 or more connected qubes can't start

Found while setting up a 316-qube Qubes OS 4.3.2 lab for QubesOS/qubes-core-admin#1046 (REV-1046-BEN-20261218, 18 Dec).
Non-security (a net qube that can't start is a local availability problem the user caused by creating many qubes).
No user report found (GitHub search on qubes-issues for "connected-ips", 18 Dec: 5 issues, none about this limit);
this is a tracker note, not a submission.

## What breaks
When a net qube starts, qubesd writes the IP addresses of every qube that uses it as its net qube, running or not,
into one QubesDB key, `/connected-ips` (`NetVMMixin.reload_connected_ips()`, qubes/vm/mix/net.py, the same code on
release4.3 d092db8b and main fb2b66d8). QubesDB refuses a value longer than 3072 bytes (`QDB_MAX_DATA`,
qubes-core-qubesdb include/qubesdb.h:93). So with enough connected qubes the write raises, and the start fails:

    ERROR: vm.sys-firewall: Start failed: (0, 'Error')
      File "/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py", line 564, in reload_connected_ips
        self.untrusted_qdb.write("/connected-ips", " ".join(connected_ips))
    qubesdb.Error: (0, 'Error')

In the lab, 309 qubes with an IP used sys-firewall, and the list was 3849 bytes. sys-firewall failed at boot
(<email>) and on every `qvm-start sys-firewall`; the preloaded disposable (net qube
sys-firewall) failed too. With IPv4 addresses like 10.137.0.N (11-13 characters plus a space), the limit is reached at
about 230-280 connected qubes.

## How to see it
On a test system: create about 300 AppVMs with the default net qube, then restart the net qube (or reboot).
The R4.4 lab of PERF-QUBESD-STARTUP-20261217 probably didn't show it because its sys-firewall was already running
before the qubes were added and was never restarted (not checked).

## State
Logs: lab dir results/lab-r43/ (prep2.log, the qubesd journal of the sessions) on the lab host. No patch written
(this lane changes no code). Possible directions for whoever picks it up: split the list over several keys, or let
the net qube read the connected IPs another way; the consumer is qubes-firewall's anti-spoofing in the net qube.
