# CI's commands per commit, QubesOS/qubes-core-admin#1000

Run in the Fedora 41 test container (image 904d86787df7): `./run-tests` (pytest under coverage), `pylint qubes`, `mypy ... qubes`, `black -l80 --check`, as the repository's .gitlab-ci.yml runs them, each on an exported copy of the commit.

| run | commit and tree | tests | pylint | mypy | black | failing ids |
|---|---|---|---|---|---|---|
| base | 54618967645f712a6cab3f412b29584d8a2a75d1, tree c9dbf7f3efadc83537246938ee3a10dfd3362946 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 234.58s (0:03:54) | 0 | 0 | 0 | 50 ids, the list in `failed-ids-base.txt` |
| fix | ae7d01ba380d, tree 550a4f54857fb36873e7ea1a4668876c780b61be | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 239.66s (0:03:59) | 0 | 0 | 0 | the base's, identical |
| tests | 5f7be13f6acd, tree f8a23152675d8f26384a7054a3f8053ad809068f | 14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 271.99s (0:04:31) | 0 | 0 | 0 | the base's, identical |

Exit codes are those of each command; the test job exits 1 on the base too, because of the failing ids listed in `failed-ids-base.txt` (storage and pool tests that need loop devices, LVM or ZFS, which the container lacks).
