# Council RESUBMIT-V3-doc-PR-1788-body, round 2 (prose, QubesOS/qubes-doc), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 47 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-doc-PR-1788-body/round-2/cut-body-round2.md` (6 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The manual steps don't wait for that check."
- REPLACE "I showed that a flipped bit in the last part of `private.img` reaches the complete restored image even though step 8 exits with status 0. `scrypt` prints an error." WITH "I showed that a flipped bit in the last part of `private.img` reaches the full restored image. `scrypt` reports an error, but step 8 exits with status 0."
- REPLACE "Only users of this manual procedure are affected. It's rarely used because it's meant for recovery without a Qubes system." WITH "Only this manual procedure is affected. It's rarely used because it's for recovery without a Qubes system."
- REPLACE "Like `qvm-backup-restore`, they extract the data only if `scrypt` succeeds." WITH "They extract the data only if `scrypt` succeeds."
- REPLACE "I restored three backups of one test qube, made on Qubes OS 4.3.2 with gzip, with bzip2 and without compression, in a Debian 13 container without Qubes tools." WITH "In a Debian 13 container without Qubes tools, I restored three backups of one test qube made on Qubes OS 4.3.2 (gzip, bzip2 and uncompressed)."
- REPLACE "All 56 modified runs, the summary lines" WITH "Summary of all 56 modified runs"

### Reader

1. The manual Qubes 4 emergency recovery instructions can restore tampered data even when `scrypt` detects the tampering. The change makes the instructions wait for each part to pass verification before extracting it.

2. People recovering backups without a Qubes system can end up with altered files if someone modified the backup in storage or transit. The attacker doesn't need the passphrase. Step 8 can report success despite the integrity failure. `qvm-backup-restore` is unaffected.

3. Steps 6 and 8 now decrypt each part into a temporary file, extract it only if `scrypt` succeeds, then remove the file. This requires 100 MiB of temporary space.

4. `scrypt` outputs plaintext before it finishes checking integrity. The temporary file keeps `gzip` and `tar` from consuming that plaintext before verification succeeds.

5. I'd check that both steps stop on a failed part, that the overall command returns a failure status, and that temporary files are removed on failure or interruption. I'd also check whether the instructions tell readers what to do with partially restored files.

6. “It's rarely used because it's for recovery without a Qubes system.”

   “Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2 backups, with nothing checked by hand.”

7. Yes. I'd want to see whether the revised commands actually prevent extraction of the damaged part, how they report failure, and which backup formats the normal recovery tests covered.
