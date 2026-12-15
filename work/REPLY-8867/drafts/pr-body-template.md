Backing up dom0 fails when any file in dom0's home is immutable (`chattr +i`), and every backup that includes dom0 changes the owner of root-owned files in that home. Both come from the `sudo chown -R <user> <home>` that `Backup` runs first, even when the backup tool only asks for the summary (`admin.backup.Info`). chown fails on an immutable file even when its owner is already right. qubesd doesn't catch that `CalledProcessError`, so the client gets an empty reply and the Qubes Backup wizard shows "Failed to get backup summary: insufficient permissions". `chown -R` also keeps going after the error, so even a failed backup has already changed the owner of every other root-owned file.

The chown came in for QubesOS/qubes-issues#492 in 2012, when `qvm-backup` ran as the dom0 user and its tar couldn't read root-owned files such as a `.bash_history` left by `sudo bash`. Now qubesd runs that tar as root, and restore already gives the restored files to the user: a restore run as the user can't create root-owned files, and qubesadmin runs `chown -R` on `home-restore-*` afterwards. This PR removes the chown, so a backup no longer changes anything in dom0's home. Root-owned files keep their owner there and in the archive, and their restored copies still belong to the user. If you'd rather keep user-owned entries in the archive, `tar --owner` on the dom0-home tar would do it without touching the files; I left it out because restore already sets the owner.

The new integration tests `test_102_backup_dom0_root_owned_file` and `test_103_backup_dom0_immutable_file` back up dom0 and restore its home, then check that the original file is unchanged and the restored copy belongs to the user. In `test_613`, `admin.backup.Info` is now expected not to call `check_call`. The commit cherry-picks cleanly onto `release4.3`.

TESTED_PARAGRAPH

| With dom0 selected | 4.3.53 | With this PR |
|---|---|---|
| Immutable file in home: backup summary in the wizard | "Failed to get backup summary: insufficient permissions" | summary shown |
| Immutable file in home: `qvm-backup ... dom0` | exit 1, "Got empty response from qubesd" | exit 0, and `qvm-backup-restore` exit 0 |
| Root-owned files in home after the backup | changed to `user:root`, also when the backup failed | unchanged |
| Restored copies in `home-restore-*` | owned by `user` | owned by `user` |
| `test_102` / `test_103` | fail / error | pass |

SCREENSHOTS

TRACES

<details><summary>Unit tests and lint</summary>

Fedora container with the packages of the repo's CI jobs. The runs used an earlier commit with the same tree as this PR's commit (only the message changed): the new tests with `qubes/backup.py` from `main`, with this change, and with the `backup.py` hunk reverted.

```
UNIT_TRACE
```

</details>

Not tested: real hardware (the lab is nested, and nothing here depends on timing), a backup to a qube with dom0 included (the changed code runs before the destination is used), the Qubes Manager restore wizard (it uses the same `_handle_dom0()` as `qvm-backup-restore`), Qubes OS 4.2, and openQA itself. The new integration tests ran in the lab's dom0 the way openQA runs them.

Fixes QubesOS/qubes-issues#8867

Written with AI assistance.
