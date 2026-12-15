BLOCKING: none

NON-BLOCKING:
- Removing the recursive `chown` at `qubes/backup.py:462-466` on the base fixes both the immutable-file failure and the ownership change. | Keep the deletion. It is the only production change.
- `Backup.get_files_to_backup()` owns source selection at `qubes/backup.py:447-469`. Both API calls reach it through `qubes/api/admin.py:2500,2530,2586`. The client owns restored ownership at `qubesadmin/backup/restore.py:1939-1942`. | No duplicate production computation, filtering or scheduling remains.
- I searched for `getgrnam`, `home-restore-`, `dom0-home`, `create_local_file`, `make_backup` and `restore_backup`. The new helper reuses `qubes/tests/integ/backup.py:202,233` and the destination setup at `:573-576`. Both tests reuse `qubes/tests/__init__.py:1700-1703`. | Keep the shared helper. The lookups at `qubes/tests/integ/backup.py:613-614,628-629` occur once per independent test.
- Keep both integration tests. On stock, `test_102` fails on the original owner and `test_103` fails during backup. Both pass with the fix. Disabling restore's own `chown` independently fails `test_102` on the restored owner, covering [Ben's request](https://github.com/QubesOS/qubes-issues/issues/8867#issuecomment-7672282903). | Delete no test or assertion. The existing `test_101` and refused arm of `test_613` exercise the destination guard. Neither new test merely exercises a guard.
- `qubes/tests/api_admin.py:4328` reverses the existing expectation that a permitted summary invokes `check_call`. The three unit runs fail, pass and fail as expected. | Keep the assertion. No operators, defaults, destination restrictions or restore behavior change beyond the reported bug.
- `qubes/tests/integ/backup.py:605-608` registers cleanup only after restore returns. A restore failure after directory creation can leave a copy behind. | Keep the existing tracker note. None of the supplied runs reproduced this, and deleting the cleanup would make successful runs leak too.

CHOICE: n/a

VERDICT: ship
