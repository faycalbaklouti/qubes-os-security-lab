# OpenBSD template, drop 1: the update check never runs with dom0's default settings, so dom0 never shows pending updates

Kind: bug, mid (a parity gap that hides pending security patches from the Qubes updater). Not a security claim of
its own; it is the reason the missing base patches stay unnoticed. Kept as a tracker note; the report on the
base patches mentions it in one paragraph.

## What breaks

A Linux qube checks for updates five minutes after boot and every two days, and tells dom0 through
`qubes.NotifyUpdates`. dom0 then marks the template as having updates and the Qubes updater offers it.

The OpenBSD agent has the same check (`rc.d/qubes_update_check`, `upgrades-status-notify`), but it starts only when
qubesdb holds `/qubes-service/qubes-update-check = 1`. With dom0's default settings that key does not exist:
dom0 writes it only as `0`, and only when the global `check_updates_vm` is switched off. The Linux agent treats a
missing key as "on" (`qubes-update-check` is in its default-enabled lists); the OpenBSD agent treats it as "off".

So in a stock setup no OpenBSD qube ever runs the check, dom0 never gets `updates-available` for the OpenBSD
template, and the updater stays silent about it. For drop 1 this matters more than usual, because the template
ships with no base patch installed (see the note on the missing errata).

## How to see it

Nested Qubes OS 4.3.2 lab, dom0 `qubes-core-dom0-4.3.53`, `qubes-prefs check_updates_vm` = `True`, one Linux app
qube and one OpenBSD app qube started a few minutes apart:

```
$ qubes-prefs check_updates_vm
True
$ qubesdb-read -d linux-test /qubes-service/qubes-update-check
Failed to read /qubes-service/qubes-update-check
$ qubesdb-read -d obsd-test /qubes-service/qubes-update-check
Failed to read /qubes-service/qubes-update-check

linux-test$ systemctl is-active qubes-update-check.timer
active

obsd-test# grep -h update_check /var/log/qubes/qubes-late.log | tail -1; pgrep -lf qubes-update-check-loop; echo "update check loop running: rc=$?"
Mon Dec 14 11:54:41 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
update check loop running: rc=1

$ qvm-features openbsd-8 updates-available      # dom0: prints nothing, the feature is not set
```

In the code: `rc_pre` of `/etc/rc.d/qubes_update_check` and the loop in `qubes-late-start` both test
`= 1` / `!= 1`. The comment at the top of `qubes_update_check` says "dom0 turns it on by default", which is the
assumption that does not hold. dom0 side: `qubes/vm/qubesvm.py` sets `service.qubes-update-check` to false for
new qubes only when `check_updates_vm` is off, and sets nothing otherwise. Linux side:
`vm-systemd/qubes-sysinit.sh` has `qubes-update-check` in its default-enabled lists for templates, app qubes and
net qubes (not for disposables).

## With the service switched on by hand

```
$ qvm-service obsd-test qubes-update-check on        # dom0, then the qube was restarted
```

From the qube's `/var/log/qubes/qubes-late.log` and `/var/log/messages` after that:

```
Mon Dec 14 12:10:02 UTC 2026 start qubes_update_check (qubesdb after 2 s)
qubes_update_check(ok)
Dec 14 12:20:52 openbsd-8 qubes-update-check: told dom0: updates-available=1
```

The check ran five minutes after boot and reported pending updates. Counted in a network qube placed in front of
the OpenBSD qube, all it sent in those 13 minutes was DNS and HTTPS to `cdn.openbsd.org`:

```
udp . 10.139.1.1 . 53       counter packets 92 bytes 5612
tcp . 151.101.23.52 . 443   counter packets 90 bytes 4680      # cdn.openbsd.org
tcp . 146.75.43.52 . 443    counter packets 2 bytes 104
```

(dom0 did not set the template's flag from this call, because the template itself was running for another test at
that moment and dom0 then waits for the template's own report. Run in the template, the same script sets it; see
the update log.)

## Fix

Treat a missing key as on, as the Linux agent does for templates, app qubes and net qubes. A sketch, two one-word
changes (a disposable would need the `/qubes-vm-type` exception the Linux agent has):

```
/etc/rc.d/qubes_update_check, rc_pre:
-	[ "$(/usr/local/bin/qubesdb-read /qubes-service/qubes-update-check 2>/dev/null)" = 1 ]
+	[ "$(/usr/local/bin/qubesdb-read /qubes-service/qubes-update-check 2>/dev/null)" != 0 ]

/usr/local/libexec/qubes/qubes-late-start:
-	if [ $s = qubes_update_check ] && [ "$(/usr/local/bin/qubesdb-read /qubes-service/qubes-update-check 2>/dev/null)" != 1 ]; then
+	if [ $s = qubes_update_check ] && [ "$(/usr/local/bin/qubesdb-read /qubes-service/qubes-update-check 2>/dev/null)" = 0 ]; then
```

Not built into a package here. The effect of the check itself was shown by switching the service on in dom0
(`qvm-service <qube> qubes-update-check on`), which is also the workaround for testers.

## Evidence

- `logs/18-live-services-on.log`, `logs/13-live-appvm.log`, `logs/12-live-template.log`.
- Tier: live (nested Qubes OS 4.3.2, KSM on at L0) and source for the two default lists.
