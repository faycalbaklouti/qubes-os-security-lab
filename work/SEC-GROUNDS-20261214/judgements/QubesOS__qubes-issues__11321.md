# QubesOS/qubes-issues#11321

qubesagent/firewall.py: runtime firewall tightening compares port ranges as strings and skips portless conntrack flows [sec:mid]

Decision: changed (security grounds added to the first lines).

Inserted text:

These rules are enforced in sys-firewall, outside the qube, so they should hold even when software in the qube is hostile. Here a connection the qube opened before the change keeps working until it ends, so a compromised qube keeps a channel the user has just blocked. The run below (nested 4.3.2 lab) shows the port-18080 entries still in sys-firewall's conntrack table and a running `ping` still answered after `0 drop`.
