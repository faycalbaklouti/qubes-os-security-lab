1. The manual Qubes 4 emergency recovery instructions can restore tampered data even when `scrypt` detects the tampering. The change makes the instructions wait for each part to pass verification before extracting it.

2. People recovering backups without a Qubes system can end up with altered files if someone modified the backup in storage or transit. The attacker doesn't need the passphrase. Step 8 can report success despite the integrity failure. `qvm-backup-restore` is unaffected.

3. Steps 6 and 8 now decrypt each part into a temporary file, extract it only if `scrypt` succeeds, then remove the file. This requires 100 MiB of temporary space.

4. `scrypt` outputs plaintext before it finishes checking integrity. The temporary file keeps `gzip` and `tar` from consuming that plaintext before verification succeeds.

5. I'd check that both steps stop on a failed part, that the overall command returns a failure status, and that temporary files are removed on failure or interruption. I'd also check whether the instructions tell readers what to do with partially restored files.

6. “It's rarely used because it's for recovery without a Qubes system.”

   “Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2 backups, with nothing checked by hand.”

7. Yes. I'd want to see whether the revised commands actually prevent extraction of the damaged part, how they report failure, and which backup formats the normal recovery tests covered.
