Untrusted software in a disposable (for example a document opened there) controls only that disposable, but once qubesd restarts it gets past the firewall rules the user set on the disposable template. After the restart the disposable has the default rule, which accepts everything, and the net qube enforces that. This needs a disposable template with rules other than the default and a disposable that outlives a qubesd restart. A named disposable outlives one at every reboot and at every update of `qubes-core-dom0`. On Qubes OS 4.3.2 I showed this with a disposable template whose only rule was `drop`. After `systemctl restart qubesd`, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies. With this change it lists `drop`, QubesDB has `action=drop`, and 0 of 3 pings get replies.

The disposable clones the template's rules in memory before its directory exists, and nothing writes `firewall.xml` later. So the rules are lost at the next load of `qubes.xml`. A backup of the disposable has no `firewall.xml` either.

With this change the disposable saves the cloned rules once its directory exists (`domain-create-on-disk`). It skips the save when loading the rules from disk already gives the same rules. So a disposable whose template has the default rules still gets no `firewall.xml`, as now.

Disposables created before this fix have no `firewall.xml`, so their rules have to be set again.

The first commit is the fix; the second adds its test.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, then a package built from `release4.3` plus this change, then the signed package again. After a qubesd restart, the named disposable of a `drop` template listed `accept`, `drop` and `accept`, and its pings got 3, 0 and 3 replies. A template with the default rules still gives no `firewall.xml`, a rule change on a disposable is saved, backup and restore keep `drop`, and the new unit test and CI's commands give each commit the same results as `main`. I didn't test real hardware, or the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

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
