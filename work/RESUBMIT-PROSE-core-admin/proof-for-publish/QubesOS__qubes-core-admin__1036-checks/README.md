# Complete logs of the unit tests, test suite and lint checks of QubesOS/qubes-core-admin#1036

QubesOS/qubes-core-admin#1036 fixes a security issue. Security grounds: after a temporary rule has ended, a compromised qube can send traffic through its net qube to destinations that its firewall rules block. The attack needs such a rule to be active when the system suspends, for example the one Qube Settings adds for "Allow full access for N min", with default settings otherwise. qubesd counts the time of the rule only while the system is awake, so the rule can stay in effect past its deadline. I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.53-1. After about four minutes of sleep, packets that only the ended rule allowed kept reaching the upstream qube for over three minutes after the wake-up.

This folder has the complete output of the container checks of QubesOS/qubes-core-admin#1036. I ran them again on 15 Dec 2026, so that every run is published with its whole output. The tests on Qubes OS itself are in the [test record of the PR](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md).

The checks ran on the head of the PR and on its parent, `e4f81ba1`, an earlier commit of `main`:

| Tree | Commit | Tree id |
|---|---|---|
| head of the PR | `e5cb6ef3e45a7e2154f4f895efb78b4f13152a20` | `dbab1ff64554b1127b77c81dad792e62ac75a9d6` |
| parent | `e4f81ba169bc5cd467c26ab9cf7f2970497a07af` | `462676861017d1316e7c360a276d5921ec54f831` |

They ran in a Fedora 41 container under podman with no network, on a KVM host of our test setup, not on Qubes OS. KSM was on in that host. These checks measure neither timing nor memory, so that doesn't change their results.

## Unit test

[arms.sh](scripts/arms.sh) ran the tests of the change three times. Its output is in [unit-arms/arms.txt](unit-arms/arms.txt), and each run has its own folder with the complete test log.

| Run | Code under test | Result | Failing tests |
|---|---|---|---|
| `arm1` | the parent with only the new test added | 1 failed, 4 passed, 1 warning in 0.31s | `test_002_suspend_post_expire_firewall_rules` |
| `arm2` | this commit | 5 passed, 1 warning in 0.26s | none |
| `arm3` | this commit with `qubes/api/internal.py` reverted | 1 failed, 4 passed, 1 warning in 0.31s | `test_002_suspend_post_expire_firewall_rules` |

## Test suite and lint

[ci-run.sh](scripts/ci-run.sh) ran the commands of the CI jobs of the repository on both trees:

```
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
black -l80 --diff --check --extend-exclude artifacts/ qubes
```

| Tree | Test suite | pylint | mypy | black |
|---|---|---|---|---|
| this commit, [logs](tests-and-lint/this-commit/) | 19 failed, 1068 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 193.10s (0:03:13) | rated 10.00/10 | no issues found in 63 source files | 134 files would be left unchanged. |
| parent, [logs](tests-and-lint/parent/) | 19 failed, 1067 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 187.41s (0:03:07) | rated 10.00/10 | no issues found in 63 source files | 134 files would be left unchanged. |

The same 55 tests fail or error on both trees. Their ids are the same, byte for byte, in [the list for this commit](tests-and-lint/this-commit/failed-ids.txt) and [the list for the parent](tests-and-lint/parent/failed-ids.txt). Most of them are storage and pool tests that the container can't run. The four `rpc_import` tests and `test_264_kernelopts_common_gpu` passed in an earlier run of the same container image on another host. That run's [list of failing tests](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-main/failed-ids.txt) doesn't have them, so their result depends on the host.

## Files

| Path | What it has |
|---|---|
| `unit-arms/arms.txt` | the output of the script for the three unit runs |
| `unit-arms/arm1/` to `arm3/` | the complete test log, exit code, failing tests and environment of each run |
| `tests-and-lint/this-commit/` and `parent/` | the complete logs of the test suite, pylint, mypy and black, with exit codes, failing tests, versions and environment |
| `scripts/` | the two scripts, as they ran |

Each environment file names the commit, the tree, the boot id, the time and the container image. The host name in it is replaced with `build-host`. I ran the scripts with these arguments:

```
bash arms.sh <checkout> e4f81ba1 e5cb6ef3 <out> qubes/tests/api_internal.py -q -p no:cacheprovider
bash ci-run.sh <checkout> e5cb6ef3 <out>
bash ci-run.sh <checkout> e4f81ba1 <out>
```

Models used: tests by Claude Opus 5.5, text by Claude Opus 5.5.
