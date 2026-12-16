# Push procedure for the QubesOS/qubes-core-qubesdb#89 revision (lane RESUBMIT-V3-core-qubesdb-2)

- PR: https://github.com/QubesOS/qubes-core-qubesdb/pull/89
- Head read on 2026-12-16 (snapshot 06:16Z): faycalbaklouti:fix/zero-freed-entries-and-init-vchan =
  26bc7ef913453ddc8dfcb338031f9e4edf47df81, one commit on main ec6e82998c4a. No comments, no reviews.
- Revision: one commit on the same base that replaces 26bc7ef (force-push with lease). Title and body change.
  - bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qubesdb-2/PR-89/qubes-core-qubesdb-89-rev2.bundle
    (refs/heads/rv3-qdb-89 = a5393e4ff6768b747bf00e8eb4da7cc5eae588f8; prerequisite ec6e8299 = upstream main)
  - tree: 45e5eb1ecf3ff3a283d5b2a85af6dfe5893da33e (shape round 3: ship; must be unchanged after signing)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers
- The branch name still says "zero-freed-entries-and-init-vchan"; it is the PR's head branch and stays as it is.

Commands, in a clone of faycalbaklouti/qubes-core-qubesdb with upstream main fetched:

    git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qubesdb-2/PR-89/qubes-core-qubesdb-89-rev2.bundle rv3-qdb-89:rv3-qdb-89
    git checkout rv3-qdb-89
    git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{tree}')" = 45e5eb1ecf3ff3a283d5b2a85af6dfe5893da33e
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    git push --force-with-lease=fix/zero-freed-entries-and-init-vchan:26bc7ef913453ddc8dfcb338031f9e4edf47df81 \
        origin HEAD:fix/zero-freed-entries-and-init-vchan

Then re-read the PR (head, comments, reviews). Edit the title to title.txt and the body to body.md in place,
after the publisher has replaced https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-qubesdb__89-rev2/README.md with the permalink of proofs/QubesOS__qubes-core-qubesdb__89-rev2/README.md.
Log each action. No reply: nobody asked for the change.
