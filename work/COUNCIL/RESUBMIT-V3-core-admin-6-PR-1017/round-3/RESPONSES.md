# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1017 round 3 (plan, answer to the pre-judge hold)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6). Critic: GPT 6.3 Astra. Result: blocking, round 3 of 3, so the item is held for the orchestrator.

## BLOCKING
1. "only on main" vs main-staging and master: fixed in the proof README. It now says "The option parser is on the main branch but not on the 4.3 branch, so the test used a build of main." The new section says the commit "is on the main branch, and the 4.3 branch doesn't have it", without claiming main is the only branch. (main-staging is main's staging branch and master tracks main, so the 4.4 line is the only release line with the code; the body's "Only main is affected: release4.3 lacks the parser" is about release lines, and the raw file shows the full branch list.)
2. Per-step model list on the proof page: rejected for this lane, by the lane brief ("Don't put a model list on the proof page yourself: before the pre-judge the pipeline writes a 'Models used for each step' table from that field into the proof page"). The published copy f9fb0954 carries that table, and the pipeline adds it again from the item's models field when it republishes. The proof page's last line stays a short disclosure.
3. Body and other evidence absent from the packet: answered by running the body item's prose round 3 (RESUBMIT-V3-core-admin-6-PR-1017-body/round-3) on body.md and title.txt, with the new proof README as context. The body there has the bold "Testing and verification" fold before the plain "Decisive lines" fold. The run-3 log, the CI on the split commits and the tree check are in the proof folder (raw/03-base-again.log, raw/unit-and-ci-16dec.txt; the README's "What was run" section gives the installed file's sha256, which matches the fix commit). PROOF_URL is a placeholder, and the publisher replaces it with the new commit's permalink.

## NON-BLOCKING
- Kind [sec:low]: agreed, and recorded as the second-family kind judgement (GPT 6.3 Astra, from raw/00-setup.log, 01-base.log, 02-with-commit.log). The issue QubesOS/qubes-issues#11374 is for its issue lane; it goes in the item's notes.
- Opening sentence of the README: taken. "... when the policy allows the method for other arguments."
- "came with commit c62902d2" stronger than git show: fixed. The raw file now has `git log -S _get_template_feature_options --reverse origin/main -- qubes/api/admin.py`, whose first line is c62902d2, and the README says "the first commit on main that adds it".
- "qubesd also logs each refused call": taken. Now "qubesd logs each invalid option as ProtocolError".
- "unit arms" and "today's main": taken. Now "The unit test results from 14 Dec" and "main at fb2b66d8" (raw/unit-and-ci-16dec.txt line 23 names fb2b66d8).
- Keep design and test commit: kept. Code unchanged; tree f2dd29ee, shape round 2 said ship on this tree; no new diff review is claimed.
- Keep the results table and the rest of the proof page, keep the file names despite the 2 warnings: kept.

style-check --kind issue on the proof README after these changes: 0 failures, 2 warnings (the Files list, which has to name the files).
