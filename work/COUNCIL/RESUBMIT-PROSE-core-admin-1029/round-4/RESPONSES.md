# RESPONSES, council RESUBMIT-PROSE-core-admin-1029, round 4 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra (2 blocking), ai-gateway/gemini/gemini-4-neon (2 blocking), ai-gateway/gemini/gemini-4-carbon (0 blocking, ready after the non-blocking changes). Revised body: sha256 35eca18b...

## New evidence for the complete logs

On 15 Dec 2026 I ran the unit arms and the container run again, on the exact commit bb91b99f (tree 655b64f8) and on its parent `main` 54618967, with the published `arms.sh` and `ci-run.sh` and the same Fedora 41 image (id 904d8678). Every log is kept: the complete `tests.log` and `failed-ids.txt` of each unit run, and the complete `tests.log`, `pylint.log`, `mypy.log` and `black.log` of both container runs, with versions, exit codes and environment. They are in `proof-for-publish/QubesOS__qubes-core-admin__1029-checks/` in this lane dir (its README is passed to this round as context). The queue item names that folder as its proof, so the publisher puts it in the tracker and replaces `PROOF_URL` and `PROOF_BASE` in the body with its permalinks.

The unit runs failed 6, 4 and 6 tests: the four `TC_80_QubesInitialPools` pool tests in all three, and the two new tests in `arm1` and `arm3`. The per-run failing ids are now published and pasted. The container runs have 19 failed and 36 erroring tests on both trees, with byte-identical id lists; five of them passed in the earlier run of the same image on another host, which the fold says and links.

## openai/gpt-6.3-astra

B1. The VPN wording. Accepted: "after the user selects another net qube or none". The tested switches are named where they are reported: "I switched the net qube of the running HVM to another net qube and then to none, and both `qvm-prefs` commands succeeded."

B2. Complete container output. Accepted and fixed with the new evidence above.

NB1. Lead. Accepted: "An HVM on its emulated network card keeps sending traffic through the old net qube after the user selects another net qube, or none, while it runs."

NB2. Repeated precondition. Accepted: "The problem affects running HVMs ..." is gone.

NB3. Windows reports and the Linux test. Accepted: "Only HVMs that still use the emulated card are affected, such as the Windows guests in the reports, with default settings otherwise. I reproduced the problem ... with ... the Linux reproducer marmarek described".

NB4. Packets. Accepted: "The guest sent one UDP packet per second. After each switch the old net qube still received 19 of them in 20 seconds, and the other net qube received none." Captures 2 and 3 of the first fold show `in test-fwa hvm=19` and `in test-fwb hvm=0`.

NB5. Mechanism. Accepted: "The stubdomain backs the emulated card with its own network interface, and changing the net qube moves only the guest's interface."

NB6. Temporary measure. Accepted: "Until the toolstack can move the stubdomain's interface too, qubesd refuses the switch while that interface exists, as [proposed on QubesOS/qubes-issues#10459](...)". The libxl sentence is gone.

NB7 and NB8. The command example and the vif check. Agreed, unchanged.

NB9. Default and paused cases. Accepted: "qubesd also refuses to change or reset `default_netvm`, before it detaches any qube, while an HVM on its emulated card runs or is paused on the default net qube. From the code, qubesd should now refuse the switch at once for a paused HVM, where it used to wait until the HVM was unpaused."

NB10. Verification paragraph. Accepted: "I could still switch running PV and PVH qubes and an HVM with the PV network driver, and the HVM itself after it was shut down."

NB11. Fold titles. Accepted for the first and fourth folds: "the switches succeed, and the running HVM keeps using the old net qube".

NB12 and NB13. Folds, title, issue line and disclosure. Agreed, unchanged.

## ai-gateway/gemini/gemini-4-neon

B1. "Both switches". Accepted (GPT B1); fold 2 refers back to the switches named in the visible text.

B2. The `default_netvm` claim. Accepted: the refusal is stated for an HVM on its emulated card that "runs or is paused on the default net qube", and the shut-down case is "the HVM itself after it was shut down", no longer "the halted affected HVM".

NB1. Restatement and settings. Accepted (GPT NB2, NB3): "with default settings otherwise".

NB2. Heavy subject. Accepted (GPT NB10).

NB3. Opening. Accepted (GPT NB1).

NB4. Dense grounds sentence. It is now 30 words and no longer repeats the opening word for word. It stays one sentence, because it carries the actor, the boundary and the mismatch with `qvm-prefs` that the grounds check needs together.

NB5. Tense and the destination. Accepted (GPT NB4).

NB6. "change" twice. Accepted: "qubesd refused both switches of the running HVM. It also refused to change or reset `default_netvm`."

NB7. "that branch". Accepted: "the commit cherry-picks onto `release4.3` without conflict".

NB8. libxl and "of the guest". Accepted: the libxl sentence is gone, and the text says "the guest's PV driver".

NB9. Fold titles. Accepted (GPT NB11).

NB10. Link text, fold openings, per-run files. Accepted: every fold of a live run opens with a sentence ("I ran ...", "These logs are ...", "This log is ..."), the unit fold links the script and each run's failing ids by name, and those files are published with the new check folder. The note about the script's truncated lists is two sentences, because the pasted `arms.txt` still shows it.

## ai-gateway/gemini/gemini-4-carbon

NB1. Paragraph 2. Accepted (GPT NB2, NB4; Neon B1).

NB2. Opening pronoun. Accepted (GPT NB1).

NB3. Paragraphs 3 and 4. Accepted: "unpaused", the code reading stated once in the visible text ("From the code, ..."), with its reason in fold 2 ("I didn't run a paused HVM. The new check comes before the part of the handler that defers a change for a paused qube."), the active "before it detaches any qube" and "the guest's PV driver".

NB4. Paragraph 5. Accepted: one term, "an HVM with the PV network driver", in the visible text and the third fold title; `release4.3` named; the proof links end the verification paragraph: "The [test record](...) has the logs and the tcpdump output, and [the record of the checks](PROOF_URL) has the complete output of the unit tests and the container run."

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Refuse netvm change while the stubdomain has a vif [sec:mid]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5).
