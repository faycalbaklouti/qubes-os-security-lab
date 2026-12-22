# Historical backport verification

The [December 21 question](https://github.com/QubesOS/qubes-core-admin/pull/1018#issuecomment-7913574516) is a top-level PR comment (`2026-12-21T13:27:35Z`). The complete PR snapshot taken `2026-12-22T16:40:12Z` contains Ben's comment and the earlier Codecov comment, with no human response or review. The submissions list, both action logs and the queue's `items`, `claimed`, `done` and `held` records show the existing PR and its previous body edits, not an answer to this question.

| Role | Object |
|---|---|
| Original on `main` | [`5bf99a91`](https://github.com/QubesOS/qubes-core-admin/commit/5bf99a91701c47b12c34daf10fa8546f6db46e24) |
| Parent of original | [`cbc49fc8`](https://github.com/QubesOS/qubes-core-admin/commit/cbc49fc8033bfa8bc15f89bb7ec3ebd5f91942aa) |
| Parent on `release4.3` | [`16d5a733`](https://github.com/QubesOS/qubes-core-admin/commit/16d5a7333423497c0dcfd4ced50a69e958b0743b) |
| Published pick on `release4.3` | [`a1bc31ab`](https://github.com/QubesOS/qubes-core-admin/commit/a1bc31ab89204764f3124dc09e092e6e95d0c1dc) |

The published pick names the original in its cherry-pick trailer. In `qubes/vm/qubesvm.py` the original only changes `return` to `return None` in `shutdown()`. The published backport leaves `shutdown()` as it was on the release branch and deletes the nine `get_power_state()` docstring lines. `git log -S'Machine is S3-suspended.'` found the removal on `release4.3`, not `main`. `git range-diff` between the two single-commit ranges shows the difference.

Git 2.43.0 replayed `git cherry-pick -x 5bf99a91701c47b12c34daf10fa8546f6db46e24` from a detached worktree at the release parent. Default, explicit `ort` and explicit `recursive` all exited 1 with `CONFLICT (content): Merge conflict in qubes/vm/qubesvm.py`. With reuse of recorded resolutions disabled, the `shutdown()` conflict was the stopped file's only difference from the release parent. The four other files merged into the index and matched their blobs in the published pick. The unmerged file still had all nine rows. The recorded commit is not what the automatic merge produced, but does not tell us which commands or edits the operator used.

The requested lab repository path is absent. The replay used a throwaway clone populated from an existing aws2 clone, then refreshed its `main` and `release4.3` refs from public upstream and checked the historical commits' ancestry. The replay worktree and temporary clone were removed. No Qubes runtime test was needed for the Git-history question. No validation-bypass example was created or tested.

Artifacts: `replay-backport.sh`, `cherry-pick-replay.txt` (exact output), `range-diff.txt`.
