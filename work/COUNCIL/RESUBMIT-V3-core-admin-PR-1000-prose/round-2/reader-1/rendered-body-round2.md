Untrusted software in a named disposable controls only what runs there, yet after a qubesd restart it bypasses the firewall rules the user set on the disposable template. The net qube then enforces the default rule, which accepts everything. qubesd restarts at every reboot and every `qubes-core-dom0` update. On Qubes OS 4.3.2 I showed this with a single `drop` rule on the disposable template. After the restart, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies. With this change: `drop`, `action=drop`, 0 of 3.

`DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists. Nothing writes `firewall.xml` later. So the next load of `qubes.xml` gives the disposable the default rule, and a backup of the disposable has no `firewall.xml` either.

Once its directory exists, the disposable saves the cloned rules unless they match what it loads from disk. With default template rules, creating a disposable still neither writes `firewall.xml` nor fires `firewall-changed`. Disposables created before the fix have no `firewall.xml`; their rules have to be set again.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11318
