# QubesOS/qubes-core-admin#1018: push

No push. The code stays as it is.

- PR head: `ac008e381e6dec59fb3755924b2dbf393bcafd9c` on `faycalbaklouti/qubes-core-admin`, branch
  `fix/r43-power-state-docstring`, base `release4.3`.
- Tree: `26666fb75658a31a8c70ff140c6c430d47ffd158` (the tree of the shape round RCW2B-1018 round 1).
- The commit is already signed (`policy/qubesos/code-signing`: "Signed with C639016166787AC6") and its GitLab
  pipeline passed. Don't amend or re-sign it.

The bundle `qubes-core-admin-1018-keep.bundle` holds that same commit, only so the judge can compare:

    git fetch <bundle> fix/r43-power-state-docstring
    git rev-parse FETCH_HEAD            # ac008e381e6dec59fb3755924b2dbf393bcafd9c
    git rev-parse FETCH_HEAD^{tree}     # 26666fb75658a31a8c70ff140c6c430d47ffd158

What the judge does with this item: have the PR body written again from FACTS.md by the prose step (the model
line is missing and one count is wrong, see "Corrections" there), run the D6 check on it, and edit the body in
place. Nothing else changes on the PR.
