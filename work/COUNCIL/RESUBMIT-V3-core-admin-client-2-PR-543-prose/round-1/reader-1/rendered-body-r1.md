An attacker who controls a backup can give a restored qube restore-only Admin API permissions in dom0. On bare-metal Qubes OS 4.3.2, the restored qube listed all qubes. In `--paranoid-mode` (opt-in for untrusted backups), the restore disposable applies tags from the backup's qubes.xml to restored qubes. With backup-restore-mgmt, the qube keeps permissions the user never granted under 85-admin-backup-restore.policy until the next paranoid restore clears the tag.

After the restore disposable exits, dom0 removes backup-restore-mgmt and backup-restore-storage from restored qubes.  Filtering tags inside the disposable would be unsafe because paranoid mode treats it as controlled by the backup.

[collapsed: Testing and verification]

[collapsed: Before and after: admin.vm.List from the restored tagged qube]

Fixes QubesOS/qubes-issues#11358
Related to QubesOS/qubes-core-admin#1032

Written with AI assistance: AI models found the bug, wrote the fix, the test and this description, and ran the tests on a bare-metal Qubes OS 4.3.2 machine and in the CI container, with no step checked by hand.
