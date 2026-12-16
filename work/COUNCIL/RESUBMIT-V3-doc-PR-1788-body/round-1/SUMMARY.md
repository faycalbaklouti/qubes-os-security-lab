# Council RESUBMIT-V3-doc-PR-1788-body, round 1 (prose, QubesOS/qubes-doc), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 38 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-doc-PR-1788-body/round-1/cut-body-round1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who can modify a Qubes 4 backup where it is stored or in transit can get changed data into the files restored with the" WITH "An attacker who modifies a Qubes 4 backup in storage or transit can alter files restored with the"
- REPLACE "I showed that one flipped bit in the last part of `private.img` ends up in the complete restored image, and step 8 still exits with status 0." WITH "I showed that a flipped bit in the last part of `private.img` reaches the complete restored image even though step 8 exits with status 0."
- REPLACE "`scrypt` does print an error line." WITH "`scrypt` prints an error."
- REPLACE "It only matters to owners who use this manual procedure, which is meant for when no Qubes system is at hand, so it is rarely used." WITH "Only users of this manual procedure are affected. It's rarely used because it's meant for recovery without a Qubes system."
- REPLACE "`scrypt` writes out the decrypted data first and checks the part when it reaches its end." WITH "`scrypt` outputs decrypted data before checking the part at its end."
- REPLACE "Both steps now extract each part only after `scrypt` has verified it, in the same order as `qvm-backup-restore`. Each part is decrypted to a temporary file from `mktemp`. The extraction reads that file only if the decryption succeeded, and the file is removed afterwards." WITH "Both steps now decrypt each part to a temporary file created by `mktemp`. Like `qvm-backup-restore`, they extract the data only if `scrypt` succeeds. They remove the file afterwards."
- REPLACE "The temporary directory needs room for one decrypted part, which is 100 MiB." WITH "The temporary directory needs 100 MiB for one decrypted part."
- REPLACE "With one bit of one part flipped, the page's commands put changed data into the restored files in 53 of 56 runs, and the new commands did so in none." WITH "With one bit flipped in one part, the original commands extracted changed data in 53 of 56 runs and the new commands in none."
- REPLACE "With the change, a failing part stops step 8 after the parts before it, so the image is shorter and has no changed byte; with the change reverted, the changed byte and exit status 0 came back." WITH "Step 8 now stops at the failing part, leaving only earlier parts' unchanged bytes; reverting the change brought back the changed byte and exit status 0."
- REPLACE "The untouched backups restore to the same image and `qubes.xml` as with the page's commands, and the documentation builds the way Read the Docs builds it, with 0 warnings." WITH "Untouched backups yield the same image and `qubes.xml` as before, and the documentation builds with the Read the Docs settings without warnings."

### Reader

1. The manual recovery instructions for Qubes 4 backups can restore tampered files even when `scrypt` detects the tampering. The change makes the instructions wait for each backup part to pass its integrity check before extracting it.

2. Anyone following the emergency recovery procedure can end up with altered files if someone modifies the backup in storage or transit. The attacker doesn't need the passphrase. Step 8 can report success despite the integrity error. Users of `qvm-backup-restore` aren't affected.

3. Steps 6 and 8 decrypt each part into a temporary file, extract it only if `scrypt` succeeds, then remove the file. This requires 100 MiB of temporary space.

4. `scrypt` releases decrypted data before it finishes checking integrity. Buffering each part lets the instructions enforce the same check as `qvm-backup-restore` without storing the entire decrypted backup.

5. I'd check that both steps stop on a failed integrity check, return a failure status, and remove the temporary file on failure or interruption. I'd also check that 100 MiB covers every supported backup part size.

6. I would have skimmed these sentences:

   > It's rarely used because it's meant for recovery without a Qubes system.

   > Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on backups made by Qubes OS 4.3.2; no one checked the results by hand.

7. Yes. I'd want to see whether the tests cover both steps, compressed and uncompressed backups, and whether a failed check prevents extraction rather than merely changing the exit status.
