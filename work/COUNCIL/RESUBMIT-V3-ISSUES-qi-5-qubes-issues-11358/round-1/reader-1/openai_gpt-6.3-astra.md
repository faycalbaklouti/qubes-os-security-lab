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
