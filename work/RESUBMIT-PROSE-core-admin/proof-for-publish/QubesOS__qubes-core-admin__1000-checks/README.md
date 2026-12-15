# Complete logs of the unit tests, test suite and lint checks of QubesOS/qubes-core-admin#1000

QubesOS/qubes-core-admin#1000 fixes a security issue. Security grounds: a compromised named disposable can send traffic to destinations that its disposable template blocks. This works once the disposable starts after a qubesd restart, for example after a reboot, because the firewall qube then enforces the default rule for it. The attack needs a disposable template with rules that restrict traffic, which the default configuration doesn't have. I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.55-1.

This folder has the complete output of the container checks of QubesOS/qubes-core-admin#1000. I ran them again on 15 Dec 2026, so that every run is published with its whole output. The tests on Qubes OS itself are in the [test record of the PR](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md).

The checks ran on the head of the PR and on its parent, `main` 54618967:

| Tree | Commit | Tree id |
|---|---|---|
| head of the PR | `7c22a020d9249bc364e18b9a394d144057af4c23` | `f8a23152675d8f26384a7054a3f8053ad809068f` |
| parent | `54618967645f712a6cab3f412b29584d8a2a75d1` | `c9dbf7f3efadc83537246938ee3a10dfd3362946` |

They ran in a Fedora 41 container under podman with no network, on a KVM host of our test setup, not on Qubes OS. KSM was on in that host. These checks measure neither timing nor memory, so that doesn't change their results.

## Unit test

[arms.sh](scripts/arms.sh) ran the tests of the change three times. Its output is in [unit-arms/arms.txt](unit-arms/arms.txt), and each run has its own folder with the complete test log.

| Run | Code under test | Result | Failing tests |
|---|---|---|---|
| `arm1` | the parent with only the new test added | 1 failed, 104 passed, 2 xfailed, 7 warnings in 11.46s | `test_034_inherited_firewall_saved` |
| `arm2` | this commit | 105 passed, 2 xfailed, 7 warnings in 11.32s | none |
| `arm3` | this commit with `qubes/vm/dispvm.py` reverted | 1 failed, 104 passed, 2 xfailed, 7 warnings in 11.42s | `test_034_inherited_firewall_saved` |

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
| this commit, [logs](tests-and-lint/this-commit/) | 19 failed, 1068 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 194.06s (0:03:14) | rated 10.00/10 | no issues found in 63 source files | 134 files would be left unchanged. |
| parent, [logs](tests-and-lint/parent/) | 19 failed, 1067 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 193.58s (0:03:13) | rated 10.00/10 | no issues found in 63 source files | 134 files would be left unchanged. |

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
bash arms.sh <checkout> 54618967 7c22a020 <out> qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py -q -p no:cacheprovider
bash ci-run.sh <checkout> 7c22a020 <out>
bash ci-run.sh <checkout> 54618967 <out>
```

Models used: tests by Claude Opus 5.5, text by Claude Opus 5.5.
