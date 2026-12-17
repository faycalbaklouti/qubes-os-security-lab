---
description: How to run qubes-core-admin real-ZFS tests (CI runs them) and qubes-core-admin-client unit tests outside CI; learned judging IF7 on 2026-12-13
provenance: "agent suggestion, not a user decision"
---
- qubes-core-admin CI (`checks:tests`) installs OpenZFS and runs `qubes/tests/storage_zfs.py` including `TC_10_ZFSPool` on a real pool (GitLab job 18897607741 on main, 2026-12-11). A ZFS-driver PR whose TC_10 tests were never run can turn CI red; IF7's #9855 fix was held on 2026-12-13 because its new test_031 failed in setup.
- TC_10 does not need 32 GiB free: `setup_test_zfs_pool()` writes a sparse file and its free-space check (`f_blocks * f_bfree`) passes on small disks.
- Recipe on aws3/aws4 (Ubuntu 24.04, zfs kmod 2.4.1; `sudo apt-get install zfsutils-linux`): in a core-admin clone with a sibling `qubes-core-qrexec` clone, run `python3 setup.py -q egg_info --egg-base test-packages`, then `PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v qubes/tests/storage_zfs.py -k TC_10_ZFSPool` (about 13 s).
- qubes-core-admin-client unit tests need the package installed, because `QubesArgumentParser` reads package metadata: use a `--system-site-packages` venv with `pip install --no-deps -e .`.
