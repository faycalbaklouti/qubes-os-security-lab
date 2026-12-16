# CI's commands per commit, QubesOS/qubes-core-admin#1036

Run in the Fedora 41 test container (image 904d86787df7): `./run-tests` (pytest under coverage), `pylint qubes`, `mypy ... qubes`, `black -l80 --check`, as the repository's .gitlab-ci.yml runs them, each on an exported copy of the commit.

| run | commit and tree | tests | pylint | mypy | black | failing ids |
|---|---|---|---|---|---|---|
| base | e4f81ba169bc5cd467c26ab9cf7f2970497a07af, tree 462676861017d1316e7c360a276d5921ec54f831 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 268.42s (0:04:28) | 0 | 0 | 0 | 50 ids, the list in `failed-ids-base.txt` |
| fixture | 9a518573802d, tree c41379838d0e13405dd77be392f6f7203b33bb42 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 278.34s (0:04:38) | 0 | 0 | 0 | the base's, identical |
| fix | 534bc99e258d, tree 257046fed56a42384dc73fe36b26e2470e00084e | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 267.86s (0:04:27) | 0 | 0 | 0 | the base's, identical |
| tests | 2a29fa62d835, tree 4207ceb7078d32d28ce309b858093929ac2214e8 | 14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 274.39s (0:04:34) | 0 | 0 | 0 | the base's, identical |

Exit codes are those of each command; the test job exits 1 on the base too, because of the failing ids listed in `failed-ids-base.txt` (storage and pool tests that need loop devices, LVM or ZFS, which the container lacks).
