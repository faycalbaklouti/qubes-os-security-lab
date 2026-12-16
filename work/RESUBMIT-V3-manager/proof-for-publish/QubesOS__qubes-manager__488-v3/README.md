# qubes-manager: show text from other qubes as plain text (QubesOS/qubes-manager#488), the split commits

The pull request now has two commits: the fix, then the tests in their own commit. This page has the checks of those two commits. The live runs, the screenshots and their logs are in the [earlier record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md).

The commits differ from the commit tested there in one place: the warning box "Failed to fetch template list" is no longer escaped. Qt guesses the format of a message box from its first line, and that line is a constant string, so the box stays plain text without the change. The earlier record shows this box as text in all three runs, with and without the change, so none of its results depends on the removed lines.

The two commits together have tree `7373e7247d0015fd3c6944c898d9a2a1a139b81d`. They are in [`patches/`](patches), and both in one file in [`final.patch`](final.patch).

## Results

The CI jobs of the repository, run in a Fedora 41 container with [`scripts/ci.sh`](scripts/ci.sh):

| Run | Result | Log |
|---|---|---|
| `main` | pylint 10.00/10, 422 passed, 1 skipped, screenshots job passed | [`logs/ci-main.log`](logs/ci-main.log) |
| The fix commit | pylint 10.00/10, 422 passed, 1 skipped | [`logs/ci-488-c1.log`](logs/ci-488-c1.log) |
| The tests commit | pylint 10.00/10, 430 passed, 1 skipped | [`logs/ci-488-c2.log`](logs/ci-488-c2.log) |
| The tests commit with the fix commit reverted | the four tests with markup fail, the four without markup pass | [`logs/ci-488-arm-revert.log`](logs/ci-488-arm-revert.log) |

Written with AI assistance: AI models found the bug, wrote the fix, tests and this page and ran the tests, without manual checks.
