# Council RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 53 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "prints the error but still prints `-> Done.` and exits 0." WITH "prints the error, then `-> Done.`, and exits 0."
- REPLACE "The qube comes back without part of its data, for example with the default firewall rule instead of the rule in the backup, and a script that checks only the exit status misses it." WITH "The restored qube can lose data, such as its firewall rule. Scripts checking only the exit status miss the failure."
- REPLACE "Run in an empty directory in dom0, with a copy of" WITH "Run in an empty dom0 directory with"
- REPLACE "Write altered copies of the backup into `out/`. These steps use only `out/tar-error.bk`, whose" WITH "Create altered backups in `out/`. Use only `out/tar-error.bk`, whose"
- REPLACE "The restore reports the failure and exits with a non-zero code." WITH "The restore reports the failure and exits non-zero."
- REPLACE "The restore prints `qubesadmin.backup.extract: ERROR: unable to extract files for .../vm23/firewall.xml.000`, then `-> Done.`, and exits 0." WITH "The restore reports that it can't extract `firewall.xml.000`, prints `-> Done.` and exits 0."
- REPLACE "There is no workaround other than checking the restore output for `unable to extract files`." WITH "The only workaround is to check the restore output for `unable to extract files`."
- REPLACE "Script and full log of exactly these steps:" WITH "Script and full log:"

### Reader

1. `qvm-backup-restore` reports success even when tar fails to extract part of a backup. The example shows a restored qube with a default accept rule instead of its original drop rule.

2. Users can restore a qube with missing data or less restrictive firewall rules. Backup automation that checks the exit status treats the incomplete restore as successful.

3. QubesOS/qubes-core-admin-client#545 records failed archives, finishes processing the remaining archives, then reports the restore as failed.

4. The extraction worker currently logs tar errors but exits successfully, so the caller never raises an error. Recording failures lets the restore continue while preserving the failure for the caller. Why continuing is preferable to stopping immediately is not stated.

5. I'd check that a failed archive produces a non-zero exit even when subsequent archives succeed, that intact backups still restore normally, and that users can tell which qubes are incomplete.

6. I would have skimmed these sentences:
   - “It is the same on main.”
   - “Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Restore command and decisive output lines” to confirm that the extraction error, successful exit and changed firewall rule came from the same restore.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a single-line issue title for `QubesOS/qubes-issues` reporting a low-priority bug in `qvm-backup-restore`. It says `qvm-backup-restore` returns exit code `0` even when extracting a qube archive fails. No issue body, reproduction details, or proposed fix appears in the text.

2. What goes wrong today is that `qvm-backup-restore` exits `0` when a qube archive fails to extract. For whom: not stated.

3. Not stated.

4. Not stated.

5. Only a title is present here, and `QubesOS/qubes-issues` is an issue tracker rather than a code repository, so there is no body or patch to review or merge. Before triaging the issue or merging a fix in the relevant component repository, I would ask for the Qubes OS release, package versions, exact reproduction steps, and the command output showing the extraction failure alongside exit status `0`. I would also check which failure paths exit `0` (such as a corrupt archive, disk/I/O error, or one failing qube during a multi-qube restore), whether an error message is still printed, how callers handle partial-restore exit codes, and whether `[bug:low]` understates the impact for users or scripts relying on exit status `0` to confirm a restore succeeded.

6. None. The text is a single short title line, and every part of it is clear and useful for triage.

7. There is no "Testing and verification" section in this text because only the title line is shown. On GitHub, the title is concrete enough about a backup-restore failure mode that I would open the issue and any testing details inside it to see how the failure is reproduced and which restore paths are affected.
