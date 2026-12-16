# CI's commands per commit, QubesOS/qubes-core-admin#1000

Run in the Fedora 41 test container (image 904d86787df7): `./run-tests` (pytest under coverage), `pylint qubes`, `mypy ... qubes`, `black -l80 --check`, as the repository's .gitlab-ci.yml runs them, each on an exported copy of the commit. The base ran on 14 Dec, the two commits that ship on 16 Dec 14:11-14:17 UTC.

| run | commit and tree | tests | pylint | mypy | black | failing ids |
|---|---|---|---|---|---|---|
| base | 54618967645f712a6cab3f412b29584d8a2a75d1, tree c9dbf7f3efadc83537246938ee3a10dfd3362946 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 234.58s (0:03:54) | 0 | 0 | 0 | 50 ids, the list in `failed-ids-base.txt` |
| fix | 99466c347754, tree bb7ef5ee637bc310121a637a5807d1366df6b3e6 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 292.17s (0:04:52) | 0 | 0 | 0 | the base's, identical |
| tests | 9c1a42fd3ae8, tree 4a031e1883fe1fc82abddb701e2534179a0dd2a3 | 14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.75s (0:05:20) | 0 | 0 | 0 | the base's, identical |

Exit codes are those of each command; the test job exits 1 on the base too, because of the failing ids listed in `failed-ids-base.txt` (storage and pool tests that need loop devices, LVM or ZFS, which the container lacks). The new test `test_034_inherited_firewall_saved` is the one extra pass on the tests commit. `qubes/tests/firewall.py` passes on it too; `Firewall.save()` is unchanged.
