# PLAN (round 3): proof page and models record of RESUBMIT-V3-core-admin-PR-1000-rules

Hold (pre-judge, 14:32Z): the proof page linked from the body names no model for the finding or the verification, and calls the replaced first commit's model unnamed, while RESUBMIT-ATTRIB/attribution.json names them. The judge asked: fill the models record, let the pipeline republish the page, re-point the body's proof link, no other change.

## Decision 1: where the page lives
- A. Same folder proofs/QubesOS__qubes-core-admin__1000-r3, updated (chosen). The old version stays at its permalink, and the PR keeps one current page.
- B. New folder 1000-r4. A second page for the same PR, with nothing gained.

## Decision 2: evidence for the revised comparison line
- A. Keep the 14 Dec live run, label it as the earlier form, give the source reason the two forms are equal with a pinned link, and add today's checks of the shipped tree: CI per commit, the unit test of the shipped line, and the merge into main with the two test modules (chosen).
- B. Build the 4.3 package with the new line and repeat the live run on a nested lab (1-2 h of lab time). Rejected: the brief for this revision asks for a re-run only "If behaviour changes for other save() callers"; save() is unchanged and the two lines are equal for every input (Firewall.__eq__ compares .rules for any Firewall operand). The pre-judge checked this and held only for the model record. The page now keeps the tiers apart instead of claiming live coverage of the new line. Left to the orchestrator if it wants B anyway (item notes).

## Decision 3: the model list
- A. One per-step table, appended by the pipeline from the item's models record; the page's own "Models used" line removed; the page ends with the one disclosure sentence (chosen).
- B. Keep both the line and the table. Two lists to keep in sync.

## Changes
1. Item models record: one key per step, from attribution.json and the lane records, no session or lane identifiers (context section 2).
2. Page (context section 1): result paragraph and table say the live test ran the earlier form; What ships gives tree 4a031e18 and the pinned Firewall.__eq__ link, marked as source analysis; arms.txt labelled; merge-tests.txt added; commits.patch and ci.md are the revision's; the "Models used" line is removed.
3. Body (context section 4): only PROOF_URL.
4. Title, code, commits, tree unchanged.

Checks: style-check --kind issue on the page: 0 failures, 0 warnings.


## Decision 4 (added 17:25Z, after the lab-host outage): the disclosure sentence

style-check (updated 16:19Z with the 16 Dec rule "it's still useful to say which models on the PRs", D6 row 12) now FAILs the approved body: on a PR the closing sentence must name the models that wrote the code and the text and those that reviewed them, from the per-step table. The 06:30Z verdict approved the body before that rule existed.
- A. Replace only the closing sentence, written by the lane from the models record of this item (the brief: "one sentence that you add from your records, never the writer"), naming the finder, the patch writers, the text writer, the reviewers and who ran the tests and where; everything else in the body unchanged (chosen). Models named: Gemini 4 Carbon (finding), Claude Fable 5.2 and Claude Opus 5.5 (patch), Claude Fable 5.1 (text), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (reviews), Claude Opus 5.5 and Claude Fable 5.2 (tests). Each name is in the models record, so the judge's check against the table holds.
- B. Leave the sentence as approved. Rejected: the judge posts nothing with a FAIL, so the item would be held again for the same reason.
- No fourth council round: this plan's council ran its three rounds (round 3 blocking on points that need the orchestrator), and the sentence is a record, not prose for the writer or the cut-only round. style-check on the new body: 0 failures, 3 warnings: the W12 possessive and S6 semicolon in the approved text, and S6 long_sentence on the disclosure itself, which the rule requires to be one sentence and which names every model the record has (noted in the item and SUMMARY.md).
