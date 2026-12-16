# qubes-manager: crash when a thread finishes during a message box (QubesOS/qubes-manager#485), the split commits

The pull request now has two commits: the fix, then the tests in their own commit. This page has the checks of those two commits. The live runs, the screenshots and their logs are in the [earlier record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/README.md).

The two commits together have the same tree as the commit tested there, so its live results apply unchanged.

The two commits together have tree `8c730e3f8af4bee4dfa0c0834a099cf25fc90270`. They are in [`patches/`](patches).

## Results

The CI jobs of the repository, run in a Fedora 41 container with [`scripts/ci.sh`](scripts/ci.sh):

| Run | Result | Log |
|---|---|---|
| `main` | pylint 10.00/10, 422 passed, 1 skipped, screenshots job passed | [`logs/ci-main.log`](logs/ci-main.log) |
| The fix commit | pylint 10.00/10, 422 passed, 1 skipped | [`logs/ci-485-c1.log`](logs/ci-485-c1.log) |
| The tests commit | pylint 10.00/10, 424 passed, 1 skipped | [`logs/ci-485-c2.log`](logs/ci-485-c2.log) |
| The tests commit with the fix commit reverted | both new tests fail with `ValueError: list.remove(x): x not in list` | [`logs/ci-485-arm-revert.log`](logs/ci-485-arm-revert.log) |

Written with AI assistance: a user reported the bug, and AI models wrote the fix, tests and this page and ran the tests, without manual checks.
