# QubesOS/qubes-core-admin#999

firewall: resync and schedule expiring rules on load/clone [sec:mid]

Decision: changed (security grounds added to the first lines).

Inserted text:

A temporary rule is how a user lets a firewalled qube online for a few minutes, for example with Qube Settings' "Allow full access for X min". With this bug, software in that qube keeps the access after the time is up, while `qvm-firewall` shows it as blocked. In the test below, pings from the qube still got through more than ten minutes after a 75-second rule had expired on stock 4.3.53, and none did with this PR.
