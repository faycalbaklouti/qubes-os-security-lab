1. The smallest fix that removes the symptom is to delete the `sudo chown -R <user> <home>` call in `Backup.get_files_to_backup()` (`qubes/backup.py`, old lines 462-465 plus the blank line after them). The diff makes that change. It also changes the one unit assertion that expected the chown (`qubes/tests/api_admin.py:4328`) and adds two integration tests with one helper (`qubes/tests/integ/backup.py:598-640`). Nothing else is in it.

2. `Backup.get_files_to_backup()` (`qubes/backup.py:446-467` on the tree) owns the state. It is the only code that touches dom0 home before tar, and both `admin.backup.Info` and `admin.backup.Execute` reach it through the `Backup` constructor (`qubes/backup.py:399`). The ownership of the restored copy belongs to `_handle_dom0()` in the client (`qubesadmin/backup/restore.py:1939-1942`), which this diff doesn't touch. Places in the diff that compute or schedule the same thing:
   - `qubes/backup.py:462-466` (removed): the chown itself.
   - `qubes/tests/integ/backup.py:601-603`: the backup target setup copied from `test_100` (`:574-576`). It isn't the same state, just three repeated setup lines.
   - `qubes/tests/integ/backup.py:600, 605-607`: finds the `home-restore-*` directory that `_handle_dom0()` names. It is a test-side lookup only.
   - `qubes/tests/integ/backup.py:612-613` and `:627-628`: the dom0-user lookup, done the same way as `qubes/backup.py:449-450` and `test_101` (`:580-581`).
   
   No second place in non-test code does the chown's job.

3. These already exist and are used:
   - `create_local_file()` (`qubes/tests/__init__.py:1700`), with `mode="x"`.
   - `make_backup()` and `restore_backup()` of `BackupTestsMixin` (`integ/backup.py:202, 233`).
   - The `/var/tmp/test-backup` pattern of `test_100`.
   - The `grp`/`pwd` lookup of `test_101`.
   
   I searched with `git grep` for `chattr|lsattr|home-restore|test-backup|glob.glob` under `qubes/tests`. Only `storage_reflink.py:423,430` uses `chattr`, as an inline `cmd(...)` call, so there is no shared immutable-file helper to reuse. No fixture locates the `home-restore-*` directory. I also searched `check_call` in `qubes/backup.py` and `qubes/api/admin.py`: no other chown or ownership fix-up is left.

4. I'd delete nothing as blocking. Two lines are setup or guards that no arm of the run depends on:
   - `os.chmod(path, 0o600)` at `integ/backup.py:617`. No assertion depends on it. Backup and restore both run as root, and the stock run fails on the uid assertion at `:620` whatever the mode is. It is the same kind of line as the `os.chown()` removed in round 3.
   - The `lsattr` check at `integ/backup.py:635-637` checks a guard, not a behaviour. On stock the test errors before it reaches the check, and neither the old code nor the new code ever clears the flag, so no recorded arm can make it fail. Even the save-and-restore-flags design ben-grande suggested would pass it.
   
   The checks that test behaviour are `test_102`'s `st_uid == 0` (fails on stock, `1000 != 0`), `test_102`'s restored uid (the mutant run fails, `0 != 1000`), `test_103` reaching the content check (errors on stock), and `test_613:4328` (three arms recorded).

5. Beyond the bug:
   - Existing tests: one assertion in `test_613` changes from `assert_called_once()` to `assert_not_called()`. It pinned the bug's mechanism.
   - Public behaviour: a dom0 backup no longer changes owners in dom0 home, and the summary call no longer fails on an immutable file. One side effect: the archive now stores root-owned files with uid 0 instead of the user's uid. The current restore client chowns the restored directory anyway (`restore.py:1939`), but someone who extracts the archive by hand now sees the real owners.
   - No operator, default, option or API change.
   - Leftover not caused by this patch: the helper overrides `self.backupdir` after `setUp` created `$HOME/test-backup`, so that directory leaks, exactly as it already does in `test_100`.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/integ/backup.py:617` `os.chmod(path, 0o600)` | No assertion depends on it, because backup and restore run as root and the stock failure comes from the uid. Deleting it leaves `test_102` with the root-owned file and the same three assertions. Keep it only if the PR body says it models the #492 case (a root-only file).
- `qubes/tests/integ/backup.py:635-637` (comment, `lsattr`, `assertIn`) | No recorded arm can fail it: stock errors earlier, and no code path clears the flag. Deleting it leaves `test_103` as "the backup and restore of an immutable file succeed, with the right content", which is the regression for the report. Drop `subprocess.check_output` along with it, while `subprocess` stays imported for `chattr`. If it stays because of emanruse's "must not modify the data", say so in one line of the PR body.

CHOICE: n/a

VERDICT: ship
