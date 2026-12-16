# QubesOS/qubes-core-admin#1021: push

Two commits replace the PR's one commit, with one force-push. Bundle: qubes-core-admin-1021-v3.bundle, branch
`fix/required-block-readonly`; it needs base `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` in the receiving repository.

- Fix commit `471d013e5a0a05d8bd42490c2407fff7f0b6fcbc` (tree `d00d40cb873bb66fe0e086003c1b4b57dd39986d`), then tests commit `731d27ca54316a895c98875635676815f9ec087e`.
- Final tree `71e4a59a746899c8aa9740a7d56a69c464a104b6`: the tree of the shape round (RESUBMIT-V3-core-admin-6-PR-1021 round 3, clean).
- Author and committer of both: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>. Unsigned, no trailers.
- PR head seen: `5a27130c142c5ffadd2ff116b97b36d43aaea3b6` (GitHub snapshot 2026-12-16T06:16Z, no review or comment by a person).

Commands, in a clone of the fork that has the base:

    git fetch <bundle> fix/required-block-readonly
    git rev-parse FETCH_HEAD             # 731d27ca54316a895c98875635676815f9ec087e
    git rev-parse 'FETCH_HEAD^{tree}'    # 71e4a59a746899c8aa9740a7d56a69c464a104b6
    git checkout -B fix/required-block-readonly FETCH_HEAD
    git rebase --exec 'git commit --amend --no-edit -S' HEAD~2   # sign both commits, nothing else
    git rev-parse 'HEAD^{tree}'          # must still be 71e4a59a746899c8aa9740a7d56a69c464a104b6
    git rev-parse 'HEAD~1^{tree}'        # must still be d00d40cb873bb66fe0e086003c1b4b57dd39986d
    git push --force-with-lease=fix/required-block-readonly:5a27130c142c5ffadd2ff116b97b36d43aaea3b6 <fork> HEAD:fix/required-block-readonly

Before the push, read the PR again: the head must still be `5a27130c142c5ffadd2ff116b97b36d43aaea3b6` with no review or comment by a person. Any
edit other than the signatures needs a new shape round. After the push, edit the body in place (body.md) and the
title (title.txt).
