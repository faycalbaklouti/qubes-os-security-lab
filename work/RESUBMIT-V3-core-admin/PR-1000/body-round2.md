Untrusted software in a named disposable (for example a document opened there) controls only what runs in that disposable, yet after a qubesd restart it gets past the firewall rules the user set on the disposable template: the net qube then enforces the default rule for it, which accepts everything. qubesd restarts at every reboot and at every update of `qubes-core-dom0`. On Qubes OS 4.3.2 I showed it with a disposable template whose single rule is `drop`: after `systemctl restart qubesd`, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies. With this change: `drop`, `action=drop`, 0 of 3.

The rules are lost because `DispVM.__init__()` clones them from the template in memory before the disposable's directory exists, and nothing writes `firewall.xml` later. So the next load of `qubes.xml` gives the disposable the default rule, and a backup of the disposable has no `firewall.xml` either.

With this change, the disposable saves the cloned rules once its directory exists, unless loading them from disk already gives the same rules. A disposable whose template has the default rules still gets no `firewall.xml`, as now, and no `firewall-changed` at creation. Disposables created before the fix have no `firewall.xml`; their rules have to be set again.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus this change, and the signed package again. After a qubesd restart the named disposable of a `drop` template listed `accept`, `drop` and `accept`, and its pings got 3, 0 and 3 replies. A template with the default rules still gets no `firewall.xml`, a rule change on a disposable is saved, backup and restore keep `drop`, and the new unit test and CI's commands give each commit the same results as `main`. I did not test real hardware, or the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Signed 4.3.55-1, after `systemctl restart qubesd`, then the firewall qube's QubesDB once the named disposable starts:

```
  test-named:
0   accept  -     -         -        -               -          -       -
      0000 = action=accept
```

With this change, the same steps:

```
  test-named:
0   drop    -     -         -        -               -          -       -
      0000 = action=drop
```

</details>

Fixes QubesOS/qubes-issues#11318
