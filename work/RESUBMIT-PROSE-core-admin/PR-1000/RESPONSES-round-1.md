# RESPONSES, council RESUBMIT-PROSE-core-admin-1000, round 1 (plan)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5; short spans answered by ai-gateway-anthropic/claude-opus-5-5, the same model on another route). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon. anthropic/claude-fable-5-2 failed or refused (empty answer), so it counts as not done. Three valid critiques are enough for the round (council skill).

All three critics choose option B, so B stays. All three reject the F2 excerpts and ask for complete traces, one fold per run. That is the main change: the folds now carry the five published logs byte for byte, plus the unit-test file and the CI summary lines. Nothing is cut with `[...]`, and each fold says in one or two sentences what its noise lines are (README "Not covered" section of the proof).

Outcomes: accepted (changed as asked), accepted in part (what changed and what didn't, with the reason), rejected (reason and evidence), out of scope (where it goes instead).

## openai/gpt-6.3-astra

B1. F2 drops required evidence. Accepted. Folds hold the complete published logs (`logs/run1/s1000-{stock,patched,reverted}.log`, `logs/run2/s1000x-{stock,patched}.log`, `checks/unit-arms.txt`, the CI summary lines), each with the command that made it (`bash s1000.sh stock` and so on) and links to the script, the raw log and the package swaps. Script errors are explained beside the output, not removed. The published logs already use role names (`test-*`, mapped in the proof README).

B2. Security claim exceeds the traffic test. Accepted. The traffic result is stated for the named disposable only, and the visible text says "I didn't probe the traffic of a disposable that kept running across the restart."

B3. Behaviour change hidden in a fold. Accepted. Visible: "Saving also arms the timer of an inherited temporary rule. If the disposable is removed before that rule ends, qubesd logs `firewall save error`, as it already does for any qube removed with a pending temporary rule." The errors and the comparison qube stay in the second-run fold, which names QubesOS/qubes-core-admin#999 as the PR that reworks the timer (related work, not a dependency).

NB1. "Gets the default accept". Accepted: "falls back to the default rule, which accepts all traffic"; "disposable template" everywhere.

NB2. Universal claim about reboots and updates. Accepted: "the disposable must outlive a qubesd restart, as a named disposable does across a reboot". Software in the disposable is the subject of the grounds.

NB3. Implicit actor in the cause. Accepted: "qubesd copies the rules in memory before the directory of the disposable exists, and never saves them." The rejected implementation and the 16-test count are left out.

NB4. Remedy for existing disposables. Accepted: "Disposables created before this change keep the default rule, so users need to set their rules again."

NB5. "Three arms" stat soup. Accepted. The visible text names the signed package, the package built from `release4.3` plus this change and the signed package again, with the rule and the ping result for each in plain sentences. Default-rule, rule-edit and restore checks, the unit-test results and the 50 container failures are in folds.

NB6. Trailer order. Accepted: folds, then `Fixes QubesOS/qubes-issues#11318`, the model line and `Written with AI assistance.` last. No revision history, no review details.

NB7. "Unchanged tag" prejudges the priority. Accepted in part. This lane writes no title.txt, because SEC-KIND-XFAM/final records no kind change for #1000 or #11318; the title is the commit subject plus the tag the code lane recorded (push.md). The `[sec:high]` against `P: default` question is already in the queue item's notes for the priority judge, and SUMMARY.md repeats it.

## ai-gateway/gemini/gemini-4-neon

B1. Grounds slots. Accepted. "software in a compromised disposable controls what the disposable sends, and after the restart it can get past the firewall qube to destinations that the rules of the disposable template deny." Term "disposable template" throughout. The observed outcome is in the grounds: the named disposable listed `accept` and 3 of 3 pings reached the upstream qube with the signed 4.3.55-1. `style-check` passes the security-grounds check.

B2. Untested running-disposable traffic. Accepted (see GPT B2).

B3. Trailer placement. Accepted (see GPT NB6).

B4. Verification jargon, stat soup, package and unit test. Accepted. No "arm" in the visible text; no semicolons; the packages are named; "The new unit test fails without the change." The fold that holds the verbatim `checks/unit-arms.txt` explains its three labels in plain words, because the file is quoted as published.

B5. Duplication and misquoted reference numbers. Accepted. The live results appear once, inside the grounds' "shown" sentences (signed package, package with this change, signed package again); there is no second verification paragraph. The reference figures: the repository guide's section 6 says "typical size about 60 words, long past 120" for our PRs; the 90 and 180 figures are the ones `style-check` prints from repo_style.json. PLAN.md now quotes both with their sources. The text is still long (350 words by the checker, most of them the four grounds, the untested case, the behaviour change and the limit, each one sentence, which the user's rules and D2.3 require); every sentence carries one of those facts.

B6. F2, role-name mapping, "nested lab" and KSM. Accepted in part. Complete logs (see GPT B1). The logs are already sanitized with role names; neither "nested lab" nor KSM appears anywhere in the text. The counter rationale does apply to #1000: its own logs carry the counter errors (`Error: syntax error, unexpected icmp` in the stock run, `Error: No such file or directory ... list counter` later), so the first fold explains them in one sentence. The package release suffix and the nft table name in the logs stay as published, because the fold has to match the linked log byte for byte (D6 row 9) and neither names a host, a lab, a qube or a person; `style-check` finds nothing internal in the folds.

B7. Model line. Accepted. Deduplicated: "finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5." Finding and earlier verification come from RESUBMIT-ATTRIB/attribution.json (finding: transcript of the session that first wrote the finding, model ids gemini/gemini-4-carbon 43 of 43 messages; verifier: Kimi K3 session that wrote the verdict file; earlier live proof: Claude Opus 5.5). The critics of this text are named from the council records; the line is checked again after the last round.

NB1. Linguistic watchpoints. Accepted: verb form "loading from disk", qubesd as the agent, one possessive at most, the release out of sentence 1, no text-as-subject.

NB2. Temporary-rule side effect visible. Accepted (see GPT B3).

NB3. release4.3 cherry-pick detail. Accepted, in the unit-test and CI fold: the change to `qubes/vm/dispvm.py` applies as it is; the test needs manual placement there.

NB4. Boilerplate rationale against A. Accepted. PLAN.md's decision section gives the reason for #1000: the commit body opens with the symptom but has no security grounds, no verification and no limit.

NB5. Title check and proof permalink. Accepted. `style-check` ran with `--title "Save firewall rules cloned from the disposable template [sec:high]"`. The permalink commit d3629c55 is in the tracker and holds every cited file (`git ls-tree` on the lab host's tracker checkout, 15 Dec); the folds were copied from that commit with `git archive`.

NB6. Leave out the 16-test count and the old approach. Accepted.

## ai-gateway/gemini/gemini-4-carbon

B1. Attacker slot. Accepted (see Neon B1). The precondition comes after the verb in its own sentence.

B2. Template against disposable template; inanimate possessive. Accepted: "disposable template" wherever the source of the rules is meant; "the rules of the disposable template", "the directory of the disposable".

B3. F2 cuts. Accepted (see GPT B1), with one sentence in the folds that the second run covers the default-rules `qvm-run --dispvm` disposable that didn't start in the first patched run (memory), and that the counter numbers are unused. Scrubbing `rcca` and `.rcca1000`: rejected, for the byte-for-byte reason in Neon B6.

B4. Verification sentence. Accepted in part. Visible: Qubes OS 4.3.2, the signed package, the package built from `release4.3` plus this change, the signed package again, the unit test, the one untested case (running disposable's traffic), the proof link. Where the unit tests and CI ran (Fedora 41 container), that `main` itself wasn't run live, and that the change applies to `release4.3`, are in the unit-test and CI fold: they don't change the merge decision, and D6 row 5 allows one untested item visible.

B5. Trailer order and model-line format. Accepted (see GPT NB6 and Neon B7). `Written with AI assistance.` is the last line.

NB1. Word-count floor. Accepted: no size target in PLAN.md any more; the text keeps only required facts.

NB2. Phrasings. Accepted: qubesd as agent, "loading from disk", "the default rule, which accepts all traffic", "users need to set their rules again".

NB3. Temporary rule. Accepted, visible (one sentence pair), traces in the fold.

NB4. Priority mismatch. Out of scope for the text: flagged to the priority judge (queue item notes, SUMMARY.md).

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Save firewall rules cloned from the disposable template [sec:high]"`: 0 failures, 1 warning. The warning is S6 on the model line, which has a fixed form (D2.1 item 5) and can't be split. INFO S2 (subject "the named disposable of a disposable template whose only rule was `drop`") and S3 ("is removed") were read again and kept: the subject names the qube the result is about, and the passive's subject is the topic of the sentence.
