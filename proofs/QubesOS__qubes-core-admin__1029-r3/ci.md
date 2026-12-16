# CI's commands per commit, QubesOS/qubes-core-admin#1029

Run in the Fedora 41 test container (image 904d86787df7): `./run-tests` (pytest under coverage), `pylint qubes`, `mypy ... qubes`, `black -l80 --check`, as the repository's .gitlab-ci.yml runs them, each on an exported copy of the commit.

| run | commit and tree | tests | pylint | mypy | black | failing ids |
|---|---|---|---|---|---|---|
| base | 54618967645f712a6cab3f412b29584d8a2a75d1, tree c9dbf7f3efadc83537246938ee3a10dfd3362946 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 234.58s (0:03:54) | 0 | 0 | 0 | 50 ids, the list in `failed-ids-base.txt` |
| fix | 2e83cc6b3c7e, tree e30eab3cd8bb58cef90c2b40e336b0251f5ce45b | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 277.60s (0:04:37) | 0 | 0 | 0 | the base's, identical |
| tests | 0a6ccb7c13c2, tree 655b64f80aa12ca887177435cf811490ce41c748 | 14 failed, 1074 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 266.34s (0:04:26) | 0 | 0 | 0 | the base's, identical |

Exit codes are those of each command; the test job exits 1 on the base too, because of the failing ids listed in `failed-ids-base.txt` (storage and pool tests that need loop devices, LVM or ZFS, which the container lacks).
