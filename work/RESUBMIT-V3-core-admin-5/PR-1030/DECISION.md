# QubesOS/qubes-core-admin#1030: decision

Keep the code of the earlier rework (lane RESUBMIT-CODE-core-admin-w2d) and split it into three commits. Written
by Claude Opus 5.5 (this lane), 16 Dec 2026.

- PR head read: `323a8efc729b146ee3261b18ab358bf29a030250` (open, only the codecov comment, no review).
- Final branch `fix/8867-dom0-home-chown` on `a9419362`:
  1. `9a8d6155` "tests: don't expect a chown in test_613" (one assertion line removed; passes on main)
  2. `e11ea7d8` "backup: don't chown dom0 home before backup" (`qubes/backup.py` -5 only, `Fixes` line)
  3. `f1a025e3` "tests: back up dom0 home with root-owned and immutable files" (`assert_not_called()` in
     test_613, two integration tests)
  Head `f1a025e3215b1883fbd961fc894ed8718ab10a49`, tree `131973b2732bdc59159f1c3815f2a73f4ae2d516`, which is
  the tree of the earlier tested and shape-reviewed commit `8e49acd8`.
- Why three commits: the user's 15 Dec rule keeps every test edit out of the fix commit, and every commit has to
  pass on its own; test_613 asserted the chown the fix removes (council round 1, GPT 6.3 Astra, chose this).
- Writers: the five deleted lines and the test_613 line by Claude Opus 5.5 (lane REPLY-8867; RESUBMIT-ATTRIB
  counts 293 Opus messages and no other model); the integration tests and the fix commit message by Claude
  Fable 5.2 (lane w2d, transcript on aws2). The split, the two tests commit messages and the removal of the
  assertion line in commit 1 by Claude Opus 5.5 in this lane.
- `git diff --shortstat`: PR head 3 files, +60 -6; final 3 files, +47 -6.
- Checks per commit (Fedora 41 container, ci/checks-*.log): black, pylint 10.00/10, mypy exit 0; api_admin and
  backup modules 310 passed, 5 skipped on main and on each of the three commits.
- style-check: commit messages 0 failures (WARN: `backup:` prefix, the PR's existing subject; the repository
  uses component prefixes such as `storage:`); shape 0 failures, WARN old-tests: one line removed from
  test_613 because it asserted the chown that the fix removes.
- No new end-to-end run: the tree is unchanged.
- Council: RESUBMIT-V3-core-admin-5-PR-1030 round 1 (plan, blocking, answered), round 2 (shape, clean, `ship`,
  tree `131973b2`). Body: RESUBMIT-V3-core-admin-5-PR-1030-body.
- Our comment on QubesOS/qubes-issues#8867 is corrected by queue item
  TIGHTEN-POSTS-20261214-r19-QubesOS-qubes-issues-8867-c7688858107 (another lane).
