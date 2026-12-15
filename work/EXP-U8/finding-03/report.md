# EXP-U8-03: `qubes-core-admin-client` local `qvm-backup-restore` (`--verify-only`) extracts unauthenticated outer-tar symlinks and FIFOs

When `qvm-backup-restore` runs on a local backup file or mounted drive without `-d`/`--dest-vm` (`self.backup_vm is None`, e.g. `qvm-backup-restore --verify-only /mnt/usb/qubes-backup` in `dom0`), `_start_retrieval_process` unpacks the unauthenticated outer tar archive using raw GNU `tar -ixv -C self.tmpdir` instead of `qfile-dom0-unpacker`. Because GNU `tar` extracts symlinks and FIFOs (and ignores `UPDATES_MAX_BYTES`/`UPDATES_MAX_FILES`), a crafted archive can overwrite arbitrary files outside `tmpdir` through `scrypt dec` output symlinks even when `--verify-only` is passed, or hang `qvm-backup-restore` pre-authentication via a `backup-header` FIFO without knowing the passphrase.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `QubesOS/qubes-core-admin-client` `4.3.36` / `main` (`qubesadmin/backup/restore.py:1071-1097, 1160-1190, 1225-1256`) |
| Configuration | Default shipped `qubes-core-admin-client-4.3.36-1.fc41` in Qubes OS 4.3.2 `dom0` (local archive path without `-d`) |
| Attacker | Author of an untrusted backup archive verified locally with `qvm-backup-restore --verify-only`, or untrusted storage modifying an archive without the passphrase |
| Boundary & Impact | Untrusted archive -> `dom0` arbitrary user/root file overwrite during `--verify-only`, plus pre-authentication `dom0` process hang / disk fill without passphrase |
| Evidence Tier | Executed against real `BackupRestore`, real GNU `tar`, real `scrypt`, and upstream `qubesadmin/tests/backup` test suite |

## Technical Root Causes

1. **Arbitrary file overwrite during `--verify-only` (`restore.py:1081-1086, 1227-1242, 1571-1589`):**
   The comment at `restore.py:1571-1583` assumes `qfile-dom0-unpacker` unpacked the outer archive (refusing symlinks). When `self.backup_vm is None`, GNU `tar -ixv` extracts all entries under `vm1/` asynchronously into `self.tmpdir`. If the outer tar contains `vm1/pwn.000.enc` followed by a symlink `vm1/pwn.000 -> /home/user/.bashrc`, `_restore_vm_data` reads `nextfile = "vm1/pwn.000"` while processing `filename = "vm1/pwn.000.enc"` and runs `scrypt dec -f <tmpdir>/vm1/pwn.000.enc <tmpdir>/vm1/pwn.000`. `scrypt` opens its output path without `O_NOFOLLOW`, overwriting the symlink target with attacker-chosen plaintext; `--verify-only` then runs `os.unlink(<tmpdir>/vm1/pwn.000)`, removing only the symlink while leaving the target file overwritten.

2. **Pre-authentication FIFO / non-regular file hang without passphrase (`restore.py:1182, 1352-1362`):**
   Before checking the passphrase, `_retrieve_backup_header` extracts `backup-header` and `backup-header.hmac` via GNU `tar -ixv` and loops over `get_supported_hmac_algo('scrypt')`. If `backup-header` is a FIFO (or symlink to `/dev/zero`) and `backup-header.hmac` is dummy bytes, iteration 1 (`scrypt`) fails on `backup-header.hmac` and iteration 3 (`openssl dgst`) calls `open(tmpdir/backup-header, 'rb')`, hanging `dom0` indefinitely without knowing the passphrase.

## Maintainer-View Fix

Pass `--no-same-owner --no-same-permissions` to local outer `tar`, verify with `os.lstat` that every path component under `self.tmpdir` is free of symlinks and resolves to a regular file (`stat.S_ISREG`) within size bounds before opening or decrypting it, and unlink any pre-existing `fulloutput` entry before invoking `launch_scrypt('dec', ...)`.

## Verification Output

### Pre-fix
```text
$ python3 test_f03.py qubes-core-admin-client
[FAIL] T1_verify_only_no_symlink_overwrite: sentinel overwritten with b'OVERWRITTEN_DURING_VERIFY_ONLY\n'
[FAIL] T2_preauth_fifo_rejected_immediately: HUNG >2.5s opening unauthenticated FIFO in backup-header!
[PASS] T3_regression_valid_v4_verify_and_restore: both verify_only and full restore succeeded
TOTAL_FAILURES=2
EXIT_CODE=1
```

### Post-fix + upstream backup unit tests
```text
$ python3 test_f03.py qubes-core-admin-client
[PASS] T1_verify_only_no_symlink_overwrite: sentinel untouched
[PASS] T2_preauth_fifo_rejected_immediately: REJECTED: Corrupted backup header (hmac verification failed). Is the password correct?
[PASS] T3_regression_valid_v4_verify_and_restore: both verify_only and full restore succeeded
TOTAL_FAILURES=0
EXIT_CODE=0

$ pytest -q qubesadmin/tests/backup
Namespace(verbose=1, quiet=0, force_root=False, verify_only=False, skip_broken=False, ignore_missing=False, skip_conflicting=False, rename_conflicting=False, exclude=['vm1', 'vm2'], dom0_home=True, ignore_username_mismatch=False, ignore_size_limit=False, compression=None, appvm=None, pool=None, pass_file=None, auto_close=False, location_is_service=False, paranoid_mode=False, backup_location='/backup/location', vms=[], app=<qubesadmin.app.QubesRemote object at 0x7877ff7bfc20>)
Namespace(verbose=1, quiet=0, force_root=False, verify_only=False, skip_broken=False, ignore_missing=False, skip_conflicting=False, rename_conflicting=False, exclude=[], dom0_home=True, ignore_username_mismatch=False, ignore_size_limit=False, compression=None, appvm=None, pool=None, pass_file='/tmp/some/file', auto_close=False, location_is_service=False, paranoid_mode=False, backup_location='/backup/location', vms=[], app=<qubesadmin.app.QubesRemote object at 0x7877ff7bf6e0>)
Namespace(verbose=1, quiet=0, force_root=False, verify_only=False, skip_broken=False, ignore_missing=False, skip_conflicting=False, rename_conflicting=False, exclude=[], dom0_home=True, ignore_username_mismatch=False, ignore_size_limit=False, compression=None, appvm=None, pool=None, pass_file=None, auto_close=True, location_is_service=False, paranoid_mode=False, backup_location='/backup/location', vms=[], app=<qubesadmin.app.QubesRemote object at 0x7877ff7bf3b0>)
..ssssssssssssssssssss..........2026-12-12 15:58:24,947 [MainProcess dispvm.finalize_tags:261] qubesadmin.backup.dispvm: Restored domain restored2 was not tagged with restored-from-backup-* tag
...2026-12-12 15:58:24,948 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:24,949 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
2026-12-12 15:58:24,950 [MainProcess dispvm.run:314] app: When operation completes, close its window manually.
.2026-12-12 15:58:24,950 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:24,950 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
2026-12-12 15:58:24,950 [MainProcess dispvm.run:314] app: When operation completes, close its window manually.
.2026-12-12 15:58:24,951 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:24,951 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
2026-12-12 15:58:24,951 [MainProcess dispvm.run:314] app: When operation completes, close its window manually.
.2026-12-12 15:58:24,952 [MainProcess dispvm.run:294] app: Starting restore process in a DisposableVM...
2026-12-12 15:58:24,952 [MainProcess dispvm.run:301] app: Checking for existence of qubes-core-admin-client
.2026-12-12 15:58:24,953 [MainProcess restore._restore_vm_data:1511] qubesadmin.backup: Working in temporary dir: /tmp/tmpek90672_/tmp8dbz0s91
2026-12-12 15:58:24,953 [MainProcess restore._restore_vm_data:1512] qubesadmin.backup: Extracting data: 300.0 MiB to restore
.2026-12-12 15:58:24,954 [MainProcess restore._restore_vm_data:1511] qubesadmin.backup: Working in temporary dir: /tmp/tmpc74my9e1/tmpr0mo6du7
2026-12-12 15:58:24,954 [MainProcess restore._restore_vm_data:1512] qubesadmin.backup: Extracting data: 300.0 MiB to restore
.....2026-12-12 15:58:24,959 [MainProcess restore.restore_do:2102] qubesadmin.backup: -> Done.
2026-12-12 15:58:24,959 [MainProcess restore.restore_do:2104] qubesadmin.backup: -> Please install updates for all the restored templates.
.
----------------------------------------------------------------------
Ran 46 tests in 0.019s

OK (skipped=20)
EXIT_CODE=0
```
