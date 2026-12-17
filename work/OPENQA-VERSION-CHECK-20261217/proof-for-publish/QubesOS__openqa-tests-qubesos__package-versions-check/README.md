# openQA job that fails when dom0 and the templates got different component versions

This is the test record for the QubesOS/openqa-tests-qubesos pull request "Add a job checking component versions across qubes". The new job reads the parent update job's `sut_packages.txt` and fails when a Qubes component has different versions in dom0 and the templates. marmarek asked for it in the status room on 17 Dec 2026, after core-admin-client 4.3.36 reached dom0 and fedora-44-xfce but not the Debian and Whonix templates.

| Check | Input | Result |
|---|---|---|
| The new job on a private openQA, qemu backend (job 70) | list of [job 209510](https://openqa.qubes-os.org/tests/209510), 17 Dec | failed, listing core-admin-client |
| The same, `BACKEND=null` (job 65) | job 209510 | failed, same list |
| The new job, qemu (job 71) and `BACKEND=null` (job 67) | list of [job 204519](https://openqa.qubes-os.org/tests/204519), 12 Nov | passed |
| main b80457c (job 85) and the branch with the commit reverted (job 87) | job 209510 | no comparison scheduled, startup ran until the 300 s job limit |
| The module replayed over every list openqa.qubes-os.org still keeps | 35 update jobs | 24 passed, 11 failed, all on core-admin-client |
| Labelled synthetic lists | 6 inputs | each fails with its intended message |
| main.pm schedule with the variable unset | 73 test suites in templates.json | identical to main |

## The change

One commit on main b80457c18ce36feb0384f6674c42d19f8e8bcaf0: head 451a4474506a0f26f95cd8b3d62c48725bf54320, tree 9cdb0035012e1b9f26af5af7583493e7f7fed0df, 3 files changed, 70 insertions ([patch](patch/0001-Add-a-job-checking-component-versions-across-qubes.patch)).

- The new test module reads the package list from the pool directory. It keeps the rpm and dpkg lines of packages named in `utils/github_package_mapping.json` and collects each qube's set of versions per component. It compares versions without the distribution release, like the reporting script. Outside dom0 it skips Fedora's own kernel and xen-libs. The job fails with a list of the differing components. It also fails with a message when the parent reported a failed or empty list for a qube, or when no component appears in two qubes.
- With `CHECK_PACKAGES_VERSIONS` set, main.pm schedules the package list fetch and the new module instead of startup. The shutdown module stays scheduled, as for every job. It does nothing without a disk to store or the generalhw backend.
- README documents the new variable.

The tests ran on tree 8949581ddab7ec82cc163d067075dce4ea4658b5 (head 7d1ab0e). The final tree differs from it only in the README line, where the review of the tested tree asked for narrower wording. The test module and main.pm are byte-identical.

## Private openQA runs

openQA 5.1797311333 and os-autoinst 5.1797266970 ran in the openSUSE `openqa-single-instance` container, with two workers and no KVM. The parent job comes from a scratch test distribution ([replay-distribution](openqa/replay-distribution/)). It writes a recorded `sut_packages.txt` into its pool directory, as `upload_packages_versions` does, and the worker uploads that file at the end of the job. The new job starts after the parent. So the existing fetch module downloads the parent's file the same way it does for the children of `system_tests_update`. [post_pair.sh](openqa/post_pair.sh) posted each pair. The qemu children ran with `QEMU_NO_KVM=1` and no disk image.

All 24 jobs of the final run with their module results: [run5-jobs.md](openqa/run5-jobs.md). Logs, vars and job details per job: [run5-final-tree/](openqa/run5-final-tree/).

Failing run, job 70 (qemu backend, job result `failed`), from [its log](openqa/run5-final-tree/job70-autoinst-log.txt):

```
||| starting check_packages_versions tests/check_packages_versions.pm
<<< testapi::record_info(title="versions", output="core-admin-client (python3-qubesadmin, qubes-core-admin-client):\n  4.3.35: debian-13-xfce, whonix-gateway-18, whonix-workstation-18\n  4.3.36: Dom0, fedora-44-xfce\n", result="fail")
::: basetest::_handle_test_exception: # Test died: some components have different versions in different qubes at /var/lib/openqa/share/tests/qubesos-branch/tests/check_packages_versions.pm line 60.
```

Passing run, job 71 (qemu backend, job result `passed`), from [its log](openqa/run5-final-tree/job71-autoinst-log.txt):

```
||| starting check_packages_versions tests/check_packages_versions.pm
||| finished check_packages_versions tests (runtime: 0 s)
```

With `BACKEND=null` (jobs 65 and 67), the job results are the same. A failing check then shows as a canceled module in a failed job. After the module dies, os-autoinst reads the `serial0` file. The null backend never writes it, and the job's reason line names that file.

Base and revert (jobs 85 and 87) ran with the same settings and job 209510's list. There main.pm schedules startup, the fetch and shutdown. Nothing compares the versions, and startup waited for a boot screen until the 300 s job limit set for these two jobs.

## Replay over the kept update jobs

openqa.qubes-os.org still keeps `sut_packages.txt` for 35 jobs. These are the 29 64bit `system_tests_update` jobs of version 4.3 from 20 Aug to 17 Dec 2026, release and devel builds, and the hw1, hw7 and hw13 jobs of the 10 and 17 Dec builds. The module file itself ran against each list, with only `record_info` and `get_required_var` stubbed: [replay_module.pl](history/replay_module.pl), [replay_all.sh](history/replay_all.sh), output [replay_all.out](history/replay_all.out).

Every job up to the 12 Nov build passes. Every job from the 19 Nov build on fails with the same block:

```
core-admin-client (python3-qubesadmin, qubes-core-admin-client):
  4.3.35: debian-13-xfce, whonix-gateway-18, whonix-workstation-18
  4.3.36: Dom0, fedora-44-xfce
```

Per-job table: [jobs.md](history/jobs.md).

The reporting script compares per component and every line. Applied the same way, that comparison flags linux-kernel and vmm-xen on all 35 lists. fedora-44-xfce carries Fedora's kernel 7.x and xen-libs 4.21, while dom0 has the Qubes kernel 6.18 and xen-libs 4.19.6. On hw13, dom0 also has kernel-latest next to kernel. So the new check skips kernel and xen-libs outside dom0 and compares each qube's set of versions.

The 10 Dec build already had the core-admin-client difference, in [job 208440](https://openqa.qubes-os.org/tests/208440). The last clean run is the 12 Nov build, job 204519.

## Synthetic lists

[make_synthetic.py](inputs/make_synthetic.py) builds them from the two real lists, and [SHA256SUMS](inputs/SHA256SUMS) has their checksums. They are labelled synthetic and only exercise the failure paths.

| Input | Final run job | Result |
|---|---|---|
| job 209510's list with only `qubes-split-ssh-dom0` changed from 1.1.0 to 1.1.1 | 74 | fails on app-linux-split-ssh (qubes-split-ssh, qubes-split-ssh-dom0) as well as core-admin-client |
| job 204519's list with the dom0 lines replaced by `Dom0: failed` | 75 | "the parent job failed to list packages of Dom0" |
| job 204519's list with the dom0 lines replaced by `Dom0: ` | 78 | "the parent job failed to list packages of Dom0" |
| job 209510's list with the debian-13-xfce lines replaced by `debian-13-xfce: ` | 80 | "the parent job failed to list packages of debian-13-xfce" |
| job 204519's dom0 lines only | 82 | "no component found in more than one qube" |
| an empty list | 84 | "no component found in more than one qube" |

None of the 35 real lists contains a `<qube>: failed` or `<qube>: ` line. When the parent has no `sut_packages.txt`, the fetch module returns without an error. The new module then fails with "Can't open file "sut_packages.txt"", as run 2 below showed.

## Schedules of the existing jobs

[schedule_harness.pl](schedule/schedule_harness.pl) loads a checkout's main.pm with the real os-autoinst `autotest` and prints the scheduled modules. For every test suite in templates.json ([suites.jsonl](schedule/suites.jsonl)), with the variable unset, main and the branch schedule the same modules. [compare.out](schedule/compare.out) ends with "test suites with identical schedules: 73, different: 0". The schedules with `CHECK_PACKAGES_VERSIONS=1` are in [new-job-schedules.txt](schedule/new-job-schedules.txt).

## Earlier runs of the private instance

Run 1 failed in setup, because the worker looked for needles under `tests/qubesos/needles`, and openQA cancelled the chained children. In run 2 the worker passed `OPENQA_URL=localhost` without a scheme. So the fetch module got a 404 and returned without the file, and the check failed with "Can't open file "sut_packages.txt"". Run 3 stalled on a broken web UI restart. Run 4 gave the same results as run 5 on the previous version of the commit. The tables above use run 5 only.

## Not covered

The job on openqa.qubes-os.org itself, with its job group, worker classes and the disk asset of the update children. The maintainer adds the test suite in the web UI. The module doesn't read pacman output (Arch templates), and it doesn't compare versions that differ only in the distribution release.

<!-- models: QubesOS/openqa-tests-qubesos -->
## Models used for each step

From the session transcripts, the review records and the record of the priority judgement. None of them names a refusal fallback.

<details><summary>Model of each step</summary>

| Step | Model |
|---|---|
| investigation, duplicate search and package list analysis | Claude Opus 5.5 |
| code and commit message | Claude Opus 5.5 |
| private openQA runs, module replay and schedule harness | Claude Opus 5.5 |
| review of the plan | GPT 6.3 Astra |
| review of the patch | GPT 6.3 Astra |
| removal-only review of the tested tree 8949581: two wording changes, both applied | GPT 6.3 Astra |
| removal-only review of the final tree 9cdb003: nothing to remove | GPT 6.3 Astra |
| PR text and title | Claude Opus 5.5, with cuts and a reader test by GPT 6.3 Astra |
| this page | Claude Opus 5.5 |
| kind and priority of the title tag | proposed as feat:mid by Claude Opus 5.5; a second judgement by Gemini 4 Neon gave feat:low, or feat:mid when the recurring release-QA impact counts, which it does here |

</details>
<!-- /models: QubesOS/openqa-tests-qubesos -->

Written with AI assistance: the maintainer asked for the check, AI models wrote it and this page and ran every test on a private openQA instance, and nothing was checked by hand.
