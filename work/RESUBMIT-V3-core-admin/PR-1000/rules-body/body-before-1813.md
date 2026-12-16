Untrusted software in a named disposable controls only what runs there, yet after a qubesd restart it bypasses the firewall rules the user set on the disposable template. The net qube then enforces the default rule, which accepts everything. qubesd restarts at every reboot and every `qubes-core-dom0` update. On Qubes OS 4.3.2 I showed this with a single `drop` rule on the disposable template. After the restart, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies.

`DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists. Nothing writes `firewall.xml` later. So the next load of `qubes.xml` gives the disposable the default rule, and a backup of the disposable has no `firewall.xml` either.

Once its directory exists, the disposable saves the cloned rules unless they match what it loads from disk. With default template rules, creating a disposable still neither writes `firewall.xml` nor fires `firewall-changed`. Disposables created before the fix have no `firewall.xml`; their rules have to be set again.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus this change, and the signed package again. After a qubesd restart the named disposable of a `drop` template listed `accept`, `drop` and `accept`, and its pings got 3, 0 and 3 replies. A template with the default rules still gets no `firewall.xml`, a rule change on a disposable is saved, backup and restore keep `drop`, and the new unit test and CI's commands give each commit the same results as `main`. I did not test real hardware, or the traffic of a disposable that keeps running across the restart. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f85ca0e281635bdaaf189135bd40c196b0a0f0f4/proofs/QubesOS__qubes-core-admin__1000-r3/README.md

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

Written with AI assistance: Gemini 4 Carbon found the bug, Claude Fable 5.2 wrote the patch and Claude Opus 5.5 its `.rules` line, Claude Fable 5.1 wrote this text, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 reviewed the code and the text, and Claude Opus 5.5 and Claude Fable 5.2 ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.
