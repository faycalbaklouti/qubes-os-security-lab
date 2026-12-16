Untrusted software in a named disposable can reach the network as if the user had set no firewall rules on its disposable template. It controls only what runs in that disposable. The firewall qube enforces the rules the user set, but after qubesd restarts the named disposable gets the default rule, which accepts everything, and the firewall qube enforces that instead. qubesd restarts at every reboot and at every update of `qubes-core-dom0`. The bypass was shown for pings on Qubes OS 4.3.2.

The disposable clones the rules of its template in `DispVM.__init__()`, before its directory exists, and never saves them. The rules are lost at the next load of `qubes.xml`, and a backup of the disposable has no `firewall.xml` either.

Now the disposable saves the cloned rules once its directory exists (`domain-create-on-disk`), unless loading them from disk already gives the same rules. This avoids creating `firewall.xml` and firing `firewall-changed` for the default rules. A disposable whose template has the default rules still gets no `firewall.xml`, as now.

Existing disposables without a saved `firewall.xml` keep the bug: reapply any non-default rules to them.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus the earlier form of this change, and the signed package again. The earlier form compared the two firewall objects instead of their rule lists. Both comparisons give the same result, because `Firewall.__eq__` compares the rule lists; the new unit test covers the current one.

The disposable template had the single rule `drop`. After `systemctl restart qubesd`, its named disposable listed `accept`, `drop` and `accept` in the three runs, the firewall qube's QubesDB had `action=accept`, `action=drop` and `action=accept` for it, and 3, 0 and 3 of 3 pings to the upstream qube got replies.

Normal use, with the earlier form: a disposable inheriting the default rules still gets no `firewall.xml`. A rule change on a disposable is saved. Backup and restore of the named disposable kept `drop`, also after a qubesd restart (proof page). One more behaviour change: a disposable that inherits a temporary rule now gets that rule's timer, and if it is removed before the rule ends, qubesd logs `firewall save error` once, as it already does for any qube removed with a pending temporary rule (proof page).

I ran CI's commands locally in the repository's Fedora 41 test container, not the upstream pipeline. All three runs had the same 14 failures and 36 errors, in storage and pool tests that need loop devices, LVM or ZFS, which the container lacks. The new test passes on the tests commit. pylint, mypy and black exit 0 on all three.

Not tested: real hardware, and the traffic of a disposable that keeps running across the restart.

The folds below quote the run script and its output. test-named is the named disposable and test-fw its firewall qube; test-dvm0 is a disposable template with the default rules and test-named0 its named disposable. The script's helpers: `restart_qubesd` restarts qubesd and waits for it, `startq` starts a qube, `qdbfw` reads the firewall rules for the qube from the QubesDB of its firewall qube, `probe` sends 3 pings from the qube to the upstream qube, and `fwxml` checks for `/var/lib/qubes/appvms/<qube>/firewall.xml`. Left out of the folds: the nft error lines between `qdbfw` and `probe`, which come from a packet counter the script never created, so the second count on each PROBE line always reads 0 and nothing uses it; and the listing of an unnamed disposable that the same script line prints after test-named.

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f85ca0e281635bdaaf189135bd40c196b0a0f0f4/proofs/QubesOS__qubes-core-admin__1000-r3/README.md

</details>

<details><summary>Before: signed 4.3.55-1</summary>

```
# restart_qubesd
    qubesd active
# echo "  test-named:"; qvm-firewall test-named list
  test-named:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
# startq test-named; qdbfw test-named; probe test-named
    QubesDB of test-fw for test-named (/qubes-firewall/10.138.28.72/):
      0000 = action=accept
      policy = drop
    PROBE test-named -> upstream 10.137.0.23: 3 received; echo requests that left the firewall qube: 0
```

</details>

<details><summary>After: the earlier form of this change</summary>

```
# restart_qubesd
    qubesd active
# echo "  test-named:"; qvm-firewall test-named list
  test-named:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
# startq test-named; qdbfw test-named; probe test-named
    QubesDB of test-fw for test-named (/qubes-firewall/10.138.6.247/):
      0000 = action=drop
      policy = drop
    PROBE test-named -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0
```

</details>

<details><summary>Normal use, with the earlier form of this change</summary>

```
# fwxml test-dvm0; fwxml test-named0
    test-dvm0: no firewall.xml
    test-named0: no firewall.xml
# qvm-firewall test-named0 add --before 0 action=drop; qvm-firewall test-named0 list; fwxml test-named0; probe test-named0
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    test-named0: firewall.xml present (278 bytes)
    PROBE test-named0 -> upstream 10.137.0.23: 0 received; echo requests that left the firewall qube: 0
```

</details>

<details><summary>CI's commands on each commit</summary>

Base 54618967:

```
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 234.58s (0:03:54)
```

Fix commit 99466c34:

```
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 292.17s (0:04:52)
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
```

Tests commit 9c1a42fd:

```
14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.75s (0:05:20)
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
```

</details>

Fixes QubesOS/qubes-issues#11318

Written with AI assistance: Gemini 4 Carbon found the bug, Claude Fable 5.2 wrote the patch and Claude Opus 5.5 its `.rules` line, Claude Fable 5.1 wrote this text, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 reviewed the code and the text, and Claude Opus 5.5 and Claude Fable 5.2 ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.
