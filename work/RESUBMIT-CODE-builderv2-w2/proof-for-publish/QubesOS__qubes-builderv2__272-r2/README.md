# QubesOS/qubes-builderv2#272: refuse buildinfo file names with `/`

`update-rpmbuildinfo` signs the list of packages a build produced. The list comes from the build executor, and on `main` a name like `../../../host-secret.txt` makes the script hash a file outside the build directory and sign its SHA-256 and size into the buildinfo. With the revision of #272, the sign stage refuses such a buildinfo and signs nothing, and builds that list a package copy-out skipped still sign as they do on `main`.

| `qb package sign` with | `main` 12fc331 | earlier PR head 5577325 | revision 28019da4 | revision, script reverted |
|---|---|---|---|---|
| example-advanced, buildinfo also lists `../(...)/host-secret.txt` | rc=0, the file's SHA-256 is in the signed buildinfo | rc=1, nothing signed | rc=1, nothing signed | rc=0, the file's SHA-256 is in the signed buildinfo |
| dummy-psu 1.0.1-4 as built (its buildinfo lists `dummy-psu-debugsource`, which copy-out skipped) | rc=0, 2 of 6 entries signed | rc=1, sign stage fails | rc=0, 2 of 6 entries signed | rc=0, 2 of 6 entries signed |

## How it was run

- Container `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (Fedora 45, image `d597468d6a4d`) with systemd as init, on Ubuntu 24.04 with podman 4.9.3. KSM was on on that host; this is a functional test with no timing claims.
- Packages: rpm-build and rpm-sign 6.1.0-1.fc45, createrepo_c 1.2.6-1.fc45, gnupg2 2.4.9-18.fc45, mock 6.9-1.fc45, python3 3.15.2.
- `harness/phase1-base.sh` builds example-advanced (fepitre/qubes-example-advanced, `main`) and dummy-psu (tag `v1.0.1-4`) for host-fc41 once, with stock `main` and the local executor (`./qb package fetch prep build`), after verifying their signed tags.
- `harness/phase2-sign.sh` copies those artifacts for each case and runs `./qb package sign` (and `publish` for the regression run) with four trees: `main`, the earlier PR head, the revision, and the revision with only `update-rpmbuildinfo` reverted. For the first row it appends one line, ` 0 0 ../../../../../../../../../../../../host-secret.txt`, to the example-data buildinfo, the way a compromised build could.
- Signing key: a throwaway RSA-3072 key made in the container (`C18CC48C6E997AC9567E4EF94EC6FB5F695E9E7E`).

The decisive lines, from `sign-cases/sign-revision-trav.log` and `sign-cases/sign-prhead-dpsu.log`:

```text
[qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: file names in /w/art-revision-trav/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo must not contain '/'
[qb.sign_rpm.dummy-psu.host-fc41.sign] ERROR: 'dummy-psu-debugsource-1.0.1-4.fc41.x86_64.rpm' is not a regular file in /w/art-prhead-dpsu/components/dummy-psu/1.0.1-4/host-fc41/build/rpm
```

## Normal use still works

With `main` and with the revision (`logs/phase2-sign.log`, "Regression"): `qb package sign`, the same command again on the signed files, and `qb package publish` all exit 0. All 10 published RPMs pass `rpmkeys --checksig`, `repomd.xml.asc` verifies, every buildinfo has a good signature, every signed entry matches the file on disk, and the signed package names are the same with both trees.

## Tests and CI checks

| Check | `main` | revision |
|---|---|---|
| `pytest-3 tests/test_scripts.py -k update_rpmbuildinfo` (new test) | fails | passes; fails again with the script reverted |
| `./run-tests.sh tests/test_scripts.py` | 20 passed | 21 passed |
| CI's `pytest` job targets | 10 failed, 183 passed | 10 failed, 184 passed (the same 10 executor tests, which need Docker or a Qubes disposable) |
| `black -l80 --check qubesbuilder`, `shellcheck` (CI's command), `mypy` | black clean; shellcheck and mypy output identical on both | same |

## Published buildinfo files

`harness/check-published-buildinfo.py` reads the R4.3 buildinfo files on yum.qubes-os.org (host fc41, vm fc42 and fc43, `current` and `current-testing`). On 15 Dec 2026, 25 of 1,740 files had fewer signed entries than listed packages: 16 distinct builds of anaconda, dummy-psu, libvirt-python, libwnck3 and xorg-x11-server (`logs/published-buildinfo-check.txt`). That is why the revision doesn't make a missing listed package an error: the earlier PR head did, and it fails the sign stage for these builds.

## Not covered

- The build ran with the local executor, and the extra buildinfo line was added by the harness, not by a build in a Qubes disposable. The sign stage itself runs as in the example configs (local executor on the signing host).
- The check refuses names containing `/` and nothing else. A symlink inside the build directory is still followed: copy-out from a Qubes disposable refuses symlinks that point outside the copied file (qfile-unpacker), and the container executor isn't an isolation boundary.

## Files

- `harness/`: the two phase scripts and the published-buildinfo check.
- `logs/`: full logs of both phases, the test and lint runs on both trees, and the published-buildinfo check.
- `sign-cases/`: for each tree and case, the `qb` output (`qb-*.log`) and the sign stage's own log (`sign-*.log`).
- `buildinfo/`: the example-data buildinfo after `main` signed the extra line and after the revision refused it, and the dummy-psu buildinfo after signing with `main`, the revision and the earlier PR head.

Models used: patch, harness and runs by Claude Opus 5.5 (the writer gate chose Opus while Fable 5.2 access is constrained); review of the plan and the patch by GPT 6.3 Astra and Gemini 4 (council records); this page by Claude Opus 5.5.
