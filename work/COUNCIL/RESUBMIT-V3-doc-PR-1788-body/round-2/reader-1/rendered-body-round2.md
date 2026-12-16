An attacker who can modify a Qubes 4 backup in storage or transit can alter files restored with the "Emergency backup recovery (v4)" page. They don't need the passphrase. The page says these backups are "encrypted and integrity-protected", and `qvm-backup-restore` uses a part only after `scrypt` has verified it.  I showed that a flipped bit in the last part of `private.img` reaches the full restored image. `scrypt` reports an error, but step 8 exits with status 0. Only this manual procedure is affected. It's rarely used because it's for recovery without a Qubes system.

`scrypt` outputs decrypted data before checking the part at its end. Steps 6 and 8 pipe that output straight into `gzip` and `tar`. Both steps now decrypt each part to a temporary file created by `mktemp`. They extract the data only if `scrypt` succeeds. They remove the file afterwards. The temporary directory needs 100 MiB for one decrypted part.

[collapsed: Testing and verification]

[collapsed: Page as written: step 8 on a compressed backup with one bit of its last part flipped]

[collapsed: With this change: the same backup]

[collapsed: Normal use with this change: the three untouched backups]

[collapsed: Summary of all 56 modified runs]

Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2 backups, with nothing checked by hand.
