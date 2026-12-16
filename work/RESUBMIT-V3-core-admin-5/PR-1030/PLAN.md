# PLAN: QubesOS/qubes-core-admin#1030 under the 15 Dec standards

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-5), 16 Dec 2026.

## Problem

A backup that includes dom0 fails with "Got empty response from qubesd" (wizard: "Failed to get backup summary:
insufficient permissions") when a file in dom0 home is immutable, and every such backup changes the owner of
root-owned files there (QubesOS/qubes-issues#8867, user report). Before reading dom0 home, qubesd runs
`sudo chown -R <user> <home>`, which fails on an immutable file.

The PR head (`323a8efc`, 1 commit, +60 -6) removes the chown, flips one assertion in `test_613`, and adds two
integration tests with a file helper that could truncate and delete an existing file in dom0 home.

## Code: reuse the w2d revision

The revision of lane RESUBMIT-CODE-core-admin-w2d (commit `8e49acd8`, tree `131973b2`, base `a9419362`, +47 -6)
keeps the fix (5 deleted lines) and the `test_613` line, and reworks the two integration tests onto the
suite's `create_local_file(..., mode="x")`. Writers: the five deleted lines and the `test_613` line by Claude
Opus 5.5 (lane REPLY-8867; RESUBMIT-ATTRIB records 293 Opus messages, no other model), the tests and message by
Claude Fable 5.2 (w2d, transcript on aws2). Its council ended with a clean shape round on that tree. It is
tested end to end (proof page `dom0-home-chown`). The only thing it doesn't meet is the 15 Dec commit layout:
fix and tests are one commit.

## Options for the commit layout

A. Two commits. 1: "backup: don't chown dom0 home before backup": `qubes/backup.py` -5 and the one assertion in
   `test_613` (`assert_called_once()` becomes `assert_not_called()`). 2: "tests: back up dom0 home with
   root-owned and immutable files": the two integration tests (+46) in `qubes/tests/integ/backup.py`.
B. Three commits. 1: a test commit that only deletes `assert_called_once()` from `test_613` (passes on base).
   2: the fix, `qubes/backup.py` only. 3: tests: `assert_not_called()` in `test_613` and the two integration
   tests.
C. One commit, as now. Rejected: against the 15 Dec rule.

Trade-off: the rule says tests never go in the fix commit, and every commit must pass on its own. `test_613`
is an existing test whose `else` branch asserts the chown that the fix removes, so commit 1 of A fails CI
without the line change. A changes one existing expectation in the fix commit, the case code skill C4.3
names ("An existing test changes only when the behaviour it tests is the bug, and the description says so"),
and puts every new test in its own commit. B keeps all test edits out of the fix commit but touches the same
line in two commits (delete, then re-add its opposite), and adds a commit whose only purpose is the next one.

Preferred: A. Evidence: the guide (section 3) "What a fix adds: a unit test, in the same commit or in a `tests:`
commit beside it"; marmarek on our #1006: tests that pass on main in one commit, "the fix with its tests in the
next"; Qubes maintainers never split one assertion away from the change that invalidates it in the history the
guide studied (no such commit found in 500). The new behaviour tests go in their own commit as the user asked.

Final tree stays `131973b2` (the same files as the tested commit), so no new end-to-end run; the proof page's
commit `8e49acd8` and the new head have the same tree, which the body's testing fold says in a clause. Base
stays `a9419362` (main `fb2b66d8` differs by one unrelated test file; merge clean). Each commit: CI's black,
pylint, mypy and the touched unit modules on its own. Shape round on the final tree in this lane.

## Options for the text

T1. Visible: what breaks (backup with dom0 fails on an immutable file in dom0 home; every backup with dom0
    changes root-owned files to the user); cause in one sentence; change: drop the chown, why (added in 2012
    when the backup ran as the dom0 user, qubesd reads as root now, restore already gives the restored files to
    the user); one sentence that `test_613` asserted the removed call. One behaviour change a maintainer must
    know: the archive now stores root-owned files with their real owner. Testing fold 3-5 sentences with the
    proof link and the screenshot pair link, one fold of decisive lines, `Fixes QubesOS/qubes-issues#8867`,
    disclosure sentence.
T2. Embed the three wizard screenshots visibly. Rejected: not a GUI PR; the error text is in the decisive lines
    and the screenshots are on the proof page.

Preferred: T1. Title unchanged: "backup: don't chown dom0 home before backup [bug:mid]". No reply file.

## Not done

The leftover `home-restore-*` directory after a failed restore in the test helper stays a tracker note (w2d).

## Decision after round 1

Layout B (three commits: test expectation removed, fix, new tests), final tree `131973b2` unchanged. T1 with
test names in the spoiler and one plain fold per run; the live package is the 4.3.53 backport. Next round: shape
on tree `131973b2732bdc59159f1c3815f2a73f4ae2d516`.
