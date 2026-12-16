# CI's commands per commit, QubesOS/qubes-core-admin#1000, revision for ben-grande's .rules review

Run in the Fedora 41 test container as the repository's .gitlab-ci.yml runs them (`./run-tests` under coverage, `pylint qubes`, `mypy ... qubes`, `black -l80 --check`), each on an exported copy of the commit, 16 Dec 14:11-14:17 UTC, by Claude Opus 5.5 with the lane's ci-run.sh.

| run | commit and tree | tests | pylint | mypy | black | failing ids |
|---|---|---|---|---|---|---|
| base (earlier run, PR-1000/ci.md) | 54618967645f, tree c9dbf7f3efad | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | 0 | 0 | 0 | 50 ids in failed-ids-base.txt |
| fix | 99466c347754, tree bb7ef5ee637bc310121a637a5807d1366df6b3e6 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 292.17s (0:04:52) | 0 | 0 | 0 | the base's 50, identical (diff 0 lines) |
| tests | 9c1a42fd3ae8, tree 4a031e1883fe1fc82abddb701e2534179a0dd2a3 | 14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.75s (0:05:20) | 0 | 0 | 0 | the base's 50, identical (diff 0 lines) |

The failing ids are storage and pool tests that need loop devices, LVM, btrfs or ZFS, which the container lacks; they fail on the base the same way.
The new test test_034_inherited_firewall_saved fails on the base and passes on 9c1a42fd (direct pytest run on aws2). qubes/tests/firewall.py, test_006_auto_expire_rules included, passes on 9c1a42fd; Firewall.save() and _expire_rules() are unchanged.
