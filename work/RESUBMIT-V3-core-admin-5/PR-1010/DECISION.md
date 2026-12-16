# QubesOS/qubes-core-admin#1010: decision

Withdraw: close the PR with one short comment, push nothing. Reuses the decision of lane
RESUBMIT-CODE-core-admin-w2a (Claude Fable 5.2, 14 Dec), checked again by Claude Opus 5.5 in this lane on
16 Dec 2026.

- PR head read: `a25d39c9fa886a070e5593074d79a9a38c4cb2cf`, open, only the codecov comment, no review.
- Reason: the filter checks which qube creates the new qube, not who set the feature, so it also drops protected
  tags that dom0 configured for a creator other than dom0 (shown in the 12 Dec run). The owner of the check
  would be the feature write; that change could alter which features a restore accepts, nobody asked for it,
  and no additional access was demonstrated. It stays in the tracker. Non-security, found by code analysis,
  no user report (marmarek, qubes-devel msg06016).
- Tag stays `[bug:low]`, below the `security` label on the closed QubesOS/qubes-issues#11317, for the stated
  reason that no additional access was demonstrated.
- `git diff --shortstat`: PR head 2 files, +36; after: nothing ships. No shape round: no tree ships.
- Council: RESUBMIT-V3-core-admin-5-PR-1010 round 1 (plan, blocking: no unreviewed body edit, answered by
  dropping it), round 2 (plan, clean). Comment: RESUBMIT-V3-core-admin-5-PR-1010-body.
- Left for the orchestrator: the live body has visible test narration and lab names in its excerpt and folds
  (`e2e-l1-mgmt`, `e2e-l1-child`, `e2e-l1-child2`, `30-e2e-l1.policy`, tags with the `e2e-l1` prefix) and
  an out-of-date release4.3 paragraph; a reviewed body edit would be its own item.
