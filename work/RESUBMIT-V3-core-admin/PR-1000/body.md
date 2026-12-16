Untrusted software in a disposable controls only that disposable, but once qubesd restarts it gets past the firewall rules the user set on the disposable template. The net qube then enforces the default rule, which accepts everything. This requires non-default template rules and a disposable that outlives a qubesd restart. A named disposable does so at every reboot and every `qubes-core-dom0` update. On Qubes OS 4.3.2 I showed this with a disposable template whose only rule was `drop`. After `systemctl restart qubesd`, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies. With this change it lists `drop`, QubesDB has `action=drop`, and 0 of 3 pings get replies.

The disposable clones the template's rules in memory before its directory exists, and nothing writes `firewall.xml` later. Reloading `qubes.xml` loses the rules, and backups lack `firewall.xml`.

At `domain-create-on-disk`, the disposable saves the cloned rules unless loading from disk gives the same rules. Disposables with default template rules still get no `firewall.xml`.

Disposables created before this fix lack `firewall.xml`, so their rules must be set again.

<details><summary><strong>Testing and verification</strong></summary>

I tested on nested Qubes OS 4.3.2, in three runs: the signed `qubes-core-dom0` 4.3.55-1, then a package built from `release4.3` plus this change, then the signed package again. After a qubesd restart, the named disposable of a `drop` template listed `accept`, `drop` and `accept`, and its pings got 3, 0 and 3 replies. A template with the default rules still gives no `firewall.xml`, a rule change on a disposable is saved, backup and restore keep `drop`, and the new unit test and CI's commands give each commit the same results as `main`. I didn't test real hardware, or the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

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

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.
