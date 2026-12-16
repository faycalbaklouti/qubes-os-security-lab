# RESUBMIT-V3-core-admin-2: summary (updated 2026-12-16, answer to the pre-judge hold)

Lane model: Claude Opus 5.5 (lane.conf, PI_MODEL=claude-opus-5-5; the writer gate put this lane on Opus because Fable 5.2 access is constrained). Nothing was pushed, posted or mailed. The earlier summary of this lane is in SUMMARY.prev.md.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1041](https://github.com/QubesOS/qubes-core-admin/pull/1041) `[bug:low]` | keep code and commit; minimal body edit (`pr-body-edit`) as the orchestrator decided | 1, unchanged (452403495fdd, tree 38f107f496626a5c92541174a4bcc3f8f54e8b49), not pushed | code: 3 files, +39 -6, unchanged; body: 2 sentences deleted, footer made one sentence, proof link hashes repointed | unchanged tree, so the earlier unit, lint and live runs still hold; no new run | tracker 135db2a497d9 proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md (already published, has the per-step model table) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-2-PR-1041.json (updated in place) |

## What the hold asked and what was done

The hold: the earlier `pr-keep` body rewrote paragraphs ben-grande quoted. The orchestrator (2026-12-16T06:33Z): don't change the code or close the PR until ben-grande answers. Queue a minimal `pr-body-edit` that removes only the security-grounds part and puts the one-sentence disclosure last, keep every line he quoted byte for byte, and run one cut-only prose round.

The edited body (PR-1041/body-edit/body.md, diff in body.diff) differs from the live body only in these places:
1. Deleted "Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change." (the part the user flagged, D4.9).
2. Deleted "The test showed no Tor bypass, IP address leak or code execution.", which only bounded that claim (accepted from plan round 1).
3. The `Models used:` line and the bare `Written with AI assistance.` became one sentence: "Written with AI assistance: AI models found the bug, wrote the patch, tests and this text, and ran them in a Qubes OS 4.4.1 virtual machine and a container, with no check by hand."
4. All proof links point at tracker 135db2a497d9 instead of 9f1cb76a0ee6. The folder is the same and all 14 linked files exist there. That README has the model table and no "compromised qube" framing. Only the hash in the URLs changed.

For the orchestrator: both deleted sentences are inside ben-grande's quotes, so "every quoted line byte for byte" can't hold for those two. They are deletions with no rewrite, and every other line he quoted is unchanged. Paragraph 4 (visible testing narration) and the long folds stay as they are, because he quoted paragraph 4 and the decision froze the rest. The D2.6 layout comes with the revision or the close after his answer.

## Council record (aws: COUNCIL/)

| Round | Kind | Critic (actual) | Result | RESPONSES.md |
|---|---|---|---|---|
| RESUBMIT-V3-core-admin-2-PR-1041-body round 1 | plan (PLAN.md, body.diff) | Gemini 4 Neon (GPT 6.3 Astra failed with empty output) | blocking, 4 points: 1 rejected with the orchestrator's decision as the reason, 1 partly accepted (Tor sentence deleted), 2 accepted (links repointed, full inputs given) | yes |
| RESUBMIT-V3-core-admin-2-PR-1041-body round 2 | prose, cut and reader on body.md and title.txt | GPT 6.3 Astra | clean; 12 cuts, all in frozen fold text, declined; nothing restored | yes |
| RESUBMIT-V3-core-admin-2-PR-1041-shape round 1 (earlier) | shape on tree 38f107f4 | GPT 6.3 Astra | shrink to no core-admin change, answered: no code pushed, PR waits on ben-grande | yes |

The queued body is byte-identical to round-2/inputs/body.md (sha256 85814eb6...). The title is unchanged (round 2 had no cut for it), so there is no title file.

## Style checks and WARN answers

| File | Kind | Result | WARN answered |
|---|---|---|---|
| PR-1041/body-edit/body.md | pr-body, title "Set active_template before template changes [bug:low]" | 0 FAIL, 2 WARN | testing-visible on "I reproduced it on Qubes OS 4.4.1..." and on "I installed `qubes-core-dom0`...": both paragraphs are in ben-grande's quote and frozen by the orchestrator's decision; the spoiler layout comes with the next revision |

## Model record (per step)

| Step | Model |
|---|---|
| Finding | Claude Fable 5.2, Gemini 4 Neon, Gemini 4 Carbon (lane EXP-U36) |
| Verification | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (EXP-U36-ver); live and unit runs by Claude Fable 5.2, the section G repeat by Claude Opus 5.5 (EXP-U36-01-FABLE); state re-checks by Claude Opus 5.5 (this lane) |
| Code (kept) | Claude Fable 5.2 (EXP-U36-01-FABLE); commit message revised by Claude Opus 5.5 |
| Review | earlier councils (EXP-U36-01-FABLE, REV-1041-BEN: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5); this lane: shape round 1 by GPT 6.3 Astra, body plan round 1 by Gemini 4 Neon, body prose round 2 by GPT 6.3 Astra |
| Text | body as posted on 15 Dec by Claude Opus 5.5; this edit (deletions, disclosure sentence, link hashes), PLAN.md and RESPONSES by Claude Opus 5.5 |
| Kind judgement | `[bug:low]` by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (COUNCIL/REV-1041-BEN-kind), proposed by Claude Opus 5.5 |

## Files (aws: RESUBMIT-V3-core-admin-2/PR-1041/body-edit/)

PLAN.md, body.live.md (the live body from the snapshot), body.md (final), body.diff, ben-review.md (his review with his quotes), title.txt (unchanged), style-pr-body.txt.
