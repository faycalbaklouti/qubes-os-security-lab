# Plan: QubesOS/qubes-builderv2#274 revision (copy-out from Qubes disposables)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-builderv2, 16 Dec 2026; Fable 5.2 access is constrained, so Opus 5.5 writes). Base `main` `12fc331`. Upstream `main` is now `da52b9d`, whose only change is `example-configs/qubes-os-main.yml`, so the base stays. PR head `dc43204`: one commit, `3 files changed, 152 insertions(+), 32 deletions(-)` (130 changed non-test lines). No review, only the Codecov bot.

## Problem

With the Qubes executor a disposable can send more top-level entries than the one requested, and `qfile-unpacker` writes all of them into the destination. For the fetch stage the destination is `artifacts/sources`, shared by all components. This was shown live on Qubes OS 4.3.2: a git hook planted in another component ran during that component's next verified `qb package fetch` and changed its source. The PR head fixes this, but it also changes the container executor, adds a 30-line symlink validator with one caller, writes the same staging block in `qubes.py` and `container.py`, and tests a private method and a mocked `qrexec_call`.

## Options

A. Keep the PR head and only move its tests into their own commit. This keeps what the code skill rejects: container changes with no boundary behind them (containers run with `privileged=True`), a second symlink check next to the one `qfile-unpacker` already does, and the same block in two files (C1.6, C3.2, C3.3, C3.7, C4.3).
B. The rework of 15 Dec (commit `96b93562`, tree `e3435757`, never pushed). The fix sits only in the owner, `QubesExecutor.copy_out()`. It unpacks into an empty directory inside the destination, fails unless that directory holds only the requested name, renames the entry into place, and reports an `OSError` from these steps as `ExecutorError`. Two tests in `tests/test_executors.py` run a real disposable. `2 files changed, 58 insertions(+), 11 deletions(-)`: 33 changed non-test lines, 10 of them the existing `qrexec_call()` block indented. Commit split:
   - B1, two commits: the fix, then both tests.
   - B2, three commits: first the unwritable-destination test (it passes on `main`), then the fix, then the extra-entry test (it fails on `main`).
C. B without the unwritable-destination test, as the shape critic of 15 Dec (round 5, Gemini 4 Neon) asked. The `except OSError` branch would then have no test, although the commit message claims that behaviour and the branch was added for a failure reproduced live (a disposable left running).
D. Ask `qfile-unpacker` to accept only one name. It has no such option (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c`, options table: `--[no-]allow-all-names`, `--[no-]allow-unsafe-symlinks`, `--verbose`, `--wait-for-space`). It would need a change in another package and a version dependency. Out.

## Maintainers' preference (evidence)

- The fix goes in the owner, without special cases or parallel checks: "I don't like windows special case here." (marmarek, https://github.com/QubesOS/qubes-builderv2/pull/233). Guide section 8 says no new verification code next to existing helpers.
- Tests exercise the real behaviour and are covered: "The test shouldn't set this one, as it's one of the things the test is supposed to verify" (marmarek, https://github.com/QubesOS/qubes-builderv2/pull/263), and "Codecov says template upload is not tested" (https://github.com/QubesOS/qubes-builderv2/pull/259). The module's own Qubes tests run real disposables (`test_qubes_clean_on_error`).
- Tests go in their own commits (user rule, 15 Dec). The repository often does this already: 30 tests-only commits, `tests:` prefix (guide section 5).

## Recommendation

B2. The code is B's, unchanged: `qubes.py` blob `cc7c4fd3`, final tree `e3435757`. So its live proof on Qubes OS 4.3.2 holds:
- the fetch scenario (stock poisoned, the change clean, reverted poisoned);
- three arms of both tests;
- the regression copy-outs;
- a component build;
- CI's pytest targets and lint on that tree.

The unwritable-destination test stays, because it tests the commit's second claim and fails when the `except OSError` branch is removed (recorded live). Putting it before the fix shows that `main` already reports this case as a copy-out error and that the fix keeps it that way, which answers the round-5 point. The new title is `qubes: copy out only the requested path [sec:mid]`: the fix commit's subject plus the tag. `qubes:` is this file's usual prefix (`qubes: create common cleanup`, `qubes: restorecon only if installed`).
