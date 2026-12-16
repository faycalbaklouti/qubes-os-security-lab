# Push procedure for the QubesOS/qubes-core-qubesdb#88 revision (lane RESUBMIT-V3-core-qubesdb)

- PR: https://github.com/QubesOS/qubes-core-qubesdb/pull/88
- Head read on 2026-12-16 (snapshot 01:58Z, anonymous API ~03:10Z): faycalbaklouti:fix/dom0-quotas-and-nonblocking-vchan =
  d6b5e2834ba2fbb324be3b4cbcf5ec297fe21974, one commit on main ec6e82998c4a. No comments, no reviews.
  Upstream main is still ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9.
- Revision: one commit on the same base that replaces d6b5e283 (single commit that must be replaced: force-push with
  lease). The PR is narrowed to the storage limit; see DECISION.md. Title and body change.
  - bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qubesdb/PR-88/qubes-core-qubesdb-88-rev2.bundle
    (refs/heads/rv3-qdb-88 = ecd32b7a1bebf3320cbd200fbd99d7a2027386d6; prerequisite ec6e8299 = upstream main)
  - tree: f8f464637856116dbc4ab35755c1afb03253c182 (shape round 3: ship; must be unchanged after signing)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers
- The branch name still says "nonblocking-vchan"; it is the PR's head branch and stays as it is.

Commands, in a clone of faycalbaklouti/qubes-core-qubesdb with upstream main fetched:

    git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-qubesdb/PR-88/qubes-core-qubesdb-88-rev2.bundle rv3-qdb-88:rv3-qdb-88
    git checkout rv3-qdb-88
    git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{tree}')" = f8f464637856116dbc4ab35755c1afb03253c182
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    git push --force-with-lease=fix/dom0-quotas-and-nonblocking-vchan:d6b5e2834ba2fbb324be3b4cbcf5ec297fe21974 \
        origin HEAD:fix/dom0-quotas-and-nonblocking-vchan

Then: re-read the PR (head, comments, reviews); edit the title to title.txt and the body to body.md in place (after the
publisher has replaced https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5238280092d1f9cd487da684f32199292045e990/proofs/QubesOS__qubes-core-qubesdb__88-rev2/README.md with the proof permalink); log each action with log_action.sh. No reply: nobody asked
for the change.
