Untrusted software in a named disposable (for example a document opened there) can get past the firewall rules the user set on its disposable template. It controls only what runs in that disposable, and after a qubesd restart the net qube enforces the default rule for it, which accepts everything. A qubesd restart happens at every reboot and at every update of `qubes-core-dom0`. This was shown on Qubes OS 4.3.2: the named disposable could send pings despite the restriction.

`DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists, and nothing writes `firewall.xml` later. So the rules are lost at the next load of `qubes.xml`, and a backup of the disposable has no `firewall.xml` either.

With this change, once the directory exists (`domain-create-on-disk`), the disposable saves the cloned rules, unless loading them from disk already gives the same rules. So a disposable whose template has the default rules still gets no `firewall.xml`, as now; saving always would give every disposable a `firewall.xml` and fire `firewall-changed` at every creation.

Existing disposables without a saved `firewall.xml` need their rules set again. A disposable whose own rules were changed already has one.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus the earlier form of this change, then the signed package again. The earlier form compared the two firewall objects instead of their rule lists; both comparisons give the same result because `Firewall.__eq__` compares the rule lists. I did not repeat the live run with the line that ships; the new unit test covers that line.

The disposable template had the single rule `drop`. After `systemctl restart qubesd`, its named disposable listed `accept`, `drop` and `accept` in the three runs, the firewall qube's QubesDB had `action=accept`, `action=drop` and `action=accept` for it, and its pings to the upstream qube got 3, 0 and 3 replies out of 3.

With the earlier form, a disposable inheriting the default rules still gets no `firewall.xml`, a rule change on a disposable is saved, and backup and restore of the named disposable keep `drop`, also after a qubesd restart.

CI's commands (tests, pylint, mypy, black) give each commit the results of the base, plus the new test passing on the tests commit.

I did not test real hardware, or the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

</details>

<details><summary>Before and after</summary>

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

<details><summary>Normal use, with the earlier form of this change</summary>

```
### must keep working: disposable template test-dvm0 with the default rules
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
### must keep working: a disposable's own rule changes are kept
    test-named0: firewall.xml present (278 bytes)
### backup and restore of test-named, then a qubesd restart
    restore exit 0
  test-named after the restore and a qubesd restart:
0   drop    -     -         -        -               -          -       -
```

</details>

<details><summary>CI's commands on each commit</summary>

```
base   14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors
fix    14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors
tests  14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors
```

The 50 failing ids are the same storage and pool tests on all three; they need loop devices, LVM or ZFS, which the test container lacks.

</details>

Fixes QubesOS/qubes-issues#11318
