---
description: How to run qubes-core-admin real-ZFS tests and qubes-core-admin-client tests outside CI, including backup restore compatibility checks.
provenance: "agent suggestion, not a user decision"
---
- qubes-core-admin CI (`checks:tests`) installs OpenZFS and runs `qubes/tests/storage_zfs.py` including `TC_10_ZFSPool` on a real pool (GitLab job 18897607741 on main, 2026-12-11). A ZFS-driver PR whose TC_10 tests were never run can turn CI red; IF7's #9855 fix was held on 2026-12-13 because its new test_031 failed in setup.
- TC_10 does not need 32 GiB free: `setup_test_zfs_pool()` writes a sparse file and its free-space check (`f_blocks * f_bfree`) passes on small disks.
- Recipe on aws3/aws4 (Ubuntu 24.04, zfs kmod 2.4.1; `sudo apt-get install zfsutils-linux`): in a core-admin clone with a sibling `qubes-core-qrexec` clone, run `python3 setup.py -q egg_info --egg-base test-packages`, then `PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v qubes/tests/storage_zfs.py -k TC_10_ZFSPool` (about 13 s).
- qubes-core-admin-client unit tests need the package installed, because `QubesArgumentParser` reads package metadata: use a `--system-site-packages` venv with `pip install --no-deps -e .`.

## qubes-core-admin-client backup restore compatibility

Reviews on 2026-12-27 caught regressions in two proposed patches, not in a released version. Keep these positive controls for restore changes:

- Run the restore tests as an unprivileged user, like GitLab's `gitlab-runner`. Keep even placeholder archive paths inside the test's `TemporaryDirectory`. In a proposed test, the helper passed the parent of `/backup/location` as `tmpdir` to `BackupRestore`. Setup tried to create `/backup`, which worked as root but failed before the assertion as a regular user.
- In addition to the restore unit tests, run `qubesadmin/tests/backup/backupcompatibility.py` with `ENABLE_SLOW_TESTS=1` to include the slow integration cases.
- Restore valid compressed single-file and directory archives with real GNU `tar` and `gzip`. Check the final argument order: `--use-compress-program` must precede `--` or GNU `tar` treats it as a member name.
- Restore valid multi-file v2 and v3 backups and check the contents beyond the first file. A single-file test misses errors when advancing to the next entry.
- For a Qubes 4.3.2 backup, account for concatenated tar streams when listing the outer archive. A reader that stops at the first end marker can show only `backup-header`. Check the listing with GNU `tar -itf <backup>` and stop if expected members are missing. On 2026-12-27 fixture creation failed, but the script continued and reported a restore error for a nonexistent input. That was a setup failure, not a restore result.
- Check each setup step independently of the final exit code. On 2026-12-27 the script exited successfully after cleanup even when fixture creation failed. Switching from stdin to a passphrase file produced the same failure, so the first run did not establish an input-channel problem.
- Distinguish VM recreation from file recovery. On Qubes 4.3.2, `--verify-only` and restore both succeeded and `qvm-check` confirmed the VM existed, but the log reported `0 to restore`. To claim that nonempty data survived, include a known file in the test backup and compare its restored contents.
- When testing `launch_scrypt` with `scrypt 1.3.2`, omit the output filename for stdout. Contrary to the wrapper's docstring at review time, an explicit `-` in the output position creates a file named `-`.
