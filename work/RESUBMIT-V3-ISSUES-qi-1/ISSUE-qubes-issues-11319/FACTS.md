Issue: QubesOS/qubes-issues#11319, open, tag [sec:mid]. Bug report template. Our PR carries the fix and is open (maintainer review in progress): https://github.com/QubesOS/qubes-core-admin/pull/999 . So the issue stays short and points to the PR.

Title (new): Temporary firewall rules stay enforced after they expire if qubesd restarts first [sec:mid]

Qubes OS release: R4.3, qubes-core-dom0 4.3.53-1.

Security grounds (must open the Brief summary):
- Attacker: a compromised qube. It controls only its own traffic and needs no exploit.
- Boundary: the qube firewall, enforced from outside the qube by its firewall qube (sys-firewall). The user gave the qube a temporary accept rule (qvm-firewall ... expire=, or "Allow full access for ..." in Qube Settings) that should end at a set time.
- Precondition: the user set a temporary rule (opt-in), and qubesd restarted before the rule expired. A qubes-core-dom0 update restarts qubesd. The same happens when a disposable inherits a temporary rule from its disposable template.
- Shown: on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53-1, the expired accept rule was still in the firewall qube's QubesDB 8 s after its expiry time and 3 of 3 pings passed, while qvm-firewall in dom0 listed only the drop rule. In a separate run with a 40 s rule it was still enforced 10 minutes after expiry.

What the user sees: qvm-firewall shows the qube as blocked (only the drop rule), but the firewall qube still applies the expired accept rule, so the qube keeps network access with no time limit.

Steps to reproduce (tested in dom0, case A of the proof page; test-work is a running qube whose net qube is the firewall qube test-fw, and test-up is the net qube of test-fw at 10.137.0.11 in the run; put in the addresses of your system):
qvm-firewall test-work reset
qvm-firewall test-work add action=accept proto=icmp expire=+100
qvm-firewall test-work add action=drop
qvm-firewall test-work del --rule-no 0
sudo systemctl restart qubesd
# wait until the rule's expiry time has passed, then:
qvm-firewall test-work list
qvm-run -q -p --no-gui -u root test-fw "qubesdb-multiread /qubes-firewall/$(qvm-prefs test-work ip)/"
qvm-run -q -p --no-gui -u root test-work 'ping -c 3 -W 1 10.137.0.11'

Expected (observation): after the expiry time the firewall qube has only the drop rule and the pings fail.
Actual (observation): qvm-firewall lists only drop, but the firewall qube still has "0000 = action=accept proto=icmp" and 3 of 3 pings are answered.

Cause pointer (one permalink): the expiry timer is started only when the rules are saved, not when they are loaded after a restart or copied into a disposable: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/firewall.py#L558-L560
Workaround: after a qubesd restart, save the qube's rules again (for example add a drop rule and delete rule 0); the firewall qube then gets only the drop rule.
Affected releases: R4.3 (4.3.53-1 tested). Other releases not tested.
Fix: QubesOS/qubes-core-admin#999 starts the expiry timer when rules are loaded and when they are copied into a disposable.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__999/README.md
Decisive trace lines for one fold (stock 4.3.53-1, case A, 8 s after expiry, from the proof page):
$ qvm-firewall test-work list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
  0000 = action=accept proto=icmp
  0001 = action=drop
  policy = drop
PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
Not tested: a reboot (by the code it has the same effect if the qube starts again before the rule expires); traffic other than ICMP echo.
Disclosure sentence facts: the AI found the bug, ran the live tests and wrote this text; a person did not re-run the steps by hand.
