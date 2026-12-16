# QubesOS/qubes-builderv2#272: refuse buildinfo file names that point outside the build directory

The sign stage of qubes-builderv2 signs the list of packages a build produced, and that list comes from the build executor. On `main`, a listed name like `../../../host-secret.txt` makes the signing script hash a file outside the build directory and sign its SHA-256 and size into the buildinfo. With [QubesOS/qubes-builderv2#272](https://github.com/QubesOS/qubes-builderv2/pull/272), the signing script refuses a buildinfo that lists a name containing `/` or equal to `..`: the sign stage fails and that buildinfo isn't signed. Builds that list a package copy-out skipped still sign as they do on `main`.

The branch has two commits on `main` `12fc331b832e7384ceeba902a2af6978464857cc`:

| Commit | What it changes | Tree |
|---|---|---|
| `sign_rpm: validate filenames in update-rpmbuildinfo` | the signing script, +13 -1 | `0d70c65f3176b96fb6eedd6fd45fa7f10cf31ecb` |
| `tests: check file names in update-rpmbuildinfo` | one test in `tests/test_scripts.py`, +39 | `c5e6555f60a97863358151eceb3f7c0728ce946e` |

The commit hashes change when the commits are signed, but the trees don't. The runs below call this branch "revision".

| `qb package sign` with | `main` 12fc331 | revision | revision, script reverted |
|---|---|---|---|
| example-advanced, buildinfo also lists `../(...)/host-secret.txt` | rc=0, the file's SHA-256 is in the signed buildinfo | rc=1, buildinfo not signed | rc=0, the file's SHA-256 is in the signed buildinfo |
| example-advanced, buildinfo also lists `..` | rc=0, an entry for `..` is signed | rc=1, buildinfo not signed | rc=0, an entry for `..` is signed |
| dummy-psu 1.0.1-4 as built (its buildinfo lists `dummy-psu-debugsource`, which copy-out skipped) | rc=0, 2 of 6 entries signed | rc=0, 2 of 6 entries signed | rc=0, 2 of 6 entries signed |

The sign stage signs the RPMs first and the buildinfo after them. A refused buildinfo is left as it was, and the stage fails.

## How it was run

The runs of 16 Dec used the `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` container (Fedora 45, image `d597468d6a4d`) with systemd as init, on Ubuntu 24.04 with podman 4.9.3. KSM was on on that host. This is a functional test with no timing claims.

Package versions in the container: rpm-build and rpm-sign 6.1.0-1.fc45, createrepo_c 1.2.6-1.fc45, gnupg2 2.4.9-18.fc45, mock 6.9-1.fc45, python3 3.15.2.

The first phase built two components for host-fc41 once, with stock `main` and the local executor, on 15 Dec (`logs/phase1-base.log`). They are example-advanced from fepitre/qubes-example-advanced and dummy-psu at tag `v1.0.1-4`. `qb` verified the signed tags of both before building. Those artifacts don't depend on the branch, so the 16 Dec run reused them.

The second phase copies those artifacts for each case and runs `./qb package sign` with `main`, the revision, and the revision with only the signing script reverted. It also ran the PR's current head `5577325`, whose results are in the log. The regression run also publishes. For the first two rows of the table, the harness appends one line to the example-data buildinfo, the way a broken or compromised build could:

```text
 0 0 ../../../../../../../../../../../../host-secret.txt
 0 0 ..
```

The signing key is a throwaway RSA-3072 key made in the container, `C18CC48C6E997AC9567E4EF94EC6FB5F695E9E7E`.

The log names the revision as commit `f4315a6`. The final test commit differs from it only in one comment line of the test. The signing script is the same file in all three: sha256 `56c6a835a8925c15...` in the log, in the fix commit and in the final tree.

Decisive lines from `logs/2026-12-16/phase2-sign.log`:

```text
== Case A: the example-data buildinfo also lists ../../(...)/host-secret.txt
[stock] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
[revision] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
== Case B: dummy-psu as built (its buildinfo lists dummy-psu-debugsource, which copy-out skipped)
[stock] qb package sign rc=0 listed=6 signed=2 good_signature=1
[revision] qb package sign rc=0 listed=6 signed=2 good_signature=1
```

The sign stage's own log for the revision with the extra `../` line (`sign-cases-2026-12-16/sign-revision-trav.log`):

```text
[qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: invalid file name in /w/art-revision-trav/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo: '../../../../../../../../../../../../host-secret.txt'
```

## Normal use still works

The regression part of the second phase ran with `main` and with the revision. Signing, signing again on the signed files, and publishing all exit 0. All 10 published RPMs pass `rpmkeys --checksig`, and `repomd.xml.asc` verifies. Every buildinfo has a good signature, every signed entry matches the file on disk, and the signed package names are the same with both trees.

```text
[stock] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
[revision] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
```

## Tests and CI checks

Each commit ran on its own on 16 Dec, with the checks run as `.gitlab-ci.yml` runs them. The tests ran through `./run-tests.sh` in the same qubesos-ci image as `gitlab-runner`, and lint ran in a Fedora 40 container. The logs are in `logs/per-commit-2026-12-16/`, and the script is `harness/ci-per-commit.sh`.

| Tree | `./run-tests.sh tests/test_scripts.py` | CI's `pytest` job targets | lint |
|---|---|---|---|
| `main` 12fc331 | 20 passed | 11 failed, 182 passed | black on `qubesbuilder` clean; mypy 1 error in `qubesbuilder/component.py:64`; shellcheck clean |
| fix commit (tree `0d70c65f`) | 20 passed | the same 11 failed, 182 passed | the same as `main` |
| test commit (tree `c5e6555f`) | 21 passed | the same 11 failed, 183 passed | the same as `main` |
| test commit, script reverted | 20 passed, 1 failed: the new test (`assert 0 != 0`) | 12 failed | the same as `main` |
| current upstream `main` da52b9d plus the new test | 20 passed, 1 failed: the new test | 12 failed | |

Each log starts with the commit and tree it ran. In the reverted run, `test_existing_repository_no_version_tags` passed but its teardown failed to remove a temporary `.git` directory ("Directory not empty"). That test doesn't touch the signing script.

Inside the end-to-end container the new test failed on `main`, passed on the revision and failed with the script reverted. CI's `pytest` targets there gave 10 failed and 183 passed on `main`, 10 failed and 184 passed on the revision, with no failure only on one side.

The failures are executor tests that need Docker or a Qubes disposable, which these containers don't have. They are the same tests on every tree. Black also reports three older tests in `tests/test_scripts.py` on every tree, and none of them is the new test. CI runs black only on `qubesbuilder`. Upstream `main` is now `da52b9d`. It differs from `12fc331` only in `example-configs/qubes-os-main.yml`, and the signing script is the same file on both.

## Published buildinfo files

A short script reads the R4.3 buildinfo files on yum.qubes-os.org: host fc41, vm fc42 and fc43, in `current` and `current-testing`. On 15 Dec 2026, 25 of 1,740 files had fewer signed entries than listed packages. They are 16 distinct builds of anaconda, dummy-psu, libvirt-python, libwnck3 and xorg-x11-server. So the revision doesn't make a missing listed package an error: the sign stage of those builds would fail.

## Not covered

The build ran with the local executor, and the harness added the extra buildinfo lines, not a build in a Qubes disposable. The sign stage itself runs as in the example configs, with the local executor on the signing host.

The check refuses names containing `/` and the name `..`, and nothing else. The names `.` and empty refer to the build directory itself, which the script can't hash, and they sign the same entry as on `main`. A symlink inside the build directory is still followed. Copy-out from a Qubes disposable refuses symlinks that point outside the copied file, and the container executor isn't an isolation boundary.

## Files

- `harness/`: both phase scripts, the published-buildinfo check and the per-commit check script.
- `logs/2026-12-16/phase2-sign.log`: the signing run of the current branch.
- `logs/per-commit-2026-12-16/`: the test and lint runs of each commit, one file per tree.
- `sign-cases-2026-12-16/`: the `qb` output for each tree and case of that run, and the sign stage's own log for the `../` case.
- `buildinfo-2026-12-16/`: the example-data buildinfo after `main` signed each extra line and after the revision refused it, and the dummy-psu buildinfo after each.
- The other folders hold the runs of 15 and 16 Dec on the earlier version of this code, which behaved the same. Phase 1 is only there, in `logs/`.

## Models

AI models did every step, and nothing was checked by hand. The bug was found during the audit passes of 9 to 12 Dec. No record ties the finding to a session, so its model isn't known. On 11 and 12 Dec the first version of the patch was written. The code and test on this branch were written again on 16 Dec, with the same behaviour as the version of 15 Dec, and the signing runs and per-commit checks were repeated on them. The critique covered the plan and then two reviews of the final tree that may only remove code. The first asked to correct one test comment. The second said to ship the tree as it is.

Models used: finding by a session the records don't name, first patch and first end-to-end run by Claude Opus 5.5, review of the first version by Claude Fable 5.2 and Gemini 4 Carbon, the 15 Dec version and its end-to-end runs by Claude Opus 5.5 (critique of its plan and patch by GPT 6.3 Astra and Gemini 4 Neon), code, test, commit messages, signing runs and per-commit checks of this branch by Claude Opus 5.5, critique of the plan and of the final tree by GPT 6.3 Astra, PR description by Claude Opus 5.5 and cut by GPT 6.3 Astra, this page by Claude Opus 5.5.

Written with AI assistance: AI models found the bug, wrote the fix, the test and this page, and ran every test and signing run in containers, with nothing checked by hand.

<!-- models: QubesOS/qubes-builderv2#272 -->
## Models used for each step of QubesOS/qubes-builderv2#272

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | Claude Opus 5.5, lane RESUBMIT-V3-builderv2 (session 3 on aws2, 16 Dec): the fix, the test and both commit messages written again in this session (transcript out.jsonl of this lane); the earlier 15 Dec rework of lanes4 is no longer used |
| text | Claude Opus 5.5 (prose_writer.py, 16 Dec), cut by GPT 6.3 Astra; text unchanged since, as none of its facts changed; the disclosure sentence added by this lane (Claude Opus 5.5) from its records |
| review | GPT 6.3 Astra: plan round 1, 16 Dec, GPT 6.3 Astra: shape round 1 on tree d51a9d74, 16 Dec (ship; one test comment corrected), GPT 6.3 Astra: shape round 2 on tree c5e6555f, 16 Dec (clean, ship), GPT 6.3 Astra: prose cut and reader test, 16 Dec (clean) |
| tests | Claude Opus 5.5, this lane: per-commit CI checks and the signing end-to-end run (qubesos-ci container) on 16 Dec |
<!-- /models: QubesOS/qubes-builderv2#272 -->
