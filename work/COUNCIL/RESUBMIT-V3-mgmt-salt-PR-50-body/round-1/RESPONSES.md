# Round 1 responses (prose, QubesOS/qubes-mgmt-salt#50 body)

Author step by Claude Opus 5.5 (`anthropic/claude-opus-5-5`), 16 Dec 2026. The draft was written by Claude Opus 5.5 in the clean-context writer (`prose_writer.py`; see `PR-50/body-draft-PROVENANCE.md`). Before this round, this lane changed two sentences of its first paragraph to fix the checker's security-grounds FAIL and added the disclosure sentence (`PR-50/body-edits-before-round.md`). Critic for both the cuts and the reader test: GPT 6.3 Astra (`openai/gpt-6.3-astra`). RESULT: clean (0 open reader points).

The final text is `cut-body-r1.md` with exactly the changes below (`PR-50/body.md` in the lane dir). `style-check --kind pr-body`: 0 failures, 1 warning (the lead names the restore command, which is the precondition itself).

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | "the user restores with ... controls the names of the qubes in it and can call one" became "restored with ... controls the qube names and can name one" | Taken, except "the qube names", which reads as the names of every qube. The attacker controls only the names of the qubes in the backup (security grounds), so "the names of the qubes in it" is restored. |
| 2 | "I showed this on Qubes OS 4.3.2, with 4.2.4-1 and with `main`: ... received the target's rendered pillar." became "On Qubes OS 4.3.2, ... received its rendered pillar." | Taken for the package versions, which the testing fold names. Restored: "I showed this", the security grounds' statement of what was shown (without it the checker's security-grounds FAIL returns), and "the target's", because "its" reads as the restored qube's own pillar while the point is that the target's pillar reaches the attacker's qube. Final: "I showed this on Qubes OS 4.3.2: the restored qube wrote a file as root in the target and received the target's rendered pillar." |
| 3 | "uses any qube ... as the management DispVM for that target" became "treats any qube ... as its management DispVM" | Taken. |
| 4 | "now always creates a new DispVM, with the same name as before. If the name is taken, qubesd refuses to create the DispVM." became "now requests a new DispVM under the same name. If the name is taken, qubesd refuses." | Taken. |
| 5 | "before it adds the rules or copies the pillar, and the existing qube stays as it is" became "before adding rules or copying the pillar, leaving the existing qube untouched" | Taken. |
| 6 | DELETE "One behaviour changes." | Taken; the leading space the deletion left was removed. |
| 7 | REPLACE of the three behaviour-change sentences | Not applied by the tool (its quoted text had escaped quotes and didn't match); the writer's sentences stay, minus the one the reader skipped (below). |
| 8 | "I kept the fixed name because the documentation tells users to look for" became "The name stays fixed because the debugging instructions refer to" | Taken. |
| 9 | "The cleanup now removes it when kill() reports it as not started, so a failed start doesn't block" became "Cleanup now removes it when kill() reports it hasn't started, so a failed start won't block" | Taken. |
| 10 | "If the error propagated, it would replace the SystemExit, and qubesctl would hang until SIGKILL." became "Propagating the error would replace SystemExit and hang qubesctl until SIGKILL." | Taken, then deleted with its paragraph (below). |
| 11 | Testing fold: "With 4.2.4-1 and with `main`, ..., and with this change qubesctl refused." split in two | Taken. |
| 12 | Testing fold: the untested sentence split in two, "I think" dropped for "shouldn't" | Taken; the claim keeps its modality. |

## Reader answer 6 (sentences the reader would skip)

- "`main` reused such a leftover." Deleted. It holds no required fact: the old behaviour is the cause paragraph's subject, and the behaviour change ("now fails with already exists" and how the user removes the leftover) stays.
- "After Ctrl-C early in the DispVM's start, kill() reports the DispVM as not started, and its removal fails once the start completes." and "Propagating the error would replace SystemExit and hang qubesctl until SIGKILL." Deleted. They explain the `QubesVMNotHaltedError` handler, which is neither the security grounds nor a behaviour change nor an untested case; the commit message on the PR explains it in full, and the code comment names the case. The paragraph's other two sentences ("qubesd in Qubes OS 4.3 can't cancel a start." and "The cleanup ignores that failure ... as `main` does.") refer to the deleted ones ("that failure") and go with them, so the paragraph is removed whole.

## Reader answers 1-5 and 7

- 1-4: the reader restated the problem, who is affected, what the change does and why the fixed name, so nothing in the lead changes.
- 5 (what they'd check before merging): that the cleanup removes only a DispVM of the current run, also when two runs overlap; that an interrupted start leaves no qrexec rule; that the removal commands work for running and halted leftovers. The first is how the diff is built (creation stays outside `try:`, so a refused name never reaches the cleanup); the other two are on the proof page (the Ctrl-C and SIGKILL rows and their logs). No change to the text.
- 7 (would they open the testing fold): yes, for the before and after access, the refusal and a normal run; the fold and the decisive-output fold hold those. No change.
