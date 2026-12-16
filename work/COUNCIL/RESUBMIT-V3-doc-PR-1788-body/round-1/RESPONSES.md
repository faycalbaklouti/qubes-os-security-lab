# Responses to prose round 1 (cut-only and reader test), QubesOS/qubes-doc#1788

Author of the answers: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. The text is by Claude Opus 5.5 through `prose_writer.py` (clean context, third attempt; the first two drafts are kept as `PR-1788/body-writer-attempt1.md` and `-attempt2.md`). Cut critic and reader: GPT 6.3 Astra. Result: clean, the reader restated the lead.

9 of the 10 cuts are taken as they are. One cut removed part of a required fact, and I restored only that part:

| Cut | Outcome |
|---|---|
| "An attacker who can modify a Qubes 4 backup where it is stored or in transit can get changed data into ..." became "An attacker who modifies a Qubes 4 backup in storage or transit can alter ..." | Restored "who can modify" (what the attacker controls, one of the four security grounds; `style-check` failed on the cut text with "missing: what they control"). The rest of the cut stays: "An attacker who can modify a Qubes 4 backup in storage or transit can alter files restored with the ...". |
| The other 9 cuts | Taken. The figures (53 of 56, 100 MiB, exit status 0) and the limits are unchanged in substance. |

| Reader point | Outcome |
|---|---|
| Answer 6 quoted "It's rarely used because it's meant for recovery without a Qubes system." | Kept: it holds a required fact, how common the precondition is, which a `sec` item states with its grounds (qubes-description-quality D4.1: "the precondition and how common it is"). |
| Answer 6 quoted the disclosure sentence | Kept: the disclosure sentence always stays. |
| Answer 5: check that both steps stop on a failed check, return a failure status and remove the temporary file on failure or interruption; check that 100 MiB covers every part size | The failure status and the cleanup after a failed check are in the proof (`logs/10-restore.txt`: exit status 2, "files left in /tmp after step 8: 0"). An interrupt (Ctrl+C) between the two commands leaves the file until the reader runs the `rm` line; it was not tested and is not claimed. 100 MiB is the part size that `qvm-backup` writes (qubes-core-admin `qubes/backup.py` line 345, `self.chunk_size = 100 * 1024 * 1024`). Nothing changes in the text. |
| Answer 7: would open the testing fold to see both steps and both compression modes | The testing fold names three compression modes, and the plain folds show the step 6 and step 8 runs. |

One change of mine after the round, not from a cut: the disclosure sentence (mine, not the writer's) was too long and had a semicolon (`style-check` S6 warnings). It now reads `Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2 backups, with nothing checked by hand.` Because the text then differs from this round's cut text, round 2 runs on the result, so the text that goes out is a round's own artifact.
