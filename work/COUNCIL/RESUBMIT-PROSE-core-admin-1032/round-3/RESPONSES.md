# RESPONSES, council RESUBMIT-PROSE-core-admin-1032, round 3 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5, with short spans on ai-gateway-anthropic/claude-opus-5-5). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra (3 blocking) and ai-gateway/gemini/gemini-4-neon (2 blocking). ai-gateway/gemini/gemini-4-carbon timed out with only its routing line (not done).

Body judged: sha256 b8a4ea2f... Revised body: sha256 30240296... (30,814 bytes).

## openai/gpt-6.3-astra

B1. "A tagged backup no longer restores in paranoid mode" takes in ordinary tags. Accepted: "With the current `qvm-backup-restore`, a paranoid restore stops with "Request refused" if a qube in the backup carries a `backup-restore-*` tag, and that qube exists without its data." Fold 2's title says "the restore of the backup with that tag stops".

B2. Gemini 4 Carbon in "review by". Kept, with the record now passed to this round: Gemini 4 Carbon completed the plan critique of round 1 for this PR (4 blocking points, `COUNCIL/RESUBMIT-PROSE-core-admin-1032/round-1/ai-gateway_gemini_gemini-4-carbon.md`, SUMMARY.md of that round: "ok"). It timed out in rounds 2 and 3, and those rounds are not counted for it. `MODEL-SOURCES.md` lists which critic completed which round, for every model in the line.

B3. Complete CI logs. Rejected for this text, with the reason, as for the sibling PRs: this lane can't publish, the queue item has one proof slot (the published live record), and the complete pytest log of the same container run kept for #1036 is 359 KB, more than five times the GitHub body limit, made of the tracebacks of the 50 failures the fold lists by id. The fold says what exists: "The test record keeps the exit codes, the last lines and the failing ids of each run. The complete output of the test-suite runs wasn't kept." SUMMARY.md lists a rerun with kept logs as an optional follow-up for the judge.

NB1. Opening, grounds, GUI-domain case. Agreed, unchanged.

NB2. "sets those tags" implies every tag. Accepted: "The restore disposable can then set `backup-restore-mgmt` on a qube it restores."

NB3. Overlapping claims in the change paragraph. Accepted: "Only dom0 may now set or remove `backup-restore-*` tags, as for the four other reserved prefixes, even where policy allows another qube to do so."

NB4. The non-dom0 restore. Accepted: "This also stops a paranoid restore started outside dom0 under a policy that allowed it." The default-policy evidence stays in fold 1 (part D).

NB5. Lead the verification with the restore result. Accepted: "With a package built from `release4.3` plus this change, the restored qube of the crafted backup had no such tag and could neither list nor create qubes." The permission probe moved into fold 2 ("Part A shows that a qube tagged like the restore disposable can no longer give the tag to a qube under restore.").

NB6. The reinstall sentence. Accepted: "After I reinstalled the unmodified package, the same restore left the tag on the restored qube again." It names the restore, so it no longer points back over a sentence.

NB7. #543, the issue line, #1010. Agreed. The queue item and SUMMARY.md keep the ordering: the withdrawal of #1010 and the held retitle of QubesOS/qubes-issues#11358 go out with or before this edit.

NB8. Evidence placement. Agreed, unchanged.

NB9. Title and disclosure. Agreed; the issue's tag is reconciled by the held retitle above.

## ai-gateway/gemini/gemini-4-neon

B1. "a tagged backup". Accepted (see GPT B1); the tool is the subject and the tag condition follows the verb.

B2. The back-reference and the narration. Accepted. The verification is three sentences plus the link: the restore with the change (crafted and ordinary backup), the reinstall, and the unit test with the cherry-pick. The permission probe and the revert details are in folds 2 and 4. The grounds keep one "unmodified" and end with the two calls tried. "Qubes OS 4.3 is affected" is now part of the cherry-pick clause ("onto the affected `release4.3`"). The link sentence no longer names scripts.

NB1. qubesd repeated, "such changes", "still" twice. Accepted: the paragraph opens with "Only dom0 may now ...", the second sentence starts with "This", "as before" replaces one "still".

NB2. `qvm-backup-restore` repeated; modality. Accepted: "The tool should skip this prefix as it skips the four others".

NB3. And-chained mechanism; what paranoid mode is for. Accepted: three short sentences for the mechanism; "which is opt-in" without the explanation.

NB4. Code spans in fold 1. Accepted: two sentences for the package source and the signature; one sentence per test qube.

NB5. The `lab only:` sentence. Accepted: removed; the log line explains itself.

NB6. Subject in fold 3. Accepted: "With this change, the same refusal would probably stop a paranoid restore of a backup of that qube."

NB7. The discarded first attempt in fold 4. Accepted: removed; the proof README keeps it.

NB8. Fold 6 possessive and parentheticals. Accepted: "Tests and lint in a Fedora 41 container, on the tree of this commit and on main"; the links are written into the sentences.

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Let only dom0 change backup-restore-* tags [sec:low]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5). Two S6 warnings of the first revised draft were fixed by splitting the sentences.
