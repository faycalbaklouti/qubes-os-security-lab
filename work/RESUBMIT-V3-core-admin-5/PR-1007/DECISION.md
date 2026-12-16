# QubesOS/qubes-core-admin#1007: decision

Withdraw: close the PR with one short comment, push nothing. Reuses the decision of lane
RESUBMIT-CODE-core-admin-w2a (Claude Fable 5.2, 14 Dec), checked again by Claude Opus 5.5 in this lane on
16 Dec 2026.

- PR head read: `5ba01b24ab92f134361ab7dab3862e8048f7c83d`, open, only the codecov comment, no review.
- Reasons: I couldn't find a user report about this scan; the scan used less CPU time, but I couldn't tell
  whether backups finished sooner; marmarek asked on qubes-devel (msg06016) to put user-reported problems first
  and called a shortcut in our #999 "excessive micro-optimization". Keeping the code would still need its tests
  rewritten (`test_022` counts `range` calls), and a smaller rewrite still asks a review for an unshown gain.
- `git diff --shortstat`: PR head 2 files, +95; after: nothing ships. No shape round: no tree ships.
- Council: RESUBMIT-V3-core-admin-5-PR-1007 round 1 (plan, blocking: no unreviewed body edit, answered by
  dropping it), round 2 (plan, clean). Comment: RESUBMIT-V3-core-admin-5-PR-1007-body.
- Left for the orchestrator: the live body's folds name lab qubes and builds (`e2e-px2-a`,
  `vm-e2e-px2-a-private`, `vm-e2e-px2-empty-private`, `px2base1007`, `px2pr1007`,
  `/var/tmp/e2e-px2/bk1007/`); a reviewed body edit would be its own item.
