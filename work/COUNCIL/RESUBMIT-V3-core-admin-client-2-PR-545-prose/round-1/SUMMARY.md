# Council RESUBMIT-V3-core-admin-client-2-PR-545-prose, round 1 (prose, QubesOS/qubes-core-admin-client), author claude-fable-5-1+claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 32 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-545-prose/round-1/cut-body-r1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When one archive of a backup is broken or truncated" WITH "When a backup archive is broken or truncated"
- REPLACE "The restored qube may be incomplete while the restore says it succeeded." WITH "The restored qube may be incomplete."
- REPLACE "This affects compressed and uncompressed backups, for the volume of a qube and for the home directory of dom0." WITH "This affects compressed and uncompressed backups of qube volumes and dom0's home directory."
- REPLACE "The extraction worker logs the failed archive and goes on with the next one, but then exits 0. restore_do() only sees the worker's exit code, so it never learns about the failure." WITH "The extraction worker logs the failure, continues with the remaining archives and exits 0. restore_do() sees only that exit code."
- REPLACE "With this change the worker records the failure where it already logs it. It still processes the remaining archives, then exits 1." WITH "The worker now records the failure when logging it and exits 1 after processing the remaining archives."
- REPLACE "An archive counts as failed if tar exits non-zero, if tar is forcibly terminated (which only happens after a failure), or if the data import process exits non-zero." WITH "An archive counts as failed if tar or the data import process exits non-zero, or if tar is forcibly terminated (only after a failure)."
- REPLACE "One case is still only logged: a volume import that fails inside _handle_volume_data() while tar succeeds." WITH "A failed volume import in _handle_volume_data() is still only logged if tar succeeds."
- REPLACE "I think that needs a separate fix." WITH "I'd fix that separately."
- REPLACE "I tested on a Qubes OS 4.3.2 dom0 with RPMs built from 4.3.36 plus #520, with and without this fix." WITH "I tested RPMs built from 4.3.36 plus #520 with and without this fix on Qubes OS 4.3.2 dom0."
- REPLACE "Before and after: restore of a qube backup missing its second chunk (4.3.36 + #520)" WITH "Qube backup missing its second chunk (4.3.36 + #520)"

### Reader

1. `qvm-backup-restore` can report success after failing to extract part of a backup. The fix makes the command return an error once it has finished trying the remaining archives.

2. Anyone restoring a damaged or truncated backup can end up with an incomplete qube or dom0 home directory despite seeing `-> Done.` and getting exit status 0. Both compressed and uncompressed backups are affected.

3. The extraction worker remembers failures and exits 1 after processing the remaining archives. `restore_do()` then reports the error, and the command exits non-zero. A volume import failure in `_handle_volume_data()` can still go unreported to the caller if tar succeeds.

4. `restore_do()` only sees the worker's exit status. Returning failure at the end lets it report an incomplete restore without abandoning recoverable archives. Checking the import process separately catches failures that `cat` can miss when restoring an uncompressed dom0 home directory.

5. I'd check that a valid archive following a broken one still restores, that intact backups still exit 0, and that the tests cover the uncompressed dom0 home case. I'd also ask why the volume import failure needs a separate fix and whether it falls within #11402.

6. I would have skimmed:
   > An archive counts as failed if tar or the data import process exits non-zero, or if tar is forcibly terminated (only after a failure).

   > Written with AI assistance: AI models found the bug, wrote the fix, the tests and this description, and ran the tests on a Qubes OS 4.3.2 system and in the CI container, with no step checked by hand.

7. Yes. I'd want to see the before and after exit statuses, whether later archives were actually restored, and why the live test included #520.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-545-prose/round-1/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "exit with an error" WITH "exit nonzero"

### Reader

1. This fixes how backup restore reports extraction failures. A caller should be able to tell from the exit status that extraction failed.

2. The title implies that extraction can fail while the command reports success. Who encounters this and under what conditions are not stated.

3. Return a nonzero exit status when extraction fails.

4. Not stated.

5. Which extraction failures currently go unnoticed? Does the change still allow a partial restore where intended, and does a successful restore still exit zero?

6. None.

7. Yes. I'd want to see the exit status before and after a failed extraction and for a successful restore. The supplied text contains only the title.
