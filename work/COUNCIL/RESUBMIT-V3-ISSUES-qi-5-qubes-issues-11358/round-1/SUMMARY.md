# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358, round 1 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls the content of a backup can leave a qube restored from it with Admin API rights in dom0 that only the restore disposable should have." WITH "An attacker who controls a backup's contents can give a restored qube dom0 Admin API rights reserved for the restore disposable."
- REPLACE "The backup lists its qubes and their tags, and the `backup-restore-mgmt` tag selects the rules of 85-admin-backup-restore.policy, such as admin.vm.List for all qubes and admin.vm.Create.*." WITH "The backup lists each qube's tags. `backup-restore-mgmt` selects rules in 85-admin-backup-restore.policy, including admin.vm.List for all qubes and admin.vm.Create.*."
- REPLACE "This needs a restore with `qvm-backup-restore --paranoid-mode`, the mode meant for untrusted backups, which is off by default." WITH "This requires `qvm-backup-restore --paranoid-mode`, intended for untrusted backups and off by default."
- REPLACE "I reproduced it on bare-metal Qubes OS 4.3.2 with the stock client: the restored qube kept the tag and listed all qubes with admin.vm.List." WITH "On bare-metal Qubes OS 4.3.2 with the stock client, the restored qube kept the tag and listed all qubes with admin.vm.List."
- REPLACE "On a test system, in dom0. `work` is any qube, and `store` is a qube that holds the backup file." WITH "Run in dom0 on a test system. `work` is any qube; `store` holds the backup."
- REPLACE "At the end, `finalize_tags()` removes only the backup-restore-in-progress tag." WITH "`finalize_tags()` removes only backup-restore-in-progress."
- REPLACE "With it built into the 4.3.36 client, the same restore leaves no `backup-restore-mgmt`, and admin.vm.List from the restored qube gets `Request refused`." WITH "With this fix in client 4.3.36, the same restore leaves no `backup-restore-mgmt`, and the restored qube gets `Request refused` from admin.vm.List."
- REPLACE "I didn't test this." WITH "Untested."
- REPLACE "Decisive lines (stock 4.3.36; the qube name in the log is replaced by restored-qube)" WITH "Stock 4.3.36 (qube name replaced by restored-qube)"

### Reader

1. A backup can give a restored qube privileges reserved for the disposable that handles paranoid restores. The restored qube retains a privileged tag and can list every qube through dom0’s Admin API.

2. Users who restore an untrusted backup with `--paranoid-mode` can end up with a qube that has unintended administrative privileges. Listing all qubes was demonstrated. Other effects were not.

3. The client fix removes the privileged tag when the restore ends. The core-admin fix restricts setting and removing all `backup-restore-*` tags to dom0.

4. The client fix cleans up the tag that currently survives restoration. The core-admin fix prevents the restore disposable from assigning it in the first place. The text doesn't explain whether both fixes are necessary.

5. I'd check whether the client fix leaves a window for unintended access during restoration or after an interrupted restore. I'd also check that the core-admin restriction preserves normal paranoid restores, both independently and with the client fix installed. The proof link is still a placeholder.

6. I skimmed these sentences:
   - “The backup lists each qube's tags.”
   - “The policy allows this on every qube tagged `backup-restore-in-progress`, and the Admin API extension protects only created-by-*, guivm-*, audiovm-* and relayvm-* tags.”
   - “Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Stock 4.3.36 (qube name replaced by restored-qube)” to confirm that the successful API request came from the restored qube. I'd also want the corresponding results for each fix.
