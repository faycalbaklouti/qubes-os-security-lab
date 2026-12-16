# QubesOS/qubes-core-admin#1017: push

Two commits replace the PR's one commit, with one force-push. Bundle: qubes-core-admin-1017-v3.bundle, branch
`fix/feature-check-unknown-options`; it needs base `54618967645f712a6cab3f412b29584d8a2a75d1` in the receiving repository.

- Fix commit `787840e7cb07a9de07f7242c92a2f7f5f52c4d07` (tree `cd7bf28aee58264f4cd05605f8ddac1fe57d7497`), then tests commit `7088c12acfabe1cfc7188848d193ff0ad43d7d2b`.
- Final tree `f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415`: the tree of the shape round (RESUBMIT-V3-core-admin-6-PR-1017 round 2, clean).
- Author and committer of both: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>. Unsigned, no trailers.
- PR head seen: `fc22566c79dda2d4b018a840ba1472f38733bf3f` (GitHub snapshot 2026-12-16T06:16Z, no review or comment by a person).

Commands, in a clone of the fork that has the base:

    git fetch <bundle> fix/feature-check-unknown-options
    git rev-parse FETCH_HEAD             # 7088c12acfabe1cfc7188848d193ff0ad43d7d2b
    git rev-parse 'FETCH_HEAD^{tree}'    # f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415
    git checkout -B fix/feature-check-unknown-options FETCH_HEAD
    git rebase --exec 'git commit --amend --no-edit -S' HEAD~2   # sign both commits, nothing else
    git rev-parse 'HEAD^{tree}'          # must still be f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415
    git rev-parse 'HEAD~1^{tree}'        # must still be cd7bf28aee58264f4cd05605f8ddac1fe57d7497
    git push --force-with-lease=fix/feature-check-unknown-options:fc22566c79dda2d4b018a840ba1472f38733bf3f <fork> HEAD:fix/feature-check-unknown-options

Before the push, read the PR again: the head must still be `fc22566c79dda2d4b018a840ba1472f38733bf3f` with no review or comment by a person. Any
edit other than the signatures needs a new shape round. After the push, edit the body in place (body.md) and the
title (title.txt).
