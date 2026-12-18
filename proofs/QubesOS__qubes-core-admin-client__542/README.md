# QubesOS/qubes-core-admin-client#542: the CI pylint job, before and after the PR

The pylint job of the upstream CI failed on five calls in one test file, and passed 10.00/10 with the pull request. The unit tests passed with and without it. The PR changes only test code, so the record is the upstream CI on GitLab, and the job logs are in [`raw/`](raw/).

[QubesOS/qubes-core-admin-client#542](https://github.com/QubesOS/qubes-core-admin-client/pull/542) was closed without merging on 15 December 2026. The day before, Marek Marczykowski-Górecki had fixed the same five calls on `main` in commit `38dc70db`, "Fix pylint invalid-envvar-default in tests". This page tested the PR head `25fb16d831685c608c9dd4fa180143462c66d41a`, on `main`.

## What the PR changes

The PR changes only `qubesadmin/tests/backup/backupcompatibility.py`, five `os.environ.get(..., False)` calls in skip decorators.

## Result

The "before" pipeline is 3178169719, from PR 540 with the test file unchanged. The "after" pipeline is 3178889321, from this PR.

### `checks:pylint` (pylint 4.2)

| Pipeline | Result |
|---|---|
| before | failed: 5 x `W1508 invalid-envvar-default`, "below fail-under threshold", exit 4 |
| after | succeeded, 10.00/10 |

### `checks:tests`

| Pipeline | Result |
|---|---|
| before | succeeded |
| after | succeeded: `Ran 892 tests`, `OK (skipped=5, expected failures=2)` |

`devel:repro:host-fc41` fails in this pipeline. It also fails on main at `9bd168a`, in pipeline 3166184647, so this change didn't cause it. All other build, install and repro jobs pass.

The PR reports 64 before-and-after comparisons of skip decisions in the qubesos-ci image, with four values for each of three variables:

- unset
- `""`
- `"0"`
- `"1"`

That comparison was not repeated here.

The KSM state of the CI runners is not known. Nothing here measures timing or memory.

## Files

- [`raw/pr540-checks-pylint.log`](raw/pr540-checks-pylint.log): the pylint job before the change.
- [`raw/pr542-checks-pylint.log`](raw/pr542-checks-pylint.log): the pylint job with the change.
- [`raw/pr542-checks-tests.log`](raw/pr542-checks-tests.log): the unit tests with the change.
- [`raw/pr542-repro-host-fc41.log`](raw/pr542-repro-host-fc41.log): the repro job that also fails on `main`.
- [`traces.md`](traces.md): the traces written for the PR description.

The job logs were downloaded from gitlab.com.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
