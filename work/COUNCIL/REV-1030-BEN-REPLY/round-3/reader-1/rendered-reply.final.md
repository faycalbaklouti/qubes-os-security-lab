GNU tar doesn't save inode flags, so restored copies aren't immutable ([original and restored flags](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live/B-2-backup-immutable.log#L60-L97)). `_handle_dom0()` extracts the archive into a new directory and chowns only those copies. Backup chowns the live dom0 home, including the immutable original.

Written with AI assistance (code check and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
