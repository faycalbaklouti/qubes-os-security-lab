# RESPONSES: council DISCLOSURE-REVIEW-20261217-caw21-shape, round 1 (shape)

Tree reviewed: 877c307253c68dc9c8c33bfb820be5fc87a941fe (QubesOS/qubes-core-agent-windows#21, head c37142d9, two commits of 10 Dec). Author: an unrecorded session (attribution-v1: patch and review "unrecorded"). In attribution-v1, every recorded patch of that period was written by Claude (Opus 5.5, Fable 5.2) or Gemini (Neon, Carbon), and none by GPT (RESUBMIT-ATTRIB/attribution-v1.json, steps.patch). So GPT 6.3 Astra is another family than any writer of that period.
Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra). VERDICT: shrink, 3 blocking points. This is the first review of this code by another model family.

Triage (qubes-code-quality C3.8). Every finding goes into the one revision that follows omeg's answer. ops/state/rework-v3-exceptions.json records "code and text wait for omeg's choice on his 14 Dec design comment", and our question to him (comment 7762764878, 16 Dec 07:27 UTC) is still unanswered. Pushing now would change the code under his review before his decision, and a second push after his answer would follow.
- B1 (every document opens in the configured editor, while omeg's 14 Dec comment asks to keep the system handlers for documents): accepted as the design input of the revision. It is the same request our 16 Dec question asks about. Outcome: out of scope now, held for the revision.
- B2 (the process exit is taken as completion, so a launcher that exits while its child still edits triggers the write-back and the delete too early, and omeg requires this case): accepted. The revision keeps the write-back and the cleanup in wmain, and it must wait for the real editor. Held for the revision, to be tested the way the PR was tested (Windows 11 qube on bare-metal Qubes OS 4.3.2).
- B3 (commit 3705af15 carries "Co-authored-by: sisyphus-dev-ai", contrary to C5.3): confirmed in the commit message. The revision rewrites that message without the trailer. Held for the revision.
- NB1 to NB3 (duplicate traversal in GetTempFilePath, double emptiness check in GetEditorPath, redundant PROCESS_INFORMATION initialisation): accepted for the revision.
- NB4 and NB5 (owners and searched helpers; filename restrictions): noted. Nothing to delete beyond NB1 to NB3.
- NB6 (source review only, no EWDK build): noted. The revision is built with the EWDK and tested end to end.

Result for this lane: the code of #21 now has a review by another family, and that review says the tree must not ship as it is. No pr-revision is queued from this lane: the code waits for omeg's answer, as recorded. The findings and the corrected body plan are in /srv/qubes-lab/runs/completion-20261212/DISCLOSURE-REVIEW-20261217/HANDOFF-core-agent-windows-21.md for the revision lane.


Correction (round-2 plan critique, 17 Dec): the sentence "So GPT 6.3 Astra is another family than any writer of that period" claims more than the record shows. The record shows only that none of the 50 recorded patches of 10-16 Dec was written by GPT. The writer of this tree is unknown, so this review is not called cross-family in any text. The findings stand, and the revision needs a documented writer and its own review by another family.
