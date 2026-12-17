# QubesOS/qubes-core-admin-linux#254: both signature checks use the run's keys

This folder records the revision of 15 Dec 2026 of
https://github.com/QubesOS/qubes-core-admin-linux/pull/254. The commit under test is `c902ed3499f2` on main
`f2120f69f8fa`, "dom0-update: verify packages only with enabled repos' keys". Its tree is
`fe2f62f391806d25e3fa3bd2e9dc93df0a5b7f48`, and its patch is in this folder.

The design is the one marmarek asked for on the PR. qubes-dom0-update writes the signing keys of the repositories
that the run uses to `/var/lib/qubes/updates/keyring.asc`, and it removes the file after the download.
qubes-receive-updates refuses packages while the file is missing. It takes a lock on the file and checks packages
against its keys only. The earlier record covers the PR head `07d3c73`:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e94171e5e251094a6d3a5c1e85a69cb6c4921a/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md

## What changed against the PR head

On the PR head only the second of the two signature checks used the run's keys. The first one, rpmcanon, got no key
database, so it checked against all of dom0's keys. Those include the keys of the devel, unstable and
community-templates repositories. So a package signed by one of them passed rpmcanon, and rpmkeys refused it only
after librpm had parsed it. rpmcanon runs first so that librpm never parses such a package.

The revision gives rpmcanon the same temporary key database, as qvm-template already does. It imports the keys from
the file it locked instead of opening the path again. It also makes one unit test fail when the helper is missing.

## Environment

- Qubes OS 4.3.2 in a QEMU/KVM virtual machine, with kernel samepage merging on in the host. All runs used one dom0
  boot, `boot_id cc7727f5-82f3-4c03-8af2-290cb27c9058`.
- dom0 packages: `xen-hypervisor-4.19.6-7.fc41`, `rpm-4.20.1`, `dnf5-<public-ip>`, `qubes-rpm-oxide-0.2.9-1.fc41`,
  `qubes-release-4.3-6`, and stock `qubes-core-dom0-linux-4.3.26`. Each log starts with the full list.
- UpdateVM: `sys-firewall`, a disposable of `default-dvm`. Its template is `fedora-44-xfce`, with agent 4.3.
  HTTPS from it worked after the settings in `scripts/labfix.sh`.
- dom0's RPM database has the five keys of a fresh R4.3 install that QubesOS/qubes-issues#11404 lists. It also has
  a test key, `93717b0f`, that stands in for the R4.4 release key. `scripts/setup.sh` placed and imported it the
  way qubes-dist-upgrade does it for the next release.
- With the stock tools, setup also installed `qubes-utils` 4.3.20 and `python3-libdnf5` from current-testing. The
  4.4.1 builds need them.

## Builds

All RPMs come from one recipe in a Fedora 41 container (`scripts/rpmb.sh`). The build log is
`logs/build-all-r3.log`. Each RPM went in with `rpm -U`, and `rpm -V` was clean after each install. The install
logs are `logs/install-*.log`.

| Build | Source | Version |
|---|---|---|
| stock | R4.3 repository | 4.3.26-1.fc41 |
| main | `f2120f6` | 4.4.1-1.r2main.fc41 |
| PR head | `07d3c73`, built from `cda98ad`, same tree | 4.4.1-1.r2v2.fc41 |
| this revision | `c902ed3` | 4.4.1-1.r3new.fc41 |

The main and PR-head RPMs are the ones the earlier record used. In the revision's RPM, qubes-receive-updates is
byte-identical to git. The RPM build rewrites the shebang of the two bash scripts to `#!/usr/bin/bash`, and that is
their only difference from git.

## Stand-in UpdateVM cases

The harness is the earlier record's script with its paths changed and one case added (`scripts/e2e-v3.sh`). For
these cases a stand-in replaces the UpdateVM's download script. `scripts/fake-download.sh` sends what the case names
instead of running dnf, as a compromised UpdateVM could.

The arms ran in this order: stock, main, the PR head, this revision, main again (`scripts/runall.sh`). In those runs
the new case J5 found no key to remove, because rpm 4.20 doesn't match its `rpm -qa` pattern for keys. So it
repeated J1. `scripts/runj5.sh` then ran J5 alone on main, the PR head and the revision, with the lookup fixed.

| The UpdateVM sends | stock | main | PR head | this revision | main again |
|---|---|---|---|---|---|
| S1: an R4.3-signed package while no update runs | accepted | accepted | refused: `No dom0 update in progress` | refused: the same | accepted |
| S2: a devel-signed package during `qubes-dom0-update --clean --downloadonly -y` | accepted | accepted | refused by rpmkeys: `digests SIGNATURES NOT OK` | refused by rpmcanon: `No key available!` | accepted |
| S3: 4 transfers at once | 4 unpackers run | 4 | 1, the other 3: `Another update transfer is in progress` | the same | 4 |
| S4: an unstable-signed package, without / with `--enablerepo=qubes-dom0-unstable` | accepted / accepted | accepted / accepted | refused by rpmkeys / accepted | refused by rpmcanon / accepted | accepted / accepted |
| J1: qubes-dist-upgrade's STAGE 2 call with `--releasever=4.4`, `qubes-release` signed with the test key | accepted | accepted | accepted, keyring `93717b0f` `e99d6ad1` | accepted, the same keyring | accepted |
| J1b: the same package during a plain update | accepted | accepted | refused by rpmkeys | refused by rpmcanon | accepted |
| J5: as J1, after removing the test key from dom0's RPM database | not run | refused by rpmcanon: `No key available!` | refused by rpmcanon, although the keyring held `93717b0f` | accepted | not run |
| J2-J4: `--repo=`, `--setopt=qubes-dom0-unstable.enabled=1`, `--repoid=` with the unstable-signed package | accepted | accepted | accepted | accepted | accepted |
| U: `qubes-dom0-update` run with umask 077, an R4.3-signed package | accepted | accepted | accepted, keyring mode 644 | accepted, mode 644 | accepted |
| S6: the UpdateVM side fails before sending | exit 1 | exit 1 | exit 1, keyring removed | exit 1, keyring removed | exit 1 |
| S1 again, after all the runs above | accepted | accepted | refused | refused | accepted |

The logs show the keys in `keyring.asc` during each run. For the security cases (S1, S2, J1b and S4 without
`--enablerepo`), main accepts and the two builds with the change refuse. main installed again accepts again.

Against the PR head, the revision changes two things. Packages signed with a key that isn't in the keyring stop at
rpmcanon, before librpm parses them and before anything is written to `/var/lib/qubes/updates/rpm`. And a package
signed with a key that only the keyring holds is received, as J5 shows. dnf still checks every signature against
dom0's RPM database when it installs a package.

## Normal use with the real download script

Each item ran on main and on the revision, with the UpdateVM's real download script. The logs are
`logs/main-real.log` and `logs/new-real.log`.

| What must keep working | main | this revision |
|---|---|---|
| R1: a normal dom0 update the way the 4.3 updater GUI runs it: make an update available (`--action=downgrade -y tzdata`), then as `user` `sudo qubes-dom0-update --refresh --check-only` and `sudo qubes-dom0-update -y` | downgrade exit 0 (tzdata 2024a-9), check exit 100, `-y` exit 0 (tzdata 2025b-1) | the same, with `keyring.asc` holding `7f3fada4` `e99d6ad1` during each run and gone after it |
| R2: testing repository, `--enablerepo=qubes-dom0-current-testing --action=reinstall -y qubes-utils` | exit 0, reinstalled | exit 0, reinstalled |
| R3: qubes-dist-upgrade's STAGE 2 call for the running release, with `--action=update` and with `--action=reinstall` | `Nothing to do`, then `qubes-release` received and reinstalled | the same, with the keyring `7f3fada4` `e99d6ad1` |
| R4: `--check-only` | exit 0 | exit 0, no keyring created |

## Unit tests, lint and CI

`scripts/ci-run.sh` runs the repository's CI jobs in the GitLab CI image, as its non-root user. That image has
Fedora 45 and dnf5 5.4.6. The tests get qubes-core-admin-client `e0746d6` on `PYTHONPATH`, as CI does. The output is
in `logs/ci-run-r3.log`.

| Tree | black and pylint | mypy | `./run-tests.sh` |
|---|---|---|---|
| main `2532b67` | pass, 10.00/10 | no issues | 45 passed |
| this revision | pass, 10.00/10 | no issues | 59 passed |
| this revision merged with main `2532b67` | pass, 10.00/10 | no issues | 59 passed |
| `f2120f6` with the revision's test file | not run | not run | 14 failed, 45 passed |

The 14 new tests run the helper with dnf5 on a repository file shaped like `qubes-dom0.repo`. In the last row they
fail because the helper is missing. `test_dnf_error` now also checks dnf's own error for a missing repository. Both
dnf5 5.2.17 and 5.4.6 print `No matching repositories for no-such-repo` (end of `logs/ci-run-r3.log`).

## Not covered

- Real hardware: these runs used a virtual machine only. Nothing in the change depends on timing.
- A real upgrade to R4.4: no R4.4 repository or signing key exists yet, so a test key stands in for it.
- The progress-reporting download for UpdateVMs with 4.4 agent packages: the templates here have agent 4.3.
- A run killed with SIGKILL, or a power loss, leaves `keyring.asc` behind. The next `qubes-dom0-update` removes it
  when it starts. Until then the UpdateVM can send packages signed with the keys of that run's repositories.
- openQA ran the PR head (build 202612141655, linked on the PR), not this revision.

## Files

- `0001-dom0-update-verify-packages-only-with-enabled-repos-.patch`: the commit under test.
- `logs/<build>-fake.log`: the stand-in UpdateVM cases. `logs/<build>-real.log`: the real download script.
  `logs/<build>-j5.log`: case J5 alone. The scripts write them with an `e2e-` prefix.
- `logs/setup.log` and `logs/labfix.log`: preparation. `logs/install-*.log` and `logs/SWAP.log`: the package swaps.
  `logs/PROGRESS`: phase times.
- `logs/build-all-r3.log`: builds and hashes. `logs/ci-run-r3.log`: the CI jobs.
- `scripts/`: everything that produced the logs, and the public part of the test key.

Models used: finding by Claude Fable 5.2, verification by Claude Opus 5.5 and Gemini 4 Carbon, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
