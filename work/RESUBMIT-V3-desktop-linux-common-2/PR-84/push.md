# Push procedure for the QubesOS/qubes-desktop-linux-common#84 revision (lane RESUBMIT-V3-desktop-linux-common-2)

- PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/84 (open, no review and no human comment).
- Head read on 2026-12-16 (~07:45Z, `git fetch origin pull/84/head`): 4f6747816a511fc951525b961ac4b08a62550314,
  branch faycalbaklouti:fix/appicons-path-traversal, one commit on main 992d022cd39bc4523d67d62d52f2f4374b6ff0e1
  (still the tip of main).
- Revision: two commits on the same base that replace 4f674781 (force-push with lease). Commit 1 is the fix, commit 2
  the test (C4.7). Each commit was run through the repository's CI job on its own. Both were written in this lane's
  session of 16 Dec from 07:42 UTC (Claude Opus 5.5); nothing was reused from RESUBMIT-CODE-desktop-linux-common-w2.
  - bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-desktop-linux-common-2/PR-84/qubes-desktop-linux-common-84-rv3.bundle
    (refs/heads/fix/appicons-path-traversal = a0447901c0a85be9939b15f3e73370e454212d13; prerequisite 992d022c = upstream main)
  - commit 1 80a749c796313df839f271747d5f8f9e02eca007, tree 87990ce2f8481dc0e0e76982b8ddb7911d5ecaf6
  - commit 2 a0447901c0a85be9939b15f3e73370e454212d13, tree 6a89d02947ed4920131035ea859f453e59931844 (shape-reviewed,
    COUNCIL/RESUBMIT-V3-desktop-linux-common-2-PR-84/round-3; must be unchanged after signing)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers

Commands, in a clone of faycalbaklouti/qubes-desktop-linux-common with upstream main fetched:

    git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-desktop-linux-common-2/PR-84/qubes-desktop-linux-common-84-rv3.bundle fix/appicons-path-traversal:rv3-pr84
    git checkout rv3-pr84
    git rebase --exec "git commit --amend --no-edit -S'C639016166787AC6'" 992d022cd39bc4523d67d62d52f2f4374b6ff0e1
    test "$(git rev-parse 'HEAD~1^{tree}')" = 87990ce2f8481dc0e0e76982b8ddb7911d5ecaf6
    test "$(git rev-parse 'HEAD^{tree}')" = 6a89d02947ed4920131035ea859f453e59931844
    git log --format='%an <%ae> | %cn <%ce> | %G? | %s' 992d022c..HEAD
    git push --force-with-lease=fix/appicons-path-traversal:4f6747816a511fc951525b961ac4b08a62550314 \
        origin HEAD:fix/appicons-path-traversal

Then: re-read the PR (head, comments, reviews); replace the body with body.md in place (title unchanged); log each
action with log_action.sh. No reply: nobody asked for this change.
