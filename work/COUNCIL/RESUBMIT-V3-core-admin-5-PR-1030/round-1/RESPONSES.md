# Responses, RESUBMIT-V3-core-admin-5-PR-1030 round 1 (plan)

Author: Claude Opus 5.5.

BLOCKING
- A puts a test change in the fix commit: accepted; layout B. Commit 1 "tests: don't expect a chown in
  test_613" deletes only the `assert_called_once()` line (passes on main). Commit 2 "backup: don't chown dom0
  home before backup" touches only `qubes/backup.py` (-5) and carries `Fixes QubesOS/qubes-issues#8867`.
  Commit 3 "tests: back up dom0 home with root-owned and immutable files" adds `assert_not_called()` and the
  two integration tests. The final tree is `131973b2`, byte for byte the tested and earlier shape-reviewed tree
  (checked with `git rev-parse HEAD^{tree}`). The user's 15 Dec rule decides over the repository's habit here;
  the critic is right that #1006 doesn't override it.
- test_613 in the visible text, one fold: accepted. FACTS.md places test names and the test_613 change in the
  bold Testing and verification spoiler, followed by one plain fold per run.
- Tested package vs reviewed tree: accepted. FACTS.md says the live run used 4.3.53 rebuilt with the commit's
  changes to `qubes/backup.py` and `qubes/tests/integ/backup.py` (test_613 doesn't exist in 4.3.53), that the
  unit tests and CI's commands ran on main's branch, and keeps the ordinary backup/restore result and the
  untested destination-qube case.

NON-BLOCKING
- Keep the deletion, the two tests with `create_local_file(..., mode="x")`, the tracker note: agreed.
- Overstated evidence about #1006 and "maintainers never split": accepted; both claims are gone (the choice is
  B now, on the user's rule).
- "Even requesting a backup summary changes the owner": accepted into FACTS.md.
- History in the fix commit, the two mechanisms visible: accepted; the commit message already carries #492 and
  2012; FACTS.md gives the two short sentences.
- Title, tag, Fixes line in the fix commit and the body, disclosure: agreed; the fix commit has the Fixes line.
- Screenshot pair in the spoiler, linked: accepted.
- Earlier comment on #8867: the correction is queue item TIGHTEN-POSTS-20261214-r19-QubesOS-qubes-issues-8867-
  c7688858107 of another lane; this item adds no reply and the note tells the judge.
