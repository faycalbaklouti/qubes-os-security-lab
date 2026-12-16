# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 24 s |
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 26 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A paranoid backup restore can leave the `backup-restore-mgmt` tag on a restored qube. The title classifies this as a low-priority security issue.

2. The tag can remain on a restored qube after a paranoid restore. Who is affected and what security consequence follows are not stated.

3. Not stated.

4. Not stated.

5. What permissions does the tag grant, and under what conditions does it persist? Does the fix remove it without disrupting legitimate restore operations?

6. None.

7. No. There is no visible “Testing and verification” section to open.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This requires `qvm-backup-restore --paranoid-mode`, intended for untrusted backups and off by default." WITH "This requires `qvm-backup-restore --paranoid-mode`, an opt-in mode for untrusted backups."
- REPLACE "The restored qube keeps `backup-restore-mgmt`, and `admin.vm.List` from it lists every qube." WITH "The restored qube keeps `backup-restore-mgmt` and can list all qubes with `admin.vm.List`."
- REPLACE "The `backup-restore-mgmt` tag selects rules in `85-admin-backup-restore.policy`. They include `admin.vm.List` for all qubes and `admin.vm.Create.*`." WITH "`85-admin-backup-restore.policy` grants qubes tagged `backup-restore-mgmt` both `admin.vm.List` for all qubes and `admin.vm.Create.*`."
- REPLACE "Fix in the client:" WITH "Client fix:"
- REPLACE "Fix in qubesd:" WITH "qubesd fix:"

### Reader

1. A malicious backup can give a restored qube privileges intended only for the disposable that restores it. The report demonstrates that the restored qube can list every qube on the system.

2. Users who restore untrusted backups with `--paranoid-mode` can end up with a restored qube that retains the management tag. Its privileges persist until the next paranoid restore. The policy also grants qube creation rights, but the test demonstrated only listing.

3. The client fix removes the management tag when the restore finishes. The qubesd fix restricts setting and removing `backup-restore-*` tags to dom0.

4. The client currently removes only the progress tag. Removing the management tag closes that cleanup gap, while the qubesd restriction prevents the restore disposable from assigning reserved tags in the first place.

5. I'd check whether each fix works independently, whether failed or interrupted restores leave privileged tags behind, and whether legitimate paranoid restores still work with both fixes installed.

6. “The restored qube keeps `backup-restore-mgmt` and can list all qubes with `admin.vm.List`.”

   “Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Stock 4.3.36 (qube name replaced by restored-qube)” to check the observed tag and API response, then look at the linked fixes for the post-fix results.
