# QubesOS/qubes-builderv2#272: refuse buildinfo file names that point outside the build directory

The sign stage of qubes-builderv2 signs the list of packages a build produced, and that list comes from the build executor. On `main`, a listed name like `../../../host-secret.txt` makes the signing script hash a file outside the build directory and sign its SHA-256 and size into the buildinfo. With the revision of #272, the sign stage refuses a buildinfo that lists a name containing `/` or equal to `..`, and signs nothing. Builds that list a package copy-out skipped still sign as they do on `main`.

| `qb package sign` with | `main` 12fc331 | earlier PR head 5577325 | revision 76864cc2 | revision, script reverted |
|---|---|---|---|---|
| example-advanced, buildinfo also lists `../(...)/host-secret.txt` | rc=0, the file's SHA-256 is in the signed buildinfo | rc=1, nothing signed | rc=1, nothing signed | rc=0, the file's SHA-256 is in the signed buildinfo |
| example-advanced, buildinfo also lists `..` | rc=0, an entry for `..` is signed | rc=1, nothing signed | rc=1, nothing signed | rc=0, an entry for `..` is signed |
| dummy-psu 1.0.1-4 as built (its buildinfo lists `dummy-psu-debugsource`, which copy-out skipped) | rc=0, 2 of 6 entries signed | rc=1, sign stage fails | rc=0, 2 of 6 entries signed | rc=0, 2 of 6 entries signed |

## How it was run

The runs used the `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` container (Fedora 45, image `d597468d6a4d`) with systemd as init, on Ubuntu 24.04 with podman 4.9.3. KSM was on on that host. This is a functional test with no timing claims.

Package versions in the container: rpm-build and rpm-sign 6.1.0-1.fc45, createrepo_c 1.2.6-1.fc45, gnupg2 2.4.9-18.fc45, mock 6.9-1.fc45, python3 3.15.2.

The first phase builds two components for host-fc41 once, with stock `main` and the local executor: example-advanced from fepitre/qubes-example-advanced at `main`, and dummy-psu at tag `v1.0.1-4`. `qb` verified the signed tags of both before building.

The second phase copies those artifacts for each case and runs `./qb package sign` with four trees: `main`, the earlier PR head, the revision, and the revision with only the signing script reverted. The regression run also publishes. For the first two rows of the table, the harness appends one line to the example-data buildinfo, the way a compromised build could:

```text
 0 0 ../../../../../../../../../../../../host-secret.txt
 0 0 ..
```

The signing key is a throwaway RSA-3072 key made in the container, `C18CC48C6E997AC9567E4EF94EC6FB5F695E9E7E`.

The decisive lines come from the sign stage logs of the revision with the extra `../` line and of the earlier PR head with dummy-psu:

```text
[qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: invalid file name in /w/art-revision-trav/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo: '../../../../../../../../../../../../host-secret.txt'
[qb.sign_rpm.dummy-psu.host-fc41.sign] ERROR: 'dummy-psu-debugsource-1.0.1-4.fc41.x86_64.rpm' is not a regular file in /w/art-prhead-dpsu/components/dummy-psu/1.0.1-4/host-fc41/build/rpm
```

## Normal use still works

The regression part of the second phase ran with `main` and with the revision. Signing, signing again on the signed files, and publishing all exit 0. All 10 published RPMs pass `rpmkeys --checksig`, and `repomd.xml.asc` verifies. Every buildinfo has a good signature, every signed entry matches the file on disk, and the signed package names are the same with both trees.

## Tests and CI checks

| Check | `main` | revision 76864cc2 |
|---|---|---|
| New test, `pytest-3 tests/test_scripts.py -k update_rpmbuildinfo` | fails | passes; fails again with the script reverted |
| `./run-tests.sh tests/test_scripts.py` | 20 passed | 21 passed |
| CI's `pytest` job targets | 10 failed, 183 passed | 10 failed, 184 passed |
| black on `qubesbuilder`, shellcheck and mypy as CI runs them | black clean, shellcheck and mypy findings | the same findings |

The 10 failures are the same executor tests on both trees. They need Docker or a Qubes disposable, which the container doesn't have.

## Published buildinfo files

A short script reads the R4.3 buildinfo files on yum.qubes-os.org: host fc41, vm fc42 and fc43, in `current` and `current-testing`. On 15 Dec 2026, 25 of 1,740 files had fewer signed entries than listed packages. They are 16 distinct builds of anaconda, dummy-psu, libvirt-python, libwnck3 and xorg-x11-server. So the revision doesn't make a missing listed package an error. The earlier PR head did, and its sign stage fails for these builds.

## Not covered

The build ran with the local executor, and the harness added the extra buildinfo lines, not a build in a Qubes disposable. The sign stage itself runs as in the example configs, with the local executor on the signing host.

The check refuses names containing `/` and the name `..`, and nothing else. The names `.` and empty refer to the build directory itself, which the script can't hash, and they sign the same entry as on `main`. A symlink inside the build directory is still followed. Copy-out from a Qubes disposable refuses symlinks that point outside the copied file, and the container executor isn't an isolation boundary.

## Files

- `harness/`: both phase scripts and the published-buildinfo check.
- `logs/`: full logs of both phases, the test and lint runs on both trees, and the published-buildinfo check.
- `sign-cases/`: for each tree and case, the `qb` output and the sign stage's own log.
- `buildinfo/`: the example-data buildinfo after `main` signed each extra line and after the revision refused it, and the dummy-psu buildinfo after each tree.

Models used: patch, verification and text by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon.
