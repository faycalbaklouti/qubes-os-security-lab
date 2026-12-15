# Round 2 (prose): answers

Council RESUBMIT-PROSE-mgmt-salt-50, round 2, on `PR-50/body.md` v3 (sha256 e498d4b7...). Author: Claude Opus 5.5. Result: blocking (GPT 6.3 Astra 2 blocking points, Gemini 4 Neon 2, Gemini 4 Carbon 0 with "ready after the non-blocking changes"). The two blocking points are the same in both critiques. Every point is fixed in `PR-50/body.md` v6 (sha256 9e29e474...), which round 3 judges; one is fixed in part, with the reason given. Checker on v6: 0 failures, 1 warning (the model line, one sentence in its required form).

## GPT 6.3 Astra

Blocking:

1. "If anything fails after the DispVM is created and before it runs, qubesctl now removes it" was broader than the code. Fixed: "The cleanup kills the DispVM and, if qubesd reports that it never started, now removes it, because `auto_cleanup` only removes a DispVM that shuts down." That is the new `except qubesadmin.exc.QubesVMNotStartedError:` branch around `del self.app.domains[dispvm.name]`.
2. "Normal runs worked as on `main`" went past the record. Fixed: "Normal runs passed with this change and left no DispVM or qrexec policy rule behind." That is what the proof README says under "Normal use and failures"; the comparison with `main` is claimed only for failures and interruptions.

Non-blocking:

3. Split the first sentence. Fixed: "... the next time qubesctl runs for that qube. It also receives a copy of that qube's Salt pillar."
4. "One of them only has to carry the name" had an unclear antecedent and sounded sufficient. Fixed: "qubesctl names the management DispVM for a target qube `disp-mgmt-<target>`, cut to 31 characters. The attack needs a restored qube with that name and a later qubesctl run for the target while that qube exists."
5. The bare `<target>` in the quoted error would be eaten as an HTML tag. Fixed: the error is in inline code (`VM disp-mgmt-<target> already exists`). Checked: no angle bracket stands outside a code span in the visible text.
6. Imperative recovery steps and present tense for `main`. Fixed in part: "On `main`, qubesctl reuses it." is now present tense. The recovery stays one clause ("until the user removes it with `qvm-kill` or `qvm-remove`") instead of an imperative sentence. Carbon asked to condense this, D2.3 gives a behaviour change at most one clause, and the text is addressed to maintainers; the step for users, a running leftover with `qvm-kill` and a halted one with `qvm-remove`, is on the proof page under "What changes for users with the fix".
7. "So Ctrl-C still stops qubesctl" read wider than the test. Fixed: "so the Ctrl-C still ends the run (exit status 130 in the test)"; `logs/interrupt-fix-while-the-DispVM-starts.log` line 12 has `[exit 130]`. No claim that a log shows the branch ran.
8. Passive verification sentence. Fixed: "The [test record] compares failures and interruptions with `main`."
9. Evidence placement (one table, six folds, one `Fixes` line before the model line and the disclosure). No change asked; kept.

## Gemini 4 Neon

Blocking:

10. The unescaped `<target>`. Fixed, as in point 5.
11. "Normal runs worked as on `main`". Fixed, as in point 2.

Non-blocking:

12. Sentence 1: three "qube", two "backup", an ambiguous "its". Fixed: two sentences, "its" gone, the target named "one of the user's other qubes" and then "that qube".
13. The grounds paragraph: the explanation of paranoid mode, "in it", "One of them", "carry the name of", "the target" before it was introduced. Fixed: "the opt-in mode for such backups" keeps only the two things D4.1 needs (opt-in, and that the mode exists for untrusted backups, which puts the attacker inside the threat model); "in the backup"; "a restored qube with that name"; "names"; "a target qube" introduces the target.
14. Paragraph 3: the name across the table, "is taken", "always creates the DispVM", "keeps its name". Fixed: the paragraph names `disp-mgmt-<target>` again; "always creates a new DispVM"; "qubesd refuses to create it when another qube already has the name"; "The new DispVM keeps the same name".
15. Paragraph 4: tense, "is created", the running and halted conditions. Fixed: "will block the next run", "reuses", and "while the DispVM is being created or started". The two recovery commands are one clause (see point 6); which one fits which state is on the proof page.
16. Paragraph 5: the missing step that `kill()` reports the DispVM as not started, "once the DispVM runs", qubesctl at both ends of a sentence. Fixed: "The cleanup kills the DispVM and, if qubesd reports that it never started, now removes it"; "After an early Ctrl-C it can report a starting DispVM as not started and then finish the start, so the removal fails"; "qubesctl ignores that error and leaves the DispVM running, so the Ctrl-C still ends the run".
17. "Failures and interruptions were compared". Fixed, as in point 8.

## Gemini 4 Carbon

Non-blocking:

18. The opening sentence. Fixed, as in points 3 and 12.
19. The grounds paragraph: repeated "The attacker", "in it", an unintroduced target, the 31-character cut. Fixed: "They choose ...", "in the backup", "a target qube", "cut to 31 characters".
20. Paragraph 3: "that name" across the table, three sentences opening with qubesctl, the pillar missing from the cause. Fixed: the name again, the pillar in the cause sentence ("qrexec policy rules for root in the target and a copy of the target's pillar"), subjects varied (qubesctl, It, Now qubesctl, The run, The new DispVM).
21. Paragraph 4 length, modality and parallel forms; paragraph 5's "on kill" and the missing kill-first step; the verification passive. Fixed: the behaviour change is one sentence with "will", and the contrast with `main` one short sentence. Paragraph 5 says the cleanup kills first and removes the DispVM when qubesd reports it as never started, uses "can" for the race, and says "cancels a start when the DispVM is killed" instead of "on kill". The verification sentence is active ("The test record compares ...").

## Shape of v6

Visible text: one symptom sentence pair, the grounds with the result table, cause and fix, the behaviour change, the cleanup and the 4.3 guard with the untested case, verification with the proof link. Folds: the restore log, then the code lane's five folds byte for byte. Trailer: `Fixes QubesOS/qubes-issues#11412`, the model line, `Written with AI assistance.`. 58,272 characters, under GitHub's 65,536. The checker's INFO prompts on v6 ("It" in lines 1 and 11, "being created" and "is killed") were read again: each "It" has the previous sentence's subject as its antecedent, and both passives keep the DispVM, the topic, as subject.
