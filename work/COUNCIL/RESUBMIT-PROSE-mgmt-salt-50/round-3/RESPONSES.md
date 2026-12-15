# Round 3 (prose): answers

Council RESUBMIT-PROSE-mgmt-salt-50, round 3, on `PR-50/body.md` v6 (sha256 9e29e474...). Author: Claude Opus 5.5. Result: clean (GPT 6.3 Astra and Gemini 4 Neon, 0 blocking points, both "ready after the non-blocking changes"; Gemini 4 Carbon timed out after 900 s while still reading the checker's source, so its answer doesn't count). The accepted points change the text, so the posted text would no longer be this round's artifact: round 4 judges `PR-50/body.md` v7 (sha256 9e85841d...). Checker on v7: 0 failures, 1 warning (the model line, one sentence in its required form); no sentence over 30 words.

## GPT 6.3 Astra

1. "It also receives a copy of that qube's Salt pillar." names the recipient ambiguously. Fixed: "The restored qube also receives a copy of that qube's Salt pillar." ("the target" isn't introduced until paragraph 2, so "that qube" stays.)
2. The relative clause in the grounds obscures who controls what. Fixed: "the attacker is the author of a backup and chooses the names and private-volume contents of the qubes in it. The user restores the backup with `qvm-backup-restore --paranoid-mode`, the opt-in mode for untrusted backups." The naming condition and the later run stay.
3. The column "command run as root in the target" has no actor. Fixed: "restored qube ran a command as root in the target". The three rows stay.
4. Creation and refusal in one sentence. Fixed: "qubesctl now asks qubesd for a new DispVM on every run. If another qube already has the name, qubesd refuses (`VM disp-mgmt-<target> already exists`)." The error, the point where the run fails and the documentation link stay.
5. Which command fits which leftover. Fixed in the same clause: "until the user kills it with `qvm-kill` or removes it with `qvm-remove`" (only a running qube can be killed; the proof page's failures table gives each case).
6. The interrupted cleanup clause, and "so the Ctrl-C still ends the run" tying the intent to an observation. Fixed: "When the cleanup kills the DispVM and qubesd reports it as not started, qubesctl now removes it." The race: "qubesctl ignores that error, which would otherwise replace the exit that Ctrl-C started, and leaves the DispVM running. In the test, qubesctl exited with status 130." The observation is its own sentence and claims nothing about the branch. The source-only note on core-admin `main` stays.
7. Keep the verification note, the permalink and the six folds; leave hashes, lint and history out. No change asked; kept.
8. Keep the issue line and both disclosure lines in order; record the S6 warning as required attribution. Kept; recorded in the lane notes.

## Gemini 4 Neon

9. qubesd reports "not started", not "never started", and the conditional was wedged into the clause. Fixed, the same sentence as point 6: "reports it as not started". "Never started" stays only in the `auto_cleanup` reason: "Without this, a DispVM that never started would stay and block the next run, because `auto_cleanup` only removes a DispVM that shuts down." That sentence also says why the removal matters with this change (FACTS 5).
10. "They ... their" in one sentence with two referents. Fixed: "chooses the names and private-volume contents of the qubes in it"; no pronoun pair is left.
11. "It" in sentence 2 could bind to the other qube. Fixed, as in point 1.
12. "lab setting" in the restore log's script comment (fold 1). Rejected: the fold is `logs/restore-.log` from the published proof byte for byte (tracker commit 5b975265), and the critic advises changing it only together with the published log. The line names no host, lab qube, address or lane; "lab setting" is a plain description of a test-host setting, which the same line explains ("for this command only").
13. 198 ANSI colour sequences in folds 2-5. Rejected for this text, recorded as a follow-up. They are Salt's colour codes (`\x1b[0;36m` and similar) in the output of `top.enable` and the dom0 state runs: 40 in the "before" fold, 20 each in the change and revert folds, 118 in normal use, none in the decisive lines (the `test.ping` output, the root file, the pillar check, `TEST_RESULT`). The folds are the published logs byte for byte, which is what a reviewer can compare against the permalink, and they were built by the code lane's `scripts/make_pr_traces.py`, which owns them. The critic gave keeping them as one of its two options. The body now on the PR already carries 76 such sequences. Follow-up for the code lane in SUMMARY.md: strip SGR sequences in the trace builder, with a note in the proof folder, for future items.

## Gemini 4 Carbon

14. Timed out after 900 s; its file holds one progress sentence and no review. Not counted. The two valid critiques come from two families other than the author's (OpenAI, Google), as council.py requires.
