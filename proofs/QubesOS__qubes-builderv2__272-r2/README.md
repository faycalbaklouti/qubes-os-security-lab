# QubesOS/qubes-builderv2#272: refuse buildinfo file names that point outside the build directory

The sign stage of qubes-builderv2 signs the list of packages a build produced, and that list comes from the build executor. On `main`, a listed name like `../../../host-secret.txt` makes the signing script hash a file outside the build directory and sign its SHA-256 and size into the buildinfo. With [QubesOS/qubes-builderv2#272](https://github.com/QubesOS/qubes-builderv2/pull/272), the signing script refuses a buildinfo that lists a name containing `/` or equal to `..`: the sign stage fails and that buildinfo isn't signed. Builds that list a package copy-out skipped still sign as they do on `main`.

The branch has two commits on `main` `12fc331b832e7384ceeba902a2af6978464857cc`:

| Commit | What it changes | Tree |
|---|---|---|
| `sign_rpm: validate filenames in update-rpmbuildinfo` | the signing script, +9 -1 | `8b79ced57ded822fe9141a86f5ebbce4af0dbd69` |
| `tests: check file names in update-rpmbuildinfo` | one test in `tests/test_scripts.py`, +38 | `02489d356a5b8b83d60e70a7b597a241e9e5987c` |

The commit hashes change when the commits are signed, but the trees don't. The runs below call the final tree "revision". On 15 Dec it was commit `76864cc2`, which has the same tree.

| `qb package sign` with | `main` 12fc331 | revision | revision, script reverted |
|---|---|---|---|
| example-advanced, buildinfo also lists `../(...)/host-secret.txt` | rc=0, the file's SHA-256 is in the signed buildinfo | rc=1, buildinfo not signed | rc=0, the file's SHA-256 is in the signed buildinfo |
| example-advanced, buildinfo also lists `..` | rc=0, an entry for `..` is signed | rc=1, buildinfo not signed | rc=0, an entry for `..` is signed |
| dummy-psu 1.0.1-4 as built (its buildinfo lists `dummy-psu-debugsource`, which copy-out skipped) | rc=0, 2 of 6 entries signed | rc=0, 2 of 6 entries signed | rc=0, 2 of 6 entries signed |

The sign stage signs the RPMs first and the buildinfo after them. A refused buildinfo is left as it was, and the stage fails.

## How it was run

The runs used the `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` container (Fedora 45, image `d597468d6a4d`) with systemd as init, on Ubuntu 24.04 with podman 4.9.3. KSM was on on that host. This is a functional test with no timing claims.

Package versions in the container: rpm-build and rpm-sign 6.1.0-1.fc45, createrepo_c 1.2.6-1.fc45, gnupg2 2.4.9-18.fc45, mock 6.9-1.fc45, python3 3.15.2.

The first phase builds two components for host-fc41 once, with stock main and the local executor. They are example-advanced from fepitre/qubes-example-advanced and dummy-psu at tag `v1.0.1-4`. `qb` verified the signed tags of both before building.

The second phase copies those artifacts for each case and runs `./qb package sign` with `main`, the revision, and the revision with only the signing script reverted. It also ran the PR's earlier head, whose results are in `logs/phase2-sign.log`. The regression run also publishes. For the first two rows of the table, the harness appends one line to the example-data buildinfo, the way a broken or compromised build could:

```text
 0 0 ../../../../../../../../../../../../host-secret.txt
 0 0 ..
```

The signing key is a throwaway RSA-3072 key made in the container, `C18CC48C6E997AC9567E4EF94EC6FB5F695E9E7E`.

The log records the hashes of the files each tree ran. The revision's signing script has sha256 `f7a42deecddd20e4...` and its test file `5410c42c4910ae69...`, the same files as in the final tree. The fix commit has the same script.

Decisive lines from `logs/phase2-sign.log`:

```text
== Case A: the example-data buildinfo also lists ../../(...)/host-secret.txt
[stock] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
[revision] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
== Case B: dummy-psu as built (its buildinfo lists dummy-psu-debugsource, which copy-out skipped)
[stock] qb package sign rc=0 listed=6 signed=2 good_signature=1
[revision] qb package sign rc=0 listed=6 signed=2 good_signature=1
```

The sign stage log of the revision with the extra `../` line:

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

On 15 Dec, with the revision as one commit (`logs/`):

| Check | `main` | revision |
|---|---|---|
| New test, `pytest-3 tests/test_scripts.py -k update_rpmbuildinfo` | fails | passes; fails again with the script reverted |
| `./run-tests.sh tests/test_scripts.py` | 20 passed | 21 passed |
| CI's `pytest` job targets | 10 failed, 183 passed | 10 failed, 184 passed |
| black on `qubesbuilder`, shellcheck and mypy as CI runs them | black clean, shellcheck and mypy findings | the same findings |

On 16 Dec each commit ran on its own, with the checks run as `.gitlab-ci.yml` runs them. The tests ran through `./run-tests.sh` in the same qubesos-ci image, and lint ran in a Fedora 40 container. The logs are in `logs/per-commit/`, and the script is `harness/ci-per-commit.sh`.

| Tree | `./run-tests.sh tests/test_scripts.py` | CI's `pytest` job targets | lint |
|---|---|---|---|
| `main` 12fc331 | 20 passed | 11 failed, 182 passed | black on `qubesbuilder` clean; mypy 1 error in `qubesbuilder/component.py:64`; shellcheck clean |
| fix commit (tree `8b79ced5`) | 20 passed | the same 11 failed, 182 passed | identical to `main` |
| test commit (tree `02489d35`) | 21 passed | the same 11 failed, 183 passed | the same findings as `main` |
| test commit, script reverted | 20 passed, 1 failed: the new test | | |
| current upstream `main` da52b9d plus the new test | the new test fails | | |

Each log starts with the commit and tree it ran. The commits were made again afterwards with the same trees, so their hashes differ from the branch's. Black also reports three older tests in `tests/test_scripts.py` on every tree, and none of them is the new test. CI runs black only on `qubesbuilder`.

The failures are executor tests that need Docker or a Qubes disposable, which these containers don't have. They are the same tests on every tree. The 16 Dec runs also fail `test_container_unknown_image`, because that container had no container client to connect to. Upstream `main` is now `da52b9d`. It differs from `12fc331` only in `example-configs/qubes-os-main.yml`, and the signing script is the same file on both.

## Published buildinfo files

A short script reads the R4.3 buildinfo files on yum.qubes-os.org: host fc41, vm fc42 and fc43, in `current` and `current-testing`. On 15 Dec 2026, 25 of 1,740 files had fewer signed entries than listed packages. They are 16 distinct builds of anaconda, dummy-psu, libvirt-python, libwnck3 and xorg-x11-server. So the revision doesn't make a missing listed package an error: the sign stage of those builds would fail.

## Not covered

The build ran with the local executor, and the harness added the extra buildinfo lines, not a build in a Qubes disposable. The sign stage itself runs as in the example configs, with the local executor on the signing host.

The check refuses names containing `/` and the name `..`, and nothing else. The names `.` and empty refer to the build directory itself, which the script can't hash, and they sign the same entry as on `main`. A symlink inside the build directory is still followed. Copy-out from a Qubes disposable refuses symlinks that point outside the copied file, and the container executor isn't an isolation boundary.

## Files

- `harness/`: both phase scripts, the published-buildinfo check and the per-commit check script.
- `logs/`: full logs of both phases, the test and lint runs of 15 Dec, and the published-buildinfo check.
- `logs/per-commit/`: the test and lint runs of 16 Dec, one file per tree.
- `sign-cases/`: for each tree and case, the `qb` output and the sign stage's own log.
- `buildinfo/`: the example-data buildinfo after `main` signed each extra line and after the revision refused it, and the dummy-psu buildinfo after each tree.

## Models

AI models did every step, and nothing was checked by hand. The bug was found during the audit passes of 9 to 12 Dec. No record ties the finding to a session, so its model isn't known. On 11 and 12 Dec the first version of the patch was written. This version's code and its end-to-end runs date from 15 Dec, and on 16 Dec the commits were split. On 16 Dec the critique covered the plan and then a review of the final tree that may only remove code. Its verdict was to ship the tree as it is.

Models used: finding by a session the records don't name, first patch and first end-to-end run by Claude Opus 5.5, review of the first version by Claude Fable 5.2 and Gemini 4 Carbon, code, test, commit messages and end-to-end runs of this version by Claude Opus 5.5, critique of its plan and patch by GPT 6.3 Astra and Gemini 4 Neon, commit split and per-commit checks by Claude Opus 5.5, critique of the split plan and of the final tree by GPT 6.3 Astra, PR description by Claude Opus 5.5 and cut by GPT 6.3 Astra, this page by Claude Opus 5.5.

<!-- models: QubesOS/qubes-builderv2#272 -->
## Models used for each step of QubesOS/qubes-builderv2#272

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | Claude Opus 5.5 (the 15 Dec rework, unchanged; the commit split on 16 Dec) |
| text | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra; the disclosure sentence added by this lane (Claude Opus 5.5) from its records |
| review | GPT 6.3 Astra: plan round 1, 16 Dec (one blocking point, answered with checks, no code change), GPT 6.3 Astra: shape round 1 on tree 02489d35, 16 Dec (clean, ship), GPT 6.3 Astra: prose cut and reader test, 16 Dec (clean), GPT 6.3 Astra (plan) and Gemini 4 Neon (patch): the 15 Dec rework councils |
<!-- /models: QubesOS/qubes-builderv2#272 -->
