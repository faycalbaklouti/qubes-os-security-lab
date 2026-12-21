GNU tar omits inode flags like immutable, so restored copies lack them ([original and restored flags](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live/B-2-backup-immutable.log#L60-L97)). `_handle_dom0()` extracts the archive into a new directory and chowns only the copies. This PR removes the backup chown on the live dom0 home, where the file is immutable.

Written with AI assistance (code check and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
