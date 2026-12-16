Untrusted software in a named disposable (for example a document opened there) can send traffic the user's firewall rules forbid. The user restricts the disposable template with firewall rules, and the named disposable clones them. After qubesd restarts, which happens at every reboot and at every update of `qubes-core-dom0`, the named disposable gets the default rule instead, which accepts everything, and the net qube enforces that. On Qubes OS 4.3.2 I showed that its named disposable then gets the default rule and its pings get out.

`DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists, and nothing writes `firewall.xml` later. So the rules are lost at the next load of `qubes.xml`, and a backup of the disposable has no `firewall.xml` either.

With this change, once the directory exists (`domain-create-on-disk`), the disposable saves the cloned rules, unless loading them from disk already gives the same rules. A disposable whose template has the default rules still gets no `firewall.xml`, as now; saving always would give every disposable a `firewall.xml` and fire `firewall-changed` at every creation. Disposables created before the fix have no `firewall.xml`; their rules have to be set again.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus the earlier form of this change, and the signed package again. The earlier form compared the two firewall objects instead of their rule lists; it decides the same, because two firewalls are equal when their rules are equal, and the new unit test runs the line that ships. After a qubesd restart the named disposable of a `drop` template listed `accept`, `drop`, `accept`, and its pings got 3, 0 and 3 replies. A template with the default rules still gets no `firewall.xml`, a rule change on a disposable is saved, backup and restore keep `drop`, and the new unit test and CI's commands give each commit the same results as `main`. I didn't test real hardware, or the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Signed 4.3.55-1, after `systemctl restart qubesd`, then the firewall qube's QubesDB once the named disposable starts:

```
  test-named:
0   accept  -     -         -        -               -          -       -
      0000 = action=accept
```

With the earlier form of this change, the same steps:

```
  test-named:
0   drop    -     -         -        -               -          -       -
      0000 = action=drop
```

</details>

Fixes QubesOS/qubes-issues#11318
