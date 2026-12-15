# RESPONSES, council RESUBMIT-PROSE-core-admin-1000, round 4 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra (1 blocking), ai-gateway/gemini/gemini-4-neon (3 blocking), ai-gateway/gemini/gemini-4-carbon (0 blocking, ready after the non-blocking changes). Revised body: sha256 dd0a205c...

## New evidence for the complete logs

On 15 Dec 2026 I ran the unit arms and the container run again, on the exact commit 7c22a020 (tree f8a23152) and on its parent `main` 54618967, with the published `arms.sh` and `ci-run.sh` and the same Fedora 41 image (id 904d8678). This time every log is kept: the complete `tests.log` of each unit run, and the complete `tests.log`, `pylint.log`, `mypy.log` and `black.log` of both container runs, with versions, exit codes, failing ids and environment. They are in `proof-for-publish/QubesOS__qubes-core-admin__1000-checks/` in this lane dir (its README is passed to this round as context). The queue item names that folder as its proof, so the publisher puts it in the tracker and replaces `PROOF_URL` and `PROOF_BASE` in the body with its permalinks. The live test record stays linked by its existing permalink.

The pasted excerpts in the two check folds now come from that run. It has 19 failed and 36 erroring tests on both trees, with byte-identical id lists. Five of them (the four `rpc_import` tests and `test_264_kernelopts_common_gpu`) passed in the earlier run of the same image on another host; the fold says so and links the earlier list. The new unit run tests 7c22a020 itself, so the old note that arm2 showed the tree under an earlier commit id is gone.

## openai/gpt-6.3-astra

B1. Complete container output. Accepted and fixed with the new evidence above. Both check folds link every complete log.

NB1. Opening. Kept: "A disposable loses the firewall rules it inherited from its disposable template when qubesd restarts. It then has the default rule, which accepts all traffic." It already limits the loss to inherited rules, and the limitation paragraph covers what was saved.

NB2. Actor and consequence together. Accepted: "Security grounds: a compromised named disposable can send traffic to destinations that its disposable template blocks." The condition (a qubesd restart before the disposable starts) and the non-default template stay explicit.

NB3. Table introduction. Accepted: the self-reference "as the first row of the table below shows" is gone, and the setup is stated once: "I tested a named disposable whose disposable template had `drop` as its only rule. These were the results after a qubesd restart:"

NB4. Conditional save. Agreed, unchanged.

NB5. Side effect. Accepted: "qubesd now also schedules the expiry of a temporary rule that the disposable inherits. If the disposable is removed first, qubesd can log `firewall save error` when the rule expires, as it already does for any qube removed with its own pending temporary rule. QubesOS/qubes-core-admin#999 reworks that timer." Both fold titles of the second run now name qubesd.

NB6. Limitation. Accepted in this form: "Disposables created before this change have no saved copy of the rules they inherited. One without a `firewall.xml` will have the default rule after a qubesd restart, until its rules are set again."

NB7. Running disposable. Accepted: "I also started a disposable with `qvm-run --dispvm` before each restart. In each run it listed the same rule as the named disposable, but I didn't probe its traffic after the restart."

NB8. Unit test. Accepted: "The new unit test failed on the base, passed with the fix and failed again after reverting it."

NB9. 4.3. Accepted in two sentences: "Qubes OS 4.3 is affected. On `release4.3` the change applies as it is, and only the test needs a different place in its file."

NB10. Reading the probes and the expiry check. Accepted: "The first number of a `PROBE` line counts the replies to ping. It is a result only where `qvm-run` ran ping in the qube, not where `qvm-run` failed or timed out." and "The expiry check of this run restarted qubesd before the temporary rule ended, so it has no result, and the second run replaces it."

NB11 and NB12. Folds and disclosure. Agreed, unchanged. The priority question stays with the priority judge (queue note).

## ai-gateway/gemini/gemini-4-neon

B1. Fold 1 reading instruction. Accepted (GPT NB10).

B2. Side effect in the visible text. Accepted (GPT NB5); the comparison with any removed qube and the #999 reference are now visible, in the present tense.

B3. Running disposable. Accepted (GPT NB7); the subject is short, and the sentence says the rule matched the named disposable in each run.

NB1. Limitation. Accepted with future modality ("will have"). It is two sentences, because the one-sentence form failed the S6 check.

NB2. Repetition. Accepted: the grounds name the compromised named disposable once, the template clause appears once (the table introduction), and the second and third sentences of the mechanism use "it".

NB3. The failed step of fold 1. Accepted: "The restore step of this run failed on a wrong `qvm-backup-restore` option, `--yes`. The run with the unmodified package installed again covers the backup and the restore."

NB4. Fold subjects, antecedents, tense, `main`. Accepted: "In this run `qvm-run --dispvm` couldn't start a disposable of the template with the default rules, probably for lack of memory. Its probe printed the `qvm-run` usage and the error `no such domain`, so it has no result. The second run shows that such a disposable starts with the default rule and no `firewall.xml`. That run didn't probe its traffic."; "The qrexec calls timed out for the `qvm-run --dispvm` disposable of the template with the default rules"; the second-run folds use the past tense ("logged", "never set its timer", "logged the same lines for the disposable of `test-dvmx` (`disp3091`) when its rule ended", "Part 2 started a disposable ... It had no `firewall.xml` and the rule `accept`, and I didn't probe its traffic."). The container fold was replaced, and `main` is in backticks there.

NB5. The release4.3 note. Accepted (GPT NB9).

## ai-gateway/gemini/gemini-4-carbon

NB1. Running disposable. Accepted (GPT NB7).

NB2. Baseline for the side effect. Accepted (GPT NB5).

NB3. Self-reference and repeated setup. Accepted (GPT NB3).

NB4. Limitation. Accepted (GPT NB6, Neon NB1).

NB5. Repeated subject in the mechanism. Accepted (Neon NB2).

NB6. Fold subjects and third-person citations. Accepted: "The package is 4.3.55-1 from `current-testing`." is stated directly, the memory cause is "probably for lack of memory", and the subjects of folds 2, 3 and 5 are short. Every fold of a live run now opens with a sentence: "I ran `bash s1000.sh ...`, which wrote [the log]."

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Save firewall rules cloned from the disposable template [sec:high]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5).
