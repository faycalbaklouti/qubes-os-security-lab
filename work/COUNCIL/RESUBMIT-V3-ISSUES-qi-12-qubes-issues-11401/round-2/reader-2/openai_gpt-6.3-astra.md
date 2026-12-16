1. A crafted backup header can make `qvm-backup-restore` spend minutes deciding that the backup is invalid. The title describes this delay as a denial of service.

2. Anyone attempting to restore such a backup waits minutes before the tool rejects it.

3. Not stated.

4. Not stated.

5. What causes the delay? Does it affect normal and paranoid restores? I’d check rejection times before and after the fix and confirm that valid backups still restore.

6. None. I read the entire title.

7. Yes. I’d want to see the measured delay and whether the fix preserves normal restores. No testing section was visible in the supplied text.
