# Council RESUBMIT-V3-core-admin-client-2-PR-543-prose, round 1 (prose, QubesOS/qubes-core-admin-client), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 36 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-543-prose/round-1/cut-body-r1.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls a backup can give a qube restored from it restore-only Admin API permissions in dom0, such as listing all qubes. This was shown on bare-metal Qubes OS 4.3.2: from a qube restored this way, `qrexec-client-vm dom0 admin.vm.List` listed all qubes." WITH "An attacker who controls a backup can give a restored qube restore-only Admin API permissions in dom0. On bare-metal Qubes OS 4.3.2, the restored qube listed all qubes."
- REPLACE "The backup lists the tags of its qubes in qubes.xml, and in a `--paranoid-mode` restore (opt-in, meant for untrusted backups) the restore disposable applies them to the restored qubes." WITH "In `--paranoid-mode` (opt-in for untrusted backups), the restore disposable applies tags from the backup's qubes.xml to restored qubes."
- REPLACE "A qube that gets backup-restore-mgmt this way keeps the permissions of 85-admin-backup-restore.policy, which the user never granted, until the next paranoid restore clears the tag." WITH "With backup-restore-mgmt, the qube keeps permissions the user never granted under 85-admin-backup-restore.policy until the next paranoid restore clears the tag."
- REPLACE "finalize_tags() runs in dom0 after the restore disposable exits. It now also removes backup-restore-mgmt and backup-restore-storage from the restored qubes." WITH "After the restore disposable exits, dom0 removes backup-restore-mgmt and backup-restore-storage from restored qubes."
- DELETE "It still reads each qube's tag list only once, so an ordinary restore makes the same Admin API calls as before."
- REPLACE "The cleanup has to happen in dom0. If the restore code filtered the tags instead, that would run inside the disposable, which paranoid mode treats as controlled by the backup." WITH "Filtering tags inside the disposable would be unsafe because paranoid mode treats it as controlled by the backup."
- REPLACE "Each time I restored a backup of two throwaway qubes with `qvm-backup-restore --paranoid-mode --auto-close`, and only one of them was tagged backup-restore-mgmt." WITH "Each run restored two throwaway qubes with `qvm-backup-restore --paranoid-mode --auto-close`. Only one had backup-restore-mgmt."
- REPLACE "I didn't test main (4.4) on hardware, because its packages don't install on R4.3, and I didn't test a restore with a modified restore disposable." WITH "I didn't test main (4.4) on hardware because its packages don't install on R4.3, or test a modified restore disposable."
- REPLACE "Without the fix, from the restored qube:" WITH "Without the fix:"

### Reader

1. A malicious backup can give a restored qube Admin API permissions intended only for the restore process. The fix makes dom0 remove the two restore tags once the restore disposable exits.

2. Users who restore an untrusted backup with `--paranoid-mode` can end up with a qube that can list all their qubes without their permission. That access persists until the next paranoid restore clears the tag.

3. Dom0 removes `backup-restore-mgmt` and `backup-restore-storage` from restored qubes after the restore disposable exits.

4. Paranoid mode assumes the backup can control the restore disposable, so dom0 cannot rely on the disposable to filter those tags.

5. Does cleanup also run after a failed or interrupted restore? Can a restored qube exercise those permissions before cleanup? Do both tags get removed without disturbing unrelated tags or legitimate restore operations?

6. I would skim the disclosure: “Written with AI assistance: AI models found the bug, wrote the fix, the test and this description, and ran the tests on a bare-metal Qubes OS 4.3.2 machine and in the CI container, with no step checked by hand.”

7. Yes. I’d want to see that the same restored qube loses access after the fix, that both tags are covered, and that an ordinary paranoid restore still succeeds.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-543-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Backup restoration leaves tags on qubes that are meant to exist only during restoration. The title classifies this as a low-priority security issue.

2. Restore-only tags persist on restored qubes. Who is affected and what security consequence follows are not stated.

3. Remove restore-only tags from restored qubes.

4. Not stated.

5. Which tags are removed, what permissions do they confer, and does the cleanup preserve legitimate tags from the backup? What happens if restoration fails partway through?

6. None.

7. Yes. I'd want to see the security impact of retaining those tags and confirmation that ordinary restores preserve legitimate tags. No testing section is visible in the supplied text.
