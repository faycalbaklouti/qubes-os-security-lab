Untrusted software in a named disposable (for example a document opened there) can send traffic the user blocked with firewall rules on the disposable template. It controls only what runs in that disposable. The rules are lost at the next qubesd restart, which happens at every reboot and at every update of `qubes-core-dom0`: the named disposable gets the default rule, which accepts everything, and the firewall qube enforces that. This was shown on Qubes OS 4.3.2: the named disposable could send pings despite the restriction.

`DispVM.__init__()` clones the rules of the disposable template in memory before the directory of the disposable exists, and the disposable never saves them. So the rules are gone at the next load of `qubes.xml`, and a backup of the disposable has no `firewall.xml` either.

With this change the disposable saves the cloned rules once its directory exists (`domain-create-on-disk`), unless loading them from disk already gives the same rules. A disposable whose template has the default rules still gets no `firewall.xml`, as now; saving always would give every disposable one and fire `firewall-changed` at every creation.

Existing disposables without a saved `firewall.xml` keep the default rule: reapply any non-default rules to them.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a nested Qubes OS 4.3.2 system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus the earlier form of this change, and the signed package again. The earlier form compared the two firewall objects instead of their rule lists. Both give the same result because `Firewall.__eq__` compares the rule lists; the new unit test covers the current comparison. The disposable template had the single rule `drop`. After `systemctl restart qubesd` its named disposable listed `accept`, `drop` and `accept`, the firewall qube's QubesDB had `action=accept`, `action=drop` and `action=accept` for it, and its pings to the upstream qube got 3, 0 and 3 replies. With the earlier form, a disposable inheriting the default rules still gets no `firewall.xml`, a rule change on a disposable is saved, and backup and restore of the named disposable keep `drop`, also after a qubesd restart. I ran CI's commands locally in the repository's Fedora 41 test container, not the upstream pipeline. The same 50 storage and pool tests fail on the base and on both commits, because they need loop devices, LVM or ZFS, which the container lacks. The new test passes on the tests commit, and pylint, mypy and black exit 0 on all three. Not tested: real hardware, and the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

</details>

<details><summary>Before: signed 4.3.55-1</summary>

```
# systemctl restart qubesd
# qvm-firewall test-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
# qvm-start test-named
# qvm-run -p -u root test-fw 'qubesdb-multiread /qubes-firewall/10.138.28.72/'
0000 = action=accept
policy = drop
```

</details>

<details><summary>After: the earlier form of this change</summary>

```
# systemctl restart qubesd
# qvm-firewall test-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
# qvm-start test-named
# qvm-run -p -u root test-fw 'qubesdb-multiread /qubes-firewall/10.138.6.247/'
0000 = action=drop
policy = drop
```

</details>

<details><summary>Normal use, with the earlier form of this change</summary>

`fwxml` is the script's check for /var/lib/qubes/appvms/<qube>/firewall.xml; test-dvm0 is a disposable template with the default rules and test-named0 its named disposable.

```
# fwxml test-dvm0; fwxml test-named0
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
# qvm-firewall test-named0 add --before 0 action=drop; qvm-firewall test-named0 list; fwxml test-named0
...
    test-named0: firewall.xml present (278 bytes)
# qvm-backup ... test-named; qvm-remove -f test-named; qvm-backup-restore ...
    restore exit 0
# systemctl restart qubesd; qvm-firewall test-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
```

</details>

<details><summary>CI's commands on each commit</summary>

```
# ./run-tests
base   14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors
fix    14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors
tests  14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors
# pylint qubes; mypy ... qubes; black -l80 --check ...
exit 0 on all three commits
```

</details>

Fixes QubesOS/qubes-issues#11318
