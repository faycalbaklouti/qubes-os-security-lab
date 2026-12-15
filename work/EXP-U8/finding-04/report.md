# EXP-U8-04: `qubes-core-admin-client` `ExtractWorker3.cleanup_tar2` ignores `import_process` exit code and `_handle_volume_data` swallows storage errors

During backup restore, `ExtractWorker3.cleanup_tar2` (`qubesadmin/backup/restore.py:525-551`) joins `self.import_process` without checking `self.import_process.exitcode`, and `BackupRestore._handle_volume_data` (`restore.py:1955-1967`) logs and swallows volume import exceptions. As a result, an untrusted BackupVM or storage server that truncates trailing chunks of an uncompressed multi-chunk `dom0-home` backup (without knowing the passphrase), or any storage-pool failure during `volume.import_data`, still causes `qvm-backup-restore` to report success and exit `0` (both on stock `4.3.36` and with PR `#545` applied).

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `QubesOS/qubes-core-admin-client` `4.3.36` / `main` (`qubesadmin/backup/restore.py:525-551, 1955-1967`) |
| Configuration | Default shipped `qubes-core-admin-client-4.3.36-1.fc41` (and still present on top of `#11383`/`#11402` PR `#545`) |
| Attacker | Compromised BackupVM or external backup storage deleting `.001.enc`..`.NNN.enc` chunks without knowing the passphrase |
| Boundary & Impact | Untrusted BackupVM -> `dom0` silent truncation / incomplete volume restore reported as exit `0` |
| Evidence Tier | Executed against real `BackupRestore` + `ExtractWorker3` + real `scrypt` + upstream `qubesadmin/tests/backup` test suite |

## Technical Root Causes

1. **Multi-chunk `dom0-home` truncation bypasses `scrypt` and PR `#545` (`restore.py:525-551, 685-688`):**
   Each 100 MiB backup chunk is encrypted as an independent `scrypt` file with no total-chunk count or final-chunk flag in `backup-header` or `qubes.xml`. When `dom0-home/user.001.enc` is deleted from an uncompressed backup, `dom0-home/user.000.enc` passes `scrypt dec` and registers `"dom0-home/user"` in PR `#545`'s `seen_archives`. `ExtractWorker3` runs `tar2_process = ['cat']` piped into `import_process` (`_handle_dom0` -> `tar -x`). At EOF, `cat` exits `0` while `import_process` raises `QubesException("Inner tar error for dom0-home")` (`exitcode = 1`). `cleanup_tar2` calls `self.import_process.join()`, checks only `self.tar2_process.returncode != 0` (`0`), and exits `0`.

2. **Volume import exceptions swallowed (`restore.py:1955-1967`):**
   `_handle_volume_data` catches `Exception`, logs an error, and returns normally (`import_process.exitcode = 0`), leaving failed volume restores unreported in `ExtractWorker3`'s exit status.

## Maintainer-View Fix

Check `self.import_process.exitcode != 0` in `cleanup_tar2` (recording failed archives in `self.failed_files` and resetting `self.import_process = None`), and re-raise exceptions in `_handle_volume_data` after logging.

## Verification Output

### Pre-fix
```text
$ python3 test_f04.py qubes-core-admin-client
[FAIL] T1_truncated_multichunk_dom0_home_detected: restore_do() exited 0 silently on truncated dom0-home!
[FAIL] T2_volume_import_failure_detected: restore_do() exited 0 silently when volume.import_data failed!
[PASS] T3_regression_full_2chunk_restore: both dom0-home (2 chunks) and VM volume restored intact
TOTAL_FAILURES=2
tar: Unexpected EOF in archive
tar: Unexpected EOF in archive
tar: Error is not recoverable: exiting now
Process Process-2:1:
Traceback (most recent call last):
  File "/usr/lib/python3.12/multiprocessing/process.py", line 314, in _bootstrap
    self.run()
  File "/usr/lib/python3.12/multiprocessing/process.py", line 108, in run
    self._target(*self._args, **self._kwargs)
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 601, in _data_import_wrapper
    return data_func(tar2_process.stdout, **data_func_kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 1938, in _handle_dom0
    raise QubesException("Inner tar error for dom0-home")
qubesadmin.exc.QubesException: Inner tar error for dom0-home
Failed to restore volume private (size 4096) of VM app-vm1: Storage pool thin-pool out of space during import
EXIT_CODE=1
```

### Post-fix + upstream backup unit tests
```text
$ python3 test_f04.py qubes-core-admin-client
[PASS] T1_truncated_multichunk_dom0_home_detected: raised Error extracting data, restored qubes may be incomplete: unable to extract the qubes backup. Check extracting process errors.
[PASS] T2_volume_import_failure_detected: raised Error extracting data, restored qubes may be incomplete: unable to extract the qubes backup. Check extracting process errors.
[PASS] T3_regression_full_2chunk_restore: both dom0-home (2 chunks) and VM volume restored intact
TOTAL_FAILURES=0
tar: Unexpected EOF in archive
tar: Unexpected EOF in archive
tar: Error is not recoverable: exiting now
Process Process-2:1:
Traceback (most recent call last):
  File "/usr/lib/python3.12/multiprocessing/process.py", line 314, in _bootstrap
    self.run()
  File "/usr/lib/python3.12/multiprocessing/process.py", line 108, in run
    self._target(*self._args, **self._kwargs)
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 616, in _data_import_wrapper
    return data_func(tar2_process.stdout, **data_func_kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 1954, in _handle_dom0
    raise QubesException("Inner tar error for dom0-home")
qubesadmin.exc.QubesException: Inner tar error for dom0-home
ERROR: unable to extract files for /tmp/tmplbxwkzft/tmp1/tmpz0uijrjy/dom0-home/testuser.000 (tar=0, import_failed=True), tar output:
  
ERROR
Traceback (most recent call last):
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 478, in run
    raise QubesException('Failed to extract: {}'.format(', '.join(
qubesadmin.exc.QubesException: Failed to extract: /tmp/tmplbxwkzft/tmp1/tmpz0uijrjy/dom0-home/testuser.000
Process ExtractWorker3-2:
Traceback (most recent call last):
  File "/usr/lib/python3.12/multiprocessing/process.py", line 314, in _bootstrap
    self.run()
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 478, in run
    raise QubesException('Failed to extract: {}'.format(', '.join(
qubesadmin.exc.QubesException: Failed to extract: /tmp/tmplbxwkzft/tmp1/tmpz0uijrjy/dom0-home/testuser.000
Failed to restore volume private (size 4096) of VM app-vm1: Storage pool thin-pool out of space during import
Process Process-4:1:
Traceback (most recent call last):
  File "/usr/lib/python3.12/multiprocessing/process.py", line 314, in _bootstrap
    self.run()
  File "/usr/lib/python3.12/multiprocessing/process.py", line 108, in run
    self._target(*self._args, **self._kwargs)
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 616, in _data_import_wrapper
    return data_func(tar2_process.stdout, **data_func_kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 1979, in _handle_volume_data
    volume.import_data_with_size(stream, file_size)
  File "/srv/qubes-lab/runs/EXP-U8/out/finding-04/poc/test_f04.py", line 52, in import_data_with_size
    self.import_data(stream)
  File "/srv/qubes-lab/runs/EXP-U8/out/finding-04/poc/test_f04.py", line 48, in import_data
    raise QubesException("Storage pool thin-pool out of space during import")
qubesadmin.exc.QubesException: Storage pool thin-pool out of space during import
ERROR: unable to extract files for /tmp/tmplbxwkzft/tmp2/tmp61udj7mx/vm1/private.img.000 (tar=0, import_failed=True), tar output:
  
ERROR
Traceback (most recent call last):
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 478, in run
    raise QubesException('Failed to extract: {}'.format(', '.join(
qubesadmin.exc.QubesException: Failed to extract: /tmp/tmplbxwkzft/tmp2/tmp61udj7mx/vm1/private.img.000
Process ExtractWorker3-4:
Traceback (most recent call last):
  File "/usr/lib/python3.12/multiprocessing/process.py", line 314, in _bootstrap
    self.run()
  File "/srv/qubes-lab/runs/EXP-U8/work/f04_build/qubesadmin/backup/restore.py", line 478, in run
    raise QubesException('Failed to extract: {}'.format(', '.join(
qubesadmin.exc.QubesException: Failed to extract: /tmp/tmplbxwkzft/tmp2/tmp61udj7mx/vm1/private.img.000
EXIT_CODE=0

$ pytest -q qubesadmin/tests/backup
Namespace(verbose=1, quiet=0, force_root=False, verify_only=False, skip_broken=False, ignore_missing=False, skip_conflicting=False, rename_conflicting=False, exclude=['vm1', 'vm2'], dom0_home=True, ignore_username_mismatch=False, ignore_size_limit=False, compression=None, appvm=None, pool=None, pass_file=None, auto_close=False, location_is_service=False, paranoid_mode=False, backup_location='/backup/location', vms=[], app=<qubesadmin.app.QubesRemote object at 0x7ee7eb9fff50>)
Namespace(verbose=1, quiet=0, force_root=False, verify_only=False, skip_broken=False, ignore_missing=False, skip_conflicting=False, rename_conflicting=False, exclude=[], dom0_home=True, ignore_username_mismatch=False, ignore_size_limit=False, compression=None, appvm=None, pool=None, pass_file='/tmp/some/file', auto_close=False, location_is_service=False, paranoid_mode=False, backup_location='/backup/location', vms=[], app=<qubesadmin.app.QubesRemote object at 0x7ee7eb9ff800>)
Namespace(verbose=1, quiet=0, force_root=False, verify_only=False, skip_broken=False, ignore_missing=False, skip_conflicting=False, rename_conflicting=False, exclude=[], dom0_home=True, ignore_username_mismatch=False, ignore_size_limit=False, compression=None, appvm=None, pool=None, pass_file=None, auto_close=True, location_is_service=False, paranoid_mode=False, backup_location='/backup/location', vms=[], app=<qubesadmin.app.QubesRemote object at 0x7ee7eb9ff3b0>)
..ssssssssssssssssssss..........2026-12-12 15:58:26,714 [MainProcess dispvm.finalize_tags:261] qubesadmin.backup.dispvm: Restored domain restored2 was not tagged with restored-from-backup-* tag
...2026-12-12 15:58:26,715 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:26,715 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
2026-12-12 15:58:26,716 [MainProcess dispvm.run:314] app: When operation completes, close its window manually.
.2026-12-12 15:58:26,716 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:26,716 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
2026-12-12 15:58:26,717 [MainProcess dispvm.run:314] app: When operation completes, close its window manually.
.2026-12-12 15:58:26,717 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:26,717 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
2026-12-12 15:58:26,717 [MainProcess dispvm.run:314] app: When operation completes, close its window manually.
.2026-12-12 15:58:26,718 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:26,718 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
.2026-12-12 15:58:26,719 [MainProcess restore._restore_vm_data:1492] qubesadmin.backup: Working in temporary dir: /tmp/tmp8kbivraq/tmp5_o64f09
2026-12-12 15:58:26,719 [MainProcess restore._restore_vm_data:1493] qubesadmin.backup: Extracting data: 300.0 MiB to restore
.2026-12-12 15:58:26,720 [MainProcess restore._restore_vm_data:1492] qubesadmin.backup: Working in temporary dir: /tmp/tmp8wiypla9/tmp2lg_pd22
2026-12-12 15:58:26,720 [MainProcess restore._restore_vm_data:1493] qubesadmin.backup: Extracting data: 300.0 MiB to restore
.....2026-12-12 15:58:26,724 [MainProcess restore.restore_do:2084] qubesadmin.backup: -> Done.
2026-12-12 15:58:26,724 [MainProcess restore.restore_do:2086] qubesadmin.backup: -> Please install updates for all the restored templates.
.
----------------------------------------------------------------------
Ran 46 tests in 0.017s

OK (skipped=20)
EXIT_CODE=0
```
