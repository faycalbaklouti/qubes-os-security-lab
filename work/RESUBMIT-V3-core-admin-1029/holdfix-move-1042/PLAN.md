# Hold fix: name the conflict with #1042 in the move PR body

Item RESUBMIT-V3-core-admin-1029-ben2-move-pr (new draft PR "Detach the old net qube in property-set:netvm [bug:low]", QubesOS/qubes-core-admin). Writer: Claude Opus 5.5.

## Problem
The pre-judge held the body because our own open PR QubesOS/qubes-core-admin#1042 conflicts with this branch in qubes/vm/mix/net.py and the text doesn't say so (qubes-maintainer-review rule 3: name the overlap, offer to rebase). Checked here: our branch head 8bea6f57 against #1042's diff applied on the same base fb2b66d8 gives "CONFLICT (content): Merge conflict in qubes/vm/mix/net.py" (git merge-tree; holdfix-move-1042/conflict-check.txt). The orchestrator decided (17 Dec 20:06Z): no order forced on the maintainers, this PR first by default, one sentence saying it conflicts with #1042 in that file and that we rebase whichever lands second; then a cut-only prose round by another family. #1042 itself is not changed from this lane.

## Options
A. One short visible paragraph after the draft question, before the Testing fold: "This branch conflicts with #1042 in `qubes/vm/mix/net.py`, and I'll rebase whichever of the two is merged second." Visible because it changes the merge decision (D1.2: a limitation that changes the merge decision); a plain statement, not an offer (T4/T5: no "Happy to rebase").
B. Put it next to the trailer line "For: ...r4959664519". Lower visibility; trailer lines are for references, and a maintainer merging #1042 first would miss it.
C. Also say what #1042 adds (block_in_netvm(), a QubesDB write) and that it is a pre-event write too. That is a review of #1042's design, which the orchestrator left to lane RESUBMIT-V3-core-admin-3; it adds a second proposition and invites a design discussion this PR doesn't answer.

Pick A. Maintainers' preference: qubes-maintainer-review rule 3 asks for the overlap named in the body with the rebase offered, and the orchestrator's decision asks for one sentence. GitHub links #1042 both ways, so no URL.

## Other bytes
- Paragraph 2 starts with a stray space (left by cut round 1 to avoid an extra round). This round runs on the final bytes anyway, so remove it now; it changes nothing rendered.
- Nothing else changes: title, folds, trace lines, proof link (already the permalink) and disclosure stay. The disclosure doesn't change: the new sentence is prose by Claude Opus 5.5, trimmed by the cut critic named there.

## Checks after writing
One cut-only prose round (council.py --kind prose) on body and title, critic from another family; RESPONSES.md; style-check --kind pr-body; then update the item in place: planned_sha256, council.prose adds the new round, a models key for the hold-fix sentence and its round, notes name #1042 and the orchestrator decision.

## Decision (after plan round 1)
Option A, worded to name the overlap and the timing (round 1 note, T6 pre-check): "#1042 also changes the `property-pre-set:netvm` handler in `qubes/vm/mix/net.py`, so the two conflict. Once either is merged, I'll rebase the other." Also: stray space removed, `default_netvm` in backticks in paragraphs 2 and 4. Trace folds unchanged (Decisive lines only; see RESPONSES-plan-r1.md).

## Decision (after plan round 2)
Folds get their real commands back (D2.1 item 5), output unchanged; "follow it" in the lead; "refuses at that point" in paragraph 2; backticks for `netvm` and `default_netvm` where they name properties; the disclosure drops the host clause. Everything else as decided after round 1.
