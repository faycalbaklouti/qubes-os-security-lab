BLOCKING: none

NON-BLOCKING:
- The smallest fix is to remove the recursive `chown` from `Backup.get_files_to_backup()` at `qubes/backup.py:462-466` on the base. | The production diff does exactly that. Both `admin.backup.Info` and `admin.backup.Execute` construct the same `Backup` object.
- The integration tests repeat the dom0 account lookup at `qubes/tests/integ/backup.py:613-614,628-629` and the destination setup at `:602-604` from `:574-576`. | Keep the shared backup and restore helper at `:598-609`. Searching for `getgrnam`, `home-restore-`, `create_local_file`, `make_backup` and `restore_backup` found existing fixtures for file creation and backup operations, but no helper returning the restored home.
- `qubes/tests/api_admin.py:4328` checks the absence of a subprocess call rather than file ownership. | Keep it for the summary path. The existing refusal assertion at `:4321` covers the destination guard. Tests 102 and 103 exercise distinct observable failures: changed ownership and failed backup of an immutable file. Delete neither.
- `qubes/tests/integ/backup.py:609` assumes the account name matches the home directory basename. The archive uses `os.path.basename(home_dir)` at `qubes/backup.py:468`. | The tests cover the standard home directory layout. The helper also registers cleanup only after restore succeeds, as the plan notes.
- The archive now records the original owner of root-owned files. Restore ownership handling, destination checks, operators and defaults are unchanged. | The only existing test expectation reversed is the successful summary case in `test_613`. The reviewed tree is `131973b2732bdc59159f1c3815f2a73f4ae2d516`.

CHOICE: n/a

VERDICT: ship
