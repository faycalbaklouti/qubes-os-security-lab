# POSTJUDGE-20261216-0441-2: summary

WORKING log: skills loaded: qubes-description-quality qubes-submission-council clear-human-communication (qubes-code-quality not needed, no code) 2026-12-16T04:46Z.

All six items are issue edits of our own open issues: five `[bug:low]` and one `[feat:low]`, none security. All six are **held**. The texts are accurate and their councils are clean, but every proof page they link (at the linked commit and at tracker HEAD 838a92ae) has no "Models used for each step" section. Sibling verdicts treat that the same way (RESUBMIT-V3-ISSUES-other-2-*). The fix is the pipeline's models_step.py pass: add the table from each item's `models` record, repoint the body's proof links (both links in grub#49 and kloak#59) to that commit, and re-judge. Mirage #83 also needs a new first sentence from its writer lane.

| item | target | decision | reason | style-check (--kind issue) |
|---|---|---|---|---|
| other-5-anon-gw-anonymizer-config-10 | Whonix/anon-gw-anonymizer-config#10 | hold | The text passes the content checks, but the proof page it links (Whonix__anon-gw-anonymizer-config__11 at b3fd7c9d, also at tracker HEAD) has no per-step model list. models_step.py should add it from the item's models record, with GPT 6.3 Astra's cut edits named in the text step, and repoint the link; then re-judge. | --kind issue: 0 FAIL, 0 WARN (one [low] S2 INFO) |
| other-5-grub-49 | TrenchBoot/grub#49 | hold | The text passes the content checks, but neither proof page it links (TrenchBoot__grub__issue-49 and issue-49-qemu at b3fd7c9d, also at HEAD) has a per-step model list. models_step.py should add it from the item's models record, with GPT 6.3 Astra's cuts named in the text step, and repoint both links to that one commit; then re-judge. | 0 FAIL, 1 WARN (S11, two version parentheticals in the Environment line |
| other-5-kloak-59 | Whonix/kloak#59 | hold | The text passes the content checks, but neither proof page it links (Whonix__kloak__60 and Whonix__kloak__issue-59 at b3fd7c9d, also at HEAD) has a per-step model list. models_step.py should add it from the item's models record, with GPT 6.3 Astra's cuts named in the text step, and repoint both links to that one commit; then re-judge. | 0 FAIL, 0 WARN |
| other-5-landing-zone-78 | TrenchBoot/landing-zone#78 | hold | The text passes the content checks, but the proof page it links (TrenchBoot__landing-zone__issue-78 at b3fd7c9d, also at HEAD) has no per-step model list. models_step.py should add it from the item's models record, with GPT 6.3 Astra's cuts named in the text step, and repoint the link; then re-judge. | 0 FAIL, 0 WARN |
| other-6-mirage-qubes-83 | mirage/mirage-qubes#83 | hold | Two fixes are needed. The proof page it links (mirage__mirage-qubes__84-mv2 at c3e82c0e, also at HEAD) has no per-step model list, so models_step.py must add it and repoint the link. Lane RESUBMIT-V3-ISSUES-other-6 must also give the body a first sentence that says what breaks for a unikernel author (D6 row 3); the round-2 cut made it 'On `main` (9196ab92), 1 and 2 affect normal use.', which points at list numbers before the list. That change needs a round-3 council and a requeue. | 0 FAIL, 2 WARN. W11 on item 4 is acceptable (the identifiers are what a maintainer greps for). The 'lead names code' WARN is not answered by |
| other-6-mirage-qubes-85 | mirage/mirage-qubes#85 | hold | The text passes the content checks, but the proof page it links (mirage__mirage-qubes__84-mv2 at c3e82c0e, also at HEAD) has no per-step model list. models_step.py should add it from the item's models record and repoint the link; then re-judge. | 0 FAIL, 5 WARN (S6 long sentence and semicolon in question 1, W11 in questions 1 and 2, W12 "#84's") |

## What passed on every item

- Live state at 04:53Z (anonymous API): all six are open with 0 comments, authored by us, and unchanged since filing (`updated_at` = snapshot 04:07Z). No maintainer word to follow; old title and body sha256 are in each verdict.
- Duplicates: submissions.md lists only our original filings. The only other queue entries (B2D-trenchboot-grub-49-qemu, L5b-anon-gw-anonymizer-config-11-body, TIGHTEN-POSTS r29 mirage-85) are older drafts, held or done, and superseded.
- Council: PLAN.md, a round-1 plan round (blocking, every point answered) and a round-2 prose round with `RESULT: clean` and RESPONSES.md. Four bodies and all titles are byte-identical to the round-2 cut files. Mirage #83 differs by the one restored phrase RESPONSES.md records, and #85 by two whitespace fixes.
- Claims: every number and quoted line is in the linked proof folders (checked with git grep at b3fd7c9d / c3e82c0e). No placeholder remains.
- Priority: I agree with every tag (second-family check not needed: no sec items). Reasons are in each verdict.

## Extra points for the re-judge

- other-5 items (anon-gw#10, grub#49, kloak#59, landing-zone#78): the `models` record names GPT 6.3 Astra only under review, but its cut edits are in the final text. Name it in the text step too, as the other-6 items do (quBSD-13 precedent).
- mirage-qubes#83: sentence 1 is "On `main` (9196ab92), 1 and 2 affect normal use." It points at list numbers before the list and states no user-visible problem (D6 row 3). The lane's answer to the "lead names code" WARN ("the plain symptom follows in the same paragraph") doesn't fit this item. Lane RESUBMIT-V3-ISSUES-other-6 should write a symptom-first opening and run round 3 (cut and reader) on it.
- anon-gw#10 (not blocking): the trace fold has a bold `<summary>`. Bold is reserved for the Testing and verification spoiler.
- mirage-qubes#85 (not blocking): "Should we cap message size?" uses the project "we" (W10).

## Style-check WARNs, one sentence each

- grub#49 S11: two version parentheticals in a two-item version list; it reads clearly, so accepted.
- mirage#83 W11 (item 4): the identifiers are what a maintainer greps for; accepted. The lead WARN is not accepted (see above).
- mirage#85 S6 x2, W11 x2, W12: the questions are about these identifiers and the lane answered each; accepted for a design-question issue.
- Full outputs: style-check/<item>.txt in this folder.

## Model record (from transcripts)

| step | model |
|---|---|
| this judgement (every check, verdicts, this summary) | Claude Opus 5.5 (my transcript: anthropic/claude-opus-5-5 only, no fallback) |
| writer lanes RESUBMIT-V3-ISSUES-other-5 / -6: fact sheets, plans, responses, queue items | Claude Opus 5.5 (aws2 out.jsonl: 345 and 390 assistant messages, all claude-opus-5-5; attempt-1 empty) |
| text drafts | Claude Fable 5.1 (writer.log model=claude-fable-5-1, all six) |
| council critique and cuts | GPT 6.3 Astra (all rounds); Gemini 4 Neon critiqued the mirage#83 plan round after GPT failed (critique only, no submitted text) |
| earlier finding/verification | as in each item's `models` field (RESUBMIT-ATTRIB); partly unknown |

No mail items were in this batch. Nothing was posted, claimed, moved or edited outside this lane folder and the six verdict files.
