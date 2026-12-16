1. The manual recovery instructions for Qubes 4 backups can restore tampered files even when `scrypt` detects the tampering. The change makes the instructions wait for each backup part to pass its integrity check before extracting it.

2. Anyone following the emergency recovery procedure can end up with altered files if someone modifies the backup in storage or transit. The attacker doesn't need the passphrase. Step 8 can report success despite the integrity error. Users of `qvm-backup-restore` aren't affected.

3. Steps 6 and 8 decrypt each part into a temporary file, extract it only if `scrypt` succeeds, then remove the file. This requires 100 MiB of temporary space.

4. `scrypt` releases decrypted data before it finishes checking integrity. Buffering each part lets the instructions enforce the same check as `qvm-backup-restore` without storing the entire decrypted backup.

5. I'd check that both steps stop on a failed integrity check, return a failure status, and remove the temporary file on failure or interruption. I'd also check that 100 MiB covers every supported backup part size.

6. I would have skimmed these sentences:

   > It's rarely used because it's meant for recovery without a Qubes system.

   > Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on backups made by Qubes OS 4.3.2; no one checked the results by hand.

7. Yes. I'd want to see whether the tests cover both steps, compressed and uncompressed backups, and whether a failed check prevents extraction rather than merely changing the exit status.
