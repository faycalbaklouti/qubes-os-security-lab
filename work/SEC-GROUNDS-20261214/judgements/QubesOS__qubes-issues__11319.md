# QubesOS/qubes-issues#11319

qubes-core-admin: temporary expire= firewall rules stay active in sys-firewall after qubesd restart [sec:mid]

Decision: changed (security grounds added to the first lines).

Inserted text:

A temporary rule is how a user lets a firewalled qube online for a few minutes, and the rules are enforced in sys-firewall, outside the qube. After a `qubesd` restart or a reboot before the rule expires, software in the qube keeps the access the rule gave with no time limit, while `qvm-firewall` shows it as blocked. The run below (nested 4.3.2 lab) shows `qvm-firewall` listing `0 drop` while sys-firewall still has `action=accept` and a ping from the qube gets through.
