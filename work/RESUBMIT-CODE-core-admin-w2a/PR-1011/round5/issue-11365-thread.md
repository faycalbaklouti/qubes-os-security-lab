# Starting a clone of a qube with a manually set IP overwrites the running source qube's NetVM firewall rules [bug:low] #11365 [open] by faycalbaklouti at 2026-12-10T19:28:52Z
labels: C: core, needs diagnosis, pr submitted, C: networking, affects-4.3

### Qubes OS release

Qubes OS 4.3

### Brief summary

NetVM firewall entries in QubesDB are keyed only by IP address (`/qubes-firewall/<ip>/`). Because `qvm-clone` copies a qube's static `ip` property (and `qubesd` allows two qubes on the same NetVM to run with the same IP), starting a cloned qube overwrites the running source qube's firewall rules in `sys-firewall` while `qvm-firewall` in `dom0` still displays the source qube's original rules.

### Steps to reproduce

```sh
qvm-create --label red --template fedora-44-xfce vm-a
qvm-prefs vm-a ip 10.137.0.233
qvm-firewall vm-a del --rule-no 0
qvm-firewall vm-a add action=drop
qvm-start vm-a
qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000
# prints: action=drop

qvm-clone vm-a vm-b
qvm-firewall vm-b del --rule-no 0
qvm-firewall vm-b add action=accept
qvm-start vm-b
qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000
```

### Expected behavior

`qubesd` refuses to start a second qube on the same NetVM with an IP address already in use by a running qube (while still allowing `qvm-clone` to create the halted clone), and does not overwrite the running qube's `/qubes-firewall/<ip>/` entries.

### Actual behavior

`vm-b` starts alongside `vm-a` on `sys-firewall` and replaces `/qubes-firewall/10.137.0.233/0000` with `action=accept` while `vm-a` is still running and `qvm-firewall vm-a` still shows `action=drop`.

### Additional information

[live trace and PR link cut]

## comment by unman (MEMBER) at 2026-12-11T12:44:52Z

I think this is not the right target, and is poorly worded.

The real issue is WHY qvm-clone duplicates the IP address when that has
been manually set ("static IP" is just wrong - all qubes with netvm
set have static IP addresses).
qvm-clone on a qube with the default IP does not generate a clone with
the same IP.

When the ability to manually set IP address was introduced it was stated
that the IP could not be duplicated. This requirement is no longer
honored. Indeed, qvm-prefs IP allows multiple qubes with the same IP.

This is the root cause of this issue and should be addressed.


## comment by faycalbaklouti (NONE) at 2026-12-11T12:46:25Z

Fair points on both the wording ("manually set IP" rather than "static IP") and the root cause.

`qubesadmin/app.py:549-562` only skips `name`, `qid`, `template`, `active_template`, `label`, `uuid`, `installed_by_rpm`, and default properties, so `qvm-clone` copies any manually set `ip` or `ip6` onto the clone. On the `qubesd` side, `ip` and `ip6` in `qubes/vm/mix/net.py` have no uniqueness check at all, so `qvm-prefs` accepts duplicates too.

QubesOS/qubes-core-admin#1011 only kept halted duplicates allowed so an unmodified `qvm-clone` wouldn't break. I can open a `qubes-core-admin-client` PR so `qvm-clone` skips `ip` and `ip6`. On the `qubes-core-admin` side, I can tighten #1011 to reject duplicate IPs on the same NetVM even for halted qubes, while still loading existing `qubes.xml` duplicates safely.

Written with AI assistance.

## comment by marmarek (MEMBER) at 2026-12-11T12:50:12Z

> qvm-prefs IP allows multiple qubes with the same IP.

This should be okay, as long as they are not running at the same time. In fact, it may be desirable, for example if you have different versions of some network service, and want easy way to switch between them.

## comment by unman (MEMBER) at 2026-12-11T12:56:12Z

OK, but "reject duplicate IPs on the same NetVM" cant be right. IP
is not changed when the qube's netvm property is changed, so this would
not be sufficient to address the problem.

It could be that I am missing something in the use of manually set IP.


## comment by faycalbaklouti (NONE) at 2026-12-11T12:57:32Z

In #1011, the conflict check runs on `netvm` and `default_netvm` changes as well as on `ip`/`ip6`, `domain-pre-spawn`, and `attach_network`. Moving a running qube to a NetVM where another running qube already uses its IP is rejected. Moving a halted qube there still works, and starting it is refused while the other qube runs on that NetVM.

Two running qubes with the same manually set IP on different NetVMs stay allowed, because each NetVM has its own QubesDB and firewall namespace.

Written with AI assistance.

## comment by unman (MEMBER) at 2026-12-11T12:59:54Z

OK. But there is nothing to stop them from running at the same time.
So perhaps THAT is the root cause of this issue.

I continue to think that qvm-clone should not duplicate the IP address:
this is unexpected behavior.


## comment by marmarek (MEMBER) at 2026-12-11T13:04:03Z

> I continue to think that qvm-clone should not duplicate the IP address: this is unexpected behavior.

I don't think it's unexpected. Clone is supposed to make a copy of a qube, not "almost copy, except this and that". And yes, there are cases where a clone needs some "post-processing" to be usable at the same time, for example when they involve (PCI or other) devices, or (as seen here) manually set IP addresses.
