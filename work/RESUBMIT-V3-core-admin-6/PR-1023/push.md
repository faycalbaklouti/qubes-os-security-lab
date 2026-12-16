# QubesOS/qubes-core-admin#1023: push

Two commits replace the PR's one commit, with one force-push. Bundle: qubes-core-admin-1023-v3.bundle, branch
`fix/features-request-limit`; it needs base `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` in the receiving repository.

- Fix commit `3dae95f8c96c76c63d7b8241a5307bfb051e32ed` (tree `a22e7b1cbd1ab2576a17751806375c8352a5f5a9`), then tests commit `3f8c906bd842cd06ddf012b58a34f47e2f7624d0`.
- Final tree `0fb89e09822be47545ee0c3ac2cf9115292731e3`: the tree of the shape round (RESUBMIT-V3-core-admin-6-PR-1023 round 2, clean).
- Author and committer of both: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>. Unsigned, no trailers.
- PR head seen: `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd` (GitHub snapshot 2026-12-16T06:16Z, no review or comment by a person).

Commands, in a clone of the fork that has the base:

    git fetch <bundle> fix/features-request-limit
    git rev-parse FETCH_HEAD             # 3f8c906bd842cd06ddf012b58a34f47e2f7624d0
    git rev-parse 'FETCH_HEAD^{tree}'    # 0fb89e09822be47545ee0c3ac2cf9115292731e3
    git checkout -B fix/features-request-limit FETCH_HEAD
    git rebase --exec 'git commit --amend --no-edit -S' HEAD~2   # sign both commits, nothing else
    git rev-parse 'HEAD^{tree}'          # must still be 0fb89e09822be47545ee0c3ac2cf9115292731e3
    git rev-parse 'HEAD~1^{tree}'        # must still be a22e7b1cbd1ab2576a17751806375c8352a5f5a9
    git push --force-with-lease=fix/features-request-limit:84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd <fork> HEAD:fix/features-request-limit

Before the push, read the PR again: the head must still be `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd` with no review or comment by a person. Any
edit other than the signatures needs a new shape round. After the push, edit the body in place (body.md) and the
title (title.txt).
