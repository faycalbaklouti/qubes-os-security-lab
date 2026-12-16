# Facts for the description of QubesOS/qubes-core-admin#1014

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026, after the shape round said `ship` for the final tree 6481b6cf (two commits on main 54618967: the fix, then its tests). Sources: the final diff, the live run of 14 Dec on this code (raw logs, now on PROOF_URL) and this lane's per-commit runs (also on PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (new; the old title names the old commit's subject): `Sync guivm and audiovm tags after cloning properties [sec:low]`

## Security grounds (V, first: the first sentence names the attacker, what they control and the boundary)

1. Attacker: a compromised GUI domain, that is a GUI qube other than dom0. It controls the calls that policy grants it for the qubes carrying its `guivm-<name>` tag.
2. Boundary: the GUI assignment. A disposable whose disposable template the user set to dom0's GUI, or to no GUI qube, should be outside that GUI domain's reach, but it carries the GUI domain's tag too.
3. Precondition: a GUI domain is the system default GUI qube, which is opt-in, and a disposable template overrides that default with dom0 or no GUI qube.
4. Shown: write this with the word "reproduced" or "shown", for example "I reproduced it on Qubes OS 4.3.2 with one grant of the form the GUI domain setup ships: the GUI qube's `admin.vm.List` on such a disposable was answered without this change and refused with it." Claim nothing beyond that call.

## What breaks and why (V)

5. A new disposable keeps the `guivm-*` or `audiovm-*` tag of the system default when its disposable template uses another GUI or audio qube, or none, so policy rules for that tag match the disposable.
6. Cause: the GUI and audio extensions set these tags on `domain-init`. A new disposable copies its disposable template's properties afterwards with `clone_properties()`, which fires no `property-set` event, so the tags are never updated.
7. Change: both extensions now handle `clone-properties` and call the function that already sets the tag. The audio extension doesn't touch QubesDB at that point, as on `domain-init`, because the qube isn't running yet.

## Testing and verification (T: exactly these five short sentences, in this order, close to this wording; no semicolons)

8. The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 built from main without this change, with it, and without it again, for an unnamed and a named disposable.
9. Without the change the disposables carried the default's tags next to their own, and with it only their own.
10. A qube set as the system default GUI qube, with one policy line of the shipped form for `admin.vm.List`, could list such a disposable without the change and was refused with it.
11. Disposables on the default GUI and audio qube kept their tags, `qvm-run --dispvm` worked, and the two new unit tests fail without the fix and pass with it.
12. The test GUI qube was an ordinary qube, the other calls the shipped GUI domain policy grants for the same tag weren't tested, and the logs are on the [proof page](PROOF_URL).

PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, the lines verbatim)

13. Fold "Without this change: a disposable template on test-gui, then one on dom0's GUI while test-gui is the system default":

```text
    disp3329: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui 
    disp4124: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp4124 admin.vm.List -> 0|disp4124 class=DispVM state=Halted uuid=19ddb2a5-6df3-4998-aa80-6ca074439432  [exit 0] (try 3)
```

14. Fold "With this change: the same two cases":

```text
    disp3960: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-test-gui guivm-test-gui 
    disp3149: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
    in test-gui: qrexec-client-vm disp3149 admin.vm.List -> Request refused  [exit 126] (try 3)
```

15. Fold "Unit tests test_120 and test_121 in qubes/tests/app.py":

```text
main's code with the final tests:
2 failed, 60 deselected, 3 warnings in 0.53s
the final tree:
2 passed, 60 deselected, 3 warnings in 0.56s
the final tree with the fix commit reverted:
2 failed, 60 deselected, 3 warnings in 0.64s
```

## Trailer (last lines, in this order)

16. `Fixes QubesOS/qubes-issues#11371`
17. Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The PR's history, the earlier body and run of 12 Dec, the commit layout.
- The other grants of the GUI domain policy as an impact claim (fact 12 names them as untested, nothing more).
- Lab, host, lane and model names; that the test machine was nested; KSM (no timing or memory claim).
- The separate case of a disposable created with an explicit `guivm` that differs from its template's (tracker note of the earlier lane).
