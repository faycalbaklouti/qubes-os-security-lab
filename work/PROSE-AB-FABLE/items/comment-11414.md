No. That sentence is my reading of paranoid mode, and I have no documentation for it. `85-admin-backup-restore.policy` lets the restore DisposableVM set any property on the qubes it restores. I singled out `default_dispvm` because it's the only property that gives a restored qube the private data of an existing disposable template outside the backup. The restored qube can start a disposable of that template without a prompt. If that's intended, I'll close this issue and QubesOS/qubes-core-admin#1033.

Written with AI assistance.
