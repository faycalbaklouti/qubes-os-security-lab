1. A malicious backup can give a restored qube privileges intended only for the disposable that restores it. The report demonstrates that the restored qube can list every qube on the system.

2. Users who restore untrusted backups with `--paranoid-mode` can end up with a restored qube that retains the management tag. Its privileges persist until the next paranoid restore. The policy also grants qube creation rights, but the test demonstrated only listing.

3. The client fix removes the management tag when the restore finishes. The qubesd fix restricts setting and removing `backup-restore-*` tags to dom0.

4. The client currently removes only the progress tag. Removing the management tag closes that cleanup gap, while the qubesd restriction prevents the restore disposable from assigning reserved tags in the first place.

5. I'd check whether each fix works independently, whether failed or interrupted restores leave privileged tags behind, and whether legitimate paranoid restores still work with both fixes installed.

6. “The restored qube keeps `backup-restore-mgmt` and can list all qubes with `admin.vm.List`.”

   “Written with AI assistance: AI models found the bug, ran the restores on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Stock 4.3.36 (qube name replaced by restored-qube)” to check the observed tag and API response, then look at the linked fixes for the post-fix results.
