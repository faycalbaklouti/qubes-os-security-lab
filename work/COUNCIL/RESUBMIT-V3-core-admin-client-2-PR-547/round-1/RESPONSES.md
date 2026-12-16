# Responses, round 1 (plan), PR 547

BLOCKING
1. The opening omits the trigger. Accepted: "qvm-remove crashes instead of reporting where a qube is used, when it removes one qube and a later one is still in use."
2. Scope of the live proof. Partly accepted. The fix code is byte-identical to the posted commit, so no new live run (the brief for this rework: a commit split with unchanged code needs none); the spoiler says the live run tested the 4.3.36 backport with an identical code change, and keeps the restricted-policy caveat (KeyError instead of AssertionError if the reply omits dom0). New for this revision: the test before the fix, with it and with it reverted, and CI (pylint, full suite) on main and each commit.
3. Folds. Accepted: bold spoiler, then plain folds with decisive lines.

NON-BLOCKING
- Fixture order. Accepted, test-only change: test-vm first, dom0 second, so taking the first line would fail.
- Keep the lookup, no extra request. Accepted.
- KeyError caveat. Accepted, in the spoiler.
- Commit message tense. Accepted: "On dom0, admin.vm.List lists all the qubes, so reading klass of a dom0 object whose class is not cached yet fails the 'one line' assertion."
- Fix before test, no other changes. Accepted.
- Title and trailer. Accepted.
