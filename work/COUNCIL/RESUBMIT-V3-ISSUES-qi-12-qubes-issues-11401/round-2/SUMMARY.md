# Council RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "for minutes, and only then does the tool reject the header as corrupted." WITH "for minutes before the tool rejects the header as corrupted."
- REPLACE "The scrypt cost comes from the backup file itself, so whoever last wrote the file, for example in a qube or on a USB drive, sets how long the user waits." WITH "Whoever last wrote the backup, in a qube or on a USB drive for example, sets the scrypt cost and thus how long the user waits."
- REPLACE "Create a backup that holds only a plain header and a `backup-header.hmac` whose scrypt parameters are `logN=14 r=8 p=2^14`:" WITH "Create a backup containing only a plain header and `backup-header.hmac` with `logN=14 r=8 p=2^14`:"
- REPLACE "For comparison, run scrypt with its default limits on the same file:" WITH "Run scrypt on the same file with its default limits:"
- REPLACE "The tool rejects such a header right away, as scrypt itself does in step 3." WITH "The tool rejects the header immediately."
- REPLACE "Step 2 keeps one CPU core busy for 5m34.614s and then fails with `qvm-backup-restore: error: Corrupted backup header (hmac verification failed). Is the password correct?`." WITH "Step 2 keeps one CPU core busy for 5m34.614s before reporting a corrupted backup header (HMAC verification failed)."
- REPLACE "The restore tool starts scrypt with `-f`, also for the header check:" WITH "The restore tool runs scrypt with `-f` even for the header check:"
- REPLACE "It was added for #4683 so restores work on slower hardware than the backup was made on, so it can't simply be dropped." WITH "Removing `-f` would break restores on slower hardware than the backup was made on (#4683)."
- REPLACE "I tested this with `--verify-only` on a local file in dom0, not a full restore or a backup read from a qube." WITH "I tested only `--verify-only` on a local file in dom0, not a full restore or a backup from a qube."
- REPLACE "Script and raw log of exactly these steps:" WITH "Script and raw log:"

### Reader

1. A backup can make dom0 spend several minutes checking a header that it ultimately rejects. The restore tool disables scrypt’s usual cost limits, so whoever wrote the backup controls how much CPU time the check takes.

2. Users verifying or restoring a backup can get stuck at “Checking backup content...” while one dom0 CPU core stays busy. The reported verification took over five minutes. Nothing was decrypted or restored.

3. The linked PR, qubes-core-admin-client#545, checks the header’s scrypt parameters before running scrypt.

4. Simply removing `-f` would prevent some legitimate backups from being restored on hardware slower than the machine that created them.

5. I’d check how the PR chooses its limits, whether legitimate backups still restore on slower hardware, and whether the fix works for a full restore and a backup supplied by another qube. The report only tests local verification.

6. “It also covers #11383 and #11402.”

   “Written with AI assistance: AI models found the bug, ran the steps in dom0 of a bare-metal Qubes OS 4.3.2 system and wrote this report, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Decisive lines from the log” to confirm the timing and the difference between the two commands. I’d look at the linked PR for evidence that the fix works.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A crafted backup header can make `qvm-backup-restore` spend minutes deciding that the backup is invalid. The title describes this delay as a denial of service.

2. Anyone attempting to restore such a backup waits minutes before the tool rejects it.

3. Not stated.

4. Not stated.

5. What causes the delay? Does it affect normal and paranoid restores? I’d check rejection times before and after the fix and confirm that valid backups still restore.

6. None. I read the entire title.

7. Yes. I’d want to see the measured delay and whether the fix preserves normal restores. No testing section was visible in the supplied text.
