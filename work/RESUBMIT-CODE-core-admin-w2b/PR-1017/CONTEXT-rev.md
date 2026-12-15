# Context for reviewers of the revision of QubesOS/qubes-core-admin#1017

- The artifact is the one commit that would replace the PR's commit: fa0f7488 on `main` 54618967, in the
  worktree `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/new1017` (branch `fix/feature-check-unknown-options`). Read it with git or directly;
  don't change anything there. `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/main` is unmodified `main`, `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/pr1017` the PR as it is on
  GitHub (`pr-1017-current.patch`).
- `PLAN.md`: options, trade-offs, the decision after round 1. `RESPONSES.md`: the answers to round 1.
- `unit-arms.txt`: the test with the fix, with `qubes/api/admin.py` from `main`, with the fix again, and two
  mutations. `scratch-forms.txt`: what each argument form answers on `main`, on the PR head and with the
  revision (scratch, not committed).
- No maintainer has reviewed or commented on this PR; the only comment is the Codecov bot's. marmarek labelled
  the linked issue QubesOS/qubes-issues#11374 `P: minor`.
- Round 2 (patch) was clean; its answers are in `RESPONSES-round-2.md`. Since then only the commit message changed; the tree is f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415.
- CI's commands on the commit: black, pylint (10.00/10, no message) and mypy as on `main`; the full unit suite fails only where `main` fails in this container (storage tests that need loop devices, LVM or sudo).
- Still to run: the live run on an installed package.
