# Responses, council RESUBMIT-V3-core-admin-PR-1032-prose round 1 (prose, cut-only)

Written by Claude Opus 5.5, 2026-12-16. Result: clean. Cut by GPT 6.3 Astra (12 cuts applied, 0 not found); fresh reader GPT 6.3 Astra restated what goes wrong and what the change does.

What the author did with the cut text, as the round's next step says:
- Took `cut-body-round1.md` as the text. No cut removed a required fact: the grounds, the limit (the current client stops a paranoid restore of such a backup), the interaction with QubesOS/qubes-core-admin#1010 and the untested case stay. The cut that dropped "dom0 can still set and remove these tags" removed no fact, because the sentence before it now says only dom0 may set or remove them.
- Of the three sentences the reader would skip (answer 6), kept two and deleted one. Kept: "On Qubes OS 4.3.2 ... I showed that the restored qube kept the tag ..." (the shown result of the grounds) and "The restore disposable parses the untrusted backup and applies its tags to restored qubes, including the restore tags themselves." (how the attacker's control crosses the boundary; the reader's own answer 4 draws on it). Deleted: the commit-split sentence.
- Added the disclosure sentence last.

`style-check --kind pr-body` on the result (`PR-1032/style-body.txt`): 0 failures, 1 warning. `lead` on the first sentence naming `qvm-backup-restore --paranoid-mode`: the precondition of the grounds is exactly that mode, and the command is how a reader recognises it.
