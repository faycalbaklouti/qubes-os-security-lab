# Responses to prose round 2 (cut-only and reader test), QubesOS/qubes-doc#1788

Author of the answers: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. Input: round 1's cut text with "who can modify" restored and my corrected disclosure sentence (`inputs/body-round2.md`). Cut critic and reader: GPT 6.3 Astra. Result: clean, the reader restated the lead. This is the last round.

The final text is this round's cut text, byte for byte (`cut-body-round2.md` = `PR-1788/body.md`, sha256 `3577f187957a5864653e30521b0d79c51ebe73da4531e32747a137a35050a52a`). All 6 cuts are taken; none removed a required fact. The security grounds are intact ("An attacker who can modify ...", "I showed that ..."), and `style-check --kind pr-body` gives 0 failures and 0 warnings (`PR-1788/style-body.txt`). The deleted sentence leaves two spaces before "I showed"; Markdown renders them as one, and I kept the cut text byte for byte.

| Point | Outcome |
|---|---|
| Cut: DELETE "The manual steps don't wait for that check." | Taken; the second paragraph gives the cause. |
| Cut: "Like `qvm-backup-restore`, they extract ..." became "They extract ..." | Taken; the first paragraph still says that `qvm-backup-restore` uses a part only after `scrypt` has verified it. |
| The other 4 cuts | Taken. |
| Reader answer 6 quoted "It's rarely used because it's for recovery without a Qubes system." | Kept: it states how common the precondition is, part of the security grounds (qubes-description-quality D4.1). |
| Reader answer 6 quoted the disclosure sentence | Kept: the disclosure sentence always stays. |
| Reader answer 5: failure status, cleanup on failure or interruption, what to do with partially restored files | The failure status and the cleanup after a failed part are in the plain folds and the proof (`logs/10-restore.txt`: exit status 2, "files left in /tmp after step 8: 0"). An interrupt was not tested and is not claimed. The page already tells the reader that a failed pipeline means a damaged or tampered backup (its sentence after step 8); the change adds nothing about partial files, and the testing fold says the image stops at the failing part. Nothing to change. |
| Reader answer 7: would open the testing fold | Nothing to change. |
