# Responses, RESUBMIT-V3-core-admin-4-PR-1025 round 1 (plan)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Diff before and after this round: 3 files changed, 34 insertions(+), 2 deletions(-) (unchanged; tree 5faa4510).

## BLOCKING

1. The published proof describes one commit. Accepted: a new proof page for the two commits shows that their final tree is the tree of 0d9fbc20 (5faa4510), CI on main a9419362 and on each commit, the three arms, and the tests on the branch merged into current main fb2b66d8. It links the live run at tracker 36a89112 and keeps its 4.3 backport note (the commit doesn't cherry-pick onto release4.3; the live package carried a backport whose code lines are the commit's). On the model record: attribution.json (DEEP-ATTRIB) names Claude Opus 5.5 as the writer of the PR's first commit, which the 14 Dec proof page didn't know; the item's `models` field and the pipeline's per-step table carry that. The reused code (the rework) is Claude Fable 5.2's.
2. Fold layout. Accepted: bold `Testing and verification` fold first (release, stock / rebuilt / stock results, must-keep-working checks, the backport caveat, untested scope, proof links), then plain folds with the decisive lines.
3. Our comments on QubesOS/qubes-issues#8618 and #9963 (and #9256) describe the dropped second commit. Out of scope for this item, recorded as its own follow-up: the edits need the current comment text, and this lane couldn't read it (the anonymous GitHub API was rate-limited at 06:40Z and the issue page doesn't render the comments without it). SUMMARY.md asks the orchestrator for a comment-edit item for each of the three, after a check that nobody has quoted them; the earlier lane RESUBMIT-CODE-core-admin-w2d recorded the same need (its SUMMARY.md, "Texts that need an edit in place").

## NON-BLOCKING

1. C3.7 justification. Accepted, recorded in the lane notes: lookup 2 places on base, 2 on head; `except KeyError` 0 and 2; the callbacks are in two extensions that don't import each other, `VMCollection` has no `get()`, and the second lookup in the gui handler stays unguarded.
2. Tests and their commit. Accepted as planned.
3. Title, tag, Fixes lines; mention the `admin.vm.tag.Set` symptom of #9256. Accepted.
4. First sentence. Accepted: "qubesd can't create a disposable from a disposable template that carries a created-by-* tag naming a removed qube."
5. Frequency words. Accepted: "A paranoid-mode restore leaves such a tag on the qubes it restores" is what the live run showed, and no "usual" or "every".
6. Present behaviour. Accepted: "Disposables still copy the tag, and both handlers still apply the creator's features while that qube exists."
7. Internal terms. Accepted: "CI and unit tests for each commit"; the CI commands ran locally in a container, not upstream CI, and the fold says so.
