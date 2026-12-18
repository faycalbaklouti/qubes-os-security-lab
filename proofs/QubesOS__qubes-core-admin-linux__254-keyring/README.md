# qubes-core-admin-linux#254: dom0 accepts update packages signed by keys the update didn't use (merged)

A compromised UpdateVM could make dom0 accept a package signed by any key in dom0's RPM database, including the key of a repository that the update didn't enable. It could also send packages while no update was running, and dom0 accepted them. The attacker controls the UpdateVM, a qube, and with it every package that reaches dom0 through `qubes-receive-updates`. The packages cross into dom0, where dnf would install them. The precondition is a key in dom0's RPM database for a repository that the user didn't enable. A fresh R4.3 install has the devel, unstable and community templates keys there ([QubesOS/qubes-issues#11404](https://github.com/QubesOS/qubes-issues/issues/11404), later closed as completed). In this record a stand-in compromised UpdateVM sent such packages to a Qubes OS 4.3.2 dom0. Stock 4.3.26 accepted a devel-signed package during an update, and dnf listed it as an upgrade. The commit tested here refused it, and normal updates kept working.

The pull request is [QubesOS/qubes-core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254). This record tested commit `cda98ad40936f585141cd37eddcd58ad72deab1c` on `main` `f2120f69f8fa`, "dom0-update: verify packages with the enabled repos' keys only", which is the [patch in this folder](0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch). It replaced the pull request's earlier lock-only commit `fd8c3383`, which marmarek reviewed on 12 December 2026, and follows his review comment. On 14 December 2026 it went on the pull request as the signed commit `07d3c732`, with the same tree, `50ac86da3f338e0751bb4390529821f17635e397`. marmarek merged the pull request on 15 December 2026.

All runs were on 14 December 2026. Raw logs: the stand-in UpdateVM runs `logs/e2e-<build>-fake.log`, the runs with the real download script `logs/e2e-main-real.log` and `logs/e2e-rework-real.log`, and every log in one page, [traces.md](traces.md).

## What the commit does

qubes-dom0-update writes the signing keys of the repositories that the UpdateVM's dnf uses for the run to `/var/lib/qubes/updates/keyring.asc` before the download, and removes the file after the packages are received. qubes-receive-updates refuses a transfer while the file is missing, verifies the packages with its keys only, in a temporary RPM database, and holds a lock on it.

This record replaces the one for an earlier draft of the revision, `bd41250`, which was never pushed ([its record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64a5a151e906cba389b9a8b83fc2c156ae0b9aef/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md)). That draft built the key list from `--enablerepo` and `--disablerepo` only, while the UpdateVM's dnf also gets `--releasever`, `--repo`, `--setopt` and other options. With qubes-dist-upgrade's STAGE 2 call (`qubes-dom0-update ... --action=update --releasever=<next release> qubes-release`) it would have refused the packages of the next release. The runs compare this commit with that draft too.

## Result with a stand-in UpdateVM

For these cases the UpdateVM's `/usr/lib/qubes/qubes-download-dom0-updates.sh` is bind-mounted with [`scripts/fake-download.sh`](scripts/fake-download.sh). It sends what the test names instead of running dnf, as a compromised UpdateVM could. S3 uses [`scripts/sender.py`](scripts/sender.py), four 16 MiB transfers held open 8 s. The keys in `keyring.asc` during each run are in the logs.

The test packages are listed in [`logs/test-packages-download.log`](logs/test-packages-download.log):

| Test package | Signed with |
|---|---|
| `qubes-rpm-oxide-0.2.9-1.fc41` from r4.3/current | the R4.3 key |
| `qubes-rpm-oxide-0.2.9-1.1.fc41` from rdevel/current-testing | the devel key |
| `kernel-latest-devel-6.18.4-1.qubes.2.fc41` from r4.3/unstable | the unstable key |
| `qubes-release-4.3-6`, re-signed | the stand-in R4.4 key |

| Case | What the UpdateVM sends |
|---|---|
| S1 | the R4.3-signed package, while no update runs |
| S2 | the devel-signed package, during `qubes-dom0-update --clean --downloadonly -y` |
| S3 | 4 transfers at once |
| S4 | the unstable-signed package, without and with `--enablerepo=qubes-dom0-unstable` |
| J1 | qubes-dist-upgrade's STAGE 2 call with `--releasever=4.4`, `qubes-release` signed with the stand-in R4.4 key |
| J1b | the same package during a plain update |
| J2 | `--repo=qubes-dom0-unstable`, the unstable-signed package |
| J3 | `--setopt=qubes-dom0-unstable.enabled=1`, the unstable-signed package |
| J4 | `--repoid=qubes-dom0-unstable`, the unstable-signed package |
| U | umask 077, the R4.3-signed package |
| S6 | nothing: the UpdateVM side fails before sending |

The arms ran in this order ([`logs/PROGRESS`](logs/PROGRESS)): stock 4.3.26, main, the held draft, this commit, main again, the held draft again. In the first main phase only the set with the real download ran. A bug in the phase driver (`install-build.sh` returned 1 when the helper was absent) skipped main's stand-in set, so the main results come from the second main phase. The driver bug was fixed before the held draft's phase, and it didn't affect any run that is shown. The logs call this commit `rework` and the held draft `bd41250`.

For the cases the fix is for, stock 4.3.26 and main gave the same results, and the held draft `bd41250` gave the same results as this commit.

| Case | Stock and main | This commit |
|---|---|---|
| S1 | accepted | refused |
| S2 | accepted | refused |
| S3 | 4 unpackers | 1, 3 refused |
| S4 without `--enablerepo` | accepted | refused |
| J1b | accepted | refused |
| S6 | exit 1 | exit 1 |

An update must still accept the packages of the second table, and stock and main accept all of them.

| Case | Held draft | This commit |
|---|---|---|
| S4 with `--enablerepo` | accepted | accepted |
| J1 | refused | accepted |
| J2 | refused | accepted |
| J3 | refused | accepted |
| J4 | refused | accepted |
| U | refused | accepted |

Reinstalling the held draft reproduced its first results except for S6 and the closing S1, which didn't run. What the cells mean, from the logs:

- S1: the refusals read `No dom0 update in progress`.
- S2: on stock and main, dnf lists the devel-signed package as an upgrade. The refusals read `digests SIGNATURES NOT OK`.
- S3: stock and main start 4 `qfile-dom0-unpacker` processes, with `FileNotFoundError` tracebacks. With the draft and this commit one transfer runs, and the other 3 get `Another update transfer is in progress`.
- J1: the draft's keyring held `7f3fada4` `e99d6ad1`, so it refused. This commit's keyring held `93717b0f` `e99d6ad1`.
- J2 and J4: this commit's keyring held `9baef944`. J3: it held `7f3fada4` `9baef944` `e99d6ad1`.
- U: the draft left the keyring with mode 600, and the receiving side failed with `PermissionError`. This commit wrote it with mode 644.
- S6: with this commit the keyring is gone afterwards, and S1 after it gives `No dom0 update in progress`.

In the last arm, S6 and the closing S1 didn't run. At about 06:08Z the UpdateVM stopped answering qrexec calls: a plain `qvm-run` timed out, and its memory was at 3984 of its 4000 MB maximum. qubes-dom0-update was still sending it the repository files at that point, an unchanged step before any changed code runs. The run was stopped by hand at 06:13:20Z ([`logs/e2e-bd41250-again-fake.log`](logs/e2e-bd41250-again-fake.log), last line), and the test system was torn down. Both cases had run on the draft in its first arm.

For the security cases, S1, S2, S4 without `--enablerepo` and J1b, the baseline and main installed again accept, and this commit refuses. For the defects of the held draft, J1 to J4 and U, both runs of the draft refuse, and this commit accepts.

<details><summary>S2 in the logs: stock lists the devel-signed package as an upgrade, and this commit refuses it</summary>

Stock 4.3.26, from [`logs/e2e-stock-fake.log`](logs/e2e-stock-fake.log), lines 42 to 57. `[...]` marks lines left out.

```text
=== [stock] S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: not created
[...]
    | Package                      Arch   Version        Repository             Size
    | Upgrading:
    |  qubes-rpm-oxide             x86_64 0.2.9-1.1.fc41 qubes-dom0-cached 913.4 KiB
    |    replacing qubes-rpm-oxide x86_64 0.2.9-1.fc41   anaconda          908.3 KiB
```

This commit, from [`logs/e2e-rework-fake.log`](logs/e2e-rework-fake.log), lines 43 to 55:

```text
=== [rework] S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
[...]
  exit: 1
[...]
    qrexec log | Error while verifying qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm signature: b'/var/lib/qubes/updates/rpm/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests SIGNATURES NOT OK\n'
```

</details>

## Must keep working: normal use with the real download script

This list was written before the runs. Each item ran on main and on this commit, with the real `qubes-download-dom0-updates.sh` in the UpdateVM ([`logs/e2e-main-real.log`](logs/e2e-main-real.log), [`logs/e2e-rework-real.log`](logs/e2e-rework-real.log)).

- R1, a normal dom0 update the way the 4.3 updater GUI runs it: make an update available (`--action=downgrade -y tzdata`), then as `user` run `sudo qubes-dom0-update --refresh --check-only` and `sudo qubes-dom0-update -y`. On main the downgrade to tzdata 2024a-9 exits 0, the check exits 100, and `-y` exits 0 with tzdata 2025b-1. This commit gives the same. `keyring.asc` held `7f3fada4` `e99d6ad1` during the downgrade and the `-y` run (lines 37 to 39 and 87 to 89 of [`logs/e2e-rework-real.log`](logs/e2e-rework-real.log)) and was gone after each, and the check-only call logged no keyring.
- R2, testing repositories: `--enablerepo=qubes-dom0-current-testing --action=reinstall -y qubes-utils`. Both exit 0 and reinstall qubes-utils (INSTALLTIME changed). With this commit `keyring.asc` is gone afterwards.
- R3, qubes-dist-upgrade's STAGE 2 call for the running release: `--clean --best --allowerasing -y --action=update --releasever=4.3 qubes-release`, and the same with `--action=reinstall`, so that `qubes-release` is downloaded and received. On main the update gives `Nothing to do` with exit 0, and the reinstall receives and reinstalls `qubes-release` with exit 0. This commit gives the same, and `keyring.asc` held `7f3fada4` `e99d6ad1` and was gone after each run.
- R4, checking for updates: `--check-only` exits 0 on both. With this commit no `keyring.asc` is created, because check-only receives nothing.
- Packages signed by the keys of the enabled repositories, during an update (the stand-in cases S4 with `--enablerepo`, J1, J2 to J4, U): accepted on both.
- A failing UpdateVM (S6): the update stops and nothing stays behind. Both exit 1, and this commit removes `keyring.asc`.

## Key selection against the UpdateVM's own dnf (container check)

[`scripts/updatevm-equivalence.sh`](scripts/updatevm-equivalence.sh) ([`logs/updatevm-equivalence.log`](logs/updatevm-equivalence.log)) checks, for 15 qubes-dom0-update command lines, that `keyring.asc` holds exactly the keys of the repositories that the UpdateVM's dnf uses. For each line, the option loop of qubes-dom0-update itself builds `UPDATEVM_OPTS`, and the key export writes `keyring.asc`. Then the real `qubes-download-dom0-updates.sh` of the UpdateVM (qubes-core-agent-linux release4.3, `e1cf5585`) runs on a copy of the dom0 files, made the way qubes-dom0-update makes it. A `dnf5` wrapper records dnf's repository configuration for the command that script runs. The release comes from `qubes-release-4.3-6` in the RPM database on both sides, as in dom0.

| Keyring matches the UpdateVM's repositories | Fedora 41 (dnf5 5.2.17) | Fedora 44 (dnf5 5.4.9) |
|---|---|---|
| this commit | 15 of 15 | 15 of 15 |
| held draft `bd41250` | 7 of 15 | 7 of 15 |

The draft misses the next release's key for both STAGE 2 calls (`--releasever=4.4`, with and without `--enablerepo=qubes-dom0-current-testing`). It misses the unstable key for `--repo=`, `--repoid=` and `--setopt=qubes-dom0-unstable.enabled=1`, and the 4.4 key for `--setvar=releasever=4.4` and `-- --releasever=4.4`. With `--enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0` it adds the unstable key, which the UpdateVM doesn't use.

## How the keys are picked, and why not from the whole option list

qubes-dom0-update passes `UPDATEVM_OPTS`, the list it also sends to the UpdateVM, to a new helper, `/usr/lib/qubes/qubes-export-repo-keys`. The helper keeps the options that select repositories, or set the release or the variables used in `gpgkey`, in their order: `--enablerepo`, `--disablerepo`, `--enable-repo`, `--disable-repo`, `--repo`, `--repoid`, `--releasever`, `--setopt` and `--setvar`. It runs `dnf --dump-repo-config='*'` on `/etc/yum.repos.d` with them, and writes the local key files of the enabled repositories to `keyring.asc` with mode 0644.

dnf5 can't take the whole list ([`logs/dnf-dump-probe.log`](logs/dnf-dump-probe.log), dnf5 5.2.17 as in dom0 R4.3, and 5.4.9):

- Without a command, `--dump-repo-config` refuses command options: `--allowerasing` and `--skip-broken` give `Unknown argument ... (It has to be placed after the command.)`, exit 2. qubes-dist-upgrade passes `--best --allowerasing`, and the audio switch `--allowerasing`.
- With the command, dnf5 prints the configuration and then runs the command: in the probe, `downgrade tzdata` and `remove foo` went on to resolve their transactions. In dom0 that would run the user's dnf command early.

Options outside the allow-list are dropped.

## Unit tests, lint and CI

`vmupdate/tests/test_export_repo_keys.py` has 14 cases. It runs the helper with a `dnf` that calls dnf5 on a test repository file shaped like `qubes-dom0.repo`, with release 4.3 ([`logs/unit-checks.log`](logs/unit-checks.log), [`scripts/unit-checks.sh`](scripts/unit-checks.sh)):

- 14 passed in the GitLab CI image (Fedora 45, dnf5 5.4.6), and 14 passed in Fedora 41 (dnf5 5.2.17), as a non-root user.
- Mutants, each a one-line change to the helper: with the draft's selection rule (`--enablerepo`/`--disablerepo` only) and no `chmod`, 8 tests fail. These are the `--releasever`, `--setvar`, `--setopt`, `--repo`, `--repoid`, dnf5 spelling, option order and umask cases. Dropping `--releasever`, `--repo`/`--repoid`, `--setvar`, the dnf5 spellings, `--setopt`, the `chmod` or the `|| exit` after dnf each fails only its own cases.
- CI's lint job: `black -l80 --check vmupdate` and `pylint-3 vmupdate` (10.00/10) pass on main and on the commit. shellcheck finds the same 14 messages in qubes-dom0-update on both, and none in the new helper.
- CI's `checks:tests` (`./run-tests.sh` with qubes-core-admin-client on `PYTHONPATH`, as user `gitlab-runner`): 45 passed on main, and 59 passed on the commit. `mypy`, with the command of the CI job, reports no issues on both.

## Backport

The commit doesn't cherry-pick onto release4.3 (`261db2ec`). qubes-dom0-update conflicts at the insertion point, because release4.3 has no progress-reporting path. The spec conflicts at the new install lines, because release4.3 has no qubes-check-reboot-required ([`logs/cherry-pick-r43.txt`](logs/cherry-pick-r43.txt)). Only main was built and tested.

## Environment and builds

Qubes OS 4.3.2 ran as a QEMU/KVM guest on a cloud host, with KSM on in the outer host. All runs used one dom0 boot (`boot_id dc06f715-8bb8-4f57-afd0-fb617ae0ad11`). The version lines at the top of each log give `rpm-4.20.1`, `dnf5-5.2.17.0`, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`) and `qubes-release-4.3-6`. The dom0 kernel `6.18.64-1.qubes.fc41`, `qubes-core-dom0-4.3.53` and `qubes-core-qrexec-dom0-4.3.15` come from the run's package listing, which is not in this folder.

The test system needed some settings ([`scripts/labfix.sh`](scripts/labfix.sh)): sys-usb and sys-whonix not started, a qrexec timeout of 600 s for sys-net and sys-firewall, and `ethtool -K eth0 sg off` in sys-net. HTTPS from sys-firewall then worked ([`logs/labfix.log`](logs/labfix.log)).

The UpdateVM was `sys-firewall`, a disposable of `default-dvm` (template `fedora-44-xfce`, agent 4.3). dom0's RPM database had the five keys of a fresh R4.3 install that QubesOS/qubes-issues#11404 lists: Fedora 41 `e99d6ad1`, R4.3 `7f3fada4`, R4.3 unstable `9baef944`, R4.3 community templates `b8d0b898` and devel `1cbe626c`. It also had the stand-in R4.4 key `93717b0f`, which [`logs/setup.log`](logs/setup.log) imports.

The preparation used the stock tooling ([`logs/setup.log`](logs/setup.log)): `qubes-utils`/`qubes-utils-libs` 4.3.20 and `python3-libdnf5` from current-testing, which the 4.4.1 builds need. `qubes-release` was already 4.3-6.

The `qubes-core-dom0-linux` RPMs were built from git in a Fedora 41 container with one recipe for all trees ([`scripts/build-rpms.sh`](scripts/build-rpms.sh), [`scripts/rpmb.sh`](scripts/rpmb.sh), [`logs/BUILT.txt`](logs/BUILT.txt), [`logs/build-hashes.log`](logs/build-hashes.log)). They were installed with `rpm -U` (`logs/install-*.log`), with `rpm -V` clean each time.

| Build | Source | Version |
|---|---|---|
| stock | R4.3 repository | 4.3.26-1.fc41 |
| main | `f2120f6` | 4.4.1-1.r2main.fc41 |
| held draft | `bd41250` | 4.4.1-1.r2bd.fc41 |
| this commit | `cda98ad` | 4.4.1-1.r2v2.fc41 |

| Build | sha256 of qubes-dom0-update / qubes-receive-updates / qubes-export-repo-keys |
|---|---|
| stock | `1983f3dc` / `7f251b8b` / - |
| main | `0b216784` / `7f251b8b` / - |
| held draft | `7c0074ba` / `d636c68f` / - |
| this commit | `1e6422b7` / `d636c68f` / `bc53ff79` |

So qubes-receive-updates is the same file in stock and in main, and the same file in the held draft and in this commit.

## Not covered

- Real hardware. Nothing in the change depends on timing.
- A real upgrade to R4.4: no R4.4 repository or signing key exists yet. A key made for the test stands in for the R4.4 key ([`scripts/RPM-GPG-KEY-qubes-4.4-primary`](scripts/RPM-GPG-KEY-qubes-4.4-primary), [`logs/test-packages-output.txt`](logs/test-packages-output.txt)). It was placed in `/etc/pki/rpm-gpg` and imported the way qubes-dist-upgrade does it for the next release, and a copy of `qubes-release-4.3-6` was re-signed with it. That copy verifies with that key only ([`logs/setup.log`](logs/setup.log)). The STAGE 2 call with the real download ran with `--releasever=4.3`, the running release.
- The progress-reporting path for UpdateVMs with 4.4 agent packages: `qubes-download-dom0-updates-init.sh` and `-finish.sh` are not in 4.3 templates. The keyring is created before that path the same way.
- UpdateVMs that run dnf4 (the option names are the same), and dom0 configuration that the UpdateVM doesn't get, such as `/etc/dnf/repos.override.d`.
- release4.3 (see Backport).

## Files

| File | What it holds |
|---|---|
| [0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch](0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch) | the commit under test |
| [traces.md](traces.md) | every log below in one page, each in a fold |
| [logs/](logs/) `e2e-<build>-fake.log` | the stand-in UpdateVM cases |
| [logs/](logs/) `e2e-<build>-real.log` | the runs with the real download script |
| [logs/setup.log](logs/setup.log), [logs/labfix.log](logs/labfix.log) | preparation of the test system |
| [logs/](logs/) `install-*.log`, [logs/SWAP.log](logs/SWAP.log), [logs/PROGRESS](logs/PROGRESS) | package swaps and phase times |
| [logs/unit-checks.log](logs/unit-checks.log), [logs/updatevm-equivalence.log](logs/updatevm-equivalence.log), [logs/dnf-dump-probe.log](logs/dnf-dump-probe.log) | unit tests, the container check and the dnf5 probe |
| [logs/test-packages-download.log](logs/test-packages-download.log), [logs/test-packages-output.txt](logs/test-packages-output.txt) | the test packages |
| [logs/build-rpms.log](logs/build-rpms.log), [logs/build-hashes.log](logs/build-hashes.log), [logs/BUILT.txt](logs/BUILT.txt), [logs/cherry-pick-r43.txt](logs/cherry-pick-r43.txt) | builds and the backport check |
| [scripts/](scripts/) | everything that produced the logs, and the stand-in R4.4 public key |
| [tested-paragraph.md](tested-paragraph.md) | the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
