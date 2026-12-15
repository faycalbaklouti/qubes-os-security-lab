# Context for reviewers of the revision of QubesOS/qubes-core-admin#1015

- The artifact is the one commit that would replace the PR's commit: cc29073e on `main` 54618967 (tree
  e5f5982c), in the worktree `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/new1015` (branch `fix/preload-dispvm-refresh-firewall-tags`, the PR's
  branch name). Read it with git or directly; don't change anything there. `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/main` is unmodified
  `main`, `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/pr1015` the PR as it is on GitHub (`pr-1015-current.patch`), `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/r43` is
  `release4.3`, `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/bp43` is v4.3.53 with the commit cherry-picked (the tree of the live run).
- Round 3 judged the same tree and blocked on one point: the new integration test had not run. It has now, in
  three arms. Round 4 was clean. Only the commit message changed since round 3; `RESPONSES-round-3.md` and
  `RESPONSES-round-4.md` answer every point; `PLAN.md` ends with the decisions after rounds 2 and 3; `DECISION.md` has the owner of the
  state, the sizes, the duplication counts and the must-keep-working list.
- Integration test, in dom0 of the test system (Qubes OS 4.3.2) with a user session, packages built from the
  repository's spec. `integ-01-tests-only.log`: stock runtime with the new test. `integ-02-with-commit.log`:
  with the commit. `integ-03-tests-only-again.log`: stock runtime again. `test_021` runs beside `test_022`
  in the first two, so a broken set-up can't pass for a result.
- Live run on the same system. `live-01-stock.log`: stock qubes-core-dom0 4.3.53. `live-02-with-commit.log`:
  v4.3.53 plus the commit. `live-03-stock-again.log`: stock again. Case 3 is the reported problem, cases 1,
  2, 5, 6 and 7 are the must-keep-working list, L1 and L2 change the firewall while a preloaded disposable is
  still starting (not repeated in the third run). The `-journal.txt` files have the qubesd journal lines of
  each run. `live-01-stock-first-run.log` is an earlier run of the stock package whose cases L2 and L4 change
  a property instead: they show what the existing refresh path does to a disposable that is still starting or
  already requested.
- `unit-arms.txt`: the unit test with the commit, with `qubes/vm/dispvm.py` from `main`, with the commit
  again; the same on the `release4.3` cherry-pick. `ci.txt`: CI's commands on the commit and on `main`:
  black exit 0, pylint 10.00/10 with no message, mypy with no issue; the full unit suite gives the same
  numbers on both (14 failed, 36 errors: storage tests that need loop devices, LVM or sudo).
  `expiry-scratch.txt`: what the comparison does when a rule expires (scratch, not committed).
- Still to run: one more live case in two arms, a qubesd restart while a preloaded disposable of a disposable
  template with custom rules waits (`RESPONSES-round-3.md` says why). The test system is busy with another
  PR's run until then.
- `style-check --kind shape` on this tree: no FAIL, two `test-copy` warnings for the set-up lines the new
  integration test shares with `test_019` to `test_021` (one copy per reason in that file).
- No maintainer has reviewed or commented on this PR; the only comment is the Codecov bot's. The linked issue
  QubesOS/qubes-issues#11372 is ours and has no maintainer comment. The cross-family kind check of 14 Dec
  confirmed `[sec:mid]` for this PR.
