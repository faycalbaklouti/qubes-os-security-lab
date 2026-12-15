# RESPONSES, council RESUBMIT-PROSE-core-admin-1000, round 2 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5, with short spans on ai-gateway-anthropic/claude-opus-5-5, the same model). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon. ai-gateway/gemini/gemini-4-carbon timed out after 900 s with only its routing line, so it counts as not done. Two valid critiques make the round valid.

Body judged: sha256 d977f283... (36,568 characters). Revised body: sha256 23ac021b... (44,739 characters). The visible text was reordered (cause and fix before verification), several claims were narrowed to what each run measured, and the CI fold now has the commands and the recorded output.

## openai/gpt-6.3-astra

B1. "after the restart it can get past the firewall qube" generalizes the traffic result. Accepted. The grounds now name a "compromised named disposable" and the case that was probed: "Once the disposable starts after a qubesd restart, for example after a reboot, that software can reach destinations that its disposable template blocks." The running-disposable qualification stays in the verification paragraph, right after the traffic results.

B2. "Disposables created before this change keep the default rule" is wrong for disposables with their own rules. Accepted: "Disposables created before the fix stay as they are. One that has no `firewall.xml` will still fall back to the default rule after a qubesd restart, so users should set its rules again." The run shows that a disposable whose own rules were changed has a `firewall.xml` (278 bytes) and keeps them.

B3. "The second run covers it" claims a probe that didn't happen. Accepted. Fold 2 now says the failed probe "has no result", and that the second run "shows that such a disposable starts with the default rule and no `firewall.xml`, but it doesn't check its connectivity". Fold 5 says the same for part 2 of the second run. The visible text claims no regression ping for that disposable; the named disposable of the default-rules template did get 3 replies in the patched run.

B4. "`arm2` is this commit". Accepted: "`arm2` tested the tree of this commit (`f8a23152`), which the file shows under an earlier commit id. `arm3` is that tree with `qubes/vm/dispvm.py` reverted." The quoted hashes are untouched.

B5. CI fold without commands or complete output. Accepted in part. The fold now has the four commands of the repository's CI jobs, copied from the published `scripts/ci-run.sh` (checked byte for byte when the body was built), the exit codes and last lines of both trees with links to those files, and the 50 failing ids (the same file on both trees, sha256 bcf38f7c...). The complete pytest output is not in the published record and would not fit in a PR body; the fold says so: "The test record keeps these lines of each run, not the complete pytest output." Every number in the fold is on the page it links.

NB1. Sentence 1. Accepted in part: "A disposable loses the firewall rules it inherited from its disposable template when qubesd restarts, and falls back to the default rule, which accepts all traffic." It keeps "disposable template" in sentence 1 because the source of the rules is the point; "inherited" removes the repeated noun.

NB2. "rules other than the default, which the default setup doesn't have". Accepted: "The problem needs a disposable template whose firewall rules restrict traffic, which the default configuration doesn't have."

NB3. Heavy subject, "I showed it", "reached". Accepted: "I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.55-1 and a named disposable whose disposable template had `drop` as its only rule. After a qubesd restart, `qvm-firewall` listed `accept` for the disposable, and all 3 of its pings to the upstream qube got replies." Ping results are stated as replies everywhere, because the packet counter failed.

NB4. Which qube is read. Accepted: "Once the directory exists, qubesd now saves the copied rules if they differ from what it loads from disk." The reason for the comparison is stated: no `firewall.xml` and no `firewall-changed` event for disposables of a template with the default rules.

NB5. "as it already does for any qube" is broader than the comparison. Accepted: "I saw the same error with the unmodified package after removing a qube with its own temporary rule."

NB6. Position of the unit-test sentence. Accepted: the running-disposable qualification follows the traffic results; the unit test is stated with both outcomes ("fails without the change and passes with it") next to the release note and the proof link.

NB7. Fold notes distinguish failed measurements; the memory cause; split second-run folds. Accepted. Fold 1: "ignore the `Error:` lines, the second number of each PROBE line, and any probe whose command failed: only the ping replies count." The memory cause is cited as the test record's: "which the test record puts down to a shortage of memory". Fold 3 now describes the qrexec timeouts and the failed starts without a cause. The second run has two folds, one per package.

NB8. "needs a manual placement" hides the action. Accepted in part. Visible: "the change applies to `release4.3` as it is, apart from the placement of the test." The CI fold no longer carries the release note, because it is visible now.

NB9. Trailer and priority. Accepted: unchanged order (`Fixes`, model line, disclosure); the priority question stays with the priority judge (queue item notes).

## ai-gateway/gemini/gemini-4-neon

B1. Overstatement about pre-existing disposables. Accepted (see GPT B2).

B2. Agency in the save sentence and the reason for the comparison. Accepted (see GPT NB4): qubesd is the subject, and the sentence after it gives the reason.

B3. Section order and paragraph sizes. Accepted. Order now: symptom; grounds with the unmodified package's result only; cause and fix; the temporary-rule timer; the limit for existing disposables; one verification paragraph (with the change, the unmodified package again, the untested case, the unit test, 4.3, the proof link). The grounds paragraph is shorter (the patched and reverted results moved to the verification paragraph).

B4. CI commands and raw-log links. Accepted (see GPT B5).

B5. Grounds paragraph: heavy subject, pronoun links, precondition. Accepted. "software in a compromised named disposable controls what the disposable sends" names the attacker; "that software" and "the disposable" replace the ambiguous "it"; the precondition says the rules have to restrict traffic; the `drop`-only template moved out of the subject ("a named disposable whose disposable template had `drop` as its only rule" is the object of "with"); the two later runs are in separate sentences of the verification paragraph.

NB1. "the X of the Y" chains and modals. Accepted in part: one natural possessive per sentence where it reads better ("the disposable's directory"); "will" for consequences ("qubesd will log", "will still fall back") and "should" for the user action ("users should set its rules again").

NB2. "signed" wording and `current-testing`. Accepted: "unmodified" in the visible text and the fold titles; fold 1 names `current-testing` and the `rpm -K` result, both on the linked package-swap log.

NB3. release4.3 detail visible. Accepted (see GPT NB8).

NB4. `arm2` label. Accepted (see GPT B4).

NB5. Unit test passes with the fix. Accepted (see GPT NB6).

NB6. Model line and the published suffixes. Agreed: the suffixes in the logs stay as published (byte-for-byte folds), and the fixed-form model line keeps its one S6 warning. The review list was checked against this round: GPT 6.3 Astra and Gemini 4 Neon completed it, both already named; Gemini 4 Carbon completed round 1, so it stays.

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Save firewall rules cloned from the disposable template [sec:high]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5). The T6 warning of the first revised draft ("This change doesn't repair ...") was fixed. INFO S2 and S3 items were read again and kept: "disposables of a disposable template with the default rules" names the case the reason is about, and the passives ("is removed", "is affected") have the topic as subject.
