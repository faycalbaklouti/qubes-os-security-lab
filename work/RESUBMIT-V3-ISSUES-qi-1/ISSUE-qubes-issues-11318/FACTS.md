Issue: QubesOS/qubes-issues#11318, open, tag [sec:high]. Bug report template. Our PR carries the fix and is open: https://github.com/QubesOS/qubes-core-admin/pull/1000 . So the issue stays short and points to the PR.

Title (new): Disposables lose the firewall rules of their disposable template after qubesd restarts [sec:high]

Qubes OS release: R4.3, qubes-core-dom0 4.3.53-1 (current) and 4.3.55-1 (current-testing).

Security grounds (must open the Brief summary):
- Attacker: a compromised disposable (software running inside it). It controls only its own traffic.
- Boundary: the qube firewall, which the firewall qube (sys-firewall) enforces from outside the disposable. The user restricted network access by putting rules on the disposable template, for example a single drop rule to keep disposables for untrusted files offline.
- Precondition: a disposable template with non-default firewall rules, and qubesd restarting while its disposable exists. qubesd restarts on every reboot and on every qubes-core-dom0 update. Backup and restore of a named disposable also loses the rules. Rules set on the disposable template are a normal, opt-in configuration.
- Shown: on Qubes OS 4.3.2 with the signed qubes-core-dom0 4.3.55-1, a named disposable of a template whose only rule is drop listed accept after a qubesd restart, started with "0000 = action=accept" in the firewall qube, and 3 of 3 pings to the upstream qube got out. With the PR's commit: drop, 0 of 3.

What the user sees: qvm-firewall on the disposable shows the template's drop rule; after "systemctl restart qubesd" it shows the default accept rule, with no warning, and the disposable has full network access.
Who and when: anyone who restricts disposables through firewall rules on the disposable template; after a reboot, a qubes-core-dom0 update, or restoring a backup of a named disposable.

Steps to reproduce (tested in dom0, from the proof page; work-dvm and work-disp are new qubes, any template works):
qvm-create --class AppVM --template fedora-44-xfce --label red --prop template_for_dispvms=True work-dvm
qvm-firewall work-dvm add action=drop
qvm-firewall work-dvm del --rule-no 0
qvm-create --class DispVM --template work-dvm --label red work-disp
qvm-firewall work-disp list                 # drop
ls /var/lib/qubes/appvms/work-disp/         # no firewall.xml
sudo systemctl restart qubesd
qvm-firewall work-disp list                 # accept

Expected (observation): after the restart work-disp still lists the drop rule it got from work-dvm.
Actual (observation): work-disp has no firewall.xml and lists the default accept rule after the restart; once started, the firewall qube enforces accept.

Cause pointer (one permalink): the disposable copies the template's rules in memory but never saves them to firewall.xml: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L441
Workaround: set the rules on the disposable itself (qvm-firewall on the disposable saves firewall.xml). Disposables created before the fix keep the problem, so set their rules again too.
Affected releases: R4.3 (qubes-core-dom0 4.3.53-1 and 4.3.55-1 tested). Other releases not tested.
Fix: QubesOS/qubes-core-admin#1000 saves the copied rules when the disposable is created.
Proof page (live runs, logs, check-it-yourself commands): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__1000-r2/README.md
Decisive trace lines for one fold (from the proof page, signed 4.3.55-1 vs the commit):
| | signed 4.3.55-1 | with the commit |
| qvm-firewall <disposable> list after a qubesd restart | accept | drop |
| firewall qube QubesDB for the named disposable once it starts | 0000 = action=accept | 0000 = action=drop |
| ping from the named disposable to the upstream qube, 3 sent | 3 received | 0 received |
Not tested: real hardware (nested Qubes OS 4.3.2 system); traffic of a disposable that keeps running across the restart.
Disclosure sentence facts: the AI found the bug, ran the live tests and wrote this text; a person did not re-run the steps by hand. (Write the sentence as: "Written with AI assistance: <what the AI did and what was checked by hand>.")
