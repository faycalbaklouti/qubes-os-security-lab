# Push procedure for the QubesOS/qubes-desktop-linux-common#83 revision (lane RESUBMIT-V3-desktop-linux-common)

- PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/83 (open, no review and no human comment).
- Head read on 2026-12-16 (~05:40Z, `git fetch origin pull/83/head`): 9428ee94454517e6479777f2d3780efd2c2e42fa,
  branch faycalbaklouti:appmenus-skip-auto-cleanup-dispvm, one commit on main 992d022cd39bc4523d67d62d52f2f4374b6ff0e1
  (still the tip of main).
- Revision: two commits on the same base that replace 9428ee94 (force-push with lease). Commit 1 is the fix, commit 2
  the test (C4.7). Each commit was run through the repository's CI job on its own. Both were written in this lane's
  session of 16 Dec from 04:49 UTC (Claude Opus 5.5).
  - bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-desktop-linux-common/PR-83/qubes-desktop-linux-common-83-rv4.bundle
    (refs/heads/appmenus-skip-auto-cleanup-dispvm = c562cfca32ef4137d0e17efd9f74cdfd3a699e33; prerequisite 992d022c = upstream main)
  - commit 1 37488048350df04df27229f3f233a3067a890dad, tree 3718339e4268dc4289ddde5915eef646a0e16f08
  - commit 2 c562cfca32ef4137d0e17efd9f74cdfd3a699e33, tree 7a92541d4b316c516328f37c9cf65568dc28d0cd (shape-reviewed,
    COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83-v4/round-2; must be unchanged after signing)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers

Commands, in a clone of faycalbaklouti/qubes-desktop-linux-common with upstream main fetched:

    git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-desktop-linux-common/PR-83/qubes-desktop-linux-common-83-rv4.bundle appmenus-skip-auto-cleanup-dispvm:rv4-pr83
    git checkout rv4-pr83
    git rebase --exec "git commit --amend --no-edit -S'C639016166787AC6'" 992d022cd39bc4523d67d62d52f2f4374b6ff0e1
    test "$(git rev-parse 'HEAD~1^{tree}')" = 3718339e4268dc4289ddde5915eef646a0e16f08
    test "$(git rev-parse 'HEAD^{tree}')" = 7a92541d4b316c516328f37c9cf65568dc28d0cd
    git log --format='%an <%ae> | %cn <%ce> | %G? | %s' 992d022c..HEAD
    git push --force-with-lease=appmenus-skip-auto-cleanup-dispvm:9428ee94454517e6479777f2d3780efd2c2e42fa \
        origin HEAD:appmenus-skip-auto-cleanup-dispvm

Then: re-read the PR (head, comments, reviews); replace the body with body.md in place and the title with
the line in title.txt (`appmenus: skip menu updates for auto-cleanup disposables [perf:low]`); log each
action with log_action.sh. No reply: nobody asked for this change.
