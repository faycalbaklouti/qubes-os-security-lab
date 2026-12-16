1. A qube restored from an untrusted backup in paranoid mode can inherit privileges intended for the restore disposable. On Qubes OS 4.3.2, the restored qube could list every qube through the dom0 Admin API.

2. Users who restore attacker-controlled backups with `--paranoid-mode` can end up with a qube that retains the privileged `backup-restore-mgmt` tag until the next paranoid restore. Only the ability to list qubes was demonstrated.

3. The client fix removes the tag when the restore ends. The qubesd fix allows only dom0 to set or remove `backup-restore-*` tags.

4. The client currently removes only the in-progress tag. The two fixes address both the leftover privilege and the restore disposable's ability to assign reserved tags from backup contents.

5. Does restricting tag changes to dom0 preserve normal paranoid restores? Does cleanup also work after a failed or interrupted restore? I'd check the before and after results for both fixes, individually and together.

6. “The restored qube keeps the tag and can list all qubes.”

   “Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Stock 4.3.36 (qube name replaced by restored-qube)” to check the observed result, then look at the linked fix PRs for verification of the fixes.
