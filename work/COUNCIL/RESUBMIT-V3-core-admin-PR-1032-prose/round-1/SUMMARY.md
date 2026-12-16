# Council RESUBMIT-V3-core-admin-PR-1032-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 39 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1032-prose/round-1/cut-body-round1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On Qubes OS 4.3.2 with the signed 4.3.55-1, I showed this: after the restore the qube carried the tag, listed every qube of the system and created a new qube." WITH "On Qubes OS 4.3.2 with the signed 4.3.55-1, I showed that the restored qube kept the tag, listed all qubes and created a new one."
- REPLACE "The backup was made from a qube that already had the tag, so the unmodified restore code set it." WITH "The source qube already had the tag, so the unmodified restore code set it."
- REPLACE "The restore disposable parses the untrusted backup and sets the backup's tags on the qubes it restores. Nothing stops it from setting the restore tags as well." WITH "The restore disposable parses the untrusted backup and applies its tags to restored qubes, including the restore tags themselves."
- REPLACE "With this change, `backup-restore-` joins `created-by-`, `guivm-`, `audiovm-` and `relayvm-` as tag prefixes that only dom0 may set or remove through the Admin API." WITH "Only dom0 may now set or remove `backup-restore-` tags through the Admin API, as with the four existing protected prefixes."
- REPLACE "dom0 can still set and remove these tags, and qubesd still adds `backup-restore-in-progress` itself." WITH "qubesd still adds `backup-restore-in-progress` itself."
- REPLACE "With the current client, a paranoid restore of a backup that carries such a tag now stops at that tag" WITH "With the current client, a paranoid restore now stops at the first such tag"
- REPLACE "The client's restore code already skips the four prefixes protected today and has to skip this one too, but that client change is not part of this PR." WITH "The client already skips the four protected prefixes and must skip this one too in a separate change."
- REPLACE "For a crafted backup, a restore that stops is the safe result." WITH "Stopping is safe for a crafted backup."
- REPLACE "#1010 as posted must not be merged unchanged together with this change, because it would stop qubesd from adding `backup-restore-in-progress` to the qubes a paranoid restore creates." WITH "Don't merge #1010 unchanged alongside this fix: it would prevent qubesd from adding `backup-restore-in-progress` to qubes created by a paranoid restore."
- REPLACE "The first commit is the fix, and the second adds the new prefix to the existing protected-tags test." WITH "The first commit fixes the bug; the second adds the prefix to the protected-tags test."
- REPLACE "I ran this on a nested Qubes OS 4.3.2 test system, not on real hardware, in three runs:" WITH "I tested three times on nested Qubes OS 4.3.2, not real hardware:"
- REPLACE "With the signed package, the paranoid restore of the tagged backup exited 0 and left `backup-restore-mgmt` on the restored qube. With the change, it stopped at that tag with exit 1 and the qube had no such tag." WITH "The paranoid restore of the tagged backup exited 0 with the signed package, leaving `backup-restore-mgmt` on the restored qube. With the fix, it stopped at that tag (exit 1), leaving the qube without it."

### Reader

1. A backup restored in paranoid mode can give a restored qube the administrative privileges intended for the restore disposable. The fix reserves the `backup-restore-` tag prefix for dom0, but the current restore client will abort when it encounters one of those tags.

2. Users who restore an untrusted backup in paranoid mode can end up with a qube that can list all their qubes and create new ones. The default policy grants those rights based on a tag the backup controls.

3. qubesd rejects Admin API requests from non-dom0 callers to add or remove tags starting with `backup-restore-`, even if policy permits the request. qubesd can still add `backup-restore-in-progress` itself.

4. The restore disposable handles untrusted data, so it shouldn't be able to assign tags that confer administrative privileges. The change follows the existing protection for four other tag prefixes.

5. I'd check whether the companion client change is ready and whether legitimate backups can contain these tags. What state does an aborted restore leave behind, and can the user safely retry it? I'd also check how this interacts with #1010 before merging either PR.

6. I skimmed or would have skipped these sentences:
   - “On Qubes OS 4.3.2 with the signed 4.3.55-1, I showed that the restored qube kept the tag, listed all qubes and created a new one.”
   - “The restore disposable parses the untrusted backup and applies its tags to restored qubes, including the restore tags themselves.”
   - “The first commit fixes the bug; the second adds the prefix to the protected-tags test.”

7. Yes. I'd want to see that the restored qube actually loses the administrative rights, that an ordinary paranoid restore still completes, and what happens to the partially restored qube when the client aborts.
