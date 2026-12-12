# QubesOS/qubes-core-admin-client#542: test record

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/542 ("tests: drop bool default of os.environ.get() for
pylint 4.2"), head `25fb16d831685c608c9dd4fa180143462c66d41a`, base `main`.

The PR changes only `qubesadmin/tests/backup/backupcompatibility.py` (five `os.environ.get(..., False)` calls in skip
decorators). No runtime code of the package changes, so a run on a live Qubes system adds nothing; the real
environment for this change is upstream CI. Evidence tier: upstream CI (GitLab, QubesOS project runners).

| CI job | before (unchanged test file, PR 540 pipeline 3178169719) | after (this PR, pipeline 3178889321) |
|---|---|---|
| `checks:pylint` (pylint 4.2) | failed: 5 x `W1508 invalid-envvar-default`, "below fail-under threshold", exit 4 | succeeded, 10.00/10 |
| `checks:tests` | succeeded | succeeded: `Ran 892 tests`, `OK (skipped=5, expected failures=2)` |

`devel:repro:host-fc41` fails in this pipeline and also on `main` `9bd168a` (pipeline 3166184647), so it is not caused
by this change. All other build, install and repro jobs pass.

The skip decisions before and after (unset, `""`, `"0"`, `"1"` for the three variables, 64 cases) were compared in the
qubesos-ci image when the PR was written (see the PR body); that was not repeated here.

Files: `raw/pr540-checks-pylint.log` (before), `raw/pr542-checks-pylint.log`, `raw/pr542-checks-tests.log`,
`raw/pr542-repro-host-fc41.log` (job logs downloaded from gitlab.com), `traces.md`.
