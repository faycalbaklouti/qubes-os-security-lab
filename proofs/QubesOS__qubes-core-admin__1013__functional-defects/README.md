# qubes-core-admin#1013: functional problems found in review (no security impact shown)

The first audit pass found nine functional problems in the open pull request [QubesOS/qubes-core-admin#1013](https://github.com/QubesOS/qubes-core-admin/pull/1013) at head b4f3f4ce. Five are in what the pull request adds, and four are in existing qubes-core-admin code that it relies on. The first pass used container tests, a spec check and two CI jobs of the pull request. No security impact was shown for any of them, so they are recorded here and were not posted on the pull request. The verification pass didn't repeat the tests. On 20 December 2026 the author force-pushed commit 2a475361. None of these tests ran on the rework.

## The problems

A VF is an SR-IOV virtual function, and its PF is the physical function that provides it. Each row states what the test observed. Where a consequence follows from that, the text below the table says so.

| # | Problem | Where | Evidence |
|---|---|---|---|
| 1 | A VF whose PF is assigned to another qube passes the creation check without an error | Pull request | `test_02` |
| 2 | The lease check misses a wildcard assignment such as `dom0+*+*` | Pull request | `test_03` |
| 3 | The lease check misses a VF behind a bridge that is written in the legacy form `01_10.0` | Pull request | `test_04` |
| 4 | A VF that disappears while attached makes the in-use check raise `UnsupportedDevice` | Existing code | `test_05` |
| 5 | A VF that is looked up before it exists stays cached as unknown | Existing code | `test_06` |
| 6 | The pre-start checks raise no error when a qube with a PF starts while a running qube holds one of its VFs, or the other way round | Existing code | `test_07a`, `test_07b` |
| 7 | A disposable that fails to start stays in the qube collection, on release4.3 at 16d5a733, the base of the pull request | Existing code | lease test |
| 8 | The spec file doesn't package the new test module, so the RPM build fails | Pull request | CI build job, spec check |
| 9 | A new test of the pull request, `test_013_from_appvm_created_event_failure`, ends in an error | Pull request | CI test job |

Problems 4 to 6 are in `qubes/ext/pci.py`. The pull request reaches problems 4 and 5 when it asks whether a VF is in use. Problem 6 is in the start check for any PCI assignment: its tests assign the PF and the VF to two qubes directly, without `sriov-pool`.

Rows 1 and 6 record that a check passed where the test expected an error. The test of row 1 only creates a disposable, with its storage mocked. The tests of row 6 fire the start check with the device binding mocked. So none of them shows a qube starting with the device. The consequences would probably be a VF handed to a disposable while its PF belongs to another qube, and a PF and one of its VFs running in two qubes at once. No test observed either. Row 7 stops at the collection check: the test failed there and never reached its lease check. A qube that stays in the collection keeps its device assignments, so the VF would probably stay leased.

Preload handling is not counted as a problem. The [description of the pull request](https://github.com/QubesOS/qubes-core-admin/pull/1013) lists it as not included. `test_08` expects the creation handler to refuse a preload request, and it fails on the head because the handler accepts it. So a preloaded disposable would take a VF while it waits, paused.

Three other tests in `pr1013_defects.py` check who may change `sriov-pool`. That is the security point, which has its own [proof](../QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/README.md) and [advisory](../../advisories/02-outside-threat-model-worth-fixing/67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore.md).

## Container tests

[`pr1013_defects.py`](pr1013_defects.py) holds 11 tests. Seven cover rows 1 to 6 of the table, from `test_02` to `test_07b`. One, `test_08`, covers preload handling, and three cover the security point.

| Tree | Result |
|---|---|
| #1013 head b4f3f4ce | 9 failed, 1 error, 1 passed |
| #1013 rebased onto release4.3 d092db8b | 9 failed, 1 error, 1 passed |
| Rebased #1013 with the changes of the first pass | 11 passed |

The test that passed before the changes is `test_09`, which checks that dom0 may set the feature. The nine failures are not the nine problems of the table. They include the preload test and two of the three security tests. The error comes from the test of row 4. On the changed tree, the three test modules of the pull request ran as well: 89 of 90 tests passed and one was skipped.

The lease test failed on the pull request as posted. It passed on the rebased tree at 11:56 UTC, before the changes of the first diff below, whose files date from 13:48 UTC. The run doesn't separate the effect of the newer base from the other changed files of that tree.

The tests ran on 14 December 2026 in a Fedora 41 container with Python 3.13.9 and the real qubes-core-admin code. No test ran in a live dom0, and the audit built no RPM.

## CI jobs

Both jobs belong to the pipeline of head b4f3f4ce and are public.

- [Build job 18875904912](https://gitlab.com/QubesOS/qubes-core-admin/-/jobs/18875904912) failed with `Installed (but unpackaged) file(s) found`, naming `ext_sriov.py`. An excerpt is in [`ci-build-job-18875904912-excerpt.log`](ci-build-job-18875904912-excerpt.log).
- [Test job 18875904909](https://gitlab.com/QubesOS/qubes-core-admin/-/jobs/18875904909) ran 1054 tests with 1 error, in the new `test_013` named above. The error says that a coroutine of the extension was never awaited. An excerpt is in [`ci-test-job-18875904909-excerpt.log`](ci-test-job-18875904909-excerpt.log).

## Which changes the "after" runs used

The "after" runs used two different trees. Neither change is a proposed patch.

- The first tree is the pull request rebased onto release4.3 d092db8b, with [`first-pass-changes-not-for-upstream.diff`](first-pass-changes-not-for-upstream.diff) applied. The 11 tests and the 90 tests ran on this tree. The lease test ran on it earlier, before the changes of the diff were made. That diff changes `qubes/ext/pci.py` and `qubes/ext/sriov.py`. The rebased tree also changes four files that are not in this folder:
  - the test list in `qubes/tests/__init__.py`
  - the handler of `test_013` in `qubes/tests/vm/dispvm.py`, which got the change of the second diff and one more cleanup method to mock
  - two lines in `qubes/vm/dispvm.py`
  - the spec line

  So the 90-test result says nothing on its own about `test_013` on the pull request as posted.
- The second tree is the head of the pull request with [`spec-and-test-change-not-for-upstream.diff`](spec-and-test-change-not-for-upstream.diff) applied. The spec check and the three test modules ran on this tree. That diff adds the missing spec line and turns the handler of `test_013` into an `async def`. With it the spec check found no unpackaged file, and 80 of 81 tests passed with one skipped. No container run of those modules before the change is archived. Only the public CI job shows the `test_013` error.

## Reported by the first pass, not tested

- A disposable would keep its VF until it is removed, if it was created through `admin.vm.CreateDisposable` and never started.
- The author moved the assignment to the `domain-create-on-disk` event on 20 December 2026, as announced. The first pass expected that this would also run for named disposables and could hide the "no free VF" error behind a `KeyError`. The author writes that the reworked handler acts only on disposables with `auto_cleanup`, so it doesn't change named disposables.
- The Read the Docs job of the pull request also fails. The first pass attributes that to the base branch, not to the pull request.

## How the tests were run

These are the scripts used for the runs, with the substitutions listed below. They are a record, not a turnkey reproduction.

[`run.sh`](run.sh) takes a tree, a log name and one or more test modules, in that order. A test module is a dotted name such as `qubes.tests.pr1013_defects`. The script expects one work directory, `U=/work/unit`. That directory holds a qubes-core-qrexec checkout named `qubes-core-qrexec` and the two test files from this folder. The logs go to its `logs` subdirectory. To copy a test file into the tree before the run, set `EXTRA_TEST` to its file name. The script needs a Fedora 41 container image with the test dependencies of qubes-core-admin, named `localhost/core-admin-test:f41`. The recipe of that image is not in this folder.

[`check-spec-files.sh`](check-spec-files.sh) takes a tree and runs on a plain checkout.

## Files

- [`pr1013_defects.py`](pr1013_defects.py), [`sriov_lease_after_failed_start.py`](sriov_lease_after_failed_start.py): the tests
- [`run.sh`](run.sh), [`check-spec-files.sh`](check-spec-files.sh): test runner and spec check
- [`pr1013-defects-before.log`](pr1013-defects-before.log), [`pr1013-defects-before-r43.log`](pr1013-defects-before-r43.log): the 11 tests before the changes, on the head and on the rebased tree
- [`pr1013-defects-after.log`](pr1013-defects-after.log): the 11 tests on the changed, rebased tree
- [`pr1013-upstream-after.log`](pr1013-upstream-after.log): the 90 tests on the changed, rebased tree
- [`lease-before-pr-as-posted.log`](lease-before-pr-as-posted.log), [`pr1013-lease-after.log`](pr1013-lease-after.log): lease test before and after
- [`spec-before.log`](spec-before.log), [`spec-after.log`](spec-after.log): spec check before and after
- [`after-fix-own-tests.log`](after-fix-own-tests.log): the 81 tests on the head of the pull request with the spec and test change
- [`first-pass-changes-not-for-upstream.diff`](first-pass-changes-not-for-upstream.diff), [`spec-and-test-change-not-for-upstream.diff`](spec-and-test-change-not-for-upstream.diff): the two changes
- [`ci-build-job-18875904912-excerpt.log`](ci-build-job-18875904912-excerpt.log), [`ci-test-job-18875904909-excerpt.log`](ci-test-job-18875904909-excerpt.log): excerpts of the two CI jobs, with color codes removed

Before publication the container test files changed in these ways only. This audit replaced internal work paths and the name of the build host. It removed an internal prefix from the names of the two test files, their test classes and one test method, in the files and in the logs. It also replaced the container image name, renamed the first diff and replaced the paths in its header. All other bytes are as recorded.

Models used: finding and tests by Gemini 4 Neon and Claude Fable 5.2, first-pass change by Gemini 4 Neon, spec and test change by Claude Fable 5.2, log and CI check by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1.

Written with AI assistance.
