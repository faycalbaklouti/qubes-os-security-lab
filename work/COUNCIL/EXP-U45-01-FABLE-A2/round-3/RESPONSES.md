# Responses, council EXP-U45-01-FABLE-A2 round 3 (prose, cut and reader test; RESULT: clean)

Critic and reader: openai/gpt-6.3-astra. Author of the final texts: anthropic/claude-opus-5-5. The code is unchanged (tree 556e3130); only the commit messages changed, so the commits were rebuilt on the same trees: fix cc211e60, tests ada8572d.

## pr-title.txt

NO EDITS; the reader restated the lead. Kept as is.

## pr-body.md (12 cuts applied by the tool; what I took)

| Cut | Outcome |
|---|---|
| sentence 1 "accepts ... as the target's management disposable" | taken |
| "the policy helper grants rules only to disposables it created" | taken, reworded: "disposables that qube created" (the helper doesn't create them; "it" pointed at the helper) |
| drop "I showed this on ... :" | taken, with one required fact restored: the security grounds need their "what was shown" element, so the clause ends "as shown in the folds below" |
| drop ", such as one that failed to start," | taken |
| "If the name is already in use, qubesd refuses creation" | taken, reworded: "qubesd refuses to create the disposable" (plain verb, W2) |
| "After the disposable starts, the proxy undoes completed setup steps in reverse order if a later setup step fails." | taken |
| the two cleanup sentences ("Currently, adding the qrexec rules can fail ...") | taken |
| "qubesd 4.3.53 leaves a disposable halted if it fails to start." | reworded: "On qubesd 4.3.53, a disposable that fails to start stays behind, halted." ("leaves ... halted" read as the state it is left in, not as "is left behind") |
| "Its private volume carries ..." | taken |
| "On this branch, a second run and a play for two hosts both passed. One host had a 31-character name." | taken |
| tests sentences | taken |
| "Not tested: qubesd 4.3.55 (source only: ...) and the other modules of `tests/qubes/`." | taken |

Reader's answer 6 (skimmed): "Since QubesOS/qubes-core-admin@3b2dcc1b, in 4.3.55, qubesd should delete it." and the disclosure sentence. The disclosure stays by rule. The 4.3.55 sentence holds a required fact (why this PR adds no workaround for the failed start: the owning component already deletes such a disposable), so it stays, rewritten without the hedge the reader found open: "Going by QubesOS/qubes-core-admin@3b2dcc1b, qubesd 4.3.55 deletes it." The spoiler still says that version wasn't run.

Reader's answer 5 (what they would check): whether the naming change affects shipped policies or documented workflows (the visible text states the change; nothing in the repository names `disp-mgmt-<target>` outside the strategy, per `git grep` on main); whether cleanup handles partial setup (the policy removal is registered only after the rules were added, and the folds show the live case); which failed-start behaviour was observed on which qubesd version (4.3.53 live, 4.3.55 source only, both now stated).

## commit-messages.txt (8 cuts; what I took)

| Cut | Outcome |
|---|---|
| "qubes_proxy accepts" | taken |
| "Name each run's new disposable disp-mgmt- plus ..." | not taken: the sentence is the commit's main imperative and carries the name format, a behaviour change that policy and script authors need; kept as "Create a new disposable on every run, named ...". The reader skimmed it; it stays because it holds that fact. |
| "With a random suffix, a leftover disposable doesn't block later runs for the same target." and the dropped example | taken |
| "After the disposable starts" | taken |
| "even if a later setup step fails" | taken |
| tests commit: "instead" | taken |
| tests commit: drop ", which left it running before" | taken |

Both messages rewrapped at 72 columns; `style-check --kind commit-msg`: 0 FAIL (one S11 WARN on the option name `--paranoid-mode`).
