# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`qvm-backup-restore --verify-only` reports success on a backup that lacks a qube's private volume, as long as another file of that qube is still in it. You get no warning that the backup is incomplete." WITH "`qvm-backup-restore --verify-only` reports success without warning if a qube's private volume is missing but another file from that qube remains in the backup."
- REPLACE "Create a qube with a firewall rule. The rule gives the qube's backup a second file." WITH "Create a qube with a firewall rule so its backup contains a second file."
- REPLACE "Copy the backup without the private volume. `tar --delete` doesn't work on the concatenated tar streams that qvm-backup writes, so use this script:" WITH "Copy the backup without the private volume. Use this script because `tar --delete` doesn't work on qvm-backup's concatenated tar streams:"
- REPLACE "In verify-only mode, the restore loop skips each qube before it registers handlers for its volumes. Nothing then compares the files it saw with the volumes listed in qubes.xml:" WITH "In verify-only mode, the restore loop skips each qube before registering its volume handlers, so no check compares the archived files with the volumes in qubes.xml:"
- REPLACE "Current main still has the same check." WITH "The same check remains on `main`."
- REPLACE "If a qube has no other file in the backup, verification already fails. Dropping its private volume then removes the qube's whole directory from the archive." WITH "If the private volume is the qube's only file, removing it also removes the qube's directory, so verification fails."
- REPLACE "Workaround: list the backup with `tar -tif <backup>` and check that each qube's `private.img.*.enc` entries are there." WITH "Workaround: run `tar -tif <backup>` and check for each qube's `private.img.*.enc` entries."
- REPLACE "I ran the steps on 14 Dec 2026 on a Qubes OS 4.3.2 test install. Full log: [proof page](PROOF_URL)." WITH "Full log: [Qubes OS 4.3.2 test run, 14 Dec 2026](PROOF_URL)."

### Reader

1. Backup verification can report success even when a qube's private volume is missing. A remaining file, such as the firewall configuration, is enough for verification to miss the loss.

2. Qubes OS 4.3 users who rely on `qvm-backup-restore --verify-only` can mistake an incomplete backup for a usable one. The command prints `Done.` and exits with status 0.

3. The linked fix checks that verification encountered every expected volume in a format-4 backup.

4. Verification currently skips the code that registers volume handlers. Checking the archived volumes against `qubes.xml` catches missing volumes even when the qube's directory still exists.

5. I'd check that the fix rejects the incomplete backup, identifies the missing volume, and still accepts complete backups and qubes with legitimately excluded volumes. Does it also work when verifying only selected qubes?

6. I skimmed these sentences:
   - “This is the verify-only case of #3498.”
   - “To clean up, run `qvm-remove -f backup-test` and delete the files.”
   - “The same check remains on `main`.”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section here. I'd open “Decisive lines of the 14 Dec run” to confirm that the private volume was absent and verification still returned success.
