Agreed. When `--ignore-missing` can't replace a missing template because `default_template` isn't set either, the restore summary could say that instead of only "No matching template on the host or in the backup found!". `qvm-backup-restore` could also stop before restoring any of the selected qubes, as ben suggests. I can send a PR for that if you want.

Written with AI assistance.