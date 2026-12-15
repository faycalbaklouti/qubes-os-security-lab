Title: Qube Settings: OK after Apply grants temporary full network access again

### Qubes OS release

Qubes OS 4.3 (qubes-manager 4.3.25, also current `main`)

### Brief summary

In Qube Settings, if you tick "Allow full access for N min" and click Apply, every later Apply or OK in the same window saves the firewall again. Each save starts a new N-minute full-access period from that moment, even after the first one has ended. The qube stays unrestricted longer than the user asked for.

### Steps to reproduce

1. Make a test qube with "Limit outgoing connections to ..." on its Firewall rules tab.
2. Open its Qube Settings, Firewall rules tab. Tick "Allow full access for" and set it to 1 min. Click Apply.
3. Leave the window open for more than a minute. In dom0, `qvm-firewall <qube> list` no longer shows an `expire=` rule.
4. Click OK and run `qvm-firewall <qube> list` again.

### Expected behavior

No `expire=` rule after OK, because nothing changed since Apply.

### Actual behavior

A new `action=accept expire=<now + 1 min>` rule appears, so the qube has full network access again. Reopening Qube Settings shows "Allow full access" ticked.

### Additional information

`QubesFirewallRulesModel.apply_rules()` keeps `fw_changed = True` and the old `temp_full_access_expire_time` after a successful save. Apply doesn't reload the firewall tab, so the next save writes the rules again and computes a new `expire` from the current time.

I reproduced this in dom0 on Qubes OS 4.3 (qubes-manager 4.3.25-1) with a throwaway qube, and checked it with `qvm-firewall` after each step. Fix with a regression test and screenshots: QubesOS/qubes-manager#<PR>.

Written with AI assistance.
