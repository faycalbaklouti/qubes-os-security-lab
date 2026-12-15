Title: [low priority] Qube Settings: OK after Apply starts a new "Allow full access for N min" period

### Qubes OS release

Qubes OS 4.3.2 (qubes-manager 4.3.25-1)

### Brief summary

In Qube Settings, if you tick "Allow full access for N min" and click Apply, the next Apply or OK in the same window saves the firewall again and starts a new N-minute period from that click. This happens even after the first period has ended. The qube ends up unrestricted for longer than the user set. It takes the user's own second click, nothing in a qube can trigger it.

### Steps to reproduce

1. Take a test qube whose Firewall rules tab is set to "Limit outgoing connections to ...".
2. Open its Qube Settings, Firewall rules tab. Tick "Allow full access for", set 1 min, click Apply.
3. Leave the window open for more than a minute. In dom0, `<QVM_FIREWALL_COMMAND_AS_RUN>` no longer shows an `expire=` rule.
4. Click OK and run the same command again.

### Expected behavior

No `expire=` rule after OK, because nothing changed since Apply.

### Actual behavior

A new `action=accept expire=<now + 1 min>` rule is saved. Reopening Qube Settings shows "Allow full access" ticked.

### Additional information

After a successful save the firewall model keeps its "changed" flag, and Apply does not reload the Firewall rules tab. So the next save writes all rules again with `expire` counted from the current time. `main` (55a87fe) has the same code; there I only checked it with a unit test.

Log of the steps above: <PERMALINK_TO_LOG>

Written with AI assistance.
