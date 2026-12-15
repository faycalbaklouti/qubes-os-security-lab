# Push plan: QubesOS/qubes-core-admin#1006, fork branch `qmemman-surplus-rate-limit`

The PR head `8b194aea` (base `e27c86b6`) conflicts with main since ben-grande's qmemman commits `7b50ef36`
"Reserve domain memory on reboot" and `4db39d6c` "Ease reading large numbers with separators". The branch below is
the rebase onto current main. Both commits are unsigned (sign them as usual); author and committer are
`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The PR title stays as it is.

| | commit | tree |
|---|---|---|
| parent: upstream `main` | `e4f81ba169bc5cd467c26ab9cf7f2970497a07af` | `462676861017d1316e7c360a276d5921ec54f831` |
| 1 `tests: add qmemman significance and urgent balance tests` | `d5ecd3e8dcf58ce63dd40becf26eb7832b968c99` | `2dfe8ce40f5b96b712aed3bf88a004e3e2419ee4` |
| 2 `qmemman: rate-limit surplus-only memory rebalances` | `556875ea3036d99567e3db650ec9bbec27da1a41` | `1f3fc017789b505de7c40f643511b36e269c3287` |

Commit 2's tree is the one built and tested end to end (as `c8ec85a1`, which had the longer commit message).
Commit 1 is unchanged from the reviewed split apart from the new base.

Files in this directory:

| file | sha256 |
|---|---|
| `qubes-core-admin-1006-rebased.bundle` (ref `refs/heads/rb1006v3`, needs `e4f81ba1`) | `4d20f2b41d4d6d418b152c1429cde15572b9a75b08df76f962ccdecbe28ce051` |
| `0001-tests-add-qmemman-significance-and-urgent-balance-te.patch` | `0cb0829d10c0605106e9a8bcb687ebde871396ce615a0bc83f35bd5e5c847451` |
| `0002-qmemman-rate-limit-surplus-only-memory-rebalances.patch` | `046fd9d76b0f6548315cd4effa888c9b0be85850d32538e224379919255f837e` |

`git am` of the two patches onto `e4f81ba1` gives the same two trees as the bundle (checked).

Steps:

1. `git fetch <bundle> rb1006v3:rb1006-judge`, then check `git rev-parse rb1006-judge` = `556875ea...` and
   `git rev-parse rb1006-judge~2` = `e4f81ba1...`.
2. If upstream `main` moved since `e4f81ba1`, run
   `git log e4f81ba1..origin/main -- qubes/qmemman qubes/tools/qmemmand.py qubes/tests/qmemman.py`.
   Empty: rebase onto the new main and check that `git range-diff e4f81ba1..rb1006-judge origin/main..HEAD` shows
   both commits unchanged. Not empty: hold the item and say so; the lane rebases and tests again.
3. Sign both commits without changing their trees, for example
   `git rebase --exec 'git commit --amend --no-edit -n -S' e4f81ba1`, then check
   `git rev-parse HEAD^{tree} HEAD~1^{tree}` against the table.
4. `git push --force-with-lease=qmemman-surplus-rate-limit:8b194aea68299f6d2bf55f207056e5f8ec62d998 <fork remote> HEAD:qmemman-surplus-rate-limit`
5. Publish `proof-for-publish/QubesOS__qubes-core-admin__1006-rebased/`, replace `<PROOF_URL>` in `pr-body.md` with
   the permalink of its `README.md`, and replace the PR body with `pr-body.md` (one in-place edit).
6. Post `reply.md` as one comment.
