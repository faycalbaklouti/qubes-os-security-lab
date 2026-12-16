An attacker who modifies a Qubes 4 backup in storage or transit can alter files restored with the "Emergency backup recovery (v4)" page. They don't need the passphrase. The page says these backups are "encrypted and integrity-protected", and `qvm-backup-restore` uses a part only after `scrypt` has verified it. The manual steps don't wait for that check. I showed that a flipped bit in the last part of `private.img` reaches the complete restored image even though step 8 exits with status 0. `scrypt` prints an error. Only users of this manual procedure are affected. It's rarely used because it's meant for recovery without a Qubes system.

`scrypt` outputs decrypted data before checking the part at its end. Steps 6 and 8 pipe that output straight into `gzip` and `tar`. Both steps now decrypt each part to a temporary file created by `mktemp`. Like `qvm-backup-restore`, they extract the data only if `scrypt` succeeds. They remove the file afterwards. The temporary directory needs 100 MiB for one decrypted part.

[collapsed: Testing and verification]

[collapsed: Page as written: step 8 on a compressed backup with one bit of its last part flipped]

[collapsed: With this change: the same backup]

[collapsed: Normal use with this change: the three untouched backups]

[collapsed: All 56 modified runs, the summary lines]

Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on backups made by Qubes OS 4.3.2; no one checked the results by hand.
