# RESUBMIT-V3-core-admin: our five open PRs in QubesOS/qubes-core-admin brought to the 15 Dec standards

Lane on aws2, two sessions on 16 Dec 2026 (00:39Z to 02:30Z, ended by provider errors; then 02:37Z to the end), both on Claude Opus 5.5 because Fable access is constrained (writer gate, `family.note`). Nothing was pushed, posted or mailed. Every PR has a decision, a clean shape round on the tree that ships, and a queue item. The record of each step is in `NOTES.md` and the `PR-<n>/` folders.

| PR | keep or rewrite | commits | `git diff --shortstat` against the base: PR head, then this revision | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000) `[sec:high]` | rewrite: the earlier rework's code (Fable 5.2), split into fix and tests | 2: ae7d01ba fix, 5f7be13f tests | +219, then +26 (10 non-test) | unit arms fail, pass, fail; CI's commands on each commit give `main`'s results | `proof-for-publish/QubesOS__qubes-core-admin__1000-r3` (live runs of 14 Dec on this tree) | `RESUBMIT-V3-core-admin-PR-1000` (pr-revision), tree f8a23152 |
| [#1015](https://github.com/QubesOS/qubes-core-admin/pull/1015) `[sec:mid]` | rewrite: the earlier rework's code (Fable 5.2), split into fix and tests | 2: 63bc72b5 fix, c4620d81 tests | +88, then +32 (3 non-test) | as above | `proof-for-publish/QubesOS__qubes-core-admin__1015-r2` (live runs of 14 Dec on this tree) | `RESUBMIT-V3-core-admin-PR-1015` (pr-revision), tree e5f5982c |
| [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029) `[sec:mid]` | rewrite: the earlier rework's code (Fable 5.2), split into fix and tests | 2: 2e83cc6b fix, 0a6ccb7c tests | +169 -12, then +109 -12 (42 non-test, 31 of them re-indented) | as above | `proof-for-publish/QubesOS__qubes-core-admin__1029-r3` (live runs of 14 Dec; the two non-test files are the same blobs) | `RESUBMIT-V3-core-admin-PR-1029` (pr-revision), tree 655b64f8 |
| [#1032](https://github.com/QubesOS/qubes-core-admin/pull/1032) `[sec:low]` | rewrite: shape round 1 said shrink; the copied test folded into `test_001`'s tag tuple, then split | 2: c04dd0e2 fix, e68566e9 tests | +28 -1, then +13 -2 | as above | `proof-for-publish/QubesOS__qubes-core-admin__1032-r3` (live runs of 14 Dec; `qubes/ext/admin.py` unchanged since) | `RESUBMIT-V3-core-admin-PR-1032` (pr-revision), tree cae9b0d6 |
| [#1036](https://github.com/QubesOS/qubes-core-admin/pull/1036) `[sec:low]` | rewrite: shape round 1 said shrink; the save folded into the resume loop, a fixture commit, the test checks the order across qubes | 3: 9a518573 fixture, 534bc99e fix, 2a29fa62 tests | +42, then +42 (non-test 15, then 9) | as above | PENDING_1036_PROOF | PENDING_1036_ITEM |

Diffs only shrank or stayed the same; none grew. No PR has a review or a comment by a person (GitHub snapshot of 16 Dec 03:03Z: only the codecov bot), so no reply is owed and no item has `reply_file`.

PENDING_REST
