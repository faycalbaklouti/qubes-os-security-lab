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
