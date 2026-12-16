# qvm-template: allow only regular files and directories

Proof for [QubesOS/qubes-core-admin-client#546](https://github.com/QubesOS/qubes-core-admin-client/pull/546), tested on 16 Dec 2026.

`qvm-template install` unpacks a template package with `tar`, and the steps after it follow symlinks from the package. A package can use that to cut a file of the dom0 user to 512 bytes, or to get one copied into the new template's root volume. The fix refuses a package unless every unpacked entry is a regular file or a directory, and also refuses it when a directory can't be listed.

## Where it ran

Qubes OS 4.3.2 (python3-qubesadmin 4.3.36, rpm 4.20.1, tar 1.35, Xen 4.19.6). `qvm-template install --nogpgcheck --skip-start` ran as the dom0 user. The links in the test packages point at scratch files ("canaries") in the home directory of that user. The script recreated them before every install, so no other file was touched.

The arms, in this order, with their full output in [logs/run.log](logs/run.log):

1. the installed, signed 4.3.36 packages;
2. `main` e0746d6 without the fix, from a source tree on `PYTHONPATH`;
3. the PR's earlier head 1657a8a, from a source tree;
4. this branch, from a source tree;
5. 4.3.36 RPMs built from `release4.3` with the fix commit cherry-picked ([logs/build-client-rpms.txt](logs/build-client-rpms.txt)), installed with `rpm -U`;
6. the signed 4.3.36 packages again, checked with `rpm -K` and `rpm -V`.

## Results

| test package | 4.3.36 and `main` | earlier head 1657a8a | this branch, source tree and RPM |
|---|---|---|---|
| `root.img.part.00` links to a 2048-byte file | file cut to 512 bytes | refused | refused, file unchanged |
| `root.img` links to a 1 MiB file | template created, its root volume starts with the file | refused | refused, no template |
| the first link, inside a template directory with mode 0300 | file cut to 512 bytes | file cut to 512 bytes | refused, file unchanged |
| normal package, split `root.img` | installed, root volume matches the built image | not run | installed, root volume matches |
| normal package, unsplit `root.img` | installed, root volume matches | not run | installed, root volume matches |

After the stock packages were reinstalled, the two link packages cut their files to 512 bytes again. No test template and no temporary directory was left behind.

The 0300 case is the reason for the listing check. The dom0 user can't list such a directory, so a walk over the unpacked files doesn't see the link inside it, while `truncate` still reaches the link by its full path. [logs/repro-0300.md](logs/repro-0300.md) shows the same with `tar` alone, as an unprivileged user.

## Real templates

[logs/real-templates.log](logs/real-templates.log) lists the entries in the header of the newest package of each of the 18 templates in the R4.3 `templates-itl` and `templates-community` repositories ([scripts/real_templates.sh](scripts/real_templates.sh)). All entries are regular files or directories, and every directory has mode `drwxrws---` or `drwxrwxr-x`, so the user who unpacks it can list it. The new rule refuses none of them.

## Unit tests and CI

The new unit test has three cases. A regular `root.img.part.00` is accepted, and `truncate` runs on it. A symlink in a 0755 directory and a symlink in a 0300 directory are both refused, and nothing runs after `tar`.

The test ran in a copy of the CI image: `qubesos-ci` plus the packages the CI jobs install, with Python 3.15.2 ([scripts/Containerfile](scripts/Containerfile)). It ran as `gitlab-runner`, the user CI runs as, and as root. The logs are [logs/unit-arms-gitlab-runner.log](logs/unit-arms-gitlab-runner.log) and [logs/unit-arms-root.log](logs/unit-arms-root.log).

| code under test | as `gitlab-runner` | as root |
|---|---|---|
| `main` without the fix | fails (both symlink cases) | fails (both symlink cases) |
| this branch | passes | passes |
| this branch with the fix reverted | fails (both symlink cases) | fails (both symlink cases) |
| this branch, regular files no longer accepted | fails (regular-file case) | fails (regular-file case) |
| earlier head 1657a8a | fails (0300 case) | passes |

Both CI jobs, pylint and the full test suite, ran on `main` and on each commit, with the commands and settings of the repository's CI ([scripts/ci_job.sh](scripts/ci_job.sh)). The logs are `logs/ci-*.log`. pylint rated the code 10.00/10 everywhere. The suite had the same 2 errors everywhere: `test_300_r4_no_space` mounts a tmpfs with `sudo mount`, which the container can't do.

## Not tested

The Debian and Arch builds of the client didn't run.

## Commits and trees

The logs name the commits as they were when each run started. Signing changes the commit IDs but not the trees.

| commit in the logs | tree | final commit with the same tree |
|---|---|---|
| 9a2fd02 (fix) | f400fe1c0c3a4275407add64614154ac6fa1f72d | b81ae05 `qvm-template: allow only regular files and directories` |
| aadbe6a (test) | d3341bcf38f82820eb67777a83865f92e9948d75 | 539765f `tests: check which files qvm-template accepts in a package` |

In [logs/run.log](logs/run.log) the arm labelled "branch 0757ba1" ran the source tree listed as `rev` at the top of the log, commit 539765f. 0757ba1 is an earlier commit of the same series with the same `qvm_template.py`. The log prints the checksum of each tree's `qvm_template.py`. The RPMs of arm 5 come from `release4.3` at 57a4b6c, version 4.3.36, with the fix commit cherry-picked as cd89e97.

## Files

- `logs/`: the live run, the template header check, the `tar` reproduction, the test package build, the RPM build, the unit arms and the CI logs.
- `scripts/`:
  - the live run: [run_e2e.sh](scripts/run_e2e.sh), started by [locked_run.sh](scripts/locked_run.sh) under the machine's test lock;
  - the test packages: [build_test_rpms.sh](scripts/build_test_rpms.sh);
  - the client RPMs: [build_client.sh](scripts/build_client.sh);
  - the `tar` reproduction: [repro_0300.sh](scripts/repro_0300.sh);
  - the template header check: [real_templates.sh](scripts/real_templates.sh);
  - CI and the unit arms: [ci_job.sh](scripts/ci_job.sh), [unit_arms.sh](scripts/unit_arms.sh), [Containerfile](scripts/Containerfile).

Test qubes, paths and package release tags carry neutral names here, such as `t546-*` and `/home/user/t546`. Boot IDs read `<boot-id>`.

Written with AI assistance: AI agents found the bug, wrote the fix, the tests and this page, and ran every test here without a check by hand.

<!-- models: QubesOS/qubes-core-admin-client#546 -->
## Models used for each step of QubesOS/qubes-core-admin-client#546

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (EXP-U1b, the original finding, per RESUBMIT-ATTRIB/attribution.json). The gap in the posted check (a template directory the dom0 user can't list) was first recorded by lane RESUBMIT-CODE-core-admin-client on Claude Fable 5.2 (its NOTES.md; its transcript is not on aws2) and reproduced in this lane by Claude Opus 5.5. |
| verification | Claude Opus 5.5 (EXP-U1b-ver, the 12 Dec live run, per RESUBMIT-ATTRIB); Claude Opus 5.5 (this lane: tar reproduction, unit arms and CI jobs in the CI image, live run on Qubes OS 4.3.2, template header check) |
| code | Claude Opus 5.5 (this lane wrote every line of b81ae05 and 539765f; the posted 1657a8a was Claude Opus 5.5, EXP-U1b-ver, per RESUBMIT-ATTRIB) |
| review | Claude Opus 5.5 (judge JQ12-U1b, 12 Dec, per RESUBMIT-ATTRIB), GPT 6.3 Astra (this council: plan round 1, patch round 3, shape round on tree d3341bcf, prose cut and reader test), Gemini 4 Neon (this council: patch round 2; GPT 6.3 Astra failed that round with an empty answer) |
| text | Claude Fable 5.1 (PR body, written by prose_writer.py from FACTS.md, the final patches and three maintainer PR bodies), shortened by the cut-only prose round (cuts by GPT 6.3 Astra); Claude Opus 5.5 (commit messages, which give the title, FACTS.md, the disclosure sentence and the proof README) |
| kind judgement | Claude Opus 5.5 (judge JQ12-U1b set [sec:low] on 12 Dec, per its done record; this lane, Claude Opus 5.5, kept it after checking the four grounds again) |
<!-- /models: QubesOS/qubes-core-admin-client#546 -->
