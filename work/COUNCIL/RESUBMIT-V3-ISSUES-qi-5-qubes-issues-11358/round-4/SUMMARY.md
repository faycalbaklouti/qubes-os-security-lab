# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 21 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358/round-4/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This requires `qvm-backup-restore --paranoid-mode`, an opt-in mode for untrusted backups." WITH "This requires the opt-in `qvm-backup-restore --paranoid-mode` for untrusted backups."
- REPLACE "The restored qube has no `backup-restore-mgmt` tag. Its `admin.vm.List` call gets `Request refused`." WITH "The restored qube has no `backup-restore-mgmt` tag and gets `Request refused` from `admin.vm.List`."
- REPLACE "The restored qube keeps `backup-restore-mgmt` and can list all qubes with `admin.vm.List`." WITH "The restored qube keeps the tag and can list all qubes."
- REPLACE "Cause: the backup lists each qube's tags, and the restore disposable sets them through `admin.vm.tag.Set`." WITH "The restore disposable applies each qube's tags from the backup through `admin.vm.tag.Set`."

### Reader

1. A qube restored from an untrusted backup in paranoid mode can inherit privileges intended for the restore disposable. On Qubes OS 4.3.2, the restored qube could list every qube through the dom0 Admin API.

2. Users who restore attacker-controlled backups with `--paranoid-mode` can end up with a qube that retains the privileged `backup-restore-mgmt` tag until the next paranoid restore. Only the ability to list qubes was demonstrated.

3. The client fix removes the tag when the restore ends. The qubesd fix allows only dom0 to set or remove `backup-restore-*` tags.

4. The client currently removes only the in-progress tag. The two fixes address both the leftover privilege and the restore disposable's ability to assign reserved tags from backup contents.

5. Does restricting tag changes to dom0 preserve normal paranoid restores? Does cleanup also work after a failed or interrupted restore? I'd check the before and after results for both fixes, individually and together.

6. “The restored qube keeps the tag and can list all qubes.”

   “Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Stock 4.3.36 (qube name replaced by restored-qube)” to check the observed result, then look at the linked fix PRs for verification of the fixes.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports a security issue in paranoid backup restore. A restored qube can retain the `backup-restore-mgmt` tag.

2. Users restoring backups in paranoid mode can end up with a restored qube that still has the management tag. The security consequences are not stated.

3. Not stated.

4. Not stated.

5. Under what conditions does the tag survive, what permissions does it grant, and does the proposed fix preserve normal restore behavior?

6. None.

7. Yes. I'd want to see the tag on the restored qube before the fix and confirm it's absent afterward. No testing section is visible here.
