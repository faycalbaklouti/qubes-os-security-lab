# qubesd logs an exception when a temporary firewall rule ends on a qube that was removed

Tracker note, not a submission. Found on 14 Dec 2026 while re-testing QubesOS/qubes-core-admin#1000. No security impact shown: the only effect seen is two log entries.

## What breaks

A temporary firewall rule (`expire=`, "Allow full access for N min" in Qube Settings) arms a timer in qubesd. Removing the qube doesn't cancel it. At the rule's end the timer calls `Firewall._expire_rules()`, which tries to save `firewall.xml` in a directory that no longer exists. qubesd logs the error and an exception in the callback. The test showed no other effect.

## How to see it

In dom0 of Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.55-1, also seen with 4.3.55 plus the #1000 change):

```
qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= tmp-qube
qvm-firewall tmp-qube add --before 0 action=accept proto=icmp expire=+120
qvm-remove -f tmp-qube
# two minutes later:
journalctl -u qubesd --since "-3 min" | grep -E 'firewall save error|Exception in callback'
```

Observed (14 Dec, 19:47:33 UTC, signed 4.3.55-1; the same at 19:54:31 UTC with the patched package):

```
qubesd: ERROR: vm.test-ax: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~lufuoukn'
qubesd: ERROR: Exception in callback Firewall._expire_rules()
qubesd: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~lufuoukn'
qubesd: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-ax/firewall.xml~lufuoukn'
```

## Where #1000 touches it

With #1000, a disposable saves the rules it clones from its disposable template, and saving arms the timer of an inherited temporary rule. So a disposable that is removed before such a rule ends now produces the same two log entries. This was seen for `disp3091` at 19:54:51 UTC with the patched package. With the signed package nothing is logged for it, because there the cloned rule never gets a timer. The proof folder of the #1000 revision shows both cases in its second table.

## The patch

None written. The timer belongs to `qubes.firewall.Firewall`, and QubesOS/qubes-core-admin#999 reworks how qubesd arms it. A fix would cancel the pending timer when the qube is removed, or make `_expire_rules()` return when the directory of the qube is gone. It belongs with that rework or in its own change after it, not in #1000.

## Evidence

The logs of both runs are in the proof folder of the #1000 revision, `logs/run2/s1000x-stock.log` and `logs/run2/s1000x-patched.log`. The script is `scripts/s1000x.sh` there. Evidence tier: live, one nested Qubes OS 4.3.2 system (Xen in KVM, KSM on in the host and off in dom0). This is a functional observation and nothing here rests on timing. It was not run on real hardware.

Models used: finding and text by Claude Fable 5.2.
Written with AI assistance.
