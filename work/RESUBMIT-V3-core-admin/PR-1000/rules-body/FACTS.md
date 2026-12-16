# Facts for QubesOS/qubes-core-admin#1000

Input for the prose step, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the final branch (base 54618967, two commits, tree 4a031e1883fe1fc82abddb701e2534179a0dd2a3), the shape round on that tree, and the live proof of 14 Dec, which ran the earlier form of the fix commit (tree f8a23152). Revised at 18:20 UTC for the orchestrator decision of 18:13Z: the live run is attributed to the earlier form, and the run detail moves out of the visible text. Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The PR description, rewritten from scratch. It replaces the whole current body. The title becomes `Save firewall rules cloned from the disposable template [sec:mid]` (the fix commit's subject plus the tag the priority judge set on 16 Dec). End the body with the line `Fixes QubesOS/qubes-issues#11318`. Write no AI-disclosure line: that sentence is added from the records before the cut-only round. Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

The first paragraph gives the security grounds in the project's form. Its first sentence names the attacker with one of the words "untrusted", "malicious" or "attacker" (for example: "Untrusted software in a named disposable ...", with no parenthetical), says what it controls and which boundary it crosses. It says "named disposable", not just "disposable": the bypass was shown for named disposables only, so the text claims nothing about other disposables. The same paragraph says what was shown with the word "shown" or "showed", in one short clause and without test steps (use: "The bypass was shown for pings on Qubes OS 4.3.2."). The details of that run (the single `drop` rule, the listing, QubesDB, the ping counts) go only in the Testing and verification fold. Don't open with code names. Don't make the PR or the change the subject of a sentence, and give no commit recap.

## Security grounds (V, first)

- Attacker: software in a named disposable whose disposable template the user restricted with firewall rules (for example a document or link opened in that disposable). It controls only what runs in that disposable.
- Boundary: enforcement of the firewall rules the user set, by the firewall qube (the disposable's net qube). Use "firewall qube" for this role throughout the text. After qubesd restarts, the named disposable gets the default rule, which accepts everything, and the firewall qube enforces that.
- Precondition: a named disposable whose disposable template has firewall rules other than the default, and a qubesd restart, which happens at every reboot and at every update of `qubes-core-dom0`.
- [V, one clause] Shown on Qubes OS 4.3.2, for pings only: "The bypass was shown for pings on Qubes OS 4.3.2."
- [T only] The run behind it: the disposable template had the single rule `drop`. After `systemctl restart qubesd`, its named disposable listed `accept`, the firewall qube's QubesDB had `0000 = action=accept` for it, and 3 of 3 pings to the upstream qube got replies. With the earlier form of the change: `drop`, `action=drop`, 0 of 3.

## The problem and the change

- [V] Cause: `DispVM.__init__()` clones the rules of the template in memory before the directory of the disposable exists, and the disposable never saves the cloned rules. So the rules are lost at the next load of `qubes.xml`, and a backup of the disposable has no `firewall.xml` either.
- [V] Change: once the directory exists (`domain-create-on-disk`), the disposable saves the cloned rules, unless loading them from disk already gives the same rules. So a disposable whose template has the default rules still gets no `firewall.xml`, as now.
- [V, one sentence] Why compare first: "This avoids creating `firewall.xml` and firing `firewall-changed` for the default rules."
- [V, the one limit] Reapply any non-default rules to existing disposables without a saved `firewall.xml`.
- [X] The commit split: the fix, then its test (the first prose round's reader skipped this sentence, and commit recaps stay out of the visible text).

## Testing and verification (T: short plain sentences, one observation each; the proof page has the rest)

- Where: a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus the earlier form of this change, the signed package again.
- Which form ran: the earlier form compared the two firewall objects instead of their rule lists. Both comparisons give the same result because `Firewall.__eq__` compares the rule lists. The live test used the earlier comparison. The new unit test covers the current comparison.
- Before and after: after a qubesd restart the named disposable of a `drop` template listed `accept`, `drop`, `accept`, and its pings got 3, 0 and 3 replies.
- Normal use (live, earlier form), separate from CI: a disposable inheriting the default rules still gets no `firewall.xml`. A rule change on a disposable is saved. Backup and restore of the named disposable keep `drop`, also after a qubesd restart.
- Unit test and CI, in the bold fold: I ran CI's commands locally in the repository's Fedora 41 test container, not the upstream pipeline. All three runs had the same 14 failures and 36 errors, in storage and pool tests that need loop devices, LVM or ZFS, which the container lacks. The new test passes on the tests commit. pylint, mypy and black exit 0 on all three.
- Not tested, then the link: real hardware, and the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

## Folds below the Testing fold (F: one plain fold per run; copy each block exactly, character for character)

Each block quotes a line of the run script (scripts/s1000.sh of the 14 Dec record, its variables filled in from the script: test-named is the named disposable, test-fw its firewall qube), after `# `, followed by that line's output from the run log, unchanged. Only whole lines are left out, and the bold fold says which. No caption text inside the plain folds beyond the summary.

Fold 1, summary "Before: signed 4.3.55-1":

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

Fold 2, summary "After: the earlier form of this change":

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

Fold 3, summary "Normal use, with the earlier form of this change" (test-dvm0 is a disposable template with the default rules, test-named0 its named disposable):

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

Fold 4, summary "CI's commands on each commit": the label of each commit is plain text above its block; the first line of each block is the test-suite summary as ci.md records it, the other lines are exit-codes.txt of that run (the base run of 14 Dec has only the summary line here; its lint results are in ci.md).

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

## What the bold fold says about the folds (T, short)

- The folds use the run script's own helpers: `restart_qubesd` restarts qubesd and waits for it, `startq` starts a qube, `qdbfw` reads the firewall rules for the qube from the QubesDB of its firewall qube, `probe` sends 3 pings from the qube to the upstream qube, and `fwxml` checks for /var/lib/qubes/appvms/<qube>/firewall.xml.
- Left out of the folds: the nft error lines between `qdbfw` and `probe`; they come from a packet counter the script never created, so the second count on each PROBE line always reads 0 and nothing uses it. Also left out: the listing of an unnamed disposable that the same script line prints after test-named.
- Backup and restore of the named disposable kept `drop`, also after a qubesd restart (proof page).
- One more behaviour change, once: a disposable that inherits a temporary rule now gets that rule's timer, and if it is removed before the rule ends, qubesd logs `firewall save error` once, as it already does for any qube removed with a pending temporary rule (proof page).

## Proof page only (P)

- The table of all arms and the must-keep-working checks, the second run on temporary rules (`expire=`), the package build, CI per commit, the unit arms, the models per step.
- 4.3 is affected (shown on 4.3.55-1); the change applies to `release4.3` as it is.

## Leave out (X)

How the bug was found, the PR's earlier head and its test class, the lab's host names and versions beyond the release, lane and audit names, the old body's tables, and any claim about unnamed or preloaded disposables.
