# RESPONSES, council RESUBMIT-PROSE-core-admin-1032, round 2 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5, with short spans on ai-gateway-anthropic/claude-opus-5-5, the same model). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon. ai-gateway/gemini/gemini-4-carbon timed out after 900 s with an empty file, so it counts as not done.

Body judged: sha256 a356a70e... (23,819 characters). Revised body: sha256 b8a4ea2f... (31,015 characters). The growth is the CI fold (commands, exit codes and the 50 failing ids).

## openai/gpt-6.3-astra

B1. CI fold without commands, output or links. Accepted, as for the sibling PR #1000: the four commands of the CI jobs copied from the published `scripts/ci-run.sh` (checked byte for byte when the body was built), the exit codes and last lines of both trees with links to those files, the 50 failing ids (one file on both trees, sha256 bcf38f7c...), and "The test record keeps these lines of each run, not the complete pytest output." The pytest log itself is not published and would not fit.

B2. "the 4.3.36 client never removes it, and the client's `main` branch does" has no source. Accepted. Fold 3 now says what the log and the test record show: "After this restore the qube that holds the backup still carries a `backup-restore-*` tag. The log prints only its name, and the test record says the tag is `backup-restore-storage`." The claims about other client versions are gone.

NB1. Opening and grounds. Agreed; kept as they were, without the GUI-domain case.

NB2. Attacker subject. Accepted in part: "an attacker who crafts the backup controls the tags of each qube in it, and the restore disposable sets those tags on the qubes it restores." The attacker stays the subject of the first clause, because the security-grounds check and D4.1 need the role named there; the subject is now six words.

NB3. "as for the four tag prefixes qubesd protects today". Accepted: "qubesd now protects the `backup-restore-` prefix like the four other reserved tag prefixes, so only dom0 may set or remove these tags." The two legitimate operations stay.

NB4. "With the signed package again it could." Accepted: "After I installed the unmodified package again, the same tag change succeeded again." The ordinary restore result follows it.

NB5. Limitation placement and wording. Accepted: the limitation now comes right after the change, before the verification paragraph, as one sentence: "With the current `qvm-backup-restore`, a tagged backup no longer restores in paranoid mode: the restore stops at the tag with "Request refused", and the restored qube exists without its data."

NB6. The storage-qube inference beside its trace, marked untested. Accepted: it moved from the visible text into fold 3, next to the ordinary restore log: "Restoring a backup of that qube in paranoid mode would probably stop the same way with this change. I didn't test that case."

NB7. `current-testing` missing. Accepted: fold 1 now names `current-testing` and the `rpm -K` result, both in the linked package-swap log.

NB8. #543, the bare issue line, #1010. Agreed: #543 is named as the open client PR for the same issue that doesn't add the skip; the bare `QubesOS/qubes-issues#11358` line stays; #1010 stays out of the text, and the queue item asks the judge to apply its withdrawal first.

NB9. Layout, disclosure, title. Agreed. The title is the commit subject plus `[sec:low]`; see Neon B5 for how it reaches the judge.

## ai-gateway/gemini/gemini-4-neon

B1. Pronoun cohesion in the verification paragraph and the missing after-fix result of the crafted-backup restore. Accepted: "With a package built from `release4.3` plus this change, qubesd refused the tag when a qube tagged like the restore disposable tried to set it on a qube under restore. The paranoid restore of the crafted backup left the restored qube without the tag, and that qube could neither list nor create qubes. After I installed the unmodified package again, the same tag change succeeded again."

B2. Three limitation sentences, the client version, the extrapolation, a heavy subject, mixed names. Accepted: one limitation sentence with a short subject ("a tagged backup"); one sentence for what the tool has to do and the #543 reference; no version string; the inference moved into fold 3 and marked untested; `qvm-backup-restore` everywhere in the visible text.

B3. Run chronology in the grounds; the passive scope sentence; length. Accepted: "The restore exited 0, and the restored qube kept the tag, listed all qubes and created a new qube. I tried only these two calls." Both calls ran with the unmodified package (fold 1 and fold 4), so no run is named. The paragraphs were tightened; every remaining sentence carries one of the facts the user's rules and D2.3 require.

B4. CI commands and raw-log links. Accepted (see GPT B1).

B5. Title file for the prefix removal. Rejected, with the reason. The brief for this lane says to write title.txt "only where the kind tag changed", and the kind tag stays `[sec:low]`. The new title is already in the code lane's item for the judge: push.md lists "New title: `Let only dom0 change backup-restore-* tags [sec:low]`", and the queue item has `commit_subject` and `title_suffix`. `style-check` ran with that exact title. SUMMARY.md repeats that the title loses its `ext/admin:` prefix.

NB1. "gives" three times; indefinite article; the default policy. Accepted: "crafts the backup", "sets those tags", "gives that qube the Admin API rights"; "The tag `backup-restore-mgmt`"; "the default policy `85-admin-backup-restore.policy`".

NB2. "them" and "today". Accepted: "the tags" repeated; "the four other reserved tag prefixes" without "today".

NB3. Unit test passes; release4.3 twice. Accepted: "The new unit test fails without the change and passes with it." "Qubes OS 4.3 is affected, and the commit cherry-picks onto that branch without conflict."

NB4. Bare #543. Accepted (see GPT NB8).

NB5. Semicolons, possessives and the storage-tag wording in the folds. Accepted: no semicolons in the fold notes; "the spec file of the repository", "this version of the tools", "the policy of this system"; fold 3 says the log prints only the qube name and the test record names the tag.

NB6. #1010 ordering. Agreed: the queue item asks the judge to apply the withdrawal of #1010 before or with this body edit.

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Let only dom0 change backup-restore-* tags [sec:low]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5). INFO S3 ("is affected") kept: the release is the topic of the sentence.
