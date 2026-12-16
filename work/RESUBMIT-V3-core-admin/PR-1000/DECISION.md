# QubesOS/qubes-core-admin#1000: rewrite (the earlier rework's code, split into a fix commit and a tests commit)

Decision by the code author of this round, Claude Opus 5.5, 16 Dec 2026. Opus writes because Fable access is constrained (writer gate, `family.note`). The code itself is the earlier rework's, written by Claude Fable 5.2; this round adds no code line.

## The PR today

Open, head 50ef69c4, one commit on 73933dd1, +219 lines (9 in `qubes/vm/dispvm.py`, 210 in `qubes/tests/vm/dispvm.py`). It is the head the earlier rework read on 14 Dec. No review and no comment by a person, only the codecov bot. The linked issue QubesOS/qubes-issues#11318 is ours.

## Why the head doesn't stay

- 153 test code lines for 5 non-test code lines, in a new class `TC_10_DispVMFirewall` with its own store setup and an assert on a private name, although `TC_00_DispVM` with `_create_dispvm()` exists (C4.3).
- Its condition tests whether the disposable template has `firewall.xml` on disk: another qube's file, and one more copy of the path test that `Firewall.load()` owns (C3.7).
- Fix and tests are one commit (C4.7); the commit has a `Co-authored-by` trailer and `Fixes:` with a colon, which the builder's notifier doesn't count (C5.1, C5.3).

## What ships: the earlier rework, read again

The held item RESUBMIT-CODE-core-admin-1000 has a one-commit revision (7c22a020, tree f8a23152). I read it again in full against `qubes/firewall.py`, `qubes/vm/dispvm.py` and `qubes/vm/qubesvm.py` on `main` 54618967 and would write the same code:

1. Owner: `qubes.firewall.Firewall` holds the rules, their default, their comparison (`__eq__`) and their file (`load()`, `save()`).
2. Reused: `Firewall.__eq__`, `Firewall.load()` through the constructor, `Firewall.save()`; in the test `TC_00_DispVM._create_dispvm()`.
3. Siblings: `DispVM.__init__()` is the only caller of `Firewall.clone()` and runs before the qube's directory exists. `admin.vm.firewall.Set` saves. `QubesVM.create_on_disk()` fires `domain-create-on-disk` once the directory exists.
4. Places changed: one handler in `DispVM`, one test in `TC_00_DispVM`.

Checked on the base: `Firewall(vm)` only loads the file or the default rules; it arms no timer and fires no event, so the comparison has no side effect. `DispVM` had no `domain-create-on-disk` handler. The new handler is named `on_domain_create_on_disk`, and the one in `QubesVM` is `on_create_on_disk`, so it shadows nothing: handlers are collected per class and dispatched along the MRO, and the autostart handler still runs. `test_034` is the next free number after `test_033` in that class. A disposable whose template has the default rules gets no `firewall.xml` and no `firewall-changed` event, as on `main`.

Dropped forms (earlier rework, still valid): an unconditional save fails 16 existing creation tests and gives every disposable a `firewall.xml`; a save in `QubesVM.create_on_disk()` for every class changes the creation of qubes that have no unsaved rules.

## The split (C4.7)

1. ae7d01ba `Save firewall rules cloned from the disposable template`: `qubes/vm/dispvm.py`, with the reviewed commit message of 7c22a020 unchanged.
2. 5f7be13f `tests: firewall rules cloned for a disposable are saved`: `test_034_inherited_firewall_saved` in `TC_00_DispVM`.

The test fails without the fix, so it comes second. Tree of commit 2: f8a23152675d8f26384a7054a3f8053ad809068f, identical to 7c22a020's tree, on which the published live proof ran (`proofs/QubesOS__qubes-core-admin__1000-r2`, tracker d3629c55). The live run is not repeated.

## Sizes

`git diff --shortstat` against the base: PR head 2 files, 219 insertions; revision 2 files, 26 insertions (10 non-test lines, 16 test lines).

## Limits that go into FACTS.md

- Disposables created before the fix have no `firewall.xml`; their rules have to be set again.
- A disposable that inherits a temporary rule (`expire=`) now gets that rule's timer through `save()`. If it is removed before the rule ends, qubesd logs `firewall save error` once at the rule's end, as it does today for any qube removed with a pending temporary rule. That defect is on `main` (tracker note TRACKER-NOTE-firewall-timer-removed-qube.md of the earlier lane), not folded in (C3.8 outcome c).
