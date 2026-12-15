# RESPONSES, council RESUBMIT-PROSE-core-admin-1032, round 1 (plan)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5; short spans answered by ai-gateway-anthropic/claude-opus-5-5, the same model on another route). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon. anthropic/claude-fable-5-2 failed or refused (empty answer) and counts as not done.

All three choose option B and complete per-run traces. The folds now carry, byte for byte from tracker commit b03a0aef, the five logs the proof uses (`logs/run1/s1032-stock.log`, `logs/run1/s1032-patched.log` with its journal lines, `logs/run2/s1032n-patched.log`, `logs/run2/s1032-reverted2.log`), the unit-test file and the CI summary lines, one fold per run, each with its command and links. The body is 23,819 characters.

## openai/gpt-6.3-astra

B1. F2 permits incomplete traces. Accepted (see above). Incidental lines are explained in their fold: the client's "Got empty response from qubesd" for the refused call, the `lab only:` GUI step of the test system, and the unused first attempt at the third run.

B2. Title decision contradicts the records. Accepted, and PLAN.md is corrected. SEC-KIND-XFAM/final/QubesOS-qubes-issues-11358.json confirms `[sec:low]` for the issue (retitle from `[bug:mid]`, held until the client PR #543 is updated). #1032 already carries `[sec:low]`, so its title is the commit subject plus `[sec:low]` and no title.txt is written. The titles don't agree yet; the queue item and SUMMARY.md say that the issue's held retitle has to go out with or before this body edit.

NB1. Sentence 1. Accepted: "A restored qube can list all qubes and create new ones through the Admin API after a paranoid restore of a crafted backup."

NB2. Shorter attacker subject. Accepted in part: "an attacker who gives the user a backup controls the tags of each qube in it" keeps the role and what they control in one clause (D4.1); the opt-in precondition and the shown effect follow in their own sentences.

NB3. "Admin API rights no restored qube should have". Accepted: "the Admin API rights that `85-admin-backup-restore.policy` grants the restore disposable".

NB4. Frequency claim. Accepted: "the opt-in mode for backups the user doesn't trust"; no "rare", no priority talk.

NB5. Package name and exit codes. Accepted: Qubes OS 4.3.2 and `qubes-core-dom0` 4.3.55-1 named; "exited 0" stays once, because it is what makes the result silent for the user; backup preparation details are in the folds.

NB6. Cause wording. Accepted: the mechanism is stated once, in the grounds ("the restore disposable sets those tags on the qubes it restores"); the change sentence states the protected-prefix rule in behaviour terms and keeps dom0's restore and qubesd's own in-progress tag.

NB7. "exists without its data". Accepted: "the restored qube exists without its data", next to the refusal. #543 is named as not providing the client change; no `Requires:` line.

NB8. Non-dom0 restore. Accepted, merged with Neon B3: "qubesd refuses these changes from any other qube, even where policy allows them." The fold of the signed run notes that under the default policy such a qube is already refused the calls it needs first.

NB9. #1010. Accepted: the clause is gone. #1010 is still open on GitHub (snapshot of 15 Dec), and its withdrawal is a separate queue item; the queue item for #1032 asks the judge to apply that withdrawal first. The withdrawal queue is not mentioned in the text.

NB10. Visible comparison. Accepted: signed package, the `release4.3` build with this change, the signed package again, the ordinary restore with the change; journal, tag calls, unit results and the 50 container failures are in folds, and the CI fold says they are the same ids on `main`.

NB11. GUI-domain case, unusable run, internal identifiers. Accepted: none in the visible text; the unusable run is named in one sentence of the fold for the run that repeats it.

NB12. Issue line and disclosure. Accepted: bare `QubesOS/qubes-issues#11358` after the folds; "Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5."; `Written with AI assistance.` last.

NB13. Size target and reading order. Accepted: both removed from PLAN.md; the reference figures are quoted with their sources (guide section 6: about 60 and 120; repo_style.json through `style-check`: 90 and 180).

## ai-gateway/gemini/gemini-4-neon

B1. Duplicated opening, scope, D0 faults. Accepted. Sentence 1 has its main clause first. The grounds state the mechanism once, limit the effect to what was shown ("No other effect was shown"), carry no priority remark, and keep the run details (backup preparation, exit codes of the tag calls) in the folds. No possessive on a program name.

B2. release4.3 status. Accepted: "Qubes OS 4.3 is affected, and the commit cherry-picks onto `release4.3` without conflict."

B3. Non-dom0 narrowing, #1010, stacked caveats. Accepted: the change sentence covers any qube other than dom0, as the commit message does; the #1010 clause is gone (see GPT NB9). One limitation stays visible, the client's restore stopping, with its scope and what the client has to do; that is what decides the merge.

B4. Fold layout and internal vocabulary. Accepted: five run-based folds with plain summaries; no "nested lab", KSM or "three-arm"; the logs use role names (`test-*`), mapped in the proof README. The package release suffix stays as published, because the fold matches the linked log byte for byte (D6 row 9); `style-check` finds nothing internal.

B5. Trailer placement and the #11358 tag. Accepted (see GPT B2 and NB12). `style-check` ran with `--title "Let only dom0 change backup-restore-* tags [sec:low]"`.

NB1. Misattributed size reference. Accepted (see GPT NB13).

NB2. Package repository, unit test and CI, link checks. Accepted in part: the unit test is in the visible verification; `current-testing` and the CI details are in the folds (D2.5 keeps versions beyond the release and the package out of the visible text). Every link points at commit b03a0aef, which holds the cited files (`git ls-tree` and `git archive` on the lab host's tracker checkout).

NB3. Bare #543. Accepted: the sentence says what the client has to do and that #543 doesn't do it. #543 is our open client PR for the same issue, so a reviewer would otherwise assume it covers this.

NB4. D0 guardrails. Accepted: at most two identifiers per sentence, no semicolons or dashes, one parenthetical at most, present tense for behaviour, past tense only for the runs, "would" for the inferred case.

NB5. Model line. Accepted (see GPT NB12).

## ai-gateway/gemini/gemini-4-carbon

B1. Three visible caveats. Accepted in part. #1010 is gone, and the non-dom0 sentence is now part of the change statement, as in the commit message, not a caveat. One limitation stays: the client's restore stopping. It now has one more clause: after an ordinary paranoid restore the qube that held the backup keeps `backup-restore-storage` (seen in `logs/run2/s1032n-patched.log`; the 4.3.36 client never removes it), so a later paranoid restore of that qube would probably stop the same way. That case wasn't run, so it is marked "probably"; it matters for the cherry-pick to 4.3, where users have that client.

B2. Fold structure, `[...]`, `.rcca1032`, nested lab and KSM. Accepted except the suffix: one fold per run, complete logs, the second signed run included (it holds the qube creation, so the visible "created a new qube" is backed in the folds), no nested lab or KSM. The `.rcca1032` release suffix stays as published (see Neon B4).

B3. Duplicate mechanism, "may tag", D0 faults. Accepted: the mechanism once, as "sets those tags on the qubes it restores"; no semicolons, no colon slots, no possessive on dom0 or qubesd; `qvm-backup-restore` named consistently (the 4.3.36 client appears once, where the version matters).

B4. Model line format. Accepted (see GPT NB12).

NB1. release4.3. Accepted (see Neon B2).

NB2. D0 checks and length. Accepted: "I showed it", "would probably" for the inference, no size target.

NB3. SEC-KIND note and tag synchronization. Accepted (see GPT B2).

NB4. Option A rationale. Accepted: PLAN.md's decision section gives the #1032 reason (the commit body names the tag and the policy file in its first paragraph and has no grounds, verification or limit).

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Let only dom0 change backup-restore-* tags [sec:low]"`: 0 failures, 1 warning, the S6 warning on the fixed-form model line (D2.1 item 5). INFO items S2, S3 and W3 were read again and kept: "gives the user a backup" is the plain verb for handing over a file, and each passive has the topic as its subject.
