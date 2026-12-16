Backing up dom0 fails if its home directory contains an immutable file. The reporter sets that flag to lock the desktop icon positions. `qvm-backup` prints "Got empty response from qubesd", and the Qubes Backup wizard shows "Failed to get backup summary: insufficient permissions". Even requesting a backup summary that includes dom0 transfers ownership of root-owned files in dom0 home to the dom0 user.

Before reading dom0 home, qubesd runs `sudo chown -R <user> <home>`, which fails on immutable files. qubesd reads dom0 home as root.

 The archive now preserves root ownership of files in dom0 home. `qvm-backup-restore` still gives the restored directory to the dom0 user, but someone who unpacks the archive by hand sees the real owners.

4.3 is also affected, and the fix cherry-picks cleanly onto `release4.3`.

[collapsed: Testing and verification]

[collapsed: Signed 4.3.53, immutable file in dom0 home]

[collapsed: 4.3.53 rebuilt with the change, same command]

Fixes QubesOS/qubes-issues#8867

Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on a Qubes OS 4.3.2 test system, with no check by hand.
