# Context for reviewers of the revision of QubesOS/qubes-core-admin#1014

- The artifact is the one commit that would replace the PR's commit: cd7808ed on `main` 54618967, in the
  worktree `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/new1014` (branch `fix/dispvm-sync-audiovm-guivm-tags`). `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/main` is unmodified `main`,
  `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/pr1014` the PR as it is on GitHub (`pr-1014-current.patch`). Read them; don't change anything.
- The two handlers and the event-filter entry are the same as in the PR today; the tests are smaller, the two
  handler comments are reworded, and the commit message is new.
- `PLAN.md`, `DECISION.md`: the reasons. `RESPONSES-round-3.md`: the answers to round 3, which led to this
  commit (earlier rounds: `/srv/lanes/council/RCW2B-1014/`).
- `1014-final.txt`: the tests with the commit (6 passed: the two new tests and four neighbours), with
  `qubes/ext/gui.py` and `qubes/ext/audio.py` from `main` (the two new tests fail), with the commit again; then the project's unittest runner, which shows all four subtests failing without the fix.
- No maintainer has reviewed or commented on this PR; the only comment is the Codecov bot's.
