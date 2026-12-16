Untrusted software in a disposable controls only that disposable, but once qubesd restarts it gets past the firewall rules the user set on the disposable template. The net qube then enforces the default rule, which accepts everything. This requires non-default template rules and a disposable that outlives a qubesd restart. A named disposable does so at every reboot and every `qubes-core-dom0` update. On Qubes OS 4.3.2 I showed this with a disposable template whose only rule was `drop`. After `systemctl restart qubesd`, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies. With this change it lists `drop`, QubesDB has `action=drop`, and 0 of 3 pings get replies.

The disposable clones the template's rules in memory before its directory exists, and nothing writes `firewall.xml` later. Reloading `qubes.xml` loses the rules, and backups lack `firewall.xml`.

At `domain-create-on-disk`, the disposable saves the cloned rules unless loading from disk gives the same rules. Disposables with default template rules still get no `firewall.xml`.

Disposables created before this fix lack `firewall.xml`, so their rules must be set again.

The first commit is the fix; the second adds its test.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11318
